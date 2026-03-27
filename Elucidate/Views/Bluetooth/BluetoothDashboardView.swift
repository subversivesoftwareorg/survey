import SwiftUI
import CoreBluetooth

struct BluetoothDashboardView: View {
    @Environment(BLEScanner.self) private var scanner

    var body: some View {
        NavigationStack {
            List {
                statusSection
                if scanner.isScanning {
                    scanResultsSection
                }
            }
            .navigationTitle("Bluetooth")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        if scanner.isScanning {
                            scanner.stopScanning()
                        } else {
                            scanner.startScanning()
                        }
                    } label: {
                        Image(systemName: scanner.isScanning ? "stop.circle.fill" : "play.circle.fill")
                            .font(.title2)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var statusSection: some View {
        Section {
            HStack {
                Label("Bluetooth", systemImage: "antenna.radiowaves.left.and.right")
                Spacer()
                Text(bluetoothStateText)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Label("Scanning", systemImage: scanner.isScanning ? "circle.fill" : "circle")
                    .foregroundStyle(scanner.isScanning ? .green : .secondary)
                Spacer()
                Text(scanner.isScanning ? "Active" : "Stopped")
                    .foregroundStyle(.secondary)
            }

            if scanner.isScanning {
                HStack {
                    Label("Devices Found", systemImage: "number")
                    Spacer()
                    Text("\(scanner.discoveredDevices.count)")
                        .foregroundStyle(.secondary)
                }

                if scanner.highThreatCount > 0 {
                    HStack {
                        Label("Privacy Alerts", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                        Spacer()
                        Text("\(scanner.highThreatCount)")
                            .foregroundStyle(.red)
                            .fontWeight(.bold)
                    }
                }
            }
        } header: {
            Text("Status")
        }
    }

    @ViewBuilder
    private var scanResultsSection: some View {
        if scanner.discoveredDevices.isEmpty {
            Section {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        ProgressView()
                        Text("Scanning for devices...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.vertical, 8)
            }
        } else {
            ForEach(scanner.devicesByCategory, id: \.0) { category, devices in
                Section {
                    ForEach(devices) { device in
                        NavigationLink(destination: DeviceDetailView(device: device)) {
                            DeviceRowView(device: device)
                        }
                    }
                } header: {
                    Label(category.displayName, systemImage: category.systemImage)
                }
            }
        }
    }

    private var bluetoothStateText: String {
        switch scanner.bluetoothState {
        case .poweredOn: "On"
        case .poweredOff: "Off"
        case .unauthorized: "Unauthorized"
        case .unsupported: "Unsupported"
        default: "Unknown"
        }
    }
}

private struct DeviceRowView: View {
    let device: DiscoveredPeripheral

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(device.displayName)
                    .font(.body)
                    .fontWeight(device.classification?.threatLevel == .high ? .semibold : .regular)

                if let name = device.name, name != device.displayName {
                    Text(name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if let classification = device.classification {
                RiskBadge(level: classification.threatLevel)
            }

            ProximityIndicator(rssi: device.rssi)
        }
        .padding(.vertical, 2)
    }
}
