import AppKit
import KiriToruCore
import UniformTypeIdentifiers

final class EditorWindowController: NSWindowController, NSWindowDelegate {
    private struct Thickness {
        let title: String
        let lineWidth: CGFloat
        let fontSize: CGFloat
    }

    private static let thicknesses = [
        Thickness(title: "細", lineWidth: 2, fontSize: 18),
        Thickness(title: "中", lineWidth: 4, fontSize: 28),
        Thickness(title: "太", lineWidth: 8, fontSize: 44),
    ]
    private static let tools: [(title: String, tool: Tool?)] = [
        ("選択", nil), ("矢印", .arrow), ("四角", .rectangle), ("丸", .ellipse), ("文字", .text), ("モザイク", .mosaic),
    ]
    private static let toolbarHeight: CGFloat = 44

    var onClose: ((EditorWindowController) -> Void)?

    private let canvas: CanvasView
    private let colorWell = NSColorWell()
    private let toolControl = NSSegmentedControl()
    private let thicknessControl = NSPopUpButton(frame: .zero, pullsDown: false)
    private let suggestedName: String

    /// `pointsPerPixel` is 1 / (screen backing scale) for captures, so a Retina capture opens at its on-screen size.
    init(image: CGImage, pointsPerPixel: CGFloat, suggestedName: String? = nil) {
        canvas = CanvasView(image: image)
        self.suggestedName = suggestedName ?? FileNaming.screenshotFileName(for: Date())

        let visible = NSScreen.main?.visibleFrame.size ?? CGSize(width: 1280, height: 800)
        let natural = CGSize(
            width: CGFloat(image.width) * pointsPerPixel,
            height: CGFloat(image.height) * pointsPerPixel + Self.toolbarHeight)
        let fit = min(1, (visible.width * 0.9) / natural.width, (visible.height * 0.9) / natural.height)
        let contentSize = CGSize(width: max(natural.width * fit, 560), height: max(natural.height * fit, 240))

        let window = NSWindow(
            contentRect: CGRect(origin: .zero, size: contentSize),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered, defer: false)
        window.title = self.suggestedName
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
        buildInterface(in: window)
        window.center()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    // MARK: Interface

    private func buildInterface(in window: NSWindow) {
        toolControl.segmentCount = Self.tools.count
        for (index, entry) in Self.tools.enumerated() { toolControl.setLabel(entry.title, forSegment: index) }
        toolControl.trackingMode = .selectOne
        toolControl.selectedSegment = 1
        toolControl.target = self
        toolControl.action = #selector(toolChanged)
        canvas.tool = .arrow

        colorWell.color = NSColor(
            srgbRed: Style.default.color.red, green: Style.default.color.green,
            blue: Style.default.color.blue, alpha: 1)
        colorWell.target = self
        colorWell.action = #selector(styleChanged)
        colorWell.widthAnchor.constraint(equalToConstant: 36).isActive = true

        thicknessControl.addItems(withTitles: Self.thicknesses.map(\.title))
        thicknessControl.selectItem(at: 1)
        thicknessControl.target = self
        thicknessControl.action = #selector(styleChanged)

        let undo = NSButton(title: "取り消し", target: self, action: #selector(undoAction))
        let redo = NSButton(title: "やり直し", target: self, action: #selector(redoAction))
        let copy = NSButton(title: "コピー", target: self, action: #selector(copyAction))
        let save = NSButton(title: "保存…", target: self, action: #selector(saveAction))
        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let toolbar = NSStackView(views: [toolControl, colorWell, thicknessControl, undo, redo, spacer, copy, save])
        toolbar.orientation = .horizontal
        toolbar.spacing = 8
        toolbar.edgeInsets = NSEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        canvas.translatesAutoresizingMaskIntoConstraints = false

        let content = NSView()
        content.addSubview(toolbar)
        content.addSubview(canvas)
        NSLayoutConstraint.activate([
            toolbar.topAnchor.constraint(equalTo: content.topAnchor),
            toolbar.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            toolbar.heightAnchor.constraint(equalToConstant: Self.toolbarHeight),
            canvas.topAnchor.constraint(equalTo: toolbar.bottomAnchor),
            canvas.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            canvas.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            canvas.bottomAnchor.constraint(equalTo: content.bottomAnchor),
        ])
        window.contentView = content

        canvas.onCopy = { [weak self] in self?.copyAction() }
        canvas.onSave = { [weak self] in self?.saveAction() }
        canvas.onClose = { [weak self] in self?.window?.performClose(nil) }
        window.initialFirstResponder = canvas
    }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        window?.makeFirstResponder(canvas)
    }

    // MARK: Actions

    @objc private func toolChanged() {
        canvas.tool = Self.tools[toolControl.selectedSegment].tool
        window?.makeFirstResponder(canvas)
    }

    @objc private func styleChanged() {
        let thickness = Self.thicknesses[max(thicknessControl.indexOfSelectedItem, 0)]
        let color = colorWell.color.usingColorSpace(.sRGB) ?? .red
        canvas.style = Style(
            color: RGBA(
                red: Double(color.redComponent), green: Double(color.greenComponent),
                blue: Double(color.blueComponent), alpha: Double(color.alphaComponent)),
            lineWidth: thickness.lineWidth, fontSize: thickness.fontSize)
        // Taking the focus from a text field commits its text, and the color panel sends many changes per drag:
        // the first one would end the typing and the text would miss the color finally chosen.
        if !canvas.isEditingText { window?.makeFirstResponder(canvas) }
    }

    @objc private func undoAction() {
        canvas.undo()
        window?.makeFirstResponder(canvas)
    }

    @objc private func redoAction() {
        canvas.redo()
        window?.makeFirstResponder(canvas)
    }

    @objc private func copyAction() {
        guard let image = canvas.flattenedImage() else { return NSSound.beep() }
        do {
            let png = try ImageCodec.pngData(from: image)
            let pasteboard = NSPasteboard.general
            pasteboard.clearContents()
            pasteboard.setData(png, forType: .png)
            if let tiff = NSBitmapImageRep(cgImage: image).tiffRepresentation {
                pasteboard.setData(tiff, forType: .tiff)
            }
        } catch {
            present(error, message: "クリップボードにコピーできませんでした")
        }
    }

    @objc private func saveAction() {
        guard let image = canvas.flattenedImage(), let window else { return NSSound.beep() }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = suggestedName.hasSuffix(".png") ? suggestedName : suggestedName + ".png"
        panel.beginSheetModal(for: window) { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            do {
                try ImageCodec.pngData(from: image).write(to: url, options: .atomic)
            } catch {
                self?.present(error, message: "画像を保存できませんでした")
            }
        }
    }

    private func present(_ error: Error, message: String) {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = error.localizedDescription
        alert.alertStyle = .warning
        alert.runModal()
    }

    func windowWillClose(_ notification: Notification) {
        onClose?(self)
    }
}
