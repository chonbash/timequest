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
                    Stepper("Через \(model.leaseSeconds / 60) мин истечёт",
                            value: $model.leaseSeconds, in: 900...7200, step: 900)
                    Button("Запустить таймер + щит") { model.startLease() }
                    Button("Остановить таймер") { model.stopLease() }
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

    // MARK: - Local expiry

    func startLease() {
        guard !selection.applicationTokens.isEmpty else {
            append("lease: select an app first")
            return
        }
        SharedProbeSelection.save(selection)
        Self.store.shield.applications = selection.applicationTokens

        let now = Date()
        let end = now.addingTimeInterval(TimeInterval(leaseSeconds))
        let calendar = Calendar.current
        let startComponents = calendar.dateComponents([.hour, .minute, .second], from: now)
        let endComponents = calendar.dateComponents([.hour, .minute, .second], from: end)

        let schedule = DeviceActivitySchedule(
            intervalStart: startComponents,
            intervalEnd: endComponents,
            repeats: false
        )
        do {
            Self.activityCenter.stopMonitoring([Self.leaseName])
            try Self.activityCenter.startMonitoring(Self.leaseName, during: schedule)
            append("lease started: \(leaseSeconds)s, monitoring \(Self.leaseName.rawValue)")
        } catch {
            append("startMonitoring failed: \(error.localizedDescription)")
        }
    }

    func stopLease() {
        Self.activityCenter.stopMonitoring([Self.leaseName])
        append("lease monitoring stopped")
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
