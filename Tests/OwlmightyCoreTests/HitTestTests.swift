import CoreGraphics
import Testing

@testable import OwlmightyCore

@Suite struct HitTestTests {
    private let arrow = Shape.arrow(start: CGPoint(x: 0, y: 0), end: CGPoint(x: 100, y: 0))

    @Test(arguments: [
        (CGPoint(x: 50, y: 0), true),
        (CGPoint(x: 50, y: 5), true),
        (CGPoint(x: 50, y: -5), true),
        (CGPoint(x: 50, y: 5.5), false),
        (CGPoint(x: 103, y: 0), true),
        (CGPoint(x: 106, y: 0), false),
        (CGPoint(x: -3, y: 4), true),
        (CGPoint(x: -6, y: 0), false),
    ])
    func arrowIsHitWithinToleranceOfItsSegment(point: CGPoint, expected: Bool) {
        #expect(arrow.contains(point, tolerance: 5, fontSize: 16) == expected)
    }

    // With this style the head is 160 long and 160 wide, and the shaft next to it is 56 wide.
    private let longArrow = Annotation(
        shape: .arrow(start: CGPoint(x: 0, y: 0), end: CGPoint(x: 1000, y: 0)),
        style: Style(color: .red, lineWidth: 4, fontSize: 16))

    @Test(arguments: [
        (CGPoint(x: 870, y: 60), true),
        (CGPoint(x: 870, y: -60), true),
        (CGPoint(x: 870, y: 100), false),
        (CGPoint(x: 800, y: 20), true),
        (CGPoint(x: 100, y: 30), false),
        (CGPoint(x: 1004, y: 0), true),
    ])
    func longArrowIsHitAnywhereOnItsShaftAndHead(point: CGPoint, expected: Bool) {
        #expect(longArrow.contains(point, tolerance: 5) == expected)
    }

    @Test func arrowBoundsEncloseItsHead() {
        let bounds = longArrow.bounds

        #expect(abs(bounds.minY + 80) < 0.001 && abs(bounds.maxY - 80) < 0.001)
        #expect(bounds.minX == 0 && bounds.maxX == 1000)
    }

    @Test func arrowWithoutLengthIsHitAtItsPoint() {
        let point = CGPoint(x: 10, y: 10)
        let dot = Annotation(shape: .arrow(start: point, end: point), style: .default)

        #expect(dot.contains(point, tolerance: 5))
        #expect(!dot.contains(CGPoint(x: 30, y: 10), tolerance: 5))
    }

    private let rectangle = Shape.rectangle(CGRect(x: 10, y: 20, width: 100, height: 50))

    @Test(arguments: [
        (CGPoint(x: 10, y: 40), true),
        (CGPoint(x: 7, y: 40), true),
        (CGPoint(x: 14, y: 40), true),
        (CGPoint(x: 16, y: 40), false),
        (CGPoint(x: 60, y: 22), true),
        (CGPoint(x: 60, y: 70), true),
        (CGPoint(x: 60, y: 44), false),
        (CGPoint(x: 112, y: 72), true),
        (CGPoint(x: 120, y: 40), false),
        (CGPoint(x: 60, y: 10), false),
    ])
    func rectangleIsHitOnItsOutlineButNotInItsInterior(point: CGPoint, expected: Bool) {
        #expect(rectangle.contains(point, tolerance: 5, fontSize: 16) == expected)
    }

    private let mosaic = Shape.mosaic(CGRect(x: 10, y: 20, width: 100, height: 50))

    @Test(arguments: [
        (CGPoint(x: 60, y: 44), true),
        (CGPoint(x: 10, y: 20), true),
        (CGPoint(x: 6, y: 44), true),
        (CGPoint(x: 4, y: 44), false),
        (CGPoint(x: 60, y: 76), false),
    ])
    func mosaicIsHitAnywhereInsideIt(point: CGPoint, expected: Bool) {
        #expect(mosaic.contains(point, tolerance: 5, fontSize: 16) == expected)
    }

    private let ellipse = Shape.ellipse(CGRect(x: 0, y: 0, width: 200, height: 100))

    @Test(arguments: [
        (CGPoint(x: 100, y: 0), true),
        (CGPoint(x: 100, y: 4), true),
        (CGPoint(x: 100, y: 8), false),
        (CGPoint(x: 200, y: 50), true),
        (CGPoint(x: 196, y: 50), true),
        (CGPoint(x: 190, y: 50), false),
        (CGPoint(x: 205, y: 50), true),
        (CGPoint(x: 100, y: 50), false),
        (CGPoint(x: 0, y: 0), false),
    ])
    func ellipseIsHitOnItsOutlineButNotInItsInteriorOrBoundingCorner(point: CGPoint, expected: Bool) {
        #expect(ellipse.contains(point, tolerance: 5, fontSize: 16) == expected)
    }

    @Test func degenerateEllipseIsHitNearItsLine() {
        let flat = Shape.ellipse(CGRect(x: 0, y: 10, width: 0, height: 100))

        #expect(flat.contains(CGPoint(x: 3, y: 50), tolerance: 5, fontSize: 16))
        #expect(!flat.contains(CGPoint(x: 30, y: 50), tolerance: 5, fontSize: 16))
    }

    private let text = Shape.text(origin: CGPoint(x: 10, y: 10), string: "Hello")

    @Test(arguments: [
        (CGPoint(x: 12, y: 12), true),
        (CGPoint(x: 8, y: 8), true),
        (CGPoint(x: 1, y: 1), false),
        (CGPoint(x: 600, y: 20), false),
        (CGPoint(x: 20, y: 300), false),
    ])
    func textIsHitInsideItsBoundingBox(point: CGPoint, expected: Bool) {
        #expect(text.contains(point, tolerance: 3, fontSize: 20) == expected)
    }

    @Test func largerFontSizeEnlargesTheHitArea() {
        let point = CGPoint(x: 150, y: 40)

        #expect(!text.contains(point, tolerance: 3, fontSize: 20))
        #expect(text.contains(point, tolerance: 3, fontSize: 80))
    }

    @Test func emptyTextIsHitNearItsOrigin() {
        let empty = Shape.text(origin: CGPoint(x: 10, y: 10), string: "")

        #expect(empty.contains(CGPoint(x: 12, y: 15), tolerance: 3, fontSize: 20))
        #expect(!empty.contains(CGPoint(x: 100, y: 15), tolerance: 3, fontSize: 20))
    }

    @Test func zeroLengthArrowIsHitWithinToleranceOfItsPoint() {
        let dot = Shape.arrow(start: CGPoint(x: 10, y: 10), end: CGPoint(x: 10, y: 10))

        #expect(dot.contains(CGPoint(x: 13, y: 14), tolerance: 5, fontSize: 16))
        #expect(!dot.contains(CGPoint(x: 16, y: 10), tolerance: 5, fontSize: 16))
    }
}
