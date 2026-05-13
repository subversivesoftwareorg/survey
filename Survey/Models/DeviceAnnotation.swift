import Foundation
import SwiftData

/// User annotation for a BLE device or WiFi network.
/// Persists "known" status and freeform notes across sessions.
@Model
final class DeviceAnnotation {
    /// Stable key: BLE signature name, peripheral UUID, or WiFi BSSID/SSID
    @Attribute(.unique) var identifier: String
    var source: String  // "bluetooth" or "wifi"
    var displayName: String
    var isKnown: Bool
    var note: String
    var createdAt: Date
    var updatedAt: Date

    init(identifier: String, source: String, displayName: String, isKnown: Bool = false, note: String = "") {
        self.identifier = identifier
        self.source = source
        self.displayName = displayName
        self.isKnown = isKnown
        self.note = note
        self.createdAt = .now
        self.updatedAt = .now
    }
}
