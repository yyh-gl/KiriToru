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
    public static let orange = RGBA(red: 1, green: 0.58, blue: 0)
    public static let yellow = RGBA(red: 1, green: 0.8, blue: 0)
    public static let green = RGBA(red: 0.2, green: 0.78, blue: 0.35)
    public static let blue = RGBA(red: 0, green: 0.48, blue: 1)
    public static let black = RGBA(red: 0, green: 0, blue: 0)
    public static let white = RGBA(red: 1, green: 1, blue: 1)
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

    /// How far the white outline reaches beyond a shape's line, on each side of it.
    var lineOutlineWidth: CGFloat { max(2, lineWidth / 2) }

    /// How far the white outline reaches beyond the letters.
    var textOutlineWidth: CGFloat { max(1.5, fontSize * 0.07) }

    /// The side of a mosaic block in image pixels. A block has to stay about as large as a letter of ordinary
    /// Retina text, or the text can still be read.
    var mosaicBlockSize: Int {
        max(Self.minimumMosaicBlockSize, Int(lineWidth * Self.mosaicBlockSizePerLineWidth))
    }

    public static let `default` = Style(color: .red, lineWidth: Thickness.medium.lineWidth, fontSize: 28)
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

    /// Encloses what is drawn, including an arrow's head, which reaches past the line from start to end.
    public var bounds: CGRect {
        let box = shape.bounds(fontSize: style.fontSize)
        guard case let .arrow(start, end) = shape else { return box }
        let (left, right) = ArrowGeometry.headPoints(start: start, end: end, lineWidth: style.lineWidth)
        return box.union(Selection.rect(from: left, to: right))
    }

    /// Whether `point` is on the annotation or within `tolerance` of it. An arrow is hit anywhere on its shaft
    /// and head, which get much wider than `tolerance` when the arrow is long.
    public func contains(_ point: CGPoint, tolerance: CGFloat) -> Bool {
        if shape.contains(point, tolerance: tolerance, fontSize: style.fontSize) { return true }
        guard case let .arrow(start, end) = shape else { return false }
        return ArrowGeometry.outlines(start: start, end: end, lineWidth: style.lineWidth).contains { outline in
            outline.contains(point)
                || outline.copy(strokingWithWidth: tolerance * 2, lineCap: .round, lineJoin: .round, miterLimit: 1)
                    .contains(point)
        }
    }
}
