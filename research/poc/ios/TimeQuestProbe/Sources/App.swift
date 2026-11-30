import SwiftUI
import FamilyControls
import ManagedSettings
import DeviceActivity

/// Minimal probe: authorize as a child, select apps, shield them, clear the shield,
/// and schedule a local expiry that re-shields without the app running.
///
/// This file is deliberately small. It is a feasibility probe, not product code.
@main
struct TimeQuestProbeApp: App {
    @StateObject private var model = ProbeModel()

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
        }
    }
}

struct ContentView: View {
    @ObservedObject var model: ProbeModel

    var body: some View {
        NavigationStack {
            Form {
                Section("Авторизация") {
                    LabeledContent("Статус", value: model.statusText)
                    Button("Запросить авторизацию (.child)") {
                        Task { await model.requestAuthorization() }
                    }
                    Button("Сбросить авторизацию") {
                        model.revokeAuthorization()
                    }
                }

                Section("Выбор приложений") {
                    FamilyActivityPicker(selection: $model.selection)
                        .frame(minHeight: 220)
                    LabeledContent("Выбрано приложений", value: "\(model.selection.applicationTokens.count)")
                    LabeledContent("Выбрано категорий", value: "\(model.selection.categoryTokens.count)")
                }

                Section("Щит") {
                    Button("Поставить щит (Shield)") { model.applyShield() }
                    Button("Снять щит (Clear Shield)") { model.clearShield() }
                    Button("Перечитать состояние") { model.refreshStatus() }
                }

                Section("Локальный таймер (DeviceActivity)") {
                    Stepper("Разрешение на \(model.leaseSeconds / 60) мин",
                            value: $model.leaseSeconds, in: 900...7200, step: 900)
                    LabeledContent("Мониторинг", value: model.monitoringActive ? "активен" : "нет")
                    LabeledContent("Конец разрешения", value: model.leaseEndText)
                    Button("Выдать время: снять щит + запланировать возврат") { model.grantLease() }
                    Button("Вернуть ограничение сейчас") { model.relockNow(reason: "manual relock") }
                    Button("Показать активные мониторинги") { model.listActivities() }
                    Button("Проверить минимальный интервал") { model.probeMinimumInterval() }
                }

                Section("Журнал") {
                    ForEach(Array(model.log.enumerated()), id: \.offset) { _, line in
                        Text(line).font(.footnote.monospaced())
                    }
                    Button("Очистить журнал") { model.log.removeAll() }
                }
            }
            .navigationTitle("TimeQuest Probe")
            .onAppear { model.refreshStatus() }
        }
    }
}

