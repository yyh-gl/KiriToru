import CoreGraphics

/// How heavy an annotation is drawn. One choice sets the line width, the font size and the mosaic's coarseness.
public enum Thickness: CaseIterable, Sendable {
    case thin, medium, thick

    public var lineWidth: CGFloat {
        switch self {
        case .thin: 2
        case .medium: 4
        case .thick: 8
        }
    }

    public var fontSize: CGFloat {
        switch self {
        case .thin: 18
        case .medium: 28
        case .thick: 44
        }
    }
}
