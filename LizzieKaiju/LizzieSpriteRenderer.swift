import AppKit

/// Procedurally renders 8-bit arcade Kaiju sprites (Lizzie, George, Ralph, Mecha-Lizzie).
final class LizzieSpriteRenderer {
    
    enum CharacterType: String, CaseIterable {
        case lizzie = "Lizzie (Lizard)"
        case george = "George (Gorilla)"
        case ralph = "Ralph (Werewolf)"
        case mechaLizzie = "Mecha-Lizzie (Robot)"
    }
    
    enum FrameType {
        case walk1
        case walk2
        case roar
        case idle
        case menuIcon
    }
    
    // Palettes:
    // Lizzie (Green Lizard)
    private static let lizzieGreen  = NSColor(red: 0.13, green: 0.70, blue: 0.30, alpha: 1.0)
    private static let lizzieDark   = NSColor(red: 0.05, green: 0.38, blue: 0.15, alpha: 1.0)
    private static let lizzieLime   = NSColor(red: 0.40, green: 0.92, blue: 0.48, alpha: 1.0)
    private static let lizzieSpine  = NSColor(red: 1.00, green: 0.84, blue: 0.00, alpha: 1.0)
    
    // George (Brown Gorilla)
    private static let georgeBrown  = NSColor(red: 0.45, green: 0.28, blue: 0.15, alpha: 1.0)
    private static let georgeDark   = NSColor(red: 0.25, green: 0.14, blue: 0.07, alpha: 1.0)
    private static let georgeChest  = NSColor(red: 0.70, green: 0.52, blue: 0.38, alpha: 1.0)
    
    // Ralph (Grey Werewolf)
    private static let ralphGrey    = NSColor(red: 0.50, green: 0.52, blue: 0.55, alpha: 1.0)
    private static let ralphDark    = NSColor(red: 0.25, green: 0.27, blue: 0.30, alpha: 1.0)
    private static let ralphLight   = NSColor(red: 0.75, green: 0.78, blue: 0.82, alpha: 1.0)
    
    // Mecha-Lizzie (Silver/Neon Robot)
    private static let mechaSilver  = NSColor(red: 0.72, green: 0.75, blue: 0.80, alpha: 1.0)
    private static let mechaDark    = NSColor(red: 0.30, green: 0.33, blue: 0.38, alpha: 1.0)
    private static let mechaNeon    = NSColor(red: 0.00, green: 0.85, blue: 1.00, alpha: 1.0)
    
    private static let eyeRed       = NSColor(red: 1.00, green: 0.10, blue: 0.25, alpha: 1.0)
    private static let whiteClaw    = NSColor.white
    
