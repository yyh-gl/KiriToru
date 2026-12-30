import CoreGraphics
import Foundation
import Observation

/// Everything the editor's palette and canvas share: the chosen tool and style, the annotations, and the text
/// being typed.
@MainActor @Observable
public final class EditorModel {
    /// Text that is being typed. It isn't part of the document until it is committed.
    public struct TextInput: Equatable, Identifiable, Sendable {
        public let id = UUID()
        public let origin: CGPoint
        public fileprivate(set) var string: String
        public fileprivate(set) var fontSize: CGFloat
        /// The annotation being edited, or nil for a new one.
        fileprivate let edited: Annotation?
    }

    /// `nil` means the select/move tool.
    public var tool: Tool? = .arrow {
        didSet { commitText() }
    }
    public var color = Style.default.color
    public var thickness = Thickness.medium
    /// The font size for the next new text, except while something more specific is the target (see
    /// `isFontSizeRelevant` and the font size methods below).
    public var fontSize = Style.default.fontSize
    public var document = AnnotationDocument()
    public private(set) var textInput: TextInput?

    public init() {}

    public var style: Style { style(fontSize: fontSize) }
    private func style(fontSize: CGFloat) -> Style { Style(color: color, lineWidth: thickness.lineWidth, fontSize: fontSize) }

    /// Starts a new text whose top-left corner is at `origin`.
    public func beginText(at origin: CGPoint) {
        commitText()
        textInput = TextInput(origin: origin, string: "", fontSize: fontSize, edited: nil)
    }

    /// Opens the text at `point` for editing. Returns false when there is none.
    public func editText(at point: CGPoint, tolerance: CGFloat) -> Bool {
        commitText()
        guard let annotation = document.editableText(at: point, tolerance: tolerance),
              case let .text(origin, string) = annotation.shape
        else { return false }
        textInput = TextInput(origin: origin, string: string, fontSize: annotation.style.fontSize, edited: annotation)
        return true
    }

    /// An edited text keeps its own color and line width. A new one takes the style current when it is
    /// committed, so that is what has to be shown while typing. The font size always follows what is being
    /// typed, since it can be changed while typing (see `currentFontSize`).
    public var textInputStyle: Style {
        guard let textInput else { return style }
        let base = textInput.edited?.style ?? style
        return Style(color: base.color, lineWidth: base.lineWidth, fontSize: textInput.fontSize)
    }

    /// The annotations without the one whose text is being edited.
    public var visibleAnnotations: [Annotation] {
        document.annotations.filter { $0.id != textInput?.edited?.id }
    }

    public func type(_ string: String) {
        textInput?.string = string
    }

    public func commitText() {
        guard let input = textInput else { return }
        textInput = nil
        let shape = Shape.text(origin: input.origin, string: input.string)
        if let edited = input.edited {
            if shape != edited.shape || input.fontSize != edited.style.fontSize {
                document.updateText(input.string, fontSize: input.fontSize, for: edited.id)
            }
        } else if !input.string.isEmpty {
            document.add(shape, style: style(fontSize: input.fontSize))
        }
    }

    public func cancelText() {
        textInput = nil
    }

    public var canUndo: Bool { textInput != nil || document.canUndo }

    /// Text that is still being typed isn't part of the history yet, so Undo/Redo only drops it
    /// instead of committing it and then undoing that fresh entry.
    public func undo() {
        guard textInput == nil else { return cancelText() }
        document.undo()
    }

    public func redo() {
        guard textInput == nil else { return cancelText() }
        document.redo()
    }

    // MARK: Font size

    /// Whether the palette's size control should show the font size, in place of the line thickness: while
    /// typing, with the text tool chosen, or with an existing text selected.
    public var isFontSizeRelevant: Bool {
        textInput != nil || tool == .text || selectedText != nil
    }

    /// What a font size change applies to: the text being typed, else a selected existing text, else the
    /// default size for the next new text.
    public var currentFontSize: CGFloat {
        textInput?.fontSize ?? selectedText?.style.fontSize ?? fontSize
    }

    public var canIncreaseFontSize: Bool { fontSizeControl.canIncrease }
    public var canDecreaseFontSize: Bool { fontSizeControl.canDecrease }

    /// `currentFontSize`, `canIncreaseFontSize` and `canDecreaseFontSize` bundled into one read, so a view
    /// that needs all three (the palette's size control) resolves the current target once instead of three
    /// times.
    public struct FontSizeControl: Equatable, Sendable {
        public let size: CGFloat
        public let canIncrease: Bool
        public let canDecrease: Bool
    }

    public var fontSizeControl: FontSizeControl {
        let size = currentFontSize
        return FontSizeControl(
            size: size, canIncrease: size < FontSize.steps.last!, canDecrease: size > FontSize.steps.first!)
    }

    public func increaseFontSize() { setCurrentFontSize(FontSize.increased(from: currentFontSize)) }
    public func decreaseFontSize() { setCurrentFontSize(FontSize.decreased(from: currentFontSize)) }

    /// The selected annotation, when the select tool has one selected and it is text. Checked after
    /// `textInput`, so that leaving an edit doesn't let its still-selected annotation absorb a size change
    /// meant for the next new text.
    private var selectedText: Annotation? {
        guard tool == nil, let id = document.selectedID,
              let annotation = document.annotations.first(where: { $0.id == id }), case .text = annotation.shape
        else { return nil }
        return annotation
    }

    private func setCurrentFontSize(_ newSize: CGFloat) {
        if textInput != nil {
            textInput?.fontSize = newSize
        } else if let id = selectedText?.id {
            document.setFontSize(newSize, for: id)
        } else {
            fontSize = newSize
        }
    }
}
