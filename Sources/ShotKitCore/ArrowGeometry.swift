import CoreGraphics
import Foundation

public enum ArrowGeometry {
    private static let headAngle = Double.pi / 6
    private static let minimumHeadLength: CGFloat = 22
    private static let headLengthPerLineWidth: CGFloat = 6.5

    public static func headLength(lineWidth: CGFloat) -> CGFloat {
        max(minimumHeadLength, lineWidth * headLengthPerLineWidth)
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
