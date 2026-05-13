import SwiftUI

struct DeviceDetailView: View {
    let device: DiscoveredPeripheral
    @Environment(AnnotationStore.self) private var annotations
    @State private var noteText: String = ""
    @State private var isKnown: Bool = false

    private var annotationID: String {
        AnnotationStore.bleIdentifier(for: device)
    }

    var body: some View {
        List {
            annotationSection
            identificationSection
            signalSection
            if let classification = device.classification {
                classificationSection(classification)
            }
            technicalSection
        }
        .navigationTitle(device.displayName)
        .onAppear {
            isKnown = annotations.isKnown(annotationID)
            noteText = annotations.note(for: annotationID)
        }
    }

    @ViewBuilder
    private var annotationSection: some View {
        Section("Your Notes") {
            Toggle(isOn: $isKnown) {
                Label("Known Device", systemImage: isKnown ? "checkmark.seal.fill" : "checkmark.seal")
            }
            .onChange(of: isKnown) {
                annotations.setKnown(annotationID, isKnown: isKnown, source: "bluetooth", displayName: device.displayName)
            }

            TextField("Add a note about this device...", text: $noteText, axis: .vertical)
                .lineLimit(2...5)
                .onChange(of: noteText) {
                    annotations.setNote(annotationID, note: noteText, source: "bluetooth", displayName: device.displayName)
                }

            if isKnown {
                HStack {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                    Text("You've marked this as a known device")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private var identificationSection: some View {
        Section("Identification") {
            if let name = device.name {
                LabeledContent("Advertised Name", value: name)
            }
            if let manufacturer = device.manufacturer {
                LabeledContent("Manufacturer", value: manufacturer)
            }
            if let classification = device.classification {
                LabeledContent("Matched Signature", value: classification.signatureName)
                HStack {
                    Text("Threat Level")
                    Spacer()
                    RiskBadge(level: classification.threatLevel)
                }
                HStack {
                    Text("Category")
                    Spacer()
                    Label(classification.category.displayName, systemImage: classification.category.systemImage)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private var signalSection: some View {
        Section("Signal") {
            HStack {
                Text("Proximity")
                Spacer()
                ProximityIndicator(rssi: device.rssi)
                Text(device.proximityDescription)
                    .foregroundStyle(.secondary)
            }
            LabeledContent("RSSI", value: "\(device.rssi) dBm")
            LabeledContent("First Seen", value: device.firstSeen.formatted(date: .abbreviated, time: .shortened))
            LabeledContent("Last Seen", value: device.lastSeen.formatted(date: .abbreviated, time: .shortened))
        }
    }

    @ViewBuilder
    private func classificationSection(_ classification: ClassificationResult) -> some View {
        Section("About This Device") {
            Text(classification.description)
                .font(.body)
                .foregroundStyle(.secondary)

            LabeledContent("Match Method") {
                Text(matchMethodLabel(classification.matchType))
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var technicalSection: some View {
        Section("Technical Details") {
            LabeledContent("Identifier", value: device.id)
                .font(.caption)

            if let companyID = device.companyID {
                let hex = String(format: "0x%04X", companyID)
                if let mfr = device.manufacturer {
                    LabeledContent("Company ID", value: "\(mfr) (\(hex))")
                } else {
                    LabeledContent("Company ID", value: hex)
                }
            }

            if let mfgData = device.manufacturerDataHex {
                LabeledContent("Manufacturer Data") {
                    Text(mfgData)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }

            if !device.serviceUUIDs.isEmpty {
                LabeledContent("Service UUIDs") {
                    VStack(alignment: .trailing) {
                        ForEach(device.serviceUUIDs, id: \.self) { uuid in
                            Text(uuid)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    private func matchMethodLabel(_ type: ClassificationResult.MatchType) -> String {
        switch type {
        case .manufacturerDataPrefix: "Manufacturer Data"
        case .companyID: "Company ID"
        case .serviceUUID: "Service UUID"
        case .namePattern: "Name Pattern"
        case .localName: "Device Name"
        }
    }
}
