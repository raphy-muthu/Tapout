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
    /// How long before a limit its warning comes. A limit this short has none.
    static let warningMinutes = 5
    /// Goes up when `events` changes what it builds, so an update registers limits that haven't changed.
    static let version = 2

    static var schedule: DeviceActivitySchedule {
        DeviceActivitySchedule(intervalStart: DateComponents(hour: 0, minute: 0),
                               intervalEnd: DateComponents(hour: 23, minute: 59), repeats: true)
    }

    /// The minutes at which a limit's use is reported: every 5 minutes for the first hour, every 15 after,
    /// and always the limit itself, which blocks, and the warning before it.
    static func steps(for limitMinutes: Int) -> [Int] {
        let early = Array(stride(from: DailyLimit.step, through: min(limitMinutes, 60), by: DailyLimit.step))
        let late = limitMinutes > 60 ? Array(stride(from: 75, through: limitMinutes, by: 15)) : []
        let warning = limitMinutes > warningMinutes ? [limitMinutes - warningMinutes] : []
        return Array(Set(early + late + warning + [limitMinutes])).sorted()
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

    /// Every limit's events, with each limit's allowed apps taken out: the shared pool's under the limit's id, and
    /// each app with its own time under that app limit's id. Pass resolved limits (`SharedStore.resolved`).
    /// Anything with nothing left to count has none. An app with its own time still counts toward the shared pool
    /// when one of the limit's categories holds it: usage events can't leave an app out of a category.
    static func events(for limits: [DailyLimit]) -> [DeviceActivityEvent.Name: DeviceActivityEvent] {
        var events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
        func add(_ id: UUID, _ plan: ShieldPlan, _ limitMinutes: Int) {
            guard !plan.isEmpty else { return }
            for minutes in steps(for: limitMinutes) {
                let threshold = DateComponents(hour: minutes / 60, minute: minutes % 60)
                let event: DeviceActivityEvent
                // From iOS 17.4 use before a (re)start isn't counted unless asked for, so saving any limit would
                // begin everyone's day again.
                if #available(iOS 17.4, *) {
                    event = DeviceActivityEvent(applications: plan.applications, categories: plan.categories,
                                                webDomains: plan.webDomains, threshold: threshold,
                                                includesPastActivity: true)
                } else {
                    event = DeviceActivityEvent(applications: plan.applications, categories: plan.categories,
                                                webDomains: plan.webDomains, threshold: threshold)
                }
                events[eventName(limitID: id, minutes: minutes)] = event
            }
        }
        for limit in limits {
            let allowed = limit.allowed ?? FamilyActivitySelection()
            add(limit.id, ShieldPlan(blocking: limit.sharedSelection, allowing: allowed), limit.limitMinutes)
            for app in limit.ownLimits {
                add(app.id, ShieldPlan(blocking: .only(app.token), allowing: allowed), app.minutes)
            }
        }
        return events
    }
}

/// Starts or stops the limits schedule. A protocol, so tests can record instead.
protocol LimitScheduling {
    /// `limits` are resolved, so each carries its own allowed apps.
    func register(_ limits: [DailyLimit]) throws
    func stop()
}

/// Talks to DeviceActivity on its own serial queue. `startMonitoring` is a blocking call to the system's usage
/// agent, which can take seconds (and retries when the agent is slow to answer), so it must not run on the main
/// thread: saving a limit froze the screen while it ran. The order of calls is kept by the serial queue.
struct LimitScheduler: LimitScheduling {
    private static let queue = DispatchQueue(label: "tapout.limits.schedule", qos: .utility)

    /// DeviceActivity's types aren't marked Sendable; the events are built here and only read on the queue.
    private struct Events: @unchecked Sendable { let value: [DeviceActivityEvent.Name: DeviceActivityEvent] }

    func register(_ limits: [DailyLimit]) throws {
        let events = Events(value: LimitPlan.events(for: limits))
        Self.queue.async {
            let center = DeviceActivityCenter()
            center.stopMonitoring([LimitPlan.activity])
            guard !events.value.isEmpty else { return }
            do {
                try center.startMonitoring(LimitPlan.activity, during: LimitPlan.schedule, events: events.value)
            } catch {
                // Forget what was registered, so the next sync tries again.
                let store = SharedStore.appGroup()
                store.registeredLimits = nil
                store.appendLog("limits: schedule failed: \(error)", source: .app)
            }
        }
    }

    func stop() {
        Self.queue.async {
            DeviceActivityCenter().stopMonitoring([LimitPlan.activity, LimitPlan.relockActivity])
        }
    }
}

/// For the simulator and tests: DeviceActivity doesn't run there.
final class NoLimitScheduling: LimitScheduling {
    private(set) var registered: [[DailyLimit]] = []
    var failure: (any Error)?
    func register(_ limits: [DailyLimit]) throws {
        if let failure { throw failure }
        registered.append(limits)
    }
    func stop() {}
}

extension ManagedSettingsStore.Name {
    /// Daily limits' own shields, apart from the lock's (`.tapout`), so neither clears the other.
    nonisolated(unsafe) static let limits = Self("limits")
}
