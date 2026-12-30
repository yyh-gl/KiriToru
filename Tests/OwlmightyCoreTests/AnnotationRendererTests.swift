import CoreGraphics
import Foundation
import Testing

@testable import OwlmightyCore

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

    @Test func mosaicHidesDetailInsideItsRectangleAndLeavesTheRestUntouched() {
        let base = TestImages.checkerboard(width: 160, height: 160)
        let mosaic = Annotation(shape: .mosaic(CGRect(x: 40, y: 50, width: 60, height: 30)), style: style)

        let original = PixelBuffer(base)
        let pixels = PixelBuffer(AnnotationRenderer.render(base, annotations: [mosaic])!)

        for y in 0..<160 {
            for x in 0..<160 {
                if (40..<100).contains(x), (50..<80).contains(y) {
                    #expect(abs(pixels[x, y].red - 0.5) < 0.2, "inside (\(x), \(y))")
                } else {
                    #expect(pixels[x, y] == original[x, y], "outside (\(x), \(y))")
                }
            }
        }
    }

    @Test func mosaicShowsTheColorsOfThePlaceItCovers() {
        let base = TestImages.make(width: 96, height: 96) { _, y in
            y < 48 ? Pixel(red: 1, green: 0, blue: 0, alpha: 1) : Pixel(red: 0, green: 0, blue: 1, alpha: 1)
        }
        let mosaic = Annotation(shape: .mosaic(CGRect(x: 0, y: 0, width: 96, height: 96)), style: style)

        let pixels = PixelBuffer(AnnotationRenderer.render(base, annotations: [mosaic])!)

        #expect(pixels[48, 10].red > 0.8 && pixels[48, 10].blue < 0.2)
        #expect(pixels[48, 85].blue > 0.8 && pixels[48, 85].red < 0.2)
    }

    @Test func mosaicDoesNotLetTheOriginalShowThroughATranslucentImage() {
        let base = TestImages.make(width: 96, height: 96) { x, _ in
            Pixel(red: 0, green: 0, blue: 0, alpha: x.isMultiple(of: 2) ? 1 : 0)
        }
        let mosaic = Annotation(shape: .mosaic(CGRect(x: 0, y: 0, width: 96, height: 96)), style: style)

        let pixels = PixelBuffer(AnnotationRenderer.render(base, annotations: [mosaic])!)

        // 隣り合う列は、元の画像では不透明と透明。隠れていれば同じブロックの同じ色になる
        for x in stride(from: 0, to: 96, by: 2) {
            #expect(pixels[x, 48] == pixels[x + 1, 48], "x = \(x)")
        }
        #expect(pixels[48, 48].alpha > 0.3 && pixels[48, 48].alpha < 0.7)
    }

    @Test func mosaicFullyHidesPixelsItsEdgesOnlyPartlyCover() {
        let base = TestImages.checkerboard(width: 160, height: 160)
        let mosaic = Annotation(
            shape: .mosaic(CGRect(x: 40.9, y: 50.9, width: 58.2, height: 28.2)), style: style)

        let pixels = PixelBuffer(AnnotationRenderer.render(base, annotations: [mosaic])!)

        for x in 40..<100 {
            #expect(abs(pixels[x, 50].red - 0.5) < 0.2, "top (\(x))")
            #expect(abs(pixels[x, 79].red - 0.5) < 0.2, "bottom (\(x))")
        }
        for y in 50..<80 {
            #expect(abs(pixels[40, y].red - 0.5) < 0.2, "left (\(y))")
            #expect(abs(pixels[99, y].red - 0.5) < 0.2, "right (\(y))")
        }
    }

    @Test func mosaicReachesTheFarEdgesOfAnImageThatIsNotAMultipleOfTheBlockSize() {
        let base = TestImages.checkerboard(width: 170, height: 130)
        let mosaic = Annotation(shape: .mosaic(CGRect(x: 0, y: 0, width: 170, height: 130)), style: style)

        let pixels = PixelBuffer(AnnotationRenderer.render(base, annotations: [mosaic])!)

        #expect((0..<130).allSatisfy { abs(pixels[169, $0].red - 0.5) < 0.2 })
        #expect((0..<170).allSatisfy { abs(pixels[$0, 129].red - 0.5) < 0.2 })
    }

    @Test func mosaicExtendingBeyondTheImageHidesThePartInsideIt() {
        let base = TestImages.checkerboard(width: 100, height: 100)
        let mosaic = Annotation(shape: .mosaic(CGRect(x: 60, y: -50, width: 300, height: 100)), style: style)

        let image = AnnotationRenderer.render(base, annotations: [mosaic])!
        let pixels = PixelBuffer(image)

        #expect(image.width == 100 && image.height == 100)
        #expect((0..<50).allSatisfy { abs(pixels[99, $0].red - 0.5) < 0.2 })
        #expect(pixels[99, 50] == PixelBuffer(base)[99, 50])
    }

    @Test func mosaicHidesEarlierAnnotationsButNotLaterOnes() {
        let base = TestImages.solid(width: 100, height: 100)
        let line = Annotation(
            shape: .arrow(start: CGPoint(x: 10, y: 50), end: CGPoint(x: 90, y: 50)),
            style: Style(color: .red, lineWidth: 8, fontSize: 28))
        let mosaic = Annotation(shape: .mosaic(CGRect(x: 0, y: 0, width: 100, height: 100)), style: style)

        let hidden = PixelBuffer(AnnotationRenderer.render(base, annotations: [line, mosaic])!)
        let visible = PixelBuffer(AnnotationRenderer.render(base, annotations: [mosaic, line])!)

        #expect(hidden[60, 50].isWhite)
        #expect(visible[60, 50].isRed)
    }

    // MARK: White outline

    private func renderOnBlack(_ shape: Shape, style: Style) -> PixelBuffer {
        let base = TestImages.solid(width: 300, height: 120, color: .black)
        return PixelBuffer(AnnotationRenderer.render(base, annotations: [Annotation(shape: shape, style: style)])!)
    }

    @Test(arguments: [
        Shape.rectangle(CGRect(x: 30, y: 30, width: 100, height: 60)),
        .ellipse(CGRect(x: 30, y: 30, width: 100, height: 60)),
        .arrow(start: CGPoint(x: 20, y: 100), end: CGPoint(x: 280, y: 30)),
        .text(origin: CGPoint(x: 20, y: 30), string: "Ag 日本語"),
    ])
    func whiteSeparatesTheColorFromTheBackgroundAllAround(shape: Shape) {
        let pixels = renderOnBlack(shape, style: style)

        var red = 0
        var touching = 0
        for y in 1..<119 {
            for x in 1..<299 where pixels[x, y].isRed {
                red += 1
                let neighbors = [pixels[x - 1, y], pixels[x + 1, y], pixels[x, y - 1], pixels[x, y + 1]]
                if neighbors.contains(.black) { touching += 1 }
            }
        }

        #expect(red > 100)
        #expect(touching == 0)
    }

    @Test(arguments: [(2.0, 2), (4.0, 2), (8.0, 4)])
    func rectangleIsOutlinedOnBothSidesOfItsLineInProportionToIt(lineWidth: CGFloat, outline: Int) {
        let pixels = renderOnBlack(
            .rectangle(CGRect(x: 50, y: 30, width: 100, height: 60)),
            style: Style(color: .red, lineWidth: lineWidth, fontSize: 28))
        let row = (0..<300).map { pixels[$0, 60] }
        let half = Int(lineWidth / 2)

        #expect(row[(50 - half)..<(50 + half)].allSatisfy { $0.isRed })
        #expect(row[(50 - half - outline)..<(50 - half)].allSatisfy { $0.isWhite })
        #expect(row[(50 + half)..<(50 + half + outline)].allSatisfy { $0.isWhite })
        #expect(row[0..<(50 - half - outline)].allSatisfy { $0 == .black })
        #expect(row[(50 + half + outline)..<100].allSatisfy { $0 == .black })
    }

    @Test func largerTextHasAWiderOutline() {
        func outlineAboveTheStem(fontSize: CGFloat) -> Int {
            let pixels = renderOnBlack(
                .text(origin: CGPoint(x: 50, y: 10), string: "I"),
                style: Style(color: .red, lineWidth: 4, fontSize: fontSize))
            let middle = 50 + Int(TextMetrics.size(of: "I", fontSize: fontSize).width / 2)
            return (0..<120).filter { pixels[middle, $0].isWhite }.count
        }

        #expect(outlineAboveTheStem(fontSize: 28) > 0)
        #expect(outlineAboveTheStem(fontSize: 72) > outlineAboveTheStem(fontSize: 28))
    }

    @Test func arrowHasNoWhiteSeamWhereTheHeadMeetsTheShaft() {
        let pixels = renderOnBlack(.arrow(start: CGPoint(x: 20, y: 60), end: CGPoint(x: 280, y: 60)), style: style)

        #expect((24..<276).allSatisfy { pixels[$0, 60].isRed })
    }
}
