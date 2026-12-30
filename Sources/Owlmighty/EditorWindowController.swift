import AppKit
import OwlmightyCore
import SwiftUI
import UniformTypeIdentifiers

final class EditorWindowController: NSWindowController, NSWindowDelegate {
    var onClose: ((EditorWindowController) -> Void)?

    private let image: CGImage
    private let model = EditorModel()
    private let copyConfirmation = CopyConfirmation()
    private let suggestedName: String

    /// `pointsPerPixel` is 1 / (screen backing scale) for captures, so a Retina capture opens at its on-screen size.
    init(image: CGImage, pointsPerPixel: CGFloat, suggestedName: String? = nil) {
        self.image = image
        self.suggestedName = suggestedName ?? FileNaming.screenshotFileName(for: Date())

        let contentSize = EditorLayout.contentSize(
            forImage: CGSize(width: image.width, height: image.height), pointsPerPixel: pointsPerPixel,
            visibleSize: NSScreen.main?.visibleFrame.size ?? CGSize(width: 1280, height: 800))
        let window = NSWindow(
            contentRect: CGRect(origin: .zero, size: contentSize),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered, defer: false)
        window.title = self.suggestedName
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self

        let content = NSHostingView(rootView: EditorView(
            image: image, model: model, copyConfirmation: copyConfirmation,
            actions: EditorActions(
                copy: { [weak self] in self?.copyImage() },
                save: { [weak self] in self?.saveImage() },
                close: { [weak self] in self?.window?.performClose(nil) })))
        // The window decides its size. By default the hosting view would resize it to fit the palette.
        content.sizingOptions = []
        window.contentView = content
        window.contentMinSize = EditorLayout.minimumContentSize
        window.center()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }

    // MARK: Actions

    private func flattenedImage() -> CGImage? {
        model.commitText()
        return AnnotationRenderer.render(image, annotations: model.document.annotations)
    }

    private func copyImage() {
        guard let image = flattenedImage() else { return NSSound.beep() }
        do {
            let png = try ImageCodec.pngData(from: image)
            let pasteboard = NSPasteboard.general
            pasteboard.clearContents()
            pasteboard.setData(png, forType: .png)
            if let tiff = NSBitmapImageRep(cgImage: image).tiffRepresentation {
                pasteboard.setData(tiff, forType: .tiff)
            }
            copyConfirmation.show()
        } catch {
            present(error, message: "クリップボードにコピーできませんでした")
        }
    }

    private func saveImage() {
        guard let image = flattenedImage(), let window else { return NSSound.beep() }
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
