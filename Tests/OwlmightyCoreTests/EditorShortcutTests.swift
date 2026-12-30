import Testing

@testable import OwlmightyCore

@Suite struct EditorShortcutTests {
    typealias Case = (String, EditorShortcut.Modifiers, EditorShortcut)
    static let resolvingCases: [Case] = [
        ("z", .command, .undo),
        ("z", [.command, .shift], .redo),
        // Shiftを押すと charactersIgnoringModifiers は大文字を返す
        ("Z", [.command, .shift], .redo),
        ("c", .command, .copy),
        ("s", .command, .save),
        ("w", .command, .close),
        ("W", .command, .close),
        // Emacs風の Ctrl+W でも閉じられる
        ("w", .control, .close),
    ]

    @Test(arguments: resolvingCases)
    func keyCombinationResolvesToAnEditorAction(
        characters: String, modifiers: EditorShortcut.Modifiers, expected: EditorShortcut
    ) {
        #expect(EditorShortcut.resolve(characters: characters, modifiers: modifiers) == expected)
    }

    @Test(arguments: [nil, "", "x", "zz"] as [String?])
    func unrelatedKeysResolveToNothing(characters: String?) {
        #expect(EditorShortcut.resolve(characters: characters, modifiers: .command) == nil)
    }

    @Test(arguments: ["z", "c", "s"])
    func controlAloneOnlyClosesAndDoesNotTriggerCommandShortcuts(characters: String) {
        #expect(EditorShortcut.resolve(characters: characters, modifiers: .control) == nil)
    }

    @Test(arguments: ["w", "z", "c", "s"])
    func withoutCommandOrControlNothingIsTriggered(characters: String) {
        #expect(EditorShortcut.resolve(characters: characters, modifiers: []) == nil)
        #expect(EditorShortcut.resolve(characters: characters, modifiers: .shift) == nil)
    }
}
