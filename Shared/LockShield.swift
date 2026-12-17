import Foundation
import ManagedSettings
import DeviceActivity

extension ManagedSettingsStore.Name {
    static let lockdown = Self("lockdown")
}

extension DeviceActivityName {
    static let lockdown = Self("lockdown")
}

/// Turns the shield on or off.
/// The app starts it; the monitor extension (or the app, as a backup) ends it.
enum LockShield {
    static var store: ManagedSettingsStore { ManagedSettingsStore(named: .lockdown) }

    /// Blocks every app and site except the allowed ones.
    static func blockEverything(exceptApps: Set<ApplicationToken>, exceptSites: Set<WebDomainToken>) {
        let s = store
        s.clearAllSettings()
        s.shield.applicationCategories = .all(except: exceptApps)
        s.shield.webDomainCategories = .all(except: exceptSites)
    }

    /// Blocks only the chosen categories, apps and sites, minus the allowed ones.
    static func block(
        categories: Set<ActivityCategoryToken>,
        apps: Set<ApplicationToken>,
        sites: Set<WebDomainToken>,
        exceptApps: Set<ApplicationToken>,
        exceptSites: Set<WebDomainToken>
    ) {
        let s = store
        s.clearAllSettings()
        if !categories.isEmpty {
            s.shield.applicationCategories = .specific(categories, except: exceptApps)
            s.shield.webDomainCategories = .specific(categories, except: exceptSites)
        }
        let blockedApps = apps.subtracting(exceptApps)
        if !blockedApps.isEmpty { s.shield.applications = blockedApps }
        let blockedSites = sites.subtracting(exceptSites)
        if !blockedSites.isEmpty { s.shield.webDomains = blockedSites }
    }

    static func off() {
        store.clearAllSettings()
    }
}
