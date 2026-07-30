import Foundation
import ServiceManagement

/// Manages enabling/disabling macOS Launch at Login using SMAppService.
final class LaunchAtLoginManager {
    static let shared = LaunchAtLoginManager()
    
    private init() {}
    
    var isEnabled: Bool {
        get {
            if #available(macOS 13.0, *) {
                return SMAppService.mainApp.status == .enabled
            }
            return UserDefaults.standard.bool(forKey: "LizzieLaunchAtLogin")
        }
        set {
            if #available(macOS 13.0, *) {
                do {
                    if newValue {
                        try SMAppService.mainApp.register()
                        print("[Lizzie] Registered for Launch at Login.")
                    } else {
                        try SMAppService.mainApp.unregister()
                        print("[Lizzie] Unregistered from Launch at Login.")
                    }
                } catch {
                    print("[Lizzie] Launch at login registration status update: \(error.localizedDescription)")
                }
            } else {
                UserDefaults.standard.set(newValue, forKey: "LizzieLaunchAtLogin")
            }
        }
    }
}
