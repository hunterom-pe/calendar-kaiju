import AppKit

final class GlobalHotkeyManager {
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private let toggleHandler: () -> Void
    private let wiperHandler: () -> Void
    
    init(toggleHandler: @escaping () -> Void, wiperHandler: @escaping () -> Void) {
        self.toggleHandler = toggleHandler
        self.wiperHandler = wiperHandler
        setupMonitors()
    }
    
    deinit {
        if let gm = globalMonitor { NSEvent.removeMonitor(gm) }
        if let lm = localMonitor { NSEvent.removeMonitor(lm) }
    }
    
    private func setupMonitors() {
        // Global monitor for background execution
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.checkHotkey(event: event)
        }
        
        // Local monitor for active window execution
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if self?.checkHotkey(event: event) == true {
                return nil // Consume event to prevent macOS error beep sound
            }
            return event
        }
    }
    
    @discardableResult
    private func checkHotkey(event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags == [.command, .option] {
            if event.keyCode == 15 { // Keycode 15 is 'R'
                toggleHandler()
                return true
            } else if event.keyCode == 13 { // Keycode 13 is 'W'
                wiperHandler()
                return true
            }
        }
        return false
    }
}
