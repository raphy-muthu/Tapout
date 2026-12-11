import SwiftUI

/// Home in its three states, matching design/screens/Home.dc.html, plus the optional lock intention.
struct HomeView: View {
    let engine: LockEngine
    let model: AppModel
    @Binding var intentionDraft: String
    /// Reads a tag to lock or unlock. The locked orb uses it too: tap the orb, then the tag.
    let onScan: () -> Void
    /// Opens the timer sheet: a lock that ends by itself, no tag needed.
    let onTimer: () -> Void
    let onEmergencyPass: () -> Void
    let onOpenSettings: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @LivingGlassFlag private var livingGlass
    /// Taps on the locked orb; each one bounces the glass orb.
    @State private var orbTaps = 0

    var body: some View {
        VStack(spacing: 0) {
            HomeHeader(
                modes: model.modes,
                activeMode: model.activeMode,
                showsLockGlyph: isLocked,
                onSelectMode: { model.setActiveMode($0) },
                onOpenSettings: onOpenSettings
            )
            // Above the glass orbs' warmth, which spills past the orb. Only with the switch on, so the
            // classic orb's glow draws exactly as before.
            .zIndex(livingGlass ? 1 : 0)
            TimelineView(.periodic(from: .now, by: 0.5)) { context in
                switch engine.session {
                case .unlocked: unlocked
                case .locked: locked(at: context.date)
                case .emergency: emergency(at: context.date)
                }
            }
        }
        .padding(.horizontal, Space.lg)
        .padding(.vertical, Space.xs)
    }

    private var isLocked: Bool {
        if case .locked = engine.session { true } else { false }
    }

