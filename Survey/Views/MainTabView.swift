import SwiftUI
import SwiftData
import AppKit

struct MainTabView: View {
    @State private var signatureDB = SignatureDatabase()
    @State private var classifier: DeviceClassifier?
    @State private var bleScanner: BLEScanner?
    @State private var locationTracker = LocationTracker()
    @State private var privacyScorer = PrivacyScorer()
    @State private var wifiAnalyzer = WiFiAnalyzer()
    @State private var ouiDatabase = OUIDatabase()
    @State private var threatAssessor = ThreatAssessor()
    @State private var apFingerprinter = APFingerprinter()
    @State private var sdrDevice = RTLSDRDevice()
    @State private var selectedTab = 0
    @State private var showOnboarding = false

    @Environment(\.modelContext) private var modelContext

    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("showBluetoothTab") private var showBluetoothTab = true
    @AppStorage("showLocationTab") private var showLocationTab = true
    @AppStorage("showWiFiTab") private var showWiFiTab = true
    @AppStorage("showSDRTab") private var showSDRTab = true

    var body: some View {
        Group {
            if let scanner = bleScanner {
                TabView(selection: $selectedTab) {
                    if showBluetoothTab {
                        BluetoothDashboardView()
                            .tabItem {
                                Label("Bluetooth", systemImage: "antenna.radiowaves.left.and.right")
                            }
                            .tag(0)
                            .environment(scanner)
                    }

                    if showLocationTab {
                        LocationDashboardView()
                            .tabItem {
                                Label("Location", systemImage: "location.fill")
                            }
                            .tag(1)
                            .environment(scanner)
                            .environment(locationTracker)
                            .environment(privacyScorer)
                            .environment(wifiAnalyzer)
                    }

                    if showWiFiTab {
                        WiFiDashboardView()
                            .tabItem {
                                Label("WiFi", systemImage: "wifi")
                            }
                            .tag(2)
                            .environment(wifiAnalyzer)
                            .environment(ouiDatabase)
                            .environment(threatAssessor)
                            .environment(apFingerprinter)
                    }

                    if showSDRTab {
                        SDRDashboardView()
                            .tabItem {
                                Label("SDR", systemImage: "waveform")
                            }
                            .tag(3)
                            .environment(sdrDevice)
                    }

                    SettingsTabView()
                        .tabItem {
                            Label("Settings", systemImage: "gearshape.fill")
                        }
                        .tag(4)
                        .environment(scanner)
                        .environment(locationTracker)
                }
            } else {
                ProgressView("Loading...")
                    .onAppear { setupServices() }
            }
        }
        .sheet(isPresented: $showOnboarding) {
            OnboardingView(isPresented: $showOnboarding)
        }
        .onAppear {
            if !hasCompletedOnboarding {
                showOnboarding = true
            }
        }
    }

    private func setupServices() {
        let c = DeviceClassifier(signatureDB: signatureDB)
        classifier = c
        bleScanner = BLEScanner(classifier: c)
        locationTracker.configure(modelContext: modelContext)
    }
}

// MARK: - Settings Tab
struct SettingsTabView: View {
    @Environment(BLEScanner.self) private var scanner
    @Environment(LocationTracker.self) private var tracker
    @Environment(\.modelContext) private var modelContext
    @State private var activeGuide: HelpGuide?

    @AppStorage("showBluetoothTab") private var showBluetoothTab = true
    @AppStorage("showLocationTab") private var showLocationTab = true
    @AppStorage("showWiFiTab") private var showWiFiTab = true
    @AppStorage("showSDRTab") private var showSDRTab = true

