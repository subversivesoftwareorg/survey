import SwiftUI

struct TrackingScoreView: View {
    let score: PrivacyScore

    var body: some View {
        List {
            overviewSection
            breakdownSection
            recommendationsSection
        }
        .navigationTitle("Privacy Score")
    }

    @ViewBuilder
    private var overviewSection: some View {
        Section {
            HStack {
                Spacer()
                VStack(spacing: 12) {
                    TrackingScoreGauge(score: score.total)
                        .frame(width: 120, height: 120)

                    Text(score.riskLevel.displayName)
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color(score.riskLevel.color))

                    Text("Your current privacy exposure level")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.vertical, 12)
        }
    }

    @ViewBuilder
    private var breakdownSection: some View {
        Section("Score Breakdown") {
            ScoreRow(label: "Location", score: score.locationScore, maxScore: 40, systemImage: "location.fill")
            ScoreRow(label: "Bluetooth", score: score.bluetoothScore, maxScore: 30, systemImage: "antenna.radiowaves.left.and.right")
            ScoreRow(label: "WiFi", score: score.wifiScore, maxScore: 30, systemImage: "wifi")
        }
    }

    @ViewBuilder
    private var recommendationsSection: some View {
        if !score.recommendations.isEmpty {
            Section("Recommendations") {
                ForEach(score.recommendations) { rec in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(rec.title)
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Text(rec.description)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if let actionLabel = rec.actionLabel, let url = rec.settingsURL {
                            Button(actionLabel) {
                                SettingsGuide.openSettings(url: url)
                            }
                            .font(.caption)
                            .padding(.top, 2)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
}

private struct ScoreRow: View {
    let label: String
    let score: Int
    let maxScore: Int
    let systemImage: String

    var body: some View {
        HStack {
            Label(label, systemImage: systemImage)
                .frame(width: 120, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 8)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(barColor)
                        .frame(width: geo.size.width * CGFloat(score) / CGFloat(maxScore), height: 8)
                }
                .frame(maxHeight: .infinity, alignment: .center)
            }
            .frame(height: 20)

            Text("\(score)/\(maxScore)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 40, alignment: .trailing)
        }
    }

    private var barColor: Color {
        let ratio = Double(score) / Double(maxScore)
        if ratio < 0.33 {
            return .green
        } else if ratio < 0.66 {
            return .yellow
        } else {
            return .red
        }
    }
}
