public enum EditorShortcut: Equatable, Sendable {
    case undo, redo, copy, save

    /// `characters` is `NSEvent.charactersIgnoringModifiers` of a ⌘ key press. It still reflects Shift
    /// (⇧⌘Z arrives as "Z"), so the letter is compared case-insensitively.
    public static func resolve(characters: String?, shift: Bool) -> EditorShortcut? {
        switch characters?.lowercased() {
        case "z": shift ? .redo : .undo
        case "c": .copy
        case "s": .save
        default: nil
        }
    }
}
