import AppKit
import OwlmightyCore
import SwiftUI

struct EditorPalette: View {
    let model: EditorModel
    let isCopyConfirmed: Bool
    let actions: EditorActions

    var body: some View {
        HStack(spacing: 9) {
            ToolButtons(model: model)
            PaletteDivider()
            ColorButtons(model: model)
            PaletteDivider()
            if model.isFontSizeRelevant {
                FontSizeButtons(model: model)
            } else {
                ThicknessButtons(model: model)
            }
            PaletteDivider()
            HistoryButtons(model: model)
            PaletteDivider()
            OutputButtons(isCopyConfirmed: isCopyConfirmed, actions: actions)
        }
        .padding(.leading, 10)
        .padding(.trailing, 8)
        .padding(.vertical, 7)
        .background(.regularMaterial, in: .capsule)
        .overlay { Capsule().strokeBorder(.primary.opacity(0.1)) }
        .shadow(color: .black.opacity(0.18), radius: 10, y: 3)
        .fixedSize()
    }
}

// MARK: Sections

private struct ToolButtons: View {
    private static let choices: [(title: String, symbol: String, tool: Tool?)] = [
        ("選択", "cursorarrow", nil),
        ("矢印", "arrow.up.right", .arrow),
        ("四角", "rectangle", .rectangle),
        ("丸", "circle", .ellipse),
        ("文字", "character.textbox", .text),
        ("モザイク", "squareshape.split.3x3", .mosaic),
    ]

    let model: EditorModel

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Self.choices, id: \.title) { choice in
                let isSelected = model.tool == choice.tool
                Button(choice.title, systemImage: choice.symbol) { model.tool = choice.tool }
                    .buttonStyle(PaletteButtonStyle(fill: isSelected ? .brand : nil))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .help(choice.title)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("ツール")
    }
}

private struct ColorButtons: View {
    private static let choices: [(title: String, color: RGBA)] = [
        ("赤", .red), ("オレンジ", .orange), ("黄", .yellow), ("緑", .green), ("青", .blue), ("黒", .black), ("白", .white),
    ]
    private static let spectrum = AngularGradient(
        colors: [.red, .yellow, .green, .cyan, .blue, .purple, .red], center: .center)

    @Bindable var model: EditorModel

    var body: some View {
        HStack(spacing: 3) {
            ForEach(Self.choices, id: \.title) { choice in
                let isSelected = model.color == choice.color
                Button(choice.title) { model.color = choice.color }
                    .buttonStyle(SwatchButtonStyle(color: Color(cgColor: choice.color.cgColor), isSelected: isSelected))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .help(choice.title)
            }
            ColorWell(color: $model.color.cgColor)
                .frame(width: 22, height: 22)
                .clipShape(Circle().inset(by: 4))
                .overlay { Circle().strokeBorder(Self.spectrum, lineWidth: 3).allowsHitTesting(false) }
                .accessibilityLabel("ほかの色")
                .help("ほかの色")
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("色")
    }
}

private struct ThicknessButtons: View {
    private static let choices: [(title: String, thickness: Thickness, barHeight: CGFloat)] = [
        ("細", .thin, 2), ("中", .medium, 4), ("太", .thick, 7),
    ]

    let model: EditorModel

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Self.choices, id: \.title) { choice in
                let isSelected = model.thickness == choice.thickness
                Button { model.thickness = choice.thickness } label: {
                    Capsule().frame(width: 15, height: choice.barHeight)
                }
                .buttonStyle(PaletteButtonStyle(fill: isSelected ? .primary.opacity(0.14) : nil, isProminent: false))
                .accessibilityLabel(choice.title)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .help("太さ: \(choice.title)")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("太さ")
    }
}

/// Shown in place of `ThicknessButtons` for the same width, when a text's size is what the tool bar edits.
private struct FontSizeButtons: View {
    let model: EditorModel

    var body: some View {
        let control = model.fontSizeControl
        HStack(spacing: 2) {
            Button("縮小", systemImage: "minus", action: model.decreaseFontSize)
                .disabled(!control.canDecrease)
                .help("フォントサイズを小さく")
            Text("\(Int(control.size))")
                .font(.system(size: 11, weight: .medium))
                .monospacedDigit()
                .frame(width: 30)
                .accessibilityHidden(true)
            Button("拡大", systemImage: "plus", action: model.increaseFontSize)
                .disabled(!control.canIncrease)
                .help("フォントサイズを大きく")
        }
        .buttonStyle(PaletteButtonStyle())
        .accessibilityElement(children: .contain)
        .accessibilityLabel("フォントサイズ")
        .accessibilityValue("\(Int(control.size))")
    }
}

private struct HistoryButtons: View {
    let model: EditorModel

