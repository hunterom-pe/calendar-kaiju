import Foundation

enum RainDensity: String, CaseIterable {
    case light = "Light"
    case moderate = "Moderate"
    case heavy = "Heavy Downpour"
    
    var displayName: String { rawValue }
    
    var targetDropCount: Int {
        switch self {
        case .light: return 200
        case .moderate: return 550
        case .heavy: return 1200
        }
    }
    
    var spawnRate: Double {
        switch self {
        case .light: return 3.0
        case .moderate: return 8.0
        case .heavy: return 22.0
        }
    }
}
