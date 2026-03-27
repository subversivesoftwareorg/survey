import SwiftUI

struct SettingsGuideView: View {
    var body: some View {
        List {
            Section {
                Text("Follow these steps to improve your privacy. Tap any step with an action button to go directly to the relevant settings.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            stepsSection(title: "Location Privacy", steps: SettingsGuide.locationSteps)
            stepsSection(title: "Bluetooth Privacy", steps: SettingsGuide.bluetoothSteps)
            stepsSection(title: "WiFi Privacy", steps: SettingsGuide.wifiSteps)
        }
        .navigationTitle("Settings Guide")
    }

    @ViewBuilder
    private func stepsSection(title: String, steps: [SettingsStep]) -> some View {
        Section(title) {
            ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(.blue.opacity(0.1))
                                .frame(width: 32, height: 32)
                            Image(systemName: step.systemImage)
                                .font(.system(size: 14))
                                .foregroundStyle(.blue)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(index + 1). \(step.title)")
                                .font(.subheadline)
                                .fontWeight(.medium)

                            Text(step.description)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    if let url = step.settingsURL {
                        Button {
                            SettingsGuide.openSettings(url: url)
                        } label: {
                            Label("Open Settings", systemImage: "arrow.up.forward.app")
                                .font(.caption)
                        }
                        .padding(.leading, 44)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}
