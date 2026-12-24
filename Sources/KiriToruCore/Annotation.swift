import CoreGraphics
import Foundation

public struct RGBA: Equatable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    public static let red = RGBA(red: 1, green: 0.2, blue: 0.2)

    /// The components are sRGB, so the color looks the same whatever color space it is drawn into.
    var cgColor: CGColor {
        CGColor(
            colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
            components: [red, green, blue, alpha].map { CGFloat($0) })!
    }
}

public struct Style: Equatable, Sendable {
    private static let minimumMosaicBlockSize = 16
    private static let mosaicBlockSizePerLineWidth: CGFloat = 6

    public var color: RGBA
    public var lineWidth: CGFloat
    public var fontSize: CGFloat

    public init(color: RGBA, lineWidth: CGFloat, fontSize: CGFloat) {
        self.color = color
        self.lineWidth = lineWidth
        self.fontSize = fontSize
    }

    /// The side of a mosaic block in image pixels. A block has to stay about as large as a letter of ordinary
    /// Retina text, or the text can still be read.
    var mosaicBlockSize: Int {
        max(Self.minimumMosaicBlockSize, Int(lineWidth * Self.mosaicBlockSizePerLineWidth))
    }

    public static let `default` = Style(color: .red, lineWidth: 4, fontSize: 28)
}

public struct Annotation: Equatable, Identifiable, Sendable {
    public let id: UUID
    public var shape: Shape
    public var style: Style

    public init(id: UUID = UUID(), shape: Shape, style: Style) {
        self.id = id
        self.shape = shape
        self.style = style
    }
}
