import CoreGraphics
import Testing

@testable import OwlmightyCore

@Suite struct FontSizeTests {
    @Test func stepsAreInAscendingOrderAndIncludeTheOldThicknessSizes() {
        #expect(FontSize.steps == [14, 18, 22, 28, 36, 44, 56, 72])
    }

    @Test(arguments: [(14.0, 18.0), (18.0, 22.0), (27.0, 28.0), (28.0, 36.0), (71.0, 72.0)])
    func increasingGoesToTheSmallestStepAboveTheCurrentSize(current: CGFloat, next: CGFloat) {
        #expect(FontSize.increased(from: current) == next)
    }

    @Test func increasingAtTheLargestStepStaysThere() {
        #expect(FontSize.increased(from: 72) == 72)
        #expect(FontSize.increased(from: 100) == 72)
    }

    @Test(arguments: [(72.0, 56.0), (56.0, 44.0), (29.0, 28.0), (28.0, 22.0), (15.0, 14.0)])
    func decreasingGoesToTheLargestStepBelowTheCurrentSize(current: CGFloat, previous: CGFloat) {
        #expect(FontSize.decreased(from: current) == previous)
    }

    @Test func decreasingAtTheSmallestStepStaysThere() {
        #expect(FontSize.decreased(from: 14) == 14)
        #expect(FontSize.decreased(from: 5) == 14)
    }
}
