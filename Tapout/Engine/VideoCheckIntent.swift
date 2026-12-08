import AppIntents

extension VideoCheckApp: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "App"
    static let caseDisplayRepresentations: [VideoCheckApp: DisplayRepresentation] = [
        .instagram: "Instagram", .tiktok: "TikTok", .snapchat: "Snapchat", .youtube: "YouTube",
        .x: "X", .reddit: "Reddit", .facebook: "Facebook", .other: "Other app",
    ]
}

/// The Shortcuts action the owner's "When <app> is opened" automation runs. It opens Tapout, which plays the
/// clip and asks "Is it really worth it?".
struct VideoCheckIntent: AppIntent {
    static let title: LocalizedStringResource = "Video Check"
    static let description = IntentDescription("Plays your Video Check clip, then asks if the app is worth it right now.")
    static let openAppWhenRun = true

    @Parameter(title: "App", default: .instagram)
    var app: VideoCheckApp

    static var parameterSummary: some ParameterSummary {
        Summary("Video Check for \(\.$app)")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        VideoCheckModel.shared.handle(app)
        return .result()
    }
}

struct TapoutShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: VideoCheckIntent(), phrases: ["Video Check in \(.applicationName)"],
                    shortTitle: "Video Check", systemImageName: "play.rectangle")
    }
}
