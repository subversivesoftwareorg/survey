import SwiftUI

struct LocationHelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                overviewSection
                topicsSection
                privacyScoreSection
                permissionsSection
                tipsSection
                legalSection
            }
            .navigationTitle("Location Guide")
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
        Section("How Location Tracking Works") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Your Mac can determine your location through multiple overlapping systems. Even when GPS isn't available, a combination of WiFi and Bluetooth signals can pinpoint you with surprising accuracy.")
                    .font(.callout)

                Text("Survey shows you what your current location permissions reveal and scores your overall privacy exposure across all three channels: location, Bluetooth, and WiFi.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - Topics

    private var topicsSection: some View {
        Section("Tracking Methods") {
            ForEach(LocationTopic.all) { topic in
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(topic.body)
                            .font(.callout)
                            .foregroundStyle(.secondary)

                        if !topic.details.isEmpty {
                            Text("Key Facts")
                                .font(.caption.weight(.semibold))
                                .padding(.top, 4)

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
                        VStack(alignment: .leading, spacing: 2) {
                            Text(topic.name)
                                .font(.body.weight(.medium))
                            Text(topic.accuracy)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    // MARK: - Privacy Score

    private var privacyScoreSection: some View {
        Section("Understanding the Privacy Score") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Survey calculates a **Privacy Exposure Score** from 0 (minimal exposure) to 100 (maximum exposure) based on your current settings across three categories.")
                    .font(.callout)

                scoreComponentRow("location.fill", "Location (0-40 points)", .red,
                                  "Based on your macOS location permission level. \"Always\" = 40 points (most exposed). \"Never\" = 0 points.")
                scoreComponentRow("antenna.radiowaves.left.and.right", "Bluetooth (0-30 points)", .orange,
                                  "Based on whether Bluetooth is on. Powered on = 20 points (broadcasting your presence). Off = 0 points.")
                scoreComponentRow("wifi", "WiFi (0-30 points)", .blue,
                                  "Based on your connection. Open network = 30 points (traffic visible). Encrypted = 10 points. Not connected = 0 points.")

                Divider()

                riskLevelRow(.green, "Low (0-24)", "Minimal exposure. Good privacy hygiene.")
                riskLevelRow(.yellow, "Moderate (25-49)", "Some exposure. Review recommendations.")
                riskLevelRow(.orange, "High (50-74)", "Significant exposure. Take action on key items.")
                riskLevelRow(.red, "Critical (75-100)", "Maximum exposure. Location, Bluetooth, and WiFi all contributing.")
            }
            .padding(.vertical, 4)
        }
    }

    private func scoreComponentRow(_ icon: String, _ title: String, _ color: Color, _ description: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.callout.weight(.medium))
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    private func riskLevelRow(_ color: Color, _ label: String, _ description: String) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
            Text(label)
                .font(.caption.weight(.medium))
                .frame(width: 120, alignment: .leading)
            Text(description)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Permissions

    private var permissionsSection: some View {
        Section("macOS Location Permissions") {
            VStack(alignment: .leading, spacing: 8) {
                Text("macOS offers granular control over which apps can access your location. Understanding these levels is critical to managing your exposure.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 4)

                permissionRow("xmark.circle", "Never", .green,
                              "The app cannot access your location at all. Strongest privacy setting.")
                permissionRow("clock", "While Using", .yellow,
                              "The app can access location only when it's open and in the foreground. Good balance of utility and privacy.")
                permissionRow("location.fill", "Always", .red,
                              "The app can access your location at any time, even when closed. Required by some apps (Find My, weather), but grants continuous tracking ability.")
                permissionRow("target", "Precise vs. Approximate", .orange,
                              "You can toggle precise location per app. Approximate gives a ~5 km radius instead of exact coordinates. Sufficient for weather, news, and most apps.")
            }
            .padding(.vertical, 4)
        }
    }

    private func permissionRow(_ icon: String, _ title: String, _ color: Color, _ description: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.callout.weight(.medium))
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - Tips

    private var tipsSection: some View {
        Section("Reducing Your Exposure") {
            VStack(alignment: .leading, spacing: 10) {
                tipRow("location.slash", "Default to \"While Using\"",
                       "For most apps, \"While Using\" is sufficient. Very few apps genuinely need \"Always\" access. Review each app's permission in System Settings > Privacy & Security > Location Services.")

                tipRow("target", "Disable precise location where possible",
                       "Weather, news, and social media apps work fine with approximate location (~5 km). Only maps and navigation truly need precise coordinates.")

                tipRow("megaphone.fill", "Turn off location-based ads and suggestions",
                       "System Settings > Privacy & Security > Location Services > System Services. Disable \"Location-Based Apple Ads\" and \"Location-Based Suggestions\".")

                tipRow("clock.arrow.circlepath", "Check the location history map",
                       "Survey records location snapshots when tracking is active. Use the Location History Map to visualize the data trail your Mac creates.")

                tipRow("arrow.uturn.backward", "Reset location warnings periodically",
                       "System Settings > Privacy & Security > Location Services lets you see which apps recently accessed your location (shown by a purple arrow). Use this to audit access.")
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
                    Text("**Survey only accesses your own location.** It uses the standard macOS Core Location API with your explicit permission. No location data is sent to any server.")
                        .font(.callout)
                }
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(.blue)
                    Text("**All data stays on your Mac.** Location snapshots, privacy scores, and tracking history are stored locally in your app data and can be exported or deleted at any time from Settings.")
                        .font(.callout)
                }
            }
            .padding(.vertical, 4)
        }
    }
}

// MARK: - Topic Data

private struct LocationTopic: Identifiable {
    let id = UUID()
    let name: String
    let icon: String
    let color: Color
    let accuracy: String
    let body: String
    let details: [String]

    static let all: [LocationTopic] = [
        LocationTopic(
            name: "GPS Satellites",
            icon: "location.circle",
            color: .red,
            accuracy: "Accuracy: ~5 meters",
            body: "The Global Positioning System uses a constellation of 31 satellites orbiting at ~20,200 km. Your device needs signals from at least 4 satellites to calculate a 3D position fix.",
            details: [
                "Most accurate outdoors with clear sky view",
                "Doesn't work well indoors — signals are too weak to penetrate buildings",
                "Macs without a GPS chip use Assisted GPS (A-GPS), using WiFi and cell data to seed the calculation",
                "GPS is receive-only — your device doesn't transmit anything to the satellites",
                "However, apps that receive your GPS fix can and do transmit it to their servers",
            ]
        ),
        LocationTopic(
            name: "WiFi Positioning",
            icon: "wifi",
            color: .blue,
            accuracy: "Accuracy: ~15-40 meters",
            body: "Apple, Google, and Mozilla maintain massive databases that map WiFi access point BSSIDs to GPS coordinates. Your device scans nearby networks and looks up their known positions to triangulate yours.",
            details: [
                "Works indoors where GPS doesn't — this is the primary Mac location method",
                "Accuracy depends on the density of mapped APs in your area (better in cities)",
                "Your Mac sends visible BSSIDs to Apple's location service to get a position fix",
                "This means Apple knows which WiFi networks you can see, and when",
                "The database is built from iPhones that report AP locations as they move around with GPS",
            ]
        ),
        LocationTopic(
            name: "Bluetooth Beacons",
            icon: "antenna.radiowaves.left.and.right",
            color: .purple,
            accuracy: "Accuracy: ~1-3 meters",
            body: "BLE beacons (iBeacon, Eddystone) are small transmitters placed in stores, museums, airports, and offices. They enable indoor positioning with room-level accuracy.",
            details: [
                "Beacons don't know you're there — they just broadcast their ID",
                "Your device sees the beacon and reports its identity to a positioning service",
                "Retailers use beacons to trigger location-based offers when you enter specific store sections",
                "Apple's Indoor Maps uses beacons in airports and malls for precise indoor navigation",
                "The accuracy (1-3 meters) is far better than WiFi or GPS indoors",
            ]
        ),
        LocationTopic(
            name: "Cell Tower Triangulation",
            icon: "cellularbars",
            color: .orange,
            accuracy: "Accuracy: ~100-300 meters",
            body: "Mobile devices can estimate position by measuring signal strength from nearby cell towers. This is the coarsest method but works almost everywhere with cellular coverage.",
            details: [
                "Not directly applicable to Macs without cellular, but relevant to iPhones that share location with Mac apps via iCloud",
                "Works even without a SIM card (emergency calls use tower triangulation)",
                "Cell tower databases are maintained by carriers and mapping companies",
                "Accuracy varies wildly: ~100m in dense urban areas, several kilometers in rural areas",
                "Your carrier always knows which tower you're connected to — this is a permanent location record",
            ]
        ),
        LocationTopic(
            name: "IP Address Geolocation",
            icon: "globe",
            color: .teal,
            accuracy: "Accuracy: ~1-50 km (city level)",
            body: "Every website and service you connect to can see your IP address, which maps to an approximate geographic location. This doesn't require any device permissions at all.",
            details: [
                "IP geolocation is coarse — usually city-level at best",
                "But it's always available — no permission prompt required, no way to opt out (without a VPN)",
                "Commercial IP geolocation databases (MaxMind, IP2Location) are used by virtually every website",
                "Your ISP's IP ranges are mapped to geographic regions",
                "A VPN changes your visible IP to the VPN server's location, masking your actual position",
            ]
        ),
    ]
}
