import Foundation

final class FreeQuotaStore {
    private let defaults: UserDefaults
    private let lifetimeKey = "freeLifetimeCleanedBytes"
    private let monthKey = "freeQuotaMonth"
    private let monthlyKey = "freeMonthlyCleanedBytes"
    private let firstCleanupAllowance: Int64 = 2 * 1_024 * 1_024 * 1_024
    private let monthlyAllowance: Int64 = 500 * 1_024 * 1_024

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var remainingBytes: Int64 {
        let lifetime = Int64(defaults.object(forKey: lifetimeKey) as? Int ?? 0)
        if lifetime == 0 { return firstCleanupAllowance }
        resetMonthIfNeeded()
        let used = Int64(defaults.object(forKey: monthlyKey) as? Int ?? 0)
        return max(0, monthlyAllowance - used)
    }

    func record(bytes: Int64) {
        resetMonthIfNeeded()
        let lifetime = Int64(defaults.object(forKey: lifetimeKey) as? Int ?? 0)
        let monthly = Int64(defaults.object(forKey: monthlyKey) as? Int ?? 0)
        defaults.set(clampedInt(lifetime + bytes), forKey: lifetimeKey)
        defaults.set(clampedInt(monthly + bytes), forKey: monthlyKey)
    }

    private func resetMonthIfNeeded() {
        let month = Self.monthKey(for: .now)
        guard defaults.string(forKey: monthKey) != month else { return }
        defaults.set(month, forKey: monthKey)
        defaults.set(0, forKey: monthlyKey)
    }

    private static func monthKey(for date: Date) -> String {
        let components = Calendar(identifier: .gregorian).dateComponents([.year, .month], from: date)
        return "\(components.year ?? 0)-\(components.month ?? 0)"
    }

    private func clampedInt(_ value: Int64) -> Int {
        Int(min(value, Int64(Int.max)))
    }
}

