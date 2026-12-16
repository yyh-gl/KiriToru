import CoreGraphics

public enum CoordinateSpace {
    /// AppKit's global space has its origin at the bottom-left of the primary display,
    /// so the flip must use the primary display's height, not the display the rect is on.
    public static func topLeftRect(fromBottomLeft rect: CGRect, primaryHeight: CGFloat) -> CGRect {
        CGRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    /// `pointRect` and `display` are both in the top-left global space; the result is in
    /// the pixel space of the image captured from `display`.
    public static func pixelRect(forPointRect pointRect: CGRect, inDisplay display: CGRect, scale: CGFloat) -> CGRect {
        let visible = pointRect.intersection(display)
        guard !visible.isEmpty else { return .zero }
        return CGRect(
            x: (visible.minX - display.minX) * scale,
            y: (visible.minY - display.minY) * scale,
            width: visible.width * scale,
            height: visible.height * scale
        ).integral
    }
}
