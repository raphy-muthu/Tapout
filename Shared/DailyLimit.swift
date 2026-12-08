import FamilyControls
import Foundation

/// A daily time limit on a set of apps. When the apps have been used for `limitMinutes` today, they are shielded
/// until midnight. Daily limits have their own passes (`LimitPasses`), apart from the lock's emergency passes.
struct DailyLimit: Codable, Equatable, Identifiable {
    static let limitRange = 5...240
    static let usualRange = 5...600
    static let passLengths = [5, 10, 15]
    /// Usage is counted in steps of this many minutes (iOS only reports thresholds Tapout sets).
    static let step = 5

    let id: UUID
    var name: String
    var selection: FamilyActivitySelection
    /// Minutes of use a day before the apps are shielded.
    var limitMinutes: Int
    /// What the owner says they usually spend on these apps a day; "time saved" is measured against it.
    var usualMinutes: Int
    /// How long a limit pass opens the apps.
    var passMinutes: Int
    /// Apps this limit never counts or closes. nil for limits saved before limits had their own list
    /// (see `SharedStore.allowed(for:)`).
    var allowed: FamilyActivitySelection?

    init(id: UUID = UUID(), name: String, selection: FamilyActivitySelection = FamilyActivitySelection(),
         limitMinutes: Int = 15, usualMinutes: Int = 30, passMinutes: Int = 10,
         allowed: FamilyActivitySelection? = nil) {
        self.id = id
        self.name = name
        self.selection = selection
        self.limitMinutes = limitMinutes
        self.usualMinutes = usualMinutes
        self.passMinutes = passMinutes
        self.allowed = allowed
    }

    /// Whether anything is chosen.
    var isEmpty: Bool {
        selection.applicationTokens.isEmpty && selection.categoryTokens.isEmpty && selection.webDomainTokens.isEmpty
    }

    /// Values kept inside their ranges, on whole steps.
    var cleaned: DailyLimit {
        var limit = self
        limit.limitMinutes = Self.snap(limitMinutes, to: Self.limitRange)
        limit.usualMinutes = Self.snap(usualMinutes, to: Self.usualRange)
        limit.passMinutes = Self.passLengths.contains(passMinutes) ? passMinutes : 10
        return limit
    }

    private static func snap(_ minutes: Int, to range: ClosedRange<Int>) -> Int {
        let stepped = Int((Double(minutes) / Double(step)).rounded()) * step
        return min(range.upperBound, max(range.lowerBound, stepped))
    }

    /// Whether `new` is at least as strict as `old`: no more time, no longer passes, every app `old` limited
    /// still limited, and nothing newly allowed. Compare resolved limits (`SharedStore.resolved`); a nil list
    /// counts as empty here. A stricter edit applies at once; anything else waits until tomorrow (so it can't be used
    /// to get more time today).
    static func isStricter(_ new: DailyLimit, than old: DailyLimit) -> Bool {
        new.limitMinutes <= old.limitMinutes
            && new.passMinutes <= old.passMinutes
            && new.selection.applicationTokens.isSuperset(of: old.selection.applicationTokens)
            && new.selection.categoryTokens.isSuperset(of: old.selection.categoryTokens)
            && new.selection.webDomainTokens.isSuperset(of: old.selection.webDomainTokens)
            && isSubset(new.allowed, of: old.allowed)
    }

    private static func isSubset(_ new: FamilyActivitySelection?, of old: FamilyActivitySelection?) -> Bool {
        let new = new ?? FamilyActivitySelection(), old = old ?? FamilyActivitySelection()
        return new.applicationTokens.isSubset(of: old.applicationTokens)
            && new.categoryTokens.isSubset(of: old.categoryTokens)
            && new.webDomainTokens.isSubset(of: old.webDomainTokens)
    }
}

/// An edit that loosens a limit (or removes it): it takes effect at the start of `from`'s day.
struct LimitChange: Codable, Equatable {
    let limitID: UUID
    /// The limit as it will be; nil removes it.
    let replacement: DailyLimit?
    /// The start of the day it applies from.
    let from: Date
}

/// When a limit blocked its apps today.
struct LimitBlock: Codable, Equatable {
    let at: Date
    /// The monotonic clock at the block, so a clock set forward can't end the day early.
    let anchor: ClockAnchor?
    /// Real seconds from the block to the next midnight, as the clock read then.
    let untilMidnight: TimeInterval
}

/// Today's counts for every limit. Rolled into `LimitDayRecord`s at midnight.
struct LimitDay: Codable, Equatable {
    var start: Date
    /// Minutes of use reached today, by limit (in `DailyLimit.step` steps).
    var used: [UUID: Int] = [:]
    var blocks: [UUID: LimitBlock] = [:]
    /// The owner closed the "Limit reached" screen: the limit kept them out.
    var saved: [UUID: Int] = [:]
    /// The owner asked for a limit pass from the "Limit reached" screen.
    var bypassAttempts: [UUID: Int] = [:]
}

/// One limit's day, kept for Insights.
struct LimitDayRecord: Codable, Equatable {
    let day: Date
    let limitID: UUID
    let usedMinutes: Int
    let blocked: Bool
    /// The limit's usual minutes on that day.
    let usualMinutes: Int
    let saved: Int
    let bypassAttempts: Int

    /// Usual time minus time used, on days the limit blocked the apps. Never negative.
    var timeSaved: TimeInterval {
        blocked ? TimeInterval(max(0, usualMinutes - usedMinutes) * 60) : 0
    }
}

/// An open limit pass: the limit's apps are free until `until`.
struct LimitPass: Codable, Equatable {
    let limitID: UUID
    let until: Date
    let duration: TimeInterval
    let anchor: ClockAnchor?
}

/// One limit pass spent. Kept in the App Group and the Keychain (`LimitPassVault`); the two lists are merged.
struct LimitPassUse: Codable, Equatable, Hashable {
    let date: Date
    let anchor: ClockAnchor?
}
