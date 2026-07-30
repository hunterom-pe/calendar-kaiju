import AppKit

/// Transparent borderless NSWindow covering the entire screen display height.
/// Configured with ignoresMouseEvents = true and level = .statusBar
/// so Lizzie can stomp across any height (top, middle, bottom) of the screen without blocking clicks.
final class OverlayWindow: NSWindow {
    
    let stompView: StompOverlayView
    
    init() {
        let screenFrame = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        stompView = StompOverlayView(frame: NSRect(origin: .zero, size: screenFrame.size))
        
        super.init(
            contentRect: screenFrame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        
        self.level = .statusBar
        self.backgroundColor = .clear
        self.isOpaque = false
        self.hasShadow = false
        self.ignoresMouseEvents = true
        self.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        self.contentView = stompView
    }
    
    /// Trigger Lizzie to perform a stomp sequence
    func triggerStomp(mode: StompOverlayView.StompMode) {
        if let screenFrame = NSScreen.main?.frame {
            self.setFrame(screenFrame, display: true)
            stompView.frame = NSRect(origin: .zero, size: screenFrame.size)
        }
        
        self.orderFrontRegardless()
        stompView.startStomp(mode: mode)
    }
}
