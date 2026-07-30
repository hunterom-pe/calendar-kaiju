import AppKit

final class OverlayWindowManager: NSObject, NSWindowDelegate, OverlayWindowManagerDelegate {
    private var window: OverlayWindow?
    private var containerView: RainContainerView?
    private unowned let audioEngine: RainAudioEngine
    
    private(set) var isActive: Bool = false
    private(set) var rainDensity: RainDensity = .moderate
    var isThunderstormEnabled: Bool = false {
        didSet {
            containerView?.isThunderstormEnabled = isThunderstormEnabled
        }
    }
    
    init(audioEngine: RainAudioEngine) {
        self.audioEngine = audioEngine
        super.init()
    }
    
    func toggleOverlay() {
        if isActive {
            dismissOverlay()
        } else {
            presentOverlay()
        }
    }
    
    func presentOverlay() {
        guard !isActive else { return }
        
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame
        
        let overlay = OverlayWindow(contentRect: screenFrame)
        overlay.delegate = self
        
        let container = RainContainerView(frame: NSRect(origin: .zero, size: screenFrame.size), density: rainDensity)
        container.audioEngine = audioEngine
        container.isThunderstormEnabled = isThunderstormEnabled
        container.setWindSpeed(windSpeed)
        container.setMoodTint(moodTint)
        overlay.contentView = container
        
        overlay.alphaValue = 0.0
        overlay.makeKeyAndOrderFront(nil)
        
        // Hide Dock and Menu Bar
        NSApp.presentationOptions = [.hideDock, .hideMenuBar]
        
        // Fade in overlay smoothly
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.8
            overlay.animator().alphaValue = 1.0
        }
        
        // Start audio and physics engine
        audioEngine.fadeIn(duration: 0.8)
        container.start()
        
        self.window = overlay
        self.containerView = container
        self.isActive = true
    }
    
    func dismissOverlay() {
        guard isActive, let overlay = window else { return }
        
        // Fade out audio
        audioEngine.fadeOut(duration: 0.5)
        
        // Restore Dock and Menu Bar
        NSApp.presentationOptions = []
        
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.5
            overlay.animator().alphaValue = 0.0
        }, completionHandler: { [weak self] in
            overlay.orderOut(nil)
            self?.containerView?.stop()
            self?.containerView = nil
            self?.window = nil
            self?.isActive = false
        })
    }
    
    func requestDismissOverlay() {
        dismissOverlay()
    }
    
    func triggerWiperSweep() {
        containerView?.triggerWiperSweep()
    }
    
    func setRainDensity(_ density: RainDensity) {
        self.rainDensity = density
        containerView?.setRainDensity(density)
    }
    
    private(set) var windSpeed: WindSpeed = .calm
    
    func setWindSpeed(_ windSpeed: WindSpeed) {
        self.windSpeed = windSpeed
        containerView?.setWindSpeed(windSpeed)
    }
    
    private(set) var moodTint: MoodTint = .standard
    
    func setMoodTint(_ moodTint: MoodTint) {
        self.moodTint = moodTint
        containerView?.setMoodTint(moodTint)
    }
    
    func drawStencil(_ stencil: StencilType) {
        containerView?.drawStencil(stencil)
    }
}
