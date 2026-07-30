import AppKit

final class FogWipeView: NSView {
    private let visualEffectView: NSVisualEffectView
    private let maskLayer = CALayer()
    private let tintOverlayLayer = CALayer()
    
    var moodTint: MoodTint = .standard {
        didSet {
            tintOverlayLayer.backgroundColor = moodTint.tintColor.cgColor
        }
    }
    
    private var maskWidth: Int = 0
    private var maskHeight: Int = 0
    private var maskContext: CGContext?
    private var maskPixelBuffer: [UInt8] = []
    
    // Scale factor for mask bitmap performance (2x downsample)
    private let scaleFactor: CGFloat = 2.0
    
    // Regeneration duration: 2.5 minutes = 150 seconds
    private let regenerationTime: Double = 150.0
    
    override init(frame frameRect: NSRect) {
        visualEffectView = NSVisualEffectView(frame: frameRect)
        visualEffectView.autoresizingMask = [.width, .height]
        visualEffectView.material = .hudWindow
        visualEffectView.blendingMode = .withinWindow
        visualEffectView.state = .active
        visualEffectView.alphaValue = 0.50 // 50% fog transparency as requested
        
        super.init(frame: frameRect)
        
        self.wantsLayer = true
        visualEffectView.wantsLayer = true
        
        addSubview(visualEffectView)
        self.layer?.addSublayer(tintOverlayLayer)
        tintOverlayLayer.frame = frameRect
        tintOverlayLayer.backgroundColor = moodTint.tintColor.cgColor
        
        setupMaskBitmap(size: frameRect.size)
        visualEffectView.layer?.mask = maskLayer
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        visualEffectView.frame = NSRect(origin: .zero, size: newSize)
        tintOverlayLayer.frame = NSRect(origin: .zero, size: newSize)
        setupMaskBitmap(size: newSize)
    }
    
    private func setupMaskBitmap(size: NSSize) {
        let w = max(1, Int(size.width / scaleFactor))
        let h = max(1, Int(size.height / scaleFactor))
        
        self.maskWidth = w
        self.maskHeight = h
        self.maskPixelBuffer = [UInt8](repeating: 255, count: w * h)
        
        let colorSpace = CGColorSpaceCreateDeviceGray()
        maskContext = CGContext(
            data: &maskPixelBuffer,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: w,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        )
        
        maskLayer.frame = NSRect(origin: .zero, size: size)
        updateMaskLayer()
    }
    
    func wipeAt(point: NSPoint, radius: CGFloat) {
        guard let ctx = maskContext else { return }
        
        let scaledX = point.x / scaleFactor
        // Convert AppKit bottom-left coords to context top-left or bottom-left depending on setup
        let scaledY = point.y / scaleFactor
        let scaledRadius = radius / scaleFactor
        
        ctx.saveGState()
        ctx.setFillColor(gray: 0.0, alpha: 1.0)
        let wipeRect = CGRect(
            x: scaledX - scaledRadius,
            y: scaledY - scaledRadius,
            width: scaledRadius * 2,
            height: scaledRadius * 2
        )
        ctx.fillEllipse(in: wipeRect)
        ctx.restoreGState()
        
        updateMaskLayer()
    }
    
