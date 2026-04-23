import SwiftUI
import SwiftData

struct DeviceListView: View {
    @Query(sort: \DetectedDevice.lastSeen, order: .reverse)
    private var savedDevices: [DetectedDevice]

    var body: some View {
        List {
            if savedDevices.isEmpty {
                ContentUnavailableView(
                    "No Saved Devices",
                    systemImage: "antenna.radiowaves.left.and.right.slash",
                    description: Text("Devices will appear here after scanning.")
                )
            } else {
                ForEach(DeviceCategory.allCases, id: \.self) { category in
                    let devices = savedDevices.filter { $0.category == category }
                    if !devices.isEmpty {
                        Section {
                            ForEach(devices) { device in
                                SavedDeviceRow(device: device)
                            }
                        } header: {
                            Label(category.displayName, systemImage: category.systemImage)
                        }
                    }
                }
            }
        }
        .navigationTitle("Device History")
    }
}

private struct SavedDeviceRow: View {
    let device: DetectedDevice

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(device.matchedSignature ?? device.name ?? "Unknown")
                    .font(.body)
                Spacer()
                RiskBadge(level: device.threatLevel)
            }

            HStack {
                Text("Last seen: \(device.lastSeen.formatted(.relative(presentation: .named)))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("RSSI: \(device.rssi)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}
