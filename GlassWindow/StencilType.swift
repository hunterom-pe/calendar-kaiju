import Foundation

enum StencilType: String, CaseIterable {
    case heart = "Heart Stencil"
    case smiley = "Smiley Face"
    case coffee = "Coffee Cup"
    
    var displayName: String { rawValue }
}
