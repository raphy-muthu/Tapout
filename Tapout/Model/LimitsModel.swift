import Foundation
import Observation

/// Daily limits for the screens: the limits, today's use, passes and this week's numbers. Every change goes
/// through `LimitEngine` (shared with the monitor) and ends in `reload()`.
@MainActor
@Observable
final class LimitsModel {
    private(set) var limits: [DailyLimit] = []
    private(set) var today: LimitDay?
    private(set) var passesLeft = LimitPasses.perWeek
    private(set) var openPass: LimitPass?
    private(set) var stats = LimitStats()
    private(set) var changes: [LimitChange] = []

    @ObservationIgnored let engine: LimitEngine
    @ObservationIgnored private let scheduler: any LimitScheduling

    init(engine: LimitEngine, scheduler: any LimitScheduling) {
        self.engine = engine
        self.scheduler = scheduler
        reload()
    }

    static func live(store: SharedStore = .appGroup()) -> LimitsModel {
        #if targetEnvironment(simulator)
        LimitsModel(engine: .forApp(store: store), scheduler: NoLimitScheduling())
        #else
        LimitsModel(engine: .forApp(store: store), scheduler: LimitScheduler())
        #endif
    }

    /// Previews and tests: a throwaway store, no shields, no schedule.
    static func preview() -> LimitsModel {
        let store = SharedStore(defaults: UserDefaults(suiteName: "tapout.preview.limits.\(UUID().uuidString)")!)
        return LimitsModel(engine: LimitEngine(store: store, shields: NoShields(), relock: NoRelock(),
                                               vault: MemoryLimitPassVault()),
                           scheduler: NoLimitScheduling())
    }

    func reload() {
        let store = engine.store
        limits = store.dailyLimits
        today = store.limitDay
        passesLeft = engine.passesLeft()
        openPass = store.limitPass
        changes = store.limitChanges
        stats = LimitStats.week(history: store.limitHistory, today: store.limitDay, limits: store.dailyLimits,
                                uses: store.limitPassUses, now: engine.now(), calendar: engine.calendar)
    }

    /// On launch and every return to the foreground: a new day, an ended pass, the shields, and the schedule.
    func sync() {
        engine.sync()
        if let line = engine.registerIfChanged(scheduler) { engine.store.appendLog(line, source: .app) }
        reload()
    }

    @discardableResult
    func save(_ limit: DailyLimit) -> LimitEngine.SaveResult {
        let result = engine.save(limit)
        sync()
        return result
    }

    func remove(_ id: UUID) {
        engine.remove(id)
        reload()
    }

    func usedMinutes(_ id: UUID) -> Int { today?.used[id] ?? 0 }
    /// Whether the shared apps (for a limit's id) or one app with its own time (for an app limit's id) are blocked.
    func blockedOnItsOwn(_ id: UUID) -> Bool { today?.blocks[id] != nil }

    /// Whether anything in the limit is blocked: its shared apps or any app with its own time. A pass opens it all.
    func isBlocked(_ id: UUID) -> Bool {
        if blockedOnItsOwn(id) { return true }
        return limits.first { $0.id == id }?.ownLimits.contains { blockedOnItsOwn($0.id) } ?? false
    }
    func pendingChange(_ id: UUID) -> LimitChange? { changes.last { $0.limitID == id } }

    /// Spends a limit pass for `id`. Returns whether one was spent.
    func usePass(for id: UUID) -> Bool {
        defer { reload() }
        do {
            try engine.usePass(for: id)
            return true
        } catch {
            engine.store.appendLog("Limit pass not used: \(error)", source: .app)
            return false
        }
    }

    /// The limit whose pass the owner asked for from the shield in the last few minutes, if still blocked.
    func requestedPass() -> DailyLimit? {
        guard let request = engine.pendingRequest() else { return nil }
        engine.store.limitPassRequest = nil
        return limits.first { $0.id == request.limitID && isBlocked($0.id) && openPass == nil }
    }

    /// Called every second while Tapout is open: ends a pass that is over.
    func tick() {
        if engine.relockIfDue() { reload() }
    }
}
