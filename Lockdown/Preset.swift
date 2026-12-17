import Foundation
import FamilyControls

/// A saved "what to block" setup, e.g. "All apps" or "Social media except texting".
struct Preset: Identifiable, Codable {
    var id = UUID()
    var name: String
    /// Block every app and site (except `allow`). When false, only `block` is blocked.
    var blockEverything: Bool
    /// Apps, categories and sites to block (ignored when `blockEverything` is on).
    var block = FamilyActivitySelection()
    /// Apps and sites that always stay usable.
    var allow = FamilyActivitySelection()

    static func allApps() -> Preset {
        Preset(name: "All apps", blockEverything: true)
    }

    var summary: String {
        let allowed = allow.applicationTokens.count + allow.webDomainTokens.count
        var parts: [String] = []
        if blockEverything {
            parts.append("Blocks everything")
        } else {
            let c = block.categoryTokens.count
            let a = block.applicationTokens.count
            let s = block.webDomainTokens.count
            if c > 0 { parts.append("\(c) \(c == 1 ? "category" : "categories")") }
            if a > 0 { parts.append("\(a) \(a == 1 ? "app" : "apps")") }
            if s > 0 { parts.append("\(s) \(s == 1 ? "site" : "sites")") }
            if parts.isEmpty { parts.append("Nothing picked yet") }
        }
        if allowed > 0 { parts.append("\(allowed) always allowed") }
        return parts.joined(separator: " · ")
    }

    /// True if locking with this preset would actually block something.
    var blocksSomething: Bool {
        blockEverything || !block.categoryTokens.isEmpty || !block.applicationTokens.isEmpty || !block.webDomainTokens.isEmpty
    }

    func applyShield() {
        if blockEverything {
            LockShield.blockEverything(exceptApps: allow.applicationTokens, exceptSites: allow.webDomainTokens)
        } else {
            LockShield.block(
                categories: block.categoryTokens,
                apps: block.applicationTokens,
                sites: block.webDomainTokens,
                exceptApps: allow.applicationTokens,
                exceptSites: allow.webDomainTokens
            )
        }
    }
}
