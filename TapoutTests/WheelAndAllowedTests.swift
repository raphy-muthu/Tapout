import FamilyControls
import Foundation
import Testing
@testable import Tapout

/// The six-screen wheel, and always-allowed apps kept per mode and per daily limit.
struct WheelTabTests {
    @Test func theWheelHoldsSixScreensInOrder() {
        #expect(AppTab.allCases == [.home, .modes, .places, .limits, .videoCheck, .insights])
        #expect(AppTab.videoCheck.title == "Video Check")
    }

    @Test func steppingStopsAtTheEnds() {
        #expect(AppTab.home.stepped(by: -1) == .home)
        #expect(AppTab.home.stepped(by: 1) == .modes)
        #expect(AppTab.places.stepped(by: 2) == .videoCheck)
        #expect(AppTab.insights.stepped(by: 1) == .insights)
    }
}

struct PerModeAllowedTests {
    @Test func modesAndLimitsSavedBeforeTheChangeDecodeWithNoListOfTheirOwn() throws {
        let mode = Mode(name: "Work")
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(mode)) as! [String: Any]
        json["allowed"] = nil
        let old = try JSONDecoder().decode(Mode.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(old.allowed == nil)

        let limit = DailyLimit(name: "Social")
        var limitJSON = try JSONSerialization.jsonObject(with: JSONEncoder().encode(limit)) as! [String: Any]
        limitJSON["allowed"] = nil
        let oldLimit = try JSONDecoder().decode(DailyLimit.self, from: JSONSerialization.data(withJSONObject: limitJSON))
        #expect(oldLimit.allowed == nil)
    }

    @Test func aListOfItsOwnRoundTrips() throws {
        let mode = Mode(name: "Sleep", allowed: FamilyActivitySelection())
        let back = try JSONDecoder().decode(Mode.self, from: JSONEncoder().encode(mode))
        #expect(back.allowed != nil)
    }

    @Test func resolvingWritesTheStarterListIntoALimit() {
        let store = SharedStore(defaults: UserDefaults(suiteName: "tapout.test.allowed.\(UUID().uuidString)")!)
        let resolved = store.resolved(DailyLimit(name: "Social"))
        #expect(resolved.allowed != nil)
        let own = DailyLimit(name: "Games", allowed: FamilyActivitySelection())
        #expect(store.resolved(own).allowed == own.allowed)
    }

    @MainActor @Test func aSavedLimitCarriesItsOwnList() {
        let model = LimitsModel.preview()
        model.save(DailyLimit(name: "Social"))
        #expect(model.limits.first?.allowed != nil)
    }

    @Test func emptyListsCountAsStricter() {
        let old = DailyLimit(name: "Social", allowed: nil)
        let new = DailyLimit(id: old.id, name: "Social", allowed: FamilyActivitySelection())
        #expect(DailyLimit.isStricter(new, than: old))
    }
}
