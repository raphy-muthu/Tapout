import FamilyControls
import Foundation

/// The "When should it lock?" choices.
enum FocusWindow: String, CaseIterable, Identifiable {
    case mornings, afternoons, evenings

    var id: Self { self }
    var title: String { rawValue.capitalized }

    /// Minutes after midnight.
    var start: Int {
        switch self {
        case .mornings: 9 * 60
        case .afternoons: 13 * 60
        case .evenings: 18 * 60
        }
    }

    var end: Int {
        switch self {
        case .mornings: 12 * 60
        case .afternoons: 17 * 60
        case .evenings: 21 * 60
        }
    }
}

/// Onboarding's answers, saved together on the last step.
struct OnboardingDraft {
    static let stepCount = 6

    var step = 1
    var selection = FamilyActivitySelection()
    var alwaysAllowed = FamilyActivitySelection()
    var window: FocusWindow?
    /// The owner's own times, instead of one of the windows. Minutes after midnight.
    var usesCustomTime = false
    var customStart = 9 * 60
    var customEnd = 17 * 60
    var days: Set<Int> = ModeSchedule.weekdays
    var interests: Set<Interest> = []

    /// The chosen custom time is too short to lock, so the step can't go on.
    var customTimeTooShort: Bool {
        usesCustomTime && !ModeSchedule(days: days, start: customStart, end: customEnd).isRunnable
    }

    /// nil without a time or days; the starter mode then stays manual.
    var schedule: ModeSchedule? {
        if usesCustomTime { return ModeSchedule.make(days: days, start: customStart, end: customEnd) }
        guard let window, !days.isEmpty else { return nil }
        return ModeSchedule(days: days, start: window.start, end: window.end)
    }

    var cta: String {
        switch step {
        case 1: "Get started"
        case 2: "Allow"
        case 3, 4, 5: "Continue"
        default: "Scan tag"
        }
    }

    mutating func advance() {
        step = min(step + 1, Self.stepCount)
    }
}
