import CoreGraphics
import Testing

@testable import OwlmightyCore

@Suite struct ImageScalingTests {
    private let red = Pixel(red: 1, green: 0, blue: 0, alpha: 1)

    @Test func downscaledImageHasTheRequestedPixelSizeAndKeepsItsColor() throws {
        let source = TestImages.solid(width: 400, height: 300, color: red)

        let scaled = try #require(ImageScaling.downscaled(source, toWidth: 100, height: 75))

        #expect(scaled.width == 100)
        #expect(scaled.height == 75)
        #expect(PixelBuffer(scaled)[50, 37].isRed)
    }

    @Test(arguments: [(400, 300), (800, 600), (401, 301)])
    func requestingTheSameOrALargerSizeReturnsTheOriginalImage(width: Int, height: Int) throws {
        let source = TestImages.solid(width: 400, height: 300, color: red)

        let result = try #require(ImageScaling.downscaled(source, toWidth: width, height: height))

        #expect(result === source)
    }

    @Test(arguments: [(0, 10), (10, 0), (-1, 10)])
    func nonPositiveSizesYieldNothing(width: Int, height: Int) {
        let source = TestImages.solid(width: 400, height: 300)

        #expect(ImageScaling.downscaled(source, toWidth: width, height: height) == nil)
    }

    @Test func downscalingKeepsTheColorSpace() throws {
        let p3 = CGColorSpace(name: CGColorSpace.displayP3)!
        let source = TestImages.solid(width: 400, height: 300, space: p3)

        let scaled = try #require(ImageScaling.downscaled(source, toWidth: 100, height: 75))

        #expect(scaled.colorSpace?.name == p3.name)
    }
}
