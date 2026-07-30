import AppKit

final class GlobalHotkeyManager {
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private let handler: () -> Void
    
    init(handler: @escaping () -> Void) {
        self.handler = handler
        setupMonitors()
    }
    
    deinit {
        if let gm = globalMonitor { NSEvent.removeMonitor(gm) }
        if let lm = localMonitor { NSEvent.removeMonitor(lm) }
    }
    
    private func setupMonitors() {
        // Global monitor for when app is running in background
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.checkHotkey(event: event)
        }
        
        // Local monitor for when app is active
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if self?.checkHotkey(event: event) == true {
                return nil // Consume event
            }
            return event
        }
    }
    
    @discardableResult
    private func checkHotkey(event: NSEvent) -> Bool {
        // Check Cmd + Option + R (Keycode 15 is 'R')
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags == [.command, .option] && event.keyCode == 15 {
            handler()
            return true
        }
        return false
    }
}
