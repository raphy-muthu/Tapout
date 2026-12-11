import DeviceActivity
import Foundation

extension ModeSchedule {
    /// The window around `date`: it starts at `start` on one of `days` and lasts `duration` minutes,
    /// into the next day when `end` is before `start`. Times are wall-clock, so a 23- or 25-hour day keeps them.
    /// nil outside every window, or when the schedule is too short to run.
    func window(containing date: Date, calendar: Calendar = .current) -> DateInterval? {
        guard isRunnable else { return nil }
        let today = calendar.startOfDay(for: date)
        // A window that crosses midnight may have started yesterday.
        for offset in [0, -1] {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  days.contains(calendar.component(.weekday, from: day)),
                  let start = calendar.date(bySettingHour: self.start / 60, minute: self.start % 60, second: 0, of: day,
                                            matchingPolicy: .nextTime, repeatedTimePolicy: .first, direction: .forward),
                  let endDay = calendar.date(byAdding: .day, value: self.end > self.start ? 0 : 1, to: day),
                  let end = calendar.date(bySettingHour: self.end / 60, minute: self.end % 60, second: 0, of: endDay,
                                          matchingPolicy: .nextTime, repeatedTimePolicy: .first, direction: .forward),
                  end > start else { continue }
            let window = DateInterval(start: start, end: end)
            if date >= window.start && date < window.end { return window }
        }
        return nil
    }
}

/// The DeviceActivity side of mode schedules: one daily activity per scheduled time of each mode. The monitor
/// checks the weekday itself, because one activity per weekday would soon pass DeviceActivity's limit.
enum ModeActivity {
    static let prefix = "tapout.mode."
    /// DeviceActivity throws `excessiveActivities` past 20 activities; four slots stay free: the emergency relock,
    /// the timer lock, daily limits and the limit pass relock (16 times + 4 = 20).
    static let limit = 16

    /// A mode's first time is its id alone, as before modes could have more; the rest add ".1", ".2" and so on.
    static func name(for modeID: UUID, time: Int = 0) -> DeviceActivityName {
        DeviceActivityName(prefix + modeID.uuidString + (time == 0 ? "" : ".\(time)"))
    }

    /// The mode behind an activity, or nil for anything else (the emergency relock, the timer).
    static func modeID(of activity: DeviceActivityName) -> UUID? {
        guard activity.rawValue.hasPrefix(prefix) else { return nil }
        let parts = activity.rawValue.dropFirst(prefix.count).split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 1 || (parts.count == 2 && Int(parts[1]) != nil) else { return nil }
        return UUID(uuidString: String(parts[0]))
    }

    /// Repeats every day from the mode's start to its end, past midnight when the end is earlier.
    static func deviceSchedule(for schedule: ModeSchedule) -> DeviceActivitySchedule {
        DeviceActivitySchedule(
            intervalStart: DateComponents(hour: schedule.start / 60, minute: schedule.start % 60),
            intervalEnd: DateComponents(hour: schedule.end / 60, minute: schedule.end % 60),
            repeats: true
        )
    }

    private static func wanted(_ modes: [Mode]) -> [(name: DeviceActivityName, schedule: ModeSchedule)] {
        modes.flatMap { mode in
            mode.schedules.enumerated().compactMap { index, schedule in
                guard schedule.isRunnable, !schedule.days.isEmpty else { return nil }
                return (name(for: mode.id, time: index), schedule)
            }
        }
    }

    /// How many scheduled times could run, before the `limit` cut.
    static func runnableCount(in modes: [Mode]) -> Int { wanted(modes).count }

    /// Whether saving `mode` (new, or replacing the stored one with its id) keeps the runnable schedules within
    /// `limit`. Past the limit a schedule would be saved but never lock. A save that doesn't add a schedule is
    /// always allowed, so modes saved before this check still save.
    static func fits(_ mode: Mode, in modes: [Mode]) -> Bool {
        var all = modes
        if let index = all.firstIndex(where: { $0.id == mode.id }) { all[index] = mode } else { all.append(mode) }
        return runnableCount(in: all) <= max(limit, runnableCount(in: modes))
    }

    /// The activities the modes need: runnable schedules only, in mode order, at most `limit`.
    static func plan(for modes: [Mode]) -> [(name: DeviceActivityName, schedule: ModeSchedule)] {
        Array(wanted(modes).prefix(limit))
    }
}
