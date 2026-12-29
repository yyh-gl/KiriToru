import Testing

@testable import KiriToruCore

@Suite struct ThicknessTests {
    @Test func eachThicknessDrawsHeavierThanTheOneBefore() {
        let lineWidths = Thickness.allCases.map(\.lineWidth)
        let fontSizes = Thickness.allCases.map(\.fontSize)

        #expect(Thickness.allCases == [.thin, .medium, .thick])
        #expect(lineWidths == [2, 4, 8])
        #expect(fontSizes == [18, 28, 44])
    }

    @Test func mediumIsTheDefaultStyle() {
        #expect(Style.default == Style(color: .red, lineWidth: 4, fontSize: 28))
        #expect(Style.default == Style(color: .red, thickness: .medium))
    }
}
