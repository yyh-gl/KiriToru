import CoreGraphics
import Testing

@testable import OwlmightyCore

@Suite struct EditorLayoutTests {
    private let visible = CGSize(width: 1600, height: 1000)
    private let margins = 2 * EditorLayout.canvasMargin

    /// The space the window leaves for the image itself.
    private func imageArea(of content: CGSize) -> CGSize {
        CGSize(width: content.width - margins, height: content.height - margins - EditorLayout.paletteHeight)
    }

    @Test func aCaptureThatFitsTheScreenIsShownAtTheSizeItHadThere() {
        let content = EditorLayout.contentSize(
            forImage: CGSize(width: 2000, height: 1200), pointsPerPixel: 0.5, visibleSize: visible)

        #expect(imageArea(of: content) == CGSize(width: 1000, height: 600))
    }

    @Test(arguments: [CGSize(width: 1600, height: 1000), CGSize(width: 4000, height: 1000), CGSize(width: 1000, height: 4000)])
    func aCaptureTooLargeForTheScreenShrinksInProportionToNineTenthsOfIt(imageSize: CGSize) {
        let content = EditorLayout.contentSize(forImage: imageSize, pointsPerPixel: 1, visibleSize: visible)

        #expect(content.width <= visible.width * 0.9 + 0.001)
        #expect(content.height <= visible.height * 0.9 + 0.001)
        let mapping = ViewMapping(imageSize: imageSize, fittingIn: CGRect(origin: .zero, size: imageArea(of: content)))
        let fillsWidth = abs(content.width - visible.width * 0.9) < 0.001
        let fillsHeight = abs(content.height - visible.height * 0.9) < 0.001
        #expect(fillsWidth || fillsHeight)
        #expect(mapping.scale < 1)
    }

    @Test func aTinyCaptureStillLeavesRoomForThePalette() {
        let content = EditorLayout.contentSize(
            forImage: CGSize(width: 20, height: 20), pointsPerPixel: 0.5, visibleSize: visible)

        #expect(content == EditorLayout.minimumContentSize)
    }

    @Test func theImageKeepsAMarginToTheEdgesOfTheCanvas() {
        let mapping = EditorLayout.imageMapping(
            imageSize: CGSize(width: 1000, height: 1000), canvasSize: CGSize(width: 248, height: 148))

        #expect(mapping.displayRect == CGRect(x: 74, y: 24, width: 100, height: 100))
    }
}
