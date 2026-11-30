import Foundation
import FamilyControls

/// Shared by the app and the extension. Duplicated in the extension target on purpose:
/// an app-extension target cannot link the host app's code.
enum SharedProbeSelection {
    static let suiteName = "group.com.timequest.probe"
    static let key = "selection"

    static func load() -> FamilyActivitySelection? {
        guard let data = UserDefaults(suiteName: suiteName)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
    }

    static func save(_ selection: FamilyActivitySelection) {
        guard let data = try? JSONEncoder().encode(selection) else { return }
        UserDefaults(suiteName: suiteName)?.set(data, forKey: key)
    }
}
