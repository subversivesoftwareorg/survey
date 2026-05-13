import Foundation
import UserNotifications

/// Coordinates continuous BLE and WiFi monitoring, dispatching macOS
/// notifications when threats are detected. Runs for the lifetime of
/// the app regardless of which tab is visible.
@Observable
final class BackgroundMonitor {
    private let scanner: BLEScanner
    private let wifiAnalyzer: WiFiAnalyzer
    private let threatAssessor: ThreatAssessor
    private let ouiDatabase: OUIDatabase

    private(set) var isMonitoring = false
    private(set) var alerts: [ThreatAlert] = []
    private(set) var wifiNetworksSeen: Set<String> = []
    private(set) var currentWiFiSSID: String?
    private(set) var currentWiFiIsSecure: Bool = false

    private var wifiTimer: Timer?
    private var notifiedAlertIDs: Set<String> = []

    // Cooldown: don't re-alert for the same threat within 10 minutes
    private var alertCooldowns: [String: Date] = [:]
    private static let cooldownInterval: TimeInterval = 600

    struct ThreatAlert: Identifiable {
        let id: String
        let timestamp: Date
        let source: Source
        let title: String
        let detail: String
        let threatLevel: ThreatLevel

        enum Source: String {
            case bluetooth = "Bluetooth"
            case wifi = "WiFi"

            var icon: String {
                switch self {
                case .bluetooth: "antenna.radiowaves.left.and.right"
                case .wifi: "wifi"
                }
            }
        }

        enum ThreatLevel: Comparable {
            case medium, high

            var color: String {
                switch self {
                case .medium: "orange"
                case .high: "red"
                }
            }
        }
    }

    init(scanner: BLEScanner, wifiAnalyzer: WiFiAnalyzer, threatAssessor: ThreatAssessor, ouiDatabase: OUIDatabase) {
        self.scanner = scanner
        self.wifiAnalyzer = wifiAnalyzer
        self.threatAssessor = threatAssessor
        self.ouiDatabase = ouiDatabase
    }

    func start() {
        guard !isMonitoring else { return }
        isMonitoring = true

        requestNotificationPermission()
        scanner.startScanning()
        startWiFiPolling()
    }

    func stop() {
        isMonitoring = false
        scanner.stopScanning()
        wifiTimer?.invalidate()
        wifiTimer = nil
    }

    // MARK: - Notification Authorization

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            if let error = error {
                print("Notification auth error: \(error)")
            }
            if !granted {
                print("Notification permission denied")
            }
        }
    }

    // MARK: - WiFi Polling

    private func startWiFiPolling() {
        // Initial check
        Task { await checkWiFiThreats() }

        wifiTimer = Timer.scheduledTimer(withTimeInterval: 30.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                await self.checkWiFiThreats()
            }
        }
        wifiTimer?.tolerance = 5.0
    }

    private func checkWiFiThreats() async {
        await wifiAnalyzer.fetchCurrentNetwork()

        currentWiFiSSID = wifiAnalyzer.currentSSID
        currentWiFiIsSecure = wifiAnalyzer.isSecure

        guard let ssid = wifiAnalyzer.currentSSID else { return }
        wifiNetworksSeen.insert(ssid)

        let manufacturer = wifiAnalyzer.currentBSSID.flatMap { ouiDatabase.lookupManufacturer(bssid: $0) }
        let assessment = threatAssessor.assess(
            ssid: ssid,
            isSecure: wifiAnalyzer.isSecure,
            manufacturer: manufacturer
        )

        guard assessment.level == .high || assessment.level == .medium else { return }

        let alertID = "wifi-\(ssid.lowercased())"
        let level: ThreatAlert.ThreatLevel = assessment.level == .high ? .high : .medium

        let alert = ThreatAlert(
            id: alertID,
            timestamp: .now,
            source: .wifi,
            title: ssid,
            detail: assessment.reasons.first ?? "Suspicious network detected",
            threatLevel: level
        )

        addAlert(alert)
    }

    // MARK: - BLE Monitoring

    /// Called from the BLE scanner's delegate when a device is classified.
    /// This is invoked by MainTabView which observes the scanner.
    func checkBLEDevice(_ device: DiscoveredPeripheral) {
        guard let classification = device.classification else { return }
        guard classification.threatLevel == .high || classification.threatLevel == .medium else { return }

        let alertID = "ble-\(device.id)"
        let level: ThreatAlert.ThreatLevel = classification.threatLevel == .high ? .high : .medium

        let alert = ThreatAlert(
            id: alertID,
            timestamp: .now,
            source: .bluetooth,
            title: classification.signatureName,
            detail: device.proximityDescription,
            threatLevel: level
        )

        addAlert(alert)
    }

    // MARK: - Alert Management

    private func addAlert(_ alert: ThreatAlert) {
        // Check cooldown
        if let lastNotified = alertCooldowns[alert.id],
           Date.now.timeIntervalSince(lastNotified) < Self.cooldownInterval {
            return
        }

        // Add to alert list (newest first, cap at 50)
        alerts.insert(alert, at: 0)
        if alerts.count > 50 {
            alerts = Array(alerts.prefix(50))
        }

        // Send notification
        sendNotification(alert)
        alertCooldowns[alert.id] = .now

        // Clean up old cooldowns
        alertCooldowns = alertCooldowns.filter { _, date in
            Date.now.timeIntervalSince(date) < Self.cooldownInterval
        }
    }

    private func sendNotification(_ alert: ThreatAlert) {
        let content = UNMutableNotificationContent()
        content.title = alert.source == .bluetooth ? "Privacy Alert" : "WiFi Alert"
        content.body = "\(alert.title) — \(alert.detail)"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: alert.id,
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    func clearAlerts() {
        alerts.removeAll()
    }
}
