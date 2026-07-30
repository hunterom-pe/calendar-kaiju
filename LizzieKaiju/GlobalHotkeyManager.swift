import Foundation
import Carbon

/// GlobalHotkeyManager handles registering system-wide hotkeys (Cmd + Option + L)
/// using the macOS Carbon EventHotKey API. This works system-wide without requiring
/// Accessibility permissions.
final class GlobalHotkeyManager {
    static let shared = GlobalHotkeyManager()
    
    var onSayHiTriggered: (() -> Void)?
    
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    
    private init() {}
    
    /// Registers the global hotkey (Cmd + Option + L)
    func registerHotkey() {
        // Carbon virtual key code for 'L' is 37
        let kVK_ANSI_L: UInt32 = 0x25
        
        let hotKeyID = EventHotKeyID(signature: OSType(0x4C5A4945), id: 1) // 'LZIE'
        let modifiers = UInt32(cmdKey | optionKey)
        
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        
        // C-compatible callback wrapper
        let handlerProc: EventHandlerUPP = { _, eventRef, userData in
            guard let eventRef = eventRef else { return noErr }
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                eventRef,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )
            
            if status == noErr && hotKeyID.id == 1 {
                DispatchQueue.main.async {
                    GlobalHotkeyManager.shared.onSayHiTriggered?()
                }
            }
            return noErr
        }
        
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            handlerProc,
            1,
            &eventType,
            nil,
            &eventHandlerRef
        )
        
        if status == noErr {
            RegisterEventHotKey(
                kVK_ANSI_L,
                modifiers,
                hotKeyID,
                GetApplicationEventTarget(),
                0,
                &hotKeyRef
            )
            print("[Lizzie] Global hotkey Cmd + Option + L registered successfully.")
        } else {
            print("[Lizzie] Failed to register global hotkey. Error code: \(status)")
        }
    }
    
    func unregisterHotkey() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
        if let handler = eventHandlerRef {
            RemoveEventHandler(handler)
            eventHandlerRef = nil
        }
    }
    
    deinit {
        unregisterHotkey()
    }
}
