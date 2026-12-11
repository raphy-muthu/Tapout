import FamilyControls
import Foundation
import Testing
@testable import Tapout

/// Phase 15: daily limits. Screen Time tokens can't be made in tests, so shields are checked by calls, not contents.
struct DailyLimitRuleTests {
    @Test func valuesSnapToStepsInsideTheirRanges() {
        let limit = DailyLimit(name: "Social", limitMinutes: 17, usualMinutes: 1, passMinutes: 7).cleaned
        #expect(limit.limitMinutes == 15)
        #expect(limit.usualMinutes == 5)
        #expect(limit.passMinutes == 10)
        #expect(DailyLimit(name: "x", limitMinutes: 999).cleaned.limitMinutes == 240)
    }

    @Test func lessTimeOrAShorterPassIsStricter() {
        let old = DailyLimit(name: "Social", limitMinutes: 30, passMinutes: 10)
        var tighter = old
        tighter.limitMinutes = 15
        tighter.passMinutes = 5
        #expect(DailyLimit.isStricter(tighter, than: old))
        var looser = old
        looser.limitMinutes = 45
        #expect(!DailyLimit.isStricter(looser, than: old))
        var longerPass = old
        longerPass.passMinutes = 15
        #expect(!DailyLimit.isStricter(longerPass, than: old))
        var renamed = old
        renamed.name = "Feeds"
        #expect(DailyLimit.isStricter(renamed, than: old))
    }

    @Test func usageIsReportedEveryFiveMinutesThenEveryFifteen() {
        #expect(LimitPlan.steps(for: 15) == [5, 10, 15])
        #expect(LimitPlan.steps(for: 12) == [5, 7, 10, 12])
        #expect(LimitPlan.steps(for: 90) == [5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 75, 85, 90])
        #expect(LimitPlan.steps(for: 100).last == 100)
    }

    @Test func eventNamesCarryTheLimitAndMinutes() throws {
        let id = UUID()
        let parsed = try #require(LimitPlan.parse(LimitPlan.eventName(limitID: id, minutes: 25)))
        #expect(parsed.limitID == id)
        #expect(parsed.minutes == 25)
        #expect(LimitPlan.parse(RelockPlan.usageEvent) == nil)
    }

    @Test func modesLeaveRoomForLimits() {
        #expect(ModeActivity.limit == 16)
    }
}

