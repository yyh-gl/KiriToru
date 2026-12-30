import CoreGraphics

/// The sizes a text annotation can step through. In image pixels, the same unit `Style.fontSize` uses.
public enum FontSize {
    public static let steps: [CGFloat] = [14, 18, 22, 28, 36, 44, 56, 72]

    /// The smallest step above `size`, or the largest step when there is none.
    public static func increased(from size: CGFloat) -> CGFloat {
        steps.first { $0 > size } ?? steps.last!
    }

    /// The largest step below `size`, or the smallest step when there is none.
    public static func decreased(from size: CGFloat) -> CGFloat {
        steps.last { $0 < size } ?? steps.first!
    }
}
