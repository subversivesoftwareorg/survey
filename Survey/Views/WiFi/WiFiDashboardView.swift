import SwiftUI

struct WiFiDashboardView: View {
    @Environment(WiFiAnalyzer.self) private var analyzer
    @Environment(OUIDatabase.self) private var ouiDB
    @Environment(ThreatAssessor.self) private var assessor
    @Environment(APFingerprinter.self) private var fingerprinter
    @Environment(AnnotationStore.self) private var annotations

    @State private var currentAssessment: ThreatAssessment?
    @State private var currentFingerprint: APFingerprint?
    @State private var isScanning = false
    @State private var showHelp = false
    @State private var refreshTimer: Timer?

    var body: some View {
        NavigationStack {
            List {
                currentNetworkSection
                if analyzer.isConnected, let bssid = analyzer.currentBSSID {
                    wifiAnnotationSection(bssid: bssid, ssid: analyzer.currentSSID ?? "")
                }
                if let fp = currentFingerprint {
                    fingerprintSection(fp)
                }
                if let assessment = currentAssessment {
                    assessmentSection(assessment)
                }
                navigationSection
            }
            .navigationTitle("WiFi")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    if analyzer.availableInterfaces.count > 1 {
                        Picker("Interface", selection: Binding(
                            get: { analyzer.selectedInterface ?? "" },
                            set: { newValue in
                                analyzer.selectedInterface = newValue
                                Task { await refreshNetwork() }
                            }
                        )) {
                            ForEach(analyzer.availableInterfaces, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                        .frame(width: 80)
                    }
                }
                ToolbarItem(placement: .automatic) {
                    Button {
                        showHelp = true
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await refreshNetwork() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showHelp) {
                WiFiHelpView()
            }
            .task {
                await refreshNetwork()
                startAutoRefresh()
            }
            .onAppear {
                // Re-fetch on tab switch — handles the case where location auth
                // was granted after the initial fetch returned nil.
                if !analyzer.isConnected {
                    Task { await refreshNetwork() }
                }
                if refreshTimer == nil {
                    startAutoRefresh()
                }
            }
            .onDisappear {
                refreshTimer?.invalidate()
                refreshTimer = nil
            }
        }
    }

    // MARK: Current Network

    @ViewBuilder
    private var currentNetworkSection: some View {
        Section("Current Network") {
            if analyzer.isConnected, let ssid = analyzer.currentSSID {
                HStack {
                    Label(ssid, systemImage: "wifi")
                        .font(.headline)
                    Spacer()
                    if let assessment = currentAssessment {
                        WiFiRiskBadge(level: assessment.level)
                    }
                }

                if let bssid = analyzer.currentBSSID {
                    LabeledContent("BSSID", value: bssid)
                        .font(.caption)

                    if let manufacturer = ouiDB.lookupManufacturer(bssid: bssid) {
                        LabeledContent("Router Manufacturer", value: manufacturer)
                    }
                }

                HStack {
                    Text("Encryption")
                    Spacer()
                    if let fp = currentFingerprint {
                        SecurityGradeBadge(grade: fp.securityGrade)
                            .padding(.trailing, 4)
                    }
                    Image(systemName: analyzer.isSecure ? "lock.fill" : "lock.open.fill")
                        .foregroundStyle(analyzer.isSecure ? .green : .red)
                    Text(analyzer.securityDescription.isEmpty ? (analyzer.isSecure ? "Encrypted" : "Open") : analyzer.securityDescription)
                        .foregroundStyle(analyzer.isSecure ? .green : .red)
                }

                HStack {
                    LabeledContent("Signal", value: String(format: "%.0f%%", analyzer.signalStrength * 100))
                    if analyzer.channelNumber > 0 {
                        Spacer()
                        Text(analyzer.channelBand)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if analyzer.noise != 0 {
                    let snr = analyzer.rssi - analyzer.noise
                    LabeledContent("Signal / Noise", value: "\(analyzer.rssi) dBm / \(analyzer.noise) dBm (SNR \(snr) dB)")
                        .font(.caption)
                }
            } else {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "wifi.slash")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("Not Connected to WiFi")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if let error = analyzer.lastFetchError {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                                .multilineTextAlignment(.center)
                        }
                    }
                    Spacer()
                }
                .padding(.vertical, 12)
            }
        }
    }

    // MARK: Annotation

    @ViewBuilder
    private func wifiAnnotationSection(bssid: String, ssid: String) -> some View {
        let annotationID = AnnotationStore.wifiIdentifier(bssid: bssid, ssid: ssid)
        let known = annotations.isKnown(annotationID)
        let note = annotations.note(for: annotationID)

        Section("Your Notes") {
            Toggle(isOn: Binding(
                get: { known },
                set: { newValue in
                    annotations.setKnown(annotationID, isKnown: newValue, source: "wifi", displayName: ssid)
                }
            )) {
                Label("Known Network", systemImage: known ? "checkmark.seal.fill" : "checkmark.seal")
            }

            TextField("Add a note about this network...", text: Binding(
                get: { note },
                set: { newValue in
                    annotations.setNote(annotationID, note: newValue, source: "wifi", displayName: ssid)
                }
            ), axis: .vertical)
            .lineLimit(2...5)

            if known {
                HStack {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                    Text("You've marked this as a known network")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: Fingerprint

    @ViewBuilder
    private func fingerprintSection(_ fp: APFingerprint) -> some View {
        Section("Network Profile") {
            HStack(spacing: 12) {
                Image(systemName: fp.category.systemImage)
                    .font(.title2)
                    .foregroundStyle(.blue)
                    .frame(width: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(fp.categoryLabel)
                        .font(.headline)
                    Text(fp.category.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    SecurityGradeBadge(grade: fp.securityGrade)
                    Text(fp.securityGrade.description)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)

            LabeledContent("Channel", value: fp.channelDescription)

            ForEach(fp.observations, id: \.self) { obs in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(.blue)
                        .font(.caption)
                        .padding(.top, 2)
                    Text(obs)
                        .font(.subheadline)
                }
            }
        }
    }

    // MARK: Assessment

    @ViewBuilder
    private func assessmentSection(_ assessment: ThreatAssessment) -> some View {
        Section("Security Assessment") {
            ForEach(Array(assessment.reasons.enumerated()), id: \.offset) { _, reason in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: assessment.level == .safe ? "checkmark.circle" : "exclamationmark.triangle")
                        .foregroundStyle(Color(assessment.level.color))
                    Text(reason)
                        .font(.subheadline)
                }
            }
        }

        if !assessment.recommendations.isEmpty {
            Section("Recommendations") {
                ForEach(Array(assessment.recommendations.enumerated()), id: \.offset) { _, rec in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "lightbulb.fill")
                            .foregroundStyle(.yellow)
                        Text(rec)
                            .font(.subheadline)
                    }
                }
            }
        }
    }

    // MARK: Navigation

    @ViewBuilder
    private var navigationSection: some View {
        Section {
            if analyzer.isConnected, let ssid = analyzer.currentSSID {
                NavigationLink(destination: NetworkDetailView(
                    ssid: ssid,
                    bssid: analyzer.currentBSSID ?? "",
                    isSecure: analyzer.isSecure,
                    signalStrength: analyzer.signalStrength,
                    manufacturer: analyzer.currentBSSID.flatMap { ouiDB.lookupManufacturer(bssid: $0) },
                    assessment: currentAssessment
                )) {
                    Label("Full Network Details", systemImage: "info.circle")
                }
            }
            NavigationLink(destination: SavedNetworksView()) {
                HStack {
                    Label("Saved Networks", systemImage: "bookmark.fill")
                    Spacer()
                    savedRiskBadge
                }
            }
            NavigationLink(destination: NearbyNetworksView()) {
                HStack {
                    Label("Nearby Networks", systemImage: "antenna.radiowaves.left.and.right")
                    if !analyzer.nearbyNetworks.isEmpty {
                        Spacer()
                        Text("\(analyzer.nearbyNetworks.count)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            NavigationLink(destination: NetworkHistoryView()) {
                Label("Connection History", systemImage: "clock")
            }
        }
    }

    // MARK: Saved networks risk summary badge

    @ViewBuilder
    private var savedRiskBadge: some View {
        let risky = analyzer.savedNetworks.filter { net in
            assessor.assessSaved(ssid: net.ssid, isOpen: net.isOpen).level != .safe
        }
        if !risky.isEmpty {
            Text("\(risky.count) at risk")
                .font(.caption)
                .foregroundStyle(.orange)
        } else if !analyzer.savedNetworks.isEmpty {
            Text("\(analyzer.savedNetworks.count)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Refresh

    private func startAutoRefresh() {
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 10.0, repeats: true) { _ in
            Task { @MainActor in
                await refreshNetwork()
            }
        }
        refreshTimer?.tolerance = 2.0
    }

    private func refreshNetwork() async {
        await analyzer.fetchCurrentNetwork()

        if let ssid = analyzer.currentSSID {
            let manufacturer = analyzer.currentBSSID.flatMap { ouiDB.lookupManufacturer(bssid: $0) }
            currentAssessment = assessor.assess(
                ssid: ssid,
                isSecure: analyzer.isSecure,
                manufacturer: manufacturer
            )
            currentFingerprint = fingerprinter.fingerprint(
                ssid: ssid,
                bssid: analyzer.currentBSSID,
                security: analyzer.securityDescription,
                isSecure: analyzer.isSecure,
                rssi: analyzer.rssi,
                noise: analyzer.noise,
                channelNumber: analyzer.channelNumber,
                channelBand: analyzer.channelBand
            )
        } else {
            currentAssessment = nil
            currentFingerprint = nil
        }

        // Load saved networks (fast, synchronous under the hood)
        analyzer.fetchSavedNetworks()

        // Kick off a background nearby scan (can take a few seconds)
        Task { await analyzer.scanNearbyNetworks() }
    }
}
