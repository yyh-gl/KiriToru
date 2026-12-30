import CoreGraphics
import Testing

@testable import OwlmightyCore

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

    @Test func eachCornerIsMarkedByABracketAlongItsTwoSides() {
        let brackets = Selection.cornerBrackets(of: CGRect(x: 10, y: 20, width: 100, height: 60), length: 12)

        #expect(brackets == [
            [CGPoint(x: 10, y: 32), CGPoint(x: 10, y: 20), CGPoint(x: 22, y: 20)],
            [CGPoint(x: 98, y: 20), CGPoint(x: 110, y: 20), CGPoint(x: 110, y: 32)],
            [CGPoint(x: 110, y: 68), CGPoint(x: 110, y: 80), CGPoint(x: 98, y: 80)],
            [CGPoint(x: 22, y: 80), CGPoint(x: 10, y: 80), CGPoint(x: 10, y: 68)],
        ])
    }

    @Test func bracketsOfASmallSelectionLeaveAGapBetweenThem() {
        let brackets = Selection.cornerBrackets(of: CGRect(x: 0, y: 0, width: 30, height: 60), length: 12)

        #expect(brackets.first == [CGPoint(x: 0, y: 12), CGPoint(x: 0, y: 0), CGPoint(x: 10, y: 0)])
    }

    @Test(arguments: [CGSize(width: 23, height: 100), CGSize(width: 100, height: 23), CGSize(width: 0, height: 0)])
    func aSelectionTooSmallForBracketsHasNone(size: CGSize) {
        #expect(Selection.cornerBrackets(of: CGRect(origin: .zero, size: size), length: 12).isEmpty)
    }
}
