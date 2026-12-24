import DeviceActivity
import ManagedSettings
import Foundation

/// Runs in a separate process. `intervalDidEnd` is the only Apple-sanctioned way to
/// re-apply a shield when the child is not using the app, so this callback is the
/// core of the "Expire" scenario.
///
/// Limitation (documented): the system invokes these callbacks "when the device is in
/// use". A phone left idle past the interval end re-locks on next use, not at the exact
/// second. The probe records the observed delay in the shared log so the limitation can
/// be measured instead of assumed.
final class TimeQuestMonitor: DeviceActivityMonitor {
    private let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("timequest.probe"))

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        SharedProbeLog.append("intervalDidStart \(activity.rawValue)")
        // Начало разрешённого интервала = приложение должно быть ДОСТУПНО.
        // Первая версия здесь ставила щит и тем самым отменяла только что выданное время.
        clearShield(reason: "intervalDidStart")
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        SharedProbeLog.append("intervalDidEnd \(activity.rawValue) at \(Date())")
        applyShieldFromSharedSelection(reason: "intervalDidEnd")
        SharedProbeSelection.saveLeaseEnd(nil)
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name,
                                         activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        SharedProbeLog.append("eventDidReachThreshold \(event.rawValue) at \(Date())")
        applyShieldFromSharedSelection(reason: "threshold")
    }

    private func applyShieldFromSharedSelection(reason: String) {
        guard let selection = SharedProbeSelection.load(),
              !selection.applicationTokens.isEmpty else {
            SharedProbeLog.append("\(reason): no shared selection, nothing to shield")
            return
        }
        store.shield.applications = selection.applicationTokens
        SharedProbeLog.append("\(reason): re-shielded \(selection.applicationTokens.count) app(s)")
    }

    private func clearShield(reason: String) {
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
        SharedProbeLog.append("\(reason): shield cleared for the granted interval")
    }
}

enum SharedProbeLog {
    static let suiteName = "group.com.timequest.probe"
    static let key = "probe.log"

    static func append(_ line: String) {
        let defaults = UserDefaults(suiteName: suiteName)
        var lines = defaults?.stringArray(forKey: key) ?? []
        lines.append("\(Date()): \(line)")
        if lines.count > 200 { lines.removeFirst(lines.count - 200) }
        defaults?.set(lines, forKey: key)
    }
}
