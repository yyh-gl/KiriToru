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
        /// The annotation being edited, or nil for a new one.
        fileprivate let edited: Annotation?
    }

    /// `nil` means the select/move tool.
    public var tool: Tool? = .arrow {
        didSet { commitText() }
    }
    public var color = Style.default.color
    public var thickness = Thickness.medium
    public var document = AnnotationDocument()
    public private(set) var textInput: TextInput?

    public init() {}

    public var style: Style { Style(color: color, thickness: thickness) }

    /// Starts a new text whose top-left corner is at `origin`.
    public func beginText(at origin: CGPoint) {
        commitText()
        textInput = TextInput(origin: origin, string: "", edited: nil)
    }

    /// Opens the text at `point` for editing. Returns false when there is none.
    public func editText(at point: CGPoint, tolerance: CGFloat) -> Bool {
        commitText()
        guard let annotation = document.editableText(at: point, tolerance: tolerance),
              case let .text(origin, string) = annotation.shape
        else { return false }
        textInput = TextInput(origin: origin, string: string, edited: annotation)
        return true
    }

    /// An edited text keeps its own style. A new one takes the style current when it is committed, so that is
    /// what has to be shown while typing.
    public var textInputStyle: Style { textInput?.edited?.style ?? style }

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
            if shape != edited.shape { document.setText(input.string, for: edited.id) }
        } else if !input.string.isEmpty {
            document.add(shape, style: style)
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
}
