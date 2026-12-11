import DeviceActivity
import FamilyControls
import SwiftUI

/// The Limits tab: each daily limit's use today, its block, and the week's limit passes.
/// Read-only during a lock, like the rest of Settings.
struct LimitsView: View {
    let limits: LimitsModel
    /// Opens a limit's pass screen.
    let onUsePass: (DailyLimit) -> Void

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
                    // The slot is the limit's place in the saved list, which the report reads (`LiveUsage`).
                    ForEach(Array(limits.limits.enumerated()), id: \.element.id) { slot, limit in
                        LimitCard(limit: limit, slot: slot, limits: limits, onEdit: { editing = limit },
                                  onUsePass: { onUsePass(limit) })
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
        .sheet(item: $editing) { limit in
            LimitEditor(limits: limits, limit: limit, isNew: !limits.limits.contains { $0.id == limit.id })
        }
        .onAppear { limits.reload() }
    }

    private var header: some View {
        ScreenHeader(title: "Limits", addLabel: "Add a limit") { editing = DailyLimit(name: "") }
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
    let slot: Int
    let limits: LimitsModel
    let onEdit: () -> Void
    let onUsePass: () -> Void

    @Environment(\.isLocked) private var isLocked
    /// The report's rows, scaled the way the report scales them, so its frame fits.
    @ScaledMetric(relativeTo: .subheadline) private var reportRowHeight = LiveUsage.rowHeight

    /// Apple's live count, on an iPhone, for a limit in a report slot. The simulator has no Screen Time data.
    private var showsLiveUsage: Bool {
        #if targetEnvironment(simulator)
        false
        #else
        slot < LiveUsage.slots
        #endif
    }

    var body: some View {
        let used = limits.usedMinutes(limit.id)
        let blocked = limits.blockedOnItsOwn(limit.id)
        let anyBlocked = limits.isBlocked(limit.id)
        let open = limits.openPass?.limitID == limit.id
        let hasShared = !limit.sharedSelection.applicationTokens.isEmpty || !limit.sharedSelection.categoryTokens.isEmpty
            || !limit.sharedSelection.webDomainTokens.isEmpty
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
            if showsLiveUsage {
                let resolved = limits.engine.store.resolved(limit)
                DeviceActivityReport(DeviceActivityReport.Context(LiveUsage.contextName(slot: slot)),
                                     filter: LiveUsage.filter(for: resolved))
                    .frame(height: reportRowHeight * CGFloat(LiveUsage.rowCount(for: resolved)))
                    // Redraw when the limit is edited or a block or pass changes.
                    .id(ReportKey(limit: resolved, blocked: anyBlocked, open: open))
                if open, let until = limits.openPass?.until {
                    Text("Open until \(until.formatted(date: .omitted, time: .shortened)), then blocked until midnight.")
                        .font(.tSubhead).foregroundStyle(Color.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else if anyBlocked {
                    Text("Blocked until midnight.").font(.tSubhead).foregroundStyle(Color.emberInk)
                }
            } else if hasShared {
                ProgressView(value: Double(min(used, limit.limitMinutes)), total: Double(limit.limitMinutes))
                    .tint(blocked ? Color.ember : Color.slate)
                    .accessibilityLabel("\(used) of \(limit.limitMinutes) minutes used today")
                Text(status(used: used, blocked: blocked, open: open))
                    .font(.tSubhead)
                    .foregroundStyle(blocked ? Color.emberInk : Color.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if open, let until = limits.openPass?.until {
                Text("Open until \(until.formatted(date: .omitted, time: .shortened)).")
                    .font(.tSubhead).foregroundStyle(Color.inkSecondary)
            }
            if !showsLiveUsage {
                ForEach(limit.ownLimits) { app in
                    appRow(app, open: open)
                }
            }
            if let change = limits.pendingChange(limit.id) {
                Text(change.replacement == nil ? "Removed from tomorrow." : "Your change starts tomorrow.")
                    .font(.tFootnote)
                    .foregroundStyle(Color.inkTertiary)
            }
            if anyBlocked && !open && limits.passesLeft > 0 && !isLocked {
                Button("Use a limit pass (\(limits.passesLeft) left)", action: onUsePass)
                    .font(.tSubhead.weight(.semibold))
                    .foregroundStyle(Color.emberInk)
                    .frame(minHeight: 44)
            }
        }
        .card(padding: 20)
    }

    /// One app with its own time: its use today against its own minutes.
    private func appRow(_ app: AppLimit, open: Bool) -> some View {
        let used = limits.usedMinutes(app.id)
        let blocked = limits.blockedOnItsOwn(app.id) && !open
        return VStack(alignment: .leading, spacing: Space.xxs) {
            HStack(spacing: Space.xs) {
                Label(app.token).labelStyle(.titleAndIcon).font(.tSubhead).foregroundStyle(Color.ink).lineLimit(1)
                Spacer(minLength: Space.xs)
                Text(blocked ? "Blocked" : "\(min(used, app.minutes)) of \(LimitText.minutes(app.minutes))")
                    .font(.tSubhead.monospacedDigit())
                    .foregroundStyle(blocked ? Color.emberInk : Color.inkSecondary)
            }
            ProgressView(value: Double(min(used, app.minutes)), total: Double(app.minutes))
                .tint(blocked ? Color.ember : Color.slate)
        }
        .padding(.top, Space.xxs)
        .accessibilityElement(children: .combine)
        .accessibilityValue(blocked ? "Blocked until midnight" : "\(used) of \(app.minutes) minutes used today")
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
        guard !parts.isEmpty else { return "No apps yet" }
        let own = limit.ownLimits.count
        return parts.joined(separator: ", ") + (own > 0 ? " · \(own) with \(own == 1 ? "its" : "their") own time" : "")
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

/// What the live report draws from, besides Apple's count: a change remakes it.
private struct ReportKey: Hashable {
    /// The limit as saved: `FamilyActivitySelection` isn't Hashable, its encoding is.
    let limit: Data
    let blocked: Bool
    let open: Bool

    init(limit: DailyLimit, blocked: Bool, open: Bool) {
        self.limit = (try? JSONEncoder().encode(limit)) ?? Data()
        self.blocked = blocked
        self.open = open
    }
}

