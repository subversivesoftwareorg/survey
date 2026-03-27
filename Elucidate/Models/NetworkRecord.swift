import Foundation
import SwiftData

@Model
final class NetworkRecord {
    var ssid: String
    var bssid: String
    var isSecure: Bool
    var signalStrength: Double
    var manufacturer: String?
    var threatLevel: WiFiThreatLevel
    var threatReasons: [String]
    var connectedAt: Date

    init(
        ssid: String,
        bssid: String,
        isSecure: Bool = true,
        signalStrength: Double = 0,
        manufacturer: String? = nil,
        threatLevel: WiFiThreatLevel = .safe,
        threatReasons: [String] = [],
        connectedAt: Date = .now
    ) {
        self.ssid = ssid
        self.bssid = bssid
        self.isSecure = isSecure
        self.signalStrength = signalStrength
        self.manufacturer = manufacturer
        self.threatLevel = threatLevel
        self.threatReasons = threatReasons
        self.connectedAt = connectedAt
    }
}

enum WiFiThreatLevel: String, Codable, Comparable {
    case high
    case medium
    case low
    case safe

    static func < (lhs: WiFiThreatLevel, rhs: WiFiThreatLevel) -> Bool {
        lhs.sortOrder < rhs.sortOrder
    }

    var sortOrder: Int {
        switch self {
        case .high: 0
        case .medium: 1
        case .low: 2
        case .safe: 3
        }
    }

    var displayName: String {
        switch self {
        case .high: "High Risk"
        case .medium: "Caution"
        case .low: "Low Risk"
        case .safe: "Safe"
        }
    }

    var color: String {
        switch self {
        case .high: "red"
        case .medium: "orange"
        case .low: "yellow"
        case .safe: "green"
        }
    }

    var systemImage: String {
        switch self {
        case .high: "exclamationmark.shield.fill"
        case .medium: "exclamationmark.triangle.fill"
        case .low: "info.circle.fill"
        case .safe: "checkmark.shield.fill"
        }
    }
}
