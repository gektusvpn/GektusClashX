import AppKit
import Cocoa
import FlutterMacOS
import WebKit

/// Only one window owns the primary Flutter view at a time. While the panel
/// is open the main window keeps its last frame and its native title bar.
@MainActor
final class StatusBarController: NSObject, NSPopoverDelegate, NSMenuDelegate {
    private let window: NSWindow
    private let flutter: FlutterViewController
    private let channel: FlutterMethodChannel
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let popover = NSPopover()
    private let panel = NSViewController()
    private let contextMenu = NSMenu()
    private var launchPending = true
    private var opening: UUID?
    private var panelActive = false
    var dashboardVisible = false

    init(window: NSWindow, flutter: FlutterViewController, updater: SparkleController, login: Bool) {
        self.window = window
        self.flutter = flutter
        channel = FlutterMethodChannel(name: "gektusclashx/window",
                                       binaryMessenger: flutter.engine.binaryMessenger)
        super.init()

        window.isReleasedWhenClosed = false
        window.contentMinSize = NSSize(width: 360, height: 440)
        let frameName = "GektusClashX.Main"
        if !window.setFrameUsingName(frameName) {
            let visible = window.screen?.visibleFrame ?? NSScreen.main?.visibleFrame
            let available = visible.map { window.contentRect(forFrameRect: $0).size }
            window.setContentSize(NSSize(width: min(1024, available?.width ?? 1024),
                                         height: min(720, available?.height ?? 720)))
            window.center()
        }
        window.setFrameAutosaveName(frameName)
        NotificationCenter.default.addObserver(self, selector: #selector(windowClosing),
                                                name: NSWindow.willCloseNotification, object: window)
        popover.behavior = .transient
        popover.animates = false
        popover.delegate = self
        panel.view = NSView(frame: .zero)
        popover.contentViewController = panel

        if let button = statusItem.button {
            updateIcon(isVpnConnected: false)
            button.action = #selector(togglePopover)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        contextMenu.delegate = self
        updater.addMenuItem(to: contextMenu)
        contextMenu.addItem(.separator())
        contextMenu.addItem(withTitle: "Quit GektusClashX", action: #selector(NSApplication.terminate(_:)),
                            keyEquivalent: "q").target = NSApp

        channel.setMethodCallHandler { [weak self] call, result in
            guard let self = self else { return result(FlutterMethodNotImplemented) }
            switch call.method {
            case "ready":
                if self.launchPending && !login && (call.arguments as? Bool) != true {
                    self.showWindow()
                }
                self.launchPending = false
            case "showWindow":
                self.showWindow()
            case "isVisible":
                return result(self.window.isVisible && !self.window.isMiniaturized)
            case "hideWindow":
                self.dismissPanel()
                self.window.performClose(nil)
            default:
                return result(FlutterMethodNotImplemented)
            }
            result(nil)
        }
    }

    func showWindow() {
        launchPending = false
        dismissPanel()
        NSApp.setActivationPolicy(.regular)
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func windowClosing(_ notification: Notification) {
        dismissPanel()
        if !dashboardVisible { NSApp.setActivationPolicy(.accessory) }
    }

    func dashboardClosed() {
        dashboardVisible = false
        if !window.isVisible && !window.isMiniaturized { NSApp.setActivationPolicy(.accessory) }
    }

    func menuDidClose(_ menu: NSMenu) {
        statusItem.menu = nil
    }

    @objc private func togglePopover(_ sender: Any?) {
        if NSApp.currentEvent?.type == .rightMouseUp {
            dismissPanel()
            guard let button = statusItem.button else { return }
            statusItem.menu = contextMenu
            button.performClick(nil)
            return
        }
        if panelActive || opening != nil {
            dismissPanel()
            return
        }

        let request = UUID()
        opening = request
        let visible = window.isVisible && !window.isMiniaturized
        channel.invokeMethod("preparePanel", arguments: visible) { [weak self] reply in
            guard let self = self, self.opening == request else { return }
            self.opening = nil
            let image = (reply as? FlutterStandardTypedData).flatMap { NSImage(data: $0.data) }
            guard image != nil || (reply as? Bool) == true else {
                // No profile yet, or the Flutter UI is still starting.
                self.showWindow()
                return
            }
            self.presentPanel(preview: image)
        }
    }

    private func presentPanel(preview: NSImage?) {
        guard let button = statusItem.button else { return }
        let screen = button.window?.screen?.visibleFrame ?? NSScreen.main?.visibleFrame
        let size = NSSize(width: min(420, (screen?.width ?? 440) - 20),
                          height: min(640, (screen?.height ?? 680) - 40))
        let placeholder = NSViewController()
        let still = NSImageView(frame: flutter.view.bounds)
        still.imageScaling = .scaleAxesIndependently
        still.image = preview
        placeholder.view = still
        window.contentViewController = placeholder

        panelActive = true
        panel.view.frame.size = size
        panel.addChild(flutter)
        flutter.view.frame = panel.view.bounds
        flutter.view.autoresizingMask = [.width, .height]
        panel.view.addSubview(flutter.view)
        popover.contentSize = size
        channel.invokeMethod("showPanel", arguments: nil)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .maxY)
        if !popover.isShown {
            restoreMainView()
            return
        }
        panel.view.window?.makeKey()
    }

    private func dismissPanel() {
        opening = nil
        if popover.isShown { popover.close() }
        restoreMainView()
    }

    func popoverDidClose(_ notification: Notification) {
        restoreMainView()
    }

    private func restoreMainView() {
        guard panelActive else { return }
        panelActive = false
        channel.invokeMethod("hidePanel", arguments: nil)
        flutter.view.removeFromSuperview()
        flutter.removeFromParent()
        flutter.view.frame = window.contentLayoutRect
        window.contentViewController = flutter
    }

    func updateIcon(isVpnConnected: Bool) {
        guard let button = statusItem.button else { return }
        button.image = MenuBarIcon.make(isVpnConnected: isVpnConnected)
        let russian = Locale.preferredLanguages.first?.hasPrefix("ru") == true
        let state = isVpnConnected
            ? (russian ? "VPN подключён" : "VPN connected")
            : (russian ? "VPN отключён" : "VPN disconnected")
        let label = "GektusClashX — \(state)"
        button.toolTip = label
        button.setAccessibilityLabel(label)
    }
}

/// Keep the web dashboard in its own native window. The status controller
/// owns the Dock policy so closing this window leaves the main window usable.
class ZashboardWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    var isVisible: Bool { window?.isVisible == true }
    private var webView: WKWebView?
    private let onClosed: () -> Void

    init(onClosed: @escaping () -> Void) {
        self.onClosed = onClosed
        super.init()
    }

    func show(urlString: String) {
        guard let url = URL(string: urlString) else { return }

        NSApp.setActivationPolicy(.regular)

        if window == nil {
            let rect = NSRect(x: 0, y: 0, width: 1100, height: 720)
            let w = NSWindow(
                contentRect: rect,
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            w.title = "zashboard"
            w.center()
            w.isReleasedWhenClosed = false
            w.minSize = NSSize(width: 640, height: 480)
            w.delegate = self

            let wv = WKWebView(frame: rect, configuration: WKWebViewConfiguration())
            wv.autoresizingMask = [.width, .height]
            w.contentView = wv

            window = w
            webView = wv
        }

        webView?.load(URLRequest(url: url))
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowWillClose(_ notification: Notification) {
        // Fully tear down the WKWebView so its helper processes (the "about:"
        // WebContent, "Graphics and media", "Networking") terminate instead of
        // lingering in memory — reusing it kept them alive. show() recreates the
        // window and web view on the next open.
        webView?.stopLoading()
        window?.contentView = nil
        webView = nil
        window?.delegate = nil
        window = nil
        onClosed()
    }
}
