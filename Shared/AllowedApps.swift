import FamilyControls
import ManagedSettings

/// Always-allowed apps belong to each mode and each daily limit, so a "Work" mode can allow Slack while a
/// "Sleep" mode allows only Phone. A mode or limit saved before that has none of its own (`allowed == nil`) and
/// keeps using the starter list from onboarding (`SharedStore.alwaysAllowed`), which also fills new ones.
extension SharedStore {
    func allowed(for mode: Mode) -> FamilyActivitySelection {
        mode.allowed ?? alwaysAllowed
    }

    func allowed(for limit: DailyLimit) -> FamilyActivitySelection {
        limit.allowed ?? alwaysAllowed
    }

    /// `limit` with its allowed apps written in, so it no longer depends on the starter list.
    func resolved(_ limit: DailyLimit) -> DailyLimit {
        var limit = limit
        limit.allowed = allowed(for: limit)
        return limit
    }
}

extension FamilyActivitySelection {
    /// Apps plus categories, for "2 apps" labels.
    var itemCount: Int { applicationTokens.count + categoryTokens.count + webDomainTokens.count }
}

extension FamilyActivitySelection {
    /// A selection of one app.
    static func only(_ token: ApplicationToken) -> FamilyActivitySelection {
        var selection = FamilyActivitySelection()
        selection.applicationTokens = [token]
        return selection
    }
}
