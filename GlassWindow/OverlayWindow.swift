import AppKit

final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        
        self.level = .screenSaver
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = false
        self.ignoresMouseEvents = false
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenDisallowsTiling, .stationary]
        self.acceptsMouseMovedEvents = true
    }
    
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // ESC key
            if let windowManager = self.delegate as? OverlayWindowManagerDelegate {
                windowManager.requestDismissOverlay()
            }
        } else {
            super.keyDown(with: event)
        }
    }
}

protocol OverlayWindowManagerDelegate: AnyObject {
    func requestDismissOverlay()
}
