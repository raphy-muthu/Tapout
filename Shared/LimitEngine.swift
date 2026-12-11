import FamilyControls
import Foundation
import ManagedSettings

/// A tap on the shield's "Use a limit pass": Tapout opens that limit's pass screen when it next comes forward.
struct LimitPassRequest: Codable, Equatable {
    let limitID: UUID
    let at: Date

    /// A request older than this is stale (the owner ignored the notification).
    static let lifetime: TimeInterval = 10 * 60
}

/// Daily limits' rules, shared by the app and the monitor. Everything is read from and written to the App Group
/// store, so whichever process runs sees what the other wrote. The shields go through their own store
/// (`.limits`), so the lock's shields and passes never touch them, and the reverse (decision D8).
struct LimitEngine {
    enum PassError: Error, Equatable {
        case notBlocked, noPassesLeft, alreadyOpen
        case couldNotSchedule(String)
    }

    /// How a save took effect.
    enum SaveResult: Equatable {
        case now
        /// It loosens the limit, so it starts tomorrow (decision D11).
        case tomorrow
    }

    let store: SharedStore
    let shields: any Shielding
    let relock: any RelockScheduling
    let vault: any LimitPassVaulting
    var now: () -> Date = Date.init
    var clock: () -> ClockAnchor? = { nil }
    var calendar: Calendar = .current

    /// The real thing, in the monitor and the shield extensions: the `.limits` shield store, the limit pass relock
    /// and the Keychain. The app builds its own (`LimitEngine.forApp`), with simulator stand-ins.
    static func extensionLive(store: SharedStore = .appGroup()) -> LimitEngine {
        LimitEngine(store: store, shields: ShieldController(name: .limits),
                    relock: RelockScheduler(activity: LimitPlan.relockActivity),
                    vault: KeychainLimitPassVault(), clock: ClockAnchor.current)
    }

    // MARK: Days

    /// Today's counts, after rolling over to a new day if one has started.
    @discardableResult
    func today() -> LimitDay {
        rollIfNeeded()
        return store.limitDay ?? LimitDay(start: calendar.startOfDay(for: now()))
    }

    /// Starts a new day when midnight has passed: keeps yesterday's counts for Insights, applies the edits waiting
    /// for today, lifts the blocks and ends a pass. A clock set back keeps the current day (blocks stay). A clock set
    /// forward doesn't end a block early: while the phone hasn't restarted, a block lasts until its real midnight.
    /// Returns true when a day rolled over.
    @discardableResult
    func rollIfNeeded() -> Bool {
        let date = now()
        let start = calendar.startOfDay(for: date)
        guard let day = store.limitDay else {
            store.limitDay = LimitDay(start: start)
            return false
        }
        guard day.start < start else { return false }
        let anchor = clock()
        let early = day.blocks.values.contains { block in
            guard let real = block.anchor?.elapsed(until: anchor) else { return false }
            return real < block.untilMidnight - 60
        }
        guard !early else { return false }
        archive(day)
        applyChanges(from: start)
        store.limitDay = LimitDay(start: start)
        store.limitPass = nil
        relock.cancel()
        applyShields()
        return true
    }

    private func archive(_ day: LimitDay) {
        let limits = store.dailyLimits
        let records = limits.map { limit in
            LimitDayRecord(day: day.start, limitID: limit.id, usedMinutes: day.used[limit.id] ?? 0,
                           blocked: ([limit.id] + limit.ownLimits.map(\.id)).contains { day.blocks[$0] != nil }, usualMinutes: limit.usualMinutes,
                           saved: day.saved[limit.id] ?? 0, bypassAttempts: day.bypassAttempts[limit.id] ?? 0)
        }
        // A year is plenty for Insights.
        let cutoff = day.start - 366 * 86_400
        store.limitHistory = (store.limitHistory + records).filter { $0.day >= cutoff }
    }

