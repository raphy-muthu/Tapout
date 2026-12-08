import Foundation

/// The apps Video Check knows how to reopen. Shortcuts tells Tapout which one the owner opened; Screen Time's
/// tokens can't, since they hide the app's name.
enum VideoCheckApp: String, Codable, CaseIterable, Identifiable, Sendable {
    case instagram, tiktok, snapchat, youtube, x, reddit, facebook, other

    var id: String { rawValue }

    var name: String {
        switch self {
        case .instagram: "Instagram"
        case .tiktok: "TikTok"
        case .snapchat: "Snapchat"
        case .youtube: "YouTube"
        case .x: "X"
        case .reddit: "Reddit"
        case .facebook: "Facebook"
        case .other: "Other app"
        }
    }

    /// The link that opens the app, or nil when Tapout can't open it ("Other").
    var url: URL? {
        switch self {
        case .instagram: URL(string: "instagram://")
        case .tiktok: URL(string: "snssdk1233://")
        case .snapchat: URL(string: "snapchat://")
        case .youtube: URL(string: "youtube://")
        case .x: URL(string: "twitter://")
        case .reddit: URL(string: "reddit://")
        case .facebook: URL(string: "fb://")
        case .other: nil
        }
    }
}

/// The owner's Video Check settings.
struct VideoCheckSettings: Codable, Equatable {
    static let freeChoices = [5, 10, 15, 30]
    static let shortestClip: TimeInterval = 5
    static let longestClip: TimeInterval = 120
    /// The Skip button shows after this much of the clip.
    static let skipAfter: TimeInterval = 5
    static let largestClipBytes = 200 * 1024 * 1024

    var isOn = false
    var apps: [VideoCheckApp] = []
    /// After "Yes", minutes the app stays free before the clip plays again (decision D2).
    var freeMinutes = 10
    /// The clip's file name in Tapout's own storage, and its length.
    var clipFile: String?
    var clipLength: TimeInterval?

    var hasClip: Bool { clipFile != nil }
}

/// An app the owner said yes to: it stays free until `until`, so reopening it doesn't play the clip again.
struct VideoCheckFree: Codable, Equatable {
    let until: Date
    let length: TimeInterval
    let anchor: ClockAnchor?
}

/// One Video Check, for Insights.
struct VideoCheckEvent: Codable, Equatable {
    enum Result: String, Codable {
        /// "No": the owner stayed out of the app.
        case turnedBack
        /// "Yes": the owner went into the app.
        case wentIn
    }

    let date: Date
    let app: VideoCheckApp
    let result: Result
    /// The clip played (fully or until Skip). False when it couldn't play.
    let watched: Bool
    let skipped: Bool
}

/// What happens when Shortcuts reports that the owner opened an app.
enum VideoCheckDecision: Equatable {
    /// Video Check is off, or there is no clip: nothing to do.
    case ignore
    /// The app is still free from an earlier "Yes": send the owner straight back.
    case reopen(VideoCheckApp)
    /// A tag lock holds the app (decision D10): say so, with no way in.
    case sealed(VideoCheckApp)
    case play(VideoCheckApp)
}

/// Video Check's rules, kept free of video and UI code so tests can check them.
enum VideoCheckRules {
    /// A start this soon after an earlier one for the same app is the same opening (Shortcuts can fire twice).
    static let repeatWindow: TimeInterval = 3

    static func decide(app: VideoCheckApp, settings: VideoCheckSettings, free: VideoCheckFree?, session: LockSession,
                       now: Date, clock: ClockAnchor?) -> VideoCheckDecision {
        guard settings.isOn, settings.hasClip else { return .ignore }
        if session.lockState == .locked { return .sealed(app) }
        if let free, isFree(free, now: now, clock: clock) { return .reopen(app) }
        return .play(app)
    }

    /// Free while both clocks agree it is: the wall clock before `until`, and (same boot) less real time than its
    /// length. A clock set back can't stretch it.
    static func isFree(_ free: VideoCheckFree, now: Date, clock: ClockAnchor?) -> Bool {
        guard now < free.until, free.until.timeIntervalSince(now) <= free.length + 1 else { return false }
        if let real = free.anchor?.elapsed(until: clock), real >= free.length { return false }
        return true
    }

    static func grant(minutes: Int, now: Date, clock: ClockAnchor?) -> VideoCheckFree {
        let length = TimeInterval(minutes * 60)
        return VideoCheckFree(until: now + length, length: length, anchor: clock)
    }

    /// Whether a clip of this length must be cut to `longestClip` first.
    static func needsTrim(_ length: TimeInterval) -> Bool { length > VideoCheckSettings.longestClip }

    static func isTooShort(_ length: TimeInterval) -> Bool { length < VideoCheckSettings.shortestClip }
}

/// Video Check's numbers for Insights, for the week (Monday first) holding `now`.
struct VideoCheckStats: Equatable {
    var watched = 0
    var turnedBack = 0
    var wentIn = 0

    var checks: Int { turnedBack + wentIn }
    var isEmpty: Bool { checks == 0 }

    static func week(_ events: [VideoCheckEvent], now: Date, calendar: Calendar) -> VideoCheckStats {
        let start = LimitPasses.weekStart(of: now, calendar: calendar)
        var stats = VideoCheckStats()
        for event in events where event.date >= start && event.date <= now {
            if event.watched { stats.watched += 1 }
            switch event.result {
            case .turnedBack: stats.turnedBack += 1
            case .wentIn: stats.wentIn += 1
            }
        }
        return stats
    }
}
