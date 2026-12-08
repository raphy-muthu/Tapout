import Foundation
import Testing
@testable import Tapout

/// Phase 16: Video Check.
struct VideoCheckRuleTests {
    private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let anchor = ClockAnchor(boot: "boot-a", seconds: 1_000)
    private var on: VideoCheckSettings {
        var settings = VideoCheckSettings()
        settings.isOn = true
        settings.clipFile = "clip.mp4"
        return settings
    }

    @Test func offOrWithoutAClipDoesNothing() {
        #expect(VideoCheckRules.decide(app: .instagram, settings: VideoCheckSettings(), free: nil, session: .unlocked,
                                       now: now, clock: nil) == .ignore)
        var noClip = on
        noClip.clipFile = nil
        #expect(VideoCheckRules.decide(app: .instagram, settings: noClip, free: nil, session: .unlocked,
                                       now: now, clock: nil) == .ignore)
    }

    @Test func aTagLockOnlySaysSealed() {
        #expect(VideoCheckRules.decide(app: .tiktok, settings: on, free: nil, session: .locked(since: now),
                                       now: now, clock: nil) == .sealed(.tiktok))
    }

    @Test func otherwiseTheClipPlays() {
        #expect(VideoCheckRules.decide(app: .tiktok, settings: on, free: nil, session: .unlocked,
                                       now: now, clock: nil) == .play(.tiktok))
    }

    @Test func aYesKeepsTheAppFreeForItsMinutes() {
        let free = VideoCheckRules.grant(minutes: 10, now: now, clock: anchor)
        #expect(VideoCheckRules.decide(app: .x, settings: on, free: free, session: .unlocked,
                                       now: now + 599, clock: ClockAnchor(boot: "boot-a", seconds: 1_599)) == .reopen(.x))
        #expect(VideoCheckRules.decide(app: .x, settings: on, free: free, session: .unlocked,
                                       now: now + 600, clock: ClockAnchor(boot: "boot-a", seconds: 1_600)) == .play(.x))
    }

    @Test func aClockSetBackCantStretchTheFreeTime() {
        let free = VideoCheckRules.grant(minutes: 10, now: now, clock: anchor)
        // Eleven real minutes later, the clock says only one minute passed.
        #expect(!VideoCheckRules.isFree(free, now: now + 60, clock: ClockAnchor(boot: "boot-a", seconds: 1_660)))
        // A clock set far back is rejected too, even after a restart.
        #expect(!VideoCheckRules.isFree(free, now: now - 3600, clock: nil))
    }

    @Test func clipLengthRules() {
        #expect(VideoCheckRules.needsTrim(121))
        #expect(!VideoCheckRules.needsTrim(120))
        #expect(VideoCheckRules.isTooShort(4.9))
        #expect(!VideoCheckRules.isTooShort(5))
    }

    @Test func everyKnownAppHasALinkButOther() {
        for app in VideoCheckApp.allCases {
            #expect((app.url == nil) == (app == .other))
        }
    }

    @Test func theWeekCountsEachResultOnce() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        let wednesday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 12))!
        let events = [
            VideoCheckEvent(date: wednesday - 3600, app: .instagram, result: .turnedBack, watched: true, skipped: false),
            VideoCheckEvent(date: wednesday - 7200, app: .tiktok, result: .wentIn, watched: true, skipped: true),
            VideoCheckEvent(date: wednesday - 60, app: .x, result: .turnedBack, watched: false, skipped: false),
            VideoCheckEvent(date: wednesday - 9 * 86_400, app: .x, result: .wentIn, watched: true, skipped: false),
        ]
        let stats = VideoCheckStats.week(events, now: wednesday, calendar: calendar)
        #expect(stats == VideoCheckStats(watched: 2, turnedBack: 2, wentIn: 1))
        #expect(stats.checks == 3)
    }
}

@MainActor
struct VideoCheckModelTests {
    private final class Box {
        var now = Date(timeIntervalSinceReferenceDate: 800_000_000)
        var opened: [URL] = []
        var opens = true
    }

    private let box = Box()
    private let store = SharedStore.makeTest()
    private let folder = FileManager.default.temporaryDirectory.appendingPathComponent("vc-\(UUID().uuidString)")

    private func model() -> VideoCheckModel {
        VideoCheckModel(store: store, clips: VideoClipStore(folder: folder), now: { [box] in box.now },
                        clock: { nil }, open: { [box] url, done in
                            box.opened.append(url)
                            done(box.opens)
                        })
    }

    private func turnOn(_ model: VideoCheckModel) {
        model.update {
            $0.isOn = true
            $0.clipFile = "clip.mp4"
        }
    }

    @Test func anOpenedAppShowsTheCheck() {
        let model = model()
        turnOn(model)
        model.handle(.instagram)
        #expect(model.showing == .play(.instagram))
        #expect(store.videoCheckSeen["instagram"] == box.now)
    }

    @Test func noRecordsTurnedBackAndOpensNothing() {
        let model = model()
        turnOn(model)
        model.handle(.instagram)
        model.answer(.turnedBack, app: .instagram, watched: true, skipped: false)
        #expect(model.showing == nil)
        #expect(box.opened.isEmpty)
        #expect(model.stats.turnedBack == 1)
    }

    @Test func yesOpensTheAppAndTheNextOpeningSkipsTheClip() {
        let model = model()
        turnOn(model)
        model.handle(.instagram)
        model.answer(.wentIn, app: .instagram, watched: true, skipped: false)
        #expect(box.opened == [URL(string: "instagram://")!])
        // Opening Instagram runs the automation again: no clip, straight back.
        box.now += 5
        model.handle(.instagram)
        #expect(model.showing == nil)
        #expect(box.opened.count == 2)
        // After the free minutes it plays again.
        box.now += 10 * 60
        model.handle(.instagram)
        #expect(model.showing == .play(.instagram))
    }

    @Test func aDoubleFireIsOneCheck() {
        let model = model()
        turnOn(model)
        model.handle(.reddit)
        model.answer(.turnedBack, app: .reddit, watched: true, skipped: false)
        box.now += 1
        model.handle(.reddit)
        #expect(model.showing == nil)
    }

    @Test func otherCantBeOpened() {
        let model = model()
        turnOn(model)
        model.handle(.other)
        var opened: Bool?
        model.answer(.wentIn, app: .other, watched: true, skipped: false) { opened = $0 }
        #expect(opened == false)
        #expect(box.opened.isEmpty)
    }

    @Test func removingTheClipDeletesItsFile() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent("clip.mp4")
        try Data("x".utf8).write(to: file)
        let model = model()
        turnOn(model)
        model.removeClip()
        #expect(!FileManager.default.fileExists(atPath: file.path))
        #expect(model.settings.clipFile == nil)
    }

    @Test func aFileThatIsntAVideoIsRefused() async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let source = folder.appendingPathComponent("not-a-video.mov")
        try Data("not a movie".utf8).write(to: source)
        let model = model()
        await model.importClip(from: source)
        #expect(model.importError != nil)
        #expect(model.settings.clipFile == nil)
        // The picked copy is cleaned up either way.
        #expect(!FileManager.default.fileExists(atPath: source.path))
    }
}
