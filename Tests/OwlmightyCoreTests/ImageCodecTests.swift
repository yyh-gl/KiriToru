import CoreGraphics
import Foundation
import ImageIO
import Testing

@testable import OwlmightyCore

@Suite struct ImageCodecTests {
    @Test func renderedImageKeepsTheOriginalPixelSize() {
        let base = TestImages.solid(width: 321, height: 123)
        let annotation = Annotation(
            id: UUID(), shape: .rectangle(CGRect(x: 1, y: 1, width: 50, height: 50)), style: .default)

        let rendered = AnnotationRenderer.render(base, annotations: [annotation])

        #expect(rendered?.width == 321)
        #expect(rendered?.height == 123)
    }

    private var annotation: Annotation {
        Annotation(shape: .rectangle(CGRect(x: 1, y: 1, width: 20, height: 20)), style: .default)
    }

    @Test func renderingKeepsTheColorSpaceOfTheSourceImage() {
        let p3 = CGColorSpace(name: CGColorSpace.displayP3)!
        let base = TestImages.solid(width: 40, height: 40, space: p3)

        let rendered = AnnotationRenderer.render(base, annotations: [annotation])

        #expect(rendered?.colorSpace?.name == p3.name)
    }

    @Test func renderingKeepsTheBitDepthOfTheSourceImage() {
        let base = TestImages.solid(width: 40, height: 40, bitsPerComponent: 16)

        let rendered = AnnotationRenderer.render(base, annotations: [annotation])

        #expect(rendered?.bitsPerComponent == 16)
    }

    @Test func renderingFallsBackToSRGBWhenTheSourceIsNotRGB() {
        let gray = TestImages.solid(width: 40, height: 40, space: CGColorSpaceCreateDeviceGray())

        let rendered = AnnotationRenderer.render(gray, annotations: [annotation])

        #expect(rendered?.width == 40)
        #expect(rendered?.colorSpace?.name == CGColorSpace(name: CGColorSpace.sRGB)!.name)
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

    @Test func imageWithExifRotationIsReadUpright() throws {
        // 横長 40x30 の画像に「時計回りに90度回転して表示」(orientation 6) を付ける。表示上は 30x40 の縦長になるべき
        let image = TestImages.solid(width: 40, height: 30)
        let data = NSMutableData()
        let destination = CGImageDestinationCreateWithData(data, "public.tiff" as CFString, 1, nil)!
        CGImageDestinationAddImage(
            destination, image, [kCGImagePropertyOrientation: 6] as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))

        let decoded = try ImageCodec.image(from: data as Data)

        #expect(decoded.width == 30)
        #expect(decoded.height == 40)
    }

    @Test func dataThatIsNotAnImageThrows() {
        #expect(throws: ImageCodec.Failure.unreadableImage) {
            try ImageCodec.image(from: Data("not an image".utf8))
        }
    }
}
