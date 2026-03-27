import Foundation
import CoreBluetooth
import UserNotifications

@Observable
final class BLEScanner: NSObject {
    private var centralManager: CBCentralManager?
    private let classifier: DeviceClassifier

    private(set) var isScanning = false
    private(set) var bluetoothState: CBManagerState = .unknown
    private(set) var discoveredDevices: [String: DiscoveredPeripheral] = [:]

    var sortedDevices: [DiscoveredPeripheral] {
        discoveredDevices.values.sorted { lhs, rhs in
            if lhs.classification?.threatLevel != rhs.classification?.threatLevel {
                return (lhs.classification?.threatLevel ?? .info) < (rhs.classification?.threatLevel ?? .info)
            }
            return lhs.rssi > rhs.rssi
        }
    }

    var devicesByCategory: [(DeviceCategory, [DiscoveredPeripheral])] {
        let grouped = Dictionary(grouping: sortedDevices) { device in
            device.classification?.category ?? .other
        }
        return grouped.sorted { $0.key.sortOrder < $1.key.sortOrder }
    }

    var highThreatCount: Int {
        discoveredDevices.values.filter {
            $0.classification?.threatLevel == .high
        }.count
    }

    init(classifier: DeviceClassifier) {
        self.classifier = classifier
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
    }

    func clearDevices() {
        discoveredDevices.removeAll()
    }

    private func beginScan() {
        guard bluetoothState == .poweredOn else { return }
        centralManager?.scanForPeripherals(
            withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: true]
        )
        isScanning = true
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

        if let existing = discoveredDevices[id] {
            existing.rssi = RSSI.intValue
            existing.lastSeen = .now
            existing.name = localName ?? peripheral.name ?? existing.name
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
                manufacturerDataHex: mfgHex,
                serviceUUIDs: serviceUUIDs?.map { $0.uuidString } ?? [],
                classification: classification,
                firstSeen: .now,
                lastSeen: .now
            )
            discoveredDevices[id] = device
            sendNotification(for: device)
        }
    }
}

@Observable
final class DiscoveredPeripheral: Identifiable {
    let id: String
    var name: String?
    var rssi: Int
    var companyID: UInt16?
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
