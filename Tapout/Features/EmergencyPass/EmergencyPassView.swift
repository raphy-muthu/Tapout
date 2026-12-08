import SwiftUI

/// Hold for 10 seconds to spend one of five lifetime passes, per design/screens/EmergencyPass.dc.html.
/// Letting go resets the hold.
struct EmergencyPassView: View {
    /// What differs between the lock's emergency pass and a daily limit's pass.
    struct Copy {
        let title: String
        let total: Int
        let refill: String
        let openMinutes: Int

        static let emergency = Copy(title: "Emergency pass", total: SharedStore.totalPasses, refill: "Passes never refill.",
                                    openMinutes: Int(LockEngine.emergencyDuration / 60))

        static func limit(_ limit: DailyLimit) -> Copy {
            Copy(title: "Limit pass", total: LimitPasses.perWeek, refill: "Passes refill on Monday.",
                 openMinutes: limit.passMinutes)
        }
    }

    let copy: Copy
    /// Returns whether a pass was actually spent.
    let onUse: () -> Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The count when the screen opened, so spending the last pass doesn't flip the screen into "none left" mid-dismiss.
    @State private var passesAtOpen: Int
    @State private var countdown = HoldCountdown()
    @State private var holdTask: Task<Void, Never>?
    @State private var dismissTask: Task<Void, Never>?
    @State private var confirmingAccessibleUse = false
    /// VoiceOver's path: the same 10 seconds, counted without a touch, then a confirmation.
    @State private var accessibleTask: Task<Void, Never>?
    /// The accessible countdown reached 10 seconds; only then can the confirmation use a pass.
    @State private var accessibleReady = false
    /// Resets on its own when the touch ends or is cancelled by the system.
    @GestureState private var isPressed = false

    init(passesLeft: Int, copy: Copy = .emergency, onUse: @escaping () -> Bool) {
        _passesAtOpen = State(initialValue: passesLeft)
        self.copy = copy
        self.onUse = onUse
    }

    private var canUse: Bool { passesAtOpen > 0 && !countdown.isDone }
    private var passesShown: Int { countdown.isDone ? passesAtOpen - 1 : passesAtOpen }

    var body: some View {
        // At accessibility sizes the words get room (title under the close button, a smaller ring) instead of
        // a scroll view, which could cancel the 10-second hold.
        let large = typeSize.isAccessibilitySize
        VStack(spacing: 0) {
            header
            pips.padding(.top, large ? Space.md : 40)
            Spacer(minLength: 0)
            VStack(spacing: large ? Space.md : 28) {
                holdButton
                VStack(spacing: Space.xxs) {
                    Text(passesAtOpen > 0 ? countdown.title : "No passes left.")
                        .font(.tTitle)
                        .foregroundStyle(Color.ink)
                    Text("Apps open for \(copy.openMinutes) min, then relock.")
                        .font(.tSubhead)
                        .foregroundStyle(Color.inkSecondary)
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: large)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.lg)
        .padding(.top, Space.xs)
        .padding(.bottom, Space.lg)
        .background(Color.bg.ignoresSafeArea())
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { stopHolding() }
        }
        .onDisappear {
            holdTask?.cancel()
            accessibleTask?.cancel()
            dismissTask?.cancel()
        }
    }

