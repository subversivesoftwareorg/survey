import SwiftUI

struct MonitorView: View {
    @Environment(BackgroundMonitor.self) private var monitor
    @Environment(BLEScanner.self) private var scanner

    var body: some View {
        NavigationStack {
            List {
                statusSection
                statsSection
                if !monitor.alerts.isEmpty {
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

    // MARK: - Stats

    @ViewBuilder
    private var statsSection: some View {
        Section("Live Stats") {
            HStack {
                StatCard(
                    icon: "antenna.radiowaves.left.and.right",
                    label: "BLE Devices",
                    value: "\(scanner.discoveredDevices.count)",
                    color: .blue
                )
                StatCard(
                    icon: "wifi",
                    label: "WiFi Checks",
                    value: "\(monitor.wifiCheckCount)",
                    color: .green
                )
                StatCard(
                    icon: "exclamationmark.triangle.fill",
                    label: "Alerts",
                    value: "\(monitor.alerts.count)",
                    color: monitor.alerts.isEmpty ? .secondary : .red
                )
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

// MARK: - Stat Card

private struct StatCard: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            Text(value)
                .font(.title2.weight(.bold).monospacedDigit())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}
