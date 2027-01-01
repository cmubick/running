//
//  LocationService.swift
//  TimeToBanana
//
//  Where the runner is, asked for "while using the app" only when the Wear tab
//  first opens. Precise to about 100 m, so the forecast is for the part of town
//  they're in and the label can say so ("SELLWOOD 97202", not just "PORTLAND").
//  If they allowed only approximate location, it asks once a session for the
//  precise spot, and falls back to the town. Found again when it's over five
//  minutes old. The location is only used to ask for the forecast and to name
//  the place, and is never stored off the phone.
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
    /// When `current` was found.
    private(set) var currentAt: Date?
    @ObservationIgnored private var askedForPrecise = false

    /// How old the current location may get before it's found again.
    static let freshFor: TimeInterval = 5 * 60

    /// True when there's no location yet, or it's old enough that the runner may have moved.
    var isStale: Bool {
        guard let currentAt else { return true }
        return Date().timeIntervalSince(currentAt) > Self.freshFor
    }

    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private let geocoder = CLGeocoder()
    @ObservationIgnored private var waiting: [CheckedContinuation<Place?, Never>] = []

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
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
            askForPreciseIfNeeded()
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
                self.askForPreciseIfNeeded()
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
        let precise = manager.accuracyAuthorization == .fullAccuracy
        Task { @MainActor in
            let name = await self.name(for: location, precise: precise)
            let place = Place(name: name, latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
            self.current = place
            self.currentAt = Date()
            self.status = .located
            self.finish(place)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.finish(self.current)
        }
    }

    /// Approximate location is a few km off: ask, once a session, for the precise spot.
    private func askForPreciseIfNeeded() {
        guard manager.accuracyAuthorization == .reducedAccuracy, !askedForPrecise else { return }
        askedForPrecise = true
        manager.requestTemporaryFullAccuracyAuthorization(withPurposeKey: "RunWeather")
    }

    private func name(for location: CLLocation, precise: Bool) async -> String {
        guard let placemark = try? await geocoder.reverseGeocodeLocation(location).first else { return "HERE" }
        return precise ? LocationService.nearbyLabel(for: placemark) : LocationService.label(for: placemark)
    }

    /// Where exactly: the neighborhood (or town) and the ZIP, "SELLWOOD 97202".
    /// Falls back to the town label without a postal code.
    static func nearbyLabel(for placemark: CLPlacemark) -> String {
        guard let postalCode = placemark.postalCode else { return label(for: placemark) }
        let area = placemark.subLocality ?? placemark.locality ?? placemark.subAdministrativeArea
        return [area, postalCode].compactMap { $0 }.joined(separator: " ").uppercased()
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
            return Place(name: label, latitude: location.coordinate.latitude, longitude: location.coordinate.longitude,
                         timeZoneID: placemark.timeZone?.identifier)
        }
    }

    /// The place with its time zone filled in, for places saved without one. Unchanged if it can't be found.
    func withTimeZone(_ place: Place) async -> Place {
        guard place.timeZoneID == nil else { return place }
        let location = CLLocation(latitude: place.latitude, longitude: place.longitude)
        var place = place
        place.timeZoneID = (try? await CLGeocoder().reverseGeocodeLocation(location))?.first?.timeZone?.identifier
        return place
    }
}
