import Foundation

public enum KimiFormat {
    public static func tokens(_ n: Int) -> String {
        if n < 1000 { return "\(n)" }
        if n < 1_000_000 { return String(format: "%.1fK", Double(n) / 1000) }
        if n < 1_000_000_000 { return String(format: "%.2fM", Double(n) / 1_000_000) }
        return String(format: "%.2fB", Double(n) / 1_000_000_000)
    }

    public static func currency(_ cny: Double) -> String {
        "¥" + (Self.cnyFormatter.string(from: NSNumber(value: cny)) ?? String(format: "%.2f", cny))
    }

    private static let cnyFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 0
        return f
    }()

    public static func relativeShort(_ date: Date, now: Date = Date()) -> String {
        let s = now.timeIntervalSince(date)
        if s < 60 { return "刚刚" }
        if s < 3600 { return "\(Int(s / 60))分钟前" }
        if s < 86400 { return "\(Int(s / 3600))小时前" }
        if s < 86400 * 7 { return "\(Int(s / 86400))天前" }
        let f = DateFormatter()
        f.dateFormat = "MM-dd"
        return f.string(from: date)
    }
}
