import CoreGraphics

/// How wide a line is drawn. One choice sets the line width and, through it, the mosaic's coarseness. Font size
/// is chosen on its own (see `FontSize`).
public enum Thickness: CaseIterable, Sendable {
    case thin, medium, thick

    public var lineWidth: CGFloat {
        switch self {
        case .thin: 2
        case .medium: 4
        case .thick: 8
        }
    }
}
