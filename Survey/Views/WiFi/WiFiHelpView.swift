import SwiftUI

struct WiFiHelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                overviewSection
                topicsSection
                securityGradesSection
                networkCategoriesSection
                tipsSection
                legalSection
            }
            .navigationTitle("WiFi Guide")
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
        Section("What WiFi Reveals About You") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Your WiFi connection is one of the most revealing signals your computer emits. The network you're on, the networks you've saved, and the traffic you send all tell a story about you.")
                    .font(.callout)

                Text("Survey analyzes your current connection for security risks, fingerprints access points to identify their type, and audits your saved networks for vulnerabilities that could be exploited.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - Topics

    private var topicsSection: some View {
        Section("Understanding WiFi Security") {
            ForEach(WiFiTopic.all) { topic in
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

    // MARK: - Security Grades

    private var securityGradesSection: some View {
        Section("Security Grades") {
            VStack(alignment: .leading, spacing: 6) {
                Text("Survey grades every network's encryption from A (best) to F (worst).")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 4)

                gradeRow("A", .green, "WPA3", "Latest standard. Resistant to offline dictionary attacks and provides forward secrecy.")
                gradeRow("B", Color(red: 0.2, green: 0.8, blue: 0.6), "WPA2", "Good baseline. Vulnerable to offline brute-force if password is weak, but adequate for most use.")
                gradeRow("C", .yellow, "WPA/TKIP", "Legacy encryption. Known weaknesses in TKIP. Should upgrade to WPA2 or WPA3.")
                gradeRow("D", .orange, "WEP", "Broken encryption. Can be cracked in minutes with freely available tools. Equivalent to open.")
                gradeRow("F", .red, "Open", "No encryption at all. All traffic visible to anyone nearby with a packet sniffer.")
            }
            .padding(.vertical, 4)
        }
    }

    private func gradeRow(_ grade: String, _ color: Color, _ protocol_: String, _ description: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(grade)
                .font(.caption2.weight(.bold))
                .frame(width: 22, height: 22)
                .background(color)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 5))
            VStack(alignment: .leading, spacing: 1) {
                Text(protocol_)
                    .font(.callout.weight(.medium))
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - Network Categories

    private var networkCategoriesSection: some View {
        Section("Network Categories") {
            VStack(alignment: .leading, spacing: 6) {
                Text("Survey fingerprints access points by analyzing SSID patterns, BSSID manufacturer codes, and signal characteristics to determine what kind of network you're on.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 4)

                netCategoryRow("house.fill", "Home Router", .blue,
                               "Personal home networks. Generally trusted, but check that encryption and firmware are up to date.")
                netCategoryRow("building.2", "ISP Gateway", .indigo,
                               "ISP-provided combination modem/routers. May have default credentials or ISP-managed settings you can't change.")
                netCategoryRow("building.columns.fill", "Corporate", .purple,
                               "Enterprise networks with 802.1X authentication. More secure but likely monitored by IT.")
                netCategoryRow("fork.knife", "Public Venue", .orange,
                               "Coffee shops, hotels, airports. High risk for eavesdropping. Often use captive portals.")
                netCategoryRow("airplane", "Transit", .teal,
                               "In-flight WiFi and public transit networks. Often unencrypted with captive portals.")
                netCategoryRow("iphone.radiowaves.left.and.right", "Mobile Hotspot", .green,
                               "Phone tethering. Data is metered. Connection is between you and the phone only.")
                netCategoryRow("cart.fill", "Retail Store", .pink,
                               "Store-provided WiFi. May track your device for analytics and foot traffic measurement.")
                netCategoryRow("cpu", "IoT / Device AP", .gray,
                               "Setup networks from smart home devices, printers, cameras. Temporary and usually unsecured.")
            }
            .padding(.vertical, 4)
        }
    }

    private func netCategoryRow(_ icon: String, _ name: String, _ color: Color, _ description: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(name)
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
        Section("Protecting Yourself") {
            VStack(alignment: .leading, spacing: 10) {
                tipRow("lock.shield.fill", "Avoid open networks",
                       "Open networks have zero encryption. Anyone within range can capture your traffic with free tools like Wireshark. If you must use one, enable a VPN first.")

                tipRow("wifi.slash", "Audit saved networks regularly",
                       "Your Mac broadcasts the names of saved networks in probe requests, which can be used to track you or set up targeted evil twins. Remove networks you no longer use.")

                tipRow("person.badge.shield.checkmark", "Use a VPN on public WiFi",
                       "A VPN encrypts all your traffic between your device and the VPN server, making it unreadable even on an open network.")

                tipRow("lock.rotation", "Prefer WPA3 networks",
                       "WPA3 provides the strongest protection. If your router supports it, enable it. Avoid WEP networks entirely — they offer no real security.")

                tipRow("magnifyingglass", "Check for evil twins",
                       "If you see two networks with the same name (especially a public one), one may be an attacker. Use Survey's nearby networks scan to spot duplicates.")

                tipRow("network", "Watch your BSSID",
                       "A network name (SSID) can be faked, but the BSSID (hardware address) is harder to spoof. If the BSSID of your usual network changes, investigate.")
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
                    Text("**Scanning is legal.** Survey only reads information your WiFi adapter already receives. It does not connect to, probe, or attack any network.")
                        .font(.callout)
                }
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text("**Accessing networks without authorization is illegal.** Survey helps you understand security risks on networks you legitimately use. Never attempt to access networks you don't own or have permission to test.")
                        .font(.callout)
                }
            }
            .padding(.vertical, 4)
        }
    }
}

// MARK: - Topic Data

private struct WiFiTopic: Identifiable {
    let id = UUID()
    let name: String
    let icon: String
    let color: Color
    let body: String
    let details: [String]

    static let all: [WiFiTopic] = [
        WiFiTopic(
            name: "Evil Twin Attacks",
            icon: "personalhotspot.circle.fill",
            color: .red,
            body: "An evil twin is a rogue access point that impersonates a legitimate network. When your device auto-connects to a saved SSID, it has no way to verify that the access point is genuine.",
            details: [
                "Attacker creates a network with the same name as your saved network (e.g., \"Starbucks WiFi\")",
                "Your Mac auto-joins because the SSID matches your saved list",
                "All your traffic flows through the attacker's device, where it can be inspected or modified",
                "This is why Survey audits your saved networks — open saved networks are especially vulnerable",
                "WPA2-Enterprise (802.1X) networks verify the server's certificate, making them resistant to this attack",
            ]
        ),
        WiFiTopic(
            name: "Probe Requests and Tracking",
            icon: "sensor.tag.radiowaves.forward.fill",
            color: .orange,
            body: "When your WiFi is on but not connected, your Mac sends probe requests — broadcasting the names of networks it's looking for. This is a powerful tracking vector.",
            details: [
                "Probe requests contain the SSIDs of your saved networks, revealing places you've been",
                "Retailers and analytics companies deploy WiFi sensors to collect probe requests from shoppers",
                "A saved network list like [\"Home_WiFi\", \"Marriott_Guest\", \"SFO Free WiFi\"] reveals your home network, travel patterns, and habits",
                "Modern macOS uses MAC address randomization for probes, but the SSID list itself is still revealing",
                "Removing unused saved networks reduces what your Mac broadcasts about you",
            ]
        ),
        WiFiTopic(
            name: "Man-in-the-Middle (MITM)",
            icon: "arrow.triangle.branch",
            color: .purple,
            body: "In a MITM attack, the attacker intercepts communication between your device and the network, reading or altering traffic in transit.",
            details: [
                "ARP spoofing lets an attacker on the same network redirect your traffic through their device",
                "SSL stripping can downgrade HTTPS connections to HTTP, exposing credentials",
                "DNS spoofing redirects you to fake versions of websites",
                "HTTPS and certificate pinning protect against most of these, but not all apps enforce them correctly",
                "A VPN bypasses all network-level MITM attacks by encrypting traffic before it reaches the local network",
            ]
        ),
        WiFiTopic(
            name: "What Your BSSID Reveals",
            icon: "number",
            color: .teal,
            body: "The BSSID (Basic Service Set Identifier) is the MAC address of the access point. The first three octets identify the manufacturer through the OUI (Organizationally Unique Identifier) database.",
            details: [
                "Survey uses the IEEE OUI database to identify router manufacturers from the BSSID",
                "Knowing the manufacturer reveals the likely firmware, default credentials, and known vulnerabilities",
                "Apple, Google, and other companies maintain WiFi positioning databases that map BSSIDs to GPS coordinates",
                "Your network's BSSID is essentially a globally-unique location identifier — services like WiGLE.net map millions of them",
                "This is how WiFi positioning works: your device sees nearby BSSIDs and looks up their known locations",
            ]
        ),
        WiFiTopic(
            name: "Captive Portals",
            icon: "globe.badge.chevron.backward",
            color: .yellow,
            body: "Captive portals are the login/agreement pages shown on public WiFi. They intercept your traffic until you authenticate, which has privacy implications.",
            details: [
                "Before you complete the portal, all traffic is redirected — including background app traffic",
                "Portals often collect your MAC address, device type, and sometimes email or phone number",
                "Some portals inject tracking cookies or JavaScript into the pages you visit",
                "The portal can see all unencrypted traffic even after authentication",
                "Using a VPN after completing the portal protects subsequent traffic",
            ]
        ),
    ]
}
