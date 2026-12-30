import Observation
import SwiftUI

/// Copying changes nothing on screen, so the copy button says for a moment that it worked.
@MainActor @Observable
final class CopyConfirmation {
    private static let duration = Duration.seconds(1.5)

    private(set) var isShown = false
    @ObservationIgnored private var hiding: Task<Void, Never>?

    func show() {
        isShown = true
        AccessibilityNotification.Announcement("コピーしました").post()
        hiding?.cancel()
        hiding = Task { [weak self] in
            try? await Task.sleep(for: Self.duration)
            if !Task.isCancelled { self?.isShown = false }
        }
    }
}
