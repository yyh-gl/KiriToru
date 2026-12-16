import CoreGraphics
import Foundation

public enum ArrowGeometry {
    private static let headAngle = Double.pi / 6
    private static let headToArrowLengthRatio: CGFloat = 0.3
    private static let minimumHeadPerLineWidth: CGFloat = 3
    private static let absoluteMinimumHead: CGFloat = 14
    private static let maximumHeadPerLineWidth: CGFloat = 40

    private static let neckWidthRatio: CGFloat = 0.35
    private static let tailWidthRatio: CGFloat = 0.3

    /// The head is 30% of the arrow's length, so a longer arrow gets a bigger head. The line width bounds it
    /// (a thicker pen gets a larger minimum and maximum), and it never takes more than half the arrow.
    public static func headLength(arrowLength: CGFloat, lineWidth: CGFloat) -> CGFloat {
        let lowest = max(absoluteMinimumHead, lineWidth * minimumHeadPerLineWidth)
        let highest = lineWidth * maximumHeadPerLineWidth
        let proportional = min(max(arrowLength * headToArrowLengthRatio, lowest), highest)
        return min(proportional, arrowLength / 2)
    }

    /// The shaft is sized from the head, not from the line width, so a bigger head never sits on a thin stick:
    /// the neck (next to the head) is 35% of the head's width, and the tail is 30% of the neck.
    public static func shaftWidths(headLength: CGFloat) -> (tail: CGFloat, neck: CGFloat) {
        let neck = headLength * neckWidthRatio
        return (neck * tailWidthRatio, neck)
    }

    public static func headPoints(start: CGPoint, end: CGPoint, lineWidth: CGFloat) -> (CGPoint, CGPoint) {
        let dx = end.x - start.x
        let dy = end.y - start.y
        guard dx != 0 || dy != 0 else { return (end, end) }

        let backwards = atan2(dy, dx) + .pi
        let length = headLength(arrowLength: hypot(dx, dy), lineWidth: lineWidth)
        func point(rotatedBy delta: Double) -> CGPoint {
            CGPoint(
                x: end.x + length * CGFloat(cos(backwards + delta)),
                y: end.y + length * CGFloat(sin(backwards + delta))
            )
        }
        return (point(rotatedBy: headAngle), point(rotatedBy: -headAngle))
    }
}
