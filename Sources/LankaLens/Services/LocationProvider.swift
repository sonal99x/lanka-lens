import Foundation
import CoreLocation
import Observation

/// Thin wrapper around CLLocationManager. Falls back to Colombo when permission is denied
/// or no fix is available (for example in the simulator).
@Observable
final class LocationProvider: NSObject, CLLocationManagerDelegate {
    static let colombo = CLLocationCoordinate2D(latitude: 6.9271, longitude: 79.8612)

    private let manager = CLLocationManager()
    private(set) var latest: CLLocationCoordinate2D?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    /// Best known coordinate, never nil.
    var current: CLLocationCoordinate2D { latest ?? Self.colombo }

    func start() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            break
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways {
            manager.requestLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        latest = locations.last?.coordinate
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Keep the fallback coordinate; nothing else to do.
    }
}
