import SwiftUI

struct SavedNetworksView: View {
    @Environment(WiFiAnalyzer.self) private var analyzer
    @Environment(ThreatAssessor.self) private var assessor

    // Compute assessments once and cache for the lifetime of this view
    @State private var assessed: [AssessedSavedNetwork] = []

    var body: some View {
        List {
            if assessed.isEmpty {
                ContentUnavailableView(
                    "No Saved Networks Found",
                    systemImage: "wifi.slash",
                    description: Text("macOS did not return a preferred network list for this interface.")
                )
            } else {
                summarySection
                riskGroupSections
            }
        }
        .navigationTitle("Saved Networks")
        .onAppear { buildAssessments() }
    }

    // MARK: Summary

    @ViewBuilder
    private var summarySection: some View {
        let risky = assessed.filter { $0.assessment.level != .safe }
        Section {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(assessed.count)")
                        .font(.title)
                        .fontWeight(.bold)
                    Text("saved networks")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Divider()
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(risky.count)")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundStyle(risky.isEmpty ? Color.primary : Color.orange)
                    Text("need attention")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: risky.isEmpty ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                    .font(.largeTitle)
                    .foregroundStyle(risky.isEmpty ? .green : .orange)
            }
            .padding(.vertical, 4)
        } header: {
            Text("Overview")
        } footer: {
            Text("Your Mac automatically joins these networks when in range. Each saved network is a potential auto-connection point — including to malicious networks with the same name.")
                .font(.caption)
        }
    }

    // MARK: Risk groups

    @ViewBuilder
    private var riskGroupSections: some View {
        let groups: [(level: WiFiThreatLevel, label: String, image: String)] = [
            (.high,   "High Risk",   "exclamationmark.triangle.fill"),
            (.medium, "Medium Risk", "exclamationmark.triangle"),
            (.low,    "Low Risk",    "info.circle"),
            (.safe,   "No Issues",   "checkmark.circle"),
        ]
        ForEach(groups, id: \.level) { group in
            let items = assessed.filter { $0.assessment.level == group.level }
            if !items.isEmpty {
                Section {
                    ForEach(items) { item in
                        SavedNetworkRow(item: item)
                    }
                } header: {
                    Label(group.label, systemImage: group.image)
                        .foregroundStyle(Color(group.level.color))
                }
            }
        }
    }

    // MARK: Data

    private func buildAssessments() {
        assessed = analyzer.savedNetworks.map { profile in
            AssessedSavedNetwork(
                profile: profile,
                assessment: assessor.assessSaved(ssid: profile.ssid, isOpen: profile.isOpen)
            )
        }
        .sorted { $0.assessment.level.sortOrder < $1.assessment.level.sortOrder }
    }
}

// MARK: - Row

struct SavedNetworkRow: View {
    let item: AssessedSavedNetwork
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: item.profile.isOpen ? "lock.open.fill" : "lock.fill")
                        .foregroundStyle(item.profile.isOpen ? .red : .secondary)
                        .frame(width: 18)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.profile.ssid)
                            .font(.body)
                            .foregroundStyle(.primary)
                        Text(item.profile.isOpen ? "Open — no encryption" : item.profile.securityDescription)
                            .font(.caption)
                            .foregroundStyle(item.profile.isOpen ? .red : .secondary)
                    }

                    Spacer()

                    WiFiRiskBadge(level: item.assessment.level)

                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
            .buttonStyle(.plain)

            if expanded {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(item.assessment.reasons, id: \.self) { reason in
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundStyle(Color(item.assessment.level.color))
                                .font(.caption)
                                .padding(.top, 2)
                            Text(reason)
                                .font(.caption)
                        }
                    }
                    ForEach(item.assessment.recommendations, id: \.self) { rec in
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "lightbulb.fill")
                                .foregroundStyle(.yellow)
                                .font(.caption)
                                .padding(.top, 2)
                            Text(rec)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.top, 8)
                .padding(.leading, 28)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Model

struct AssessedSavedNetwork: Identifiable {
    let id = UUID()
    let profile: SavedNetworkProfile
    let assessment: ThreatAssessment
}

