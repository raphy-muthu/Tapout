import SwiftUI

/// This week's daily-limit numbers: time saved, times a limit kept you out, times you tried to get past it,
/// and limit passes spent. Shown only once a limit exists.
struct LimitsInsightsCard: View {
    let stats: LimitStats

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.md) {
            Text("Daily limits").font(.tHeadline).foregroundStyle(Color.ink)
            let columns = typeSize.isAccessibilitySize ? 1 : 2
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .leading), count: columns),
                      alignment: .leading, spacing: Space.md) {
                tile(TimeFormat.short(stats.timeSaved), "time saved")
                tile("\(stats.saved)", stats.saved == 1 ? "time kept out" : "times kept out")
                tile("\(stats.bypassAttempts)", stats.bypassAttempts == 1 ? "try to get past" : "tries to get past")
                tile("\(stats.passesUsed)", stats.passesUsed == 1 ? "limit pass used" : "limit passes used")
            }
        }
        .card(padding: 20)
        .accessibilityElement(children: .combine)
    }

    private func tile(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.numberMedium).foregroundStyle(Color.ink)
            Text(label).font(.tSubhead).foregroundStyle(Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
