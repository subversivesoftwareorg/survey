import Foundation
import CoreLocation
import CoreBluetooth

struct PrivacyScore {
    let total: Int // 0-100, higher = more exposed
    let locationScore: Int
    let bluetoothScore: Int
    let wifiScore: Int
    let recommendations: [PrivacyRecommendation]

    var riskLevel: RiskLevel {
        switch total {
        case 0..<25: .low
        case 25..<50: .moderate
        case 50..<75: .high
        default: .critical
        }
    }
}

enum RiskLevel: String {
    case low, moderate, high, critical

    var displayName: String {
        rawValue.capitalized
    }

    var color: String {
        switch self {
        case .low: "green"
        case .moderate: "yellow"
        case .high: "orange"
        case .critical: "red"
        }
    }

    var systemImage: String {
        switch self {
        case .low: "checkmark.shield.fill"
        case .moderate: "shield.fill"
        case .high: "exclamationmark.shield.fill"
        case .critical: "xmark.shield.fill"
        }
    }
}

struct PrivacyRecommendation: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let actionLabel: String?
    let settingsURL: URL?
}

@Observable
final class PrivacyScorer {
    private(set) var currentScore: PrivacyScore?

    func computeScore(
        locationAuth: CLAuthorizationStatus,
        bluetoothState: CBManagerState,
        isConnectedToWiFi: Bool,
        wifiIsSecure: Bool
    ) -> PrivacyScore {
        var locationScore = 0
        var bluetoothScore = 0
        var wifiScore = 0
        var recommendations: [PrivacyRecommendation] = []

        // Location scoring (0-40)
        switch locationAuth {
        case .authorizedAlways:
            locationScore = 40
            recommendations.append(PrivacyRecommendation(
                title: "Location Always On",
                description: "Apps can track your location even when you're not using them. Consider switching to 'While Using'.",
                actionLabel: "Open Privacy Settings",
                settingsURL: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices")
            ))
        case .authorized:
            locationScore = 20
            recommendations.append(PrivacyRecommendation(
                title: "Location Authorized",
                description: "Apps can access your location when open. Review which apps have this permission.",
                actionLabel: "Open Privacy Settings",
                settingsURL: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices")
            ))
        case .denied, .restricted:
            locationScore = 0
        case .notDetermined:
            locationScore = 5
        @unknown default:
            locationScore = 10
        }

        // Bluetooth scoring (0-30)
        switch bluetoothState {
        case .poweredOn:
            bluetoothScore = 20
            recommendations.append(PrivacyRecommendation(
                title: "Bluetooth Active",
                description: "Bluetooth is on. Nearby devices can detect your computer's presence. Turn off when not needed.",
                actionLabel: nil,
                settingsURL: nil
            ))
        case .poweredOff:
            bluetoothScore = 0
        default:
            bluetoothScore = 5
        }

        // WiFi scoring (0-30)
        if isConnectedToWiFi {
            if !wifiIsSecure {
                wifiScore = 30
                recommendations.append(PrivacyRecommendation(
                    title: "Insecure WiFi",
                    description: "You're connected to an open WiFi network. Your traffic may be visible to others.",
                    actionLabel: "Open Network Settings",
                    settingsURL: URL(string: "x-apple.systempreferences:com.apple.preference.network?Wi-Fi")
                ))
            } else {
                wifiScore = 10
            }
        }

        let total = min(locationScore + bluetoothScore + wifiScore, 100)
        let score = PrivacyScore(
            total: total,
            locationScore: locationScore,
            bluetoothScore: bluetoothScore,
            wifiScore: wifiScore,
            recommendations: recommendations
        )
        currentScore = score
        return score
    }
}
