import SwiftUI

struct MonitorView: View {
    @Environment(BackgroundMonitor.self) private var monitor
    @Environment(BLEScanner.self) private var scanner

    var body: some View {
        NavigationStack {
            List {
                statusSection
                scanSummarySection
                if monitor.alerts.isEmpty {
                    allClearSection
                } else {
                    alertsSection
                }
            }
            .navigationTitle("Monitor")
        }
    }

    // MARK: - Status

    @ViewBuilder
    private var statusSection: some View {
        Section {
            HStack(spacing: 16) {
                Image(systemName: monitor.isMonitoring ? "shield.checkered" : "shield.slash")
                    .font(.system(size: 36))
                    .foregroundStyle(monitor.isMonitoring ? .green : .secondary)
                    .symbolEffect(.pulse, isActive: monitor.isMonitoring)

                VStack(alignment: .leading, spacing: 4) {
                    Text(monitor.isMonitoring ? "Monitoring Active" : "Monitoring Stopped")
                        .font(.title3.weight(.semibold))
                    Text(monitor.isMonitoring
                         ? "Scanning Bluetooth and WiFi for threats"
                         : "Tap Start to begin monitoring")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    if monitor.isMonitoring {
                        monitor.stop()
                    } else {
                        monitor.start()
                    }
                } label: {
                    Text(monitor.isMonitoring ? "Stop" : "Start")
                        .font(.headline)
                        .frame(width: 70)
                }
                .controlSize(.large)
                .buttonStyle(.borderedProminent)
                .tint(monitor.isMonitoring ? .red : .green)
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Scan Summary

    @ViewBuilder
    private var scanSummarySection: some View {
        Section("Scanning") {
            // Bluetooth
            HStack(spacing: 12) {
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.title3)
                    .foregroundStyle(.blue)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Bluetooth")
                        .font(.headline)
                    let count = scanner.discoveredDevices.count
                    if count > 0 {
                        let highCount = scanner.highThreatCount
                        if highCount > 0 {
                            Text("\(count) devices found — \(highCount) threat\(highCount == 1 ? "" : "s")")
                                .font(.subheadline)
                                .foregroundStyle(.red)
                        } else {
                            Text("\(count) devices found — no threats")
                                .font(.subheadline)
                                .foregroundStyle(.green)
                        }
                    } else if scanner.isScanning {
                        Text("Scanning...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Not scanning")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Text("\(scanner.discoveredDevices.count)")
                    .font(.title2.weight(.bold).monospacedDigit())
                    .foregroundStyle(.blue)
            }
            .padding(.vertical, 4)

            // WiFi
            HStack(spacing: 12) {
                Image(systemName: "wifi")
                    .font(.title3)
                    .foregroundStyle(.green)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text("WiFi")
                        .font(.headline)
                    if let ssid = monitor.currentWiFiSSID {
                        HStack(spacing: 4) {
                            Text(ssid)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Image(systemName: monitor.currentWiFiIsSecure ? "lock.fill" : "lock.open.fill")
                                .font(.caption2)
                                .foregroundStyle(monitor.currentWiFiIsSecure ? .green : .red)
                        }
                    } else if monitor.isMonitoring {
                        Text("Not connected")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Not monitoring")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Text("\(monitor.wifiNetworksSeen.count)")
                    .font(.title2.weight(.bold).monospacedDigit())
                    .foregroundStyle(.green)
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - All Clear

    @ViewBuilder
    private var allClearSection: some View {
        Section {
            HStack {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(.green)
                    Text("No Threats Detected")
                        .font(.headline)
                    Text("Survey is watching for smart glasses, trackers, WiFi attack tools, and suspicious networks. You'll be notified if anything is found.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, 12)
                Spacer()
            }
        }
    }

    // MARK: - Alerts

    @ViewBuilder
    private var alertsSection: some View {
        Section {
            ForEach(monitor.alerts) { alert in
                HStack(spacing: 12) {
                    Image(systemName: alert.source.icon)
                        .font(.title3)
                        .foregroundStyle(alert.threatLevel == .high ? .red : .orange)
                        .frame(width: 28)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(alert.title)
                            .font(.headline)
                        Text(alert.detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(alert.source.rawValue)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(alert.timestamp, style: .time)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            HStack {
                Text("Recent Alerts")
                Spacer()
                Button("Clear") {
                    monitor.clearAlerts()
                }
                .font(.caption)
            }
        }
    }
}
