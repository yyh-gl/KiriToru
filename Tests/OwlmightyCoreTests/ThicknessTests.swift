import Testing

@testable import OwlmightyCore

@Suite struct ThicknessTests {
    @Test func eachThicknessDrawsAWiderLineThanTheOneBefore() {
        let lineWidths = Thickness.allCases.map(\.lineWidth)

        #expect(Thickness.allCases == [.thin, .medium, .thick])
        #expect(lineWidths == [2, 4, 8])
    }

    @Test func mediumIsTheDefaultStyle() {
        #expect(Style.default == Style(color: .red, lineWidth: Thickness.medium.lineWidth, fontSize: 28))
    }
}
