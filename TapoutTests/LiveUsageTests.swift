import FamilyControls
import Foundation
import ManagedSettings
import Testing
@testable import Tapout

/// The live bars on the Limits screen count what the usage events count. Tokens are decoded from made-up data.
private func decode<T: Decodable>(_ byte: UInt8, as type: T.Type = T.self) -> T {
    let json = #"{"data":"\#(Data([byte, byte, byte, byte]).base64EncodedString())"}"#
    return try! JSONDecoder().decode(T.self, from: Data(json.utf8))
}

struct LiveUsageTests {
    private let insta: ApplicationToken = decode(1), tiktok: ApplicationToken = decode(2)
    private let notes: ApplicationToken = decode(3)
    private let social: ActivityCategoryToken = decode(10), work: ActivityCategoryToken = decode(11)
    private let site: WebDomainToken = decode(20)

    private func entry(_ app: ApplicationToken, _ category: ActivityCategoryToken, _ minutes: Double) -> LiveUsage.Entry {
        .init(app: app, category: category, seconds: minutes * 60)
    }

    private func selection(apps: [ApplicationToken] = [], categories: [ActivityCategoryToken] = [],
                           sites: [WebDomainToken] = []) -> FamilyActivitySelection {
        var selection = FamilyActivitySelection()
        selection.applicationTokens = Set(apps)
        selection.categoryTokens = Set(categories)
        selection.webDomainTokens = Set(sites)
        return selection
    }

    @Test func aPoolCountsItsAppsCategoriesAndSites() {
        let entries = [entry(insta, social, 10), entry(notes, work, 30), entry(tiktok, work, 4.5),
                       LiveUsage.Entry(domain: site, category: work, seconds: 120)]
        #expect(LiveUsage.minutes(blocking: selection(apps: [tiktok], sites: [site]), allowing: .init(), in: entries) == 6)
        #expect(LiveUsage.minutes(blocking: selection(categories: [social]), allowing: .init(), in: entries) == 10)
    }

    @Test func allowedAppsAndCategoriesAreLeftOut() {
        let entries = [entry(insta, social, 10), entry(tiktok, social, 5)]
        let pool = selection(categories: [social])
        #expect(LiveUsage.minutes(blocking: pool, allowing: selection(apps: [tiktok]), in: entries) == 10)
        #expect(LiveUsage.minutes(blocking: pool, allowing: selection(categories: [social]), in: entries) == 0)
    }

    @Test func eachAppWithItsOwnTimeGetsItsOwnBar() {
        let own = AppLimit(token: insta, minutes: 20)
        let limit = DailyLimit(name: "Social", selection: selection(apps: [insta, tiktok]), limitMinutes: 30,
                               allowed: .init(), appLimits: [own])
        let rows = LiveUsage.rows(for: limit, entries: [entry(insta, social, 12), entry(tiktok, social, 7)],
                                  day: nil, openPass: nil)
        #expect(rows.map(\.id) == [limit.id, own.id])
        #expect(rows.map(\.used) == [7, 12])
        #expect(rows.map(\.cap) == [30, 20])
        #expect(LiveUsage.rowCount(for: limit) == 2)
    }

    /// The steps already heard are a floor, and a pass shows the bar as open.
    @Test func heardStepsAreAFloorAndAPassOpensTheBar() {
        let limit = DailyLimit(name: "Social", selection: selection(apps: [tiktok]), limitMinutes: 15, allowed: .init())
        var day = LimitDay(start: .now)
        day.used[limit.id] = 15
        day.blocks[limit.id] = LimitBlock(at: .now, anchor: nil, untilMidnight: 3600)
        let blocked = LiveUsage.rows(for: limit, entries: [], day: day, openPass: nil)
        #expect(blocked.first?.used == 15)
        #expect(blocked.first?.blocked == true)
        let pass = LimitPass(limitID: limit.id, until: .now + 600, duration: 600, anchor: nil)
        #expect(LiveUsage.rows(for: limit, entries: [], day: day, openPass: pass).first?.blocked == false)
    }

    @Test func aLimitWithOnlyOwnTimeHasNoSharedBar() {
        let limit = DailyLimit(name: "One", selection: selection(apps: [insta]), allowed: .init(),
                               appLimits: [AppLimit(token: insta, minutes: 10)])
        #expect(LiveUsage.rowCount(for: limit) == 1)
        #expect(LiveUsage.rows(for: limit, entries: [], day: nil, openPass: nil).first?.token == insta)
    }
}
