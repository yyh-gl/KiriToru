import CoreGraphics
import Foundation
import Testing

@testable import OwlmightyCore

@Suite struct ArrowGeometryTests {
    private func isClose(_ a: CGPoint, _ b: CGPoint) -> Bool {
        abs(a.x - b.x) < 0.001 && abs(a.y - b.y) < 0.001
    }

    // 矢じりの長さは矢印の長さの30%（線幅に応じた下限・上限あり）、軸との角度は30度
    @Test func headPointsTrailBehindTheEndOfARightwardArrow() {
        let head = ArrowGeometry.headPoints(start: CGPoint(x: 0, y: 0), end: CGPoint(x: 100, y: 0), lineWidth: 3)

        // 長さ 100 → 矢じり 30 → 軸方向に 30*cos30、直交方向に 30*sin30 = 15
        let expected = [CGPoint(x: 100 - 30 * cos(Double.pi / 6), y: 15), CGPoint(x: 100 - 30 * cos(Double.pi / 6), y: -15)]
        #expect(expected.contains { isClose($0, head.0) })
        #expect(expected.contains { isClose($0, head.1) })
        #expect(!isClose(head.0, head.1))
    }

    @Test func headPointsFollowTheArrowDirection() {
        let head = ArrowGeometry.headPoints(start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 100), lineWidth: 3)

        let expected = [CGPoint(x: 15, y: 100 - 30 * cos(Double.pi / 6)), CGPoint(x: -15, y: 100 - 30 * cos(Double.pi / 6))]
        #expect(expected.contains { isClose($0, head.0) })
        #expect(expected.contains { isClose($0, head.1) })
    }

    @Test func headGrowsWithTheArrowLength() {
        let short = ArrowGeometry.headLength(arrowLength: 100, lineWidth: 4)
        let long = ArrowGeometry.headLength(arrowLength: 200, lineWidth: 4)

        #expect(abs(short - 30) < 0.001)
        #expect(abs(long - 60) < 0.001)
    }

    @Test(arguments: [
        // 短い矢印は下限 max(14, 線幅×3) で止まる
        (40.0, 4.0, 14.0),
        (80.0, 10.0, 30.0),
        // 長い矢印は上限 線幅×40 で止まる
        (1000.0, 4.0, 160.0),
        (1000.0, 2.0, 80.0),
    ])
    func headLengthIsClampedByTheLineWidth(arrowLength: Double, lineWidth: Double, expected: Double) {
        #expect(abs(ArrowGeometry.headLength(arrowLength: arrowLength, lineWidth: lineWidth) - expected) < 0.001)
    }

    @Test func headNeverReachesBackPastTheStartOfTheArrow() {
        // 下限が矢印の長さより長くならないよう、矢じりは矢印の長さの半分までに収める
        let length = ArrowGeometry.headLength(arrowLength: 10, lineWidth: 10)

        #expect(length <= 5)
    }

    // 矢じりの幅は長さと同じ（30度×2）。首（矢じり側）はその35%、尻尾は首の30%
    @Test(arguments: [48.0, 120.0])
    func shaftWidthsScaleWithTheHead(headLength: Double) {
        let widths = ArrowGeometry.shaftWidths(headLength: headLength)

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
