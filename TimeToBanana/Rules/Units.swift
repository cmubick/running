//
//  Units.swift
//  TimeToBanana
//
//  Degrees and distances, and turning between them. Everything inside the app
//  works in °F and meters; these only matter at the edges, for showing and typing.
//

import Foundation

nonisolated enum TemperatureUnit: String, CaseIterable, Codable, Sendable {
    case fahrenheit, celsius

    var symbol: String { self == .fahrenheit ? "°F" : "°C" }

    /// What the phone's region uses.
    static func regionDefault(_ locale: Locale = .current) -> TemperatureUnit {
        let measures = locale.measurementSystem
        // The US (and a few others) use Fahrenheit; Locale says so through its measurement system.
        return measures == .us ? .fahrenheit : .celsius
    }

    /// A temperature in °F shown in this unit, rounded to a whole degree.
    func display(fahrenheit: Double) -> Int {
        switch self {
        case .fahrenheit: Int(fahrenheit.rounded())
        case .celsius: Int(Units.celsius(fromFahrenheit: fahrenheit).rounded())
        }
    }

    /// A temperature difference in °F (say "6° warmer") in this unit.
    func displayDifference(fahrenheit: Double) -> Int {
        switch self {
        case .fahrenheit: Int(fahrenheit.rounded())
        case .celsius: Int((fahrenheit * 5 / 9).rounded())
        }
    }
}

nonisolated enum DistanceUnit: String, CaseIterable, Codable, Sendable {
    case miles, kilometers

    var short: String { self == .miles ? "MI" : "KM" }
    var meters: Double { self == .miles ? Units.metersPerMile : 1000 }

    static func regionDefault(_ locale: Locale = .current) -> DistanceUnit {
        // Only the US and UK measure runs in miles.
        let system = locale.measurementSystem
        return system == .us || system == .uk ? .miles : .kilometers
    }
}

nonisolated enum Units {
    static let metersPerMile = 1609.344

    static func celsius(fromFahrenheit f: Double) -> Double { (f - 32) * 5 / 9 }
    static func fahrenheit(fromCelsius c: Double) -> Double { c * 9 / 5 + 32 }
    static func mph(fromMetersPerSecond speed: Double) -> Double { speed * 3600 / metersPerMile }
    static func kmh(fromMetersPerSecond speed: Double) -> Double { speed * 3.6 }
}
