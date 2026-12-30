import CoreGraphics
import Testing

@testable import OwlmightyCore

@Suite struct ShapeTests {
    @Test func rectangleToolDragCreatesNormalizedRectangle() {
        let shape = Shape.make(tool: .rectangle, from: CGPoint(x: 110, y: 70), to: CGPoint(x: 10, y: 20))

        #expect(shape == .rectangle(CGRect(x: 10, y: 20, width: 100, height: 50)))
    }

    @Test func ellipseToolDragCreatesNormalizedEllipse() {
        let shape = Shape.make(tool: .ellipse, from: CGPoint(x: 110, y: 20), to: CGPoint(x: 10, y: 70))

        #expect(shape == .ellipse(CGRect(x: 10, y: 20, width: 100, height: 50)))
    }

    @Test func mosaicToolDragCreatesNormalizedMosaic() {
        let shape = Shape.make(tool: .mosaic, from: CGPoint(x: 110, y: 70), to: CGPoint(x: 10, y: 20))

        #expect(shape == .mosaic(CGRect(x: 10, y: 20, width: 100, height: 50)))
    }

    @Test func textToolCreatesNoShapeByDragging() {
        let shape = Shape.make(tool: .text, from: CGPoint(x: 10, y: 20), to: CGPoint(x: 110, y: 70))

        #expect(shape == nil)
    }

    @Test func arrowToolDragKeepsDirectionFromStartToEnd() {
        let shape = Shape.make(tool: .arrow, from: CGPoint(x: 110, y: 70), to: CGPoint(x: 10, y: 20))

        #expect(shape == .arrow(start: CGPoint(x: 110, y: 70), end: CGPoint(x: 10, y: 20)))
    }

    @Test(arguments: [
        (Shape.arrow(start: CGPoint(x: 90, y: 70), end: CGPoint(x: 10, y: 20)), CGRect(x: 10, y: 20, width: 80, height: 50)),
        (Shape.rectangle(CGRect(x: 1, y: 2, width: 10, height: 20)), CGRect(x: 1, y: 2, width: 10, height: 20)),
        (Shape.ellipse(CGRect(x: 1, y: 2, width: 10, height: 20)), CGRect(x: 1, y: 2, width: 10, height: 20)),
        (Shape.mosaic(CGRect(x: 1, y: 2, width: 10, height: 20)), CGRect(x: 1, y: 2, width: 10, height: 20)),
    ])
    func boundsEnclosesTheShapeGeometry(shape: Shape, expected: CGRect) {
        #expect(shape.bounds(fontSize: 20) == expected)
    }

    @Test func textBoundsStartAtTheOriginAndGrowWithFontSize() {
        let shape = Shape.text(origin: CGPoint(x: 10, y: 20), string: "Hello")

        let small = shape.bounds(fontSize: 20)
        let large = shape.bounds(fontSize: 40)

        #expect(small.origin == CGPoint(x: 10, y: 20))
        #expect(small.width > 0 && small.height > 0)
        #expect(large.width > small.width && large.height > small.height)
    }

    @Test(arguments: [
        (Shape.arrow(start: CGPoint(x: 0, y: 0), end: CGPoint(x: 10, y: 5)),
         Shape.arrow(start: CGPoint(x: 3, y: -2), end: CGPoint(x: 13, y: 3))),
        (Shape.rectangle(CGRect(x: 1, y: 2, width: 10, height: 20)),
         Shape.rectangle(CGRect(x: 4, y: 0, width: 10, height: 20))),
        (Shape.ellipse(CGRect(x: 1, y: 2, width: 10, height: 20)),
         Shape.ellipse(CGRect(x: 4, y: 0, width: 10, height: 20))),
        (Shape.mosaic(CGRect(x: 1, y: 2, width: 10, height: 20)),
         Shape.mosaic(CGRect(x: 4, y: 0, width: 10, height: 20))),
        (Shape.text(origin: CGPoint(x: 1, y: 2), string: "Hi"),
         Shape.text(origin: CGPoint(x: 4, y: 0), string: "Hi")),
    ])
    func translationMovesEveryKindOfShapeWithoutResizingIt(original: Shape, expected: Shape) {
        #expect(original.translated(by: CGVector(dx: 3, dy: -2)) == expected)
    }
}
