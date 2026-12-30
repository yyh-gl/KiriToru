import AppKit
import OwlmightyCore

/// Shows an image with its annotations and turns mouse and key input into `EditorModel` edits.
/// The view is flipped, so view coordinates and image coordinates share a top-left origin.
final class CanvasView: NSView, NSTextFieldDelegate {
    private static let selectionTolerance: CGFloat = 8
    private static let minimumArrowLength: CGFloat = 4

    private let baseImage: CGImage
    private let model: EditorModel
    private let actions: EditorActions

    private let mosaicSource: MosaicSource
    private var displayImageCache: (width: Int, height: Int, image: CGImage)?
    private var draft: Shape?
    private var dragStart: CGPoint?
    private var lastDragPoint: CGPoint?
    private var dragBegan = false

    /// Shows `model.textInput`; the two belong together through `textInputID`.
    private var textField: NSTextField?
    private var textInputID: EditorModel.TextInput.ID?
    private var textFieldStyle: Style?

    init(image: CGImage, model: EditorModel, actions: EditorActions) {
        baseImage = image
        self.model = model
        self.actions = actions
        mosaicSource = MosaicSource(image: image)
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    /// Drawing and shortcuts have to work right away, without a first click into the canvas.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }

    /// Brings what is shown in line with the model.
    func refresh() {
        syncTextField()
        needsDisplay = true
    }

    // MARK: Geometry

    private var mapping: ViewMapping {
        EditorLayout.imageMapping(
            imageSize: CGSize(width: baseImage.width, height: baseImage.height), canvasSize: bounds.size)
    }

    private func imagePoint(of event: NSEvent) -> CGPoint {
        mapping.imagePoint(fromViewPoint: convert(event.locationInWindow, from: nil))
    }

    // MARK: Drawing

    /// Dragging redraws the view on every mouse event, so the base image is downscaled once to the size it is
    /// shown at (in device pixels) and that copy is reused until the size changes.
    private func displayImage(fitting shown: CGSize) -> CGImage {
        let backingScale = window?.backingScaleFactor ?? 2
        let width = Int((shown.width * backingScale).rounded())
        let height = Int((shown.height * backingScale).rounded())
        if let cache = displayImageCache, cache.width == width, cache.height == height { return cache.image }
        let image = ImageScaling.downscaled(baseImage, toWidth: width, height: height) ?? baseImage
        displayImageCache = (width, height, image)
        return image
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        let mapping = mapping
        let shown = mapping.displayRect

        var visible = model.visibleAnnotations
        if let draft { visible.append(Annotation(shape: draft, style: model.style)) }
        let hasMosaic = visible.contains { if case .mosaic = $0.shape { true } else { false } }

        // A mosaic replaces the pixels under it. In a layer of its own that is the image, not the window background.
        // The layer costs a buffer as large as the image shown on every redraw, so it is used only when needed.
        if hasMosaic { context.beginTransparencyLayer(in: shown, auxiliaryInfo: nil) }
        context.saveGState()
        context.interpolationQuality = .high
        context.translateBy(x: shown.minX, y: shown.maxY)
        context.scaleBy(x: 1, y: -1)
        context.draw(displayImage(fitting: shown.size), in: CGRect(origin: .zero, size: shown.size))
        context.restoreGState()

        context.saveGState()
        context.translateBy(x: shown.minX, y: shown.minY)
        context.scaleBy(x: mapping.scale, y: mapping.scale)

        // What is outside the image is not exported, so don't preview it either.
        context.clip(to: CGRect(origin: .zero, size: mapping.imageSize))
        AnnotationRenderer.draw(visible, mosaic: mosaicSource, in: context)
        context.restoreGState()
        if hasMosaic { context.endTransparencyLayer() }

        context.saveGState()
        context.translateBy(x: shown.minX, y: shown.minY)
        context.scaleBy(x: mapping.scale, y: mapping.scale)
        drawSelectionHighlight(in: context, scale: mapping.scale)
        context.restoreGState()
    }

    private func drawSelectionHighlight(in context: CGContext, scale: CGFloat) {
        guard let annotation = model.visibleAnnotations.first(where: { $0.id == model.document.selectedID })
        else { return }
        let padding = 6 / scale
        let box = annotation.bounds.insetBy(dx: -padding, dy: -padding)
        context.setStrokeColor(NSColor.brand.cgColor)
        context.setLineWidth(1.5 / scale)
        context.setLineDash(phase: 0, lengths: [5 / scale, 3 / scale])
        context.stroke(box)
    }

    // MARK: Mouse

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        model.commitText()
        let point = imagePoint(of: event)
        let tolerance = Self.selectionTolerance / mapping.scale
        switch model.tool {
        case nil:
            if event.clickCount == 2, model.editText(at: point, tolerance: tolerance) { break }
            model.document.select(at: point, tolerance: tolerance)
            lastDragPoint = model.document.selectedID == nil ? nil : point
            dragBegan = false
        case .text:
            model.beginText(at: point)
        case .arrow, .rectangle, .ellipse, .mosaic:
            dragStart = point
        }
        refresh()
    }

