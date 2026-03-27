import SwiftUI

struct NetworkDetailView: View {
    let ssid: String
    let bssid: String
    let isSecure: Bool
    let signalStrength: Double
    let manufacturer: String?
    let assessment: ThreatAssessment?

    var body: some View {
        List {
            networkInfoSection
            securitySection
            if let assessment {
                threatSection(assessment)
            }
            educationSection
        }
        .navigationTitle(ssid)
    }

    @ViewBuilder
    private var networkInfoSection: some View {
        Section("Network Information") {
            LabeledContent("SSID", value: ssid)
            LabeledContent("BSSID", value: bssid)
                .font(.caption)
            if let manufacturer {
                LabeledContent("Router Manufacturer", value: manufacturer)
            }
            LabeledContent("Signal Strength", value: String(format: "%.0f%%", signalStrength * 100))
        }
    }

    @ViewBuilder
    private var securitySection: some View {
        Section("Security") {
            HStack {
                Label("Encryption", systemImage: isSecure ? "lock.fill" : "lock.open.fill")
                Spacer()
                Text(isSecure ? "Encrypted" : "Open (No Encryption)")
                    .foregroundStyle(isSecure ? .green : .red)
            }

            if !isSecure {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Warning")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.red)
                    Text("This is an open network. All traffic is unencrypted and can be intercepted by anyone nearby. Avoid logging into accounts or transmitting sensitive information.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
        }
    }

    @ViewBuilder
    private func threatSection(_ assessment: ThreatAssessment) -> some View {
        Section("Threat Assessment") {
            HStack {
                Text("Risk Level")
                Spacer()
                WiFiRiskBadge(level: assessment.level)
            }

            ForEach(Array(assessment.reasons.enumerated()), id: \.offset) { _, reason in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.circle")
                        .foregroundStyle(.orange)
                    Text(reason)
                        .font(.subheadline)
                }
            }
        }
    }

    @ViewBuilder
    private var educationSection: some View {
        Section("About WiFi Privacy") {
            VStack(alignment: .leading, spacing: 8) {
                Text("Your computer reveals information when connecting to WiFi:")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                InfoRow(icon: "antenna.radiowaves.left.and.right", text: "Your MAC address (use Private WiFi Address where supported)")
                InfoRow(icon: "list.bullet", text: "Names of previously saved networks (probe requests)")
                InfoRow(icon: "globe", text: "All unencrypted traffic content on open networks")
                InfoRow(icon: "location", text: "Your approximate location via WiFi positioning databases")
            }
            .padding(.vertical, 4)
        }
    }
}

private struct InfoRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .frame(width: 20)
                .foregroundStyle(.blue)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
