import ManagedSettings

/// The buttons on Tapout's shields. On "Limit reached", Close counts as saved and "Use a limit pass" counts as a
/// bypass attempt and sends a notification that opens Tapout's pass screen (a shield can't open an app itself).
/// On "Sealed", Close only closes.
final class ShieldActionExtension: ShieldActionDelegate {
    override func handle(action: ShieldAction, for application: ApplicationToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(LimitShieldAction.handle(action, application: application, category: nil, webDomain: nil))
    }

    override func handle(action: ShieldAction, for webDomain: WebDomainToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(LimitShieldAction.handle(action, application: nil, category: nil, webDomain: webDomain))
    }

    override func handle(action: ShieldAction, for category: ActivityCategoryToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(LimitShieldAction.handle(action, application: nil, category: category, webDomain: nil))
    }
}

enum LimitShieldAction {
    static func handle(_ action: ShieldAction, application: ApplicationToken?, category: ActivityCategoryToken?,
                       webDomain: WebDomainToken?) -> ShieldActionResponse {
        let store = SharedStore.appGroup()
        let engine = LimitEngine.extensionLive(store: store)
        let limit: DailyLimit?
        if let webDomain {
            limit = store.session == .unlocked ? engine.blockingLimit(webDomain: webDomain) : nil
        } else if LimitShieldRules.lockCovers(application: application, category: category, store: store) {
            limit = nil
        } else {
            limit = engine.blockingLimit(application: application, category: category)
        }
        guard let limit else { return .close }
        switch action {
        case .primaryButtonPressed:
            engine.recordSaved(limit.id)
            return .close
        case .secondaryButtonPressed:
            engine.recordBypassAttempt(limit.id)
            LocalNotifier().post(title: limit.name, body: "Tap to use a limit pass.")
            return .close
        @unknown default:
            return .close
        }
    }
}
