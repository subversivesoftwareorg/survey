import SwiftUI
import CoreBluetooth

struct BluetoothDashboardView: View {
    @Environment(BLEScanner.self) private var scanner
    @Environment(AnnotationStore.self) private var annotations
    @State private var showHelp = false
    @State private var hideKnown = false

    var body: some View {
        NavigationStack {
            List {
                statusSection
                if scanner.isScanning {
                    scanResultsSection
                } else if scanner.discoveredDevices.isEmpty {
                    startScanSection
                }
            }
            .navigationTitle("Bluetooth")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button {
                        hideKnown.toggle()
                    } label: {
                        Image(systemName: hideKnown ? "eye.slash" : "eye")
                    }
                    .help(hideKnown ? "Show known devices" : "Hide known devices")
                }
                ToolbarItem(placement: .automatic) {
                    Button {
                        showHelp = true
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    if scanner.isScanning || !scanner.discoveredDevices.isEmpty {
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
            .sheet(isPresented: $showHelp) {
                BluetoothHelpView()
            }
        }
    }

    // MARK: Prominent start CTA

    @ViewBuilder
    private var startScanSection: some View {
        Section {
            VStack(spacing: 16) {
                Spacer().frame(height: 8)
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.system(size: 48))
                    .foregroundStyle(.blue)

                Text("Scan for Nearby Devices")
                    .font(.title3)
                    .fontWeight(.semibold)

                Text("Discover Bluetooth devices around you — smart glasses, trackers, wearables, computers, and more.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)

                Button {
                    scanner.startScanning()
                } label: {
                    Text("Start Scanning")
                        .font(.headline)
                        .frame(maxWidth: 240)
                        .padding(.vertical, 10)
                        .background(.blue)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                Spacer().frame(height: 8)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: Status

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

            if scanner.isScanning || !scanner.discoveredDevices.isEmpty {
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

    // MARK: Scan results

    @ViewBuilder
    private var scanResultsSection: some View {
        if scanner.displayDevices.isEmpty {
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
            ForEach(scanner.displayDevices, id: \.0) { category, devices in
                let filtered = hideKnown
                    ? devices.filter { !annotations.isKnown(AnnotationStore.bleIdentifier(for: $0)) }
                    : devices
                if !filtered.isEmpty {
                    Section {
                        ForEach(filtered) { device in
                            NavigationLink(destination: DeviceDetailView(device: device)) {
                                DeviceRowView(device: device, annotations: annotations)
                            }
                        }
                    } header: {
                        Label(category.displayName, systemImage: category.systemImage)
                    }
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

// MARK: - Device Row

private struct DeviceRowView: View {
    let device: DiscoveredPeripheral
    let annotations: AnnotationStore

    private var annotationID: String {
        AnnotationStore.bleIdentifier(for: device)
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(device.displayName)
                        .font(.body)
                        .fontWeight(device.classification?.threatLevel == .high ? .semibold : .regular)
                    if annotations.isKnown(annotationID) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }

                HStack(spacing: 8) {
                    if let mfr = device.manufacturer {
                        Text(mfr)
                            .font(.caption)
                            .foregroundStyle(.blue)
                    }

                    if let name = device.name,
                       name != device.displayName,
                       name != device.manufacturer {
                        Text(name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                let note = annotations.note(for: annotationID)
                if !note.isEmpty {
                    Text(note)
                        .font(.caption2)
                        .foregroundStyle(.blue)
                        .lineLimit(1)
                } else if let desc = device.classification?.description {
                    Text(desc)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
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
