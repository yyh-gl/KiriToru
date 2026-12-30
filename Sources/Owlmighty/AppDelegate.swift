import AppKit
import Carbon.HIToolbox
import OwlmightyCore
import UniformTypeIdentifiers

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var editors: [EditorWindowController] = []
    private var captureGate = CaptureGate()

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpEditMenu()
        setUpStatusItem()
        registerHotKeys()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        urls.forEach(openImage(at:))
    }

    // MARK: Menu bar and hot keys

    /// The app has no menu bar of its own, but text fields still need an Edit menu for ⌘C/⌘V/⌘A to work.
    private func setUpEditMenu() {
        let edit = NSMenu(title: "編集")
        edit.addItem(withTitle: "カット", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "コピー", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "ペースト", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "すべてを選択", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")

        let editItem = NSMenuItem()
        editItem.submenu = edit
        let mainMenu = NSMenu()
        mainMenu.addItem(editItem)
        NSApp.mainMenu = mainMenu
    }

    private func setUpStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let bundledImage = Bundle.main.image(forResource: "MenuBarIcon") {
            // The bundled icon is pre-rendered in white ink, so it should not be re-tinted as a template.
            bundledImage.isTemplate = false
            bundledImage.accessibilityDescription = "Owlmighty"
            item.button?.image = bundledImage
        } else {
            let fallbackImage = NSImage(systemSymbolName: "camera.viewfinder", accessibilityDescription: "Owlmighty")
            fallbackImage?.isTemplate = true
            item.button?.image = fallbackImage
        }

        let menu = NSMenu()
        menu.addItem(menuItem("範囲を撮影", symbol: "rectangle.dashed", #selector(captureArea), captureKey: "4"))
        menu.addItem(menuItem("画面全体を撮影", symbol: "display", #selector(captureFullScreen), captureKey: "3"))
        menu.addItem(.separator())
        menu.addItem(menuItem("画像を開く…", symbol: "photo", #selector(openImageFromPanel)))
        menu.addItem(.separator())
        let quit = NSMenuItem(
            title: "Owlmightyを終了", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.image = NSImage(systemSymbolName: "power", accessibilityDescription: nil)
        menu.addItem(quit)
        item.menu = menu
        statusItem = item
    }

    private func menuItem(
        _ title: String, symbol: String, _ action: Selector, captureKey: String? = nil
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: captureKey ?? "")
        if captureKey != nil { item.keyEquivalentModifierMask = [.option, .shift] }
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        item.target = self
        return item
    }

    private func registerHotKeys() {
        let modifiers = optionKey | shiftKey
        let area = HotKeyCenter.shared.register(keyCode: kVK_ANSI_4, modifiers: modifiers) { [weak self] in
            self?.captureArea()
        }
        let screen = HotKeyCenter.shared.register(keyCode: kVK_ANSI_3, modifiers: modifiers) { [weak self] in
            self?.captureFullScreen()
        }
        if !area || !screen {
            presentAlert("ショートカットを登録できませんでした", "⌥⇧3 / ⌥⇧4 が他のアプリで使われています。メニューバーのアイコンから撮影してください。")
        }
    }

    // MARK: Capture

    @objc private func captureArea() {
        guard captureGate.begin() else { return }
        let screen = ScreenCapturer.screenUnderMouse()
        Task { @MainActor [weak self] in
            do {
                let capture = try await ScreenCapturer.capture(screen)
                SelectionOverlay.present(capture: capture, on: screen) { cropped in
                    self?.captureGate.end()
                    guard let cropped else { return }
                    self?.openEditor(image: cropped, screen: screen)
                }
            } catch {
                self?.captureGate.end()
                self?.handleCaptureError(error)
            }
        }
    }

    @objc private func captureFullScreen() {
        guard captureGate.begin() else { return }
        let screen = ScreenCapturer.screenUnderMouse()
        Task { @MainActor [weak self] in
            defer { self?.captureGate.end() }
            do {
                self?.openEditor(image: try await ScreenCapturer.capture(screen), screen: screen)
            } catch {
                self?.handleCaptureError(error)
            }
        }
    }

    private func handleCaptureError(_ error: Error) {
        if case CaptureError.permissionDenied = error {
            let alert = NSAlert()
            alert.messageText = "画面収録の許可が必要です"
            alert.informativeText = "システム設定 > プライバシーとセキュリティ > 画面収録 で Owlmighty を許可し、Owlmighty を再起動してください。"
            alert.addButton(withTitle: "システム設定を開く")
            alert.addButton(withTitle: "閉じる")
            NSApp.activate(ignoringOtherApps: true)
            if alert.runModal() == .alertFirstButtonReturn,
               let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
                NSWorkspace.shared.open(url)
            }
        } else {
            presentAlert("撮影できませんでした", error.localizedDescription)
        }
    }

    // MARK: Editing

    private func openEditor(image: CGImage, screen: NSScreen) {
        open(EditorWindowController(image: image, pointsPerPixel: 1 / screen.backingScaleFactor))
    }

    private func open(_ editor: EditorWindowController) {
        editor.onClose = { [weak self] closed in self?.editors.removeAll { $0 === closed } }
        editors.append(editor)
        editor.show()
    }

    @objc private func openImageFromPanel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = true
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK else { return }
        panel.urls.forEach(openImage(at:))
    }

    private func openImage(at url: URL) {
        do {
            let image = try ImageCodec.image(from: Data(contentsOf: url))
            open(EditorWindowController(
                image: image, pointsPerPixel: 1, suggestedName: url.deletingPathExtension().lastPathComponent + ".png"))
        } catch {
            presentAlert("画像を開けませんでした", url.lastPathComponent)
        }
    }

    private func presentAlert(_ message: String, _ detail: String) {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = detail
        alert.alertStyle = .warning
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}
