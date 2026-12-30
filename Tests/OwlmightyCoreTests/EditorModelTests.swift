import CoreGraphics
import Testing

@testable import OwlmightyCore

@MainActor @Suite struct EditorModelTests {
    private let origin = CGPoint(x: 10, y: 20)
    private let blue = RGBA(red: 0, green: 0, blue: 1)
    private let rect = Shape.rectangle(CGRect(x: 0, y: 0, width: 100, height: 100))

    @Test func aNewEditorIsReadyToDrawADefaultArrow() {
        let model = EditorModel()

        #expect(model.tool == .arrow)
        #expect(model.style == .default)
        #expect(model.document.annotations.isEmpty)
    }

    @Test func colorThicknessAndFontSizeMakeUpTheStyle() {
        let model = EditorModel()

        model.color = blue
        model.thickness = .thick
        model.fontSize = 56

        #expect(model.style == Style(color: blue, lineWidth: 8, fontSize: 56))
    }

    // MARK: Typing new text

    @Test func typedTextBecomesAnAnnotationInTheCurrentStyleWhenCommitted() {
        let model = EditorModel()
        model.beginText(at: origin)
        model.type("hello")
        #expect(model.textInput?.string == "hello")
        #expect(model.document.annotations.isEmpty)

        model.color = blue
        model.commitText()

        #expect(model.textInput == nil)
        #expect(model.document.annotations.map(\.shape) == [.text(origin: origin, string: "hello")])
        #expect(model.document.annotations.first?.style == Style(color: blue, lineWidth: 4, fontSize: 28))
    }

    @Test func committingEmptyTextAddsNothing() {
        let model = EditorModel()
        model.beginText(at: origin)
        #expect(model.textInput != nil)

        model.commitText()

        #expect(model.textInput == nil)
        #expect(!model.document.canUndo)
    }

    @Test func startingAnotherTextKeepsTheOneBeingTyped() {
        let model = EditorModel()
        model.beginText(at: origin)
        model.type("first")

        model.beginText(at: CGPoint(x: 50, y: 60))

        #expect(model.document.annotations.map(\.shape) == [.text(origin: origin, string: "first")])
        #expect(model.textInput?.origin == CGPoint(x: 50, y: 60))
        #expect(model.textInput?.string == "")
    }

    @Test(arguments: [Tool.arrow, nil]) func changingTheToolCommitsTheText(_ tool: Tool?) {
        let model = EditorModel()
        model.tool = .text
        model.beginText(at: origin)
        model.type("hello")

        model.tool = tool

        #expect(model.textInput == nil)
        #expect(model.document.annotations.map(\.shape) == [.text(origin: origin, string: "hello")])
    }

    @Test func changingTheColorOrThicknessKeepsTheTextBeingTyped() {
        let model = EditorModel()
        model.beginText(at: origin)
        model.type("hello")

        model.color = blue
        model.thickness = .thick

        #expect(model.textInput?.string == "hello")
        #expect(model.document.annotations.isEmpty)
    }

    // MARK: Undo while typing

    @Test func undoWhileTypingOnlyDropsTheText() {
        let model = EditorModel()
        model.document.add(.rectangle(CGRect(x: 0, y: 0, width: 10, height: 10)), style: .default)
        model.beginText(at: origin)
        model.type("hello")

        model.undo()
        #expect(model.textInput == nil)
        #expect(model.document.annotations.count == 1)

        model.undo()
        #expect(model.document.annotations.isEmpty)
    }

    @Test func redoWhileTypingOnlyDropsTheText() {
        let model = EditorModel()
        model.document.add(.rectangle(CGRect(x: 0, y: 0, width: 10, height: 10)), style: .default)
        model.undo()
        model.beginText(at: origin)
        model.type("hello")

        model.redo()
        #expect(model.textInput == nil)
        #expect(model.document.annotations.isEmpty)

        model.redo()
        #expect(model.document.annotations.count == 1)
    }

    @Test func textBeingTypedCanBeUndoneEvenWithoutAnyHistory() {
        let model = EditorModel()
        #expect(!model.canUndo)

        model.beginText(at: origin)
        #expect(model.canUndo)

        model.undo()
        #expect(!model.canUndo)
    }

    // MARK: Editing existing text

