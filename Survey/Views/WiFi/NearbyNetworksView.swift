import SwiftUI

struct NearbyNetworksView: View {
    @Environment(WiFiAnalyzer.self) private var analyzer
    @Environment(APFingerprinter.self) private var fingerprinter
    @Environment(AnnotationStore.self) private var annotations

    @State private var isScanning = false
    @State private var hideKnown = false

    var grouped: [(category: APCategory, networks: [NearbyNetwork])] {
        let cats = APCategory.allCases
        return cats.compactMap { cat in
            let nets = analyzer.nearbyNetworks.filter { net in
                let fp = fingerprinter.fingerprint(
                    ssid: net.ssid,
                    bssid: net.bssid,
                    security: net.securityDescription,
                    isSecure: net.isSecure,
                    rssi: net.rssi,
                    noise: net.noise,
                    channelNumber: net.channelNumber,
                    channelBand: net.channelBand
                )
                return fp.category == cat
            }
            guard !nets.isEmpty else { return nil }
            return (cat, nets)
        }
    }

    var body: some View {
        List {
            if analyzer.nearbyNetworks.isEmpty {
                ContentUnavailableView {
                    Label("No Networks Scanned", systemImage: "wifi.slash")
                } description: {
                    Text("Tap the scan button to discover nearby networks.")
                } actions: {
                    Button("Scan Now") {
                        Task { await runScan() }
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else {
                ForEach(grouped, id: \.category) { group in
                    let filtered = hideKnown
                        ? group.networks.filter { !annotations.isKnown(AnnotationStore.wifiIdentifier(bssid: $0.bssid, ssid: $0.ssid)) }
                        : group.networks
                    if !filtered.isEmpty {
                        Section {
                            ForEach(filtered) { net in
                                NearbyNetworkRow(network: net, fingerprinter: fingerprinter, annotations: annotations)
                            }
                        } header: {
                            Label(group.category.displayName, systemImage: group.category.systemImage)
                        }
                    }
                }
            }
        }
        .navigationTitle("Nearby Networks")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    hideKnown.toggle()
                } label: {
                    Image(systemName: hideKnown ? "eye.slash" : "eye")
                }
                .help(hideKnown ? "Show known networks" : "Hide known networks")
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Task { await runScan() }
                } label: {
                    if isScanning {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                    }
                }
                .disabled(isScanning)
            }
        }
        .task {
            if analyzer.nearbyNetworks.isEmpty {
                await runScan()
            }
        }
    }

    private func runScan() async {
        isScanning = true
        await analyzer.scanNearbyNetworks()
        isScanning = false
    }
}

// MARK: - Row

struct NearbyNetworkRow: View {
    let network: NearbyNetwork
    let fingerprinter: APFingerprinter
    let annotations: AnnotationStore

    private var fingerprint: APFingerprint {
        fingerprinter.fingerprint(
            ssid: network.ssid,
            bssid: network.bssid,
            security: network.securityDescription,
            isSecure: network.isSecure,
            rssi: network.rssi,
            noise: network.noise,
            channelNumber: network.channelNumber,
            channelBand: network.channelBand
        )
    }

    var body: some View {
        HStack(spacing: 12) {
            // Signal strength bars
            SignalBars(strength: network.signalStrength)
                .frame(width: 22, height: 18)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(network.ssid)
                        .font(.body)
                    if annotations.isKnown(AnnotationStore.wifiIdentifier(bssid: network.bssid, ssid: network.ssid)) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }
                HStack(spacing: 6) {
                    Text(fingerprint.channelDescription)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let bssid = network.bssid {
                        Text(bssid)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                SecurityGradeBadge(grade: fingerprint.securityGrade)
                Text("\(network.rssi) dBm")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Signal bars

struct SignalBars: View {
    let strength: Double  // 0–1

    var body: some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(0..<4, id: \.self) { i in
                let threshold = Double(i + 1) / 4.0
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(strength >= threshold ? Color.blue : Color.gray.opacity(0.3))
                    .frame(width: 4, height: 4 + CGFloat(i) * 3.5)
            }
        }
    }
}

// MARK: - APCategory CaseIterable

extension APCategory: CaseIterable {
    static var allCases: [APCategory] {
        [.mobileHotspot, .wifiDirect, .homeRouter, .ispGateway, .corporate,
         .venue, .transit, .retail, .iotAP, .unknown]
    }
}
