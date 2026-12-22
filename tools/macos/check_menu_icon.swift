import AppKit

// Exercise the AppKit renderer without starting the app or its network core.
@main
struct CheckMenuIcon {
    @MainActor
    static func main() {
        for scale in [1, 2] {
            let suffix = scale == 1 ? "" : "@2x"
            let path = "macos/Runner/Assets.xcassets/TrayIcon.imageset/tray_icon\(suffix).png"
            guard let logo = NSImage(contentsOfFile: path) else { fatalError(path) }
            logo.isTemplate = true
            let off = mask(logo, connected: false, scale: scale)
            let on = mask(logo, connected: true, scale: scale)
            let differences = zip(on, off).map { Int($0.0) - Int($0.1) }
            precondition(off.contains(255), "Missing logo")
            precondition(differences.contains { $0 > 128 }, "Missing checkmark")
            precondition(differences.contains { $0 < -64 }, "Missing transparent gap")
            precondition(off == mask(logo, connected: false, scale: scale), "Logo changed")
            print("Menu bar icon verified at \(scale)x")
        }
    }

    @MainActor
    static func mask(_ logo: NSImage, connected: Bool, scale: Int) -> [UInt8] {
        let side = 18 * scale
        let bounds = NSRect(x: 0, y: 0, width: 18, height: 18)
        guard let image = MenuBarIcon.make(isVpnConnected: connected, logo: logo),
              let bitmap = NSBitmapImageRep(
                  bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side,
                  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                  colorSpaceName: .deviceRGB, bytesPerRow: side * 4, bitsPerPixel: 32),
              let context = NSGraphicsContext(bitmapImageRep: bitmap),
              let bytes = bitmap.bitmapData else { fatalError("Cannot render menu bar icon") }
        precondition(image.isTemplate && image.size == bounds.size)
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        context.cgContext.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
        context.cgContext.clear(bounds)
        image.draw(in: bounds)
        return (0..<(side * side)).map { bytes[4 * $0 + 3] }
    }
}
