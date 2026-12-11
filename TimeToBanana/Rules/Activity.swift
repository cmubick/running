//
//  Activity.swift
//  TimeToBanana
//
//  The four kinds of workout (requirements 11): run, walk, hike and bike, each
//  also indoors (a treadmill or a stationary bike). The raw values are saved in
//  users' journals: never rename one once shipped.
//

import Foundation

nonisolated enum Activity: String, CaseIterable, Codable, Sendable {
    case run, walk, hike, bike

    /// "RUN", for chips and labels.
    var name: String { rawValue.uppercased() }

    /// What an entry is called when it has no title: "Run", "Walk", "Hike", "Ride".
    var noun: String {
        switch self {
        case .run: "Run"
        case .walk: "Walk"
        case .hike: "Hike"
        case .bike: "Ride"
        }
    }

    /// "Treadmill run", "Treadmill walk", "Indoor ride". Hikes are never indoors.
    var indoorNoun: String {
        switch self {
        case .run: "Treadmill run"
        case .walk: "Treadmill walk"
        case .hike: "Hike"
        case .bike: "Indoor ride"
        }
    }

    /// Bikes show speed (mph or km/h); everything else shows pace.
    var usesSpeed: Bool { self == .bike }

    /// Whether this activity can be done indoors (treadmill or stationary bike).
    var canBeIndoors: Bool { self != .hike }
}

extension JournalEntry {
    /// The entry's activity. Entries saved before walks, hikes and rides have
    /// none, and are runs.
    nonisolated var kind: Activity {
        get { activity ?? .run }
        // Runs are saved without the field, as they always were.
        set { activity = newValue == .run ? nil : newValue }
    }

    /// On a treadmill or a stationary bike.
    nonisolated var isIndoors: Bool {
        get { indoor ?? false }
        set { indoor = newValue ? true : nil }
    }

    /// Kilometers or miles an hour, when there's a distance and a time.
    nonisolated func speed(_ unit: DistanceUnit) -> Double? {
        pace(unit).map { 3600 / $0 }
    }
}

nonisolated enum ActivityFormat {
    /// "15.2 MPH", "24.5 KM/H".
    static func speed(_ unitsPerHour: Double, _ unit: DistanceUnit) -> String {
        String(format: "%.1f ", unitsPerHour) + (unit == .miles ? "MPH" : "KM/H")
    }

    /// Meters per second as a speed in the runner's units.
    static func speed(metersPerSecond: Double, _ unit: DistanceUnit) -> String {
        speed(metersPerSecond * 3600 / unit.meters, unit)
    }

    /// Pace for runs and walks ("8:03/MI"), speed for rides ("15.2 MPH").
    static func paceOrSpeed(secondsPerUnit: Double, _ unit: DistanceUnit, _ activity: Activity) -> String {
        activity.usesSpeed ? speed(3600 / secondsPerUnit, unit) : JournalFormat.pace(secondsPerUnit, unit)
    }

    /// "1,240 FT" or "378 M".
    static func elevation(_ meters: Double, _ unit: DistanceUnit) -> String {
        let value = unit == .miles ? meters * 3.28084 : meters
        let number = NumberFormatter.localizedString(from: NSNumber(value: Int(value.rounded())), number: .decimal)
        return number + (unit == .miles ? " FT" : " M")
    }
}

// MARK: - Apple Health import

extension Journal {
    /// Whether a workout from Health comes into the journal: its activity is
    /// switched on, and walks are at least half a mile, so short walks (even
    /// ones started by hand on the watch) don't flood the journal. Nothing that
    /// started before `since` comes in (see `importStart`).
    nonisolated static func shouldImport(_ run: HealthRun, walks: Bool = true, hikes: Bool = true,
                                         rides: Bool = true, since: Date? = nil) -> Bool {
        if let since, run.start < since { return false }
        switch run.activity {
        case .run: return true
        case .walk: return walks && (run.meters ?? 0) >= Tuning.shortestWalkMeters
        case .hike: return hikes
        case .bike: return rides
        }
    }

    /// The oldest workout the Health import brings in: the past 12 months to the
    /// day (not this calendar year), or everything when the runner asks for all
    /// time. Someone with years of watch workouts would otherwise wait through
    /// thousands of them on the first sync.
    nonisolated static func importStart(now: Date = Date(), allTime: Bool,
                                        calendar: Calendar = .current) -> Date? {
        guard !allTime else { return nil }
        return calendar.date(byAdding: .month, value: -12, to: calendar.startOfDay(for: now))
    }
}
