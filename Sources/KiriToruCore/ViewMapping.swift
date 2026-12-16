import CoreGraphics

/// Maps between view coordinates and image coordinates when an image is shown
/// scaled and offset inside a view. Both spaces must share the same Y direction.
public struct ViewMapping: Equatable, Sendable {
    public let imageSize: CGSize
    public let displayRect: CGRect

    public init(imageSize: CGSize, displayRect: CGRect) {
        self.imageSize = imageSize
        self.displayRect = displayRect
    }

    public var scale: CGFloat { displayRect.width / imageSize.width }

    public func imagePoint(fromViewPoint point: CGPoint) -> CGPoint {
        CGPoint(x: (point.x - displayRect.minX) / scale, y: (point.y - displayRect.minY) / scale)
    }

    public func viewPoint(fromImagePoint point: CGPoint) -> CGPoint {
        CGPoint(x: displayRect.minX + point.x * scale, y: displayRect.minY + point.y * scale)
    }
}
