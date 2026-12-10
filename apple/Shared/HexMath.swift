import Foundation

/// Port of HEX-watch / Android HexMath — day 0 = 2019-12-03 UTC, grace = 14.
public enum HexMath {
    public static let latePenaltyGraceDays = 14
    private static let dayMs: Int64 = 86_400_000

    private static let dayZeroMs: Int64 = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        var c = DateComponents()
        c.year = 2019
        c.month = 12
        c.day = 3
        return Int64((cal.date(from: c)!.timeIntervalSince1970) * 1000)
    }()

    public enum Status: String, Codable {
        case scheduled, active, mature, late, ended
    }

    public static func estimateHexDay(nowMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) -> Int {
        max(0, Int((nowMs - dayZeroMs) / dayMs))
    }

    public static func hexDayToDate(_ day: Int) -> Date {
        Date(timeIntervalSince1970: TimeInterval(dayZeroMs + Int64(day) * dayMs) / 1000)
    }

    public static func formatDayDate(_ day: Int) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "MMM d, yyyy"
        return f.string(from: hexDayToDate(day))
    }

    public static func endDay(lockedDay: Int, stakedDays: Int) -> Int { lockedDay + stakedDays }

    public static func graceEndDay(lockedDay: Int, stakedDays: Int) -> Int {
        endDay(lockedDay: lockedDay, stakedDays: stakedDays) + latePenaltyGraceDays
    }

    public static func deriveStatus(
        currentDay: Int,
        lockedDay: Int,
        stakedDays: Int,
        unlockedDay: Int
    ) -> Status {
        if unlockedDay > 0 { return .ended }
        let end = endDay(lockedDay: lockedDay, stakedDays: stakedDays)
        let grace = end + latePenaltyGraceDays
        if currentDay < lockedDay { return .scheduled }
        if currentDay < end { return .active }
        if currentDay <= grace { return .mature }
        return .late
    }

    public static func daysUntil(_ targetDay: Int, currentDay: Int = estimateHexDay()) -> Int {
        targetDay - currentDay
    }
}
