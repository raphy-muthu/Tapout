import FamilyControls
import Foundation

/// When a mode locks by itself: at `start` on each of `days`. Schedules never unlock; a tag does.
struct ModeSchedule: Codable, Equatable, Sendable {
    /// Calendar weekday numbers: 1 = Sunday … 7 = Saturday.
    var days: Set<Int>
    /// Minutes after midnight. An `end` before `start` runs past midnight.
    var start: Int
    var end: Int

    static let weekdays: Set<Int> = [2, 3, 4, 5, 6]
    static let weekend: Set<Int> = [1, 7]
    static let everyDay: Set<Int> = Set(1...7)
    /// Monday first, for day chips and lists.
    static let displayOrder = [2, 3, 4, 5, 6, 7, 1]

    /// Minutes. DeviceActivity rejects schedule intervals shorter than this.
    static let minimumDuration = 15

    /// Minutes from `start` to `end`, counting past midnight. Equal times give 0.
    var duration: Int {
        (end - start + 1440) % 1440
    }

    /// Whether DeviceActivity can run it.
    var isRunnable: Bool {
        duration >= Self.minimumDuration
    }

    /// A schedule for the chosen days, or nil for a manual mode (no days).
    static func make(days: Set<Int>, start: Int, end: Int) -> ModeSchedule? {
        days.isEmpty ? nil : ModeSchedule(days: days, start: start, end: end)
    }
}

/// A named set of apps to block, an optional schedule, and the places that can end it.
struct Mode: Codable, Equatable, Identifiable {
    let id: UUID
    var name: String
    var selection: FamilyActivitySelection
    /// The first time this mode locks by itself.
    var schedule: ModeSchedule?
    /// Further times, each with its own days. nil for none, and for modes saved before there could be more than one.
    var moreSchedules: [ModeSchedule]?
    /// Places that can unlock this mode. Empty means any paired place.
    var unlockPlaces: Set<TagUID>
    /// Apps this mode never blocks, in every kind of lock it runs (tag, timer, schedule).
    /// nil for modes saved before modes had their own list: they use the starter list (see `SharedStore.allowed(for:)`).
    var allowed: FamilyActivitySelection?

    init(
        id: UUID = UUID(),
        name: String,
        selection: FamilyActivitySelection = FamilyActivitySelection(),
        schedule: ModeSchedule? = nil,
        unlockPlaces: Set<TagUID> = [],
        allowed: FamilyActivitySelection? = nil
    ) {
        self.id = id
        self.name = name
        self.selection = selection
        self.schedule = schedule
        self.unlockPlaces = unlockPlaces
        self.allowed = allowed
    }

    /// Every time this mode locks by itself. Empty means manual.
    var schedules: [ModeSchedule] {
        get { (schedule.map { [$0] } ?? []) + (moreSchedules ?? []) }
        set {
            schedule = newValue.first
            moreSchedules = newValue.count > 1 ? Array(newValue.dropFirst()) : nil
        }
    }

    /// Every day it locks on.
    var scheduledDays: Set<Int> { schedules.reduce(into: []) { $0.formUnion($1.days) } }

    /// Apps plus categories, for "6 apps" labels.
    var blockedCount: Int {
        selection.applicationTokens.count + selection.categoryTokens.count
    }
}
