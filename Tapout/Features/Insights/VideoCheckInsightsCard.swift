import SwiftUI

/// This week's Video Check numbers: clips watched, times you turned back, times you went in.
struct VideoCheckInsightsCard: View {
    let stats: VideoCheckStats

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.md) {
            Text("Video Check").font(.tHeadline).foregroundStyle(Color.ink)
            let columns = typeSize.isAccessibilitySize ? 1 : 3
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .leading), count: columns),
                      alignment: .leading, spacing: Space.md) {
                tile("\(stats.watched)", stats.watched == 1 ? "clip watched" : "clips watched")
                tile("\(stats.turnedBack)", "turned back")
                tile("\(stats.wentIn)", "went in")
            }
            if stats.checks > 0 {
                Text("You turned back \(stats.turnedBack) of \(stats.checks) times.")
                    .font(.tSubhead).foregroundStyle(Color.inkSecondary)
            }
        }
        .card(padding: 20)
        .accessibilityElement(children: .combine)
    }

    private func tile(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.numberMedium).foregroundStyle(Color.ink)
            Text(label).font(.tSubhead).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}
