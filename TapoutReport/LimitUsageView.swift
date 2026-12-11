import ManagedSettings
import SwiftUI

/// The bars on a limit card. Every row is the same height (`LiveUsage.rowHeight`, scaled), so the app can size the
/// report, which can't size itself, before it draws.
struct LimitUsageView: View {
    let rows: [LiveUsage.Row]

    @ScaledMetric(relativeTo: .subheadline) private var rowHeight = LiveUsage.rowHeight

    var body: some View {
        VStack(spacing: 0) {
            ForEach(rows) { row in
                rowView(row).frame(height: rowHeight)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func rowView(_ row: LiveUsage.Row) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                if let token = row.token {
                    Label(token).labelStyle(.titleAndIcon).foregroundStyle(Color.ink).lineLimit(1)
                } else {
                    Text(rows.count > 1 ? "Shared" : "Today").foregroundStyle(Color.ink)
                }
                Spacer(minLength: 8)
                Text(row.blocked ? "Blocked" : "\(min(row.used, row.cap)) of \(Self.minutes(row.cap))")
                    .monospacedDigit()
                    .foregroundStyle(row.blocked ? Color.emberInk : Color.inkSecondary)
            }
            .font(.tSubhead)
            .lineLimit(1)
            ProgressView(value: Double(min(row.used, row.cap)), total: Double(max(row.cap, 1)))
                .tint(row.blocked ? Color.ember : Color.slate)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .combine)
        .accessibilityValue(row.blocked ? "Blocked until midnight" : "\(row.used) of \(row.cap) minutes used today")
    }

    /// "15 min", "1 h", "1 h 30 min", as on the rest of the Limits screen.
    static func minutes(_ minutes: Int) -> String {
        let hours = minutes / 60, rest = minutes % 60
        switch (hours, rest) {
        case (0, _): return "\(rest) min"
        case (_, 0): return "\(hours) h"
        default: return "\(hours) h \(rest) min"
        }
    }
}
