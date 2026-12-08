import FamilyControls
import SwiftUI

/// Daily limits, pushed from Settings: each limit's use today, its block, and the week's limit passes.
/// Read-only during a lock, like the rest of Settings.
struct LimitsView: View {
    let limits: LimitsModel
    /// Opens a limit's pass screen.
    let onUsePass: (DailyLimit) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.isLocked) private var isLocked
    @State private var editing: DailyLimit?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.md) {
                header
                if isLocked { LockedBanner() }
                passesCard
                if limits.limits.isEmpty {
                    empty
                } else {
                    ForEach(limits.limits) { limit in
                        LimitCard(limit: limit, limits: limits, onEdit: { editing = limit }, onUsePass: { onUsePass(limit) })
                    }
                }
                PrimaryButton(title: "Add a limit", systemImage: "plus") {
                    editing = DailyLimit(name: "")
                }
                .disabled(isLocked)
                .opacity(isLocked ? 0.45 : 1)
            }
            .padding(.horizontal, Space.lg)
            .padding(.vertical, Space.xs)
        }
        .scrollIndicators(.hidden)
        .background(Color.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $editing) { limit in
            LimitEditor(limits: limits, limit: limit, isNew: !limits.limits.contains { $0.id == limit.id })
        }
        .onAppear { limits.reload() }
    }

    private var header: some View {
        ZStack {
            Text("Daily limits")
                .font(.tHeadline)
                .foregroundStyle(Color.ink)
                .accessibilityAddTraits(.isHeader)
            HStack {
                CircleIconButton(systemImage: "chevron.left", label: "Back") { dismiss() }
                Spacer()
            }
        }
        .frame(minHeight: 44)
    }

    private var passesCard: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text("Limit passes").font(.tHeadline).foregroundStyle(Color.ink)
            PassPips(left: limits.passesLeft, total: LimitPasses.perWeek)
            Text("\(limits.passesLeft) of \(LimitPasses.perWeek) left this week. They refill on Monday.")
                .font(.tSubhead)
                .foregroundStyle(Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card(padding: 20)
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text("No limits yet").font(.tTitle).foregroundStyle(Color.ink)
            Text("Give apps a daily time. When it's used up, they close until midnight.")
                .font(.tSubhead)
                .foregroundStyle(Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, Space.md)
    }
}

/// One limit: its name, apps, today's use against the limit, and what happens next.
private struct LimitCard: View {
    let limit: DailyLimit
    let limits: LimitsModel
    let onEdit: () -> Void
    let onUsePass: () -> Void

    @Environment(\.isLocked) private var isLocked

    var body: some View {
        let used = limits.usedMinutes(limit.id)
        let blocked = limits.isBlocked(limit.id)
        let open = limits.openPass?.limitID == limit.id
        VStack(alignment: .leading, spacing: Space.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text(limit.name).font(.tHeadline).foregroundStyle(Color.ink)
                Spacer()
                Button(isLocked ? "View" : "Edit", action: onEdit)
                    .font(.tSubhead)
                    .foregroundStyle(Color.inkSecondary)
                    .frame(minHeight: 44)
            }
            Text(LimitText.apps(limit)).font(.tSubhead).foregroundStyle(Color.inkSecondary)
            ProgressView(value: Double(min(used, limit.limitMinutes)), total: Double(limit.limitMinutes))
                .tint(blocked ? Color.ember : Color.slate)
                .accessibilityLabel("\(used) of \(limit.limitMinutes) minutes used today")
            Text(status(used: used, blocked: blocked, open: open))
                .font(.tSubhead)
                .foregroundStyle(blocked ? Color.emberInk : Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let change = limits.pendingChange(limit.id) {
                Text(change.replacement == nil ? "Removed from tomorrow." : "Your change starts tomorrow.")
                    .font(.tFootnote)
                    .foregroundStyle(Color.inkTertiary)
            }
            if blocked && !open && limits.passesLeft > 0 && !isLocked {
                Button("Use a limit pass (\(limits.passesLeft) left)", action: onUsePass)
                    .font(.tSubhead.weight(.semibold))
                    .foregroundStyle(Color.emberInk)
                    .frame(minHeight: 44)
            }
        }
        .card(padding: 20)
    }

    private func status(used: Int, blocked: Bool, open: Bool) -> String {
        if open, let until = limits.openPass?.until {
            return "Open until \(until.formatted(date: .omitted, time: .shortened)), then blocked until midnight."
        }
        if blocked { return "Blocked until midnight." }
        return "\(used) of \(limit.limitMinutes) min used today."
    }
}

enum LimitText {
    /// "3 apps, 1 category".
    static func apps(_ limit: DailyLimit) -> String {
        let apps = limit.selection.applicationTokens.count
        let categories = limit.selection.categoryTokens.count
        let sites = limit.selection.webDomainTokens.count
        var parts: [String] = []
        if apps > 0 { parts.append("\(apps) \(apps == 1 ? "app" : "apps")") }
        if categories > 0 { parts.append("\(categories) \(categories == 1 ? "category" : "categories")") }
        if sites > 0 { parts.append("\(sites) \(sites == 1 ? "site" : "sites")") }
        return parts.isEmpty ? "No apps yet" : parts.joined(separator: ", ")
    }

    /// "15 min", "1 h", "1 h 30 min".
    static func minutes(_ minutes: Int) -> String {
        let hours = minutes / 60, rest = minutes % 60
        switch (hours, rest) {
        case (0, _): return "\(rest) min"
        case (_, 0): return "\(hours) h"
        default: return "\(hours) h \(rest) min"
        }
    }
}
