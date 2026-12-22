import CoreGraphics
import CoreText

public enum AnnotationRenderer {
    private static let roundedHeadStrokeRatio: CGFloat = 0.06

    /// Bakes `annotations` into a copy of `image`. Annotation coordinates are in the pixel space of
    /// `image` with the origin at the top-left.
    public static func render(_ image: CGImage, annotations: [Annotation]) -> CGImage? {
        guard let context = BitmapContext.make(width: image.width, height: image.height, matching: image)
        else { return nil }

        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        context.translateBy(x: 0, y: CGFloat(image.height))
        context.scaleBy(x: 1, y: -1)
        draw(annotations, mosaic: MosaicSource(image: image), in: context)
        return context.makeImage()
    }

    /// Draws `annotations` into a context whose user space already has its origin at the top-left
    /// (y pointing down), so callers can scale and offset the context for live previews. Mosaics replace the
    /// pixels under them, so draw into a transparency layer when anything but the image lies below.
    public static func draw(_ annotations: [Annotation], mosaic: MosaicSource, in context: CGContext) {
        context.saveGState()
        context.setLineJoin(.round)
        context.setLineCap(.round)
        for annotation in annotations {
            draw(annotation, mosaic: mosaic, in: context)
        }
        context.restoreGState()
    }

    private static func drawArrow(from start: CGPoint, to end: CGPoint, lineWidth: CGFloat, in context: CGContext) {
        let (left, right) = ArrowGeometry.headPoints(start: start, end: end, lineWidth: lineWidth)
        let neck = CGPoint(x: (left.x + right.x) / 2, y: (left.y + right.y) / 2)
        let headLength = ArrowGeometry.headLength(arrowLength: hypot(end.x - start.x, end.y - start.y), lineWidth: lineWidth)
        fillTaperedShaft(from: start, to: neck, widths: ArrowGeometry.shaftWidths(headLength: headLength), in: context)

        // A stroke in the fill color with round joins rounds the corners of the head.
        context.setLineWidth(headLength * roundedHeadStrokeRatio)
        context.move(to: end)
        context.addLine(to: left)
        context.addLine(to: right)
        context.closePath()
        context.drawPath(using: .fillStroke)
    }

    /// A thin tail swelling to the neck width (see `ArrowGeometry.shaftWidths`), which reads livelier than a uniform line.
    private static func fillTaperedShaft(
        from tail: CGPoint, to neck: CGPoint, widths: (tail: CGFloat, neck: CGFloat), in context: CGContext
    ) {
        let dx = neck.x - tail.x
        let dy = neck.y - tail.y
        let length = hypot(dx, dy)
        guard length > 0 else { return }
        let normal = CGPoint(x: -dy / length, y: dx / length)
        let tailHalf = widths.tail / 2
        let neckHalf = widths.neck / 2
        context.move(to: CGPoint(x: tail.x + normal.x * tailHalf, y: tail.y + normal.y * tailHalf))
        context.addLine(to: CGPoint(x: neck.x + normal.x * neckHalf, y: neck.y + normal.y * neckHalf))
        context.addLine(to: CGPoint(x: neck.x - normal.x * neckHalf, y: neck.y - normal.y * neckHalf))
        context.addLine(to: CGPoint(x: tail.x - normal.x * tailHalf, y: tail.y - normal.y * tailHalf))
        context.closePath()
        context.fillPath()
    }

    private static func draw(_ annotation: Annotation, mosaic: MosaicSource, in context: CGContext) {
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
        case let .mosaic(rect):
            drawMosaic(mosaic, blockSize: annotation.style.mosaicBlockSize, in: rect, of: context)
        }
    }

    private static func drawMosaic(_ mosaic: MosaicSource, blockSize: Int, in rect: CGRect, of context: CGContext) {
        context.saveGState()
        defer { context.restoreGState() }
        context.clip(to: rect.integral)
        guard let blocks = mosaic.blocks(ofSize: blockSize) else {
            // Skipping the mosaic would expose what it was placed to hide.
            context.setFillColor(red: 0, green: 0, blue: 0, alpha: 1)
            context.fill(mosaic.bounds)
            return
        }
        // Normal blending would let the original show through wherever the image is translucent.
        context.setBlendMode(.copy)
        context.interpolationQuality = .none
        context.translateBy(x: 0, y: mosaic.bounds.height)
        context.scaleBy(x: 1, y: -1)
        context.draw(blocks, in: mosaic.bounds)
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
