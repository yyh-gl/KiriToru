import Testing

@testable import ShotKitCore

@Suite struct EditorShortcutTests {
    @Test(arguments: [
        ("z", false, EditorShortcut.undo),
        ("z", true, EditorShortcut.redo),
        // Shiftを押すと charactersIgnoringModifiers は大文字を返す
        ("Z", true, EditorShortcut.redo),
        ("c", false, EditorShortcut.copy),
        ("s", false, EditorShortcut.save),
    ])
    func commandKeyResolvesToAnEditorAction(characters: String, shift: Bool, expected: EditorShortcut) {
        #expect(EditorShortcut.resolve(characters: characters, shift: shift) == expected)
    }

    @Test(arguments: [nil, "", "x", "zz"] as [String?])
    func unrelatedKeysResolveToNothing(characters: String?) {
        #expect(EditorShortcut.resolve(characters: characters, shift: false) == nil)
    }
}
