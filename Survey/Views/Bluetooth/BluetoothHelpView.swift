import SwiftUI

struct BluetoothHelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                overviewSection
                topicsSection
                deviceCategoriesSection
                threatLevelsSection
                tipsSection
                legalSection
            }
            .navigationTitle("Bluetooth Guide")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .frame(minWidth: 600, minHeight: 500)
    }

    // MARK: - Overview

    private var overviewSection: some View {
        Section("What Bluetooth Scanning Reveals") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Every Bluetooth device around you is constantly broadcasting **advertisement packets** — short radio bursts that announce its presence, manufacturer, and capabilities.")
                    .font(.callout)

                Text("Survey captures and analyzes these packets in real time, identifying devices by matching their signatures against a database of known products. This shows you exactly what's in your wireless neighborhood.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - Topics

    private var topicsSection: some View {
        Section("Understanding BLE") {
            ForEach(BluetoothTopic.all) { topic in
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(topic.body)
                            .font(.callout)
                            .foregroundStyle(.secondary)

                        if !topic.details.isEmpty {
                            ForEach(topic.details, id: \.self) { detail in
                                HStack(alignment: .top, spacing: 8) {
                                    Text("•")
                                        .foregroundStyle(.secondary)
                                    Text(detail)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: topic.icon)
                            .font(.title3)
                            .foregroundStyle(topic.color)
                            .frame(width: 28)
                        Text(topic.name)
                            .font(.body.weight(.medium))
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    // MARK: - Device Categories

    private var deviceCategoriesSection: some View {
        Section("Device Categories") {
            categoryRow("eyeglasses", "Smart Glasses", .red,
                         "Devices like Meta Ray-Ban, Brilliant Monocle, and Spectacles that can record video and audio. Flagged as high threat because bystanders may not know they're being recorded.")
            categoryRow("location.fill", "Trackers", .orange,
                         "Apple AirTag, Tile, Samsung SmartTag, and similar. Designed to track objects but can be misused for unwanted tracking of people.")
            categoryRow("applewatch", "Wearables", .blue,
                         "Smartwatches, fitness bands, and health monitors. Generally low privacy risk but reveal their wearer's presence and sometimes health data.")
            categoryRow("wave.3.right", "Other Devices", .gray,
                         "Keyboards, mice, headphones, speakers, game controllers, and other Bluetooth peripherals. Usually informational only.")
        }
    }

    private func categoryRow(_ icon: String, _ name: String, _ color: Color, _ description: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.callout.weight(.medium))
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Threat Levels

    private var threatLevelsSection: some View {
        Section("Threat Levels") {
            threatRow(.red, "High",
                      "Devices that can covertly capture audio, video, or location. Smart glasses with cameras, hidden trackers following you.")
            threatRow(.orange, "Medium",
                      "Devices with tracking capability that could be misused. Known trackers like AirTags in unexpected proximity.")
            threatRow(.yellow, "Low",
                      "Devices with minor privacy implications. Most consumer wearables and some IoT devices.")
            threatRow(.blue, "Info",
                      "Normal Bluetooth devices with no significant privacy concern. Headphones, keyboards, mice, speakers.")
        }
    }

    private func threatRow(_ color: Color, _ level: String, _ description: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(level)
                .font(.caption2.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(color)
                .foregroundStyle(.white)
                .clipShape(Capsule())
                .frame(width: 70)
            Text(description)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }

    // MARK: - Tips

    private var tipsSection: some View {
        Section("Protecting Yourself") {
            VStack(alignment: .leading, spacing: 10) {
                tipRow("power", "Turn off Bluetooth when not in use",
                       "Your Mac broadcasts its presence whenever Bluetooth is on. If you're not using wireless headphones or peripherals, turning it off eliminates this signal.")

                tipRow("eye.slash", "Be aware of smart glasses nearby",
                       "If Survey detects smart glasses, the wearer may be recording. Many models have no visible recording indicator.")

                tipRow("location.slash", "Watch for unexpected trackers",
                       "If you see the same AirTag or Tile appearing repeatedly in different locations, it may have been placed in your belongings. Use Apple's Find My to check.")

                tipRow("shield.checkered", "Review Bluetooth permissions",
                       "System Settings > Privacy & Security > Bluetooth shows which apps have requested Bluetooth access. Remove any you don't recognize.")

                tipRow("antenna.radiowaves.left.and.right", "Understand what's around you",
                       "Run a scan periodically in new environments — coffee shops, offices, public transit — to build awareness of the Bluetooth landscape around you.")
            }
            .padding(.vertical, 4)
        }
    }

    private func tipRow(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.blue)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.callout.weight(.medium))
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Legal

    private var legalSection: some View {
        Section("Legal Notes") {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundStyle(.green)
                    Text("**Passive scanning is legal.** Survey only receives Bluetooth advertisements that devices broadcast publicly. It does not connect to, pair with, or interfere with any device.")
                        .font(.callout)
                }
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(.blue)
                    Text("**Recording laws vary by jurisdiction.** If you discover someone is recording you with smart glasses, the legality depends on your state or country's consent laws.")
                        .font(.callout)
                }
            }
            .padding(.vertical, 4)
        }
    }
}

// MARK: - Topic Data

private struct BluetoothTopic: Identifiable {
    let id = UUID()
    let name: String
    let icon: String
    let color: Color
    let body: String
    let details: [String]

    static let all: [BluetoothTopic] = [
        BluetoothTopic(
            name: "How BLE Advertising Works",
            icon: "antenna.radiowaves.left.and.right",
            color: .blue,
            body: "Bluetooth Low Energy devices broadcast advertisement packets every 20ms to 10 seconds. These packets are intentionally public — that's how your phone finds nearby AirPods or how a store's beacon detects your presence.",
            details: [
                "Each packet contains a company identifier (who made it), service UUIDs (what it does), and sometimes a device name",
                "Manufacturer data bytes often contain device-specific signatures that identify the exact product model",
                "Devices use random MAC addresses to prevent tracking, but many leak identifying information through their advertisement content",
                "Survey matches this data against a signature database to identify specific products",
            ]
        ),
        BluetoothTopic(
            name: "RSSI and Proximity",
            icon: "wave.3.right",
            color: .green,
            body: "RSSI (Received Signal Strength Indicator) measures how strong a device's signal is, which roughly correlates to distance. Survey translates this into proximity labels.",
            details: [
                "Very Close (> -50 dBm): Within a few feet — likely on your person or desk",
                "Nearby (-70 to -50 dBm): Same room, within ~15 feet",
                "Far (-85 to -70 dBm): Adjacent room or ~30-50 feet away",
                "Very Far (< -85 dBm): Multiple rooms or floors away, or outside",
                "Walls, bodies, and furniture all attenuate the signal — these are estimates, not exact distances",
            ]
        ),
        BluetoothTopic(
            name: "What Manufacturer Data Reveals",
            icon: "doc.text.magnifyingglass",
            color: .purple,
            body: "The manufacturer data field in BLE advertisements is the richest source of device identity. The first two bytes are a Bluetooth SIG company identifier, and the remaining bytes are vendor-specific.",
            details: [
                "Company ID 0x004C = Apple (AirTags, AirPods, iPhones, Macs)",
                "Company ID 0x0087 = Garmin, 0x0059 = Nordic Semiconductor (used by many trackers)",
                "Meta Ray-Ban glasses use a specific prefix in their manufacturer data that Survey can identify",
                "Some devices embed battery level, firmware version, or operational state in this data",
            ]
        ),
        BluetoothTopic(
            name: "Service UUIDs and What Devices Do",
            icon: "list.bullet.rectangle",
            color: .orange,
            body: "BLE devices advertise service UUIDs to describe their capabilities. Standard UUIDs are assigned by the Bluetooth SIG; custom UUIDs are vendor-specific.",
            details: [
                "0x180D = Heart Rate Service (fitness trackers, smartwatches)",
                "0x180F = Battery Service (most BLE devices)",
                "0x1812 = Human Interface Device (keyboards, mice, game controllers)",
                "0xFE2C = Google Fast Pair (Android devices advertising for quick pairing)",
                "Long random UUIDs are typically proprietary services — these can fingerprint specific apps and products",
            ]
        ),
        BluetoothTopic(
            name: "Privacy Implications",
            icon: "eye.trianglebadge.exclamationmark",
            color: .red,
            body: "Bluetooth creates a persistent presence signal. Even with MAC address randomization, the pattern of advertisement data can be used to fingerprint and track individual devices.",
            details: [
                "Retailers use BLE beacons to track shoppers through stores and across visits",
                "Smart glasses can record video and audio of bystanders without visible indication",
                "Trackers like AirTags have been documented in stalking cases",
                "Your Mac's Bluetooth presence can be used for building occupancy detection",
                "Aggregated BLE data from apps can build a profile of the devices you're near — revealing social connections, habits, and routines",
            ]
        ),
    ]
}
