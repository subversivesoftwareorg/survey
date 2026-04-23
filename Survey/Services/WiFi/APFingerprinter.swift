import Foundation

// MARK: - Types

enum APCategory: String, Codable {
    case mobileHotspot = "mobile_hotspot"
    case wifiDirect    = "wifi_direct"
    case ispGateway    = "isp_gateway"
    case homeRouter    = "home_router"
    case corporate     = "corporate"
    case venue         = "venue"
    case transit       = "transit"
    case retail        = "retail"
    case iotAP         = "iot_ap"
    case unknown       = "unknown"

    var displayName: String {
        switch self {
        case .mobileHotspot: "Mobile Hotspot"
        case .wifiDirect:    "Wi-Fi Direct"
        case .ispGateway:    "ISP Gateway"
        case .homeRouter:    "Home Router"
        case .corporate:     "Corporate / Enterprise"
        case .venue:         "Public Venue"
        case .transit:       "Transit / In-Flight"
        case .retail:        "Retail Store"
        case .iotAP:         "IoT / Device AP"
        case .unknown:       "Unknown"
        }
    }

    var systemImage: String {
        switch self {
        case .mobileHotspot: "iphone.radiowaves.left.and.right"
        case .wifiDirect:    "wifi.router"
        case .ispGateway:    "building.2"
        case .homeRouter:    "house.fill"
        case .corporate:     "building.columns.fill"
        case .venue:         "fork.knife"
        case .transit:       "airplane"
        case .retail:        "cart.fill"
        case .iotAP:         "cpu"
        case .unknown:       "wifi"
        }
    }
}

enum SecurityGrade: String, Comparable {
    case a = "A"
    case b = "B"
    case c = "C"
    case d = "D"
    case f = "F"

    static func < (lhs: SecurityGrade, rhs: SecurityGrade) -> Bool {
        let order: [SecurityGrade] = [.a, .b, .c, .d, .f]
        let li = order.firstIndex(of: lhs) ?? 4
        let ri = order.firstIndex(of: rhs) ?? 4
        return li < ri
    }

    var color: String {
        switch self {
        case .a: "green"
        case .b: "mint"
        case .c: "yellow"
        case .d: "orange"
        case .f: "red"
        }
    }

    var description: String {
        switch self {
        case .a: "Excellent security"
        case .b: "Good security"
        case .c: "Moderate security"
        case .d: "Weak security"
        case .f: "Open / No encryption"
        }
    }
}

struct APFingerprint {
    let category: APCategory
    let categoryLabel: String
    let securityGrade: SecurityGrade
    let channelDescription: String
    let snr: Int
    let observations: [String]
}

// MARK: - Pattern model (mirrors JSON)

private struct FingerprintPattern: Decodable {
    struct SSIDRule: Decodable {
        let type: String   // "exact" | "prefix" | "suffix" | "contains"
        let value: String
    }
    let id: String
    let category: APCategory
    let label: String
    let ssidRules: [SSIDRule]
    let ouiHints: [String]
    let priority: Int
}

private struct PatternDatabase: Decodable {
    let version: String
    let patterns: [FingerprintPattern]
}

// MARK: - APFingerprinter

@Observable
final class APFingerprinter {
    private var patterns: [FingerprintPattern] = []

    init() {
        loadPatterns()
    }

    // MARK: Public API

