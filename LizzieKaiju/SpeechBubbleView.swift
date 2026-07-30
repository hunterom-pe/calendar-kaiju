import AppKit

/// A custom NSView that renders a retro 8-bit pixelated speech bubble.
final class SpeechBubbleView: NSView {
    
    var text: String = "" {
        didSet {
            needsDisplay = true
            invalidateIntrinsicContentSize()
        }
    }
    
    private let font = NSFont(name: "Courier-Bold", size: 14) ?? NSFont.monospacedSystemFont(ofSize: 14, weight: .bold)
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
    }
    
    override var isFlipped: Bool {
        return false // Standard AppKit Y-up coordinate space
    }
    
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        context.setShouldAntialias(false) // Pixel-perfect rendering
        
        let tailHeight: CGFloat = 12.0
        let borderPadding: CGFloat = 4.0
        
        let bubbleFrame = CGRect(
            x: borderPadding,
            y: tailHeight + borderPadding,
            width: bounds.width - (borderPadding * 2),
            height: bounds.height - tailHeight - (borderPadding * 2)
        )
        
        // 1. Draw Outer Black Pixel Border
        NSColor.black.setFill()
        let outerBorderRect = bubbleFrame.insetBy(dx: -3, dy: -3)
        context.fill(outerBorderRect)
        
        // Tail outer black polygon (pointing down at center x)
        let tailCenterX = bounds.width / 2.0
        let tailPathOuter = CGMutablePath()
        tailPathOuter.move(to: CGPoint(x: tailCenterX - 10, y: tailHeight + borderPadding))
        tailPathOuter.addLine(to: CGPoint(x: tailCenterX + 10, y: tailHeight + borderPadding))
        tailPathOuter.addLine(to: CGPoint(x: tailCenterX - 2, y: 0))
        tailPathOuter.closeSubpath()
        context.addPath(tailPathOuter)
        context.fillPath()
        
        // 2. Draw Inner White Bubble Fill
        NSColor.white.setFill()
        context.fill(bubbleFrame)
        
        // Tail inner white fill
        let tailPathInner = CGMutablePath()
        tailPathInner.move(to: CGPoint(x: tailCenterX - 7, y: tailHeight + borderPadding + 1))
        tailPathInner.addLine(to: CGPoint(x: tailCenterX + 7, y: tailHeight + borderPadding + 1))
        tailPathInner.addLine(to: CGPoint(x: tailCenterX - 2, y: 3))
        tailPathInner.closeSubpath()
        context.addPath(tailPathInner)
        context.fillPath()
        
        // 3. Draw Monospace Retro Text
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black,
            .paragraphStyle: paragraphStyle
        ]
        
        let attributedString = NSAttributedString(string: text, attributes: attributes)
        let textSize = attributedString.size()
        
        let textRect = CGRect(
            x: bubbleFrame.minX + (bubbleFrame.width - textSize.width) / 2.0,
            y: bubbleFrame.minY + (bubbleFrame.height - textSize.height) / 2.0,
            width: textSize.width,
            height: textSize.height
        )
        
        attributedString.draw(in: textRect)
        context.restoreGState()
    }
    
    static func calculatedSize(for text: String) -> NSSize {
        let font = NSFont(name: "Courier-Bold", size: 14) ?? NSFont.monospacedSystemFont(ofSize: 14, weight: .bold)
        let attributes: [NSAttributedString.Key: Any] = [.font: font]
        let textSize = (text as NSString).size(withAttributes: attributes)
        
        let horizontalPadding: CGFloat = 28.0
        let verticalPadding: CGFloat = 20.0
        let tailHeight: CGFloat = 12.0
        
        return NSSize(
            width: ceil(textSize.width + horizontalPadding),
            height: ceil(textSize.height + verticalPadding + tailHeight)
        )
    }
}
