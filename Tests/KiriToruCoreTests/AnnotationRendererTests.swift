import CoreGraphics
import Foundation
import Testing

@testable import KiriToruCore

@Suite struct AnnotationRendererTests {
    private let style = Style(color: .red, lineWidth: 4, fontSize: 28)

    private func render(_ shape: Shape, width: Int = 100, height: Int = 100) -> PixelBuffer {
        let base = TestImages.solid(width: width, height: height)
        let annotation = Annotation(id: UUID(), shape: shape, style: style)
        return PixelBuffer(AnnotationRenderer.render(base, annotations: [annotation])!)
    }

    private func redPixelCount(in pixels: PixelBuffer, x: ClosedRange<Int>, y: Range<Int>) -> Int {
        y.reduce(0) { total, row in
            total + x.filter { pixels[$0, row].isRed }.count
        }
    }

    @Test func textIsDrawnInsideItsBoundingBoxAndNowhereElse() {
        let size = TextMetrics.size(of: "HHHH", fontSize: 40)
        let pixels = render(.text(origin: CGPoint(x: 20, y: 30), string: "HHHH"), width: 300, height: 200)
        let box = CGRect(origin: CGPoint(x: 20, y: 30), size: size)

        let inside = redPixelCount(
            in: pixels, x: Int(box.minX)...Int(box.maxX), y: Int(box.minY)..<Int(box.maxY))
        let aboveAndLeft = redPixelCount(in: pixels, x: 0...(Int(box.minX) - 2), y: 0..<200)
            + redPixelCount(in: pixels, x: 0...299, y: 0..<(Int(box.minY) - 2))
        let belowAndRight = redPixelCount(in: pixels, x: (Int(box.maxX) + 3)...299, y: 0..<200)
            + redPixelCount(in: pixels, x: 0...299, y: (Int(box.maxY) + 3)..<200)

        #expect(inside > 100)
        #expect(aboveAndLeft == 0)
        #expect(belowAndRight == 0)
    }

    @Test func japaneseTextIsDrawnWithFontFallback() {
        let pixels = render(.text(origin: CGPoint(x: 10, y: 10), string: "日本語"), width: 200, height: 100)

        #expect(redPixelCount(in: pixels, x: 10...120, y: 10..<60) > 100)
    }

    @Test func customColorIsUsedForDrawing() {
        let blue = Style(color: RGBA(red: 0, green: 0, blue: 1), lineWidth: 6, fontSize: 28)
        let base = TestImages.solid(width: 100, height: 100)
        let annotation = Annotation(shape: .rectangle(CGRect(x: 10, y: 10, width: 80, height: 80)), style: blue)

        let pixels = PixelBuffer(AnnotationRenderer.render(base, annotations: [annotation])!)

        #expect(pixels[50, 10].blue > 0.9 && pixels[50, 10].red < 0.1)
    }

    @Test func laterAnnotationsAreDrawnOnTopOfEarlierOnes() {
        let base = TestImages.solid(width: 100, height: 100)
        let blue = Style(color: RGBA(red: 0, green: 0, blue: 1), lineWidth: 20, fontSize: 28)
        let red = Style(color: .red, lineWidth: 20, fontSize: 28)
        let line = Shape.arrow(start: CGPoint(x: 10, y: 50), end: CGPoint(x: 90, y: 50))

        let image = AnnotationRenderer.render(
            base, annotations: [Annotation(shape: line, style: blue), Annotation(shape: line, style: red)])!

        #expect(PixelBuffer(image)[40, 50].isRed)
    }

    @Test func shapesExtendingBeyondTheImageAreClippedWithoutChangingItsSize() {
        let base = TestImages.solid(width: 100, height: 100)
        let annotation = Annotation(shape: .ellipse(CGRect(x: -50, y: -50, width: 300, height: 300)), style: style)

        let image = AnnotationRenderer.render(base, annotations: [annotation])

        #expect(image?.width == 100)
        #expect(image?.height == 100)
        #expect(image.map { PixelBuffer($0)[50, 50].isWhite } == true)
    }

