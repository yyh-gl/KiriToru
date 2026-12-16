import CoreGraphics
import Testing

@testable import KiriToruCore

@Suite struct SelectionTests {
    @Test(arguments: [
        (CGPoint(x: 10, y: 20), CGPoint(x: 110, y: 70)),
        (CGPoint(x: 110, y: 70), CGPoint(x: 10, y: 20)),
        (CGPoint(x: 110, y: 20), CGPoint(x: 10, y: 70)),
        (CGPoint(x: 10, y: 70), CGPoint(x: 110, y: 20)),
    ])
    func dragRectIsNormalizedRegardlessOfDirection(start: CGPoint, end: CGPoint) {
        let rect = Selection.rect(from: start, to: end)

        #expect(rect == CGRect(x: 10, y: 20, width: 100, height: 50))
    }

    @Test(arguments: [
        (CGPoint(x: -30, y: 40), CGPoint(x: 0, y: 40)),
        (CGPoint(x: 1500, y: 40), CGPoint(x: 1440, y: 40)),
        (CGPoint(x: 10, y: -5), CGPoint(x: 10, y: 0)),
        (CGPoint(x: 10, y: 950), CGPoint(x: 10, y: 900)),
        (CGPoint(x: 700, y: 450), CGPoint(x: 700, y: 450)),
        (CGPoint(x: 1440, y: 900), CGPoint(x: 1440, y: 900)),
    ])
    func pointerOutsideTheDisplayIsClampedOntoItsEdge(point: CGPoint, expected: CGPoint) {
        let display = CGRect(x: 0, y: 0, width: 1440, height: 900)

        #expect(Selection.clamp(point, to: display) == expected)
    }

    @Test(arguments: [
        (CGRect(x: 5, y: 5, width: 0, height: 0), false),
        (CGRect(x: 5, y: 5, width: 3, height: 100), false),
        (CGRect(x: 5, y: 5, width: 100, height: 3), false),
        (CGRect(x: 5, y: 5, width: 4, height: 4), true),
        (CGRect(x: 5, y: 5, width: 100, height: 50), true),
    ])
    func selectionSmallerThanMinimumSizeIsNotCapturable(rect: CGRect, expected: Bool) {
        #expect(Selection.isCapturable(rect) == expected)
    }
}
