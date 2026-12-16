import CoreGraphics
import Foundation

public enum ArrowGeometry {
    private static let headAngle = Double.pi / 6
    private static let minimumHeadLength: CGFloat = 44
    private static let headLengthPerLineWidth: CGFloat = 12

    private static let neckWidthRatio: CGFloat = 0.35
    private static let tailWidthRatio: CGFloat = 0.3

    public static func headLength(lineWidth: CGFloat) -> CGFloat {
        max(minimumHeadLength, lineWidth * headLengthPerLineWidth)
    }

    /// The shaft is sized from the head, not from the line width, so a bigger head never sits on a thin stick:
    /// the neck (next to the head) is 35% of the head's width, and the tail is 30% of the neck.
    public static func shaftWidths(lineWidth: CGFloat) -> (tail: CGFloat, neck: CGFloat) {
        let headWidth = headLength(lineWidth: lineWidth)
        let neck = headWidth * neckWidthRatio
        return (neck * tailWidthRatio, neck)
    }

    public static func headPoints(start: CGPoint, end: CGPoint, lineWidth: CGFloat) -> (CGPoint, CGPoint) {
        let dx = end.x - start.x
        let dy = end.y - start.y
        guard dx != 0 || dy != 0 else { return (end, end) }

        let backwards = atan2(dy, dx) + .pi
        let length = headLength(lineWidth: lineWidth)
        func point(rotatedBy delta: Double) -> CGPoint {
            CGPoint(
                x: end.x + length * CGFloat(cos(backwards + delta)),
                y: end.y + length * CGFloat(sin(backwards + delta))
            )
        }
        return (point(rotatedBy: headAngle), point(rotatedBy: -headAngle))
    }
}
