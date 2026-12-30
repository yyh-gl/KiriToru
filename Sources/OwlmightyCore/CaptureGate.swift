/// Lets only one capture run at a time: from the hot key press until its overlay closes or its
/// editor opens, further captures are ignored (so a second press can't stack overlays or capture the first one).
public struct CaptureGate: Sendable {
    private var isRunning = false

    public init() {}

    /// Returns false when a capture is already running.
    public mutating func begin() -> Bool {
        guard !isRunning else { return false }
        isRunning = true
        return true
    }

    public mutating func end() {
        isRunning = false
    }
}
