import CoreGraphics
import Foundation
import Testing

@testable import ShotKitCore

@Suite struct ArrowGeometryTests {
    private func isClose(_ a: CGPoint, _ b: CGPoint) -> Bool {
        abs(a.x - b.x) < 0.001 && abs(a.y - b.y) < 0.001
    }

    // 矢じりの長さは max(44, 線幅×12)、軸との角度は30度
    @Test func headPointsTrailBehindTheEndOfARightwardArrow() {
        let head = ArrowGeometry.headPoints(start: CGPoint(x: 0, y: 0), end: CGPoint(x: 100, y: 0), lineWidth: 3)

        let expected = [CGPoint(x: 100 - 44 * cos(Double.pi / 6), y: 22), CGPoint(x: 100 - 44 * cos(Double.pi / 6), y: -22)]
        #expect(expected.contains { isClose($0, head.0) })
        #expect(expected.contains { isClose($0, head.1) })
        #expect(!isClose(head.0, head.1))
    }

    @Test func headPointsFollowTheArrowDirection() {
        let head = ArrowGeometry.headPoints(start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 100), lineWidth: 3)

        let expected = [CGPoint(x: 22, y: 100 - 44 * cos(Double.pi / 6)), CGPoint(x: -22, y: 100 - 44 * cos(Double.pi / 6))]
        #expect(expected.contains { isClose($0, head.0) })
        #expect(expected.contains { isClose($0, head.1) })
    }

    @Test func headGrowsWithLineWidth() {
        let head = ArrowGeometry.headPoints(start: CGPoint(x: 0, y: 0), end: CGPoint(x: 200, y: 0), lineWidth: 10)

        // 長さ 120 → 軸方向に 120*cos30、軸に直交方向に 120*sin30 = 60
        #expect(isClose(head.0, CGPoint(x: 200 - 120 * cos(Double.pi / 6), y: 60)) || isClose(head.0, CGPoint(x: 200 - 120 * cos(Double.pi / 6), y: -60)))
    }

    // 矢じりの幅は長さと同じ（30度×2）。首（矢じり側）はその35%、尻尾は首の30%
    @Test(arguments: [(4.0, 48.0), (10.0, 120.0)])
    func shaftWidthsScaleWithTheHead(lineWidth: Double, headLength: Double) {
        let widths = ArrowGeometry.shaftWidths(lineWidth: lineWidth)

        #expect(abs(widths.neck - headLength * 0.35) < 0.001)
        #expect(abs(widths.tail - headLength * 0.35 * 0.3) < 0.001)
    }

    @Test func zeroLengthArrowHasHeadCollapsedAtTheEnd() {
        let point = CGPoint(x: 5, y: 5)

        let head = ArrowGeometry.headPoints(start: point, end: point, lineWidth: 3)

        #expect(head.0 == point)
        #expect(head.1 == point)
    }
}
