import SwiftUI

/// Named `AppTab` because SwiftUI already has a `Tab` type. Ordered as they sit on the wheel.
enum AppTab: CaseIterable, Hashable {
    case home, modes, places, limits, videoCheck, insights

    var title: String {
        switch self {
        case .home: "Home"
        case .modes: "Modes"
        case .places: "Places"
        case .limits: "Limits"
        case .videoCheck: "Video Check"
        case .insights: "Insights"
        }
    }

    /// The tab `offset` places along the wheel, held at the ends (the wheel doesn't wrap).
    func stepped(by offset: Int) -> AppTab {
        let all = Self.allCases
        let index = all.firstIndex(of: self)! + offset
        return all[min(all.count - 1, max(0, index))]
    }
}

/// The floating capsule tab bar, as a wheel: swipe to spin the six screens past the centre window, and the screen
/// that stops in it opens. Each screen passing the centre ticks; the centre one shows its name. A tap on any icon
/// spins it to the centre. VoiceOver reads it as one adjustable control.
struct FloatingTabBar: View {
    @Binding var active: AppTab
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.glassControls) private var glass
    @Environment(\.accent) private var accent
    @Environment(\.isLocked) private var isLocked
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The tab in the centre window now, which moves while the wheel spins.
    @State private var centred: AppTab?

    static let slot: CGFloat = 64
    /// How long the wheel must rest before its centre tab opens.
    static let settle: Duration = .milliseconds(220)

    var body: some View {
        let light = colorScheme == .light
        GeometryReader { proxy in
            let inset = max(0, (proxy.size.width - Self.slot) / 2)
            ZStack {
                selectedPane
                    .frame(width: Self.slot + 18, height: 52)
                    .allowsHitTesting(false)
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 0) {
                        ForEach(AppTab.allCases, id: \.self) { tab in
                            item(tab)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollIndicators(.hidden)
                .scrollTargetBehavior(.viewAligned(limitBehavior: .always))
                .scrollPosition(id: $centred, anchor: .center)
                .contentMargins(.horizontal, inset, for: .scrollContent)
                .scrollClipDisabled(false)
                notch
            }
        }
        .frame(height: 64)
        .background { barSurface }
        .clipShape(Capsule(style: .continuous))
        .shadow(color: .black.opacity(light ? 0.10 : 0.4), radius: light ? 10 : 12, y: light ? 4 : 8)
        .padding(.horizontal, Space.lg)
        .onAppear { if centred == nil { centred = active } }
        .onChange(of: centred) { old, new in
            if old != nil, new != nil, new != old { Haptics.select() }
        }
        // Opens the centre tab once the wheel has stopped on it.
        .task(id: centred) {
            guard let centred, centred != active else { return }
            try? await Task.sleep(for: Self.settle)
            guard !Task.isCancelled else { return }
            withAnimation(glass && !reduceMotion ? Motion.ui : nil) { active = centred }
        }
        // Settings links switch tabs from outside: turn the wheel to match.
        .onChange(of: active) { _, tab in
            if centred != tab { withAnimation(reduceMotion ? nil : Motion.ui) { centred = tab } }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Screens")
        .accessibilityValue(active.title)
        .accessibilityHint("Swipe up or down to change screen.")
        .accessibilityAdjustableAction { direction in
            let next = active.stepped(by: direction == .increment ? 1 : -1)
            guard next != active else { return }
            centred = next
            active = next
        }
    }

    private func item(_ tab: AppTab) -> some View {
        let isCentre = (centred ?? active) == tab
        return Button {
            guard (centred ?? active) != tab else { return }
            withAnimation(reduceMotion ? nil : Motion.ui) { centred = tab }
        } label: {
            VStack(spacing: 2) {
                icon(for: tab)
                    .frame(width: 24, height: 24)
                if isCentre {
                    Text(tab.title)
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .transition(.opacity)
                }
            }
            .foregroundStyle(isCentre ? (glass && isLocked ? accent.ink : Color.ink) : Color.inkTertiary)
            .frame(width: Self.slot, height: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .visualEffect { [reduceMotion] content, proxy in
            // Farther from the centre: smaller, fainter and turned away, like the rim of a wheel.
            let bounds = proxy.bounds(of: .scrollView) ?? .zero
            let distance = (proxy.frame(in: .scrollView).midX - bounds.midX) / Self.slot
            let reach = min(abs(distance), 3)
            return content
                .scaleEffect(1 - reach * 0.1)
                .opacity(1 - reach * 0.2)
                .rotation3DEffect(.degrees(reduceMotion ? 0 : Double(-distance) * 14), axis: (0, 1, 0), perspective: 0.6)
        }
        .animation(reduceMotion ? nil : Motion.ui, value: isCentre)
    }

    /// The centre window the wheel stops in.
    @ViewBuilder
    private var selectedPane: some View {
        let shape = Capsule(style: .continuous)
        if glass {
            shape.fill(accent.fill.opacity(0.24))
                .overlay { shape.strokeBorder(accent.fill.opacity(0.55), lineWidth: 1) }
                .shadow(color: accent.fill.opacity(0.55), radius: 10)
        } else {
            shape.fill(Color.surface2)
        }
    }

    /// A small mark over the centre, so the stop point reads before the wheel moves.
    private var notch: some View {
        VStack {
            Capsule().fill(Color.inkTertiary).frame(width: 14, height: 3)
            Spacer()
        }
        .padding(.top, 3)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private var barSurface: some View {
        if glass {
            GlassPane(shape: Capsule(style: .continuous), tint: .surface1)
        } else {
            Capsule(style: .continuous).fill(Color.surface1)
        }
    }

    @ViewBuilder
    private func icon(for tab: AppTab) -> some View {
        switch tab {
        case .home: HomeGlyph()
        case .modes: Image(systemName: "slider.horizontal.3").font(.system(size: 19))
        case .places: PinGlyph()
        case .limits: Image(systemName: "hourglass").font(.system(size: 19))
        case .videoCheck: Image(systemName: "play.rectangle").font(.system(size: 19))
        case .insights: Image(systemName: "chart.bar").font(.system(size: 19))
        }
    }
}

/// The spec's custom Home icon: a ring inside a dashed ring.
private struct HomeGlyph: View {
    var body: some View {
        ZStack {
            Circle().stroke(lineWidth: 1.6).frame(width: 14, height: 14)
            Circle().stroke(style: StrokeStyle(lineWidth: 1.6, dash: [3, 3])).frame(width: 20, height: 20)
        }
        .frame(width: 24, height: 24)
    }
}

#Preview {
    @Previewable @State var tab = AppTab.home
    VStack { Spacer(); Text(tab.title); FloatingTabBar(active: $tab) }
        .background(Color.bg)
}