    /// A model holding a small blue "hello" at `origin`, opened for editing while the palette is set differently.
    private func modelEditingHello() -> EditorModel {
        let model = EditorModel()
        model.document.add(.text(origin: origin, string: "hello"), style: helloStyle)
        #expect(model.editText(at: CGPoint(x: 15, y: 25), tolerance: 5))
        return model
    }

    private var helloStyle: Style { Style(color: blue, lineWidth: 2, fontSize: 18) }

    @Test func openingATextShowsItsOwnStringAndStyleInPlaceOfTheAnnotation() {
        let model = modelEditingHello()

        #expect(model.textInput?.string == "hello")
        #expect(model.textInput?.origin == origin)
        #expect(model.textInputStyle == helloStyle)
        #expect(model.visibleAnnotations.isEmpty)

        model.commitText()
        #expect(model.visibleAnnotations.count == 1)
    }

    @Test func newTextIsShownInTheCurrentStyle() {
        let model = EditorModel()
        model.beginText(at: origin)

        model.color = blue

        #expect(model.textInputStyle == Style(color: blue, lineWidth: 4, fontSize: 28))
    }

    @Test func whereThereIsNoTextNothingOpens() {
        let model = EditorModel()

        #expect(!model.editText(at: origin, tolerance: 5))
        #expect(model.textInput == nil)
    }

    @Test func openingATextKeepsTheOneBeingTyped() {
        let model = modelEditingHello()
        model.beginText(at: CGPoint(x: 300, y: 300))
        model.type("other")

        #expect(model.editText(at: CGPoint(x: 15, y: 25), tolerance: 5))

        #expect(model.textInput?.string == "hello")
        #expect(model.document.annotations.map(\.shape).last == .text(origin: CGPoint(x: 300, y: 300), string: "other"))
    }

    @Test func committingAnEditedTextChangesOnlyItsString() {
        let model = modelEditingHello()
        model.type("goodbye")
        model.color = .red

        model.commitText()

        #expect(model.document.annotations.map(\.shape) == [.text(origin: origin, string: "goodbye")])
        #expect(model.document.annotations.first?.style == helloStyle)
    }

    @Test func committingAnUnchangedTextLeavesTheHistoryAlone() {
        let model = modelEditingHello()

        model.commitText()
        model.undo()

        #expect(model.document.annotations.isEmpty)
        #expect(!model.canUndo)
    }

    @Test func clearingAnEditedTextRemovesIt() {
        let model = modelEditingHello()
        model.type("")

        model.commitText()

        #expect(model.document.annotations.isEmpty)
    }

    @Test func cancellingAnEditRestoresTheText() {
        let model = modelEditingHello()
        model.type("goodbye")

        model.cancelText()

        #expect(model.textInput == nil)
        #expect(model.visibleAnnotations.map(\.shape) == [.text(origin: origin, string: "hello")])
    }

    @Test func committingASizeChangeAloneKeepsTheStringAndCountsAsOneUndoStep() {
        let model = modelEditingHello()

        model.increaseFontSize()
        model.commitText()

        #expect(model.document.annotations.map(\.shape) == [.text(origin: origin, string: "hello")])
        #expect(model.document.annotations.first?.style.fontSize == 22)
        #expect(model.document.annotations.first?.style.color == helloStyle.color)

        model.undo()
        #expect(model.document.annotations.first?.style.fontSize == 18)
    }

    @Test func committingAStringAndSizeChangeTogetherUndoesBothInOneStep() {
        let model = modelEditingHello()
        model.type("goodbye")
        model.increaseFontSize()

        model.commitText()
        #expect(model.document.annotations.map(\.shape) == [.text(origin: origin, string: "goodbye")])
        #expect(model.document.annotations.first?.style.fontSize == 22)

        model.undo()
        #expect(model.document.annotations.map(\.shape) == [.text(origin: origin, string: "hello")])
        #expect(model.document.annotations.first?.style.fontSize == 18)
    }

    // MARK: Font size target resolution

    @Test func withNothingMoreSpecificTheDefaultSizeIsTheTarget() {
        let model = EditorModel()

        #expect(model.currentFontSize == 28)
        model.increaseFontSize()
        #expect(model.currentFontSize == 36)
        #expect(model.fontSize == 36)
    }

