import AppKit
import SwiftUI

/// Translates pointer interactions on the canvas into selection mutations.
///
/// This is intentionally not an `ObservableObject`: the CanvasView owns an
/// instance as `@State` and we mutate the shared `EditorState`. Keeping the
/// controller outside of SwiftUI's observation graph lets us do per-frame
/// hit-testing without cascades of body re-evaluation.
@MainActor
final class SelectionController {

    /// Radius (in image pixels — not screen points) around a handle that
    /// qualifies as a hit.
    private let handleHitRadius: CGFloat = 10

    /// Interaction modes the controller is currently performing.
    enum DragMode {
        case none
        case drawingRect(origin: CGPoint)
        case movingHandle(index: Int)
        case movingShape(lastPoint: CGPoint)
    }

    private var drag: DragMode = .none

    // MARK: - Pointer events

    /// Called on `.onEnded(_:)` of a SwiftUI tap (translated to image coords).
    func pointerTap(at p: CGPoint, state: EditorState) {
        switch state.activeTool {
        case .polygonMask:
            addPolygonPoint(p, state: state)
        case .rectSelect, .pan, .editNode:
            // A simple tap in these tools does not mutate selection.
            break
        }
    }

    func pointerDoubleTap(at p: CGPoint, state: EditorState) {
        if state.activeTool == .polygonMask {
            closePolygon(state: state)
        }
    }

    /// Called on drag change. `start` is the initial point in image coords,
    /// `current` is the current one.
    func dragChanged(start: CGPoint, current: CGPoint, state: EditorState) {
        switch state.activeTool {
        case .rectSelect:
            handleRectDrag(start: start, current: current, state: state)
        case .editNode:
            handleEditDrag(start: start, current: current, state: state)
        case .polygonMask:
            // Polygon uses taps, not drags; tolerate tiny drags as taps on end.
            break
        case .pan:
            break
        }
    }

    func dragEnded(state: EditorState) {
        drag = .none
    }

    // MARK: - Rectangle

    private func handleRectDrag(start: CGPoint, current: CGPoint, state: EditorState) {
        let rect = CGRect(
            x: min(start.x, current.x),
            y: min(start.y, current.y),
            width: abs(current.x - start.x),
            height: abs(current.y - start.y)
        )
        state.selection = .rectangle(rect)
    }

    // MARK: - Polygon

    private func addPolygonPoint(_ p: CGPoint, state: EditorState) {
        switch state.selection {
        case .polygon(var pts, let closed) where !closed:
            // If the user clicked near the first point → close the shape.
            if let first = pts.first,
               pts.count >= 3,
               hypot(first.x - p.x, first.y - p.y) <= handleHitRadius {
                state.selection = .polygon(points: pts, closed: true)
                state.polygonInProgress = false
                return
            }
            pts.append(p)
            state.selection = .polygon(points: pts, closed: false)
            state.polygonInProgress = true
        case .polygon(_, true):
            // Already closed → start a brand new polygon.
            state.selection = .polygon(points: [p], closed: false)
            state.polygonInProgress = true
        default:
            state.selection = .polygon(points: [p], closed: false)
            state.polygonInProgress = true
        }
    }

    func closePolygon(state: EditorState) {
        if case .polygon(let pts, false) = state.selection, pts.count >= 3 {
            state.selection = .polygon(points: pts, closed: true)
            state.polygonInProgress = false
        }
    }

    // MARK: - Edit (move handles / body)

    private func handleEditDrag(start: CGPoint, current: CGPoint, state: EditorState) {
        guard let shape = state.selection else { return }

        // Lock in the drag target on first change.
        if case .none = drag {
            drag = classifyHit(start: start, shape: shape)
        }

        switch drag {
        case .movingHandle(let index):
            state.selection = shape.movingNode(at: index, to: current)
        case .movingShape(let lastPoint):
            let delta = CGSize(width: current.x - lastPoint.x, height: current.y - lastPoint.y)
            state.selection = shape.offset(by: delta)
            drag = .movingShape(lastPoint: current)
        default:
            break
        }
    }

    private func classifyHit(start: CGPoint, shape: SelectionShape) -> DragMode {
        for (idx, h) in shape.handles().enumerated() {
            if hypot(h.x - start.x, h.y - start.y) <= handleHitRadius {
                return .movingHandle(index: idx)
            }
        }
        // Body hit?
        if shape.cgPath().contains(start) {
            return .movingShape(lastPoint: start)
        }
        return .none
    }
}
