import OwlmightyCore
import SwiftUI

struct EditorActions {
    let copy: () -> Void
    let save: () -> Void
    let close: () -> Void
}

struct EditorView: View {
    let image: CGImage
    let model: EditorModel
    let copyConfirmation: CopyConfirmation
    let actions: EditorActions

    var body: some View {
        VStack(spacing: 0) {
            EditorCanvas(image: image, model: model, actions: actions)
                .background { ImageBackdrop(imageSize: CGSize(width: image.width, height: image.height)) }
            EditorPalette(model: model, isCopyConfirmed: copyConfirmation.isShown, actions: actions)
                .frame(height: EditorLayout.paletteHeight, alignment: .top)
        }
        .background { EditorBackground() }
    }
}

/// Slightly darker than the window, so that a capture of a white page stands out.
private struct EditorBackground: View {
    var body: some View {
        Color(nsColor: .windowBackgroundColor).overlay(.primary.opacity(0.07))
    }
}

/// Lifts the image off the window. The shadow is drawn here and not in the canvas, which redraws on every
/// mouse event of a drag.
private struct ImageBackdrop: View {
    let imageSize: CGSize

    var body: some View {
        GeometryReader { geometry in
            let frame = EditorLayout.imageMapping(imageSize: imageSize, canvasSize: geometry.size).displayRect
            EditorBackground()
                .shadow(color: .black.opacity(0.25), radius: 10, y: 3)
                .frame(width: frame.width, height: frame.height)
                .position(x: frame.midX, y: frame.midY)
        }
        .accessibilityHidden(true)
    }
}

private struct EditorCanvas: NSViewRepresentable {
    let image: CGImage
    let model: EditorModel
    let actions: EditorActions

    func makeNSView(context: Context) -> CanvasView {
        CanvasView(image: image, model: model, actions: actions)
    }

    func updateNSView(_ canvas: CanvasView, context: Context) {
        // SwiftUI calls this again only when something read here changes, and the canvas reads the document
        // later, when it draws.
        _ = model.document
        canvas.refresh()
    }
}
