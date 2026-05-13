import SwiftUI
import SwiftData

struct MainTabView: View {
    @State private var signatureDB = SignatureDatabase()
    @State private var classifier: DeviceClassifier?
    @State private var bleScanner: BLEScanner?
    @State private var backgroundMonitor: BackgroundMonitor?
    @State private var locationTracker = LocationTracker()
    @State private var privacyScorer = PrivacyScorer()
    @State private var wifiAnalyzer = WiFiAnalyzer()
    @State private var ouiDatabase = OUIDatabase()
    @State private var threatAssessor = ThreatAssessor()
    @State private var apFingerprinter = APFingerprinter()
    @State private var sdrDevice = RTLSDRDevice()
    @State private var annotationStore = AnnotationStore()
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
            if let scanner = bleScanner, let monitor = backgroundMonitor {
                TabView(selection: $selectedTab) {
                    MonitorView()
                        .tabItem {
                            Label("Monitor", systemImage: "shield.checkered")
                        }
                        .tag(0)
                        .environment(monitor)
                        .environment(scanner)

                    if showBluetoothTab {
                        BluetoothDashboardView()
                            .tabItem {
                                Label("Bluetooth", systemImage: "antenna.radiowaves.left.and.right")
                            }
                            .tag(1)
                            .environment(scanner)
                            .environment(annotationStore)
                    }

                    if showLocationTab {
                        LocationDashboardView()
                            .tabItem {
                                Label("Location", systemImage: "location.fill")
                            }
                            .tag(2)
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
                            .tag(3)
                            .environment(wifiAnalyzer)
                            .environment(ouiDatabase)
                            .environment(threatAssessor)
                            .environment(apFingerprinter)
                            .environment(annotationStore)
                    }

                    if showSDRTab {
                        SDRDashboardView()
                            .tabItem {
                                Label("SDR", systemImage: "waveform")
                            }
                            .tag(4)
                            .environment(sdrDevice)
                    }
                }
                .onChange(of: scanner.discoveredDevices.count) {
                    // Feed newly discovered BLE devices to the monitor
                    for device in scanner.discoveredDevices.values {
                        monitor.checkBLEDevice(device)
                    }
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
        let scanner = BLEScanner(classifier: c)
        bleScanner = scanner
        locationTracker.configure(modelContext: modelContext)
        locationTracker.startTracking()  // Request location auth early — CWWiFiClient.ssid() requires it on macOS 14+
        annotationStore.configure(modelContext: modelContext)

        let monitor = BackgroundMonitor(
            scanner: scanner,
            wifiAnalyzer: wifiAnalyzer,
            threatAssessor: threatAssessor,
            ouiDatabase: ouiDatabase
        )
        backgroundMonitor = monitor
        monitor.start()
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
