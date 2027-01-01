//
//  Settings.swift
//  TimeToBanana
//
//  Everything the user sets on the ME screen. Saved as one JSON blob in
//  UserDefaults. The field names are part of users' saved data: never rename
//  one once it has shipped. New fields need a default, so old saves still load.
//

import Foundation

/// How warm or cold someone runs, in five steps.
nonisolated enum RunsWarmth: String, CaseIterable, Codable, Sendable {
    case veryCold, cold, neutral, hot, veryHot

    var name: String {
        switch self {
        case .veryCold: "VERY COLD"
        case .cold: "COLD"
        case .neutral: "NEUTRAL"
        case .hot: "HOT"
        case .veryHot: "VERY HOT"
        }
    }
}

/// The hat for weather that doesn't call for anything in particular.
nonisolated enum DefaultHat: String, CaseIterable, Codable, Sendable {
    case none, cap, visor

    var name: String { self == .none ? "NONE" : rawValue.uppercased() }
}

/// Which full-length bottoms someone reaches for.
nonisolated enum LongBottoms: String, CaseIterable, Codable, Sendable {
    case tights, pants

    var name: String { self == .tights ? "TIGHTS" : "PANTS" }
}

/// How much running someone has done. Sets the pace fatigue factor until they
/// move the slider themselves.
nonisolated enum Experience: String, CaseIterable, Codable, Sendable {
    case new, regular, seasoned

    var name: String { rawValue.uppercased() }
}

nonisolated struct AppSettings: Codable, Equatable, Sendable {
    // Units
    var temperatureUnit: TemperatureUnit = .regionDefault()
    var distanceUnit: DistanceUnit = .regionDefault()

    // Sound and feel. Sound is off until the user turns it on.
    var soundOn = false
    var hapticsOn = true

    // What to Wear (requirements 3.6). Temperatures are in °F.
    var runsWarmth: RunsWarmth = .neutral
    var idealTemperature = 50.0
    var defaultHat: DefaultHat = .cap
    var longBottoms: LongBottoms = .tights
    var shortsDownTo = 45.0
    var glovesFrom = 44.0

    // The best time to run (requirements 3.8).
    var windowMinutes = 60
    /// Hours of the day the runner would run, 0 to 24.
    var windowEarliest = 5
    var windowLatest = 21
    var windowRain: Tolerance = .preferNot
    var windowWind: Tolerance = .preferNot
    var windowDark: Tolerance = .preferNot

    /// Bring runs in from Apple Health, and keep them coming.
    var healthImport = false
    /// Which other workouts come in from Health with the runs (requirements 11.2).
    var importWalks = true
    var importHikes = true
    var importRides = true
    /// Bring in every workout Health has, not just the past 12 months.
    var importAllTime = false
    /// Cycling gear the rider has; the bike outfit uses it (requirements 11.7).
    var cyclingGear: [CyclingGear] = []

    // Pace (requirements 4.4).
    /// No longer used: race estimates always slow down with distance (Chris,
    /// 2026-11-30). Kept so saved settings still decode; never reuse the name.
    var dynamicPacing = false
    var experience: Experience = .regular
    /// Set once the user moves the fatigue slider; until then experience decides.
    var customFatigue: Double?

    init() {}

    // Decoding by hand so a save missing newer fields still loads, with defaults for the rest.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = AppSettings()
        temperatureUnit = (try? c.decodeIfPresent(TemperatureUnit.self, forKey: .temperatureUnit)) ?? d.temperatureUnit
        distanceUnit = (try? c.decodeIfPresent(DistanceUnit.self, forKey: .distanceUnit)) ?? d.distanceUnit
        soundOn = (try? c.decodeIfPresent(Bool.self, forKey: .soundOn)) ?? d.soundOn
        hapticsOn = (try? c.decodeIfPresent(Bool.self, forKey: .hapticsOn)) ?? d.hapticsOn
        runsWarmth = (try? c.decodeIfPresent(RunsWarmth.self, forKey: .runsWarmth)) ?? d.runsWarmth
        idealTemperature = (try? c.decodeIfPresent(Double.self, forKey: .idealTemperature)) ?? d.idealTemperature
        defaultHat = (try? c.decodeIfPresent(DefaultHat.self, forKey: .defaultHat)) ?? d.defaultHat
        longBottoms = (try? c.decodeIfPresent(LongBottoms.self, forKey: .longBottoms)) ?? d.longBottoms
        shortsDownTo = (try? c.decodeIfPresent(Double.self, forKey: .shortsDownTo)) ?? d.shortsDownTo
        glovesFrom = (try? c.decodeIfPresent(Double.self, forKey: .glovesFrom)) ?? d.glovesFrom
        windowMinutes = (try? c.decodeIfPresent(Int.self, forKey: .windowMinutes)) ?? d.windowMinutes
        windowEarliest = (try? c.decodeIfPresent(Int.self, forKey: .windowEarliest)) ?? d.windowEarliest
        windowLatest = (try? c.decodeIfPresent(Int.self, forKey: .windowLatest)) ?? d.windowLatest
        windowRain = (try? c.decodeIfPresent(Tolerance.self, forKey: .windowRain)) ?? d.windowRain
        windowWind = (try? c.decodeIfPresent(Tolerance.self, forKey: .windowWind)) ?? d.windowWind
        windowDark = (try? c.decodeIfPresent(Tolerance.self, forKey: .windowDark)) ?? d.windowDark
        dynamicPacing = (try? c.decodeIfPresent(Bool.self, forKey: .dynamicPacing)) ?? d.dynamicPacing
        healthImport = (try? c.decodeIfPresent(Bool.self, forKey: .healthImport)) ?? d.healthImport
        importWalks = (try? c.decodeIfPresent(Bool.self, forKey: .importWalks)) ?? d.importWalks
        importHikes = (try? c.decodeIfPresent(Bool.self, forKey: .importHikes)) ?? d.importHikes
        importRides = (try? c.decodeIfPresent(Bool.self, forKey: .importRides)) ?? d.importRides
        importAllTime = (try? c.decodeIfPresent(Bool.self, forKey: .importAllTime)) ?? d.importAllTime
        cyclingGear = (try? c.decodeIfPresent([CyclingGear].self, forKey: .cyclingGear)) ?? d.cyclingGear
        experience = (try? c.decodeIfPresent(Experience.self, forKey: .experience)) ?? d.experience
        customFatigue = try? c.decodeIfPresent(Double.self, forKey: .customFatigue)
    }

    private static let key = "settings"

    static func load(from defaults: UserDefaults = .standard) -> AppSettings {
        guard let data = defaults.data(forKey: key),
              let settings = try? JSONDecoder().decode(AppSettings.self, from: data) else { return AppSettings() }
        return settings
    }

    func save(to defaults: UserDefaults = .standard) {
        if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: Self.key) }
    }
}
