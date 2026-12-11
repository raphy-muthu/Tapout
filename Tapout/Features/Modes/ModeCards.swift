import SwiftUI

/// The active mode's hero card, per the list view in design/screens/Modes.dc.html.
struct ActiveModeCard: View {
    let mode: Mode
    let unlockNames: [String]
    let lockedThisWeek: TimeInterval

    @Environment(\.isLocked) private var isLocked
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // At accessibility sizes the orb sits above the words and the tiles stack, so nothing wraps per letter.
        let large = typeSize.isAccessibilitySize
        VStack(alignment: .leading, spacing: Space.lg) {
            if large {
                VStack(alignment: .leading, spacing: Space.md) {
                    orb
                    titles(large: true)
                }
            } else {
                HStack(alignment: .top) {
                    titles(large: false)
                    Spacer(minLength: Space.sm)
                    orb
                }
            }
            ModeStatTiles(mode: mode, unlockNames: unlockNames, lockedThisWeek: lockedThisWeek)
        }
        .card(radius: Radius.sheet)
    }

    private var orb: some View {
        OrbView(tone: isLocked ? .ember : .slate, ring: isLocked ? 1 : 0, size: 104)
    }

    private func titles(large: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(spacing: Space.xxs) {
                if isLocked { Image(systemName: "lock").font(.system(size: 12, weight: .bold)) }
                Text(isLocked ? "Active now" : "Selected")
            }
            .font(.tCaption)
            .textCase(.uppercase)
            .tracking(0.4)
            .foregroundStyle(isLocked ? Color.emberInk : Color.slateInk)
            Text(mode.name).font(.tTitle1).foregroundStyle(Color.ink).lineLimit(large ? nil : 1).minimumScaleFactor(0.8)
            Text(ModeText.subtitle(mode)).font(.tSubhead).foregroundStyle(Color.inkSecondary).lineLimit(large ? nil : 1).minimumScaleFactor(0.85)
        }
    }
}

/// A mode's schedule, unlock places and time this week, side by side (stacked at accessibility sizes).
struct ModeStatTiles: View {
    let mode: Mode
    let unlockNames: [String]
    let lockedThisWeek: TimeInterval

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: Space.xs)) : AnyLayout(HStackLayout(spacing: Space.xs))) {
            StatTile(value: mode.schedules.count > 1 ? "\(mode.schedules.count) times" : mode.schedule.map(ScheduleFormat.short) ?? "Manual",
                     caption: "Schedule", isNumber: mode.schedules.count == 1)
            StatTile(value: ModeText.unlockSummary(unlockNames), caption: "Unlocks at", isNumber: false)
            StatTile(value: TimeFormat.short(lockedThisWeek), caption: "This week", isNumber: true)
        }
        .fixedSize(horizontal: false, vertical: true) // tiles share a height: Fraunces numbers are taller than SF Pro words
    }
}

/// A small value-over-caption tile inside a card.
struct StatTile: View {
    let value: String
    let caption: String
    /// Numbers use Fraunces; words use SF Pro.
    let isNumber: Bool

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.glassControls) private var glass

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(isNumber ? .numberTile : .tHeadline)
                .foregroundStyle(Color.ink)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0) // captions bottom-align across tiles whose values differ in height
            Text(caption).font(.caption).foregroundStyle(glass ? Color.inkSecondary : Color.inkTertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Space.sm)
        // On glass a wash of ink, which stays visible over the pane in both themes.
        .background(glass ? Color.ink.opacity(0.07) : Color.surface2,
                    in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// A grid tile for every mode that isn't active.
struct ModeTile: View {
    let mode: Mode

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            OrbView(tone: .slate, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(mode.name).font(.tHeadline).foregroundStyle(Color.ink)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 1).minimumScaleFactor(0.8)
                Text(ModeText.apps(mode)).font(.tFootnote).foregroundStyle(Color.inkSecondary)
            }
        }
        .card(padding: 20)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
@MainActor private func previewMode() -> Mode {
    DemoData.previewModel().activeMode
}

#Preview("Cards · dark") {
    let mode = previewMode()
    return VStack(spacing: Space.md) {
        ActiveModeCard(mode: mode, unlockNames: ["Kitchen"], lockedThisWeek: 5 * 3600 + 20 * 60)
        ActiveModeCard(mode: mode, unlockNames: ["Kitchen"], lockedThisWeek: 5 * 3600 + 20 * 60)
            .environment(\.isLocked, true)
        ModeTile(mode: mode).frame(width: 170)
    }
    .padding(Space.lg)
    .background(Color.bg)
    .preferredColorScheme(.dark)
}

#Preview("Cards · light") {
    let mode = previewMode()
    return VStack(spacing: Space.md) {
        ActiveModeCard(mode: mode, unlockNames: ["Kitchen"], lockedThisWeek: 5 * 3600 + 20 * 60)
        ActiveModeCard(mode: mode, unlockNames: ["Kitchen"], lockedThisWeek: 5 * 3600 + 20 * 60)
            .environment(\.isLocked, true)
        ModeTile(mode: mode).frame(width: 170)
    }
    .padding(Space.lg)
    .background(Color.bg)
    .preferredColorScheme(.light)
}
#endif
