import SwiftUI
import MapKit
import SwiftData

struct LocationHistoryMapView: View {
    @Query(sort: \LocationSnapshot.timestamp, order: .reverse)
    private var snapshots: [LocationSnapshot]

    @State private var position: MapCameraPosition = .automatic

    var body: some View {
        VStack(spacing: 0) {
            if snapshots.isEmpty {
                ContentUnavailableView(
                    "No Location History",
                    systemImage: "map",
                    description: Text("Start location tracking to see your movement history here. This shows what an app with your location permissions would see.")
                )
            } else {
                Map(position: $position) {
                    ForEach(snapshots) { snapshot in
                        Annotation(
                            snapshot.timestamp.formatted(date: .omitted, time: .shortened),
                            coordinate: snapshot.coordinate
                        ) {
                            Circle()
                                .fill(.blue)
                                .frame(width: 10, height: 10)
                                .overlay(
                                    Circle()
                                        .stroke(.white, lineWidth: 2)
                                )
                        }
                    }

                    MapPolyline(coordinates: snapshots.reversed().map(\.coordinate))
                        .stroke(.blue.opacity(0.5), lineWidth: 2)
                }

                infoBar
            }
        }
        .navigationTitle("Location History")
    }

    @ViewBuilder
    private var infoBar: some View {
        VStack(spacing: 4) {
            HStack {
                Image(systemName: "info.circle")
                Text("This is what an app with your location permissions would see")
                    .font(.caption)
            }
            .foregroundStyle(.secondary)

            Text("\(snapshots.count) location points recorded")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
    }
}
