import CoreGraphics
import CoreText

public enum TextMetrics {
    public static let fontName = "Helvetica-Bold"

    public static func font(size: CGFloat) -> CTFont {
        CTFontCreateWithName(fontName as CFString, size, nil)
    }

    /// Width of the text and the line height (ascent + descent + leading) at `fontSize`.
    public static func size(of string: String, fontSize: CGFloat) -> CGSize {
        let font = font(size: fontSize)
        let height = CTFontGetAscent(font) + CTFontGetDescent(font) + CTFontGetLeading(font)
        guard !string.isEmpty else { return CGSize(width: 0, height: height) }
        let attributed = CFAttributedStringCreate(
            nil, string as CFString, [kCTFontAttributeName: font] as CFDictionary)!
        let line = CTLineCreateWithAttributedString(attributed)
        return CGSize(width: CTLineGetTypographicBounds(line, nil, nil, nil), height: height)
    }
}
