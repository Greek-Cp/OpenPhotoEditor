import SwiftUI

/// Renders the outline + handles of the current selection in view coordinates.
struct SelectionOverlayView: View {
    let selection: SelectionShape
    let imageRect: CGRect
    let imageSize: CGSize
    let inProgress: Bool

    private let handleSize: CGFloat = 10

    var body: some View {
        Canvas { ctx, _ in
            let path = viewPath()
            let stroke = Path(path)

            // Outer shadow for contrast.
            ctx.stroke(stroke, with: .color(.black.opacity(0.55)),
                       style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            // Accent outline.
            ctx.stroke(stroke, with: .color(.accentColor),
                       style: StrokeStyle(lineWidth: 1.5,
                                          lineCap: .round,
                                          lineJoin: .round,
                                          dash: inProgress ? [6, 4] : []))
        }
        .allowsHitTesting(false)
        .overlay(handlesLayer)
        .drawingGroup(opaque: false)
    }

    // MARK: - Handles

    @ViewBuilder
    private var handlesLayer: some View {
        ForEach(Array(selection.handles().enumerated()), id: \.offset) { _, p in
            let v = toView(p)
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .stroke(Color.accentColor, lineWidth: 1.5)
                )
                .frame(width: handleSize, height: handleSize)
                .shadow(color: .black.opacity(0.35), radius: 2, x: 0, y: 1)
                .position(v)
                .allowsHitTesting(false)
        }
    }

    // MARK: - Coordinate conversion

    private func toView(_ p: CGPoint) -> CGPoint {
        guard imageSize.width > 0, imageSize.height > 0 else { return .zero }
        return CGPoint(
            x: imageRect.minX + p.x / imageSize.width  * imageRect.width,
            y: imageRect.minY + p.y / imageSize.height * imageRect.height
        )
    }

    private func viewPath() -> CGPath {
        let path = CGMutablePath()
        switch selection {
        case .rectangle(let rect):
            let r = rect.standardized
            let tl = toView(CGPoint(x: r.minX, y: r.minY))
            let br = toView(CGPoint(x: r.maxX, y: r.maxY))
            path.addRect(CGRect(x: tl.x, y: tl.y, width: br.x - tl.x, height: br.y - tl.y))
        case .polygon(let points, let closed):
            guard let first = points.first else { return path }
            path.move(to: toView(first))
            for p in points.dropFirst() { path.addLine(to: toView(p)) }
            if closed { path.closeSubpath() }
        }
        return path
    }
}
