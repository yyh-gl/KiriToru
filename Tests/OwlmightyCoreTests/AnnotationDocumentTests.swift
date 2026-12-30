import CoreGraphics
import Testing

@testable import OwlmightyCore

@Suite struct AnnotationDocumentTests {
    private let rect = Shape.rectangle(CGRect(x: 0, y: 0, width: 100, height: 100))
    private let arrow = Shape.arrow(start: CGPoint(x: 0, y: 200), end: CGPoint(x: 100, y: 200))

    @Test func addedAnnotationAppearsInTheListAndIsSelected() {
        var document = AnnotationDocument()

        let id = document.add(rect, style: .default)

        #expect(document.annotations.map(\.id) == [id])
        #expect(document.annotations.first?.shape == rect)
        #expect(document.annotations.first?.style == .default)
        #expect(document.selectedID == id)
    }

    @Test func selectingAPointOnAnOutlinePicksThatAnnotation() {
        var document = AnnotationDocument()
        let rectID = document.add(rect, style: .default)
        let arrowID = document.add(arrow, style: .default)

        document.select(at: CGPoint(x: 0, y: 50), tolerance: 5)
        #expect(document.selectedID == rectID)

        document.select(at: CGPoint(x: 50, y: 200), tolerance: 5)
        #expect(document.selectedID == arrowID)
    }

    @Test func overlappingAnnotationsResolveToTheFrontmostOne() {
        var document = AnnotationDocument()
        document.add(rect, style: .default)
        let front = document.add(Shape.rectangle(CGRect(x: 0, y: 0, width: 100, height: 100)), style: .default)
        document.select(at: .zero, tolerance: 5)

        document.select(at: CGPoint(x: 50, y: 0), tolerance: 5)

        #expect(document.selectedID == front)
    }

    @Test func selectingEmptySpaceClearsTheSelection() {
        var document = AnnotationDocument()
        document.add(rect, style: .default)

        document.select(at: CGPoint(x: 50, y: 50), tolerance: 5)

        #expect(document.selectedID == nil)
    }

    @Test func deletingRemovesOnlyTheSelectedAnnotationAndClearsSelection() {
        var document = AnnotationDocument()
        let rectID = document.add(rect, style: .default)
        document.add(arrow, style: .default)
        document.select(at: CGPoint(x: 0, y: 50), tolerance: 5)

        document.deleteSelected()

        #expect(document.annotations.map(\.id).contains(rectID) == false)
        #expect(document.annotations.count == 1)
        #expect(document.selectedID == nil)
    }

    @Test func deletingWithoutSelectionChangesNothing() {
        var document = AnnotationDocument()
        document.add(rect, style: .default)
        document.select(at: CGPoint(x: 50, y: 50), tolerance: 5)
        let before = document

        document.deleteSelected()

        #expect(document == before)
    }

