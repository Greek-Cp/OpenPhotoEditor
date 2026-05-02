import AppKit
import SwiftUI

/// The editable canvas. Shows the current `baseImage` + a live preview of any
/// pending selection effect, and forwards pointer events to a
/// `SelectionController`.
struct CanvasView: View {
    @EnvironmentObject var state: EditorState

    @State private var controller = SelectionController()
    @State private var dragStartImage: CGPoint? = nil
    @State private var dragStartPan: CGSize? = nil

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color(nsColor: .underPageBackgroundColor)
                    .ignoresSafeArea()

                if let image = state.baseImage {
                    let rect = imageRect(for: image.size, in: geo.size)

                    Image(nsImage: displayImage(image))
                        .resizable()
                        .interpolation(.high)
                        .antialiased(true)
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                        .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 6)

                    if let sel = state.selection {
                        SelectionOverlayView(
                            selection: sel,
                            imageRect: rect,
                            imageSize: image.size,
                            inProgress: state.polygonInProgress
                        )
                    }
                }
            }
            .contentShape(Rectangle())
            .gesture(dragGesture(in: geo))
            .onTapGesture(count: 2) {
                controller.pointerDoubleTap(at: .zero, state: state)
            }
        }
        .clipped()
    }

    // MARK: - Live preview

    private func displayImage(_ image: NSImage) -> NSImage {
        guard let sel = state.selection, state.canApply else { return image }
        return state.processor.apply(image: image, selection: sel, settings: state.effect)
    }

    // MARK: - Layout

    private func imageRect(for imageSize: CGSize, in viewSize: CGSize) -> CGRect {
        let padding: CGFloat = 24
        let maxW = max(viewSize.width - padding * 2, 1)
        let maxH = max(viewSize.height - padding * 2, 1)
        let scale = min(maxW / imageSize.width, maxH / imageSize.height)
        let size = CGSize(
            width: imageSize.width * scale * state.zoom,
            height: imageSize.height * scale * state.zoom
        )
        let origin = CGPoint(
            x: (viewSize.width  - size.width)  / 2 + state.pan.width,
            y: (viewSize.height - size.height) / 2 + state.pan.height
        )
        return CGRect(origin: origin, size: size)
    }

    private func imagePoint(from viewPoint: CGPoint, rect: CGRect, imageSize: CGSize) -> CGPoint {
        guard rect.width > 0, rect.height > 0 else { return .zero }
        let rx = (viewPoint.x - rect.minX) / rect.width
        let ry = (viewPoint.y - rect.minY) / rect.height
        return CGPoint(
            x: max(0, min(1, rx)) * imageSize.width,
            y: max(0, min(1, ry)) * imageSize.height
        )
    }

    // MARK: - Gesture

    private func dragGesture(in geo: GeometryProxy) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                handleDragChanged(value, geo: geo)
            }
            .onEnded { value in
                handleDragEnded(value, geo: geo)
            }
    }

    private func handleDragChanged(_ value: DragGesture.Value, geo: GeometryProxy) {
        guard let image = state.baseImage else { return }
        let rect = imageRect(for: image.size, in: geo.size)

        switch state.activeTool {
        case .pan:
            if dragStartPan == nil { dragStartPan = state.pan }
            let base = dragStartPan ?? .zero
            state.pan = CGSize(
                width: base.width + value.translation.width,
                height: base.height + value.translation.height
            )

        case .rectSelect, .editNode:
            if dragStartImage == nil {
                dragStartImage = imagePoint(from: value.startLocation, rect: rect, imageSize: image.size)
            }
            let current = imagePoint(from: value.location, rect: rect, imageSize: image.size)
            guard let start = dragStartImage else { return }
            controller.dragChanged(start: start, current: current, state: state)

        case .polygonMask:
            break
        }
    }

    private func handleDragEnded(_ value: DragGesture.Value, geo: GeometryProxy) {
        defer {
            dragStartImage = nil
            dragStartPan = nil
            controller.dragEnded(state: state)
        }
        guard let image = state.baseImage else { return }
        let rect = imageRect(for: image.size, in: geo.size)

        if state.activeTool == .polygonMask {
            // Treat "no drag" as a tap, "real drag" is ignored.
            let dx = value.translation.width
            let dy = value.translation.height
            if hypot(dx, dy) < 4 {
                let p = imagePoint(from: value.location, rect: rect, imageSize: image.size)
                controller.pointerTap(at: p, state: state)
            }
        }
    }
}