    /// Applies the waiting edits whose day has come.
    private func applyChanges(from start: Date) {
        var limits = store.dailyLimits
        var waiting: [LimitChange] = []
        for change in store.limitChanges {
            guard change.from <= start else {
                waiting.append(change)
                continue
            }
            if let replacement = change.replacement {
                if let index = limits.firstIndex(where: { $0.id == change.limitID }) { limits[index] = replacement }
            } else {
                limits.removeAll { $0.id == change.limitID }
            }
        }
        store.dailyLimits = limits
        store.limitChanges = waiting
    }

    // MARK: Editing

    /// Adds a limit, or saves an edit. A new limit and a stricter edit apply at once; a looser one waits until
    /// tomorrow. A limit whose new minutes are already used today blocks at once.
    @discardableResult
    func save(_ limit: DailyLimit) -> SaveResult {
        today()
        let limit = store.resolved(limit.cleaned)
        var limits = store.dailyLimits
        guard let index = limits.firstIndex(where: { $0.id == limit.id }) else {
            limits.append(limit)
            store.dailyLimits = limits
            return .now
        }
        // A newer edit replaces a waiting one for the same limit.
        store.limitChanges = store.limitChanges.filter { $0.limitID != limit.id }
        if DailyLimit.isStricter(limit, than: store.resolved(limits[index])) {
            limits[index] = limit
            store.dailyLimits = limits
            if let used = store.limitDay?.used[limit.id], used >= limit.limitMinutes { block(limit.id) }
            for app in limit.ownLimits {
                if let used = store.limitDay?.used[app.id], used >= app.minutes, store.limitDay?.blocks[app.id] == nil {
                    block(app.id)
                }
            }
            return .now
        }
        // Name and usual time aren't about strictness, so they show at once.
        limits[index].name = limit.name
        limits[index].usualMinutes = limit.usualMinutes
        store.dailyLimits = limits
        store.limitChanges += [LimitChange(limitID: limit.id, replacement: limit, from: tomorrow())]
        return .tomorrow
    }

    /// Removing a limit loosens it, so it goes tomorrow.
    func remove(_ id: UUID) {
        store.limitChanges = store.limitChanges.filter { $0.limitID != id }
            + [LimitChange(limitID: id, replacement: nil, from: tomorrow())]
    }

    /// The edit waiting for tomorrow, if any.
    func pendingChange(for id: UUID) -> LimitChange? {
        store.limitChanges.last { $0.limitID == id }
    }

    private func tomorrow() -> Date {
        let start = calendar.startOfDay(for: now())
        return calendar.date(byAdding: .day, value: 1, to: start) ?? start + 86_400
    }

    /// Restarts the limits schedule when the limits changed since it was last registered. Returns the log line.
    @discardableResult
    func registerIfChanged(_ scheduler: any LimitScheduling) -> String? {
        let limits = store.dailyLimits
        // The name, usual time and pass length aren't in the schedule, so a change to only those keeps it.
        guard store.registeredLimits.map(Self.scheduleShape) != Self.scheduleShape(limits)
                || (store.registeredLimitPlan != LimitPlan.version && !limits.isEmpty) else {
            if store.registeredLimits != limits { store.registeredLimits = limits }
            return nil
        }
        do {
            if limits.isEmpty { scheduler.stop() } else { try scheduler.register(limits.map(store.resolved)) }
            store.registeredLimits = limits
            store.registeredLimitPlan = LimitPlan.version
            return "limits: schedule set for \(limits.count)"
        } catch {
            return "limits: schedule failed: \(error)"
        }
    }

    /// The limits with only what the schedule's events are built from.
    static func scheduleShape(_ limits: [DailyLimit]) -> [DailyLimit] {
        limits.map { limit in
            var shape = limit
            shape.name = ""
            shape.usualMinutes = 0
            shape.passMinutes = 0
            return shape
        }
    }

    // MARK: Usage

