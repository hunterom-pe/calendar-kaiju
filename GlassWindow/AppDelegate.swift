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
        
        // Initialize Global Hotkey (Cmd + Option + R)
        globalHotkeyManager = GlobalHotkeyManager { [weak self] in
            self?.overlayWindowManager.toggleOverlay()
        }
        
        // Immediately present the full-screen rain overlay on launch so the user sees the effect right away!
        overlayWindowManager.presentOverlay()
        
        print("GlassWindow initialized and active.")
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        rainAudioEngine.stop()
    }
}
