import SwiftUI
import SwiftData
import AppKit

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext

    @AppStorage("showBluetoothTab") private var showBluetoothTab = true
    @AppStorage("showLocationTab") private var showLocationTab = true
    @AppStorage("showWiFiTab") private var showWiFiTab = true
    @AppStorage("showSDRTab") private var showSDRTab = true

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $showBluetoothTab) {
                    Label("Bluetooth", systemImage: "antenna.radiowaves.left.and.right")
                }
                Toggle(isOn: $showLocationTab) {
                    Label("Location", systemImage: "location.fill")
                }
                Toggle(isOn: $showWiFiTab) {
                    Label("WiFi", systemImage: "wifi")
                }
                Toggle(isOn: $showSDRTab) {
                    Label("SDR", systemImage: "waveform")
                }
            } header: {
                Text("Visible Tabs")
            }

            Section("Data") {
                Button {
                    exportData()
                } label: {
                    Label("Export All Data (JSON)", systemImage: "square.and.arrow.up")
                }

                Button(role: .destructive) {
                    clearAllData()
                } label: {
                    Label("Clear All Data", systemImage: "trash")
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 400, height: 300)
    }

    private func exportData() {
        do {
            let deviceDescriptor = FetchDescriptor<DetectedDevice>(
                sortBy: [SortDescriptor(\.lastSeen, order: .reverse)]
            )
            let devices = try modelContext.fetch(deviceDescriptor)

            let locationDescriptor = FetchDescriptor<LocationSnapshot>(
                sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
            )
            let locations = try modelContext.fetch(locationDescriptor)

            let networkDescriptor = FetchDescriptor<NetworkRecord>(
                sortBy: [SortDescriptor(\.connectedAt, order: .reverse)]
            )
            let networks = try modelContext.fetch(networkDescriptor)

            let export: [String: Any] = [
                "exportDate": ISO8601DateFormatter().string(from: .now),
                "devices": devices.map { device in
                    [
                        "name": device.name ?? "Unknown",
                        "category": device.category.rawValue,
                        "threatLevel": device.threatLevel.rawValue,
                        "rssi": device.rssi,
                        "firstSeen": ISO8601DateFormatter().string(from: device.firstSeen),
                        "lastSeen": ISO8601DateFormatter().string(from: device.lastSeen),
                    ] as [String: Any]
                },
                "locations": locations.map { loc in
                    [
                        "latitude": loc.latitude,
                        "longitude": loc.longitude,
                        "timestamp": ISO8601DateFormatter().string(from: loc.timestamp),
                    ] as [String: Any]
                },
                "networks": networks.map { net in
                    [
                        "ssid": net.ssid,
                        "bssid": net.bssid,
                        "isSecure": net.isSecure,
                        "threatLevel": net.threatLevel.rawValue,
                        "connectedAt": ISO8601DateFormatter().string(from: net.connectedAt),
                    ] as [String: Any]
                },
            ]

            let data = try JSONSerialization.data(withJSONObject: export, options: .prettyPrinted)

            let panel = NSSavePanel()
            panel.allowedContentTypes = [.json]
            panel.nameFieldStringValue = "survey_export.json"
            panel.title = "Export Survey Data"
            panel.begin { response in
                if response == .OK, let url = panel.url {
                    try? data.write(to: url)
                }
            }
        } catch {
            print("Export failed: \(error)")
        }
    }

    private func clearAllData() {
        do {
            try modelContext.delete(model: DetectedDevice.self)
            try modelContext.delete(model: LocationSnapshot.self)
            try modelContext.delete(model: NetworkRecord.self)
        } catch {
            print("Clear data failed: \(error)")
        }
    }
}
