import CoreGraphics
import Testing

@testable import OwlmightyCore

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

    @Test(arguments: [
        // 横長の画像は幅で決まり、上下に余白ができる
        (CGSize(width: 800, height: 200), CGRect(x: 0, y: 150, width: 400, height: 100)),
        // 縦長の画像は高さで決まり、左右に余白ができる
        (CGSize(width: 200, height: 800), CGRect(x: 150, y: 0, width: 100, height: 400)),
        // 収まる画像は拡大しない
        (CGSize(width: 100, height: 60), CGRect(x: 150, y: 170, width: 100, height: 60)),
    ])
    func imageIsCenteredAtItsOwnProportionsAndNeverEnlarged(imageSize: CGSize, expected: CGRect) {
        let fitted = ViewMapping(imageSize: imageSize, fittingIn: CGRect(x: 0, y: 0, width: 400, height: 400))

        #expect(fitted.displayRect == expected)
        #expect(fitted.imageSize == imageSize)
    }

    @Test func imageStaysInsideAnAreaThatDoesNotStartAtZero() {
        let fitted = ViewMapping(
            imageSize: CGSize(width: 200, height: 200), fittingIn: CGRect(x: 24, y: 10, width: 100, height: 200))

        #expect(fitted.displayRect == CGRect(x: 24, y: 60, width: 100, height: 100))
    }

    @Test func anAreaWithoutAnySizeStillGivesAUsableScale() {
        let fitted = ViewMapping(imageSize: CGSize(width: 200, height: 100), fittingIn: .zero)

        #expect(fitted.scale > 0)
    }
}
