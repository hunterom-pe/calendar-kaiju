import AppKit

/// Procedurally renders authentic 8-bit Arcade Rampage Lizzie pixel art.
/// Built directly with AppKit coordinate system (X: 0..31 left to right, Y: 0..31 bottom to top)
/// to ensure perfect proportions without Y-inversion distortion.
final class LizzieSpriteRenderer {
    
    enum FrameType {
        case walk1
        case walk2
        case roar
        case idle
        case menuIcon
    }
    
    // Rampage Lizzie Palette:
    private static let bodyGreen   = NSColor(red: 0.13, green: 0.70, blue: 0.30, alpha: 1.0) // #21B24C Rampage Green
    private static let darkGreen   = NSColor(red: 0.05, green: 0.38, blue: 0.15, alpha: 1.0) // #0D6126 Shadow/Outline
    private static let limeGreen   = NSColor(red: 0.40, green: 0.92, blue: 0.48, alpha: 1.0) // #66EB7A Highlight
    private static let bellyYellow = NSColor(red: 1.00, green: 0.93, blue: 0.40, alpha: 1.0) // #FFED66 Belly Plate
    private static let spineYellow = NSColor(red: 1.00, green: 0.84, blue: 0.00, alpha: 1.0) // #FFD700 Yellow Spines
    private static let eyeRed      = NSColor(red: 1.00, green: 0.10, blue: 0.25, alpha: 1.0) // #FF1A40 Red Eye/Mouth
    private static let whiteClaw   = NSColor.white
    
    /// Renders an NSImage for Arcade Rampage Lizzie at target size.
    static func render(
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
        
        // Helper to draw a pixel cell at 32x32 grid coordinates (x: 0..31 left->right, y: 0..31 bottom->top)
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
        
        // -------------------------------------------------------------
        // DRAW ARCADE RAMPAGE LIZZIE
        // -------------------------------------------------------------
        
        // 1. TAIL (Curves behind on left)
        fillRect(x: 0, y: 3, w: 3, h: 3, darkGreen)
        fillRect(x: 1, y: 4, w: 3, h: 2, bodyGreen)
        fillRect(x: 3, y: 4, w: 4, h: 4, bodyGreen)
        fillRect(x: 6, y: 5, w: 4, h: 5, bodyGreen)
        
        // Yellow spines along tail top
        pixel(1, 6, spineYellow)
        pixel(3, 8, spineYellow)
        pixel(5, 9, spineYellow)
        pixel(7, 10, spineYellow)
        
        // 2. DORSAL SPINES (Yellow jagged spikes along back)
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
        
        // 3. MAIN BODY TORSO & BACK
        fillRect(x: 8, y: 7, w: 10, h: 16, bodyGreen)
        fillRect(x: 6, y: 11, w: 6, h: 12, bodyGreen)
        fillRect(x: 8, y: 22, w: 11, h: 4, bodyGreen)
        
        // Dark Green shading along back outline
        for y in 7...25 {
            pixel(8, y, darkGreen)
        }
        
        // Lime highlights along body
        fillRect(x: 11, y: 12, w: 2, h: 8, limeGreen)
        
        // 4. BELLY PLATES (Segmented yellow armor on front chest)
        fillRect(x: 17, y: 8, w: 4, h: 12, bellyYellow)
        // Horizontal belly plate lines
        for by in [10, 13, 16, 19] {
            fillRect(x: 17, y: by, w: 4, h: 1, darkGreen)
        }
        
        // 5. LEGS & FEET
        let isWalk1 = (frame == .walk1)
        let isWalk2 = (frame == .walk2)
        
        // Left Leg
        let leftLegX = 7
        let leftLegY = isWalk1 ? 1 : 0
        fillRect(x: leftLegX, y: leftLegY + 2, w: 5, h: 6, bodyGreen)
        fillRect(x: leftLegX - 1, y: leftLegY, w: 7, h: 2, bodyGreen)
        // White Claws
        pixel(leftLegX + 4, leftLegY, whiteClaw)
        pixel(leftLegX + 5, leftLegY, whiteClaw)
        pixel(leftLegX + 6, leftLegY, whiteClaw)
        
        // Right Leg
        let rightLegX = 15
        let rightLegY = isWalk2 ? 1 : 0
        fillRect(x: rightLegX, y: rightLegY + 2, w: 5, h: 6, bodyGreen)
        fillRect(x: rightLegX - 1, y: rightLegY, w: 7, h: 2, bodyGreen)
        // White Claws
        pixel(rightLegX + 4, rightLegY, whiteClaw)
        pixel(rightLegX + 5, rightLegY, whiteClaw)
        pixel(rightLegX + 6, rightLegY, whiteClaw)
        
        // 6. ARMS & CLAWS (Extended forward)
        // Lower Arm
        fillRect(x: 20, y: 13, w: 5, h: 3, bodyGreen)
        pixel(25, 13, whiteClaw)
        pixel(25, 14, whiteClaw)
        pixel(26, 13, whiteClaw)
        
        // Upper Arm
        let upperArmY = (frame == .roar) ? 18 : 16
        fillRect(x: 21, y: upperArmY, w: 5, h: 3, bodyGreen)
        pixel(26, upperArmY, whiteClaw)
        pixel(26, upperArmY + 1, whiteClaw)
        pixel(27, upperArmY, whiteClaw)
        
        // 7. HEAD & SNOUT
        fillRect(x: 10, y: 24, w: 12, h: 7, bodyGreen)
        fillRect(x: 13, y: 22, w: 11, h: 6, bodyGreen)
        fillRect(x: 16, y: 21, w: 10, h: 5, bodyGreen)
        
        // Lime highlight on top of head
        fillRect(x: 12, y: 29, w: 8, h: 2, limeGreen)
        
        // Eye (Red with white pupil)
        fillRect(x: 18, y: 26, w: 3, h: 3, eyeRed)
        pixel(19, 27, whiteClaw)
        
        // Nostril
        pixel(24, 25, darkGreen)
        
        // Mouth & Teeth
        if frame == .roar {
            // Wide open roar mouth
            fillRect(x: 21, y: 21, w: 6, h: 4, eyeRed)
            // Upper teeth
            pixel(22, 25, whiteClaw)
            pixel(24, 25, whiteClaw)
            pixel(26, 25, whiteClaw)
            // Lower teeth
            pixel(22, 21, whiteClaw)
            pixel(24, 21, whiteClaw)
            pixel(26, 21, whiteClaw)
        } else {
            // Closed / smiling jaw with sharp white fangs
            fillRect(x: 21, y: 22, w: 6, h: 2, darkGreen)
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
