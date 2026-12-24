import Carbon
import Cocoa
import FlutterMacOS
import UserNotifications
import window_ext

@main
class AppDelegate: FlutterAppDelegate {
    private var sparkle: SparkleController?
    private var notices: DesktopNotices?
    var statusBarController: StatusBarController?
    var zashboardChannel: FlutterMethodChannel?
    var zashboardWindowController: ZashboardWindowController?

    // Inspect the launch event before elevation can replace the current event.
    // LaunchAtLogin.isEnabled alone would also hide ordinary Finder launches.
    private func launchedAtLogin() -> Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              event.eventID == kAEOpenApplication else { return false }
        if event.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem {
            return true
        }
        // Monterey uses LaunchAtLogin's helper instead of SMAppService.
        guard let pid = event.attributeDescriptor(forKeyword: keySenderPIDAttr)?.int32Value,
              let bundleID = Bundle.main.bundleIdentifier else { return false }
        return NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == bundleID + "-LaunchAtLoginHelper"
    }
    
    override func applicationDidFinishLaunching(_ aNotification: Notification) {
        let login = launchedAtLogin()
        guard let window = mainFlutterWindow,
              let mainController = window.contentViewController as? FlutterViewController else {
            NSLog("ERROR: Could not get FlutterViewController from mainFlutterWindow")
            return
        }
        
        window.orderOut(nil)
        let updater = SparkleController(messenger: mainController.engine.binaryMessenger)
        sparkle = updater
        statusBarController = StatusBarController(window: window, flutter: mainController,
                                                  updater: updater, login: login)
        notices = DesktopNotices(messenger: mainController.engine.binaryMessenger) { [weak self] in
            self?.statusBarController?.showWindow()
        }
        
        setupStatusBarChannel(flutterViewController: mainController)
        setupZashboardChannel(flutterViewController: mainController)

        // Register the channel before an authorization dialog can spin a
        // nested run loop and deliver Flutter's first-frame handshake.
        setupCoreInApplicationSupport()
        super.applicationDidFinishLaunching(aNotification)
    }
    
    func setupStatusBarChannel(flutterViewController: FlutterViewController) {
        let channel = FlutterMethodChannel(
            name: "status_bar_icon",
            binaryMessenger: flutterViewController.engine.binaryMessenger
        )
        
        channel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
            switch call.method {
            case "updateIcon":
                if let args = call.arguments as? [String: Any],
                   let isConnected = args["isConnected"] as? Bool {
                    self?.statusBarController?.updateIcon(isVpnConnected: isConnected)
                    result(true)
                } else {
                    result(FlutterError(code: "INVALID_ARGS", message: "Invalid arguments", details: nil))
                }
            default:
                result(FlutterMethodNotImplemented)
            }
        }
        
        NSLog("StatusBar channel set up successfully")
    }

    func setupZashboardChannel(flutterViewController: FlutterViewController) {
        let channel = FlutterMethodChannel(
            name: "zashboard_window",
            binaryMessenger: flutterViewController.engine.binaryMessenger
        )
        zashboardChannel = channel

        channel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
            guard let self = self else { result(nil); return }
            switch call.method {
            case "open":
                guard let args = call.arguments as? [String: Any],
                      let url = args["url"] as? String else {
                    result(FlutterError(code: "INVALID_ARGS", message: "url required", details: nil))
                    return
                }
                if self.zashboardWindowController == nil {
                    self.zashboardWindowController = ZashboardWindowController(onClosed: { [weak self] in
                        self?.statusBarController?.dashboardClosed()
                        self?.zashboardChannel?.invokeMethod("onClosed", arguments: nil)
                    })
                }
                self.zashboardWindowController?.show(urlString: url)
                self.statusBarController?.dashboardVisible = self.zashboardWindowController?.isVisible == true
                result(true)
            default:
                result(FlutterMethodNotImplemented)
            }
        }

        NSLog("Zashboard channel set up successfully")
    }

    func setupCoreInApplicationSupport() {
        guard let appSupportURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            print("ERROR: Could not get Application Support directory")
            return
        }
        
        let bundleURL = Bundle.main.bundleURL
        let bundleCorePath = bundleURL.appendingPathComponent("Contents/MacOS/GektusClashCore")
        let appSupportCorePath = appSupportURL.appendingPathComponent("com.gektus.clashx/cores/GektusClashCore")
        let appSupportDir = appSupportCorePath.deletingLastPathComponent()
        
        do {
            try FileManager.default.createDirectory(at: appSupportDir, withIntermediateDirectories: true)
            print("Directory created: \(appSupportDir.path)")
            
            let coreExists = FileManager.default.fileExists(atPath: appSupportCorePath.path)
            let needsUpdate = !coreExists || shouldUpdateCore(bundlePath: bundleCorePath.path, appSupportPath: appSupportCorePath.path)
            
            if needsUpdate {
                try? FileManager.default.removeItem(at: appSupportCorePath)
                
                try FileManager.default.copyItem(at: bundleCorePath, to: appSupportCorePath)
                
                if setCorePermissions(corePath: appSupportCorePath.path) {
                    print("GektusClashCore updated to: \(appSupportCorePath.path)")
                }
            } else {
                let attrs = try? FileManager.default.attributesOfItem(atPath: appSupportCorePath.path)
                if let posixPerms = attrs?[.posixPermissions] as? NSNumber {
                    // Check if setuid bit is set (04000 in octal)
                    if (posixPerms.uint16Value & 0o4000) == 0 {
                        print("Permissions not set, setting them now...")
                        let _ = setCorePermissions(corePath: appSupportCorePath.path)
                    } else {
                        print("GektusClashCore already up-to-date with correct permissions")
                    }
                }
            }
        } catch {
            print("Failed to setup core: \(error)")
        }
    }
    
    func setCorePermissions(corePath: String) -> Bool {
        let escaped = corePath.replacingOccurrences(of: "'", with: "'\\''")
        let script = """
        do shell script "chown root:admin '\(escaped)' && chmod +sx '\(escaped)'" with administrator privileges
        """
        
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script) {
            scriptObject.executeAndReturnError(&error)
            if let error = error {
                if let errorCode = error["NSAppleScriptErrorNumber"] as? Int, errorCode == -128 {
                    print("User cancelled password prompt")
                    showPermissionRequiredAlert()
                    NSApplication.shared.terminate(nil)
                    return false
                }
                print("Failed to set permissions: \(error)")
                return false
            } else {
                print("Permissions set successfully for: \(corePath)")
                return true
            }
        }
        return false
    }
    
    func showPermissionRequiredAlert() {
        let alert = NSAlert()
        alert.messageText = "Administrator Access Required"
        alert.informativeText = "GektusClashX requires administrator privileges to set up the network core. The application cannot run without these permissions.\n\nPlease restart the application and grant administrator access when prompted."
        alert.alertStyle = .critical
        alert.addButton(withTitle: "Quit")
        alert.runModal()
    }
    
    func shouldUpdateCore(bundlePath: String, appSupportPath: String) -> Bool {
        guard let bundleAttrs = try? FileManager.default.attributesOfItem(atPath: bundlePath),
              let appSupportAttrs = try? FileManager.default.attributesOfItem(atPath: appSupportPath),
              let bundleDate = bundleAttrs[.modificationDate] as? Date,
              let appSupportDate = appSupportAttrs[.modificationDate] as? Date else {
            return true
        }
        return bundleDate > appSupportDate
    }
    
    override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }
    
    override func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if let sparkle = sparkle, sparkle.isConfigured {
            return sparkle.requestTermination()
        }
        WindowExtPlugin.instance?.handleShouldTerminate()
        return .terminateCancel
    }

    override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
      return true
    }
    
    override func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        statusBarController?.showWindow()
        return false
    }
}