    enum HelpGuide: Identifiable {
        case bluetooth, wifi, location, sdr
        var id: Self { self }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Scanning") {
                    HStack {
                        Label("Bluetooth Scanning", systemImage: "antenna.radiowaves.left.and.right")
                        Spacer()
                        Text(scanner.isScanning ? "Active" : "Stopped")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Label("Location Tracking", systemImage: "location.fill")
                        Spacer()
                        Text(tracker.isTracking ? "Active" : "Stopped")
                            .foregroundStyle(.secondary)
                    }
                }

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
                } footer: {
                    Text("Choose which areas to show. Settings is always visible.")
                        .font(.caption)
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

                Section("Privacy Guide") {
                    NavigationLink(destination: SettingsGuideView()) {
                        Label("Privacy Settings Walkthrough", systemImage: "shield.checkered")
                    }
                }

                Section("Help & Guides") {
                    helpButton("Bluetooth Guide", icon: "antenna.radiowaves.left.and.right", color: .blue, guide: .bluetooth)
                    helpButton("WiFi Guide", icon: "wifi", color: .green, guide: .wifi)
                    helpButton("Location Guide", icon: "location.fill", color: .red, guide: .location)
                    helpButton("SDR Guide", icon: "waveform", color: .cyan, guide: .sdr)
                }

                Section("About") {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            Image(systemName: "shield.checkered")
                                .font(.system(size: 32))
                                .foregroundStyle(.blue)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Survey")
                                    .font(.title3.weight(.bold))
                                Text("by Subversive Software")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Text("Technology is invisible by design. Your devices constantly broadcast signals, leak metadata, and expose information about you to anyone who knows how to look. Most people have no idea this is happening.")
                            .font(.callout)
                            .foregroundStyle(.secondary)

                        Text("Survey exists to change that. We believe people deserve to see what their technology is doing — not to create fear, but to create understanding. When you can see the Bluetooth devices tracking nearby, the WiFi vulnerabilities around you, and the radio signals filling your environment, you can make informed choices about your privacy.")
                            .font(.callout)
                            .foregroundStyle(.secondary)

                        Text("Subversive Software builds tools that put power back in people's hands by making the invisible visible.")
                            .font(.callout.weight(.medium))
                    }
                    .padding(.vertical, 4)

                    LabeledContent("Version", value: "1.0.0")
                }
            }
            .navigationTitle("Settings")
            .sheet(item: $activeGuide) { guide in
                switch guide {
                case .bluetooth: BluetoothHelpView()
                case .wifi: WiFiHelpView()
                case .location: LocationHelpView()
                case .sdr: SDRHelpView()
                }
            }
        }
    }

    private func helpButton(_ title: String, icon: String, color: Color, guide: HelpGuide) -> some View {
        Button {
            activeGuide = guide
        } label: {
            Label {
                Text(title)
                    .foregroundStyle(.primary)
            } icon: {
                Image(systemName: icon)
                    .foregroundStyle(color)
            }
        }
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

// MARK: - Onboarding
struct OnboardingView: View {
    @Binding var isPresented: Bool
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var currentPage = 0

    private let pages: [(icon: String, title: String, description: String)] = [
        ("shield.checkered", "Welcome to Survey",
         "Understand how your computer reveals information about you through Bluetooth, location, and WiFi."),
        ("antenna.radiowaves.left.and.right", "Bluetooth Scanning",
         "Detect nearby smart glasses, trackers, and other Bluetooth devices that may affect your privacy."),
        ("location.fill", "Location Awareness",
         "See what your location permissions reveal about you and learn how to protect yourself."),
        ("wifi", "WiFi Analysis",
         "Analyze your current WiFi connection for security risks and potential threats."),
    ]

    var body: some View {
        VStack(spacing: 24) {
            let page = pages[currentPage]
            VStack(spacing: 20) {
                Spacer()
                Image(systemName: page.icon)
                    .font(.system(size: 64))
                    .foregroundStyle(.blue)

                Text(page.title)
                    .font(.title2)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)

                Text(page.description)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                Spacer()
            }

            HStack(spacing: 8) {
                ForEach(0..<pages.count, id: \.self) { i in
                    Circle()
                        .fill(i == currentPage ? Color.blue : Color.gray.opacity(0.4))
                        .frame(width: 8, height: 8)
                }
            }

            Button {
                if currentPage < pages.count - 1 {
                    withAnimation {
                        currentPage += 1
                    }
                } else {
                    hasCompletedOnboarding = true
                    isPresented = false
                }
            } label: {
                Text(currentPage < pages.count - 1 ? "Next" : "Get Started")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.blue)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .frame(width: 480, height: 380)
        .interactiveDismissDisabled()
    }
}
