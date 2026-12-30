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

    /// Every annotation but a mosaic gets a white outline, so that it stands out from any image. The outline is
    /// a wider white stroke below the color, drawn per annotation so that overlapping ones keep their order.
    private static func draw(_ annotation: Annotation, mosaic: MosaicSource, in context: CGContext) {
        let style = annotation.style
        switch annotation.shape {
        case let .rectangle(rect):
            strokeOutlined(CGPath(rect: rect, transform: nil), style: style, in: context)
        case let .ellipse(rect):
            strokeOutlined(CGPath(ellipseIn: rect, transform: nil), style: style, in: context)
        case let .arrow(start, end):
            drawArrow(from: start, to: end, style: style, in: context)
        case let .text(origin, string):
            drawText(string, at: origin, style: style, in: context)
        case let .mosaic(rect):
            drawMosaic(mosaic, blockSize: style.mosaicBlockSize, in: rect, of: context)
        }
    }

    private static func strokeOutlined(_ path: CGPath, style: Style, in context: CGContext) {
        stroke(path, width: style.lineWidth + 2 * style.lineOutlineWidth, color: .white, in: context)
        stroke(path, width: style.lineWidth, color: style.color, in: context)
    }

    private static func stroke(_ path: CGPath, width: CGFloat, color: RGBA, in context: CGContext) {
        context.setStrokeColor(red: color.red, green: color.green, blue: color.blue, alpha: color.alpha)
        context.setLineWidth(width)
        context.addPath(path)
        context.strokePath()
    }

    private static func drawArrow(from start: CGPoint, to end: CGPoint, style: Style, in context: CGContext) {
        let outlines = ArrowGeometry.outlines(start: start, end: end, lineWidth: style.lineWidth)
        guard let shaft = outlines.first, let head = outlines.last else { return }

        // A stroke in the fill color with round joins rounds the corners of the head.
        let headLength = ArrowGeometry.headLength(
            arrowLength: hypot(end.x - start.x, end.y - start.y), lineWidth: style.lineWidth)
        let headStroke = headLength * roundedHeadStrokeRatio

        // Both parts get their white before either gets its color, or the white of the head would cut the shaft.
        stroke(shaft, width: 2 * style.lineOutlineWidth, color: .white, in: context)
        stroke(head, width: headStroke + 2 * style.lineOutlineWidth, color: .white, in: context)

        let color = style.color
        context.setFillColor(red: color.red, green: color.green, blue: color.blue, alpha: color.alpha)
        context.addPath(shaft)
        context.addPath(head)
        context.fillPath()
        stroke(head, width: headStroke, color: style.color, in: context)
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

    private static func cgColor(_ color: RGBA) -> CGColor {
        CGColor(srgbRed: color.red, green: color.green, blue: color.blue, alpha: color.alpha)
    }

    /// `origin` is the top-left of the text's bounding box (the same box used for hit testing).
    private static func drawText(_ string: String, at origin: CGPoint, style: Style, in context: CGContext) {
        guard !string.isEmpty else { return }
        let font = TextMetrics.font(size: style.fontSize)
        // Core Text takes the stroke width in percent of the font size. A positive one strokes without filling.
        let strokePercent = 2 * style.textOutlineWidth / style.fontSize * 100
        let outline: [CFString: Any] = [
            kCTStrokeWidthAttributeName: strokePercent, kCTStrokeColorAttributeName: cgColor(.white),
        ]
        let fill: [CFString: Any] = [kCTForegroundColorAttributeName: cgColor(style.color)]

        context.saveGState()
        context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        // One line drawn twice, and not one stroked and filled at once: the outline of a letter would cover the
        // edge of the letter before it.
        for attributes in [outline, fill] {
            let all = attributes.merging([kCTFontAttributeName: font]) { current, _ in current }
            let line = CTLineCreateWithAttributedString(
                CFAttributedStringCreate(nil, string as CFString, all as CFDictionary)!)
            context.textPosition = CGPoint(x: origin.x, y: origin.y + CTFontGetAscent(font))
            CTLineDraw(line, context)
        }
        context.restoreGState()
    }
}
