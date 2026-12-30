// Draws the app icon: swift scripts/icon.swift <iconset folder>
import AppKit
let out = CommandLine.arguments[1]
try! FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
for (pt, scale) in [16, 32, 128, 256, 512].flatMap({ p in [1, 2].map { (p, $0) } }) {
    let px = pt * scale
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    ctx.cgContext.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)
    let ink = NSColor(srgbRed: 0.114, green: 0.114, blue: 0.122, alpha: 1)
    func box(_ r: NSRect, _ radius: CGFloat, _ c: NSColor) { c.setFill(); NSBezierPath(roundedRect: r, xRadius: radius, yRadius: radius).fill() }
    box(NSRect(x: 100, y: 100, width: 824, height: 824), 186, ink)
    box(NSRect(x: 212, y: 304, width: 600, height: 416), 56, .white)
    box(NSRect(x: 244, y: 336, width: 536, height: 352), 30, ink)
    // two arrows: the picture grows and shrinks
    NSColor.white.setStroke()
    let p = NSBezierPath()
    p.lineWidth = 34; p.lineCapStyle = .round; p.lineJoinStyle = .round
    p.move(to: NSPoint(x: 420, y: 430)); p.line(to: NSPoint(x: 604, y: 594))
    p.move(to: NSPoint(x: 500, y: 594)); p.line(to: NSPoint(x: 604, y: 594)); p.line(to: NSPoint(x: 604, y: 490))
    p.move(to: NSPoint(x: 524, y: 430)); p.line(to: NSPoint(x: 420, y: 430)); p.line(to: NSPoint(x: 420, y: 534))
    p.stroke()
    NSGraphicsContext.restoreGraphicsState()
    let name = "icon_\(pt)x\(pt)" + (scale == 2 ? "@2x" : "") + ".png"
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out + "/" + name))
}