    /// Renders an NSImage for a specific character, frame, and target size.
    static func render(
        character: CharacterType = .lizzie,
        frame: FrameType,
        targetSize: NSSize = NSSize(width: 128, height: 128),
        flipHorizontally: Bool = false
    ) -> NSImage {
        if frame == .menuIcon {
            return renderMonochromeMenuIcon(targetSize: targetSize)
        }
        
        let gridSize: CGFloat = 32.0
        let image = NSImage(size: targetSize)
        image.lockFocus()
        
        guard let context = NSGraphicsContext.current?.cgContext else {
            image.unlockFocus()
            return image
        }
        
        context.saveGState()
        context.setShouldAntialias(false) // Crisp pixel art
        
        if flipHorizontally {
            context.translateBy(x: targetSize.width, y: 0)
            context.scaleBy(x: -1.0, y: 1.0)
        }
        
        let cellW = targetSize.width / gridSize
        let cellH = targetSize.height / gridSize
        
        func pixel(_ x: Int, _ y: Int, _ color: NSColor) {
            guard x >= 0 && x < 32 && y >= 0 && y < 32 else { return }
            color.setFill()
            let rect = CGRect(
                x: CGFloat(x) * cellW,
                y: CGFloat(y) * cellH,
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
        
        let mainColor: NSColor
        let darkColor: NSColor
        let accentColor: NSColor
        let spineColor: NSColor
        
        switch character {
        case .lizzie:
            mainColor = lizzieGreen
            darkColor = lizzieDark
            accentColor = lizzieLime
            spineColor = lizzieSpine
        case .george:
            mainColor = georgeBrown
            darkColor = georgeDark
            accentColor = georgeChest
            spineColor = georgeDark
        case .ralph:
            mainColor = ralphGrey
            darkColor = ralphDark
            accentColor = ralphLight
            spineColor = ralphDark
        case .mechaLizzie:
            mainColor = mechaSilver
            darkColor = mechaDark
            accentColor = mechaNeon
            spineColor = mechaNeon
        }
        
        // -------------------------------------------------------------
        // DRAW PROCEDURAL KAIJU SPRITE
        // -------------------------------------------------------------
        
        // 1. TAIL / BACK EXTENSION
        if character == .lizzie || character == .mechaLizzie {
            fillRect(x: 0, y: 3, w: 3, h: 3, darkColor)
            fillRect(x: 1, y: 4, w: 3, h: 2, mainColor)
            fillRect(x: 3, y: 4, w: 4, h: 4, mainColor)
            fillRect(x: 6, y: 5, w: 4, h: 5, mainColor)
            // Spines along tail
            pixel(1, 6, spineColor)
            pixel(3, 8, spineColor)
            pixel(5, 9, spineColor)
            pixel(7, 10, spineColor)
        }
        
        // 2. DORSAL SPINES
        let spineCoords = [
            (8, 12), (7, 13), (8, 13),
            (7, 15), (6, 16), (7, 16),
            (6, 18), (5, 19), (6, 19),
            (5, 21), (4, 22), (5, 22),
            (4, 24), (3, 25), (4, 25),
            (4, 27), (5, 28)
        ]
        for (sx, sy) in spineCoords {
            pixel(sx, sy, spineColor)
        }
        
        // 3. MAIN TORSO
        fillRect(x: 8, y: 7, w: 10, h: 16, mainColor)
        fillRect(x: 6, y: 11, w: 6, h: 12, mainColor)
        fillRect(x: 8, y: 22, w: 11, h: 4, mainColor)
        
        for y in 7...25 {
            pixel(8, y, darkColor)
        }
        
        // Chest / Belly Plate
        fillRect(x: 17, y: 8, w: 4, h: 12, accentColor)
        for by in [10, 13, 16, 19] {
            fillRect(x: 17, y: by, w: 4, h: 1, darkColor)
        }
        
        // 4. LEGS & FEET
        let isWalk1 = (frame == .walk1)
        let isWalk2 = (frame == .walk2)
        
        let leftLegY = isWalk1 ? 1 : 0
        fillRect(x: 7, y: leftLegY + 2, w: 5, h: 6, mainColor)
        fillRect(x: 6, y: leftLegY, w: 7, h: 2, mainColor)
        pixel(11, leftLegY, whiteClaw)
        pixel(12, leftLegY, whiteClaw)
        
        let rightLegY = isWalk2 ? 1 : 0
        fillRect(x: 15, y: rightLegY + 2, w: 5, h: 6, mainColor)
        fillRect(x: 14, y: rightLegY, w: 7, h: 2, mainColor)
        pixel(19, rightLegY, whiteClaw)
        pixel(20, rightLegY, whiteClaw)
        
        // 5. ARMS & CLAWS
        // Lower Arm
        fillRect(x: 20, y: 13, w: 5, h: 3, mainColor)
        pixel(25, 13, whiteClaw)
        pixel(25, 14, whiteClaw)
        pixel(26, 13, whiteClaw)
        
        // Upper Arm
        let upperArmY = (frame == .roar) ? 18 : 16
        fillRect(x: 21, y: upperArmY, w: 5, h: 3, mainColor)
        pixel(26, upperArmY, whiteClaw)
        pixel(26, upperArmY + 1, whiteClaw)
        pixel(27, upperArmY, whiteClaw)
        
        // 6. HEAD & JAW
        fillRect(x: 10, y: 24, w: 12, h: 7, mainColor)
        fillRect(x: 13, y: 22, w: 11, h: 6, mainColor)
        fillRect(x: 16, y: 21, w: 10, h: 5, mainColor)
        
        fillRect(x: 12, y: 29, w: 8, h: 2, accentColor)
        
        // Eye (Red or Neon Blue for Mecha)
        let eyeColor = (character == .mechaLizzie) ? mechaNeon : eyeRed
        fillRect(x: 18, y: 26, w: 3, h: 3, eyeColor)
        pixel(19, 27, whiteClaw)
        
        // Mouth & Teeth
        if frame == .roar {
            fillRect(x: 21, y: 21, w: 6, h: 4, eyeColor)
            pixel(22, 25, whiteClaw)
            pixel(24, 25, whiteClaw)
            pixel(26, 25, whiteClaw)
            pixel(22, 21, whiteClaw)
            pixel(24, 21, whiteClaw)
            pixel(26, 21, whiteClaw)
        } else {
            fillRect(x: 21, y: 22, w: 6, h: 2, darkColor)
            pixel(22, 22, whiteClaw)
            pixel(24, 22, whiteClaw)
            pixel(26, 22, whiteClaw)
        }
        
        context.restoreGState()
        image.unlockFocus()
        return image
    }
    
    private static func renderMonochromeMenuIcon(targetSize: NSSize) -> NSImage {
        let image = NSImage(size: targetSize)
        image.lockFocus()
        
        guard let context = NSGraphicsContext.current?.cgContext else {
            image.unlockFocus()
            return image
        }
        
        context.setShouldAntialias(false)
        NSColor.black.setFill()
        
        let cellW = targetSize.width / 16.0
        let cellH = targetSize.height / 16.0
        
        func pixel(_ x: Int, _ y: Int) {
            let rect = CGRect(x: CGFloat(x) * cellW, y: CGFloat(y) * cellH, width: cellW + 0.1, height: cellH + 0.1)
            context.fill(rect)
        }
        
        let points = [
            (8, 14), (9, 14),
            (7, 13), (8, 13), (9, 13), (10, 13),
            (6, 12), (7, 12), (8, 12), (9, 12), (10, 12), (11, 12),
            (5, 11), (6, 11), (7, 11), (8, 11), (9, 11), (10, 11), (11, 11), (12, 11),
            (4, 10), (5, 10), (6, 10), (9, 10), (10, 10), (11, 10), (12, 10),
            (3, 9), (4, 9), (5, 9), (6, 9), (8, 9), (9, 9), (10, 9), (11, 9), (12, 9), (13, 9),
            (2, 8), (3, 8), (4, 8), (5, 8), (6, 8), (7, 8), (8, 8), (9, 8), (10, 8), (11, 8), (12, 8), (13, 8),
            (1, 7), (2, 7), (3, 7), (4, 7), (5, 7), (6, 7), (7, 7), (8, 7), (9, 7), (10, 7), (11, 7), (12, 7), (13, 7),
            (1, 6), (2, 6), (3, 6), (4, 6), (5, 6), (6, 6), (7, 6), (8, 6), (9, 6), (10, 6), (11, 6), (12, 6),
            (2, 5), (3, 5), (4, 5), (5, 5), (6, 5), (7, 5), (8, 5), (9, 5), (10, 5), (11, 5),
            (3, 4), (4, 4), (5, 4), (6, 4), (7, 4), (8, 4), (9, 4),
            (4, 3), (5, 3), (7, 3), (8, 3),
            (4, 2), (5, 2), (7, 2), (8, 2)
        ]
        
        for (px, py) in points {
            pixel(px, py)
        }
        
        image.unlockFocus()
        image.isTemplate = true
        return image
    }
}
