import Foundation
import Observation
import UIKit

/// Video Check for the screens: the settings, the clip, this week's numbers, and the check that is showing.
/// Shortcuts runs `VideoCheckIntent`, which hands the app to `handle(_:)`.
@MainActor
@Observable
final class VideoCheckModel {
    static let shared = VideoCheckModel()

    private(set) var settings = VideoCheckSettings()
    private(set) var stats = VideoCheckStats()
    private(set) var seen: [String: Date] = [:]
    /// The check to show now: the clip, then "Is it really worth it?".
    var showing: VideoCheckDecision?
    /// A preview from setup: it plays and asks, but records nothing and opens nothing.
    private(set) var previewing = false
    var importing = false
    var importError: String?

    @ObservationIgnored private let store: SharedStore
    @ObservationIgnored private let clips: VideoClipStore
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let clock: () -> ClockAnchor?
    @ObservationIgnored private let calendar: Calendar
    /// Opens another app's link; tests record instead.
    @ObservationIgnored private let open: @MainActor (URL, @escaping @MainActor (Bool) -> Void) -> Void
    @ObservationIgnored private var lastStart: (app: VideoCheckApp, at: Date)?

    init(store: SharedStore = .appGroup(), clips: VideoClipStore = .live, now: @escaping () -> Date = Date.init,
         clock: @escaping () -> ClockAnchor? = ClockAnchor.current, calendar: Calendar = .current,
         open: @escaping @MainActor (URL, @escaping @MainActor (Bool) -> Void) -> Void = VideoCheckModel.openLink) {
        self.store = store
        self.clips = clips
        self.now = now
        self.clock = clock
        self.calendar = calendar
        self.open = open
        reload()
    }

    static func openLink(_ url: URL, done: @escaping @MainActor (Bool) -> Void) {
        UIApplication.shared.open(url) { opened in Task { @MainActor in done(opened) } }
    }

    func reload() {
        settings = store.videoCheck
        seen = store.videoCheckSeen
        stats = VideoCheckStats.week(store.videoCheckEvents, now: now(), calendar: calendar)
    }

    var clipURL: URL? { settings.clipFile.map(clips.url(for:)) }

    // MARK: Settings

    func update(_ change: (inout VideoCheckSettings) -> Void) {
        var settings = store.videoCheck
        change(&settings)
        if !VideoCheckSettings.freeChoices.contains(settings.freeMinutes) { settings.freeMinutes = 10 }
        store.videoCheck = settings
        reload()
    }

    func importClip(from source: URL) async {
        importing = true
        importError = nil
        defer {
            importing = false
            try? FileManager.default.removeItem(at: source)
        }
        do {
            let clip = try await clips.importClip(from: source, replacing: store.videoCheck.clipFile)
            update {
                $0.clipFile = clip.file
                $0.clipLength = clip.length
            }
        } catch VideoClipStore.ClipError.tooLarge {
            importError = "That clip is over 200 MB. Pick a shorter one."
        } catch VideoClipStore.ClipError.tooShort {
            importError = "Pick a clip of at least 5 seconds."
        } catch {
            importError = "That clip couldn't be used. Try another."
        }
    }

    func removeClip() {
        if let file = store.videoCheck.clipFile { clips.remove(file) }
        update {
            $0.clipFile = nil
            $0.clipLength = nil
        }
    }

    // MARK: A check

    /// Shortcuts reports that the owner opened `app`.
    func handle(_ app: VideoCheckApp) {
        let date = now()
        var seen = store.videoCheckSeen
        seen[app.rawValue] = date
        store.videoCheckSeen = seen
        defer { reload() }
        // Shortcuts can fire twice for one opening; a check already showing stays.
        if let last = lastStart, last.app == app, date.timeIntervalSince(last.at) < VideoCheckRules.repeatWindow { return }
        if showing != nil { return }
        let decision = VideoCheckRules.decide(app: app, settings: store.videoCheck, free: store.videoCheckFree[app.rawValue],
                                              session: store.session, now: date, clock: clock())
        lastStart = (app, date)
        switch decision {
        case .ignore: return
        case .reopen(let app): reopen(app) { _ in }
        case .sealed, .play: showing = decision
        }
    }

    /// The owner answered. "Yes" frees the app for the chosen minutes and opens it; "No" stays out.
    /// Returns, through `done`, whether Tapout could open the app (false for "Other" and apps without a link).
    func answer(_ result: VideoCheckEvent.Result, app: VideoCheckApp, watched: Bool, skipped: Bool,
                done: @escaping @MainActor (Bool) -> Void = { _ in }) {
        if previewing {
            previewing = false
            showing = nil
            return
        }
        let date = now()
        store.videoCheckEvents = Array((store.videoCheckEvents + [VideoCheckEvent(date: date, app: app, result: result,
                                                                                     watched: watched, skipped: skipped)])
            .filter { date.timeIntervalSince($0.date) < 366 * 86_400 })
        showing = nil
        if result == .wentIn {
            var free = store.videoCheckFree
            free[app.rawValue] = VideoCheckRules.grant(minutes: store.videoCheck.freeMinutes, now: date, clock: clock())
            store.videoCheckFree = free
            reopen(app, done: done)
        } else {
            done(false)
        }
        reload()
    }

    func dismissSealed() { showing = nil }

    /// "Watch it now" in setup.
    func preview() {
        guard settings.hasClip, showing == nil else { return }
        previewing = true
        showing = .play(.other)
    }

    private func reopen(_ app: VideoCheckApp, done: @escaping @MainActor (Bool) -> Void) {
        guard let url = app.url else { return done(false) }
        open(url, done)
    }
}
