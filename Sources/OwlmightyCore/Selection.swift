import CoreGraphics

public enum Selection {
    public static let minimumSide: CGFloat = 4
    private static let minimumBracketedSide: CGFloat = 24

    /// Keeps a drag that leaves the display on the display's edge, so the selection shown is the one captured.
    public static func clamp(_ point: CGPoint, to bounds: CGRect) -> CGPoint {
        CGPoint(
            x: min(max(point.x, bounds.minX), bounds.maxX),
            y: min(max(point.y, bounds.minY), bounds.maxY))
    }

    public static func isCapturable(_ rect: CGRect) -> Bool {
        rect.width >= minimumSide && rect.height >= minimumSide
    }

    public static func rect(from start: CGPoint, to end: CGPoint) -> CGRect {
        CGRect(
            x: min(start.x, end.x),
            y: min(start.y, end.y),
            width: abs(end.x - start.x),
            height: abs(end.y - start.y)
        )
    }

    /// The three points of each bracket that marks a corner of `rect`. A bracket covers at most a third of a
    /// side, and a very small selection has none, so that the brackets don't merge into a blob over it.
    public static func cornerBrackets(of rect: CGRect, length: CGFloat) -> [[CGPoint]] {
        guard min(rect.width, rect.height) >= minimumBracketedSide else { return [] }
        let dx = min(length, rect.width / 3)
        let dy = min(length, rect.height / 3)
        let (left, right, top, bottom) = (rect.minX, rect.maxX, rect.minY, rect.maxY)
        return [
            [CGPoint(x: left, y: top + dy), CGPoint(x: left, y: top), CGPoint(x: left + dx, y: top)],
            [CGPoint(x: right - dx, y: top), CGPoint(x: right, y: top), CGPoint(x: right, y: top + dy)],
            [CGPoint(x: right, y: bottom - dy), CGPoint(x: right, y: bottom), CGPoint(x: right - dx, y: bottom)],
            [CGPoint(x: left + dx, y: bottom), CGPoint(x: left, y: bottom), CGPoint(x: left, y: bottom - dy)],
        ]
    }
}
