import AppKit
import KiriToruCore

/// Shows an image with its annotations and turns mouse and key input into `AnnotationDocument` edits.
/// The view is flipped, so view coordinates and image coordinates share a top-left origin.
final class CanvasView: NSView, NSTextFieldDelegate {
    private static let selectionTolerance: CGFloat = 8
    private static let minimumArrowLength: CGFloat = 4

    let baseImage: CGImage
    private(set) var document = AnnotationDocument()

    /// `nil` means the select/move tool.
    var tool: Tool? {
        didSet {
            commitText()
            needsDisplay = true
        }
    }
    var style = Style.default {
        didSet { applyStyleToNewText() }
    }

    var onCopy: (() -> Void)?
    var onSave: (() -> Void)?
    var onClose: (() -> Void)?

    private let mosaicSource: MosaicSource
    private var displayImageCache: (width: Int, height: Int, image: CGImage)?
    private var draft: Shape?
    private var dragStart: CGPoint?
    private var lastDragPoint: CGPoint?
    private var dragBegan = false

    private var textField: NSTextField?
    private var textOrigin = CGPoint.zero
    private var editingID: UUID?
    private var editingOriginalString = ""

    init(image: CGImage) {
        baseImage = image
        mosaicSource = MosaicSource(image: image)
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    // MARK: Output

    func flattenedImage() -> CGImage? {
        commitText()
        return AnnotationRenderer.render(baseImage, annotations: document.annotations)
    }

    /// Text that is still being typed isn't part of the history yet, so Undo/Redo only drops it
    /// instead of committing it and then undoing that fresh entry.
    func undo() {
        guard textField == nil else { return cancelText() }
        document.undo()
        needsDisplay = true
    }

    func redo() {
        guard textField == nil else { return cancelText() }
        document.redo()
        needsDisplay = true
    }

    // MARK: Geometry

    private var mapping: ViewMapping {
        let size = CGSize(width: baseImage.width, height: baseImage.height)
        let fit = min(bounds.width / size.width, bounds.height / size.height, 1)
        let scale = max(fit, 0.01)
        let shown = CGSize(width: size.width * scale, height: size.height * scale)
        let origin = CGPoint(x: (bounds.width - shown.width) / 2, y: (bounds.height - shown.height) / 2)
        return ViewMapping(imageSize: size, displayRect: CGRect(origin: origin, size: shown))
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
        NSColor.underPageBackgroundColor.setFill()
        bounds.fill()

        let mapping = mapping
        let shown = mapping.displayRect

        var visible = document.annotations.filter { $0.id != editingID }
        if let draft { visible.append(Annotation(shape: draft, style: style)) }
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
        guard let id = document.selectedID, id != editingID,
              let annotation = document.annotations.first(where: { $0.id == id })
        else { return }
        let padding = 6 / scale
        let box = annotation.shape.bounds(fontSize: annotation.style.fontSize).insetBy(dx: -padding, dy: -padding)
        context.setStrokeColor(NSColor.controlAccentColor.cgColor)
        context.setLineWidth(1.5 / scale)
        context.setLineDash(phase: 0, lengths: [5 / scale, 3 / scale])
        context.stroke(box)
    }

    // MARK: Mouse

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        commitText()
        let point = imagePoint(of: event)
        switch tool {
        case nil:
            if event.clickCount == 2, let hit = textAnnotation(at: point) {
                beginTextEdit(at: hit.shape.bounds(fontSize: hit.style.fontSize).origin, existing: hit)
                return
            }
            document.select(at: point, tolerance: Self.selectionTolerance / mapping.scale)
            lastDragPoint = document.selectedID == nil ? nil : point
            dragBegan = false
        case .text:
            beginTextEdit(at: point, existing: nil)
        case .arrow, .rectangle, .ellipse, .mosaic:
            dragStart = point
        }
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        let point = imagePoint(of: event)
        if let tool, let dragStart {
            draft = Shape.make(tool: tool, from: dragStart, to: point)
        } else if let last = lastDragPoint {
            if !dragBegan {
                document.beginDrag()
                dragBegan = true
            }
            document.dragSelected(by: CGVector(dx: point.x - last.x, dy: point.y - last.y))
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
        document.add(draft, style: style)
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

    private func textAnnotation(at point: CGPoint) -> Annotation? {
        document.annotations.last { annotation in
            guard case .text = annotation.shape else { return false }
            return annotation.shape.contains(
                point, tolerance: Self.selectionTolerance / mapping.scale, fontSize: annotation.style.fontSize)
        }
    }

    // MARK: Keyboard

    override func keyDown(with event: NSEvent) {
        if performShortcut(for: event) { return }
        switch event.keyCode {
        case 51, 117:  // delete, forward delete
            document.deleteSelected()
            needsDisplay = true
        default:
            super.keyDown(with: event)
        }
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
        case .undo: undo()
        case .redo: redo()
        case .copy: onCopy?()
        case .save: onSave?()
        case .close: onClose?()
        }
        return true
    }

    // MARK: Text editing

    private func beginTextEdit(at origin: CGPoint, existing: Annotation?) {
        let mapping = mapping
        let fontSize = existing?.style.fontSize ?? style.fontSize

        var string = ""
        if let existing, case let .text(_, existingString) = existing.shape { string = existingString }

        let field = NSTextField(string: string)
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        apply(existing?.style ?? style, to: field)
        field.delegate = self
        let viewOrigin = mapping.viewPoint(fromImagePoint: origin)
        let height = TextMetrics.size(of: "", fontSize: fontSize).height * mapping.scale
        field.frame = CGRect(
            x: viewOrigin.x, y: viewOrigin.y, width: max(bounds.maxX - viewOrigin.x - 4, 60), height: height)

        textOrigin = origin
        editingID = existing?.id
        editingOriginalString = string
        textField = field
        addSubview(field)
        window?.makeFirstResponder(field)
        needsDisplay = true
    }

    private func apply(_ style: Style, to field: NSTextField) {
        let size = style.fontSize * mapping.scale
        field.font = NSFont(name: TextMetrics.fontName, size: size) ?? .boldSystemFont(ofSize: size)
        field.textColor = NSColor(
            srgbRed: style.color.red, green: style.color.green, blue: style.color.blue, alpha: style.color.alpha)
    }

    /// A new text takes the style current at commit time, so the field must show the same thing while typing.
    /// Editing an existing annotation keeps that annotation's own style.
    private func applyStyleToNewText() {
        guard let field = textField, editingID == nil else { return }
        apply(style, to: field)
        field.frame.size.height = TextMetrics.size(of: "", fontSize: style.fontSize).height * mapping.scale
    }

    private func commitText() {
        guard let field = textField else { return }
        textField = nil
        let string = field.stringValue
        field.removeFromSuperview()

        if let id = editingID {
            if string != editingOriginalString { document.setText(string, for: id) }
        } else if !string.isEmpty {
            document.add(.text(origin: textOrigin, string: string), style: style)
        }
        editingID = nil
        window?.makeFirstResponder(self)
        needsDisplay = true
    }

    private func cancelText() {
        guard let field = textField else { return }
        textField = nil
        editingID = nil
        field.removeFromSuperview()
        window?.makeFirstResponder(self)
        needsDisplay = true
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.insertNewline(_:)):
            commitText()
            return true
        case #selector(NSResponder.cancelOperation(_:)):
            cancelText()
            return true
        default:
            return false
        }
    }

    func controlTextDidEndEditing(_ notification: Notification) {
        commitText()
    }
}