    /// The monitor heard that a limit's shared apps, or one app with its own time (`id` is then the app limit's),
    /// reached `minutes` today. At its limit, it is shielded until midnight. Returns the log line.
    @discardableResult
    func reach(_ id: UUID, minutes: Int) -> String {
        var day = today()
        let limits = store.dailyLimits
        let cap: Int
        let what: String
        if let limit = limits.first(where: { $0.id == id }) {
            cap = limit.limitMinutes
            what = "limit"
        } else if let app = limits.lazy.compactMap({ $0.appLimit(id) }).first {
            cap = app.minutes
            what = "app limit"
        } else {
            return "limit: unknown \(id)"
        }
        day.used[id] = max(day.used[id] ?? 0, minutes)
        store.limitDay = day
        guard minutes >= cap else { return "\(what): \(minutes) min used" }
        if day.blocks[id] == nil { block(id) }
        return "\(what): reached, blocked until midnight"
    }

    /// The words for "5 minutes left", once a day for each limit, when `minutes` of use is that close to the limit.
    /// nil when it isn't, when the apps are already blocked or on a pass, or when it was said already.
    func warning(_ id: UUID, minutes: Int) -> (title: String, body: String)? {
        var day = today()
        let limits = store.dailyLimits
        guard let limit = limits.first(where: { $0.id == id || $0.appLimit(id) != nil }) else { return nil }
        let app = limit.id == id ? nil : limit.appLimit(id)
        let cap = app?.minutes ?? limit.limitMinutes
        guard minutes >= cap - LimitPlan.warningMinutes, minutes < cap, minutes > 0,
              day.blocks[id] == nil, store.limitPass?.limitID != limit.id, day.warned?[id] != cap else { return nil }
        day.warned = (day.warned ?? [:]).merging([id: cap]) { $1 }
        store.limitDay = day
        return ScheduleNotice.limitNear(limit, ownApp: app != nil)
    }

