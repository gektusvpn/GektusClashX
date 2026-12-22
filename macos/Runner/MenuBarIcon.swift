import AppKit

enum MenuBarIcon {
    static func make(
        isVpnConnected: Bool,
        logo: NSImage? = NSImage(named: NSImage.Name("TrayIcon"))
    ) -> NSImage? {
        guard let logo = logo else {
            return NSImage(systemSymbolName: isVpnConnected ? "checkmark.shield" : "shield",
                           accessibilityDescription: "GektusClashX")
        }
        let size = NSSize(width: 18, height: 18)
        let icon = NSImage(size: size, flipped: false) { bounds in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.saveGState()
            context.beginTransparencyLayer(auxiliaryInfo: nil)
            logo.draw(in: bounds)
            if isVpnConnected {
                let check = CGMutablePath()
                check.move(to: CGPoint(x: 10.5, y: 3.5))
                check.addLine(to: CGPoint(x: 12.6, y: 1.5))
                check.addLine(to: CGPoint(x: 16.8, y: 6.2))
                context.setLineCap(.round)
                context.setLineJoin(.round)
                // Cut a transparent gap so the mark stays distinct after macOS tints the mask.
                context.setBlendMode(.clear)
                context.setLineWidth(4)
                context.addPath(check)
                context.strokePath()
                context.setBlendMode(.normal)
                context.setStrokeColor(gray: 0, alpha: 1)
                context.setLineWidth(1.8)
                context.addPath(check)
                context.strokePath()
            }
            context.endTransparencyLayer()
            context.restoreGState()
            return true
        }
        icon.isTemplate = true
        return icon
    }
}
