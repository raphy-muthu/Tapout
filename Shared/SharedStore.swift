import FamilyControls
import Foundation
import os

/// One line in the Lab log. The monitor extension writes here too, so the Lab can show
/// when DeviceActivity callbacks really fired.
struct LogEntry: Codable, Identifiable, Equatable, Sendable {
    enum Source: String, Codable, Sendable {
        case app, monitor
    }

    var id = UUID()
    let date: Date
    let source: Source
    let message: String
}

/// Lock state shared by the app and its extensions through the App Group container.
/// Every read goes to UserDefaults, so a value the extension wrote is seen on the next read.
final class SharedStore {
    static let appGroupID = "group.com.raphymuthu.tapout"
    /// Five passes total, ever. They never refill.
    static let totalPasses = 5
    static let logLimit = 200

    /// False when the App Group isn't provisioned for this process. `UserDefaults(suiteName:)` then
    /// hands back a private store, so the app and the extension would silently stop sharing state.
    static var isAppGroupAvailable: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) != nil
    }

    static func appGroup() -> SharedStore {
        guard let defaults = UserDefaults(suiteName: appGroupID) else {
            preconditionFailure("App Group \(appGroupID) is missing from the entitlements")
        }
        if !isAppGroupAvailable {
            logger.error("App Group \(appGroupID, privacy: .public) has no container; app and extension will not share state")
        }
        return SharedStore(defaults: defaults)
    }

    private static let logger = Logger(subsystem: "com.raphymuthu.tapout", category: "store")

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    /// A damaged value reads as locked: shields stay on, and a tag (or a pass) still opens it.
    var session: LockSession {
        get { read(.session, absent: .unlocked, corrupt: .locked(since: Date())) }
        set { write(newValue, .session) }
    }

    var pairedTags: [PairedTag] {
        get { read(.pairedTags, absent: [], corrupt: []) }
        set { write(newValue, .pairedTags) }
    }

    var passesLeft: Int {
        get { read(.passesLeft, absent: Self.totalPasses, corrupt: 0) }
        set { write(newValue, .passesLeft) }
    }

    var relockStrategy: RelockStrategy {
        get { read(.relockStrategy, absent: .warning, corrupt: .warning) }
        set { write(newValue, .relockStrategy) }
    }

    /// Whether a modes value is stored at all, readable or not. A damaged one must not be replaced by a starter.
    var hasStoredModes: Bool { defaults.data(forKey: Key.modes.rawValue) != nil }

    /// Every mode the owner has made. `AppModel` keeps at least one.
    var modes: [Mode] {
        get { read(.modes, absent: [], corrupt: []) }
        set { write(newValue, .modes) }
    }

    var activeModeID: UUID? {
        get { read(.activeModeID, absent: nil, corrupt: nil) }
        set { write(newValue, .activeModeID) }
    }

    /// The active mode's name, for the widgets and Live Activity: they can't decode a mode's app selection
    /// (no Family Controls entitlement), so they read this instead of `modes`.
    var activeModeName: String? {
        get { read(.activeModeName, absent: nil, corrupt: nil) }
        set { write(newValue, .activeModeName) }
    }

    /// The place Places shows first.
    var defaultPlace: TagUID? {
        get { read(.defaultPlace, absent: nil, corrupt: nil) }
        set { write(newValue, .defaultPlace) }
    }

    var lockHistory: [LockRecord] {
        get { read(.lockHistory, absent: [], corrupt: []) }
        set { write(newValue, .lockHistory) }
    }

    /// Apps that stay open in every mode.
    var alwaysAllowed: FamilyActivitySelection {
        get { read(.alwaysAllowed, absent: FamilyActivitySelection(), corrupt: FamilyActivitySelection()) }
        set { write(newValue, .alwaysAllowed) }
    }

    /// What the running lock is for, if the owner said. Cleared on unlock.
    var currentIntention: String? {
        get { read(.currentIntention, absent: nil, corrupt: nil) }
        set { write(newValue, .currentIntention) }
    }

    var interests: [Interest] {
        get { read(.interests, absent: [], corrupt: []) }
        set { write(newValue, .interests) }
    }

    /// Milestones already shown, by raw value, so each shows once.
    var seenMilestones: [String] {
        get { read(.seenMilestones, absent: [], corrupt: []) }
        set { write(newValue, .seenMilestones) }
    }

    /// When the owner last unlocked. A schedule doesn't relock a window the owner unlocked in.
    var lastUnlockAt: Date? {
        get { read(.lastUnlockAt, absent: nil, corrupt: nil) }
        set { write(newValue, .lastUnlockAt) }
    }

    /// When each mode's schedule was last saved, by mode id. A window the schedule was saved in doesn't lock.
    var scheduleSavedAt: [String: Date] {
        get { read(.scheduleSavedAt, absent: [:], corrupt: [:]) }
        set { write(newValue, .scheduleSavedAt) }
    }

    /// The schedule each mode activity was last started with, by activity name, so a launch only
    /// restarts activities that changed or stopped (a restart could re-fire a window's start).
    var registeredSchedules: [String: ModeSchedule] {
        get { read(.registeredSchedules, absent: [:], corrupt: [:]) }
        set { write(newValue, .registeredSchedules) }
    }

    /// Whether the app last found Screen Time access approved; nil until it has checked. The monitor
    /// falls back to this when its own view of the authorization is undetermined.
    var screenTimeApproved: Bool? {
        get { read(.screenTimeApproved, absent: nil, corrupt: nil) }
        set { write(newValue, .screenTimeApproved) }
    }

    /// The running timer lock. Absent or damaged reads as no timer: a damaged value must never keep a
    /// lock timed forever, and a lost timer leaves an ordinary lock, which a tag still opens.
    var timerLock: TimerLock? {
        get { read(.timerLock, absent: nil, corrupt: nil) }
        set { write(newValue, .timerLock) }
    }

    /// A timer that ended, until the app closes its record. The monitor may finish a timer while the app is closed.
    var finishedTimer: TimerLock? {
        get { read(.finishedTimer, absent: nil, corrupt: nil) }
        set { write(newValue, .finishedTimer) }
    }

    /// The name of the mode whose scheduled lock took over when `finishedTimer` ended (written just before it),
    /// or nil when the timer opened the apps.
    var finishedTimerHandover: String? {
        get { read(.finishedTimerHandover, absent: nil, corrupt: nil) }
        set { write(newValue, .finishedTimerHandover) }
    }

    /// The start of the last timer the app ended or closed (a tag unlock, or closing its record after the end).
    /// A `finishedTimer` that started at or before it is a late write of a timer already handled, so it is ignored.
    var lastClosedTimerStart: Date? {
        get { read(.lastClosedTimerStart, absent: nil, corrupt: nil) }
        set { write(newValue, .lastClosedTimerStart) }
    }

    /// The monotonic clock when the open emergency pass was used, so the pass ends on real time (`ClockAnchor`).
    var passAnchor: ClockAnchor? {
        get { read(.passAnchor, absent: nil, corrupt: nil) }
        set { write(newValue, .passAnchor) }
    }

    // MARK: Daily limits

    var dailyLimits: [DailyLimit] {
        get { read(.dailyLimits, absent: [], corrupt: []) }
        set { write(newValue, .dailyLimits) }
    }

    /// Edits that loosen a limit, waiting for their day.
    var limitChanges: [LimitChange] {
        get { read(.limitChanges, absent: [], corrupt: []) }
        set { write(newValue, .limitChanges) }
    }

    var limitDay: LimitDay? {
        get { read(.limitDay, absent: nil, corrupt: nil) }
        set { write(newValue, .limitDay) }
    }

    var limitHistory: [LimitDayRecord] {
        get { read(.limitHistory, absent: [], corrupt: []) }
        set { write(newValue, .limitHistory) }
    }

    var limitPass: LimitPass? {
        get { read(.limitPass, absent: nil, corrupt: nil) }
        set { write(newValue, .limitPass) }
    }

    /// Limit passes spent. Damaged reads as a full week spent, so damage never refills passes.
    var limitPassUses: [LimitPassUse] {
        get {
            let full = (0..<LimitPasses.perWeek).map { LimitPassUse(date: Date() - Double($0), anchor: nil) }
            return read(.limitPassUses, absent: [], corrupt: full)
        }
        set { write(newValue, .limitPassUses) }
    }

    /// The limit whose "Use a limit pass" button was tapped on the shield, and when; Tapout opens its pass screen.
    var limitPassRequest: LimitPassRequest? {
        get { read(.limitPassRequest, absent: nil, corrupt: nil) }
        set { write(newValue, .limitPassRequest) }
    }

    /// The limits the schedule was last registered with, so it is only restarted when they change.
    var registeredLimits: [DailyLimit]? {
        get { read(.registeredLimits, absent: nil, corrupt: nil) }
        set { write(newValue, .registeredLimits) }
    }

    /// `LimitPlan.version` when the schedule was last registered.
    var registeredLimitPlan: Int {
        get { read(.registeredLimitPlan, absent: 1, corrupt: 1) }
        set { write(newValue, .registeredLimitPlan) }
    }

    // MARK: Video Check

    var videoCheck: VideoCheckSettings {
        get { read(.videoCheck, absent: VideoCheckSettings(), corrupt: VideoCheckSettings()) }
        set { write(newValue, .videoCheck) }
    }

    /// Apps the owner said yes to, by app.
    var videoCheckFree: [String: VideoCheckFree] {
        get { read(.videoCheckFree, absent: [:], corrupt: [:]) }
        set { write(newValue, .videoCheckFree) }
    }

    var videoCheckEvents: [VideoCheckEvent] {
        get { read(.videoCheckEvents, absent: [], corrupt: []) }
        set { write(newValue, .videoCheckEvents) }
    }

    /// When each app's Shortcuts automation last ran, so setup can show which ones work.
    var videoCheckSeen: [String: Date] {
        get { read(.videoCheckSeen, absent: [:], corrupt: [:]) }
        set { write(newValue, .videoCheckSeen) }
    }

    var log: [LogEntry] {
        #if DEBUG
        read(.log, absent: [], corrupt: [])
        #else
        []
        #endif
    }

    /// The Lab's log. Debug builds only: a Release build keeps no record of what the owner did, and removes
    /// one an earlier build left.
    func appendLog(_ message: String, source: LogEntry.Source, at date: Date = .now) {
        #if DEBUG
        var entries = log
        entries.append(LogEntry(date: date, source: source, message: message))
        write(Array(entries.suffix(Self.logLimit)), .log)
        #else
        clearLog()
        #endif
    }

    func clearLog() {
        defaults.removeObject(forKey: Key.log.rawValue)
    }

    private enum Key: String {
        case session, pairedTags, passesLeft, relockStrategy, log
        case modes, activeModeID, activeModeName, defaultPlace, lockHistory, alwaysAllowed
        case currentIntention, interests, seenMilestones
        case lastUnlockAt, scheduleSavedAt, registeredSchedules, screenTimeApproved
        case timerLock, finishedTimer, finishedTimerHandover, lastClosedTimerStart, passAnchor
        case dailyLimits, limitChanges, limitDay, limitHistory, limitPass, limitPassUses, limitPassRequest
        case registeredLimits, registeredLimitPlan
        case videoCheck, videoCheckFree, videoCheckEvents, videoCheckSeen
    }

    /// `absent` when nothing was ever stored. `corrupt` when data is there but won't decode;
    /// pick the safe side for each value, so damage never refills passes or drops a lock.
    /// Unreadable data is copied to "<key>.unreadable" (first copy kept) so a later write can't lose it for good.
    private func read<Value: Decodable>(_ key: Key, absent: Value, corrupt: Value) -> Value {
        guard let data = defaults.data(forKey: key.rawValue) else { return absent }
        do {
            return try decoder.decode(Value.self, from: data)
        } catch {
            Self.logger.error("Unreadable \(key.rawValue, privacy: .public): \(error)")
            let backupKey = "\(key.rawValue).unreadable"
            if defaults.data(forKey: backupKey) == nil { defaults.set(data, forKey: backupKey) }
            return corrupt
        }
    }

    /// A failed encode leaves the stored value as it was.
    private func write<Value: Encodable>(_ value: Value, _ key: Key) {
        do {
            defaults.set(try encoder.encode(value), forKey: key.rawValue)
        } catch {
            Self.logger.error("Could not save \(key.rawValue, privacy: .public): \(error)")
        }
    }
}