    private func block(_ id: UUID) {
        var day = store.limitDay ?? LimitDay(start: calendar.startOfDay(for: now()))
        let date = now()
        let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date)) ?? date + 86_400
        day.blocks[id] = LimitBlock(at: date, anchor: clock(), untilMidnight: midnight.timeIntervalSince(date))
        store.limitDay = day
        applyShields()
    }

    /// Shields every limit that is blocked today, except one with an open pass. Clears the shields when none is.
    func applyShields() {
        let day = store.limitDay
        let open = store.limitPass?.limitID
        var plan: ShieldPlan?
        func add(_ next: ShieldPlan) { plan = plan.map { $0.merged(with: next) } ?? next }
        for limit in store.dailyLimits where limit.id != open {
            let allowed = store.allowed(for: limit)
            if day?.blocks[limit.id] != nil {
                // Apps with their own time stay open inside a blocked category until their own time is up.
                var exceptions = allowed
                exceptions.applicationTokens.formUnion(limit.ownLimits.map(\.token))
                add(ShieldPlan(blocking: limit.sharedSelection, allowing: exceptions))
            }
            for app in limit.ownLimits where day?.blocks[app.id] != nil {
                add(ShieldPlan(blocking: .only(app.token), allowing: allowed))
            }
        }
        if let plan, !plan.isEmpty { shields.apply(plan) } else { shields.clear() }
    }

    /// What the app and the monitor run when they wake: a new day, a pass that is over, and the shields.
    func sync() {
        if !rollIfNeeded() {
            relockIfDue()
            applyShields()
        }
    }

    // MARK: Passes

    func passesLeft() -> Int {
        LimitPasses.left(uses: allUses(), now: now(), clock: clock(), calendar: calendar)
    }

    private func allUses() -> [LimitPassUse] {
        Array(Set(store.limitPassUses + vault.uses()))
    }

    /// Whether anything is blocked today under the limit (or app limit) with this id: for a limit, its shared apps
    /// or any app with its own time.
    func isBlocked(_ id: UUID) -> Bool {
        guard let blocks = store.limitDay?.blocks else { return false }
        if blocks[id] != nil { return true }
        guard let limit = store.dailyLimits.first(where: { $0.id == id }) else { return false }
        return limit.ownLimits.contains { blocks[$0.id] != nil }
    }

    /// Opens a blocked limit's apps for its pass length. The relock is scheduled first, so a scheduling failure
    /// spends nothing; the Keychain is written before the App Group, as for emergency passes.
    @discardableResult
    func usePass(for id: UUID) throws -> Date {
        today()
        guard let limit = store.dailyLimits.first(where: { $0.id == id }), isBlocked(id) else { throw PassError.notBlocked }
        guard store.limitPass == nil else { throw PassError.alreadyOpen }
        guard passesLeft() > 0 else { throw PassError.noPassesLeft }
        let date = now()
        let duration = TimeInterval(limit.passMinutes * 60)
        let until = date + duration
        do {
            try relock.schedule(relockAt: until, now: date, strategy: store.relockStrategy)
        } catch {
            throw PassError.couldNotSchedule(String(describing: error))
        }
        let anchor = clock()
        let use = LimitPassUse(date: date, anchor: anchor)
        vault.add(use)
        store.limitPassUses = store.limitPassUses + [use]
        store.limitPass = LimitPass(limitID: id, until: until, duration: duration, anchor: anchor)
        store.limitPassRequest = nil
        applyShields()
        return until
    }

    /// Ends an open pass that is over, by the clock or by real elapsed time, and shields again. Returns true when it did.
    @discardableResult
    func relockIfDue(early: TimeInterval = 0) -> Bool {
        guard let pass = store.limitPass else { return false }
        let real = pass.anchor?.elapsed(until: clock())
        guard EmergencyRelock.isDue(relockAt: pass.until, duration: pass.duration, now: now(), early: early,
                                    realElapsed: real) else { return false }
        store.limitPass = nil
        applyShields()
        return true
    }

    /// Real seconds until the open pass is over, or nil when unknown (for moving its wall-clock relock).
    func passRealRemaining() -> TimeInterval? {
        guard let pass = store.limitPass, let real = pass.anchor?.elapsed(until: clock()) else { return nil }
        return max(0, pass.duration - real)
    }

    // MARK: The shield's buttons

    func recordSaved(_ id: UUID) {
        var day = today()
        day.saved[id, default: 0] += 1
        store.limitDay = day
    }

    func recordBypassAttempt(_ id: UUID) {
        var day = today()
        day.bypassAttempts[id, default: 0] += 1
        store.limitDay = day
        store.limitPassRequest = LimitPassRequest(limitID: id, at: now())
    }

    /// The pass the owner asked for from the shield, if it is recent.
    func pendingRequest() -> LimitPassRequest? {
        guard let request = store.limitPassRequest else { return nil }
        let age = now().timeIntervalSince(request.at)
        return age >= 0 && age < LimitPassRequest.lifetime ? request : nil
    }

    // MARK: Which limit shields an app

    /// The blocked limit that covers `application` (or its category), for the shield's text and buttons.
    func blockingLimit(application: ApplicationToken?, category: ActivityCategoryToken?) -> DailyLimit? {
        let day = store.limitDay
        return store.dailyLimits.first { limit in
            guard store.limitPass?.limitID != limit.id else { return false }
            if let application, let own = limit.ownLimits.first(where: { $0.token == application }) {
                return day?.blocks[own.id] != nil
            }
            guard day?.blocks[limit.id] != nil else { return false }
            if let application, limit.selection.applicationTokens.contains(application) { return true }
            if let category, limit.selection.categoryTokens.contains(category) { return true }
            return false
        }
    }

    func blockingLimit(webDomain: WebDomainToken?) -> DailyLimit? {
        let day = store.limitDay
        return store.dailyLimits.first { limit in
            guard day?.blocks[limit.id] != nil, let webDomain else { return false }
            return limit.selection.webDomainTokens.contains(webDomain)
        }
    }
}

extension ShieldPlan {
    /// Both plans' shields together.
    func merged(with other: ShieldPlan) -> ShieldPlan {
        var plan = self
        plan.applications.formUnion(other.applications)
        plan.categories.formUnion(other.categories)
        plan.webDomains.formUnion(other.webDomains)
        plan.allowedApplications.formUnion(other.allowedApplications)
        plan.allowedWebDomains.formUnion(other.allowedWebDomains)
        return plan
    }
}
