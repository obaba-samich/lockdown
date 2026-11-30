import Foundation
import ManagedSettings
import DeviceActivity

extension ManagedSettingsStore.Name {
    static let lockdown = Self("lockdown")
}

extension DeviceActivityName {
    static let lockdown = Self("lockdown")
}

/// Turns the shield over every app and website on or off.
/// The app starts it; the monitor extension (or the app, as a backup) ends it.
enum LockShield {
    static var store: ManagedSettingsStore { ManagedSettingsStore(named: .lockdown) }

    /// Blocks everything except the allowed apps and sites.
    static func on(allowedApps: Set<ApplicationToken> = [], allowedSites: Set<WebDomainToken> = []) {
        let s = store
        s.shield.applicationCategories = .all(except: allowedApps)
        s.shield.webDomainCategories = .all(except: allowedSites)
    }

    static func off() {
        store.clearAllSettings()
    }
}
