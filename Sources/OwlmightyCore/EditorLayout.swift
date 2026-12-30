import CoreGraphics

/// The sizes of the editor window's parts.
public enum EditorLayout {
    /// Keeps the image's shadow and the outline of a selected annotation from touching the window's edge.
    public static let canvasMargin: CGFloat = 24
    /// The strip below the canvas that belongs to the palette, so that it never covers the image.
    public static let paletteHeight: CGFloat = 72
    /// The palette has to fit without being cut off.
    public static let minimumContentSize = CGSize(width: 780, height: 360)

    private static let largestShareOfScreen: CGFloat = 0.9

    /// The size of a window that shows the image as large as it was on screen, or as large as the screen allows.
    /// `pointsPerPixel` is 1 / (screen backing scale) for captures.
    public static func contentSize(
        forImage imageSize: CGSize, pointsPerPixel: CGFloat, visibleSize: CGSize
    ) -> CGSize {
        let chrome = CGSize(width: 2 * canvasMargin, height: 2 * canvasMargin + paletteHeight)
        let natural = CGSize(width: imageSize.width * pointsPerPixel, height: imageSize.height * pointsPerPixel)
        let fit = min(
            1,
            (visibleSize.width * largestShareOfScreen - chrome.width) / natural.width,
            (visibleSize.height * largestShareOfScreen - chrome.height) / natural.height)
        return CGSize(
            width: max(natural.width * fit + chrome.width, minimumContentSize.width),
            height: max(natural.height * fit + chrome.height, minimumContentSize.height))
    }

    /// Where the image is shown inside a canvas of the given size.
    public static func imageMapping(imageSize: CGSize, canvasSize: CGSize) -> ViewMapping {
        let canvas = CGRect(origin: .zero, size: canvasSize)
        return ViewMapping(imageSize: imageSize, fittingIn: canvas.insetBy(dx: canvasMargin, dy: canvasMargin))
    }
}
