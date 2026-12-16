import AppKit
import ShotKitCore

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

private final class OverlayView: NSView {
    var onFinish: ((CGRect?) -> Void)?

    private let image: NSImage
    private let scale: CGFloat
    private var anchor: CGPoint?
    private var current: CGPoint?

    init(frame: CGRect, capture: CGImage, scale: CGFloat) {
        image = NSImage(cgImage: capture, size: frame.size)
        self.scale = scale
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override var acceptsFirstResponder: Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }

    private var selection: CGRect? {
        guard let anchor, let current else { return nil }
        return Selection.rect(from: anchor, to: current)
    }

    override func draw(_ dirtyRect: NSRect) {
        image.draw(in: bounds)

        let dimming = NSBezierPath(rect: bounds)
        if let selection { dimming.append(NSBezierPath(rect: selection)) }
        dimming.windingRule = .evenOdd
        NSColor.black.withAlphaComponent(0.45).setFill()
        dimming.fill()

        guard let selection else { return }
        NSColor.white.setStroke()
        let border = NSBezierPath(rect: selection)
        border.lineWidth = 1
        border.stroke()
        drawSizeLabel(for: selection)
    }

    private func drawSizeLabel(for selection: CGRect) {
        let text = "\(Int(selection.width * scale)) × \(Int(selection.height * scale))" as NSString
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium),
            .foregroundColor: NSColor.white,
        ]
        let size = text.size(withAttributes: attributes)
        let padding: CGFloat = 5
        var box = CGRect(
            x: selection.minX, y: selection.maxY + 6,
            width: size.width + padding * 2, height: size.height + padding)
        if box.maxY > bounds.maxY { box.origin.y = selection.maxY - box.height - 6 }
        box.origin.x = min(box.origin.x, bounds.maxX - box.width)
        NSColor.black.withAlphaComponent(0.7).setFill()
        NSBezierPath(roundedRect: box, xRadius: 4, yRadius: 4).fill()
        text.draw(at: CGPoint(x: box.minX + padding, y: box.minY + padding / 2), withAttributes: attributes)
    }

    private func location(of event: NSEvent) -> CGPoint {
        Selection.clamp(convert(event.locationInWindow, from: nil), to: bounds)
    }

    override func mouseDown(with event: NSEvent) {
        anchor = location(of: event)
        current = anchor
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        current = location(of: event)
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        current = location(of: event)
        defer {
            anchor = nil
            current = nil
            needsDisplay = true
        }
        guard let selection, Selection.isCapturable(selection) else { return }
        onFinish?(selection)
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
