import AppKit
import Combine
import SwiftUI

/// The single source of truth for the editor. Everything in the UI observes
/// this object. Keep it deliberately small and flat — complex logic lives in
/// the controllers / services.
@MainActor
final class EditorState: ObservableObject {

    // MARK: - Image

    /// The immutable image the user originally opened.
    @Published var originalImage: NSImage? = nil

    /// The image currently displayed on the canvas (= originalImage with any
    /// committed effects baked in). Live-preview of the pending selection is
    /// rendered *on top* by the canvas, but only committed on `applyEffect()`.
    @Published var baseImage: NSImage? = nil

    /// The source URL (when available) so export can default to the same folder.
    @Published var sourceURL: URL? = nil

    // MARK: - Selection

    @Published var selection: SelectionShape? = nil

    /// While the user is still clicking polygon vertices this is `true` so the
    /// overlay shows the "in-progress" preview line to the cursor.
    @Published var polygonInProgress: Bool = false

    // MARK: - Tools & view state

    @Published var activeTool: ToolMode = .rectSelect
    @Published var zoom: CGFloat = 1.0
    @Published var pan: CGSize = .zero

    // MARK: - Effect

    @Published var effect: EffectSettings = .default

    // MARK: - History

    let history = HistoryController()

    // MARK: - Services

    let processor = ImageProcessingService()
    let exporter  = ExportService()

    // MARK: - Derived

    var hasImage: Bool { originalImage != nil }
    var canApply: Bool {
        guard let s = selection else { return false }
        return !s.isEmpty && s.isClosed
    }

    // MARK: - Commands

    func loadImage(_ image: NSImage, url: URL? = nil) {
        originalImage = image
        baseImage = image
        sourceURL = url
        selection = nil
        polygonInProgress = false
        zoom = 1.0
        pan = .zero
        history.reset(with: .init(image: image, selection: nil, effect: effect))
    }

    /// Try loading from a file URL. Returns false on failure.
    @discardableResult
    func loadImage(from url: URL) -> Bool {
        guard let image = NSImage(contentsOf: url), image.size.width > 0 else { return false }
        loadImage(image, url: url)
        return true
    }

    /// Bake the current selection + effect settings into the base image and
    /// push a new history snapshot.
    func applyEffect() {
        guard let base = baseImage, let selection = selection, canApply else { return }
        let output = processor.apply(
            image: base,
            selection: selection,
            settings: effect
        )
        baseImage = output
        self.selection = nil
        polygonInProgress = false
        history.push(.init(image: output, selection: nil, effect: effect))
    }

    /// Reset pending selection only (does not affect committed edits).
    func resetSelection() {
        selection = nil
        polygonInProgress = false
    }

    func undo() {
        if let snap = history.undo() {
            apply(snapshot: snap)
        }
    }

    func redo() {
        if let snap = history.redo() {
            apply(snapshot: snap)
        }
    }

    private func apply(snapshot: HistoryController.Snapshot) {
        baseImage = snapshot.image
        selection = snapshot.selection
        effect = snapshot.effect
    }

    // MARK: - Canvas helpers

    func zoomIn()  { zoom = min(zoom * 1.25, 16.0) }
    func zoomOut() { zoom = max(zoom / 1.25, 0.05) }
    func zoomToFit() { zoom = 1.0; pan = .zero }
}
