import Foundation

/// Tool modes available in the left sidebar.
enum ToolMode: String, CaseIterable, Identifiable {
    case rectSelect
    case polygonMask
    case pan
    case editNode

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rectSelect:  return "Rectangle"
        case .polygonMask: return "Polygon Mask"
        case .pan:         return "Pan"
        case .editNode:    return "Edit Nodes"
        }
    }

    var systemImage: String {
        switch self {
        case .rectSelect:  return "rectangle.dashed"
        case .polygonMask: return "lasso"
        case .pan:         return "hand.draw"
        case .editNode:    return "point.3.connected.trianglepath.dotted"
        }
    }

    var shortcut: Character? {
        switch self {
        case .rectSelect:  return "r"
        case .polygonMask: return "p"
        case .pan:         return "h"
        case .editNode:    return "e"
        }
    }
}