    override func mouseDragged(with event: NSEvent) {
        let point = imagePoint(of: event)
        if let tool = model.tool, let dragStart {
            draft = Shape.make(tool: tool, from: dragStart, to: point)
        } else if let last = lastDragPoint {
            if !dragBegan {
                model.document.beginDrag()
                dragBegan = true
            }
            model.document.dragSelected(by: CGVector(dx: point.x - last.x, dy: point.y - last.y))
            lastDragPoint = point
        }
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        defer {
            draft = nil
            dragStart = nil
            lastDragPoint = nil
            dragBegan = false
            needsDisplay = true
        }
        guard let draft, isWorthKeeping(draft) else { return }
        model.document.add(draft, style: model.style)
    }

    private func isWorthKeeping(_ shape: Shape) -> Bool {
        switch shape {
        case let .arrow(start, end):
            hypot(end.x - start.x, end.y - start.y) >= Self.minimumArrowLength
        case let .rectangle(rect), let .ellipse(rect), let .mosaic(rect):
            Selection.isCapturable(rect)
        case .text:
            true
        }
    }

    // MARK: Keyboard

    override func keyDown(with event: NSEvent) {
        if performShortcut(for: event) { return }
        switch event.keyCode {
        case 51, 117:  // delete, forward delete
            model.document.deleteSelected()
            needsDisplay = true
        case 53:  // Esc
            returnToSelectTool()
        default:
            super.keyDown(with: event)
        }
    }

    /// Text being typed is kept, as with any change of tool. A shape still being dragged out is dropped.
    private func returnToSelectTool() {
        draft = nil
        dragStart = nil
        model.tool = nil
        refresh()
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        performShortcut(for: event) || super.performKeyEquivalent(with: event)
    }

    /// While text is being typed only ⌘W acts: the other shortcuts, and Ctrl+W (delete word), belong to the field.
    private func performShortcut(for event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        var modifiers: EditorShortcut.Modifiers = []
        if flags.contains(.command) { modifiers.insert(.command) }
        if flags.contains(.control) { modifiers.insert(.control) }
        if flags.contains(.shift) { modifiers.insert(.shift) }

        guard let shortcut = EditorShortcut.resolve(
            characters: event.charactersIgnoringModifiers, modifiers: modifiers)
        else { return false }
        if textField != nil, !(shortcut == .close && modifiers.contains(.command)) { return false }

        switch shortcut {
        case .undo: model.undo()
        case .redo: model.redo()
        case .copy: actions.copy()
        case .save: actions.save()
        case .close: actions.close()
        }
        refresh()
        return true
    }

    // MARK: Text editing

    private func syncTextField() {
        if textInputID != model.textInput?.id {
            removeTextField()
            if let input = model.textInput { addTextField(for: input) }
        }
        // This runs on every keystroke, so it leaves the text alone unless the style changed.
        if let textField, textFieldStyle != model.textInputStyle { apply(model.textInputStyle, to: textField) }
    }

    private func addTextField(for input: EditorModel.TextInput) {
        let field = NSTextField(string: input.string)
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.delegate = self
        let origin = mapping.viewPoint(fromImagePoint: input.origin)
        field.frame = CGRect(origin: origin, size: CGSize(width: max(bounds.maxX - origin.x - 4, 60), height: 0))
        apply(model.textInputStyle, to: field)

        textField = field
        textInputID = input.id
        addSubview(field)
        window?.makeFirstResponder(field)

        // `controlTextDidChange` isn't sent while an input method is composing, and picking a tool at that moment
        // would lose the composed characters. The text storage reports them too.
        guard let editor = field.currentEditor() as? NSTextView else { return }
        NotificationCenter.default.addObserver(
            self, selector: #selector(typedTextDidChange), name: NSTextStorage.didProcessEditingNotification,
            object: editor.textStorage)
    }

    @objc private func typedTextDidChange(_ notification: Notification) {
        guard let storage = notification.object as? NSTextStorage else { return }
        model.type(storage.string)
    }

    private func removeTextField() {
        guard let field = textField else { return }
        // Removing the field ends its editing, which must not reach the model as another commit.
        textField = nil
        textInputID = nil
        NotificationCenter.default.removeObserver(self, name: NSTextStorage.didProcessEditingNotification, object: nil)
        field.removeFromSuperview()
        window?.makeFirstResponder(self)
    }

    private func apply(_ style: Style, to field: NSTextField) {
        textFieldStyle = style
        let size = style.fontSize * mapping.scale
        field.font = NSFont(name: TextMetrics.fontName, size: size) ?? .boldSystemFont(ofSize: size)
        field.textColor = NSColor(cgColor: style.color.cgColor)
        field.frame.size.height = TextMetrics.size(of: "", fontSize: style.fontSize).height * mapping.scale
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.insertNewline(_:)):
            model.commitText()
            refresh()
        case #selector(NSResponder.cancelOperation(_:)):
            // Only reached when no input method is composing: that one takes Esc first, to cancel its conversion.
            returnToSelectTool()
        default:
            return false
        }
        return true
    }

    func controlTextDidEndEditing(_ notification: Notification) {
        guard textField != nil else { return }
        model.commitText()
        refresh()
    }
}
