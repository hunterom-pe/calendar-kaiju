import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusMenuController: StatusMenuController!
    private var overlayWindowManager: OverlayWindowManager!
    private var rainAudioEngine: RainAudioEngine!
    private var globalHotkeyManager: GlobalHotkeyManager!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Initialize Audio Engine
        rainAudioEngine = RainAudioEngine()
        
        // Initialize Overlay Window Manager
        overlayWindowManager = OverlayWindowManager(audioEngine: rainAudioEngine)
        
        // Initialize Status Menu in Menu Bar
        statusMenuController = StatusMenuController(overlayWindowManager: overlayWindowManager, audioEngine: rainAudioEngine)
        
        // Initialize Global Hotkeys (Cmd + Option + R for toggle, Cmd + Option + W for wiper)
        globalHotkeyManager = GlobalHotkeyManager(
            toggleHandler: { [weak self] in
                self?.overlayWindowManager.toggleOverlay()
            },
            wiperHandler: { [weak self] in
                self?.overlayWindowManager.triggerWiperSweep()
            }
        )
        
        // Immediately present the full-screen rain overlay on launch so the user sees the effect right away!
        overlayWindowManager.presentOverlay()
        
        print("GlassWindow initialized and active.")
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        rainAudioEngine.stop()
    }
}
