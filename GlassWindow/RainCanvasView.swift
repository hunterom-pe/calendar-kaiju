import AppKit

final class RainCanvasView: NSView {
    var physicsEngine: RainPhysicsEngine?
    weak var fogWipeView: FogWipeView?
    
    // Cursor wipe radius (Finger on Glass effect)
    private let wipeRadius: CGFloat = 55.0
    private var trackingArea: NSTrackingArea?
    private var mouseMonitor: Any?
    private var lightningAlpha: CGFloat = 0.0
    private var wiperProgress: CGFloat = -1.0 // -1 means inactive
    
    func triggerLightningFlash() {
        lightningAlpha = 0.8
    }
    
    func triggerWiperSweep() {
        wiperProgress = 0.0
    }
    
    func updateWiperAnimation(dt: Double) {
        guard wiperProgress >= 0 else { return }
        wiperProgress += CGFloat(dt / 1.1) // 1.1 second sweep duration
        let currentX = bounds.width * wiperProgress
        fogWipeView?.wipeVerticalBand(x: currentX, width: 100.0)
        physicsEngine?.wipeDroplets(at: CGPoint(x: currentX, y: bounds.height / 2), radius: bounds.height)
        if wiperProgress >= 1.1 {
            wiperProgress = -1.0
        }
    }
    
    override var isFlipped: Bool { false } // AppKit bottom-left standard
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        self.wantsLayer = true
        self.layer?.drawsAsynchronously = true
        setupTrackingArea()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    deinit {
        if let monitor = mouseMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }
    
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        setupMouseMonitoring()
    }
    
    override func hitTest(_ aPoint: NSPoint) -> NSView? {
        return self
    }
    
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        setupTrackingArea()
    }
    
    private func setupTrackingArea() {
        if let existing = trackingArea {
            removeTrackingArea(existing)
        }
        let options: NSTrackingArea.Options = [
            .mouseMoved,
            .mouseEnteredAndExited,
            .activeInActiveApp,
            .activeAlways,
            .inVisibleRect
        ]
        let newArea = NSTrackingArea(rect: self.bounds, options: options, owner: self, userInfo: nil)
        addTrackingArea(newArea)
        self.trackingArea = newArea
    }
    
    private func setupMouseMonitoring() {
        if let monitor = mouseMonitor {
            NSEvent.removeMonitor(monitor)
            self.mouseMonitor = nil
        }
        
        // Monitor all local mouse movements, drags, and clicks across window
        mouseMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .leftMouseDown]) { [weak self] event in
            guard let self = self, self.window != nil else { return event }
            let location = self.convert(event.locationInWindow, from: nil)
            if self.bounds.contains(location) {
                self.performWipe(at: location)
            }
            return event
        }
    }
    
    // Direct AppKit Mouse Event Handlers
    override func mouseDown(with event: NSEvent) {
        handleWipe(at: event)
    }
    
    override func mouseDragged(with event: NSEvent) {
        handleWipe(at: event)
    }
    
    override func mouseMoved(with event: NSEvent) {
        handleWipe(at: event)
    }
    
    private func handleWipe(at event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)
        performWipe(at: location)
    }
    
    private func performWipe(at location: CGPoint) {
        fogWipeView?.wipeAt(point: location, radius: wipeRadius)
        physicsEngine?.wipeDroplets(at: location, radius: wipeRadius)
        needsDisplay = true
    }
    
    override func draw(_ dirtyRect: CGRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext, let engine = physicsEngine else { return }
        
        ctx.saveGState()
        
        // 0. Render Lightning Flash
        if lightningAlpha > 0 {
            ctx.setFillColor(NSColor.white.withAlphaComponent(lightningAlpha * 0.75).cgColor)
            ctx.fill(dirtyRect)
            lightningAlpha = max(0, lightningAlpha - 0.05)
        }
        
        // 1. Render streaks left by sliding drops
        for streak in engine.streaks {
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(streak.opacity * 0.45).cgColor)
            ctx.setLineWidth(streak.width)
            ctx.setLineCap(.round)
            ctx.move(to: streak.startPoint)
            ctx.addLine(to: streak.endPoint)
            ctx.strokePath()
        }
        
        // 2. Render water droplets with realistic glass optics
        for drop in engine.drops {
            let p = drop.position
            let r = drop.radius
            let dropRect = CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)
            
            // Drop Shadow
            ctx.setFillColor(NSColor.black.withAlphaComponent(0.3).cgColor)
            let shadowRect = dropRect.offsetBy(dx: 0.5, dy: -1.0)
            ctx.fillEllipse(in: shadowRect)
            
            // Base droplet body (water refraction)
            ctx.setFillColor(NSColor(white: 0.2, alpha: 0.25).cgColor)
            ctx.fillEllipse(in: dropRect)
            
            // Specular Top-Left Highlight
            let highlightRadius = r * 0.45
            let highlightRect = CGRect(
                x: p.x - r * 0.4,
                y: p.y + r * 0.2,
                width: highlightRadius,
                height: highlightRadius
            )
            ctx.setFillColor(NSColor.white.withAlphaComponent(0.85).cgColor)
            ctx.fillEllipse(in: highlightRect)
            
            // Bottom-Right Caustic Glare
            if r > 3.0 {
                let causticRadius = r * 0.5
                let causticRect = CGRect(
                    x: p.x + r * 0.1,
                    y: p.y - r * 0.5,
                    width: causticRadius,
                    height: causticRadius * 0.6
                )
                ctx.setFillColor(NSColor.white.withAlphaComponent(0.4).cgColor)
                ctx.fillEllipse(in: causticRect)
            }
            
            // Outer droplet glass rim
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.35).cgColor)
            ctx.setLineWidth(0.75)
            ctx.strokeEllipse(in: dropRect)
        }
        
        // 3. Render Animated Wiper Blade Sweep
        if wiperProgress >= 0 && wiperProgress <= 1.0 {
            let currentX = bounds.width * wiperProgress
            
            // Wiper rubber blade line
            ctx.setStrokeColor(NSColor(white: 0.15, alpha: 0.95).cgColor)
            ctx.setLineWidth(14.0)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: currentX, y: 0))
            ctx.addLine(to: CGPoint(x: currentX + 30.0, y: bounds.height))
            ctx.strokePath()
            
            // Wiper metal arm highlight
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.6).cgColor)
            ctx.setLineWidth(3.0)
            ctx.move(to: CGPoint(x: currentX - 2.0, y: 0))
            ctx.addLine(to: CGPoint(x: currentX + 28.0, y: bounds.height))
            ctx.strokePath()
        }
        
        ctx.restoreGState()
    }
}
