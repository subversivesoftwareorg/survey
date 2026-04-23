import Foundation
import CoreLocation
import SwiftData

@Observable
final class LocationTracker: NSObject {
    private var locationManager: CLLocationManager?
    private var modelContext: ModelContext?

    private(set) var isTracking = false
    private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    private(set) var currentLocation: CLLocation?
    private(set) var snapshotCount = 0

    var authStatusDescription: String {
        switch authorizationStatus {
        case .notDetermined: "Not Determined"
        case .restricted: "Restricted"
        case .denied: "Denied"
        case .authorized, .authorizedAlways: "Authorized"
        @unknown default: "Unknown"
        }
    }

    var isAuthorized: Bool {
        authorizationStatus == .authorizedAlways ||
        authorizationStatus == .authorized
    }

    func configure(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func startTracking() {
        if locationManager == nil {
            locationManager = CLLocationManager()
            locationManager?.delegate = self
            locationManager?.desiredAccuracy = kCLLocationAccuracyBest
            locationManager?.distanceFilter = 50 // meters
        }

        switch authorizationStatus {
        case .notDetermined:
            locationManager?.requestWhenInUseAuthorization()
        case .authorized, .authorizedAlways:
            locationManager?.startUpdatingLocation()
            isTracking = true
        default:
            break
        }
    }

    func stopTracking() {
        locationManager?.stopUpdatingLocation()
        isTracking = false
    }

    func requestAlwaysAuthorization() {
        locationManager?.requestAlwaysAuthorization()
    }

    private func saveSnapshot(_ location: CLLocation) {
        guard let modelContext else { return }
        let snapshot = LocationSnapshot(location: location)
        modelContext.insert(snapshot)
        snapshotCount += 1
    }
}

extension LocationTracker: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if isAuthorized && isTracking == false {
            manager.startUpdatingLocation()
            isTracking = true
        }
    }

    func locationManager(
        _ manager: CLLocationManager,
        didUpdateLocations locations: [CLLocation]
    ) {
        guard let location = locations.last else { return }
        currentLocation = location
        saveSnapshot(location)
    }

    func locationManager(
        _ manager: CLLocationManager,
        didFailWithError error: Error
    ) {
        print("LocationTracker error: \(error.localizedDescription)")
    }
}
