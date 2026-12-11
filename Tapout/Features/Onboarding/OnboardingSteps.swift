import FamilyControls
import SwiftUI

/// Step 1, from design/screens/Main.dc.html. With the glass switch on, onboarding draws the orb above it.
struct WelcomeStep: View {
    @Environment(\.glassControls) private var glass
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let large = typeSize.isAccessibilitySize
        VStack(spacing: large ? Space.lg : Space.xxl) {
            // Smaller at accessibility sizes, so the words fit without scrolling.
            if !glass { OrbView(tone: .slate, size: large ? 160 : 300) }
            VStack(spacing: Space.xs) {
                Text("Tap to lock.").font(.tLargeTitle).foregroundStyle(Color.ink)
                Text("Tap again to get your phone back.").font(.tBody).foregroundStyle(Color.inkSecondary)
            }
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: glass ? .top : .center)
    }
}

/// Step 2. With the glass switch on, the hourglass is on onboarding's orb instead of this tile.
struct ScreenTimeStep: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.glassControls) private var glass

    var body: some View {
        VStack(spacing: typeSize.isAccessibilitySize ? Space.lg : Space.xxl) {
            if !glass { artwork.shrunk(typeSize.isAccessibilitySize ? 0.6 : 1, from: 200) }
            VStack(spacing: Space.xs) {
                Text("Allow Screen Time").font(.tLargeTitle).foregroundStyle(Color.ink)
                Text("Tapout uses it to block apps on this iPhone.")
                    .font(.tBody)
                    .foregroundStyle(Color.inkSecondary)
                    .frame(maxWidth: typeSize.isAccessibilitySize ? nil : 300)
            }
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: glass ? .top : .center)
    }

    private var artwork: some View {
        ZStack(alignment: .bottomTrailing) {
            Image(systemName: "hourglass")
                .font(.system(size: 72, weight: .ultraLight))
                .foregroundStyle(Color.ink)
                .frame(width: 200, height: 200)
                .background(Color.surface1, in: RoundedRectangle(cornerRadius: 56, style: .continuous))
                .cardShadow()
            Image(systemName: "lock")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Color.onEmber)
                .frame(width: 64, height: 64)
                .background(Color.ember, in: Circle())
                .background(Circle().fill(Color.bg).padding(-6))
                .offset(x: 10, y: 10)
        }
        .accessibilityHidden(true)
    }
}

/// Step 3: what to block, and what always stays open.
struct AppsStep: View {
    let selection: FamilyActivitySelection
    let alwaysAllowed: FamilyActivitySelection
    let onPickApps: () -> Void
    let onPickAllowed: () -> Void

