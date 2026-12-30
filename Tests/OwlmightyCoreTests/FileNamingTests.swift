import Foundation
import Testing

@testable import OwlmightyCore

@Suite struct FileNamingTests {
    @Test func fileNameContainsTheLocalDateAndTime() {
        let date = Date(timeIntervalSince1970: 1_765_845_296)  // 2025-12-16 00:34:56 UTC

        let utc = FileNaming.screenshotFileName(for: date, timeZone: TimeZone(identifier: "UTC")!)
        let tokyo = FileNaming.screenshotFileName(for: date, timeZone: TimeZone(identifier: "Asia/Tokyo")!)

        #expect(utc == "Owlmighty 2025-12-16 at 00.34.56.png")
        #expect(tokyo == "Owlmighty 2025-12-16 at 09.34.56.png")
    }

    @Test func fileNameHasNoCharactersThatAreInvalidInPaths() {
        let name = FileNaming.screenshotFileName(for: Date(), timeZone: .current)

        #expect(!name.contains("/"))
        #expect(!name.contains(":"))
    }
}
