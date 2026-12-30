import Foundation

public enum FileNaming {
    /// Uses dots in the time so the name stays valid on every file system (no `:`).
    public static func screenshotFileName(for date: Date, timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        return String(
            format: "Owlmighty %04d-%02d-%02d at %02d.%02d.%02d.png",
            c.year!, c.month!, c.day!, c.hour!, c.minute!, c.second!)
    }
}
