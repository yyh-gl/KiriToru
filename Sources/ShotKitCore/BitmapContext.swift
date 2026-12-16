import CoreGraphics

enum BitmapContext {
    /// A context of the given size that keeps the source's RGB color space and 8/16-bit depth, so that
    /// editing a Display P3 or 16-bit image doesn't clip its colors. Anything else (gray, CMYK, creation
    /// failure) falls back to 8-bit sRGB.
    static func make(width: Int, height: Int, matching image: CGImage) -> CGContext? {
        let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
        let sourceSpace = image.colorSpace.flatMap { $0.model == .rgb ? $0 : nil }
        let depth = image.bitsPerComponent > 8 ? 16 : 8
        let alpha = CGImageAlphaInfo.premultipliedLast.rawValue

        func context(space: CGColorSpace, depth: Int) -> CGContext? {
            CGContext(
                data: nil, width: width, height: height, bitsPerComponent: depth,
                bytesPerRow: 0, space: space, bitmapInfo: alpha)
        }
        return sourceSpace.flatMap { context(space: $0, depth: depth) } ?? context(space: srgb, depth: 8)
    }
}
