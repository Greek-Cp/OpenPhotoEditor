import Foundation

struct EffectSettings: Equatable {
    enum Mode: String, CaseIterable, Identifiable {
        case blurSelected
        case blurOutside
        var id: String { rawValue }

        var title: String {
            switch self {
            case .blurSelected: return "Blur Selected"
            case .blurOutside:  return "Blur Outside"
            }
        }
    }

    var blurAmount: Double = 24.0     // CI radius in pixels, 0...100
    var feather: Double = 8.0         // Edge softness in pixels, 0...64
    var mode: Mode = .blurSelected

    static let `default` = EffectSettings()
}
