import CoreGraphics
import Foundation
import Testing

@testable import ShotKitCore

@Suite struct ImageCodecTests {
    @Test func renderedImageKeepsTheOriginalPixelSize() {
        let base = TestImages.solid(width: 321, height: 123)
        let annotation = Annotation(
            id: UUID(), shape: .rectangle(CGRect(x: 1, y: 1, width: 50, height: 50)), style: .default)

        let rendered = AnnotationRenderer.render(base, annotations: [annotation])

        #expect(rendered?.width == 321)
        #expect(rendered?.height == 123)
    }

    @Test func pngDataRoundTripsSizeAndPixels() throws {
        let red = Pixel(red: 1, green: 0, blue: 0, alpha: 1)
        let image = TestImages.solid(width: 40, height: 30, color: red)

        let data = try ImageCodec.pngData(from: image)
        let decoded = try ImageCodec.image(from: data)

        #expect(data.starts(with: [0x89, 0x50, 0x4E, 0x47]))
        #expect(decoded.width == 40)
        #expect(decoded.height == 30)
        #expect(PixelBuffer(decoded)[10, 10].isRed)
    }

    @Test func dataThatIsNotAnImageThrows() {
        #expect(throws: ImageCodec.Failure.unreadableImage) {
            try ImageCodec.image(from: Data("not an image".utf8))
        }
    }
}
