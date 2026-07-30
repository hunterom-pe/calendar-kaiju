import Foundation

enum WindSpeed: String, CaseIterable {
    case calm = "Calm (Vertical)"
    case breeze = "Gentle Breeze"
    case stormy = "Stormy Wind"
    
    var displayName: String { rawValue }
    
    var windX: CGFloat {
        switch self {
        case .calm: return 0.0
        case .breeze: return 40.0
        case .stormy: return 120.0
        }
    }
}
