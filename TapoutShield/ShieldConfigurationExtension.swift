import ManagedSettings
import ManagedSettingsUI
import UIKit

/// The block screen from design/screens/Block.dc.html: the app's own sealed ember orb (pre-rendered,
/// see ShieldOrbArt; the glass one with the Lab's Living glass switch), "Sealed" and "Tap a tag to open this app.", dark only. iOS shows a button whatever
/// the design says, so it is an ember Close. The system font is the only one a shield can use.
/// A daily limit's apps get "Limit reached" instead, unless the lock also shields them (the lock wins, D10).
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        LimitShield.configuration(application: application.token, category: nil) ?? SealedShield.configuration
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        LimitShield.configuration(application: application.token, category: category.token) ?? SealedShield.configuration
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        LimitShield.configuration(webDomain: webDomain.token) ?? SealedShield.configuration
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        LimitShield.configuration(webDomain: webDomain.token) ?? SealedShield.configuration
    }
}

/// "Limit reached": the limit's name, when it opens again, Close, and a limit pass while any are left.
enum LimitShield {
    static func configuration(application: ApplicationToken?, category: ActivityCategoryToken?) -> ShieldConfiguration? {
        let store = SharedStore.appGroup()
        guard !LimitShieldRules.lockCovers(application: application, category: category, store: store) else { return nil }
        let engine = LimitEngine.extensionLive(store: store)
        return engine.blockingLimit(application: application, category: category).map { make($0, engine: engine) }
    }

    static func configuration(webDomain: WebDomainToken?) -> ShieldConfiguration? {
        let store = SharedStore.appGroup()
        guard store.session == .unlocked else { return nil }
        let engine = LimitEngine.extensionLive(store: store)
        return engine.blockingLimit(webDomain: webDomain).map { make($0, engine: engine) }
    }

    private static func make(_ limit: DailyLimit, engine: LimitEngine) -> ShieldConfiguration {
        let left = engine.passesLeft()
        return ShieldConfiguration(
            backgroundBlurStyle: nil,
            backgroundColor: SealedShield.color("bg"),
            icon: SealedShield.icon,
            title: ShieldConfiguration.Label(text: "Limit reached", color: SealedShield.color("ink")),
            subtitle: ShieldConfiguration.Label(text: "\(limit.name) opens again at midnight.",
                                                color: SealedShield.color("ink-secondary")),
            primaryButtonLabel: ShieldConfiguration.Label(text: "Close", color: SealedShield.color("on-ember")),
            primaryButtonBackgroundColor: SealedShield.color("ember"),
            secondaryButtonLabel: left > 0
                ? ShieldConfiguration.Label(text: "Use a limit pass (\(left) left)", color: SealedShield.color("ink-secondary"))
                : nil
        )
    }
}

enum SealedShield {
    static var configuration: ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: nil,
            backgroundColor: color("bg"),
            icon: icon,
            title: ShieldConfiguration.Label(text: "Sealed", color: color("ink")),
            subtitle: ShieldConfiguration.Label(text: "Tap a tag to open this app.", color: color("ink-secondary")),
            primaryButtonLabel: ShieldConfiguration.Label(text: "Close", color: color("on-ember")),
            primaryButtonBackgroundColor: color("ember"),
            secondaryButtonLabel: nil
        )
    }

    /// The app's glass orb, pre-rendered (see ShieldOrbArt). The drawn fallback only shows if the asset is missing.
    static var icon: UIImage {
        let name = LivingGlassMirror.shieldImageName(glass: LivingGlassMirror.isOn())
        return UIImage(named: name, in: .main, compatibleWith: dark)?.withRenderingMode(.alwaysOriginal) ?? fallbackOrb
    }

    /// A flat ember orb: a ring, a faint halo, the solid orb and its highlight.
    private static var fallbackOrb: UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 120, height: 120)).image { context in
            let cg = context.cgContext
            let ember = color("ember")
            cg.setStrokeColor(ember.cgColor)
            cg.setLineWidth(3)
            cg.strokeEllipse(in: CGRect(x: 6, y: 6, width: 108, height: 108))
            cg.setFillColor(ember.withAlphaComponent(0.18).cgColor)
            cg.fillEllipse(in: CGRect(x: 20, y: 20, width: 80, height: 80))
            cg.setFillColor(ember.cgColor)
            cg.fillEllipse(in: CGRect(x: 30, y: 30, width: 60, height: 60))
            cg.setFillColor(color("ink").withAlphaComponent(0.85).cgColor)
            cg.fillEllipse(in: CGRect(x: 42, y: 43, width: 18, height: 12))
        }
    }

    private static let dark = UITraitCollection(userInterfaceStyle: .dark)

    /// A design-system colour from this extension's asset catalog, always in its dark appearance.
    static func color(_ name: String) -> UIColor {
        (UIColor(named: name, in: .main, compatibleWith: dark) ?? .gray).resolvedColor(with: dark)
    }
}
