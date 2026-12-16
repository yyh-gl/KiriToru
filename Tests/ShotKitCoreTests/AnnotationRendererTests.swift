import CoreGraphics
import Foundation
import Testing

@testable import ShotKitCore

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
        let pixels = render(.arrow(start: CGPoint(x: 10, y: 50), end: CGPoint(x: 90, y: 50)))

        #expect(pixels[12, 50].isRed)
        #expect(pixels[50, 50].isRed)
        // 軸の太さ（±2）より外側で、矢じりの内側
        #expect(pixels[78, 53].isRed)
        #expect(pixels[78, 46].isRed)
        // 始点側には矢じりが無い
        #expect(pixels[20, 55].isWhite)
        #expect(pixels[50, 60].isWhite)
        #expect(pixels[5, 50].isWhite)
        #expect(pixels[96, 50].isWhite)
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
