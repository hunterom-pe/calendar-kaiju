import AppKit

enum MoodTint: String, CaseIterable {
    case standard = "Standard Frosted Glass"
    case cyberpunk = "Neon Cyberpunk"
    case goldenHour = "Golden Hour Amber"
    case midnight = "Midnight Obsidian"
    
    var displayName: String { rawValue }
    
    var tintColor: NSColor {
        switch self {
        case .standard:
            return NSColor.white.withAlphaComponent(0.08)
        case .cyberpunk:
            return NSColor(red: 0.45, green: 0.15, blue: 0.75, alpha: 0.22)
        case .goldenHour:
            return NSColor(red: 0.90, green: 0.45, blue: 0.12, alpha: 0.22)
        case .midnight:
            return NSColor(red: 0.04, green: 0.04, blue: 0.14, alpha: 0.38)
        }
    }
}
