import Foundation
import CoreBluetooth
import UserNotifications

@Observable
final class BLEScanner: NSObject {
    private var centralManager: CBCentralManager?
    private let classifier: DeviceClassifier
    private let signatureDB: SignatureDatabase

    private(set) var isScanning = false
    private(set) var bluetoothState: CBManagerState = .unknown
    private(set) var discoveredDevices: [String: DiscoveredPeripheral] = [:]

    /// Cached display list — updated every few seconds to prevent jitter from RSSI changes.
    private(set) var displayDevices: [(DeviceCategory, [DiscoveredPeripheral])] = []
    private var refreshTimer: Timer?
    private static let refreshInterval: TimeInterval = 3.0

    var highThreatCount: Int {
        discoveredDevices.values.filter {
            $0.classification?.threatLevel == .high
        }.count
    }

    init(classifier: DeviceClassifier) {
        self.classifier = classifier
        self.signatureDB = classifier.signatureDB
        super.init()
    }

    func startScanning() {
        if centralManager == nil {
            centralManager = CBCentralManager(delegate: self, queue: .main)
        } else if bluetoothState == .poweredOn {
            beginScan()
        }
    }

    func stopScanning() {
        centralManager?.stopScan()
        isScanning = false
        stopRefreshTimer()
        refreshDisplayList()
    }

    func clearDevices() {
        discoveredDevices.removeAll()
        displayDevices = []
    }

    // MARK: Private

    private func beginScan() {
        guard bluetoothState == .poweredOn else { return }
        centralManager?.scanForPeripherals(
            withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: true]
        )
        isScanning = true
        startRefreshTimer()
    }

    private func startRefreshTimer() {
        refreshTimer?.invalidate()
        // Do an immediate first refresh so newly-discovered devices appear quickly
        refreshDisplayList()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: Self.refreshInterval, repeats: true) { [weak self] _ in
            self?.refreshDisplayList()
        }
    }

    private func stopRefreshTimer() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    private func refreshDisplayList() {
        let sorted = discoveredDevices.values.sorted { lhs, rhs in
            if lhs.classification?.threatLevel != rhs.classification?.threatLevel {
                return (lhs.classification?.threatLevel ?? .info) < (rhs.classification?.threatLevel ?? .info)
            }
            return lhs.rssi > rhs.rssi
        }
        let grouped = Dictionary(grouping: sorted) { $0.classification?.category ?? .other }
        displayDevices = grouped.sorted { $0.key.sortOrder < $1.key.sortOrder }
    }

    private func sendNotification(for device: DiscoveredPeripheral) {
        guard let classification = device.classification,
              classification.threatLevel == .high else { return }

        let content = UNMutableNotificationContent()
        content.title = "Privacy Alert"
        content.body = "\(classification.signatureName) detected nearby"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "ble-\(device.id)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }
}

extension BLEScanner: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        bluetoothState = central.state
        if central.state == .poweredOn && isScanning == false {
            beginScan()
        }
    }

    func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let id = peripheral.identifier.uuidString
        let localName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let manufacturerData = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data
        let serviceUUIDs = advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID]

        let classification = classifier.classify(
            manufacturerData: manufacturerData,
            serviceUUIDs: serviceUUIDs,
            localName: localName ?? peripheral.name
        )

        let companyID = manufacturerData?.companyID
        let mfgHex = manufacturerData?.hexString
        let manufacturer = companyID.flatMap { signatureDB.manufacturerName(forCompanyID: $0) }

        if let existing = discoveredDevices[id] {
            existing.rssi = RSSI.intValue
            existing.lastSeen = .now
            existing.name = localName ?? peripheral.name ?? existing.name
            if manufacturer != nil && existing.manufacturer == nil {
                existing.manufacturer = manufacturer
            }
            if classification != nil && existing.classification == nil {
                existing.classification = classification
                sendNotification(for: existing)
            }
        } else {
            let device = DiscoveredPeripheral(
                id: id,
                name: localName ?? peripheral.name,
                rssi: RSSI.intValue,
                companyID: companyID,
                manufacturer: manufacturer,
                manufacturerDataHex: mfgHex,
                serviceUUIDs: serviceUUIDs?.map { $0.uuidString } ?? [],
                classification: classification,
                firstSeen: .now,
                lastSeen: .now
            )
            discoveredDevices[id] = device
            sendNotification(for: device)
            // Trigger an immediate display refresh for new devices
            refreshDisplayList()
        }
    }
}

@Observable
final class DiscoveredPeripheral: Identifiable {
    let id: String
    var name: String?
    var rssi: Int
    var companyID: UInt16?
    var manufacturer: String?
    var manufacturerDataHex: String?
    var serviceUUIDs: [String]
    var classification: ClassificationResult?
    var firstSeen: Date
    var lastSeen: Date

    init(
        id: String,
        name: String?,
        rssi: Int,
        companyID: UInt16?,
        manufacturer: String?,
        manufacturerDataHex: String?,
        serviceUUIDs: [String],
        classification: ClassificationResult?,
        firstSeen: Date,
        lastSeen: Date
    ) {
        self.id = id
        self.name = name
        self.rssi = rssi
        self.companyID = companyID
        self.manufacturer = manufacturer
        self.manufacturerDataHex = manufacturerDataHex
        self.serviceUUIDs = serviceUUIDs
        self.classification = classification
        self.firstSeen = firstSeen
        self.lastSeen = lastSeen
    }

    var displayName: String {
        classification?.signatureName ?? name ?? "Unknown Device"
    }

    var proximityDescription: String {
        switch rssi {
        case -50...0: "Very Close"
        case -70..<(-50): "Nearby"
        case -85..<(-70): "Far"
        default: "Very Far"
        }
    }
}