    @Test func whileTypingTheTextBeingTypedIsTheTarget() {
        let model = EditorModel()
        model.beginText(at: origin)

        #expect(model.currentFontSize == 28)
        model.increaseFontSize()

        #expect(model.currentFontSize == 36)
        #expect(model.textInput?.fontSize == 36)
        #expect(model.fontSize == 28)
    }

    @Test func whileEditingAnExistingTextItIsTheTarget() {
        let model = modelEditingHello()

        #expect(model.currentFontSize == 18)
        model.decreaseFontSize()

        #expect(model.currentFontSize == 14)
        #expect(model.textInput?.fontSize == 14)
        #expect(model.fontSize == 28)
    }

    @Test func aSelectedExistingTextIsTheTargetWhenNothingIsBeingTyped() {
        let model = EditorModel()
        model.tool = nil
        let id = model.document.add(.text(origin: origin, string: "hi"), style: helloStyle)
        model.document.select(at: origin, tolerance: 5)

        #expect(model.currentFontSize == 18)
        model.increaseFontSize()

        #expect(model.currentFontSize == 22)
        #expect(model.document.annotations.first { $0.id == id }?.style.fontSize == 22)
        #expect(model.fontSize == 28)
    }

    @Test func aSelectedNonTextAnnotationIsNotTheTarget() {
        let model = EditorModel()
        model.tool = nil
        model.document.add(rect, style: .default)
        model.document.select(at: CGPoint(x: 0, y: 50), tolerance: 5)

        #expect(model.currentFontSize == 28)
        model.increaseFontSize()

        #expect(model.fontSize == 36)
    }

    @Test func nothingSelectedFallsBackToTheDefaultSize() {
        let model = EditorModel()
        model.tool = nil
        model.document.add(.text(origin: origin, string: "hi"), style: helloStyle)
        // `add` leaves the new text selected; deselect it to try the "nothing selected" case.
        model.document.select(at: CGPoint(x: 9999, y: 9999), tolerance: 5)

        #expect(model.currentFontSize == 28)
    }

    @Test func fontSizeCannotGoPastTheLargestOrSmallestStep() {
        let model = EditorModel()
        model.fontSize = 72

        #expect(!model.canIncreaseFontSize)
        #expect(model.canDecreaseFontSize)
        model.increaseFontSize()
        #expect(model.fontSize == 72)

        model.fontSize = 14
        #expect(!model.canDecreaseFontSize)
        model.decreaseFontSize()
        #expect(model.fontSize == 14)
    }

    @Test func fontSizeIsRelevantWhileTypingOrWithTheTextToolOrAnExistingTextSelected() {
        let model = EditorModel()
        #expect(!model.isFontSizeRelevant)

        model.tool = .text
        #expect(model.isFontSizeRelevant)

        model.tool = .arrow
        #expect(!model.isFontSizeRelevant)

        model.beginText(at: origin)
        #expect(model.isFontSizeRelevant)
        model.cancelText()

        model.tool = nil
        model.document.add(.text(origin: origin, string: "hi"), style: helloStyle)
        model.document.select(at: origin, tolerance: 5)
        #expect(model.isFontSizeRelevant)

        model.document.add(rect, style: .default)
        model.document.select(at: CGPoint(x: 0, y: 50), tolerance: 5)
        #expect(!model.isFontSizeRelevant)
    }

    // MARK: Font size while typing

    @Test func increasingWhileTypingNewTextIsKeptWhenCommitted() {
        let model = EditorModel()
        model.beginText(at: origin)
        model.type("hello")

        model.increaseFontSize()
        model.increaseFontSize()
        model.commitText()

        #expect(model.document.annotations.first?.style.fontSize == 44)
        #expect(model.fontSize == 28)
    }

    @Test func undoWhileTypingDropsTheTextRegardlessOfItsFontSize() {
        let model = EditorModel()
        model.beginText(at: origin)
        model.type("hello")
        model.increaseFontSize()

        model.undo()

        #expect(model.textInput == nil)
        #expect(!model.document.canUndo)
    }

    @Test func redoWhileTypingDropsTheTextRegardlessOfItsFontSize() {
        let model = EditorModel()
        model.document.add(rect, style: .default)
        model.undo()
        model.beginText(at: origin)
        model.type("hello")
        model.increaseFontSize()

        model.redo()

        #expect(model.textInput == nil)
        #expect(model.document.annotations.isEmpty)
    }
}
