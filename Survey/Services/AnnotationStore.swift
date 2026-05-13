import Foundation
import SwiftData

/// Provides lookup and save operations for user annotations on
/// BLE devices and WiFi networks. Backed by SwiftData.
@Observable
final class AnnotationStore {
    private var modelContext: ModelContext?
    private var cache: [String: DeviceAnnotation] = [:]

    func configure(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadCache()
    }

    private func loadCache() {
        guard let ctx = modelContext else { return }
        do {
            let all = try ctx.fetch(FetchDescriptor<DeviceAnnotation>())
            cache = Dictionary(uniqueKeysWithValues: all.map { ($0.identifier, $0) })
        } catch {
            print("AnnotationStore: failed to load: \(error)")
        }
    }

    // MARK: - Lookup

    func annotation(for identifier: String) -> DeviceAnnotation? {
        cache[identifier]
    }

    func isKnown(_ identifier: String) -> Bool {
        cache[identifier]?.isKnown ?? false
    }

    func note(for identifier: String) -> String {
        cache[identifier]?.note ?? ""
    }

    // MARK: - BLE helpers

    /// Best stable identifier for a BLE device: signature name if classified, else peripheral UUID.
    static func bleIdentifier(for device: DiscoveredPeripheral) -> String {
        if let sig = device.classification?.signatureName {
            return "ble:\(sig)"
        }
        return "ble:\(device.id)"
    }

    /// Identifier for a WiFi network: prefer BSSID (unique per AP), fall back to SSID.
    static func wifiIdentifier(bssid: String?, ssid: String) -> String {
        if let bssid, !bssid.isEmpty {
            return "wifi:\(bssid)"
        }
        return "wifi:\(ssid)"
    }

    // MARK: - Save

    func setKnown(_ identifier: String, isKnown: Bool, source: String, displayName: String) {
        let annotation = getOrCreate(identifier: identifier, source: source, displayName: displayName)
        annotation.isKnown = isKnown
        annotation.updatedAt = .now
        save()
    }

    func setNote(_ identifier: String, note: String, source: String, displayName: String) {
        let annotation = getOrCreate(identifier: identifier, source: source, displayName: displayName)
        annotation.note = note
        annotation.updatedAt = .now
        save()
    }

    private func getOrCreate(identifier: String, source: String, displayName: String) -> DeviceAnnotation {
        if let existing = cache[identifier] {
            return existing
        }
        let annotation = DeviceAnnotation(identifier: identifier, source: source, displayName: displayName)
        modelContext?.insert(annotation)
        cache[identifier] = annotation
        return annotation
    }

    private func save() {
        try? modelContext?.save()
    }
}
