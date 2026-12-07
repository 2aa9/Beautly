import Foundation
import CoreLocation
import Observation

@Observable
final class LocationManager: NSObject, CLLocationManagerDelegate {
    var location: CLLocation?
    var status: CLAuthorizationStatus = .notDetermined

    @ObservationIgnored private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func request() {
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
    }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        let s = m.authorizationStatus
        DispatchQueue.main.async { self.status = s }
        if s == .authorizedWhenInUse || s == .authorizedAlways { m.startUpdatingLocation() }
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        DispatchQueue.main.async { self.location = last }
    }

    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}

    /// Where to measure distances from: the phone if it is inside the chosen city, otherwise the city centre.
    func reference(for city: City) -> CLLocation {
        let center = CLLocation(latitude: city.center.latitude, longitude: city.center.longitude)
        if let location, location.distance(from: center) < 60_000 { return location }
        return center
    }

    var usingRealLocation: Bool { location != nil }

    /// The emirate the phone is in, if it is in the UAE.
    func nearestCity() -> City? {
        guard let location else { return nil }
        let best = City.allCases.min {
            CLLocation(latitude: $0.center.latitude, longitude: $0.center.longitude).distance(from: location) <
            CLLocation(latitude: $1.center.latitude, longitude: $1.center.longitude).distance(from: location)
        }
        guard let best else { return nil }
        let d = CLLocation(latitude: best.center.latitude, longitude: best.center.longitude).distance(from: location)
        return d < 80_000 ? best : nil
    }
}
