import AppKit
import Foundation

let root = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
let resources = root.appendingPathComponent("Resources", isDirectory: true)
let iconset = resources.appendingPathComponent("AppIcon.iconset", isDirectory: true)
let output = resources.appendingPathComponent("AppIcon.icns")

try FileManager.default.createDirectory(
    at: resources,
    withIntermediateDirectories: true
)
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(
    at: iconset,
    withIntermediateDirectories: true
)

let variants: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (name, pixels) in variants {
    let data = render(size: pixels)
    try data.write(to: iconset.appendingPathComponent(name))
}

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", output.path]
iconutil.standardError = Pipe()
try iconutil.run()
iconutil.waitUntilExit()

guard iconutil.terminationStatus == 0 else {
    FileHandle.standardError.write(Data("iconutil failed\n".utf8))
    exit(1)
}

print("Wrote \(output.path)")

private func render(size: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    rep.size = NSSize(width: size, height: size)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    drawIcon(in: NSRect(x: 0, y: 0, width: size, height: size))
    NSGraphicsContext.restoreGraphicsState()

    return rep.representation(using: .png, properties: [:])!
}

private func drawIcon(in rect: NSRect) {
    let side = rect.width
    let outer = rect.insetBy(dx: side * 0.045, dy: side * 0.045)
    let outerPath = NSBezierPath(
        roundedRect: outer,
        xRadius: side * 0.22,
        yRadius: side * 0.22
    )

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.32)
    shadow.shadowBlurRadius = side * 0.035
    shadow.shadowOffset = NSSize(width: 0, height: -side * 0.012)
    shadow.set()
    NSColor(
        calibratedRed: 0.78,
        green: 0.60,
        blue: 0.35,
        alpha: 1
    ).setFill()
    outerPath.fill()
    NSGraphicsContext.restoreGraphicsState()

    let gradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.96, green: 0.84, blue: 0.62, alpha: 1),
        NSColor(calibratedRed: 0.80, green: 0.61, blue: 0.35, alpha: 1)
    ])!

    NSGraphicsContext.saveGraphicsState()
    outerPath.addClip()
    gradient.draw(in: outer, angle: -42)

    let grid = outer.insetBy(dx: side * 0.18, dy: side * 0.18)
    let gridPath = NSBezierPath()
    for index in 0...8 {
        let x = grid.minX + grid.width * CGFloat(index) / 8
        gridPath.move(to: NSPoint(x: x, y: grid.minY))
        gridPath.line(to: NSPoint(x: x, y: grid.maxY))
    }
    for index in 0...9 {
        let y = grid.minY + grid.height * CGFloat(index) / 9
        gridPath.move(to: NSPoint(x: grid.minX, y: y))
        gridPath.line(to: NSPoint(x: grid.maxX, y: y))
    }
    gridPath.lineWidth = max(1, side * 0.007)
    NSColor(calibratedRed: 0.32, green: 0.19, blue: 0.10, alpha: 0.30).setStroke()
    gridPath.stroke()

    let palace = NSBezierPath()
    palace.move(to: NSPoint(x: grid.minX + grid.width * 3 / 8,
                            y: grid.minY + grid.height * 7 / 9))
    palace.line(to: NSPoint(x: grid.minX + grid.width * 5 / 8,
                            y: grid.minY + grid.height * 9 / 9))
    palace.move(to: NSPoint(x: grid.minX + grid.width * 5 / 8,
                            y: grid.minY + grid.height * 7 / 9))
    palace.line(to: NSPoint(x: grid.minX + grid.width * 3 / 8,
                            y: grid.minY + grid.height * 9 / 9))
    palace.lineWidth = max(1, side * 0.007)
    palace.stroke()
    NSGraphicsContext.restoreGraphicsState()

    let discSide = side * 0.52
    let discRect = NSRect(
        x: (side - discSide) / 2,
        y: (side - discSide) / 2,
        width: discSide,
        height: discSide
    )
    let disc = NSBezierPath(ovalIn: discRect)

    NSGraphicsContext.saveGraphicsState()
    let discShadow = NSShadow()
    discShadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    discShadow.shadowBlurRadius = side * 0.025
    discShadow.shadowOffset = NSSize(width: 0, height: -side * 0.012)
    discShadow.set()
    NSGradient(colors: [
        NSColor(calibratedRed: 0.99, green: 0.95, blue: 0.84, alpha: 1),
        NSColor(calibratedRed: 0.84, green: 0.73, blue: 0.52, alpha: 1)
    ])!.draw(in: disc, angle: -45)
    NSGraphicsContext.restoreGraphicsState()

    let ring = NSBezierPath(ovalIn: discRect.insetBy(
        dx: discSide * 0.075,
        dy: discSide * 0.075
    ))
    ring.lineWidth = max(1.5, side * 0.018)
    NSColor(calibratedRed: 0.64, green: 0.08, blue: 0.06, alpha: 1).setStroke()
    ring.stroke()

    let font = NSFont(name: "Kaiti SC", size: discSide * 0.56)
        ?? NSFont.systemFont(ofSize: discSide * 0.56, weight: .bold)
    let text = NSAttributedString(string: "帥", attributes: [
        .font: font,
        .foregroundColor: NSColor(calibratedRed: 0.62, green: 0.08, blue: 0.06, alpha: 1)
    ])
    let textSize = text.size()
    text.draw(at: NSPoint(
        x: discRect.midX - textSize.width / 2,
        y: discRect.midY - textSize.height / 2 + side * 0.012
    ))
}
