import SwiftUI
import SwiftData

struct NetworkHistoryView: View {
    @Query(sort: \NetworkRecord.connectedAt, order: .reverse)
    private var records: [NetworkRecord]

    var body: some View {
        List {
            if records.isEmpty {
                ContentUnavailableView(
                    "No Connection History",
                    systemImage: "wifi.slash",
                    description: Text("Network connections will be logged here as you use the WiFi analyzer.")
                )
            } else {
                ForEach(records) { record in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Label(record.ssid, systemImage: "wifi")
                                .font(.body)
                            Spacer()
                            WiFiRiskBadge(level: record.threatLevel)
                        }

                        HStack {
                            Text(record.connectedAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            if let manufacturer = record.manufacturer {
                                Text(manufacturer)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        if record.threatLevel != .safe {
                            Text(record.threatReasons.joined(separator: " "))
                                .font(.caption2)
                                .foregroundStyle(.orange)
                                .lineLimit(2)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .navigationTitle("Connection History")
    }
}
