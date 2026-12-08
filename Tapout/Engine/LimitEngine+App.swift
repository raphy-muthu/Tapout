import Foundation

extension LimitEngine {
    /// The app's engine: Screen Time on an iPhone, stand-ins in the simulator.
    static func forApp(store: SharedStore = .appGroup()) -> LimitEngine {
        #if targetEnvironment(simulator)
        LimitEngine(store: store, shields: NoShields(), relock: NoRelock(), vault: KeychainLimitPassVault(),
                    clock: ClockAnchor.current)
        #else
        extensionLive(store: store)
        #endif
    }
}
