import CoreGraphics

struct Pixel: Equatable {
    var red: Double
    var green: Double
    var blue: Double
    var alpha: Double

    static let white = Pixel(red: 1, green: 1, blue: 1, alpha: 1)
    static let black = Pixel(red: 0, green: 0, blue: 0, alpha: 1)

    var isRed: Bool { red > 0.9 && green < 0.35 && blue < 0.35 }
    var isWhite: Bool { red > 0.99 && green > 0.99 && blue > 0.99 }
}

/// An image decoded once into RGBA bytes so that many pixels can be read cheaply.
struct PixelBuffer {
    let width: Int
    let height: Int
    private let bytes: [UInt8]

    init(_ image: CGImage) {
        width = image.width
        height = image.height
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        bytes.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                bytesPerRow: image.width * 4, space: TestImages.colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        }
        self.bytes = bytes
    }

    /// Reads the pixel at (x, y) counted from the top-left corner.
    subscript(x: Int, y: Int) -> Pixel {
        let offset = (y * width + x) * 4
        return Pixel(
            red: Double(bytes[offset]) / 255, green: Double(bytes[offset + 1]) / 255,
            blue: Double(bytes[offset + 2]) / 255, alpha: Double(bytes[offset + 3]) / 255)
    }
}

enum TestImages {
    static let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!

    static func solid(
        width: Int, height: Int, color: Pixel = .white,
        space: CGColorSpace = colorSpace, bitsPerComponent: Int = 8
    ) -> CGImage {
        let alpha = space.model == .rgb ? CGImageAlphaInfo.premultipliedLast : CGImageAlphaInfo.none
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: bitsPerComponent, bytesPerRow: 0,
            space: space, bitmapInfo: alpha.rawValue)!
        context.setFillColor(red: color.red, green: color.green, blue: color.blue, alpha: color.alpha)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()!
    }

    /// An sRGB image whose pixels are chosen by `color`, with (0, 0) at the top-left corner.
    static func make(width: Int, height: Int, color: (_ x: Int, _ y: Int) -> Pixel) -> CGImage {
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        for y in 0..<height {
            for x in 0..<width {
                let pixel = color(x, y)
                context.setFillColor(red: pixel.red, green: pixel.green, blue: pixel.blue, alpha: pixel.alpha)
                context.fill(CGRect(x: x, y: height - 1 - y, width: 1, height: 1))
            }
        }
        return context.makeImage()!
    }

    static func checkerboard(width: Int, height: Int) -> CGImage {
        make(width: width, height: height) { x, y in (x + y).isMultiple(of: 2) ? .white : .black }
    }
}
