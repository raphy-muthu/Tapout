import AVKit
import PhotosUI
import SwiftUI

/// Video Check's setup, pushed from Settings: on or off, the clip, the apps, how long "Yes" frees an app, and how
/// to make the Shortcuts automation for each app.
struct VideoCheckSetupView: View {
    let model: VideoCheckModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.isLocked) private var isLocked
    @State private var picked: PhotosPickerItem?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.md) {
                header
                if isLocked { LockedBanner() }
                Group {
                    onCard
                    clipCard
                    appsCard
                    freeCard
                }
                .disabled(isLocked)
                stepsCard
            }
            .padding(.horizontal, Space.lg)
            .padding(.vertical, Space.xs)
        }
        .scrollIndicators(.hidden)
        .background(Color.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: picked) { _, item in
            guard let item else { return }
            Task {
                if let movie = try? await item.loadTransferable(type: PickedMovie.self) {
                    await model.importClip(from: movie.url)
                } else {
                    model.importError = "That clip couldn't be used. Try another."
                }
                picked = nil
            }
        }
        .onAppear { model.reload() }
    }

    private var header: some View {
        ZStack {
            Text("Video Check").font(.tHeadline).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
            HStack {
                CircleIconButton(systemImage: "chevron.left", label: "Back") { dismiss() }
                Spacer()
            }
        }
        .frame(minHeight: 44)
    }

    private var onCard: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Toggle(isOn: Binding(get: { model.settings.isOn }, set: { on in model.update { $0.isOn = on } })) {
                Text("Video Check").font(.tHeadline).foregroundStyle(Color.ink)
            }
            .tint(Color.slate)
            Text("When you open a chosen app, your clip plays, then Tapout asks if it's worth it.")
                .font(.tFootnote).foregroundStyle(Color.inkTertiary).fixedSize(horizontal: false, vertical: true)
        }
        .card(padding: 20)
    }

    private var clipCard: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            Text("Your clip").font(.tHeadline).foregroundStyle(Color.ink)
            if let url = model.clipURL {
                VideoPlayer(player: AVPlayer(url: url))
                    .aspectRatio(16 / 9, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.sm, style: .continuous))
                if let length = model.settings.clipLength {
                    Text("\(Int(length.rounded())) seconds").font(.tSubhead).foregroundStyle(Color.inkSecondary)
                }
            }
            PhotosPicker(selection: $picked, matching: .videos) {
                Text(model.settings.hasClip ? "Choose another clip" : "Choose a clip")
                    .font(.tSubhead.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .frame(minHeight: 44)
            }
            if model.importing { ProgressView("Saving the clip…").font(.tSubhead) }
            if let error = model.importError {
                Text(error).font(.tSubhead).foregroundStyle(Color.emberInk)
            }
            if model.settings.hasClip {
                Button("Watch it now") { model.preview() }
                    .font(.tSubhead.weight(.semibold)).foregroundStyle(Color.ink).frame(minHeight: 44)
                Button("Remove clip", role: .destructive) { model.removeClip() }
                    .font(.tSubhead).foregroundStyle(Color.emberInk).frame(minHeight: 44)
            }
            Text("5 seconds to 2 minutes; longer clips are cut to 2 minutes. It stays on this iPhone.")
                .font(.tFootnote).foregroundStyle(Color.inkTertiary).fixedSize(horizontal: false, vertical: true)
        }
        .card(padding: 20)
    }

    private var appsCard: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            Text("Apps").font(.tHeadline).foregroundStyle(Color.ink)
            ForEach(VideoCheckApp.allCases) { app in
                Toggle(isOn: Binding(get: { model.settings.apps.contains(app) }, set: { on in
                    model.update { settings in
                        settings.apps.removeAll { $0 == app }
                        if on { settings.apps.append(app) }
                    }
                })) {
                    HStack(spacing: Space.xs) {
                        Text(app.name).font(.tBody).foregroundStyle(Color.ink)
                        if model.seen[app.rawValue] != nil {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.slate)
                                .accessibilityLabel("Automation works")
                        }
                    }
                }
                .tint(Color.slate)
                .frame(minHeight: 44)
            }
            Text("A check mark shows once an app's automation has run.")
                .font(.tFootnote).foregroundStyle(Color.inkTertiary)
        }
        .card(padding: 20)
    }

    private var freeCard: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            Text("After \"Yes\", the app stays free for").font(.tHeadline).foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: Space.xs) {
                ForEach(VideoCheckSettings.freeChoices, id: \.self) { minutes in
                    ChoiceChip(title: "\(minutes) min", isOn: model.settings.freeMinutes == minutes, fillsWidth: true) {
                        model.update { $0.freeMinutes = minutes }
                    }
                }
            }
        }
        .card(padding: 20)
    }

    private var stepsCard: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            Text("Set up each app in Shortcuts").font(.tHeadline).foregroundStyle(Color.ink)
            ForEach(Array(Self.steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
                    Text("\(index + 1).").font(.tBody.monospacedDigit()).foregroundStyle(Color.inkSecondary)
                    Text(step).font(.tBody).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
            Button("Open Shortcuts") {
                if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
            }
            .font(.tSubhead.weight(.semibold)).foregroundStyle(Color.ink).frame(minHeight: 44)
            Text("iOS doesn't let an app play a video inside another app, so a Shortcuts automation opens Tapout instead.")
                .font(.tFootnote).foregroundStyle(Color.inkTertiary).fixedSize(horizontal: false, vertical: true)
        }
        .card(padding: 20)
    }

    static let steps = [
        "Open the Shortcuts app and tap Automation, then +.",
        "Choose App, pick the app (for example Instagram), tick Is Opened, and choose Run Immediately.",
        "Tap Next, search for Tapout, and add Video Check.",
        "Set its App to the same app, then tap Done.",
        "Repeat for each app you chose.",
    ]
}
