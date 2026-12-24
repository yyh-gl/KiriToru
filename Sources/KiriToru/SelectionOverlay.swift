import AppKit
import KiriToruCore

/// Shows the already-captured screen frozen under a dimmed layer so the overlay itself never ends up in the shot.
enum SelectionOverlay {
    private static var window: OverlayWindow?

    /// Calls `completion` with the cropped region, or nil when the user cancels.
    static func present(capture: CGImage, on screen: NSScreen, completion: @escaping (CGImage?) -> Void) {
        let scale = CGFloat(capture.width) / screen.frame.width
        let view = OverlayView(frame: CGRect(origin: .zero, size: screen.frame.size), capture: capture, scale: scale)
        let overlay = OverlayWindow(
            contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        overlay.level = .screenSaver
        overlay.isOpaque = false
        overlay.backgroundColor = .clear
        overlay.hasShadow = false
        overlay.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        overlay.contentView = view
        overlay.setFrame(screen.frame, display: true)

        view.onFinish = { [unowned view] selection in
            // The view holds this closure and the closure captures the window that holds the view;
            // dropping the closure breaks that cycle so the full-screen capture is released.
            view.onFinish = nil
            overlay.orderOut(nil)
            window = nil
            guard let selection else { return completion(nil) }
            let crop = CoordinateSpace.cropRect(
                forOverlaySelection: selection, displaySize: screen.frame.size, scale: scale)
            completion(capture.cropping(to: crop))
        }

        window = overlay
        NSApp.activate(ignoringOtherApps: true)
        overlay.makeKeyAndOrderFront(nil)
        overlay.makeFirstResponder(view)
    }
}

private final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
}

/// The captured screen is a static layer; dragging only moves the dimming path, the border and the size label,
/// so no mouse event redraws the full-screen image.
private final class OverlayView: NSView {
    private static let dimmingOpacity: Float = 0.45
    private static let labelFont = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
    private static let labelGap: CGFloat = 6

    var onFinish: ((CGRect?) -> Void)?

    private let scale: CGFloat
    private var anchor: CGPoint?
    private var current: CGPoint?

    private let dimmingLayer = CAShapeLayer()
    private let borderLayer = CAShapeLayer()
    private let labelLayer = CATextLayer()

    init(frame: CGRect, capture: CGImage, scale: CGFloat) {
        self.scale = scale
        super.init(frame: frame)
        wantsLayer = true

        let background = CALayer()
        background.frame = bounds
        background.contents = capture
        background.contentsGravity = .resize

        dimmingLayer.frame = bounds
        dimmingLayer.fillRule = .evenOdd
        dimmingLayer.fillColor = NSColor.black.cgColor
        dimmingLayer.opacity = Self.dimmingOpacity

        borderLayer.frame = bounds
        borderLayer.fillColor = nil
        borderLayer.strokeColor = NSColor.white.cgColor
        borderLayer.lineWidth = 1

        labelLayer.font = Self.labelFont
        labelLayer.fontSize = Self.labelFont.pointSize
        labelLayer.foregroundColor = NSColor.white.cgColor
        labelLayer.backgroundColor = NSColor.black.withAlphaComponent(0.7).cgColor
        labelLayer.cornerRadius = 4
        labelLayer.alignmentMode = .center
        labelLayer.contentsScale = scale

        [background, dimmingLayer, borderLayer, labelLayer].forEach { layer?.addSublayer($0) }
        updateSelectionLayers()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override var acceptsFirstResponder: Bool { true }

    /// macOS may not activate the app right away, and without this the first drag would only activate it.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }

    private var selection: CGRect? {
        guard let anchor, let current else { return nil }
        return Selection.rect(from: anchor, to: current)
    }

    private func updateSelectionLayers() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }

        let dimming = CGMutablePath()
        dimming.addRect(bounds)
        guard let selection else {
            dimmingLayer.path = dimming
            borderLayer.isHidden = true
            labelLayer.isHidden = true
            return
        }
        dimming.addRect(selection)
        dimmingLayer.path = dimming
        borderLayer.path = CGPath(rect: selection, transform: nil)
        borderLayer.isHidden = false
        placeSizeLabel(for: selection)
    }

    private func placeSizeLabel(for selection: CGRect) {
        let crop = CoordinateSpace.cropRect(forOverlaySelection: selection, displaySize: bounds.size, scale: scale)
        let text = "\(Int(crop.width)) × \(Int(crop.height))"
        let textSize = (text as NSString).size(withAttributes: [.font: Self.labelFont])
        var box = CGRect(
            x: selection.minX, y: selection.maxY + Self.labelGap,
            width: ceil(textSize.width) + 12, height: ceil(textSize.height) + 2)
        if box.maxY > bounds.maxY { box.origin.y = selection.maxY - box.height - Self.labelGap }
        box.origin.x = min(box.origin.x, bounds.maxX - box.width)
        labelLayer.string = text
        labelLayer.frame = box
        labelLayer.isHidden = false
    }

    private func location(of event: NSEvent) -> CGPoint {
        Selection.clamp(convert(event.locationInWindow, from: nil), to: bounds)
    }

    override func mouseDown(with event: NSEvent) {
        anchor = location(of: event)
        current = anchor
        updateSelectionLayers()
    }

    override func mouseDragged(with event: NSEvent) {
        current = location(of: event)
        updateSelectionLayers()
    }

    override func mouseUp(with event: NSEvent) {
        current = location(of: event)
        let finished = selection
        anchor = nil
        current = nil
        updateSelectionLayers()
        guard let finished, Selection.isCapturable(finished) else { return }
        onFinish?(finished)
    }

    override func rightMouseDown(with event: NSEvent) {
        onFinish?(nil)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {  // Esc
            onFinish?(nil)
        }
    }
}
