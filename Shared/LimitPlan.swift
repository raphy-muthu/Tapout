import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

/// The DeviceActivity side of daily limits: one schedule that repeats every day, 00:00 to 23:59, holding a usage
/// event for each step of each limit. The monitor hears each event and the start of each day.
enum LimitPlan {
    nonisolated(unsafe) static let activity = DeviceActivityName("tapout.limits")
    /// Ends a limit pass. Scheduled like the emergency relock (`RelockScheduler`).
    nonisolated(unsafe) static let relockActivity = DeviceActivityName("tapout.limits.relock")
    static let eventPrefix = "tapout.limit."

    static var schedule: DeviceActivitySchedule {
        DeviceActivitySchedule(intervalStart: DateComponents(hour: 0, minute: 0),
                               intervalEnd: DateComponents(hour: 23, minute: 59), repeats: true)
    }

    /// The minutes at which a limit's use is reported: every 5 minutes for the first hour, every 15 after,
    /// and always the limit itself, which blocks.
    static func steps(for limitMinutes: Int) -> [Int] {
        let early = Array(stride(from: DailyLimit.step, through: min(limitMinutes, 60), by: DailyLimit.step))
        let late = limitMinutes > 60 ? Array(stride(from: 75, through: limitMinutes, by: 15)) : []
        return Array(Set(early + late + [limitMinutes])).sorted()
    }

    static func eventName(limitID: UUID, minutes: Int) -> DeviceActivityEvent.Name {
        DeviceActivityEvent.Name("\(eventPrefix)\(limitID.uuidString).\(minutes)")
    }

    /// The limit and minutes behind an event name, or nil for any other event.
    static func parse(_ event: DeviceActivityEvent.Name) -> (limitID: UUID, minutes: Int)? {
        guard event.rawValue.hasPrefix(eventPrefix) else { return nil }
        let parts = event.rawValue.dropFirst(eventPrefix.count).split(separator: ".")
        guard parts.count == 2, let id = UUID(uuidString: String(parts[0])), let minutes = Int(parts[1]) else { return nil }
        return (id, minutes)
    }

    /// Every limit's events, with the always-allowed apps taken out. A limit with nothing left to count has none.
    static func events(for limits: [DailyLimit], allowing allowed: FamilyActivitySelection)
        -> [DeviceActivityEvent.Name: DeviceActivityEvent] {
        var events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
        for limit in limits {
            let plan = ShieldPlan(blocking: limit.selection, allowing: allowed)
            guard !plan.isEmpty else { continue }
            for minutes in steps(for: limit.limitMinutes) {
                events[eventName(limitID: limit.id, minutes: minutes)] = DeviceActivityEvent(
                    applications: plan.applications, categories: plan.categories, webDomains: plan.webDomains,
                    threshold: DateComponents(hour: minutes / 60, minute: minutes % 60))
            }
        }
        return events
    }
}

/// Starts or stops the limits schedule. A protocol, so tests can record instead.
protocol LimitScheduling {
    func register(_ limits: [DailyLimit], allowing allowed: FamilyActivitySelection) throws
    func stop()
}

struct LimitScheduler: LimitScheduling {
    func register(_ limits: [DailyLimit], allowing allowed: FamilyActivitySelection) throws {
        let center = DeviceActivityCenter()
        center.stopMonitoring([LimitPlan.activity])
        let events = LimitPlan.events(for: limits, allowing: allowed)
        guard !events.isEmpty else { return }
        try center.startMonitoring(LimitPlan.activity, during: LimitPlan.schedule, events: events)
    }

    func stop() {
        DeviceActivityCenter().stopMonitoring([LimitPlan.activity, LimitPlan.relockActivity])
    }
}

/// For the simulator and tests: DeviceActivity doesn't run there.
final class NoLimitScheduling: LimitScheduling {
    private(set) var registered: [[DailyLimit]] = []
    var failure: (any Error)?
    func register(_ limits: [DailyLimit], allowing allowed: FamilyActivitySelection) throws {
        if let failure { throw failure }
        registered.append(limits)
    }
    func stop() {}
}

extension ManagedSettingsStore.Name {
    /// Daily limits' own shields, apart from the lock's (`.tapout`), so neither clears the other.
    nonisolated(unsafe) static let limits = Self("limits")
}