    func drawStencil(_ stencil: StencilType) {
        guard let ctx = maskContext else { return }
        let centerX = CGFloat(maskWidth) / 2.0
        let centerY = CGFloat(maskHeight) / 2.0
        
        ctx.saveGState()
        ctx.setFillColor(gray: 0.0, alpha: 1.0)
        ctx.setStrokeColor(gray: 0.0, alpha: 1.0)
        ctx.setLineWidth(22.0 / scaleFactor)
        ctx.setLineCap(.round)
        
        switch stencil {
        case .heart:
            let path = CGMutablePath()
            let s: CGFloat = 80.0 / scaleFactor
            path.move(to: CGPoint(x: centerX, y: centerY - s * 0.8))
            path.addCurve(to: CGPoint(x: centerX - s * 1.4, y: centerY + s * 0.5),
                           control1: CGPoint(x: centerX - s * 0.7, y: centerY - s * 1.5),
                           control2: CGPoint(x: centerX - s * 1.4, y: centerY - s * 0.3))
            path.addCurve(to: CGPoint(x: centerX, y: centerY + s * 1.8),
                           control1: CGPoint(x: centerX - s * 1.4, y: centerY + s * 1.2),
                           control2: CGPoint(x: centerX - s * 0.4, y: centerY + s * 1.6))
            path.addCurve(to: CGPoint(x: centerX + s * 1.4, y: centerY + s * 0.5),
                           control1: CGPoint(x: centerX + s * 0.4, y: centerY + s * 1.6),
                           control2: CGPoint(x: centerX + s * 1.4, y: centerY + s * 1.2))
            path.addCurve(to: CGPoint(x: centerX, y: centerY - s * 0.8),
                           control1: CGPoint(x: centerX + s * 1.4, y: centerY - s * 0.3),
                           control2: CGPoint(x: centerX + s * 0.7, y: centerY - s * 1.5))
            ctx.addPath(path)
            ctx.strokePath()
            
        case .smiley:
            let r: CGFloat = 85.0 / scaleFactor
            ctx.strokeEllipse(in: CGRect(x: centerX - r, y: centerY - r, width: r * 2, height: r * 2))
            let eyeR: CGFloat = 9.0 / scaleFactor
            ctx.fillEllipse(in: CGRect(x: centerX - r * 0.4 - eyeR, y: centerY + r * 0.25 - eyeR, width: eyeR * 2, height: eyeR * 2))
            ctx.fillEllipse(in: CGRect(x: centerX + r * 0.4 - eyeR, y: centerY + r * 0.25 - eyeR, width: eyeR * 2, height: eyeR * 2))
            let smilePath = CGMutablePath()
            smilePath.addArc(center: CGPoint(x: centerX, y: centerY + r * 0.05), radius: r * 0.55, startAngle: CGFloat.pi * 1.15, endAngle: CGFloat.pi * 1.85, clockwise: false)
            ctx.addPath(smilePath)
            ctx.strokePath()
            
        case .coffee:
            let w: CGFloat = 100.0 / scaleFactor
            let h: CGFloat = 115.0 / scaleFactor
            ctx.stroke(CGRect(x: centerX - w / 2, y: centerY - h / 2, width: w, height: h))
            ctx.strokeEllipse(in: CGRect(x: centerX + w / 2 - 5.0, y: centerY - 20.0, width: 40.0 / scaleFactor, height: 50.0 / scaleFactor))
            for offset in [-22.0, 0.0, 22.0] {
                let steam = CGMutablePath()
                let sx = centerX + offset / scaleFactor
                steam.move(to: CGPoint(x: sx, y: centerY + h / 2 + 10.0))
                steam.addQuadCurve(to: CGPoint(x: sx, y: centerY + h / 2 + 45.0), control: CGPoint(x: sx + 12.0, y: centerY + h / 2 + 25.0))
                ctx.addPath(steam)
                ctx.strokePath()
            }
        }
        
        ctx.restoreGState()
        updateMaskLayer()
    }
    
    func wipeVerticalBand(x: CGFloat, width: CGFloat) {
        guard let ctx = maskContext else { return }
        let scaledX = x / scaleFactor
        let scaledWidth = width / scaleFactor
        ctx.saveGState()
        ctx.setFillColor(gray: 0.0, alpha: 1.0)
        ctx.fill(CGRect(x: scaledX - scaledWidth / 2, y: 0, width: scaledWidth, height: CGFloat(maskHeight)))
        ctx.restoreGState()
        updateMaskLayer()
    }
    
    func regenerateFog(dt: Double) {
        guard maskWidth > 0, maskHeight > 0 else { return }
        
        // Amount to fog back up per second: 255.0 / 150.0 ≈ 1.7 units per sec
        let step = UInt8(clamping: Int(255.0 * (dt / regenerationTime)))
        if step == 0 { return }
        
        var modified = false
        let total = maskWidth * maskHeight
        for i in 0..<total {
            let val = maskPixelBuffer[i]
            if val < 255 {
                let newVal = min(255, Int(val) + Int(step))
                maskPixelBuffer[i] = UInt8(newVal)
                modified = true
            }
        }
        
        if modified {
            updateMaskLayer()
        }
    }
    
    private func updateMaskLayer() {
        guard let image = maskContext?.makeImage() else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        maskLayer.contents = image
        CATransaction.commit()
    }
}
