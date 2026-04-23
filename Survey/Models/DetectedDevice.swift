import Foundation
import SwiftData

@Model
final class DetectedDevice {
    var identifier: String
    var name: String?
    var category: DeviceCategory
    var matchedSignature: String?
    var rssi: Int
    var companyID: UInt16?
    var manufacturerDataHex: String?
    var serviceUUIDs: [String]
    var threatLevel: ThreatLevel
    var firstSeen: Date
    var lastSeen: Date
    var signatureDescription: String?

    init(
        identifier: String,
        name: String? = nil,
        category: DeviceCategory = .other,
        matchedSignature: String? = nil,
        rssi: Int = 0,
        companyID: UInt16? = nil,
        manufacturerDataHex: String? = nil,
        serviceUUIDs: [String] = [],
        threatLevel: ThreatLevel = .info,
        firstSeen: Date = .now,
        lastSeen: Date = .now,
        signatureDescription: String? = nil
    ) {
        self.identifier = identifier
        self.name = name
        self.category = category
        self.matchedSignature = matchedSignature
        self.rssi = rssi
        self.companyID = companyID
        self.manufacturerDataHex = manufacturerDataHex
        self.serviceUUIDs = serviceUUIDs
        self.threatLevel = threatLevel
        self.firstSeen = firstSeen
        self.lastSeen = lastSeen
        self.signatureDescription = signatureDescription
    }
}

enum DeviceCategory: String, Codable, CaseIterable {
    case glasses
    case tracker
    case wearable
    case other

    var displayName: String {
        switch self {
        case .glasses: "Smart Glasses"
        case .tracker: "Trackers"
        case .wearable: "Wearables"
        case .other: "Other Devices"
        }
    }

    var systemImage: String {
        switch self {
        case .glasses: "eyeglasses"
        case .tracker: "location.fill"
        case .wearable: "applewatch"
        case .other: "wave.3.right"
        }
    }

    var sortOrder: Int {
        switch self {
        case .glasses: 0
        case .tracker: 1
        case .wearable: 2
        case .other: 3
        }
    }
}

enum ThreatLevel: String, Codable, Comparable {
    case high
    case medium
    case low
    case info

    static func < (lhs: ThreatLevel, rhs: ThreatLevel) -> Bool {
        lhs.sortOrder < rhs.sortOrder
    }

    var sortOrder: Int {
        switch self {
        case .high: 0
        case .medium: 1
        case .low: 2
        case .info: 3
        }
    }

    var displayName: String {
        switch self {
        case .high: "High"
        case .medium: "Medium"
        case .low: "Low"
        case .info: "Info"
        }
    }

    var color: String {
        switch self {
        case .high: "red"
        case .medium: "orange"
        case .low: "yellow"
        case .info: "blue"
        }
    }
}
