import Foundation
import Security

/// Daily limits' own passes: 3 a week, refilled each Monday at 00:00. Separate from the lock's 5 emergency passes.
enum LimitPasses {
    static let perWeek = 3

    /// Monday-first weeks in the calendar's time zone.
    static func weekCalendar(from calendar: Calendar) -> Calendar {
        var week = Calendar(identifier: .iso8601)
        week.timeZone = calendar.timeZone
        return week
    }

    static func weekStart(of date: Date, calendar: Calendar) -> Date {
        let week = weekCalendar(from: calendar)
        return week.dateInterval(of: .weekOfYear, for: date)?.start ?? week.startOfDay(for: date)
    }

    /// Whether `use` counts against this week. A use dated before this week's Monday still counts when the
    /// monotonic clock says it was really less long ago than the clock claims (the clock was moved forward to
    /// reach Monday early). After a restart only the dates are left.
    static func countsThisWeek(_ use: LimitPassUse, now: Date, clock: ClockAnchor?, calendar: Calendar) -> Bool {
        let start = weekStart(of: now, calendar: calendar)
        if use.date >= start { return true }
        guard let real = use.anchor?.elapsed(until: clock) else { return false }
        let claimed = now.timeIntervalSince(use.date)
        return real < start.timeIntervalSince(use.date) - 60 && real < claimed - 60
    }

    static func left(uses: [LimitPassUse], now: Date, clock: ClockAnchor?, calendar: Calendar) -> Int {
        let spent = Set(uses).filter { countsThisWeek($0, now: now, clock: clock, calendar: calendar) }.count
        return max(0, perWeek - spent)
    }
}

/// A second record of limit passes spent, beside the App Group, so deleting and reinstalling the app doesn't
/// refill them. Like the emergency passes' vault, it only ever grows.
protocol LimitPassVaulting {
    func uses() -> [LimitPassUse]
    @discardableResult func add(_ use: LimitPassUse) -> Bool
}

struct KeychainLimitPassVault: LimitPassVaulting {
    var service = "com.raphymuthu.tapout.limitpasses"
    private let account = "uses"
    /// Uses older than this are dropped, so the item stays small.
    static let keep: TimeInterval = 60 * 86_400

    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }

    func uses() -> [LimitPassUse] { read() ?? [] }

    /// nil when the Keychain couldn't be read (as opposed to empty).
    private func read() -> [LimitPassUse]? {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &result)
        if status == errSecItemNotFound { return [] }
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return (try? JSONDecoder().decode([LimitPassUse].self, from: data)) ?? []
    }

    @discardableResult
    func add(_ use: LimitPassUse) -> Bool {
        guard let stored = read() else { return false }
        let kept = (stored + [use]).filter { use.date.timeIntervalSince($0.date) < Self.keep }
        guard let data = try? JSONEncoder().encode(Array(Set(kept))) else { return false }
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecSuccess { return true }
        guard status == errSecItemNotFound else { return false }
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    #if DEBUG
    func delete() { SecItemDelete(query as CFDictionary) }
    #endif
}

/// In memory, for previews and tests.
final class MemoryLimitPassVault: LimitPassVaulting {
    private var stored: [LimitPassUse]
    init(_ uses: [LimitPassUse] = []) { stored = uses }
    func uses() -> [LimitPassUse] { stored }
    @discardableResult func add(_ use: LimitPassUse) -> Bool {
        stored.append(use)
        return true
    }
}
