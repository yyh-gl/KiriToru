import CoreGraphics
import Testing

@testable import KiriToruCore

@Suite struct ViewMappingTests {
    // 200x100 の画像を、ビュー上の (50, 10) から 400x200 の領域（2倍）に表示している
    let mapping = ViewMapping(imageSize: CGSize(width: 200, height: 100), displayRect: CGRect(x: 50, y: 10, width: 400, height: 200))

    @Test func viewPointMapsToImagePoint() {
        #expect(mapping.imagePoint(fromViewPoint: CGPoint(x: 250, y: 110)) == CGPoint(x: 100, y: 50))
        #expect(mapping.imagePoint(fromViewPoint: CGPoint(x: 50, y: 10)) == CGPoint(x: 0, y: 0))
    }

    @Test func imagePointMapsToViewPoint() {
        #expect(mapping.viewPoint(fromImagePoint: CGPoint(x: 100, y: 50)) == CGPoint(x: 250, y: 110))
        #expect(mapping.viewPoint(fromImagePoint: CGPoint(x: 200, y: 100)) == CGPoint(x: 450, y: 210))
    }

    @Test func lengthsAreScaledByDisplayScale() {
        #expect(mapping.scale == 2)
    }
}