    @Environment(\.glassControls) private var glass
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.lg) {
                Text("What should wait?").font(.tLargeTitle).foregroundStyle(Color.ink)
                blockCard
                allowedCard
            }
            .padding(.horizontal, ShadowRoom.width(glass))
        }
        .padding(.horizontal, -ShadowRoom.width(glass))
        .scrollIndicators(.hidden)
    }

    private var blockedCount: Int {
        selection.applicationTokens.count + selection.categoryTokens.count
    }

    private var blockCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            // The count goes under the label at accessibility sizes, so "0 apps" stays on one line.
            (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xxs))
                                          : AnyLayout(HStackLayout(alignment: .firstTextBaseline))) {
                SectionLabel(text: "Block", color: .emberInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("\(blockedCount)")
                    .font(.numberMedium)
                    .foregroundStyle(Color.ink)
                    + Text(blockedCount == 1 ? " app" : " apps").font(.tSubhead).foregroundStyle(Color.inkSecondary)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.sm), count: 4), spacing: Space.sm) {
                ForEach(Array(selection.applicationTokens.prefix(7)), id: \.self) { token in
                    tile { Label(token).labelStyle(.iconOnly) }
                        .background(Color.surface2, in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
                }
                Button(action: onPickApps) {
                    tile {
                        Image(systemName: "plus")
                            .font(.system(size: 24, weight: .medium))
                            .foregroundStyle(Color.inkSecondary)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.inner, style: .continuous)
                            .strokeBorder(Color.inkTertiary, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    }
                    .contentShape(RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityLabel("Choose apps")
            }
        }
        .card()
    }

    /// A square as wide as its grid column, whatever the content's own size.
    private func tile(@ViewBuilder content: () -> some View) -> some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay { content() }
    }

    private var allowedCard: some View {
        VStack(alignment: .leading, spacing: Space.md) {
            SectionLabel(text: "Always allowed", color: .slateInk)
            FlowLayout {
                // iOS never blocks the Phone app, so it is always listed.
                chip(Text("Phone"))
                ForEach(Array(alwaysAllowed.applicationTokens), id: \.self) { token in
                    chip(Label(token))
                }
                Button(action: onPickAllowed) {
                    Text("+ Add")
                        .font(.tSubhead)
                        .foregroundStyle(Color.inkSecondary)
                        .padding(.horizontal, Space.md)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
            }
            Text("For your first mode. Each mode and daily limit can keep its own list later.")
                .font(.tFootnote)
                .foregroundStyle(Color.inkTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card()
    }

    private func chip(_ content: some View) -> some View {
        content
            .font(.tSubhead)
            .foregroundStyle(Color.ink)
            .padding(.horizontal, Space.md)
            .frame(minHeight: 44)
            .background(Color.surface2, in: Capsule(style: .continuous))
    }
}

/// Step 4 (new): when the first mode locks by itself.
struct FocusTimeStep: View {
    @Binding var draft: OnboardingDraft

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.lg) {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("When should it lock?").font(.tLargeTitle).foregroundStyle(Color.ink)
                Text("It locks on its own, until you tap a tag.")
                    .font(.tBody)
                    .foregroundStyle(Color.inkSecondary)
            }
            VStack(spacing: 0) {
                ForEach(FocusWindow.allCases) { option in
                    row(option.title, isOn: !draft.usesCustomTime && draft.window == option) {
                        draft.usesCustomTime = false
                        draft.window = option
                    } detail: {
                        range(option)
                    }
                    Rectangle().fill(Color.surface2).frame(height: 1)
                }
                row("Custom", isOn: draft.usesCustomTime) { draft.usesCustomTime = true } detail: { EmptyView() }
                if draft.usesCustomTime { customTimes }
            }
            .card(padding: Space.md)
            DayChips(days: $draft.days)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var customTimes: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            DatePicker("Starts", selection: clock($draft.customStart), displayedComponents: .hourAndMinute)
            DatePicker("Ends", selection: clock($draft.customEnd), displayedComponents: .hourAndMinute)
            if draft.customTimeTooShort {
                Text("At least \(ModeSchedule.minimumDuration) minutes.").font(.tFootnote).foregroundStyle(Color.inkSecondary)
            }
        }
        .font(.tSubhead)
        .foregroundStyle(Color.ink)
        .padding(.bottom, Space.xs)
    }

    /// The pickers work on dates, the draft on minutes after midnight.
    private func clock(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(get: { ClockMinutes.date(minutes.wrappedValue) }, set: { minutes.wrappedValue = ClockMinutes.minutes(of: $0) })
    }

    private func row(_ title: String, isOn: Bool, choose: @escaping () -> Void,
                     @ViewBuilder detail: () -> some View) -> some View {
        Button {
            Haptics.select()
            choose()
        } label: {
            HStack(spacing: Space.sm) {
                // At accessibility sizes the range goes under the title, so neither word breaks mid-word.
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text(title).font(.tHeadline).foregroundStyle(Color.ink)
                            .lineLimit(1).minimumScaleFactor(0.7) // "Afternoons" must not break mid-word
                        detail()
                    }
                    .padding(.vertical, Space.sm)
                    Spacer(minLength: 0)
                } else {
                    Text(title).font(.tHeadline).foregroundStyle(Color.ink)
                    Spacer()
                    detail()
                }
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isOn ? Color.slateInk : Color.inkTertiary)
            }
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func range(_ option: FocusWindow) -> some View {
        Text(ScheduleFormat.range(ModeSchedule(days: [], start: option.start, end: option.end)))
            .font(.numberSmall)
            .foregroundStyle(Color.inkSecondary)
            .fixedSize(horizontal: false, vertical: true) // wraps rather than truncating at large sizes
    }
}

