import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    
    private var statusMenuController: StatusMenuController!
    private var overlayWindow: OverlayWindow!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        print("[Lizzie] Lizzie Kaiju application started.")
        
        // 1. Initialize Overlay Window
        overlayWindow = OverlayWindow()
        
        // 2. Initialize Menu Bar Controller
        statusMenuController = StatusMenuController()
        
        // 3. Connect Status Menu Callbacks
        statusMenuController.onSummonSayHi = { [weak self] in
            print("[Lizzie] Manual 'Say Hi' requested from menu.")
            self?.overlayWindow.triggerStomp(mode: .sayHi)
        }
        
        statusMenuController.onTestMeetingAlert = {
            print("[Lizzie] Manual 'Test Meeting Alert' requested from menu.")
            CalendarMonitor.shared.triggerTestMeetingAlert()
        }
        
        // 4. Connect Global Hotkey Callback (Cmd + Option + L)
        GlobalHotkeyManager.shared.onSayHiTriggered = { [weak self] in
            print("[Lizzie] Global hotkey Cmd + Option + L triggered.")
            self?.overlayWindow.triggerStomp(mode: .sayHi)
        }
        GlobalHotkeyManager.shared.registerHotkey()
        
        // 5. Connect Calendar Event Callback
        CalendarMonitor.shared.onUpcomingMeetingDetected = { [weak self] startTime, title in
            print("[Lizzie] Upcoming calendar meeting detected: \(title) at \(startTime)")
            self?.overlayWindow.triggerStomp(mode: .meetingAlert(time: startTime, title: title))
        }
        
        // 6. Start Calendar Monitor Polling Engine
        CalendarMonitor.shared.startMonitoring()
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        GlobalHotkeyManager.shared.unregisterHotkey()
    }
}
