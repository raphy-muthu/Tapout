import AVFoundation
import SwiftUI

/// What the owner sees when they open an app Video Check covers: their clip, full screen, with Skip after 5 seconds,
/// then "Is it really worth it?". During a tag lock it only says the app is sealed (decision D10).
struct VideoCheckView: View {
    let model: VideoCheckModel
    let decision: VideoCheckDecision

    @State private var step = Step.clip
    @State private var watched = false
    @State private var skipped = false
    @State private var canSkip = false
    @State private var cannotOpen = false
    @State private var question = VideoCheckView.questions.randomElement() ?? VideoCheckView.questions[0]

    enum Step { case clip, question }

    static let questions = ["Is it really worth it?", "Do you really want to see this right now?", "Back to work?"]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            switch decision {
            case .sealed(let app): sealed(app)
            case .play(let app):
                if step == .clip, let url = model.clipURL {
                    clip(url)
                } else {
                    ask(app)
                }
            case .ignore, .reopen: Color.clear
            }
        }
        .preferredColorScheme(.dark)
        .alert("Go back to your app", isPresented: $cannotOpen) {
            Button("OK") {}
        } message: {
            Text("Tapout can't open this app for you. It stays free for \(model.settings.freeMinutes) minutes.")
        }
    }

    private func clip(_ url: URL) -> some View {
        ZStack(alignment: .topTrailing) {
            ClipPlayer(url: url, onEnd: { finished in
                watched = finished
                withAnimation(Motion.ui) { step = .question }
            })
            .ignoresSafeArea()
            if canSkip {
                Button {
                    skipped = true
                    watched = true
                    withAnimation(Motion.ui) { step = .question }
                } label: {
                    Text("Skip")
                        .font(.tHeadline)
                        .foregroundStyle(Color.ink)
                        .padding(.horizontal, Space.md)
                        .frame(minHeight: 44)
                        .background(.ultraThinMaterial, in: Capsule())
                }
                .padding(Space.lg)
                .transition(.opacity)
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(VideoCheckSettings.skipAfter))
            withAnimation(Motion.ui) { canSkip = true }
        }
    }

    private func ask(_ app: VideoCheckApp) -> some View {
        VStack(spacing: Space.lg) {
            Spacer()
            OrbView(tone: .slate, size: 120)
            Text(question)
                .font(.tLargeTitle)
                .foregroundStyle(Color.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text(model.previewing ? "This is a preview. Nothing is counted."
                 : app == .other ? "You opened an app Video Check covers." : "You opened \(app.name).")
                .font(.tBody)
                .foregroundStyle(Color.inkSecondary)
            Spacer()
            PrimaryButton(title: "No, take me back") {
                Haptics.select()
                model.answer(.turnedBack, app: app, watched: watched || skipped, skipped: skipped)
            }
            Button {
                model.answer(.wentIn, app: app, watched: watched || skipped, skipped: skipped) { opened in
                    if !opened { cannotOpen = true }
                }
            } label: {
                Text("Yes, open \(app == .other ? "it" : app.name)")
                    .font(.tBody)
                    .foregroundStyle(Color.inkSecondary)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .padding(.horizontal, Space.lg)
        .padding(.bottom, Space.lg)
    }

    private func sealed(_ app: VideoCheckApp) -> some View {
        VStack(spacing: Space.lg) {
            Spacer()
            OrbView(tone: .ember, ring: 1, size: 120)
            Text("Sealed").font(.tLargeTitle).foregroundStyle(Color.ink)
            Text("Tap a tag to open \(app == .other ? "this app" : app.name).")
                .font(.tBody)
                .foregroundStyle(Color.inkSecondary)
            Spacer()
            PrimaryButton(title: "Close") { model.dismissSealed() }
        }
        .padding(.horizontal, Space.lg)
        .padding(.bottom, Space.lg)
    }
}

/// The clip, full screen, with no controls. It follows the ring/silent switch. `onEnd(true)` when it played to
/// the end, `onEnd(false)` when it couldn't play.
private struct ClipPlayer: UIViewRepresentable {
    let url: URL
    let onEnd: (Bool) -> Void

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspect
        context.coordinator.watch(item)
        player.play()
        return view
    }

    func updateUIView(_ view: PlayerView, context: Context) {}

    static func dismantleUIView(_ view: PlayerView, coordinator: Coordinator) {
        view.playerLayer.player?.pause()
        view.playerLayer.player = nil
    }

    func makeCoordinator() -> Coordinator { Coordinator(onEnd: onEnd) }

    @MainActor
    final class Coordinator: NSObject {
        let onEnd: (Bool) -> Void
        nonisolated(unsafe) private var observers: [NSObjectProtocol] = []
        private var status: NSKeyValueObservation?

        init(onEnd: @escaping (Bool) -> Void) { self.onEnd = onEnd }

        func watch(_ item: AVPlayerItem) {
            let center = NotificationCenter.default
            observers.append(center.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: item,
                                                queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.onEnd(true) }
            })
            observers.append(center.addObserver(forName: AVPlayerItem.failedToPlayToEndTimeNotification, object: item,
                                                queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.onEnd(false) }
            })
            status = item.observe(\.status) { [weak self] item, _ in
                guard item.status == .failed else { return }
                Task { @MainActor in self?.onEnd(false) }
            }
        }

        deinit {
            for observer in observers { NotificationCenter.default.removeObserver(observer) }
        }
    }

    final class PlayerView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}
