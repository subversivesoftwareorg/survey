import SwiftUI
import CoreLocation

struct LocationDashboardView: View {
    @Environment(LocationTracker.self) private var tracker
    @Environment(PrivacyScorer.self) private var scorer
    @Environment(BLEScanner.self) private var bleScanner
    @Environment(WiFiAnalyzer.self) private var wifiAnalyzer
    @State private var showHelp = false

    var body: some View {
        NavigationStack {
            List {
                scoreSection
                locationStatusSection
                educationSection
                navigationSection
            }
            .navigationTitle("Location")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button {
                        showHelp = true
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        if tracker.isTracking {
                            tracker.stopTracking()
                        } else {
                            tracker.startTracking()
                        }
                    } label: {
                        Image(systemName: tracker.isTracking ? "location.fill" : "location.slash")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showHelp) {
                LocationHelpView()
            }
            .onAppear {
                updateScore()
            }
        }
    }

    @ViewBuilder
    private var scoreSection: some View {
        if let score = scorer.currentScore {
            Section {
                NavigationLink(destination: TrackingScoreView(score: score)) {
                    HStack {
                        TrackingScoreGauge(score: score.total)
                            .frame(width: 60, height: 60)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Privacy Exposure")
                                .font(.headline)
                            Text(score.riskLevel.displayName)
                                .font(.subheadline)
                                .foregroundStyle(Color(score.riskLevel.color))
                        }

                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    @ViewBuilder
    private var locationStatusSection: some View {
        Section("Location Status") {
            HStack {
                Label("Permission", systemImage: "location.fill")
                Spacer()
                Text(tracker.authStatusDescription)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Label("Tracking", systemImage: tracker.isTracking ? "circle.fill" : "circle")
                    .foregroundStyle(tracker.isTracking ? .green : .secondary)
                Spacer()
                Text(tracker.isTracking ? "Active" : "Stopped")
                    .foregroundStyle(.secondary)
            }

            if let location = tracker.currentLocation {
                LabeledContent("Latitude", value: String(format: "%.6f", location.coordinate.latitude))
                LabeledContent("Longitude", value: String(format: "%.6f", location.coordinate.longitude))
                LabeledContent("Accuracy", value: String(format: "%.0fm", location.horizontalAccuracy))
            }

            LabeledContent("Snapshots Recorded", value: "\(tracker.snapshotCount)")
        }
    }

    @ViewBuilder
    private var educationSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Label("How Location Tracking Works", systemImage: "info.circle.fill")
                    .font(.headline)

                Text("Apps with location permission can track your movements using:")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 4) {
                    BulletPoint(text: "GPS satellites (most accurate, ~5m)")
                    BulletPoint(text: "Cell tower triangulation (~100-300m)")
                    BulletPoint(text: "WiFi positioning from nearby networks (~15-40m)")
                    BulletPoint(text: "Bluetooth beacons for indoor positioning (~1-3m)")
                }
                .font(.caption)
            }
            .padding(.vertical, 4)
        } header: {
            Text("Education")
        }
    }

    @ViewBuilder
    private var navigationSection: some View {
        Section {
            NavigationLink(destination: LocationHistoryMapView()) {
                Label("Location History Map", systemImage: "map")
            }
            NavigationLink(destination: SettingsGuideView()) {
                Label("Privacy Settings Guide", systemImage: "gearshape.fill")
            }
        }
    }

    private func updateScore() {
        _ = scorer.computeScore(
            locationAuth: tracker.authorizationStatus,
            bluetoothState: bleScanner.bluetoothState,
            isConnectedToWiFi: wifiAnalyzer.isConnected,
            wifiIsSecure: wifiAnalyzer.isSecure
        )
    }
}

private struct BulletPoint: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Text("•")
            Text(text)
        }
        .foregroundStyle(.secondary)
    }
}

struct TrackingScoreGauge: View {
    let score: Int

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.gray.opacity(0.2), lineWidth: 6)

            Circle()
                .trim(from: 0, to: CGFloat(score) / 100.0)
                .stroke(gaugeColor, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))

            Text("\(score)")
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(gaugeColor)
        }
    }

    private var gaugeColor: Color {
        switch score {
        case 0..<25: .green
        case 25..<50: .yellow
        case 50..<75: .orange
        default: .red
        }
    }
}
