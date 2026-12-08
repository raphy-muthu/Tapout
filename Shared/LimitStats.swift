import Foundation

/// Daily limits' numbers for Insights: this week's time saved, times the limit kept the owner out, times they
/// tried to get around it, and passes spent.
struct LimitStats: Equatable {
    var timeSaved: TimeInterval = 0
    var saved = 0
    var bypassAttempts = 0
    var passesUsed = 0

    var isEmpty: Bool { timeSaved == 0 && saved == 0 && bypassAttempts == 0 && passesUsed == 0 }

    /// The week (Monday first) holding `now`: kept days plus today, which isn't kept yet.
    static func week(history: [LimitDayRecord], today: LimitDay?, limits: [DailyLimit], uses: [LimitPassUse],
                     now: Date, calendar: Calendar) -> LimitStats {
        let start = LimitPasses.weekStart(of: now, calendar: calendar)
        var stats = LimitStats()
        for record in history where record.day >= start && record.day <= now {
            stats.timeSaved += record.timeSaved
            stats.saved += record.saved
            stats.bypassAttempts += record.bypassAttempts
        }
        if let today, today.start >= start {
            for limit in limits {
                let record = LimitDayRecord(day: today.start, limitID: limit.id, usedMinutes: today.used[limit.id] ?? 0,
                                            blocked: today.blocks[limit.id] != nil, usualMinutes: limit.usualMinutes,
                                            saved: today.saved[limit.id] ?? 0,
                                            bypassAttempts: today.bypassAttempts[limit.id] ?? 0)
                stats.timeSaved += record.timeSaved
                stats.saved += record.saved
                stats.bypassAttempts += record.bypassAttempts
            }
        }
        stats.passesUsed = Set(uses).filter { $0.date >= start && $0.date <= now }.count
        return stats
    }
}
