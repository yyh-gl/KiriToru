import CoreGraphics
import Testing

@testable import ShotKitCore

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
