import CoreGraphics
import Foundation

public struct AnnotationDocument: Equatable, Sendable {
    public private(set) var annotations: [Annotation] = []
    public private(set) var selectedID: UUID?
    private var undoStack: [[Annotation]] = []
    private var redoStack: [[Annotation]] = []

    public init() {}

    public var canUndo: Bool { !undoStack.isEmpty }
    public var canRedo: Bool { !redoStack.isEmpty }

    @discardableResult
    public mutating func add(_ shape: Shape, style: Style) -> UUID {
        recordUndoPoint()
        let annotation = Annotation(id: UUID(), shape: shape, style: style)
        annotations.append(annotation)
        selectedID = annotation.id
        return annotation.id
    }

    public mutating func select(at point: CGPoint, tolerance: CGFloat) {
        selectedID = annotations.last { $0.contains(point, tolerance: tolerance) }?.id
    }

    /// The frontmost text at `point`. Text under a mosaic is left out, because opening it would show what the
    /// mosaic hides. Outlines in front of a text don't hide it, so they don't block it.
    public func editableText(at point: CGPoint, tolerance: CGFloat) -> Annotation? {
        let frontmost = annotations.last {
            switch $0.shape {
            case .text, .mosaic: $0.contains(point, tolerance: tolerance)
            case .arrow, .rectangle, .ellipse: false
            }
        }
        guard case .text = frontmost?.shape else { return nil }
        return frontmost
    }

    public mutating func deleteSelected() {
        guard let selectedID else { return }
        recordUndoPoint()
        annotations.removeAll { $0.id == selectedID }
        self.selectedID = nil
    }

    public mutating func moveSelected(by vector: CGVector) {
        beginDrag()
        dragSelected(by: vector)
    }

    /// Call once when a drag starts so that all of its `dragSelected` steps undo together.
    public mutating func beginDrag() {
        guard selectedIndex != nil else { return }
        recordUndoPoint()
    }

    public mutating func dragSelected(by vector: CGVector) {
        guard let index = selectedIndex else { return }
        annotations[index].shape = annotations[index].shape.translated(by: vector)
    }

    public mutating func setText(_ string: String, for id: UUID) {
        guard let index = annotations.firstIndex(where: { $0.id == id }),
              case let .text(origin, _) = annotations[index].shape
        else { return }
        recordUndoPoint()
        if string.isEmpty {
            annotations.remove(at: index)
            if selectedID == id { selectedID = nil }
        } else {
            annotations[index].shape = .text(origin: origin, string: string)
        }
    }

    /// Changes an existing text's font size on its own, as one undoable step.
    public mutating func setFontSize(_ fontSize: CGFloat, for id: UUID) {
        guard let index = annotations.firstIndex(where: { $0.id == id }) else { return }
        recordUndoPoint()
        annotations[index].style.fontSize = fontSize
    }

    /// Changes an existing text's string and font size together, as one undoable step.
    public mutating func updateText(_ string: String, fontSize: CGFloat, for id: UUID) {
        guard let index = annotations.firstIndex(where: { $0.id == id }),
              case let .text(origin, _) = annotations[index].shape
        else { return }
        recordUndoPoint()
        if string.isEmpty {
            annotations.remove(at: index)
            if selectedID == id { selectedID = nil }
        } else {
            annotations[index].shape = .text(origin: origin, string: string)
            annotations[index].style.fontSize = fontSize
        }
    }

    public mutating func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(annotations)
        restore(previous)
    }

    public mutating func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(annotations)
        restore(next)
    }

    private var selectedIndex: Int? {
        annotations.firstIndex { $0.id == selectedID }
    }

    private mutating func recordUndoPoint() {
        undoStack.append(annotations)
        redoStack.removeAll()
    }

    private mutating func restore(_ snapshot: [Annotation]) {
        annotations = snapshot
        if !snapshot.contains(where: { $0.id == selectedID }) { selectedID = nil }
    }
}
