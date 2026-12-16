import CoreGraphics
import CoreText

public enum AnnotationRenderer {
    /// Bakes `annotations` into a copy of `image`. Annotation coordinates are in the pixel space of
    /// `image` with the origin at the top-left.
    public static func render(_ image: CGImage, annotations: [Annotation]) -> CGImage? {
        guard let context = makeContext(matching: image) else { return nil }

        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        context.translateBy(x: 0, y: CGFloat(image.height))
        context.scaleBy(x: 1, y: -1)
        draw(annotations, in: context)
        return context.makeImage()
    }

    /// Keeps the source's RGB color space and 8/16-bit depth so that editing a Display P3 or 16-bit image
    /// doesn't clip its colors; anything else (gray, CMYK, creation failure) falls back to 8-bit sRGB.
    private static func makeContext(matching image: CGImage) -> CGContext? {
        let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
        let sourceSpace = image.colorSpace.flatMap { $0.model == .rgb ? $0 : nil }
        let depth = image.bitsPerComponent > 8 ? 16 : 8
        let alpha = CGImageAlphaInfo.premultipliedLast.rawValue

        func context(space: CGColorSpace, depth: Int) -> CGContext? {
            CGContext(
                data: nil, width: image.width, height: image.height, bitsPerComponent: depth,
                bytesPerRow: 0, space: space, bitmapInfo: alpha)
        }
        return sourceSpace.flatMap { context(space: $0, depth: depth) } ?? context(space: srgb, depth: 8)
    }

    /// Draws `annotations` into a context whose user space already has its origin at the top-left
    /// (y pointing down), so callers can scale and offset the context for live previews.
    public static func draw(_ annotations: [Annotation], in context: CGContext) {
        context.saveGState()
        context.setLineJoin(.round)
        context.setLineCap(.round)
        for annotation in annotations {
            draw(annotation, in: context)
        }
        context.restoreGState()
    }

    private static func drawArrow(from start: CGPoint, to end: CGPoint, lineWidth: CGFloat, in context: CGContext) {
        let (left, right) = ArrowGeometry.headPoints(start: start, end: end, lineWidth: lineWidth)
        context.move(to: start)
        context.addLine(to: end)
        context.strokePath()
        context.move(to: end)
        context.addLine(to: left)
        context.addLine(to: right)
        context.closePath()
        context.fillPath()
    }

    private static func draw(_ annotation: Annotation, in context: CGContext) {
        let color = annotation.style.color
        context.setStrokeColor(red: color.red, green: color.green, blue: color.blue, alpha: color.alpha)
        context.setFillColor(red: color.red, green: color.green, blue: color.blue, alpha: color.alpha)
        context.setLineWidth(annotation.style.lineWidth)

        switch annotation.shape {
        case let .rectangle(rect):
            context.stroke(rect)
        case let .ellipse(rect):
            context.strokeEllipse(in: rect)
        case let .arrow(start, end):
            drawArrow(from: start, to: end, lineWidth: annotation.style.lineWidth, in: context)
        case let .text(origin, string):
            drawText(string, at: origin, annotation: annotation, in: context)
        }
    }

    /// `origin` is the top-left of the text's bounding box (the same box used for hit testing).
    private static func drawText(_ string: String, at origin: CGPoint, annotation: Annotation, in context: CGContext) {
        guard !string.isEmpty else { return }
        let font = TextMetrics.font(size: annotation.style.fontSize)
        let color = annotation.style.color
        let attributes: [CFString: Any] = [
            kCTFontAttributeName: font,
            kCTForegroundColorAttributeName: CGColor(
                colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                components: [color.red, color.green, color.blue, color.alpha].map { CGFloat($0) })!,
        ]
        let attributed = CFAttributedStringCreate(nil, string as CFString, attributes as CFDictionary)!
        let line = CTLineCreateWithAttributedString(attributed)

        context.saveGState()
        context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        context.textPosition = CGPoint(x: origin.x, y: origin.y + CTFontGetAscent(font))
        CTLineDraw(line, context)
        context.restoreGState()
    }
}
