import CoreGraphics

public enum Tool: Equatable, Sendable {
    case arrow, rectangle, ellipse, text, mosaic
}

public enum Shape: Equatable, Sendable {
    case arrow(start: CGPoint, end: CGPoint)
    case rectangle(CGRect)
    case ellipse(CGRect)
    case text(origin: CGPoint, string: String)
    case mosaic(CGRect)

    /// The shape a drag from `start` to `end` draws with `tool`. Text isn't dragged out: it is typed
    /// into a field placed at a click, so the text tool yields nil.
    public static func make(tool: Tool, from start: CGPoint, to end: CGPoint) -> Shape? {
        switch tool {
        case .arrow: .arrow(start: start, end: end)
        case .rectangle: .rectangle(Selection.rect(from: start, to: end))
        case .ellipse: .ellipse(Selection.rect(from: start, to: end))
        case .mosaic: .mosaic(Selection.rect(from: start, to: end))
        case .text: nil
        }
    }

    public func bounds(fontSize: CGFloat) -> CGRect {
        switch self {
        case let .arrow(start, end): Selection.rect(from: start, to: end)
        case let .rectangle(rect), let .ellipse(rect), let .mosaic(rect): rect
        case let .text(origin, string): CGRect(origin: origin, size: TextMetrics.size(of: string, fontSize: fontSize))
        }
    }

    public func translated(by vector: CGVector) -> Shape {
        func moved(_ point: CGPoint) -> CGPoint { CGPoint(x: point.x + vector.dx, y: point.y + vector.dy) }
        switch self {
        case let .arrow(start, end): return .arrow(start: moved(start), end: moved(end))
        case let .rectangle(rect): return .rectangle(rect.offsetBy(dx: vector.dx, dy: vector.dy))
        case let .ellipse(rect): return .ellipse(rect.offsetBy(dx: vector.dx, dy: vector.dy))
        case let .mosaic(rect): return .mosaic(rect.offsetBy(dx: vector.dx, dy: vector.dy))
        case let .text(origin, string): return .text(origin: moved(origin), string: string)
        }
    }

    public func contains(_ point: CGPoint, tolerance: CGFloat, fontSize: CGFloat) -> Bool {
        switch self {
        case let .arrow(start, end):
            Shape.distance(from: point, toSegmentFrom: start, to: end) <= tolerance
        case let .rectangle(rect):
            Shape.distance(from: point, toOutlineOf: rect) <= tolerance
        case let .ellipse(rect):
            Shape.distance(from: point, toEllipseOutlineIn: rect) <= tolerance
        case .text, .mosaic:
            bounds(fontSize: fontSize).insetBy(dx: -tolerance, dy: -tolerance).contains(point)
        }
    }

    /// First-order estimate |f| / |∇f| of the distance to the outline, where
    /// f = ((x-cx)/a)² + ((y-cy)/b)² - 1. Exact enough near the outline, which is all hit testing needs.
    private static func distance(from point: CGPoint, toEllipseOutlineIn rect: CGRect) -> CGFloat {
        let a = rect.width / 2
        let b = rect.height / 2
        guard a > 0, b > 0 else { return distance(from: point, toOutlineOf: rect) }
        let dx = point.x - rect.midX
        let dy = point.y - rect.midY
        let f = (dx * dx) / (a * a) + (dy * dy) / (b * b) - 1
        let gradient = hypot(2 * dx / (a * a), 2 * dy / (b * b))
        guard gradient > 0 else { return min(a, b) }
        return abs(f) / gradient
    }

    private static func distance(from point: CGPoint, toOutlineOf rect: CGRect) -> CGFloat {
        if rect.contains(point) {
            return min(point.x - rect.minX, rect.maxX - point.x, point.y - rect.minY, rect.maxY - point.y)
        }
        let dx = max(rect.minX - point.x, 0, point.x - rect.maxX)
        let dy = max(rect.minY - point.y, 0, point.y - rect.maxY)
        return hypot(dx, dy)
    }

    private static func distance(from point: CGPoint, toSegmentFrom start: CGPoint, to end: CGPoint) -> CGFloat {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let lengthSquared = dx * dx + dy * dy
        guard lengthSquared > 0 else { return hypot(point.x - start.x, point.y - start.y) }
        let t = max(0, min(1, ((point.x - start.x) * dx + (point.y - start.y) * dy) / lengthSquared))
        return hypot(point.x - (start.x + t * dx), point.y - (start.y + t * dy))
    }
}
