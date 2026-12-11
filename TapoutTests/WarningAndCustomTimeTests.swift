import Foundation
import Testing
@testable import Tapout

/// The "5 minutes left" warning.
struct LimitWarningTests {
    private let store = SharedStore.makeTest()
    private var engine: LimitEngine {
        LimitEngine(store: store, shields: NoShields(), relock: NoRelock(), vault: MemoryLimitPassVault())
    }

    @Test(arguments: [10, 40, 65, 70, 90, 240]) func everyLimitHasAStepFiveMinutesBefore(minutes: Int) {
        #expect(LimitPlan.steps(for: minutes).contains(minutes - 5))
        #expect(LimitPlan.steps(for: minutes).last == minutes)
    }

    @Test func aFiveMinuteLimitHasNoWarning() {
        #expect(LimitPlan.steps(for: 5) == [5])
    }

    @Test func itIsSentOnceAndOnlyInTheLastFiveMinutes() {
        let limit = DailyLimit(name: "Social", limitMinutes: 30)
        engine.save(limit)
        #expect(engine.warning(limit.id, minutes: 20) == nil)
        let notice = engine.warning(limit.id, minutes: 25)
        #expect(notice?.title == "Social")
        #expect(notice?.body == "5 minutes left today.")
        #expect(engine.warning(limit.id, minutes: 25) == nil)
        #expect(engine.warning(limit.id, minutes: 30) == nil)
    }

    @Test func aBlockedLimitAndAnUnknownOneAreQuiet() {
        let limit = DailyLimit(name: "Social", limitMinutes: 30)
        engine.save(limit)
        engine.reach(limit.id, minutes: 30)
        #expect(engine.warning(limit.id, minutes: 25) == nil)
        #expect(engine.warning(UUID(), minutes: 25) == nil)
    }

    /// A day saved by the version before this one still reads, so an update can't drop today's blocks.
    @Test func aDayFromBeforeWarningsStillReads() throws {
        var day = LimitDay(start: .now)
        day.used[UUID()] = 10
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(day)) as? [String: Any])
        json["warned"] = nil
        #expect(try JSONDecoder().decode(LimitDay.self, from: JSONSerialization.data(withJSONObject: json)) == day)
    }

    /// Unchanged limits registered by an older version get the new steps, once.
    @Test func anUpdateRegistersTheNewSteps() {
        let scheduler = NoLimitScheduling()
        engine.save(DailyLimit(name: "Social"))
        engine.registerIfChanged(scheduler)
        store.registeredLimitPlan = 1
        #expect(engine.registerIfChanged(scheduler) != nil)
        #expect(engine.registerIfChanged(scheduler) == nil)
    }
}

/// More than one lock time for a mode, each with its own days.
struct CustomTimeTests {
    private let store = SharedStore.makeTest()
    private let calendar = Calendar.current
    private let morning = ModeSchedule(days: ModeSchedule.everyDay, start: 9 * 60, end: 17 * 60)
    private let late = ModeSchedule(days: ModeSchedule.weekend, start: 11 * 60 + 7, end: 12 * 60 + 41)

    private func mode(_ schedules: [ModeSchedule]) -> Mode {
        var mode = Mode(name: "Focus")
        mode.schedules = schedules
        return mode
    }

    private func decide(_ mode: Mode, _ date: Date) -> ScheduledLock.Decision {
        ScheduledLock.decide(mode: mode, store: store, now: date, accessApproved: true, hasApps: true, hasTag: true)
    }

    /// Monday 15 January 2001 is the first day.
    private func at(_ hour: Int, _ minute: Int = 0, day: Int = 15) -> Date {
        calendar.date(from: DateComponents(year: 2001, month: 1, day: day, hour: hour, minute: minute))!
    }

    @Test func eachTimeRunsAndNamesItsMode() {
        let mode = mode([morning, late])
        let plan = ModeActivity.plan(for: [mode])
        #expect(plan.map(\.schedule) == [morning, late])
        #expect(plan.map { ModeActivity.modeID(of: $0.name) } == [mode.id, mode.id])
        #expect(Set(plan.map(\.name.rawValue)).count == 2)
        #expect(mode.scheduledDays == ModeSchedule.everyDay)
    }

    @Test func itLocksInAnyOfItsTimes() {
        let evening = ModeSchedule(days: [2], start: 20 * 60 + 13, end: 21 * 60)
        let mode = mode([ModeSchedule(days: [2], start: 9 * 60, end: 10 * 60), evening])
        #expect(decide(mode, at(9)) == .lock(mode))
        #expect(decide(mode, at(20, 13)) == .lock(mode))
        #expect(decide(mode, at(15)) == .skipQuietly("not a scheduled day"))
        #expect(decide(mode, at(20, 13, day: 16)) == .skipQuietly("not a scheduled day"))
    }

    @Test func unlockingOneTimeDoesNotHoldOffALaterOne() {
        let saturday = 20
        let mode = mode([morning, late])
        store.lastUnlockAt = at(10, day: saturday)
        #expect(decide(mode, at(10, 30, day: saturday)) == .skipQuietly("unlocked during this window"))
        #expect(decide(mode, at(11, 7, day: saturday)) == .lock(mode))
        #expect(decide(mode, at(11, 7)) != .skipQuietly("not a scheduled day"))
    }

    /// A mode saved with one time, or none, reads as it did.
    @Test func oneTimeModesStillRead() throws {
        let one = mode([morning])
        #expect(one.moreSchedules == nil)
        #expect(String(decoding: try JSONEncoder().encode(one), as: UTF8.self).contains("moreSchedules") == false)
        #expect(try JSONDecoder().decode(Mode.self, from: JSONEncoder().encode(one)) == one)
        #expect(mode([]).schedule == nil)
    }

    @Test func theLimitCountsTimesNotModes() {
        let full = mode(Array(repeating: morning, count: ModeActivity.limit))
        #expect(ModeActivity.fits(full, in: []))
        #expect(!ModeActivity.fits(mode([morning]), in: [full]))
    }

    @Test func onboardingTakesACustomTime() {
        var draft = OnboardingDraft()
        draft.usesCustomTime = true
        draft.customStart = 6 * 60 + 20
        draft.customEnd = 8 * 60
        #expect(draft.schedule == ModeSchedule(days: ModeSchedule.weekdays, start: 380, end: 480))
        draft.customEnd = draft.customStart + 5
        #expect(draft.customTimeTooShort)
    }
}
