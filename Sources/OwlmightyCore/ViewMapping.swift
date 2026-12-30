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

    /// Centers the image in `area` at its own proportions, shrunk to fit but never enlarged.
    public init(imageSize: CGSize, fittingIn area: CGRect) {
        let fit = min(area.width / imageSize.width, area.height / imageSize.height, 1)
        // A view has no size until it is laid out, and a scale of 0 would make every point map to infinity.
        let scale = max(fit, 0.01)
        let shown = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        let origin = CGPoint(x: area.midX - shown.width / 2, y: area.midY - shown.height / 2)
        self.init(imageSize: imageSize, displayRect: CGRect(origin: origin, size: shown))
    }

    public var scale: CGFloat { displayRect.width / imageSize.width }

    public func imagePoint(fromViewPoint point: CGPoint) -> CGPoint {
        CGPoint(x: (point.x - displayRect.minX) / scale, y: (point.y - displayRect.minY) / scale)
    }

    public func viewPoint(fromImagePoint point: CGPoint) -> CGPoint {
        CGPoint(x: displayRect.minX + point.x * scale, y: displayRect.minY + point.y * scale)
    }
}
