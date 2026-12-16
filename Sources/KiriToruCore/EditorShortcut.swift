public enum EditorShortcut: Equatable, Sendable {
    case undo, redo, copy, save, close

    public struct Modifiers: OptionSet, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }

        public static let command = Modifiers(rawValue: 1 << 0)
        public static let control = Modifiers(rawValue: 1 << 1)
        public static let shift = Modifiers(rawValue: 1 << 2)
    }

    /// `characters` is `NSEvent.charactersIgnoringModifiers`. It still reflects Shift (⇧⌘Z arrives as "Z"),
    /// so the letter is compared case-insensitively. ⌘ runs every action; Ctrl+W additionally closes the
    /// window, Emacs style. Ctrl with any other letter is left to the text system.
    public static func resolve(characters: String?, modifiers: Modifiers) -> EditorShortcut? {
        let letter = characters?.lowercased()
        if modifiers.contains(.command) {
            switch letter {
            case "z": return modifiers.contains(.shift) ? .redo : .undo
            case "c": return .copy
            case "s": return .save
            case "w": return .close
            default: return nil
            }
        }
        if modifiers.contains(.control), letter == "w" { return .close }
        return nil
    }
}