/// Keep notification activation on the main engine, including a cold start
/// from Notification Center before the current subscription is loaded.
private final class DesktopNotices: NSObject, UNUserNotificationCenterDelegate {
    private let channel: FlutterMethodChannel
    private let center = UNUserNotificationCenter.current()
    private let identifier = "gektus-notify"
    private let reveal: () -> Void
    private var ready = false
    private var pending: String?

    init(messenger: FlutterBinaryMessenger, reveal: @escaping () -> Void) {
        self.reveal = reveal
        channel = FlutterMethodChannel(name: "com.gektus.clashx/desktop-notices",
                                       binaryMessenger: messenger)
        super.init()
        center.delegate = self
        channel.setMethodCallHandler { [weak self] call, result in
            guard let self = self else { result(FlutterMethodNotImplemented); return }
            switch call.method {
            case "status":
                self.center.getNotificationSettings { settings in
                    let status: String
                    switch settings.authorizationStatus {
                    case .notDetermined: status = "ask"
                    case .denied: status = "denied"
                    default: status = "allowed"
                    }
                    DispatchQueue.main.async { result(status) }
                }
            case "request":
                // Only triggered by the explicit system notifications toggle.
                self.center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                    DispatchQueue.main.async { result(granted ? "allowed" : "denied") }
                }
            case "ready":
                self.ready = true
                result(self.pending)
                self.pending = nil
            case "cancel":
                self.center.removePendingNotificationRequests(withIdentifiers: [self.identifier])
                self.center.removeDeliveredNotifications(withIdentifiers: [self.identifier])
                result(nil)
            case "show":
                guard let args = call.arguments as? [String: String],
                      let title = args["title"], let body = args["body"],
                      let target = args["target"] else {
                    result(FlutterError(code: "invalid", message: nil, details: nil))
                    return
                }
                let content = UNMutableNotificationContent()
                content.title = title
                content.body = body
                content.sound = .default
                content.userInfo = ["target": target]
                let request = UNNotificationRequest(identifier: self.identifier,
                                                    content: content, trigger: nil)
                self.center.add(request) { _ in DispatchQueue.main.async { result(nil) } }
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completion: @escaping (UNNotificationPresentationOptions) -> Void) {
        completion([.banner, .list, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completion: @escaping () -> Void) {
        let request = response.notification.request
        guard request.identifier == identifier,
              response.actionIdentifier == UNNotificationDefaultActionIdentifier,
              let target = request.content.userInfo["target"] as? String else {
            completion()
            return
        }
        DispatchQueue.main.async {
            self.reveal()
            if self.ready {
                self.channel.invokeMethod("tap", arguments: target)
            } else {
                self.pending = target
            }
            completion()
        }
    }
}
