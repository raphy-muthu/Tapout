import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings
import Testing
@testable import Tapout

/// A custom daily time for single apps inside a daily limit. Tokens are decoded from made-up data: opaque, but
/// enough to tell apps apart.
private func token(_ byte: UInt8) -> ApplicationToken {
    let json = #"{"data":"\#(Data([byte, byte, byte, byte]).base64EncodedString())"}"#
    return try! JSONDecoder().decode(ApplicationToken.self, from: Data(json.utf8))
}

private func selection(_ tokens: ApplicationToken...) -> FamilyActivitySelection {
    var selection = FamilyActivitySelection()
    selection.applicationTokens = Set(tokens)
    return selection
}

struct AppLimitRuleTests {
    private let insta = token(1), tiktok = token(2), reddit = token(3)

    @Test func appsWithTheirOwnTimeLeaveTheSharedPool() {
        let limit = DailyLimit(name: "Social", selection: selection(insta, tiktok, reddit),
                               appLimits: [AppLimit(token: insta, minutes: 20)])
        #expect(limit.sharedSelection.applicationTokens == [tiktok, reddit])
        #expect(limit.ownLimits.map(\.token) == [insta])
    }

    @Test func cleaningDropsAppsNoLongerChosenAndSnapsTheirMinutes() {
        let gone = AppLimit(token: reddit, minutes: 30)
        let kept = AppLimit(token: insta, minutes: 17)
        let limit = DailyLimit(name: "Social", selection: selection(insta, tiktok),
                               appLimits: [kept, gone, AppLimit(token: insta, minutes: 40)]).cleaned
        #expect(limit.appLimits == [AppLimit(id: kept.id, token: insta, minutes: 15)])
        #expect(DailyLimit(name: "x", selection: selection(insta), appLimits: []).cleaned.appLimits == nil)
    }

    @Test func lessOwnTimeIsStricterButAnyOtherChangeWaits() {
        let own = AppLimit(token: insta, minutes: 20)
        let old = DailyLimit(name: "Social", selection: selection(insta, tiktok), appLimits: [own])
        var less = old
        less.appLimits = [AppLimit(id: own.id, token: insta, minutes: 10)]
        #expect(DailyLimit.isStricter(less, than: old))
        var more = old
        more.appLimits = [AppLimit(id: own.id, token: insta, minutes: 30)]
        #expect(!DailyLimit.isStricter(more, than: old))
        var added = old
        added.appLimits = [own, AppLimit(token: tiktok, minutes: 5)]
        #expect(!DailyLimit.isStricter(added, than: old))
        var shared = old
        shared.appLimits = nil
        #expect(!DailyLimit.isStricter(shared, than: old))
    }

    @Test func eachAppWithItsOwnTimeGetsItsOwnEvents() {
        let own = AppLimit(token: insta, minutes: 10)
        let limit = DailyLimit(name: "Social", selection: selection(insta, tiktok), limitMinutes: 15,
                               allowed: FamilyActivitySelection(), appLimits: [own])
        let events = LimitPlan.events(for: [limit])
        let ids: [(limitID: UUID, minutes: Int)] = events.keys.compactMap { LimitPlan.parse($0) }
        let shared: [Int] = ids.filter { $0.limitID == limit.id }.map(\.minutes).sorted()
        let app: [Int] = ids.filter { $0.limitID == own.id }.map(\.minutes).sorted()
        #expect(shared == [5, 10, 15])
        #expect(app == [5, 10])
        let appEvent = events[LimitPlan.eventName(limitID: own.id, minutes: 10)]
        #expect(appEvent?.applications == [insta])
        #expect(events[LimitPlan.eventName(limitID: limit.id, minutes: 15)]?.applications == [tiktok])
    }

    @Test func anAppWithAllTheTimeLeavesNoSharedEvents() {
        let limit = DailyLimit(name: "Social", selection: selection(insta), allowed: FamilyActivitySelection(),
                               appLimits: [AppLimit(token: insta, minutes: 10)])
        #expect(LimitPlan.events(for: [limit]).keys.allSatisfy { LimitPlan.parse($0)?.limitID != limit.id })
    }
}

@MainActor
struct AppLimitEngineTests {
    private let insta = token(1), tiktok = token(2)
    private let store = SharedStore.makeTest()
    private let shields = FakeShields()

    private func engine() -> LimitEngine {
        LimitEngine(store: store, shields: shields, relock: FakeRelock(), vault: MemoryLimitPassVault())
    }

    private func saved() -> (DailyLimit, AppLimit) {
        let own = AppLimit(token: insta, minutes: 10)
        let limit = DailyLimit(name: "Social", selection: selection(insta, tiktok), limitMinutes: 30, appLimits: [own])
        engine().save(limit)
        return (limit, own)
    }

    @Test func anAppReachingItsOwnTimeBlocksOnlyThatApp() throws {
        let (limit, own) = saved()
        let engine = engine()
        #expect(engine.reach(own.id, minutes: 5) == "app limit: 5 min used")
        #expect(engine.reach(own.id, minutes: 10) == "app limit: reached, blocked until midnight")
        #expect(store.limitDay?.blocks[own.id] != nil)
        #expect(store.limitDay?.blocks[limit.id] == nil)
        #expect(engine.isBlocked(limit.id))
        let plan = try #require(shields.plans.last)
        #expect(plan.applications == [insta])
    }

    @Test func theShieldNamesTheLimitOnlyForTheBlockedApp() {
        let (limit, own) = saved()
        let engine = engine()
        engine.reach(limit.id, minutes: 30)
        // The shared pool is blocked; Instagram has its own time left.
        #expect(engine.blockingLimit(application: tiktok, category: nil)?.id == limit.id)
        #expect(engine.blockingLimit(application: insta, category: nil) == nil)
        engine.reach(own.id, minutes: 10)
        #expect(engine.blockingLimit(application: insta, category: nil)?.id == limit.id)
    }

    @Test func aSharedBlockLeavesAppsWithTheirOwnTimeOpen() throws {
        let (limit, _) = saved()
        engine().reach(limit.id, minutes: 30)
        let plan = try #require(shields.plans.last)
        #expect(plan.applications == [tiktok])
        #expect(plan.allowedApplications.contains(insta))
    }

    @Test func aPassOpensAnAppBlockedOnItsOwn() throws {
        let (limit, own) = saved()
        let engine = engine()
        engine.reach(own.id, minutes: 10)
        try engine.usePass(for: limit.id)
        #expect(shields.cleared > 0)
    }

    @Test func aStricterEditBlocksAnAppAlreadyOverItsNewTime() {
        let (limit, own) = saved()
        let engine = engine()
        engine.reach(own.id, minutes: 5)
        var tighter = limit
        tighter.appLimits = [AppLimit(id: own.id, token: insta, minutes: 5)]
        #expect(engine.save(tighter) == .now)
        #expect(store.limitDay?.blocks[own.id] != nil)
    }
}