    @Test func textIsDrawnUprightNotMirrored() {
        let size = TextMetrics.size(of: "T", fontSize: 80)
        let pixels = render(.text(origin: CGPoint(x: 20, y: 20), string: "T"), width: 200, height: 200)
        let middle = 20 + Int(size.height / 2)

        let topHalf = redPixelCount(in: pixels, x: 20...(20 + Int(size.width)), y: 20..<middle)
        let bottomHalf = redPixelCount(
            in: pixels, x: 20...(20 + Int(size.width)), y: middle..<(20 + Int(size.height)))

        #expect(topHalf > bottomHalf)
    }

    @Test func arrowHasAShaftAndAFilledHeadAtItsEnd() {
        // 矢じりの長さは 48（線幅4の12倍）なので、軸と矢じりが分かれるよう長い矢印にする
        let pixels = render(.arrow(start: CGPoint(x: 10, y: 50), end: CGPoint(x: 190, y: 50)), width: 200)

        #expect(pixels[12, 50].isRed)
        #expect(pixels[50, 50].isRed)
        // 軸の太さ（±2）より外側で、矢じりの内側
        #expect(pixels[170, 57].isRed)
        #expect(pixels[170, 43].isRed)
        // 始点側には矢じりが無い
        #expect(pixels[20, 55].isWhite)
        #expect(pixels[50, 60].isWhite)
        #expect(pixels[5, 50].isWhite)
        #expect(pixels[196, 50].isWhite)
    }

    @Test func arrowShaftTapersFromAThinTailToAThickerNeck() {
        let thick = Style(color: .red, lineWidth: 8, fontSize: 28)
        let base = TestImages.solid(width: 400, height: 100)
        let annotation = Annotation(
            shape: .arrow(start: CGPoint(x: 10, y: 50), end: CGPoint(x: 390, y: 50)), style: thick)
        let pixels = PixelBuffer(AnnotationRenderer.render(base, annotations: [annotation])!)

        let nearTail = redPixelCount(in: pixels, x: 14...14, y: 0..<100)
        let middle = redPixelCount(in: pixels, x: 200...200, y: 0..<100)

        #expect(nearTail >= 2)
        #expect(nearTail < middle)
    }

    @Test func arrowShaftGrowsWithTheHeadInsteadOfStayingAtTheLineWidth() {
        // 線幅4でも、矢じり（長さ48）に合わせて首の太さは約17px。線幅どおりの4pxではない
        let pixels = render(.arrow(start: CGPoint(x: 10, y: 50), end: CGPoint(x: 190, y: 50)), width: 200)

        let neckThickness = redPixelCount(in: pixels, x: 140...140, y: 0..<100)

        #expect(neckThickness >= 14)
    }

    @Test func ellipseIsStrokedOnItsOutlineOnly() {
        let pixels = render(.ellipse(CGRect(x: 10, y: 20, width: 80, height: 40)))

        #expect(pixels[50, 20].isRed)
        #expect(pixels[50, 60].isRed)
        #expect(pixels[10, 40].isRed)
        #expect(pixels[90, 40].isRed)
        #expect(pixels[50, 40].isWhite)
        #expect(pixels[11, 21].isWhite)
        #expect(pixels[89, 59].isWhite)
    }

    @Test func rectangleIsStrokedOnItsOutlineOnly() {
        let pixels = render(.rectangle(CGRect(x: 10, y: 20, width: 50, height: 40)))

        #expect(pixels[35, 20].isRed)
        #expect(pixels[35, 60].isRed)
        #expect(pixels[10, 40].isRed)
        #expect(pixels[60, 40].isRed)
        #expect(pixels[35, 40].isWhite)
        #expect(pixels[5, 5].isWhite)
        #expect(pixels[80, 80].isWhite)
    }
}