@MainActor
final class ProbeModel: ObservableObject {
    /// A named store isolates the probe's settings from other apps' settings.
    static let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("timequest.probe"))
    static let activityCenter = DeviceActivityCenter()
    static let leaseName = DeviceActivityName("timequest.lease")

    @Published var selection = FamilyActivitySelection()
    @Published var log: [String] = []
    @Published var leaseSeconds: Int = 900
    @Published private(set) var authorization: AuthorizationStatus = AuthorizationCenter.shared.authorizationStatus
    @Published private(set) var monitoringActive: Bool = false
    @Published private(set) var leaseEndText: String = "—"

    /// DeviceActivity rejects intervals shorter than 15 minutes (`intervalTooShort`).
    static let minimumLeaseSeconds = 900

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .medium
        return formatter
    }()

    var statusText: String {
        switch authorization {
        case .notDetermined: return "notDetermined"
        case .denied: return "denied"
        case .approved: return "approved"
        case .approvedWithDataAccess: return "approvedWithDataAccess"
        @unknown default: return "unknown"
        }
    }

    init() {
        // Keep the UI in sync with authorization changes made outside the app.
        NotificationCenter.default.addObserver(
            forName: .init("AuthorizationCenterStatusChanged"), object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refreshStatus() }
        }
    }

    func requestAuthorization() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .child)
            refreshStatus()
            append("authorization requested for .child -> \(statusText)")
        } catch {
            append("authorization failed: \(error.localizedDescription)")
        }
    }

    func revokeAuthorization() {
        AuthorizationCenter.shared.revokeAuthorization { result in
            Task { @MainActor in
                switch result {
                case .success:
                    self.append("authorization revoked")
                case .failure(let error):
                    self.append("revoke failed: \(error.localizedDescription)")
                }
                self.refreshStatus()
            }
        }
    }

    func refreshStatus() {
        authorization = AuthorizationCenter.shared.authorizationStatus
        monitoringActive = Self.activityCenter.activities.contains(Self.leaseName)
        if let end = SharedProbeSelection.leaseEnd() {
            leaseEndText = Self.timeFormatter.string(from: end)
            if end <= Date() {
                if monitoringActive {
                    // The extension should fire intervalDidEnd; wait for it, but record the state.
                    append("lease ended at \(leaseEndText); monitor still registered")
                } else {
                    // The callback never fired (idle device / extension not loaded / monitoring lost).
                    relockNow(reason: "self-heal: lease expired and no monitor is registered")
                }
            }
        } else {
            leaseEndText = "—"
        }
    }

    // MARK: - Shielding

    func applyShield() {
        let tokens = selection.applicationTokens
        if tokens.isEmpty {
            append("shield: nothing selected (pick at least one app)")
            return
        }
        Self.store.shield.applications = tokens
        SharedProbeSelection.save(selection)
        append("shield applied to \(tokens.count) app(s)")
    }

    func clearShield() {
        Self.store.shield.applications = nil
        Self.store.shield.applicationCategories = nil
        Self.store.shield.webDomains = nil
        append("shield cleared")
    }

    // MARK: - Grant / expiry
    //
    // Продуктовая семантика: выдача времени = СНЯТЬ щит и запланировать его возврат.
    // В первой версии probe было наоборот (щит ставился при старте таймера), поэтому
    // сценарий "получить время -> использовать -> потерять доступ" не проверялся.

    /// Grant: clear the shield now, register the local expiry, persist the end time.
    func grantLease() {
        guard !selection.applicationTokens.isEmpty else {
            append("grant: select an app first")
            return
        }
        guard leaseSeconds >= Self.minimumLeaseSeconds else {
            append("grant: minimum lease is 15 min (DeviceActivity intervalTooShort)")
            return
        }
        let calendar = Calendar.current
        let now = Date()
        var end = now.addingTimeInterval(TimeInterval(leaseSeconds))
        if !calendar.isDate(end, inSameDayAs: now) {
            // DeviceActivitySchedule takes hour/minute/second only; an interval cannot cross
            // midnight. Clamp and record it instead of silently scheduling the wrong day.
            end = calendar.date(bySettingHour: 23, minute: 59, second: 30, of: now) ?? end
            append("grant: interval clamped to end of day (schedule does not cross midnight)")
        }

        SharedProbeSelection.save(selection)
        Self.store.shield.applications = nil
        Self.store.shield.applicationCategories = nil
        Self.store.shield.webDomains = nil
        SharedProbeSelection.saveLeaseEnd(end)

        let schedule = DeviceActivitySchedule(
            // Start slightly in the future: a start equal to "now" can already be in the past
            // by the time the system registers the schedule.
            intervalStart: calendar.dateComponents([.hour, .minute, .second], from: now.addingTimeInterval(5)),
            intervalEnd: calendar.dateComponents([.hour, .minute, .second], from: end),
            repeats: false
        )
        do {
            Self.activityCenter.stopMonitoring([Self.leaseName])
            try Self.activityCenter.startMonitoring(Self.leaseName, during: schedule)
            monitoringActive = true
            leaseEndText = Self.timeFormatter.string(from: end)
            append("granted \(leaseSeconds)s: shield cleared, expiry at \(leaseEndText)")
        } catch {
            // Fail closed: never leave the app unshielded because scheduling failed.
            SharedProbeSelection.saveLeaseEnd(nil)
            Self.store.shield.applications = selection.applicationTokens
            monitoringActive = false
            append("startMonitoring failed: \(error.localizedDescription); fail-closed: shield restored")
        }
    }

    func stopLease() {
        Self.activityCenter.stopMonitoring([Self.leaseName])
        monitoringActive = false
        append("lease monitoring stopped")
    }

    /// Restore the restriction immediately (manual, extension callback or self-heal).
    func relockNow(reason: String) {
        let saved = SharedProbeSelection.load() ?? selection
        if saved.applicationTokens.isEmpty {
            append("relock: no saved selection — \(reason)")
        } else {
            Self.store.shield.applications = saved.applicationTokens
            append("shield applied to \(saved.applicationTokens.count) app(s) — \(reason)")
        }
        SharedProbeSelection.saveLeaseEnd(nil)
        Self.activityCenter.stopMonitoring([Self.leaseName])
        monitoringActive = false
        leaseEndText = "—"
    }

    func listActivities() {
        let names = Self.activityCenter.activities.map(\.rawValue)
        append("active monitorings: \(names.isEmpty ? "none" : names.joined(separator: ", "))")
    }

    /// Empirically finds the smallest schedule interval the system accepts.
    /// Apple documents `intervalTooShort` but not the numeric minimum, so the number
    /// (commonly 15 minutes) must be measured, not assumed.
    func probeMinimumInterval() {
        let candidates = [300, 600, 900, 1200, 1800]
        for seconds in candidates {
            let now = Date()
            let end = now.addingTimeInterval(TimeInterval(seconds))
            let cal = Calendar.current
            let schedule = DeviceActivitySchedule(
                intervalStart: cal.dateComponents([.hour, .minute, .second], from: now),
                intervalEnd: cal.dateComponents([.hour, .minute, .second], from: end),
                repeats: false
            )
            let name = DeviceActivityName("tq.probe.\(seconds)")
            do {
                try Self.activityCenter.startMonitoring(name, during: schedule)
                append("probe \(seconds)s: ACCEPTED")
                Self.activityCenter.stopMonitoring([name])
            } catch {
                append("probe \(seconds)s: REJECTED -> \(error)")
            }
        }
        append("probe finished; smallest accepted value above is the empirical minimum")
    }

    func append(_ line: String) {
        log.append(line)
    }
}