/// Step 5: interests, for Insights' comparisons ("As long as 2 NFL games"). Nothing is required.
struct InterestsStep: View {
    @Binding var interests: Set<Interest>

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.lg) {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("Your interests").font(.tLargeTitle).foregroundStyle(Color.ink)
                Text("Insights compares your time to things you enjoy.")
                    .font(.tBody)
                    .foregroundStyle(Color.inkSecondary)
            }
            // One column at accessibility sizes, so no interest breaks mid-word.
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.xs), count: typeSize.isAccessibilitySize ? 1 : 3),
                      spacing: Space.xs) {
                ForEach(Interest.allCases, id: \.self) { interest in
                    ChoiceChip(title: interest.title, isOn: interests.contains(interest), fillsWidth: true) {
                        if interests.contains(interest) { interests.remove(interest) } else { interests.insert(interest) }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

/// Step 6: the first tag. With the glass switch on, onboarding's orb replaces the rings.
struct PairStep: View {
    /// The place just paired, while onboarding's orb seals.
    var pairedName: String? = nil

    @Environment(\.glassControls) private var glass
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: typeSize.isAccessibilitySize ? Space.md : Space.xl) {
            if !glass { artwork.shrunk(typeSize.isAccessibilitySize ? 0.55 : 1, from: 220) }
            VStack(spacing: Space.xxs) {
                Text(pairedName == nil ? "Pair your first tag" : "Paired").font(.tTitle1).foregroundStyle(Color.ink)
                Text(pairedName ?? "Hold the top of your phone to it.").font(.tSubhead).foregroundStyle(Color.inkSecondary)
            }
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: glass ? .top : .center)
    }

    private var artwork: some View {
        ZStack {
            Circle().strokeBorder(Color.slateLine, lineWidth: 2).opacity(0.6).frame(width: 216, height: 216)
            Circle().fill(Color.slateGlow).frame(width: 164, height: 164).blur(radius: 20)
            Circle().fill(Color.surface2).frame(width: 168, height: 168)
            Image(systemName: "wave.3.right")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(Color.ink)
        }
        .frame(width: 220, height: 220)
        .accessibilityHidden(true)
    }
}

private extension View {
    /// Square artwork of side `from` drawn at `scale`, taking only the room it then needs.
    func shrunk(_ scale: CGFloat, from side: CGFloat) -> some View {
        scaleEffect(scale).frame(width: side * scale, height: side * scale)
    }

    /// A step on the onboarding background, without the footer.
    func stepPreview(_ colorScheme: ColorScheme) -> some View {
        padding(.horizontal, Space.lg)
            .padding(.top, Space.xl)
            .background(Color.bg.ignoresSafeArea())
            .environment(\.accent, .for(.unlocked))
            .preferredColorScheme(colorScheme)
    }
}

#Preview("Welcome · dark") { WelcomeStep().stepPreview(.dark) }
#Preview("Welcome · light") { WelcomeStep().stepPreview(.light) }

#Preview("Screen Time · dark") { ScreenTimeStep().stepPreview(.dark) }
#Preview("Screen Time · light") { ScreenTimeStep().stepPreview(.light) }

#Preview("Apps · dark") {
    AppsStep(selection: FamilyActivitySelection(), alwaysAllowed: FamilyActivitySelection(), onPickApps: {}, onPickAllowed: {})
        .stepPreview(.dark)
}

#Preview("Apps · light") {
    AppsStep(selection: FamilyActivitySelection(), alwaysAllowed: FamilyActivitySelection(), onPickApps: {}, onPickAllowed: {})
        .stepPreview(.light)
}

#Preview("Focus time · dark") {
    FocusTimeStep(draft: .constant(OnboardingDraft(window: .afternoons))).stepPreview(.dark)
}

#Preview("Focus time · light") {
    FocusTimeStep(draft: .constant(OnboardingDraft(window: .afternoons))).stepPreview(.light)
}

#Preview("Interests · dark") { InterestsStep(interests: .constant([.sports, .movies])).stepPreview(.dark) }
#Preview("Interests · light") { InterestsStep(interests: .constant([.sports, .movies])).stepPreview(.light) }

#Preview("Pair · dark") { PairStep().stepPreview(.dark) }
#Preview("Pair · light") { PairStep().stepPreview(.light) }
