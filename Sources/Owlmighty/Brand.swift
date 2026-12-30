import AppKit
import OwlmightyCore
import SwiftUI

extension NSColor {
    /// The app icon's kind of orange, darkened until white text on it reaches a contrast of 4.5:1.
    static let brand = NSColor(srgbRed: 0.74, green: 0.35, blue: 0.05, alpha: 1)
    /// A lighter orange, close to the app icon, for marks on a dark background.
    static let brandLight = NSColor(srgbRed: 0.93, green: 0.6, blue: 0.24, alpha: 1)
}

extension Color {
    static let brand = Color(nsColor: .brand)
}

extension RGBA {
    var cgColor: CGColor {
        get { CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha) }
        set {
            guard let color = NSColor(cgColor: newValue)?.usingColorSpace(.sRGB) else { return }
            self = RGBA(
                red: Double(color.redComponent), green: Double(color.greenComponent),
                blue: Double(color.blueComponent), alpha: Double(color.alphaComponent))
        }
    }
}
