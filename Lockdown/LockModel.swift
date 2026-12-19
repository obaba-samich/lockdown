import Foundation
import FamilyControls
import DeviceActivity

@MainActor
final class LockModel: ObservableObject {
    @Published private(set) var authorized = AuthorizationCenter.shared.authorizationStatus == .approved
    @Published private(set) var endDate: Date?
    @Published var errorText: String?
    /// Saved block setups. Always has at least one.
    @Published var presets: [Preset] = [] {
        didSet {
            if let data = try? JSONEncoder().encode(presets) {
                UserDefaults.standard.set(data, forKey: presetsKey)
            }
        }
    }
    @Published var selectedPresetID: UUID? {
        didSet { UserDefaults.standard.set(selectedPresetID?.uuidString, forKey: selectedKey) }
    }

    private let endKey = "lockEndDate"
    private let presetsKey = "presets"
    private let selectedKey = "selectedPreset"
    private let oldAllowedKey = "allowedSelection"

    init() {
        let defaults = UserDefaults.standard
        endDate = defaults.object(forKey: endKey) as? Date
        if let data = defaults.data(forKey: presetsKey),
           let saved = try? JSONDecoder().decode([Preset].self, from: data), !saved.isEmpty {
            presets = saved
        } else {
            // First run (or v1): start with "All apps", keeping v1's allowed apps.
            var all = Preset.allApps()
            if let data = defaults.data(forKey: oldAllowedKey),
               let old = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
                all.allow = old
            }
            presets = [all]
        }
        selectedPresetID = defaults.string(forKey: selectedKey).flatMap(UUID.init(uuidString:))
        if selectedPreset == nil { selectedPresetID = presets.first?.id }
        refresh()
    }

    var selectedPreset: Preset? { presets.first { $0.id == selectedPresetID } }

    func addPreset() -> Preset {
        let p = Preset(name: "New preset", blockEverything: false)
        presets.append(p)
        return p
    }

    func deletePresets(at offsets: IndexSet) {
        guard presets.count > offsets.count else { return } // keep at least one
        presets.remove(atOffsets: offsets)
        if selectedPreset == nil { selectedPresetID = presets.first?.id }
    }

    var isLocked: Bool { endDate != nil }

    @Published private(set) var requestingPermission = false

    func requestPermission() async {
        // iOS takes a second to answer; a second tap used to start a second request,
        // which failed with a "conflict" error even though the first one went through.
        guard !requestingPermission else { return }
        requestingPermission = true
        defer { requestingPermission = false }
        var failure: Error?
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        } catch {
            failure = error
        }
        authorized = AuthorizationCenter.shared.authorizationStatus == .approved
        // Only complain if access really wasn't given.
        if !authorized, let failure {
            errorText = "Screen Time permission wasn't given: \(failure.localizedDescription)"
        }
    }

    /// When a lock started now would end. Rounded up to a whole minute, because iOS fires
    /// DeviceActivity callbacks on minute boundaries; an end at :45 seconds unlocked up to a minute late.
    static func endDate(for duration: TimeInterval, from now: Date = Date()) -> Date {
        let minutes = max(1, Int((duration / 60).rounded()))
        let raw = now.addingTimeInterval(TimeInterval(minutes * 60)).timeIntervalSinceReferenceDate
        return Date(timeIntervalSinceReferenceDate: (raw / 60).rounded(.up) * 60)
    }

    /// Starts a lock. There is no matching cancel.
    func lock(for duration: TimeInterval) {
        guard let preset = selectedPreset, preset.blocksSomething else {
            errorText = "Pick what this preset blocks first."
            return
        }
        let now = Date()
        let end = Self.endDate(for: duration, from: now)

        // iOS refuses schedules shorter than 15 minutes. For short locks, make the schedule
        // 16+ minutes and end the lock on the "warning" that fires that many minutes before its end.
        let minSchedule: TimeInterval = 16 * 60
        let scheduleEnd = max(end, Self.endDate(for: minSchedule, from: now))
        let padMinutes = Int((scheduleEnd.timeIntervalSince(end) / 60).rounded())
        let warning = padMinutes > 0 ? DateComponents(minute: padMinutes) : nil

        let parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let cal = Calendar.current
        let schedule = DeviceActivitySchedule(
            intervalStart: cal.dateComponents(parts, from: now),
            intervalEnd: cal.dateComponents(parts, from: scheduleEnd),
            repeats: false,
            warningTime: warning
        )

        let center = DeviceActivityCenter()
        center.stopMonitoring([.lockdown])
        do {
            try center.startMonitoring(.lockdown, during: schedule)
        } catch {
            errorText = "Couldn't start the lock: \(error.localizedDescription)"
            return
        }

        preset.applyShield()
        endDate = end
        UserDefaults.standard.set(end, forKey: endKey)
    }

    /// Ends the lock only once its time is up (backup in case the monitor extension didn't run).
    func refresh() {
        authorized = AuthorizationCenter.shared.authorizationStatus == .approved
        guard let end = endDate, end <= Date() else { return }
        LockShield.off()
        DeviceActivityCenter().stopMonitoring([.lockdown])
        endDate = nil
        UserDefaults.standard.removeObject(forKey: endKey)
    }
}
