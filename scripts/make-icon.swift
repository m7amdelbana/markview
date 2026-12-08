// Draws Markview's app icon and writes Resources/AppIcon.icns.
// Usage: swift scripts/make-icon.swift   (from the repository root)
import AppKit

let size: CGFloat = 1024
let fileManager = FileManager.default
let root = URL(fileURLWithPath: fileManager.currentDirectoryPath)
let work = fileManager.temporaryDirectory.appendingPathComponent("markview-icon-\(UUID().uuidString)")
let iconset = work.appendingPathComponent("AppIcon.iconset")
try fileManager.createDirectory(at: iconset, withIntermediateDirectories: true)

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

func drawIcon() -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let context = NSGraphicsContext.current!.cgContext

    // Background tile (Apple's grid: 824 pt tile centred in 1024 with a soft shadow).
    let tile = NSRect(x: 100, y: 100, width: 824, height: 824)
    let tilePath = NSBezierPath(roundedRect: tile, xRadius: 186, yRadius: 186)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: color(0x000000, 0.28).cgColor)
    color(0x4A55E8).setFill()
    tilePath.fill()
    context.restoreGState()

    context.saveGState()
    tilePath.addClip()
    NSGradient(colors: [color(0x6E8BFF), color(0x4B4FE0), color(0x3A2FB8)], atLocations: [0, 0.55, 1], colorSpace: .sRGB)!
        .draw(in: tile, angle: -70)
    // A soft highlight across the top.
    NSGradient(colors: [color(0xFFFFFF, 0.22), color(0xFFFFFF, 0)])!
        .draw(in: NSRect(x: tile.minX, y: tile.midY, width: tile.width, height: tile.height / 2), angle: -90)
    context.restoreGState()

    // The page.
    let page = NSRect(x: 262, y: 196, width: 500, height: 632)
    let fold: CGFloat = 120
    let pagePath = NSBezierPath()
    pagePath.move(to: NSPoint(x: page.minX + 36, y: page.minY))
    pagePath.line(to: NSPoint(x: page.maxX - 36, y: page.minY))
    pagePath.appendArc(withCenter: NSPoint(x: page.maxX - 36, y: page.minY + 36), radius: 36, startAngle: 270, endAngle: 0)
    pagePath.line(to: NSPoint(x: page.maxX, y: page.maxY - fold))
    pagePath.line(to: NSPoint(x: page.maxX - fold, y: page.maxY))
    pagePath.line(to: NSPoint(x: page.minX + 36, y: page.maxY))
    pagePath.appendArc(withCenter: NSPoint(x: page.minX + 36, y: page.maxY - 36), radius: 36, startAngle: 90, endAngle: 180)
    pagePath.line(to: NSPoint(x: page.minX, y: page.minY + 36))
    pagePath.appendArc(withCenter: NSPoint(x: page.minX + 36, y: page.minY + 36), radius: 36, startAngle: 180, endAngle: 270)
    pagePath.close()

    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: color(0x10104A, 0.35).cgColor)
    color(0xFFFFFF).setFill()
    pagePath.fill()
    context.restoreGState()

    // Folded corner.
    let corner = NSBezierPath()
    corner.move(to: NSPoint(x: page.maxX - fold, y: page.maxY))
    corner.line(to: NSPoint(x: page.maxX - fold, y: page.maxY - fold + 24))
    corner.appendArc(withCenter: NSPoint(x: page.maxX - fold + 24, y: page.maxY - fold + 24), radius: 24, startAngle: 180, endAngle: 270)
    corner.line(to: NSPoint(x: page.maxX, y: page.maxY - fold))
    corner.close()
    color(0xD9DDF7).setFill()
    corner.fill()

    // The Markdown mark: "M" and a down arrow.
    let ink = color(0x4348D8)
    let mFont = NSFont.systemFont(ofSize: 250, weight: .heavy)
    let m = NSAttributedString(string: "M", attributes: [.font: mFont, .foregroundColor: ink])
    let mSize = m.size()
    let markTop: CGFloat = 640
    m.draw(at: NSPoint(x: page.minX + 56, y: markTop - mSize.height + 20))

    let arrowX = page.minX + 56 + mSize.width + 70
    let arrow = NSBezierPath()
    let shaftWidth: CGFloat = 46
    let top = markTop - 30
    let headTop: CGFloat = top - 108
    let bottom: CGFloat = top - 196
    arrow.move(to: NSPoint(x: arrowX - shaftWidth / 2, y: top))
    arrow.line(to: NSPoint(x: arrowX + shaftWidth / 2, y: top))
    arrow.line(to: NSPoint(x: arrowX + shaftWidth / 2, y: headTop))
    arrow.line(to: NSPoint(x: arrowX + 62, y: headTop))
    arrow.line(to: NSPoint(x: arrowX, y: bottom))
    arrow.line(to: NSPoint(x: arrowX - 62, y: headTop))
    arrow.line(to: NSPoint(x: arrowX - shaftWidth / 2, y: headTop))
    arrow.close()
    ink.setFill()
    arrow.fill()

    // Text lines.
    let lineColor = color(0xC9CDEB)
    let widths: [CGFloat] = [388, 340, 388, 250]
    for (index, width) in widths.enumerated() {
        let y = 352 - CGFloat(index) * 44
        let line = NSBezierPath(roundedRect: NSRect(x: page.minX + 56, y: y, width: width, height: 20), xRadius: 10, yRadius: 10)
        lineColor.setFill()
        line.fill()
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let master = drawIcon()
let masterImage = NSImage(size: NSSize(width: size, height: size))
masterImage.addRepresentation(master)

func writePNG(pixels: Int, name: String) throws {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    masterImage.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: iconset.appendingPathComponent(name))
}

for base in [16, 32, 128, 256, 512] {
    try writePNG(pixels: base, name: "icon_\(base)x\(base).png")
    try writePNG(pixels: base * 2, name: "icon_\(base)x\(base)@2x.png")
}
try master.representation(using: .png, properties: [:])!
    .write(to: root.appendingPathComponent("docs/icon.png"))

let output = root.appendingPathComponent("Resources/AppIcon.icns")
let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", iconset.path, "-o", output.path]
try process.run()
process.waitUntilExit()
try? fileManager.removeItem(at: work)
print(process.terminationStatus == 0 ? "Wrote \(output.path)" : "iconutil failed")