    func fingerprint(
        ssid: String,
        bssid: String?,
        security: String,    // CWSecurity description string
        isSecure: Bool,
        rssi: Int,
        noise: Int,
        channelNumber: Int,
        channelBand: String  // "2.4 GHz" | "5 GHz" | "6 GHz" | "Unknown"
    ) -> APFingerprint {
        let category = classify(ssid: ssid, bssid: bssid)
        let grade = securityGrade(security: security, isSecure: isSecure)
        let snr = rssi - noise
        let channelDesc = channelNumber > 0
            ? "Ch \(channelNumber) (\(channelBand))"
            : channelBand

        var observations: [String] = []

        // Security observations
        switch grade {
        case .f: observations.append("Open network — traffic not encrypted")
        case .d: observations.append("Weak encryption (WEP) — easily cracked")
        case .c: observations.append("WPA/TKIP encryption — consider upgrading to WPA2/3")
        case .b: observations.append("WPA2 encryption — good baseline security")
        case .a: observations.append("WPA3 encryption — strong modern security")
        }

        // Signal quality
        if snr > 40 {
            observations.append("Excellent signal quality (SNR \(snr) dB)")
        } else if snr > 25 {
            observations.append("Good signal quality (SNR \(snr) dB)")
        } else if snr > 10 {
            observations.append("Fair signal quality (SNR \(snr) dB)")
        } else {
            observations.append("Weak signal (SNR \(snr) dB) — may cause connectivity issues")
        }

        // Band observations
        if channelBand == "2.4 GHz" {
            observations.append("2.4 GHz band — longer range, more interference")
        } else if channelBand == "5 GHz" {
            observations.append("5 GHz band — faster, shorter range")
        } else if channelBand == "6 GHz" {
            observations.append("6 GHz band (Wi-Fi 6E) — latest standard")
        }

        // Category-specific observations
        switch category.category {
        case .mobileHotspot:
            observations.append("Personal hotspot — data may be metered")
        case .corporate:
            observations.append("Enterprise network — likely monitored")
        case .venue:
            observations.append("Public venue network — avoid sensitive activity")
        case .transit:
            observations.append("Transit WiFi — often unencrypted or captive portal")
        case .iotAP:
            observations.append("Device-mode AP — temporary setup network")
        default: break
        }

        return APFingerprint(
            category: category.category,
            categoryLabel: category.label,
            securityGrade: grade,
            channelDescription: channelDesc,
            snr: snr,
            observations: observations
        )
    }

    // MARK: Private helpers

    private func classify(ssid: String, bssid: String?) -> (category: APCategory, label: String) {
        let oui = bssid.map { extractOUI($0) }
        var best: (score: Int, category: APCategory, label: String) = (0, .unknown, "Unknown Network")

        for pattern in patterns {
            var score = 0

            for rule in pattern.ssidRules {
                if matches(ssid: ssid, rule: rule) {
                    score = max(score, pattern.priority)
                    break
                }
            }

            if let oui, score == 0 {
                for hint in pattern.ouiHints {
                    if oui.uppercased().hasPrefix(hint.uppercased()) {
                        score = max(score, pattern.priority / 2)
                        break
                    }
                }
            }

            if score > best.score {
                best = (score, pattern.category, pattern.label)
            }
        }

        return (best.category, best.label)
    }

    private func matches(ssid: String, rule: FingerprintPattern.SSIDRule) -> Bool {
        let s = ssid.lowercased()
        let v = rule.value.lowercased()
        switch rule.type {
        case "exact":    return s == v
        case "prefix":   return s.hasPrefix(v)
        case "suffix":   return s.hasSuffix(v)
        case "contains": return s.contains(v)
        default:         return false
        }
    }

    private func securityGrade(security: String, isSecure: Bool) -> SecurityGrade {
        if !isSecure || security == "None" { return .f }
        let s = security.lowercased()
        if s.contains("wpa3")       { return .a }
        if s.contains("transition") { return .b }  // WPA2/WPA3 Transition
        if s.contains("wpa2")       { return .b }
        if s.contains("wpa")        { return .c }
        if s.contains("wep")        { return .d }
        // isSecure but unrecognised — assume WPA2 level
        return .b
    }

    private func extractOUI(_ bssid: String) -> String {
        let parts = bssid.components(separatedBy: ":")
        guard parts.count >= 3 else { return "" }
        return parts[0...2].joined(separator: ":")
    }

    private func loadPatterns() {
        guard let url = Bundle.main.url(forResource: "ap_fingerprint_patterns", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return }
        let db = try? JSONDecoder().decode(PatternDatabase.self, from: data)
        patterns = db?.patterns ?? []
    }
}
