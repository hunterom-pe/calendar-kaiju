import AppKit

/// Generates macOS AppIcon set for Lizzie Kaiju.
func createIcon(size: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()
    
    guard let context = NSGraphicsContext.current?.cgContext else {
        image.unlockFocus()
        return image
    }
    
    context.setShouldAntialias(true)
    
    // Background Squircle (Mac app icon rounded rect)
    let cornerRadius = size * 0.22
    let backgroundPath = CGPath(
        roundedRect: CGRect(x: 0, y: 0, width: size, height: size),
        cornerWidth: cornerRadius,
        cornerHeight: cornerRadius,
        transform: nil
    )
    
    // Dark Charcoal / Slate gradient background
    context.addPath(backgroundPath)
    context.clip()
    
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let colors = [
        NSColor(red: 0.12, green: 0.15, blue: 0.20, alpha: 1.0).cgColor,
        NSColor(red: 0.05, green: 0.07, blue: 0.10, alpha: 1.0).cgColor
    ] as CFArray
    
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 1.0]) {
        context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size), end: CGPoint(x: 0, y: 0), options: [])
    }
    
    // Gold Inner Border Ring
    context.setStrokeColor(NSColor(red: 1.00, green: 0.84, blue: 0.00, alpha: 0.6).cgColor)
    context.setLineWidth(size * 0.03)
    context.addPath(backgroundPath)
    context.strokePath()
    
    // Render 8-Bit Rampage Lizzie in center of app icon
    context.setShouldAntialias(false)
    
    let kaijuSize = size * 0.75
    let kaijuX = (size - kaijuSize) / 2.0
    let kaijuY = (size - kaijuSize) / 2.0
    
    // Draw 32x32 Grid Lizzie
    let gridSize: CGFloat = 32.0
    let cellW = kaijuSize / gridSize
    let cellH = kaijuSize / gridSize
    
    let bodyGreen   = NSColor(red: 0.13, green: 0.70, blue: 0.30, alpha: 1.0)
    let darkGreen   = NSColor(red: 0.05, green: 0.38, blue: 0.15, alpha: 1.0)
    let limeGreen   = NSColor(red: 0.40, green: 0.92, blue: 0.48, alpha: 1.0)
    let bellyYellow = NSColor(red: 1.00, green: 0.93, blue: 0.40, alpha: 1.0)
    let spineYellow = NSColor(red: 1.00, green: 0.84, blue: 0.00, alpha: 1.0)
    let eyeRed      = NSColor(red: 1.00, green: 0.10, blue: 0.25, alpha: 1.0)
    let whiteClaw   = NSColor.white
    
    func pixel(_ x: Int, _ y: Int, _ color: NSColor) {
        guard x >= 0 && x < 32 && y >= 0 && y < 32 else { return }
        color.setFill()
        let rect = CGRect(
            x: kaijuX + CGFloat(x) * cellW,
            y: kaijuY + CGFloat(y) * cellH,
            width: cellW + 0.1,
            height: cellH + 0.1
        )
        context.fill(rect)
    }
    
    func fillRect(x: Int, y: Int, w: Int, h: Int, _ color: NSColor) {
        for ix in x..<(x + w) {
            for iy in y..<(y + h) {
                pixel(ix, iy, color)
            }
        }
    }
    
    // Draw Lizzie
    fillRect(x: 0, y: 3, w: 3, h: 3, darkGreen)
    fillRect(x: 1, y: 4, w: 3, h: 2, bodyGreen)
    fillRect(x: 3, y: 4, w: 4, h: 4, bodyGreen)
    fillRect(x: 6, y: 5, w: 4, h: 5, bodyGreen)
    
    pixel(1, 6, spineYellow)
    pixel(3, 8, spineYellow)
    pixel(5, 9, spineYellow)
    pixel(7, 10, spineYellow)
    
    let spineCoords = [
        (8, 12), (7, 13), (8, 13),
        (7, 15), (6, 16), (7, 16),
        (6, 18), (5, 19), (6, 19),
        (5, 21), (4, 22), (5, 22),
        (4, 24), (3, 25), (4, 25),
        (4, 27), (5, 28)
    ]
    for (sx, sy) in spineCoords {
        pixel(sx, sy, spineYellow)
    }
    
    fillRect(x: 8, y: 7, w: 10, h: 16, bodyGreen)
    fillRect(x: 6, y: 11, w: 6, h: 12, bodyGreen)
    fillRect(x: 8, y: 22, w: 11, h: 4, bodyGreen)
    
    for y in 7...25 {
        pixel(8, y, darkGreen)
    }
    
    fillRect(x: 17, y: 8, w: 4, h: 12, bellyYellow)
    for by in [10, 13, 16, 19] {
        fillRect(x: 17, y: by, w: 4, h: 1, darkGreen)
    }
    
    fillRect(x: 7, y: 2, w: 5, h: 6, bodyGreen)
    fillRect(x: 6, y: 0, w: 7, h: 2, bodyGreen)
    pixel(11, 0, whiteClaw)
    pixel(12, 0, whiteClaw)
    
    fillRect(x: 15, y: 2, w: 5, h: 6, bodyGreen)
    fillRect(x: 14, y: 0, w: 7, h: 2, bodyGreen)
    pixel(19, 0, whiteClaw)
    pixel(20, 0, whiteClaw)
    
    fillRect(x: 20, y: 13, w: 5, h: 3, bodyGreen)
    pixel(25, 13, whiteClaw)
    pixel(25, 14, whiteClaw)
    pixel(26, 13, whiteClaw)
    
    fillRect(x: 21, y: 18, w: 5, h: 3, bodyGreen)
    pixel(26, 18, whiteClaw)
    pixel(26, 19, whiteClaw)
    pixel(27, 18, whiteClaw)
    
    fillRect(x: 10, y: 24, w: 12, h: 7, bodyGreen)
    fillRect(x: 13, y: 22, w: 11, h: 6, bodyGreen)
    fillRect(x: 16, y: 21, w: 10, h: 5, bodyGreen)
    
    fillRect(x: 12, y: 29, w: 8, h: 2, limeGreen)
    
    fillRect(x: 18, y: 26, w: 3, h: 3, eyeRed)
    pixel(19, 27, whiteClaw)
    
    fillRect(x: 21, y: 21, w: 6, h: 4, eyeRed)
    pixel(22, 25, whiteClaw)
    pixel(24, 25, whiteClaw)
    pixel(26, 25, whiteClaw)
    pixel(22, 21, whiteClaw)
    pixel(24, 21, whiteClaw)
    pixel(26, 21, whiteClaw)
    
    image.unlockFocus()
    return image
}

func savePNG(image: NSImage, path: String) {
    guard let tiffData = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiffData),
          let pngData = bitmap.representation(using: .png, properties: [:]) else { return }
    try? pngData.write(to: URL(fileURLWithPath: path))
}

let fm = FileManager.default
let iconsetDir = "AppIcon.iconset"
try? fm.createDirectory(atPath: iconsetDir, withIntermediateDirectories: true)

let sizes: [(String, CGFloat)] = [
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

for (name, size) in sizes {
    let img = createIcon(size: size)
    savePNG(image: img, path: "\(iconsetDir)/\(name)")
}

print("Generated AppIcon.iconset PNG files.")
