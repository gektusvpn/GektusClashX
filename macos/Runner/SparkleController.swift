import Cocoa
import FlutterMacOS
import Sparkle

/// Owned by the primary Flutter engine only. Editor windows must not start
/// independent updater sessions or take over the termination handshake.
@MainActor
final class SparkleController: NSObject, SPUUpdaterDelegate {
    private let channel: FlutterMethodChannel
    private lazy var controller = SPUStandardUpdaterController(
        startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil)
    private(set) var isConfigured = false
    private var started = false
    private var testing = false
    private var terminating = false
    private var installNow: (() -> Void)?
    private let menuItem = NSMenuItem(title: "Check for Updates…", action: nil, keyEquivalent: "")

    init(messenger: FlutterBinaryMessenger) {
        channel = FlutterMethodChannel(name: "gektusclashx/sparkle", binaryMessenger: messenger)
        super.init()
        menuItem.target = self
        menuItem.action = #selector(updateFromMenu)
        channel.setMethodCallHandler { [weak self] call, result in
            guard let self = self else { return result(FlutterMethodNotImplemented) }
            switch call.method {
            case "configure":
                guard let settings = call.arguments as? [String: Any],
                      let automatic = settings["automatic"] as? Bool,
                      let channel = settings["channel"] as? String,
                      ["stable", "testing"].contains(channel) else {
                    return result(FlutterError(code: "settings", message: "Invalid update settings", details: nil))
                }
                self.configure(automatic: automatic, testing: channel == "testing")
                result(nil)
            case "checkForUpdates", "installUpdate":
                if self.performUpdate(install: call.method == "installUpdate") {
                    result(nil)
                } else {
                    result(FlutterError(code: "unavailable", message: "Updater is unavailable or busy", details: nil))
                }
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    func addMenuItem(to menu: NSMenu) {
        menu.addItem(menuItem)
    }

    private func configure(automatic: Bool, testing: Bool) {
        isConfigured = true
        let changed = self.testing != testing
        self.testing = testing
        // Debug builds have a different bundle ID and must never consume release feeds.
        guard Bundle.main.bundleIdentifier == "com.gektus.clashx" else { return }
        let updater = controller.updater
        if !started {
            controller.startUpdater()
            started = true
        }
        if updater.automaticallyChecksForUpdates != automatic {
            updater.automaticallyChecksForUpdates = automatic
        }
        if changed { updater.resetUpdateCycleAfterShortDelay() }
    }

    func allowedChannels(for updater: SPUUpdater) -> Set<String> {
        testing ? ["testing"] : []
    }

    func updater(_ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem,
                 immediateInstallationBlock immediateInstallHandler: @escaping () -> Void) -> Bool {
        installNow = immediateInstallHandler
        menuItem.title = "Install Update and Restart…"
        channel.invokeMethod("updateReady", arguments: item.displayVersionString)
        return true
    }

    func updater(_ updater: SPUUpdater, didAbortWithError error: Error) {
        installNow = nil
        menuItem.title = "Check for Updates…"
        channel.invokeMethod("updateReady", arguments: nil)
    }

    @objc private func updateFromMenu() {
        if !performUpdate(install: installNow != nil) { NSSound.beep() }
    }

    private func performUpdate(install: Bool) -> Bool {
        guard started, !terminating else { return false }
        if let installNow = installNow {
            let alert = NSAlert()
            alert.messageText = "Install the update and restart GektusClashX?"
            alert.informativeText = "This will disconnect the current VPN session."
            alert.addButton(withTitle: "Install and Restart")
            alert.addButton(withTitle: "Cancel")
            if alert.runModal() == .alertFirstButtonReturn { installNow() }
            return true
        }
        guard !install, controller.updater.canCheckForUpdates else { return false }
        controller.checkForUpdates(nil)
        return true
    }

    // Sparkle owns the replacement and relaunch. Let AppKit actually terminate
    // only after Dart has restored networking and stopped the privileged core.
    func requestTermination() -> NSApplication.TerminateReply {
        if !terminating {
            terminating = true
            channel.invokeMethod("prepareForTermination", arguments: nil) { [weak self] result in
                let ready = result as? Bool == true
                self?.terminating = ready
                NSApp.reply(toApplicationShouldTerminate: ready)
            }
        }
        return .terminateLater
    }
}