    private var unlocked: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            // Shrinks the orb when the keyboard is up for the intention field, or the words are very large.
            ViewThatFits(in: .vertical) {
                orbAndState(size: 300)
                orbAndState(size: 200)
                orbAndState(size: 120)
                orbAndState(size: 64)
            }
            Spacer(minLength: 0)
            VStack(spacing: Space.sm) {
                IntentionField(text: $intentionDraft, recent: model.recentIntentions)
                // Side by side; stacked at accessibility sizes so neither label truncates.
                (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: Space.sm))
                    : AnyLayout(HStackLayout(spacing: Space.sm))) {
                    PrimaryButton(title: "Scan", systemImage: "wave.3.right", action: onScan)
                    timerButton
                }
            }
        }
    }

    /// The quiet partner to Scan: a surface pill, never a second primary.
    private var timerButton: some View {
        Button(action: onTimer) {
            HStack(spacing: Space.xs) {
                Image(systemName: "timer").font(.system(size: 20, weight: .regular))
                Text("Timer").font(.tHeadline)
            }
            .foregroundStyle(Color.ink)
            .padding(.horizontal, Space.lg)
            .padding(.vertical, Space.xs)
            .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : nil, minHeight: 56)
            .controlSurface(.surface2, in: Capsule(style: .continuous), shadowed: false)
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(PressScaleStyle())
        .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: false)
        .accessibilityHint("Locks for a set time")
    }

    private func orbAndState(size: CGFloat) -> some View {
        VStack(spacing: Space.xl) {
            LivingOrb(tone: .slate, size: size, ripplesOnAppear: true, warmth: true)
            VStack(spacing: Space.xxs) {
                StateLabel(text: "Unlocked", systemImage: "lock.open", color: .slateInk)
                Text("\(TimeFormat.short(model.phoneFreeToday())) phone-free today")
                    .font(.tSubhead)
                    .foregroundStyle(Color.inkTertiary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true) // never cut short: the orb gives way instead
            }
        }
    }

    private func locked(at date: Date) -> some View {
        // Without pass time. The record can be a moment behind the lock state at launch, and previews have none.
        let elapsed = model.runningLockTime(at: date) ?? engine.session.elapsed(at: date)
        let timer = model.timerLock
        return VStack(spacing: 0) {
            Spacer(minLength: 0)
            VStack(spacing: 20) {
                Button {
                    orbTaps += 1
                    onScan()
                } label: {
                    // Smaller at accessibility sizes, so the intention and the pass link fit without truncating.
                    // A timer's ring empties as its time runs out.
                    LivingOrb(tone: .ember, ring: timer?.remainingFraction(at: date) ?? 1,
                              size: typeSize.isAccessibilitySize ? 120 : 244, ripplesOnAppear: true, warmth: true,
                              buttonTaps: orbTaps)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Scan to unlock")
                .accessibilityHint("Then hold your tag near the top of your iPhone")
                .lockMomentMatch(.orb)

                VStack(spacing: Space.xs) {
                    if let timer {
                        timerReadout(timer, at: date)
                    } else {
                        TimerText(text: TimeFormat.clock(elapsed))
                            .accessibilityLabel("Locked for \(TimeFormat.spoken(elapsed))")
                            .lockMomentMatch(.timer)
                        StateLabel(text: "Locked", systemImage: "lock", color: .emberInk)
                            .lockMomentMatch(.stateWord)
                    }
                    if let intention = model.currentIntention {
                        Text(intention)
                            .font(.tSubhead)
                            .foregroundStyle(Color.inkSecondary)
                            .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
                            .multilineTextAlignment(typeSize.isAccessibilitySize ? .center : .leading)
                            .fixedSize(horizontal: false, vertical: typeSize.isAccessibilitySize)
                            .lockMomentMatch(.intention)
                    }
                }
            }
            Spacer(minLength: 0)
            if engine.passesLeft > 0 {
                Button(action: onEmergencyPass) {
                    Text("Emergency pass · \(engine.passesLeft) left")
                        .font(.tSubhead)
                        .foregroundStyle(Color.inkSecondary)
                        .multilineTextAlignment(typeSize.isAccessibilitySize ? .center : .leading)
                        .fixedSize(horizontal: false, vertical: typeSize.isAccessibilitySize)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// A timer lock counts down to its end, with the end time beneath.
    @ViewBuilder
    private func timerReadout(_ timer: TimerLock, at date: Date) -> some View {
        let remaining = timer.remaining(at: date).rounded(.up)
        VStack(spacing: Space.xs) {
            TimerText(text: TimeFormat.clock(remaining))
                .lockMomentMatch(.timer)
            StateLabel(text: "Locked · timer", systemImage: "lock", color: .emberInk)
                .lockMomentMatch(.stateWord)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Locked, timer, \(TimeFormat.spoken(remaining)) left")
        .accessibilityAddTraits(.updatesFrequently)
        Text("Ends at \(TimeFormat.clockTime(timer.endsAt))")
            .font(.tSubhead)
            .foregroundStyle(Color.inkTertiary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func emergency(at date: Date) -> some View {
        let remaining = engine.session.remaining(at: date)
        return VStack(spacing: 0) {
            Spacer(minLength: 0)
            VStack(spacing: 20) {
                LivingOrb(tone: .slate, ringTone: .ember,
                          ring: engine.session.remainingFraction(at: date), size: typeSize.isAccessibilitySize ? 96 : 244,
                          ripplesOnAppear: true, warmth: true)
                VStack(spacing: Space.xxs) {
                    Text("Relocks in")
                        .font(.tSubhead)
                        .foregroundStyle(Color.inkSecondary)
                    TimerText(text: TimeFormat.clock(remaining.rounded(.up)))
                        .accessibilityLabel("Relocks in \(TimeFormat.spoken(remaining))")
                    Text("Emergency pass · \(engine.passesLeft) of \(SharedStore.totalPasses) left")
                        .font(.tFootnote.weight(.medium))
                        .foregroundStyle(Color.emberInk)
                        .multilineTextAlignment(typeSize.isAccessibilitySize ? .center : .leading)
                        .fixedSize(horizontal: false, vertical: typeSize.isAccessibilitySize)
                }
            }
            Spacer(minLength: 0)
            PrimaryButton(title: "Relock now", action: relockNow)
        }
    }

    private func relockNow() {
        LivingFeedback.lock()
        withAnimation(reduceMotion ? Motion.lockReduced : Motion.lock) { engine.relockNow() }
        model.endPass()
    }
}

private extension RootView {
    /// Previews show Home, not onboarding: the flag sits in a scratch suite.
    func onboardedForPreview() -> some View {
        let defaults = UserDefaults(suiteName: "tapout.preview")!
        defaults.set(true, forKey: AppSettings.onboardedKey)
        return defaultAppStorage(defaults)
    }
}

// The previews use DEBUG-only LockEngine.preview.
#if DEBUG
#Preview("Unlocked · dark") {
    RootView(engine: .preview(), model: DemoData.previewModel()).onboardedForPreview().preferredColorScheme(.dark)
}

#Preview("Locked · dark") {
    RootView(engine: .preview(session: .locked(since: .now - (47 * 60 + 12)), passesLeft: 3), model: DemoData.previewModel())
        .onboardedForPreview()
        .preferredColorScheme(.dark)
}

#Preview("Emergency · dark") {
    RootView(engine: .preview(session: .emergency(relockAt: .now + 272, duration: 300), passesLeft: 2),
             model: DemoData.previewModel())
        .onboardedForPreview()
        .preferredColorScheme(.dark)
}

#Preview("Unlocked · light") {
    RootView(engine: .preview(), model: DemoData.previewModel()).onboardedForPreview().preferredColorScheme(.light)
}

#Preview("Locked · light") {
    RootView(engine: .preview(session: .locked(since: .now - (47 * 60 + 12)), passesLeft: 3), model: DemoData.previewModel())
        .onboardedForPreview()
        .preferredColorScheme(.light)
}

#Preview("Emergency · light") {
    RootView(engine: .preview(session: .emergency(relockAt: .now + 272, duration: 300), passesLeft: 2),
             model: DemoData.previewModel())
        .onboardedForPreview()
        .preferredColorScheme(.light)
}
#endif
