import CoreGraphics
import Foundation
import Testing

@testable import ShotKitCore

@Suite struct ArrowGeometryTests {
    private func isClose(_ a: CGPoint, _ b: CGPoint) -> Bool {
        abs(a.x - b.x) < 0.001 && abs(a.y - b.y) < 0.001
    }

    // 矢じりの長さは max(12, 線幅×4)、軸との角度は30度
    @Test func headPointsTrailBehindTheEndOfARightwardArrow() {
        let head = ArrowGeometry.headPoints(start: CGPoint(x: 0, y: 0), end: CGPoint(x: 100, y: 0), lineWidth: 3)

        let expected = [CGPoint(x: 100 - 12 * cos(Double.pi / 6), y: 6), CGPoint(x: 100 - 12 * cos(Double.pi / 6), y: -6)]
        #expect(expected.contains { isClose($0, head.0) })
        #expect(expected.contains { isClose($0, head.1) })
        #expect(!isClose(head.0, head.1))
    }

    @Test func headPointsFollowTheArrowDirection() {
        let head = ArrowGeometry.headPoints(start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 100), lineWidth: 3)

        let expected = [CGPoint(x: 6, y: 100 - 12 * cos(Double.pi / 6)), CGPoint(x: -6, y: 100 - 12 * cos(Double.pi / 6))]
        #expect(expected.contains { isClose($0, head.0) })
        #expect(expected.contains { isClose($0, head.1) })
    }

    @Test func headGrowsWithLineWidth() {
        let head = ArrowGeometry.headPoints(start: CGPoint(x: 0, y: 0), end: CGPoint(x: 200, y: 0), lineWidth: 10)

        // 長さ 40 → 軸方向に 40*cos30、軸に直交方向に 40*sin30 = 20
        #expect(isClose(head.0, CGPoint(x: 200 - 40 * cos(Double.pi / 6), y: 20)) || isClose(head.0, CGPoint(x: 200 - 40 * cos(Double.pi / 6), y: -20)))
    }

    @Test func zeroLengthArrowHasHeadCollapsedAtTheEnd() {
        let point = CGPoint(x: 5, y: 5)

        let head = ArrowGeometry.headPoints(start: point, end: point, lineWidth: 3)

        #expect(head.0 == point)
        #expect(head.1 == point)
    }
}
