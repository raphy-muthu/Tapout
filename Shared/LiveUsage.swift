import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

/// Live use for the Limits screen. Apple gives no app a running count of screen time: usage events (`LimitPlan`)
/// only say when a step is passed. A usage report (the TapoutReport extension) can show Apple's own count, current
/// when the screen opens, but its numbers never leave the extension. So blocking still runs on the events, and this
/// only draws the bars.
///
/// Each limit card hosts one report. A report's context is fixed when the extension is built, so the cards use
/// numbered slots: slot `i` shows `dailyLimits[i]`. A limit past the last slot keeps the step count.
enum LiveUsage {
    static let slots = 10
    /// Every bar row's height at the default text size; the report and the app scale it the same way. The report
    /// can't size itself, so the app gives it rows × this.
    static let rowHeight: CGFloat = 38

    static func contextName(slot: Int) -> String { "tapout.limit.usage.\(slot)" }

    /// One app, site or category total from the report.
    struct Entry: Equatable {
        var app: ApplicationToken?
        var domain: WebDomainToken?
        var category: ActivityCategoryToken?
        var seconds: TimeInterval
    }

    /// One bar: the shared apps (`token` nil) or one app with its own time.
    struct Row: Equatable, Identifiable {
        let id: UUID
        let token: ApplicationToken?
        let used: Int
        let cap: Int
        let blocked: Bool
    }

    /// What a pool counts, the same way its usage events count: its apps, sites and categories, less the allowed
    /// ones. An app with its own time still counts in a limited category, as it does for the events.
    static func minutes(blocking pool: FamilyActivitySelection, allowing allowed: FamilyActivitySelection,
                        in entries: [Entry]) -> Int {
        var seconds: TimeInterval = 0
        for entry in entries {
            if let category = entry.category, allowed.categoryTokens.contains(category) { continue }
            let inCategory = entry.category.map(pool.categoryTokens.contains) ?? false
            if let app = entry.app {
                guard !allowed.applicationTokens.contains(app) else { continue }
                if inCategory || pool.applicationTokens.contains(app) { seconds += entry.seconds }
            } else if let domain = entry.domain {
                guard !allowed.webDomainTokens.contains(domain) else { continue }
                if inCategory || pool.webDomainTokens.contains(domain) { seconds += entry.seconds }
            }
        }
        return Int(seconds / 60)
    }

    /// The bars for one resolved limit. The steps already heard are a floor, so a bar never goes back.
    static func rows(for limit: DailyLimit, entries: [Entry], day: LimitDay?, openPass: LimitPass?) -> [Row] {
        let allowed = limit.allowed ?? FamilyActivitySelection()
        let open = openPass?.limitID == limit.id
        func row(_ id: UUID, _ token: ApplicationToken?, _ pool: FamilyActivitySelection, _ cap: Int) -> Row {
            let live = minutes(blocking: pool, allowing: allowed, in: entries)
            return Row(id: id, token: token, used: max(live, day?.used[id] ?? 0), cap: cap,
                       blocked: day?.blocks[id] != nil && !open)
        }
        var rows: [Row] = []
        if limit.sharedSelection.itemCount > 0 {
            rows.append(row(limit.id, nil, limit.sharedSelection, limit.limitMinutes))
        }
        for app in limit.ownLimits where !allowed.applicationTokens.contains(app.token) {
            rows.append(row(app.id, app.token, .only(app.token), app.minutes))
        }
        return rows
    }

    /// How many bars a limit has, so the app can size the report before it draws.
    static func rowCount(for limit: DailyLimit) -> Int {
        let allowed = limit.allowed ?? FamilyActivitySelection()
        return (limit.sharedSelection.itemCount == 0 ? 0 : 1)
            + limit.ownLimits.filter { !allowed.applicationTokens.contains($0.token) }.count
    }

    /// Today so far, on this iPhone, for everything in the limit.
    static func filter(for limit: DailyLimit, now: Date = .now, calendar: Calendar = .current) -> DeviceActivityFilter {
        let day = calendar.dateInterval(of: .day, for: now) ?? DateInterval(start: now, duration: 86_400)
        return DeviceActivityFilter(segment: .daily(during: day), users: .all, devices: .init([.iPhone]),
                                    applications: limit.selection.applicationTokens,
                                    categories: limit.selection.categoryTokens,
                                    webDomains: limit.selection.webDomainTokens)
    }
}
