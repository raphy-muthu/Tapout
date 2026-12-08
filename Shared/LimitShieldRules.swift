import FamilyControls
import Foundation
import ManagedSettings

/// Which screen a shielded app gets. The lock's "Sealed" wins over "Limit reached" whenever the lock shields the
/// app too (decision D10), so a limit pass is never offered for an app the lock still holds.
enum LimitShieldRules {
    static func lockCovers(application: ApplicationToken?, category: ActivityCategoryToken?, store: SharedStore) -> Bool {
        guard case .locked = store.session else { return false }
        let plan = store.activeShieldPlan
        if let application, plan.applications.contains(application) { return true }
        if let category, plan.categories.contains(category) {
            return application.map { !plan.allowedApplications.contains($0) } ?? true
        }
        return false
    }
}