    var body: some View {
        HStack(spacing: 2) {
            Button("取り消し", systemImage: "arrow.uturn.backward", action: model.undo)
                .disabled(!model.canUndo)
                .help("取り消し（⌘Z）")
            Button("やり直し", systemImage: "arrow.uturn.forward", action: model.redo)
                .disabled(!model.document.canRedo)
                .help("やり直し（⇧⌘Z）")
        }
        .buttonStyle(PaletteButtonStyle())
    }
}

private struct OutputButtons: View {
    let isCopyConfirmed: Bool
    let actions: EditorActions

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 6) {
            Button("コピー", systemImage: isCopyConfirmed ? "checkmark" : "doc.on.doc", action: actions.copy)
                .buttonStyle(PaletteButtonStyle())
                .contentTransition(reduceMotion ? .identity : .symbolEffect(.replace))
                .animation(.default, value: isCopyConfirmed)
                .help("コピー（⌘C）")
            Button("保存…", action: actions.save)
                .buttonStyle(SaveButtonStyle())
                .help("PNGで保存（⌘S）")
        }
    }
}

// MARK: Parts

/// A color well that keeps to the size it is given. `ColorPicker` is always as wide as a standard well, and
/// clipping it hides the rest but still lets it take the clicks meant for the swatch next to it.
private struct ColorWell: NSViewRepresentable {
    @Binding var color: CGColor

    final class Coordinator {
        var color: Binding<CGColor>

        init(color: Binding<CGColor>) { self.color = color }

        @objc func colorChanged(_ well: NSColorWell) { color.wrappedValue = well.color.cgColor }
    }

    func makeCoordinator() -> Coordinator { Coordinator(color: $color) }

    func makeNSView(context: Context) -> NSColorWell {
        let well = NSColorWell()
        well.target = context.coordinator
        well.action = #selector(Coordinator.colorChanged)
        return well
    }

    func updateNSView(_ well: NSColorWell, context: Context) {
        context.coordinator.color = $color
        // While its panel is open, setting the well also sets the panel, which is in the middle of a drag.
        if well.color.cgColor != color, let shown = NSColor(cgColor: color) { well.color = shown }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSColorWell, context: Context) -> CGSize? {
        proposal.replacingUnspecifiedDimensions()
    }
}

private struct PaletteDivider: View {
    var body: some View {
        Capsule().fill(.primary.opacity(0.12)).frame(width: 1, height: 20)
    }
}

/// A round button that shows only its icon. `fill` marks the current choice.
private struct PaletteButtonStyle: ButtonStyle {
    var fill: Color?
    /// Whether `fill` is strong enough to need a white icon.
    var isProminent = true

    func makeBody(configuration: Configuration) -> some View {
        HoverReader { isHovered in
            configuration.label
                .labelStyle(.iconOnly)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(fill != nil && isProminent ? .white : .primary)
                .frame(width: 30, height: 30)
                .background(fill ?? .primary.opacity(isHovered ? 0.08 : 0), in: .circle)
                .contentShape(.circle)
                .modifier(PressAndDisableEffect(isPressed: configuration.isPressed))
        }
    }
}

private struct SwatchButtonStyle: ButtonStyle {
    let color: Color
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        HoverReader { isHovered in
            Circle()
                .fill(color)
                .overlay { Circle().strokeBorder(.primary.opacity(0.2)) }
                .frame(width: 15, height: 15)
                .scaleEffect(isHovered ? 1.15 : 1)
                .frame(width: 22, height: 22)
                .overlay { Circle().strokeBorder(isSelected ? Color.brand : .clear, lineWidth: 2) }
                .contentShape(.circle)
                .modifier(PressAndDisableEffect(isPressed: configuration.isPressed))
        }
    }
}

private struct SaveButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HoverReader { isHovered in
            configuration.label
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(height: 30)
                .background(Color.brand, in: .capsule)
                .brightness(isHovered ? 0.05 : 0)
                .contentShape(.capsule)
                .modifier(PressAndDisableEffect(isPressed: configuration.isPressed))
        }
    }
}

private struct PressAndDisableEffect: ViewModifier {
    let isPressed: Bool

    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content
            .opacity(isEnabled ? (isPressed ? 0.7 : 1) : 0.3)
            .scaleEffect(isPressed ? 0.94 : 1)
            .animation(.snappy(duration: 0.12), value: isPressed)
    }
}

private struct HoverReader<Content: View>: View {
    @ViewBuilder let content: (Bool) -> Content

    // Spelled without `@State`: in the macOS 27 SDK that is a macro, and the Command Line Tools lack its plugin.
    private let isHovered = State(initialValue: false)

    var body: some View {
        content(isHovered.wrappedValue)
            .onHover { isHovered.wrappedValue = $0 }
            .animation(.easeOut(duration: 0.12), value: isHovered.wrappedValue)
    }
}
