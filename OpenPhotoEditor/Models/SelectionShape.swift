import CoreGraphics
import Foundation

/// The shape of the current user selection.
///
/// All points are expressed in **image coordinates** (top-left origin, pixel units)
/// so that the selection is independent of the current zoom / pan state.
enum SelectionShape: Equatable {
    case rectangle(CGRect)
    case polygon(points: [CGPoint], closed: Bool)

    // MARK: - Convenience

    var isEmpty: Bool {
        switch self {
        case .rectangle(let rect):
            return rect.width <= 0 || rect.height <= 0
        case .polygon(let points, _):
            return points.count < 2
        }
    }

    var isClosed: Bool {
        switch self {
        case .rectangle: return true
        case .polygon(_, let closed): return closed
        }
    }

    /// Axis aligned bounding box of the shape.
    var bounds: CGRect {
        switch self {
        case .rectangle(let rect):
            return rect.standardized
        case .polygon(let points, _):
            guard let first = points.first else { return .zero }
            var minX = first.x, minY = first.y, maxX = first.x, maxY = first.y
            for p in points.dropFirst() {
                minX = min(minX, p.x); maxX = max(maxX, p.x)
                minY = min(minY, p.y); maxY = max(maxY, p.y)
            }
            return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
        }
    }

    /// A `CGPath` for drawing / hit-testing in the image coordinate space.
    func cgPath() -> CGPath {
        let path = CGMutablePath()
        switch self {
        case .rectangle(let rect):
            path.addRect(rect.standardized)
        case .polygon(let points, let closed):
            guard let first = points.first else { return path }
            path.move(to: first)
            for p in points.dropFirst() {
                path.addLine(to: p)
            }
            if closed { path.closeSubpath() }
        }
        return path
    }

    // MARK: - Mutations

    /// Return a copy with a single node moved. Rectangles have 8 handles
    /// (0..3 corners TL, TR, BR, BL ; 4..7 mids T, R, B, L). Polygons have one
    /// handle per vertex.
    func movingNode(at index: Int, to newPoint: CGPoint) -> SelectionShape {
        switch self {
        case .rectangle(let rect):
            let r = rect.standardized
            var minX = r.minX, minY = r.minY, maxX = r.maxX, maxY = r.maxY
            switch index {
            case 0: minX = newPoint.x; minY = newPoint.y
            case 1: maxX = newPoint.x; minY = newPoint.y
            case 2: maxX = newPoint.x; maxY = newPoint.y
            case 3: minX = newPoint.x; maxY = newPoint.y
            case 4: minY = newPoint.y
            case 5: maxX = newPoint.x
            case 6: maxY = newPoint.y
            case 7: minX = newPoint.x
            default: break
            }
            let newRect = CGRect(
                x: min(minX, maxX),
                y: min(minY, maxY),
                width: abs(maxX - minX),
                height: abs(maxY - minY)
            )
            return .rectangle(newRect)
        case .polygon(var points, let closed):
            guard points.indices.contains(index) else { return self }
            points[index] = newPoint
            return .polygon(points: points, closed: closed)
        }
    }

    /// Returns the list of interactive handles (in image coordinates).
    func handles() -> [CGPoint] {
        switch self {
        case .rectangle(let rect):
            let r = rect.standardized
            return [
                CGPoint(x: r.minX, y: r.minY), // TL
                CGPoint(x: r.maxX, y: r.minY), // TR
                CGPoint(x: r.maxX, y: r.maxY), // BR
                CGPoint(x: r.minX, y: r.maxY), // BL
                CGPoint(x: r.midX, y: r.minY), // T
                CGPoint(x: r.maxX, y: r.midY), // R
                CGPoint(x: r.midX, y: r.maxY), // B
                CGPoint(x: r.minX, y: r.midY), // L
            ]
        case .polygon(let points, _):
            return points
        }
    }

    /// Offset the whole shape by a delta (used when dragging the body).
    func offset(by delta: CGSize) -> SelectionShape {
        switch self {
        case .rectangle(let rect):
            return .rectangle(rect.offsetBy(dx: delta.width, dy: delta.height))
        case .polygon(let points, let closed):
            return .polygon(
                points: points.map { CGPoint(x: $0.x + delta.width, y: $0.y + delta.height) },
                closed: closed
            )
        }
    }
}
