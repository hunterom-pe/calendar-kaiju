import AppKit

final class RainContainerView: NSView {
    private let fogWipeView: FogWipeView
    private let canvasView: RainCanvasView
    private let physicsEngine: RainPhysicsEngine
    
    private var displayTimer: Timer?
    private var lastFrameTime: Date?
    
    init(frame frameRect: NSRect, density: RainDensity) {
        self.physicsEngine = RainPhysicsEngine(bounds: frameRect, density: density)
        self.fogWipeView = FogWipeView(frame: frameRect)
        self.canvasView = RainCanvasView(frame: frameRect)
        
        super.init(frame: frameRect)
        
        self.autoresizingMask = [.width, .height]
        
        fogWipeView.frame = self.bounds
        fogWipeView.autoresizingMask = [.width, .height]
        
        canvasView.frame = self.bounds
        canvasView.autoresizingMask = [.width, .height]
        canvasView.physicsEngine = physicsEngine
        canvasView.fogWipeView = fogWipeView
        
        addSubview(fogWipeView)
        addSubview(canvasView)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        fogWipeView.frame = NSRect(origin: .zero, size: newSize)
        canvasView.frame = NSRect(origin: .zero, size: newSize)
        physicsEngine.bounds = NSRect(origin: .zero, size: newSize)
    }
    
    func start() {
        stop()
        lastFrameTime = Date()
        displayTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            self?.renderTick()
        }
    }
    
    func stop() {
        displayTimer?.invalidate()
        displayTimer = nil
    }
    
    func setRainDensity(_ density: RainDensity) {
        physicsEngine.setRainDensity(density)
    }
    
    func setWindSpeed(_ windSpeed: WindSpeed) {
        physicsEngine.windSpeed = windSpeed
    }
    
    func setMoodTint(_ moodTint: MoodTint) {
        fogWipeView.moodTint = moodTint
    }
    
    func drawStencil(_ stencil: StencilType) {
        fogWipeView.drawStencil(stencil)
        physicsEngine.wipeDroplets(at: CGPoint(x: bounds.width / 2, y: bounds.height / 2), radius: 300.0)
        canvasView.needsDisplay = true
    }
    
    var audioEngine: RainAudioEngine?
    var isThunderstormEnabled: Bool = false
    private var nextThunderTime: Date = Date().addingTimeInterval(5.0)
    
    func triggerWiperSweep() {
        canvasView.triggerWiperSweep()
    }
    
    private func renderTick() {
        let now = Date()
        let dt = now.timeIntervalSince(lastFrameTime ?? now)
        lastFrameTime = now
        
        // 1. Update Physics Engine
        physicsEngine.update(dt: dt)
        
        // 2. Regenerate Fog Mask gradually (2-3 minutes cycle)
        fogWipeView.regenerateFog(dt: dt)
        
        // 3. Update Wiper Sweep Animation
        canvasView.updateWiperAnimation(dt: dt)
        
        // 4. Thunderstorm random triggers
        if isThunderstormEnabled && now >= nextThunderTime {
            nextThunderTime = now.addingTimeInterval(Double.random(in: 7.0...18.0))
            canvasView.triggerLightningFlash()
            audioEngine?.triggerThunderRumble()
        }
        
        // 5. Render frame
        canvasView.needsDisplay = true
    }
}
