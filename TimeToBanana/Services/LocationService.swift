//
//  LocationService.swift
//  TimeToBanana
//
//  Where the runner is, asked for "while using the app" only when the Wear tab
//  first opens. Approximate location is plenty. The location is only used to
//  ask for the forecast and to name the town, and is never stored off the phone.
//  Also searches for places by city or postal code, with Apple's geocoder.
//

import CoreLocation
import Foundation
import Observation

@Observable
final class LocationService: NSObject, CLLocationManagerDelegate {
    enum Status: Equatable {
        case unknown, asking, denied, located
    }

    private(set) var status: Status = .unknown
    private(set) var current: Place?

    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private let geocoder = CLGeocoder()
    @ObservationIgnored private var waiting: [CheckedContinuation<Place?, Never>] = []

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        updateStatus(manager.authorizationStatus)
    }

    /// The runner's place, asking permission the first time. Nil if they said no
    /// or the phone can't tell.
    func locate() async -> Place? {
        switch manager.authorizationStatus {
        case .notDetermined:
            status = .asking
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            status = .denied
            return nil
        default:
            manager.requestLocation()
        }
        return await withCheckedContinuation { continuation in
            waiting.append(continuation)
        }
    }

    private func finish(_ place: Place?) {
        let continuations = waiting
        waiting = []
        continuations.forEach { $0.resume(returning: place) }
    }

    private func updateStatus(_ authorization: CLAuthorizationStatus) {
        switch authorization {
        case .denied, .restricted: status = .denied
        case .notDetermined: status = .unknown
        default: if status != .located { status = .unknown }
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let authorization = manager.authorizationStatus
        Task { @MainActor in
            self.updateStatus(authorization)
            switch authorization {
            case .authorizedWhenInUse, .authorizedAlways:
                if !self.waiting.isEmpty { self.manager.requestLocation() }
            case .denied, .restricted:
                self.finish(nil)
            default:
                break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            let name = await self.name(for: location)
            let place = Place(name: name, latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
            self.current = place
            self.status = .located
            self.finish(place)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.finish(self.current)
        }
    }

    private func name(for location: CLLocation) async -> String {
        guard let placemark = try? await geocoder.reverseGeocodeLocation(location).first else { return "HERE" }
        return LocationService.label(for: placemark)
    }

    /// "PORTLAND, OR", or "LYON, FRANCE" outside the US.
    static func label(for placemark: CLPlacemark) -> String {
        let town = placemark.locality ?? placemark.subAdministrativeArea ?? placemark.name ?? "HERE"
        let region: String?
        if placemark.isoCountryCode == "US" {
            region = placemark.administrativeArea
        } else {
            region = placemark.country
        }
        return [town, region].compactMap { $0 }.joined(separator: ", ").uppercased()
    }

    /// Places matching a city name or postal code.
    func search(_ query: String) async -> [Place] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }
        let placemarks = (try? await CLGeocoder().geocodeAddressString(trimmed)) ?? []
        var seen = Set<String>()
        return placemarks.compactMap { placemark in
            guard let location = placemark.location else { return nil }
            let label = LocationService.label(for: placemark)
            guard seen.insert(label).inserted else { return nil }
            return Place(name: label, latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
        }
    }
}
