import Foundation
import FamilyControls
import DeviceActivity

@MainActor
final class LockModel: ObservableObject {
    @Published private(set) var authorized = AuthorizationCenter.shared.authorizationStatus == .approved
    @Published private(set) var endDate: Date?
    @Published var errorText: String?
    /// Apps and sites that stay usable during a lock. Saved between launches.
    @Published var allowed = FamilyActivitySelection() {
        didSet {
            if let data = try? JSONEncoder().encode(allowed) {
                UserDefaults.standard.set(data, forKey: allowedKey)
            }
        }
    }

    private let endKey = "lockEndDate"
    private let allowedKey = "allowedSelection"

    init() {
        endDate = UserDefaults.standard.object(forKey: endKey) as? Date
        if let data = UserDefaults.standard.data(forKey: allowedKey),
           let saved = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            allowed = saved
        }
        refresh()
    }

    var allowedCount: Int { allowed.applicationTokens.count + allowed.webDomainTokens.count }

    var isLocked: Bool { endDate != nil }

    func requestPermission() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        } catch {
            errorText = "Screen Time permission wasn't given: \(error.localizedDescription)"
        }
        authorized = AuthorizationCenter.shared.authorizationStatus == .approved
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

        LockShield.on(allowedApps: allowed.applicationTokens, allowedSites: allowed.webDomainTokens)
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
