import Foundation
import FamilyControls

/// Shared by the app and the extension. Duplicated in the extension target on purpose:
/// an app-extension target cannot link the host app's code.
///
/// Both targets declare the App Group `group.com.timequest.probe` and the Family Controls
/// entitlement; without them `UserDefaults(suiteName:)` silently returns nil and the
/// extension never sees the child's selection.
enum SharedProbeSelection {
    static let suiteName = "group.com.timequest.probe"
    static let key = "selection"
    static let leaseEndKey = "lease.end"

    static func load() -> FamilyActivitySelection? {
        guard let data = UserDefaults(suiteName: suiteName)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
    }

    static func save(_ selection: FamilyActivitySelection) {
        guard let data = try? JSONEncoder().encode(selection) else { return }
        UserDefaults(suiteName: suiteName)?.set(data, forKey: key)
    }

    /// Absolute end of the granted interval. Used for self-heal when the extension callback
    /// never fired (device idle, extension not loaded, monitoring not registered).
    static func saveLeaseEnd(_ date: Date?) {
        let defaults = UserDefaults(suiteName: suiteName)
        if let date = date {
            defaults?.set(date.timeIntervalSince1970, forKey: leaseEndKey)
        } else {
            defaults?.removeObject(forKey: leaseEndKey)
        }
    }

    static func leaseEnd() -> Date? {
        let defaults = UserDefaults(suiteName: suiteName)
        guard defaults?.object(forKey: leaseEndKey) != nil else { return nil }
        let stamp = defaults?.double(forKey: leaseEndKey) ?? 0
        return stamp > 0 ? Date(timeIntervalSince1970: stamp) : nil
    }
}
