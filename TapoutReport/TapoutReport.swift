import DeviceActivity
import SwiftUI

/// Live use on the Limits screen (`LiveUsage`). One scene per card slot; each reads its limit from the App Group.
@main
struct TapoutReport: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        LimitUsageScene(slot: 0)
        LimitUsageScene(slot: 1)
        LimitUsageScene(slot: 2)
        LimitUsageScene(slot: 3)
        LimitUsageScene(slot: 4)
        LimitUsageScene(slot: 5)
        LimitUsageScene(slot: 6)
        LimitUsageScene(slot: 7)
        LimitUsageScene(slot: 8)
        LimitUsageScene(slot: 9)
    }
}

// DeviceActivity predates strict concurrency: its scene protocol isn't isolated, while SwiftUI views are main-actor.
struct LimitUsageScene: @preconcurrency DeviceActivityReportScene {
    let context: DeviceActivityReport.Context
    let slot: Int
    let content: ([LiveUsage.Row]) -> LimitUsageView

    init(slot: Int) {
        self.slot = slot
        context = DeviceActivityReport.Context(LiveUsage.contextName(slot: slot))
        content = { LimitUsageView(rows: $0) }
    }

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> [LiveUsage.Row] {
        var entries: [LiveUsage.Entry] = []
        for await device in data {
            for await segment in device.activitySegments {
                for await category in segment.categories {
                    let categoryToken = category.category.token
                    for await app in category.applications {
                        entries.append(.init(app: app.application.token, category: categoryToken,
                                             seconds: app.totalActivityDuration))
                    }
                    for await site in category.webDomains {
                        entries.append(.init(domain: site.webDomain.token, category: categoryToken,
                                             seconds: site.totalActivityDuration))
                    }
                }
            }
        }
        let store = SharedStore.appGroup()
        let limits = store.dailyLimits
        guard limits.indices.contains(slot) else { return [] }
        return LiveUsage.rows(for: store.resolved(limits[slot]), entries: entries, day: store.limitDay,
                              openPass: store.limitPass)
    }
}
