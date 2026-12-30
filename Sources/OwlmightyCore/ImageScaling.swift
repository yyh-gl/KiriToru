import CoreGraphics

public enum ImageScaling {
    /// A copy of `image` resized to the given pixel size with high-quality interpolation. Never enlarges:
    /// when the request is not smaller than the image in both dimensions, the image itself is returned.
    /// Returns nil for a non-positive size.
    public static func downscaled(_ image: CGImage, toWidth width: Int, height: Int) -> CGImage? {
        guard width > 0, height > 0 else { return nil }
        guard width < image.width || height < image.height else { return image }
        guard let context = BitmapContext.make(width: width, height: height, matching: image) else { return nil }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()
    }
}