    @ViewBuilder
    private var header: some View {
        if typeSize.isAccessibilitySize {
            // The title wraps beside the close button rather than being centred and truncated.
            HStack(spacing: Space.sm) {
                CircleIconButton(systemImage: "xmark", label: "Close") { dismiss() }
                Text(copy.title).font(.tHeadline).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack {
                CircleIconButton(systemImage: "xmark", label: "Close") { dismiss() }
                Spacer()
                Text(copy.title).font(.tHeadline).foregroundStyle(Color.ink)
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
        }
    }

    private var pips: some View {
        VStack(spacing: Space.sm) {
            PassPips(left: passesShown, total: copy.total, width: copy.total > 5 ? 28 : 40, height: 12)
            // The count scales with the sentence at accessibility sizes instead of staying 15pt.
            (Text("\(passesShown)")
                .font(typeSize.isAccessibilitySize ? .tSubhead.weight(.semibold) : .system(size: 15, weight: .semibold))
                .foregroundStyle(Color.ink)
                + Text(" of \(copy.total) left. \(copy.refill)").foregroundStyle(Color.inkSecondary))
                .font(.tSubhead)
                .multilineTextAlignment(typeSize.isAccessibilitySize ? .center : .leading)
                .fixedSize(horizontal: false, vertical: typeSize.isAccessibilitySize)
        }
    }

    private var holdButton: some View {
        // Smaller at accessibility sizes, so every line on the screen fits whole.
        let scale: CGFloat = typeSize.isAccessibilitySize ? 0.6 : 1
        return holdRing
            .scaleEffect(scale)
            .frame(width: 248 * scale, height: 248 * scale)
    }

    private var holdRing: some View {
        ZStack {
            Circle()
                .fill(Color.ember)
                .frame(width: 200, height: 200)
                .blur(radius: 40)
                .opacity(0.08 + countdown.progress * 0.35)
            Circle()
                .stroke(Color.track, lineWidth: 8)
                .frame(width: 236, height: 236)
            Circle()
                .trim(from: 0, to: countdown.progress)
                .stroke(Color.emberLine, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 236, height: 236)
            VStack(spacing: Space.xxs) {
                FixedDigitText(text: "\(countdown.secondsLeft)", size: 72)
                    .foregroundStyle(Color.ink)
                Text(countdown.label)
                    .font(.tFootnote)
                    .foregroundStyle(Color.inkSecondary)
            }
            .frame(width: 204, height: 204)
            .background(Color.surface1, in: Circle())
            .cardShadow()
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($isPressed) { _, state, _ in state = true }
            )
            .onChange(of: isPressed) { _, pressed in
                if pressed { startHolding() } else { stopHolding() }
            }
        }
        .frame(width: 248, height: 248)
        .opacity(passesAtOpen > 0 ? 1 : 0.45)
        .allowsHitTesting(canUse)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Hold for 10 seconds to use a pass")
        .accessibilityValue(
            countdown.isDone ? "Pass used" : passesAtOpen > 0 ? "\(countdown.secondsLeft) seconds" : "No passes left")
        // A 10-second hold is hard with assistive tech, so VoiceOver gets an action that counts the same 10 seconds
        // without a touch, then asks to confirm. The wait is the point of a pass, so no path skips it.
        .accessibilityActions {
            if canUse {
                if accessibleTask == nil {
                    Button("Start the 10-second countdown") { startAccessibleCountdown() }
                } else {
                    Button("Stop the countdown") { stopHolding() }
                }
            }
        }
        .confirmationDialog("Use an emergency pass?", isPresented: $confirmingAccessibleUse, titleVisibility: .visible) {
            Button("Use a pass") { if accessibleReady { complete() } }
        }
        .onChange(of: confirmingAccessibleUse) { _, showing in
            // Closed without using it: the countdown starts over.
            if !showing, dismissTask == nil, accessibleReady {
                accessibleReady = false
                withAnimation(reduceMotion ? Motion.reveal : Motion.ui) { countdown.progress = 0 }
            }
        }
    }

    private func startAccessibleCountdown() {
        guard accessibleTask == nil, holdTask == nil, !accessibleReady, canUse, scenePhase == .active else { return }
        accessibleTask = Task { @MainActor in
            var last = ContinuousClock.now
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                guard !Task.isCancelled else { return }
                let now = ContinuousClock.now
                let elapsed = last.duration(to: now)
                last = now
                let before = countdown.secondsLeft
                countdown.advance(by: Double(elapsed.components.seconds)
                    + Double(elapsed.components.attoseconds) / 1e18)
                if countdown.isDone {
                    // Held just short of done, so nothing reads "Apps open" before the owner confirms.
                    countdown.progress = 0.999
                    accessibleTask = nil
                    accessibleReady = true
                    confirmingAccessibleUse = true
                    return
                }
                if countdown.secondsLeft != before {
                    AccessibilityNotification.Announcement("\(countdown.secondsLeft)").post()
                }
            }
        }
    }

    private func startHolding() {
        guard holdTask == nil, canUse, scenePhase == .active else { return }
        holdTask = Task { @MainActor in
            var last = ContinuousClock.now
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(50))
                guard !Task.isCancelled else { return }
                let now = ContinuousClock.now
                let elapsed = last.duration(to: now)
                last = now
                let before = countdown.secondsLeft
                countdown.advance(by: Double(elapsed.components.seconds)
                    + Double(elapsed.components.attoseconds) / 1e18)
                if countdown.isDone {
                    complete()
                    return
                }
                if countdown.secondsLeft != before { Haptics.select() }
            }
        }
    }

    private func stopHolding() {
        holdTask?.cancel()
        holdTask = nil
        accessibleTask?.cancel()
        accessibleTask = nil
        accessibleReady = false
        guard !countdown.isDone else { return }
        withAnimation(reduceMotion ? Motion.reveal : Motion.ui) { countdown.progress = 0 }
    }

    private func complete() {
        guard passesAtOpen > 0, dismissTask == nil else { return }
        holdTask?.cancel()
        holdTask = nil
        accessibleTask?.cancel()
        accessibleTask = nil
        guard onUse() else {
            countdown.progress = 0
            dismiss()
            return
        }
        countdown.progress = 1
        LivingFeedback.unlock()
        dismissTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled else { return }
            dismiss()
        }
    }
}

#Preview("Emergency pass · dark") {
    EmergencyPassView(passesLeft: 3) { true }.preferredColorScheme(.dark)
}

#Preview("Emergency pass · light") {
    EmergencyPassView(passesLeft: 3) { true }.preferredColorScheme(.light)
}
