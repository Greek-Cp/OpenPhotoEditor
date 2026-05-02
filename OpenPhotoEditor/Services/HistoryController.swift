import AppKit
import Foundation

/// Tiny undo / redo stack keyed on whole-state snapshots. The images live as
/// `NSImage` references, so memory use grows with the number of committed
/// edits — for the MVP we cap the stack at `maxDepth`.
final class HistoryController: ObservableObject {

    struct Snapshot {
        var image: NSImage
        var selection: SelectionShape?
        var effect: EffectSettings
    }

    private let maxDepth = 50

    @Published private(set) var undoStack: [Snapshot] = []
    @Published private(set) var redoStack: [Snapshot] = []

    var canUndo: Bool { undoStack.count > 1 }
    var canRedo: Bool { !redoStack.isEmpty }

    func reset(with snapshot: Snapshot) {
        undoStack = [snapshot]
        redoStack = []
    }

    func push(_ snapshot: Snapshot) {
        undoStack.append(snapshot)
        if undoStack.count > maxDepth {
            undoStack.removeFirst(undoStack.count - maxDepth)
        }
        redoStack.removeAll()
    }

    func undo() -> Snapshot? {
        guard undoStack.count > 1, let current = undoStack.popLast() else { return nil }
        redoStack.append(current)
        return undoStack.last
    }

    func redo() -> Snapshot? {
        guard let next = redoStack.popLast() else { return nil }
        undoStack.append(next)
        return next
    }
}