@MainActor
struct LimitEngineTests {
    private final class Clocks {
        var now: Date
        var real: TimeInterval = 0
        var boot = "boot-a"
        init(_ now: Date) { self.now = now }
        var anchor: ClockAnchor { ClockAnchor(boot: boot, seconds: 1_000 + real) }
        func advance(_ seconds: TimeInterval) {
            now += seconds
            real += seconds
        }
    }

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }()

    /// Wednesday 2026-12-09, 14:00.
    private static func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    private let clocks = Clocks(LimitEngineTests.date(9, 14))
    private let store = SharedStore.makeTest()
    private let shields = FakeShields()
    private let relock = FakeRelock()
    private let vault = MemoryLimitPassVault()

    private func engine() -> LimitEngine {
        LimitEngine(store: store, shields: shields, relock: relock, vault: vault,
                    now: { [clocks] in clocks.now }, clock: { [clocks] in clocks.anchor }, calendar: Self.calendar)
    }

    private func savedLimit(minutes: Int = 15, usual: Int = 45) -> DailyLimit {
        let limit = DailyLimit(name: "Social", limitMinutes: minutes, usualMinutes: usual, passMinutes: 10)
        engine().save(limit)
        return limit
    }

    // MARK: Blocking

    @Test func usageBelowTheLimitIsCountedWithoutBlocking() {
        let limit = savedLimit()
        let engine = engine()
        #expect(engine.reach(limit.id, minutes: 10) == "limit: 10 min used")
        #expect(store.limitDay?.used[limit.id] == 10)
        #expect(!engine.isBlocked(limit.id))
    }

    @Test func reachingTheLimitBlocksUntilMidnight() throws {
        let limit = savedLimit()
        let engine = engine()
        engine.reach(limit.id, minutes: 15)
        let block = try #require(store.limitDay?.blocks[limit.id])
        #expect(engine.isBlocked(limit.id))
        #expect(block.untilMidnight == 10 * 3600)
        #expect(block.anchor != nil)
    }

    @Test func aLaterSmallerStepNeverLowersTheCount() {
        let limit = savedLimit()
        let engine = engine()
        engine.reach(limit.id, minutes: 10)
        engine.reach(limit.id, minutes: 5)
        #expect(store.limitDay?.used[limit.id] == 10)
    }

    // MARK: Editing

    @Test func aStricterEditAppliesAtOnceAndBlocksIfAlreadyUsed() {
        var limit = savedLimit(minutes: 30)
        let engine = engine()
        engine.reach(limit.id, minutes: 20)
        limit.limitMinutes = 15
        #expect(engine.save(limit) == .now)
        #expect(store.dailyLimits.first?.limitMinutes == 15)
        #expect(engine.isBlocked(limit.id))
    }

    @Test func aLooserEditWaitsForTomorrow() {
        var limit = savedLimit(minutes: 15)
        let engine = engine()
        limit.limitMinutes = 60
        limit.name = "Feeds"
        #expect(engine.save(limit) == .tomorrow)
        #expect(store.dailyLimits.first?.limitMinutes == 15)
        #expect(store.dailyLimits.first?.name == "Feeds")
        #expect(engine.pendingChange(for: limit.id)?.from == Self.date(10, 0))
        clocks.advance(10 * 3600 + 60)
        engine.today()
        #expect(store.dailyLimits.first?.limitMinutes == 60)
        #expect(store.limitChanges.isEmpty)
    }

    @Test func removingALimitWaitsForTomorrow() {
        let limit = savedLimit()
        let engine = engine()
        engine.remove(limit.id)
        #expect(store.dailyLimits.count == 1)
        clocks.advance(10 * 3600 + 60)
        engine.today()
        #expect(store.dailyLimits.isEmpty)
    }

    // MARK: Days

    @Test func midnightKeepsYesterdayAndLiftsTheBlock() throws {
        let limit = savedLimit(minutes: 15, usual: 45)
        let engine = engine()
        engine.reach(limit.id, minutes: 15)
        engine.recordSaved(limit.id)
        clocks.advance(10 * 3600 + 60)
        #expect(engine.rollIfNeeded())
        #expect(!engine.isBlocked(limit.id))
        let record = try #require(store.limitHistory.first)
        #expect(record.blocked)
        #expect(record.saved == 1)
        #expect(record.timeSaved == 30 * 60)
        #expect(shields.cleared > 0)
    }

    @Test func aClockSetForwardDoesNotEndTheDayEarly() {
        let limit = savedLimit()
        let engine = engine()
        engine.reach(limit.id, minutes: 15)
        // Five real minutes later, the clock says tomorrow.
        clocks.real += 300
        clocks.now = Self.date(10, 0, 5)
        #expect(!engine.rollIfNeeded())
        #expect(engine.isBlocked(limit.id))
        // After a restart only the clock is left.
        clocks.boot = "boot-b"
        #expect(engine.rollIfNeeded())
    }

    @Test func aClockSetBackKeepsTheDay() {
        let limit = savedLimit()
        let engine = engine()
        engine.reach(limit.id, minutes: 15)
        clocks.now = Self.date(8, 14)
        #expect(!engine.rollIfNeeded())
        #expect(engine.isBlocked(limit.id))
    }

    // MARK: Passes

    @Test func aPassOpensABlockedLimitForItsLengthThenBlocksAgain() throws {
        let limit = savedLimit()
        let engine = engine()
        #expect(throws: LimitEngine.PassError.notBlocked) { try engine.usePass(for: limit.id) }
        engine.reach(limit.id, minutes: 15)
        let until = try engine.usePass(for: limit.id)
        #expect(until == clocks.now + 600)
        #expect(relock.scheduled.last?.relockAt == until)
        #expect(engine.passesLeft() == 2)
        #expect(vault.uses().count == 1)
        #expect(engine.blockingLimit(application: nil, category: nil) == nil)
        #expect(throws: LimitEngine.PassError.alreadyOpen) { try engine.usePass(for: limit.id) }
        clocks.advance(599)
        #expect(!engine.relockIfDue())
        clocks.advance(1)
        #expect(engine.relockIfDue())
        #expect(store.limitPass == nil)
        #expect(engine.isBlocked(limit.id))
    }

    @Test func aPassEndsOnRealTimeWhenTheClockIsMovedBack() throws {
        let limit = savedLimit()
        let engine = engine()
        engine.reach(limit.id, minutes: 15)
        try engine.usePass(for: limit.id)
        clocks.real += 600
        clocks.now += 300
        #expect(engine.relockIfDue())
    }

    @Test func aFailedRelockSpendsNothing() {
        let limit = savedLimit()
        let engine = engine()
        engine.reach(limit.id, minutes: 15)
        relock.failure = FakeError()
        #expect(throws: (any Error).self) { try engine.usePass(for: limit.id) }
        #expect(engine.passesLeft() == 3)
        #expect(store.limitPass == nil)
    }

    @Test func threePassesAWeekRefillOnMonday() throws {
        let limit = savedLimit()
        for _ in 0..<3 {
            engine().reach(limit.id, minutes: 15)
            try engine().usePass(for: limit.id)
            clocks.advance(601)
            engine().relockIfDue()
        }
        #expect(engine().passesLeft() == 0)
        #expect(throws: LimitEngine.PassError.noPassesLeft) { try engine().usePass(for: limit.id) }
        // Monday 2026-12-14, five days of real time later.
        clocks.now = Self.date(14, 9)
        clocks.real += 5 * 86_400
        #expect(engine().passesLeft() == 3)
    }

    @Test func movingTheClockToMondayDoesNotRefillPasses() throws {
        let limit = savedLimit()
        engine().reach(limit.id, minutes: 15)
        try engine().usePass(for: limit.id)
        clocks.now = Self.date(14, 9)
        clocks.real += 60
        #expect(engine().passesLeft() == 2)
    }

    @Test func passesSpentBeforeAReinstallStaySpent() {
        let use = LimitPassUse(date: clocks.now - 60, anchor: nil)
        vault.add(use)
        #expect(engine().passesLeft() == 2)
    }

    @Test func damagedPassRecordsReadAsAWeekSpent() {
        let suite = "tapout.tests.\(UUID().uuidString)"
        let store = SharedStore.makeTest(suite: suite)
        UserDefaults(suiteName: suite)!.set(Data("not json".utf8), forKey: "limitPassUses")
        #expect(LimitPasses.left(uses: store.limitPassUses, now: .now, clock: nil, calendar: .current) == 0)
    }

    // MARK: The shield's buttons and Insights

    @Test func aBypassAttemptLeavesARequestThatExpires() throws {
        let limit = savedLimit()
        let engine = engine()
        engine.recordBypassAttempt(limit.id)
        #expect(store.limitDay?.bypassAttempts[limit.id] == 1)
        #expect(try #require(engine.pendingRequest()).limitID == limit.id)
        clocks.advance(LimitPassRequest.lifetime + 1)
        #expect(engine.pendingRequest() == nil)
    }

    @Test func theWeekAddsKeptDaysAndToday() throws {
        let limit = savedLimit(minutes: 15, usual: 45)
        let engine = engine()
        engine.reach(limit.id, minutes: 15)
        engine.recordSaved(limit.id)
        engine.recordBypassAttempt(limit.id)
        try engine.usePass(for: limit.id)
        clocks.advance(10 * 3600 + 60) // Thursday
        engine.today()
        engine.reach(limit.id, minutes: 15)
        let stats = LimitStats.week(history: store.limitHistory, today: store.limitDay, limits: store.dailyLimits,
                                    uses: store.limitPassUses, now: clocks.now, calendar: Self.calendar)
        #expect(stats.timeSaved == 2 * 30 * 60)
        #expect(stats.saved == 1)
        #expect(stats.bypassAttempts == 1)
        #expect(stats.passesUsed == 1)
    }

    @Test func timeSavedIsNeverNegative() {
        let record = LimitDayRecord(day: .now, limitID: UUID(), usedMinutes: 60, blocked: true, usualMinutes: 30,
                                    saved: 0, bypassAttempts: 0)
        #expect(record.timeSaved == 0)
    }

    /// A schedule is registered only when the limits change.
    @Test func theScheduleRestartsOnlyOnChanges() {
        let scheduler = NoLimitScheduling()
        _ = savedLimit()
        let engine = engine()
        #expect(engine.registerIfChanged(scheduler) != nil)
        #expect(engine.registerIfChanged(scheduler) == nil)
        #expect(scheduler.registered.count == 1)
    }

    /// A new name, usual time or pass length isn't in the schedule, so it doesn't restart it; new minutes do.
    @Test func aRenameKeepsTheSchedule() {
        let scheduler = NoLimitScheduling()
        var limit = savedLimit()
        let engine = engine()
        engine.registerIfChanged(scheduler)
        limit.name = "Renamed"
        limit.usualMinutes += DailyLimit.step
        engine.save(limit)
        #expect(engine.registerIfChanged(scheduler) == nil)
        #expect(engine.store.registeredLimits?.first?.name == "Renamed")
        limit.limitMinutes = max(DailyLimit.limitRange.lowerBound, limit.limitMinutes - DailyLimit.step)
        engine.save(limit)
        #expect(engine.registerIfChanged(scheduler) != nil)
        #expect(scheduler.registered.count == 2)
    }

    /// Decision D8: the lock's emergency pass doesn't touch daily limits.
    @Test func anEmergencyPassLeavesLimitBlocksAlone() throws {
        let limit = savedLimit()
        engine().reach(limit.id, minutes: 15)
        let lock = LockEngine(store: store, shields: FakeShields(), relock: FakeRelock())
        #expect(lock.lock())
        try lock.useEmergencyPass()
        #expect(engine().isBlocked(limit.id))
        #expect(store.limitPass == nil)
    }
}