    @Test func movingTranslatesOnlyTheSelectedAnnotation() {
        var document = AnnotationDocument()
        document.add(rect, style: .default)
        let arrowID = document.add(arrow, style: .default)

        document.moveSelected(by: CGVector(dx: 10, dy: -5))

        #expect(document.annotations[0].shape == rect)
        #expect(document.annotations.first { $0.id == arrowID }?.shape
            == .arrow(start: CGPoint(x: 10, y: 195), end: CGPoint(x: 110, y: 195)))
    }

    @Test func movingWithoutSelectionChangesNothing() {
        var document = AnnotationDocument()
        document.add(rect, style: .default)
        document.select(at: CGPoint(x: 50, y: 50), tolerance: 5)
        let before = document

        document.moveSelected(by: CGVector(dx: 10, dy: 10))

        #expect(document == before)
    }

    @Test func settingTextReplacesTheStringOfATextAnnotation() {
        var document = AnnotationDocument()
        let id = document.add(.text(origin: CGPoint(x: 5, y: 6), string: ""), style: .default)

        document.setText("Hello", for: id)

        #expect(document.annotations.first?.shape == .text(origin: CGPoint(x: 5, y: 6), string: "Hello"))
    }

    @Test func settingEmptyTextDeletesTheAnnotation() {
        var document = AnnotationDocument()
        let id = document.add(.text(origin: .zero, string: "Hello"), style: .default)

        document.setText("", for: id)

        #expect(document.annotations.isEmpty)
        #expect(document.selectedID == nil)
    }

    @Test func settingTextOnANonTextAnnotationChangesNothing() {
        var document = AnnotationDocument()
        let id = document.add(rect, style: .default)
        let before = document

        document.setText("Hello", for: id)

        #expect(document == before)
    }

    @Test func setFontSizeChangesOnlyTheFontSizeAndIsOneUndoStep() {
        var document = AnnotationDocument()
        let id = document.add(.text(origin: .zero, string: "Hello"), style: .default)

        document.setFontSize(56, for: id)

        #expect(document.annotations.first?.style.fontSize == 56)
        #expect(document.annotations.first?.shape == .text(origin: .zero, string: "Hello"))
        #expect(document.annotations.first?.style.color == Style.default.color)

        document.undo()
        #expect(document.annotations.first?.style.fontSize == Style.default.fontSize)
    }

    @Test func updateTextChangesTheStringAndFontSizeTogetherAsOneUndoStep() {
        var document = AnnotationDocument()
        let id = document.add(.text(origin: CGPoint(x: 5, y: 6), string: "Hello"), style: .default)

        document.updateText("Goodbye", fontSize: 56, for: id)

        #expect(document.annotations.first?.shape == .text(origin: CGPoint(x: 5, y: 6), string: "Goodbye"))
        #expect(document.annotations.first?.style.fontSize == 56)

        document.undo()
        #expect(document.annotations.first?.shape == .text(origin: CGPoint(x: 5, y: 6), string: "Hello"))
        #expect(document.annotations.first?.style.fontSize == Style.default.fontSize)
    }

    @Test func updatingTextToEmptyDeletesTheAnnotation() {
        var document = AnnotationDocument()
        let id = document.add(.text(origin: .zero, string: "Hello"), style: .default)

        document.updateText("", fontSize: 56, for: id)

        #expect(document.annotations.isEmpty)
        #expect(document.selectedID == nil)
    }

    @Test func undoRevertsAnAddAndRedoReappliesIt() {
        var document = AnnotationDocument()
        let id = document.add(rect, style: .default)

        document.undo()
        #expect(document.annotations.isEmpty)
        #expect(document.selectedID == nil)

        document.redo()
        #expect(document.annotations.map(\.id) == [id])
    }

    @Test func undoRestoresADeletedAnnotationAtItsOriginalPosition() {
        var document = AnnotationDocument()
        let first = document.add(rect, style: .default)
        let second = document.add(arrow, style: .default)
        document.select(at: CGPoint(x: 0, y: 50), tolerance: 5)
        document.deleteSelected()

        document.undo()

        #expect(document.annotations.map(\.id) == [first, second])
        document.redo()
        #expect(document.annotations.map(\.id) == [second])
    }

    @Test func undoRevertsAMoveAndRedoReappliesIt() {
        var document = AnnotationDocument()
        document.add(rect, style: .default)
        document.moveSelected(by: CGVector(dx: 10, dy: 10))

        document.undo()
        #expect(document.annotations.first?.shape == rect)

        document.redo()
        #expect(document.annotations.first?.shape == .rectangle(CGRect(x: 10, y: 10, width: 100, height: 100)))
    }

    @Test func undoRevertsATextChangeAndRedoReappliesIt() {
        var document = AnnotationDocument()
        let id = document.add(.text(origin: .zero, string: "old"), style: .default)
        document.setText("new", for: id)

        document.undo()
        #expect(document.annotations.first?.shape == .text(origin: .zero, string: "old"))

        document.redo()
        #expect(document.annotations.first?.shape == .text(origin: .zero, string: "new"))
    }

    @Test func undoAndRedoWithoutHistoryChangeNothing() {
        var document = AnnotationDocument()
        document.add(rect, style: .default)
        document.undo()
        let emptied = document
        document.undo()
        #expect(document == emptied)

        document.redo()
        let redone = document
        document.redo()
        #expect(document == redone)
    }

    @Test func aNewEditDiscardsTheRedoHistory() {
        var document = AnnotationDocument()
        document.add(rect, style: .default)
        document.undo()

        document.add(arrow, style: .default)
        document.redo()

        #expect(document.annotations.map(\.shape) == [arrow])
    }

    @Test func manyDragStepsAreUndoneAtOnce() {
        var document = AnnotationDocument()
        document.add(rect, style: .default)

        document.beginDrag()
        document.dragSelected(by: CGVector(dx: 1, dy: 0))
        document.dragSelected(by: CGVector(dx: 1, dy: 0))
        document.dragSelected(by: CGVector(dx: 1, dy: 1))
        #expect(document.annotations.first?.shape == .rectangle(CGRect(x: 3, y: 1, width: 100, height: 100)))

        document.undo()
        #expect(document.annotations.first?.shape == rect)
    }

    @Test func beginningADragWithoutSelectionRecordsNothing() {
        var document = AnnotationDocument()
        document.add(rect, style: .default)
        document.select(at: CGPoint(x: 50, y: 50), tolerance: 5)
        let before = document

        document.beginDrag()

        #expect(document == before)
    }

    @Test func laterAnnotationsAreAppendedAfterEarlierOnes() {
        var document = AnnotationDocument()

        let first = document.add(rect, style: .default)
        let second = document.add(arrow, style: .default)

        #expect(document.annotations.map(\.id) == [first, second])
        #expect(document.selectedID == second)
    }

    @Test func aMosaicPickedByItsInteriorCanBeMovedAndRestored() {
        var document = AnnotationDocument()
        let mosaic = Shape.mosaic(CGRect(x: 0, y: 0, width: 100, height: 100))
        let id = document.add(mosaic, style: .default)
        document.select(at: CGPoint(x: 300, y: 300), tolerance: 5)

        document.select(at: CGPoint(x: 50, y: 50), tolerance: 5)
        #expect(document.selectedID == id)

        document.moveSelected(by: CGVector(dx: 10, dy: 20))
        #expect(document.annotations.first?.shape == .mosaic(CGRect(x: 10, y: 20, width: 100, height: 100)))

        document.undo()
        #expect(document.annotations.first?.shape == mosaic)
    }

    private let text = Shape.text(origin: CGPoint(x: 10, y: 10), string: "secret")
    private let cover = CGRect(x: 0, y: 0, width: 200, height: 60)

    @Test func textHiddenUnderAMosaicCannotBeOpenedForEditing() {
        var document = AnnotationDocument()
        document.add(text, style: .default)
        document.add(.mosaic(cover), style: .default)

        #expect(document.editableText(at: CGPoint(x: 20, y: 20), tolerance: 5) == nil)
    }

    @Test func textPlacedOverAMosaicCanBeOpenedForEditing() {
        var document = AnnotationDocument()
        document.add(.mosaic(cover), style: .default)
        let id = document.add(text, style: .default)

        #expect(document.editableText(at: CGPoint(x: 20, y: 20), tolerance: 5)?.id == id)
    }

    @Test func outlinesInFrontOfATextDoNotBlockEditingIt() {
        var document = AnnotationDocument()
        let id = document.add(text, style: .default)
        document.add(.rectangle(CGRect(x: 20, y: 0, width: 100, height: 60)), style: .default)

        #expect(document.editableText(at: CGPoint(x: 20, y: 20), tolerance: 5)?.id == id)
        #expect(document.editableText(at: CGPoint(x: 500, y: 500), tolerance: 5) == nil)
    }

    @Test func anUntouchedDocumentHasNothingToUndoOrRedo() {
        let document = AnnotationDocument()

        #expect(!document.canUndo)
        #expect(!document.canRedo)
    }

    @Test func undoAndRedoAreAvailableExactlyWhileThereIsAStepToTake() {
        var document = AnnotationDocument()

        document.add(rect, style: .default)
        #expect(document.canUndo)
        #expect(!document.canRedo)

        document.undo()
        #expect(!document.canUndo)
        #expect(document.canRedo)

        document.add(arrow, style: .default)
        #expect(document.canUndo)
        #expect(!document.canRedo)
    }
}
