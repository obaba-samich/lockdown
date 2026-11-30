import DeviceActivity

/// iOS runs this when the lock's schedule ends, even if the app is closed,
/// and takes the shield off. (The app turns the shield on itself, with the allowed apps.)
final class LockMonitor: DeviceActivityMonitor {
    // Short locks (under 15 min) end on the warning, because iOS schedules must be 15+ min long.
    override func intervalWillEndWarning(for activity: DeviceActivityName) {
        super.intervalWillEndWarning(for: activity)
        guard activity == .lockdown else { return }
        LockShield.off()
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        guard activity == .lockdown else { return }
        LockShield.off()
    }
}
