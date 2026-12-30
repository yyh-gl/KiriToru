import Testing

@testable import OwlmightyCore

@Suite struct CaptureGateTests {
    @Test func firstCaptureMayStartAndASecondOneIsRejectedWhileItRuns() {
        var gate = CaptureGate()

        let first = gate.begin()
        let second = gate.begin()

        #expect(first)
        #expect(!second)
    }

    @Test func aNewCaptureMayStartAfterTheRunningOneEnds() {
        var gate = CaptureGate()
        _ = gate.begin()

        gate.end()
        let again = gate.begin()

        #expect(again)
    }

    @Test func endingWithoutAnyRunningCaptureChangesNothing() {
        var gate = CaptureGate()

        gate.end()
        let first = gate.begin()
        let second = gate.begin()

        #expect(first)
        #expect(!second)
    }
}
