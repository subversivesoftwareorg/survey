import Foundation

struct ThreatAssessment {
    let level: WiFiThreatLevel
    let reasons: [String]
    let recommendations: [String]
}

struct SuspiciousSSIDCategory: Codable {
    let threat: String
    let description: String
    let ssids: [String]
}

struct SuspiciousSSIDFile: Codable {
    let version: String
    let categories: [String: SuspiciousSSIDCategory]
}

@Observable
final class ThreatAssessor {
    private var categories: [String: SuspiciousSSIDCategory] = [:]
    private(set) var isLoaded = false

    init() {
        loadDatabase()
    }

    func loadDatabase() {
        guard let url = Bundle.main.url(
            forResource: "suspicious_ssids",
            withExtension: "json"
        ) else {
            print("ThreatAssessor: suspicious_ssids.json not found in bundle")
            return
        }

        do {
            let data = try Data(contentsOf: url)
            let file = try JSONDecoder().decode(SuspiciousSSIDFile.self, from: data)
            categories = file.categories
            isLoaded = true
        } catch {
            print("ThreatAssessor: Failed to decode: \(error)")
        }
    }

    /// Load from raw data (for testing)
    func load(from data: Data) throws {
        let file = try JSONDecoder().decode(SuspiciousSSIDFile.self, from: data)
        categories = file.categories
        isLoaded = true
    }

    /// Assess a network from the saved (preferred) network list.
    func assessSaved(ssid: String, isOpen: Bool) -> ThreatAssessment {
        var reasons: [String] = []
        var recommendations: [String] = []
        var maxThreat: WiFiThreatLevel = .safe

        // Open networks auto-connect to any matching SSID — including malicious twins
        if isOpen {
            reasons.append("Saved as an open (unencrypted) network")
            recommendations.append("Your Mac will auto-join any network with this name, including malicious twins. Remove it or stop using open networks.")
            maxThreat = .high
        }

        // Exact match against suspicious SSID database
        let ssidLower = ssid.lowercased()
        for (categoryName, category) in categories {
            guard category.ssids.contains(where: { $0.lowercased() == ssidLower }) else { continue }
            let threatLevel = WiFiThreatLevel(rawValue: category.threat) ?? .medium
            reasons.append("Matches \(categoryName.replacingOccurrences(of: "_", with: " ")) pattern: \(category.description)")
            switch categoryName {
            case "attack_tools":
                recommendations.append("This SSID is linked to WiFi attack tools. Disconnect and remove it immediately.")
                maxThreat = .high
            case "honeypot_lures":
                recommendations.append("Common honeypot name. Any network with this name could be an attacker. Remove it from saved networks.")
                if threatLevel < maxThreat { maxThreat = threatLevel }
            case "impersonation_targets":
                recommendations.append("Frequently spoofed network. Attackers create fake versions to intercept traffic. Verify before connecting.")
                if maxThreat == .safe { maxThreat = threatLevel }
            case "default_ssids":
                recommendations.append("Default router SSID — easily impersonated. Consider using more specific network names.")
                if maxThreat == .safe { maxThreat = threatLevel }
            default: break
            }
        }

        // Fuzzy keyword check (only if no exact match already flagged it high)
        if maxThreat == .safe || maxThreat == .low {
            let lureKeywords = ["free", "gratis", "gratuit", "public", "open", "hotspot", "guest"]
            if lureKeywords.contains(where: { ssidLower.contains($0) }) {
                reasons.append("SSID contains a common lure keyword (\"\(ssid)\") — often used for honeypots")
                recommendations.append("Networks with lure keywords are frequently used for eavesdropping. Verify the source before trusting it.")
                if maxThreat == .safe { maxThreat = .medium }
            }
        }

        if reasons.isEmpty {
            reasons.append("No known threats detected")
            recommendations.append("Keep this saved network if you trust it. Periodically review and remove networks you no longer need.")
        }

        return ThreatAssessment(level: maxThreat, reasons: reasons, recommendations: recommendations)
    }

    func assess(ssid: String, isSecure: Bool, manufacturer: String?) -> ThreatAssessment {
        var reasons: [String] = []
        var recommendations: [String] = []
        var maxThreat: WiFiThreatLevel = .safe

        // Check open network
        if !isSecure {
            reasons.append("Network has no encryption (open network)")
            recommendations.append("Avoid transmitting sensitive data. Use a VPN if possible.")
            maxThreat = .high
        }

        // Check against suspicious SSID categories
        let ssidLower = ssid.lowercased()
        for (categoryName, category) in categories {
            let matchedSSIDs = category.ssids.filter { $0.lowercased() == ssidLower }
            if !matchedSSIDs.isEmpty {
                let threatLevel = WiFiThreatLevel(rawValue: category.threat) ?? .medium
                reasons.append("SSID matches \(categoryName.replacingOccurrences(of: "_", with: " ")): \(category.description)")

                switch categoryName {
                case "attack_tools":
                    recommendations.append("Disconnect immediately. This SSID is associated with WiFi attack tools.")
                case "honeypot_lures":
                    recommendations.append("This looks like a fake hotspot. Disconnect and use cellular data instead.")
                case "impersonation_targets":
                    recommendations.append("Verify this is the legitimate network. Attackers often create fake versions of popular networks.")
                case "default_ssids":
                    recommendations.append("This router may have default credentials. The network admin should change the default configuration.")
                default:
                    break
                }

                if threatLevel < maxThreat {
                    maxThreat = threatLevel
                }
            }
        }

        // Check unknown manufacturer
        if manufacturer == nil && !reasons.isEmpty {
            reasons.append("Router manufacturer could not be identified from BSSID")
        }

        if reasons.isEmpty {
            reasons.append("No known threats detected")
            recommendations.append("Network appears normal. Continue to practice safe browsing habits.")
        }

        return ThreatAssessment(
            level: maxThreat,
            reasons: reasons,
            recommendations: recommendations
        )
    }
}
