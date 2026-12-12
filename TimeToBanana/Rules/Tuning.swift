//
//  Tuning.swift
//  TimeToBanana
//
//  Every number the outfit picker and the forecast use, in one place, like
//  Skate's Tuning.swift. Temperatures are °F "run temperature": feels like,
//  plus the runner's hot/cold offset and the run type.
//

import Foundation

nonisolated enum Tuning {
    // MARK: The outfit table (requirements 3.5). Each is the lowest run temperature of its row.

    static let singletFrom = 80.0
    static let warmFrom = 70.0          // cap or visor
    static let shortSleeveFrom = 50.0
    static let longSleeveFrom = 45.0    // long sleeve, shorts
    static let headbandFrom = 35.0      // long sleeve, long bottoms, light gloves, headband
    static let lightJacketFrom = 25.0   // + light jacket, beanie
    static let baseLayerFrom = 15.0     // base layer, mittens, gaiter
    static let insulatedFrom = 0.0      // insulated jacket, wind pants, wool socks
    // Below insulatedFrom: everything, and consider the treadmill.

    // MARK: The runner

    /// How much each step of "runs hot or cold" shifts the run temperature.
    static func warmthOffset(_ warmth: RunsWarmth) -> Double {
        switch warmth {
        case .veryCold: -10
        case .cold: -5
        case .neutral: 0
        case .hot: 5
        case .veryHot: 10
        }
    }

    /// Races and hard workouts run warmer.
    static func runTypeOffset(_ type: RunType) -> Double {
        switch type {
        case .easy, .long: 0
        case .workout, .race: 5
        }
    }

    /// Walks, hikes and rides make less heat than a run (requirements 11.7): a
    /// runner dresses for 15 to 20 °F warmer than it feels, a walker for 5 to 10,
    /// so the table is read about 10 °F colder. Harder hikes move back toward a
    /// run; a ride is a walk plus the wind you make.
    static func activityOffset(_ activity: Activity, _ hike: HikeEffort = .medium) -> Double {
        switch activity {
        case .run: 0
        case .walk: -10
        case .hike:
            switch hike {
            case .easy: -10
            case .medium: -5
            case .hard: 0
            }
        case .bike: -13
        }
    }

    /// Hiking boots instead of trail shoes below this run temperature.
    static let bootsBelow = 35.0

    // MARK: Weather

    /// A rain chance at or above this counts as rain.
    static let rainChance = 0.5
    /// Above this, rain adds only an optional light rain jacket.
    static let rainJacketOptionalAbove = 50.0
    /// Wind at or above this calls for at least a light jacket below `windJacketBelow`.
    static let windyMph = 15.0
    static let windJacketBelow = 55.0
    /// UV at or above this adds sunscreen and sunglasses.
    static let highUV = 6
    /// Hot and sticky: feels like at or above `heatFrom` with a dew point at or above `stickyDewPoint`.
    static let heatFrom = 80.0
    static let stickyDewPoint = 65.0

    // MARK: The runner's buddy and face

    static let dogCoatBelow = 35.0
    static let shiverBelow = 35.0
    static let sweatFrom = 80.0

    // MARK: Forecast

    /// Hourly forecasts reach this many days out (WeatherKit's 10-day forecast). The
    /// time picker stops here: Chris decided 10 days is enough (forecasts past it are poor).
    static let hourlyDays = 10
    /// Keep a forecast this long before asking again.
    static let cacheSeconds: TimeInterval = 30 * 60
    /// A picked place and time go back to "here, now" after the app is away this long.
    static let pickResetSeconds: TimeInterval = 60 * 60
    /// Days out from which a race card says "check again closer to race day".
    static let checkAgainDays = 11

    /// For estimating an hour from a day's low and high.
    static let coolestHour = 6.0
    static let warmestHour = 15.0

    // MARK: Walks, hikes and rides (requirements 11)

    /// Walks from Health shorter than this (half a mile) aren't imported.
    static let shortestWalkMeters = Units.metersPerMile / 2

    // MARK: The replay (requirements 11.5)

    /// The replay draws hills this many times steeper than they are, so the grade shows.
    static let gradeScale = 4.0
    /// Hikes, more dramatic still.
    static let hikeGradeScale = 6.0
    /// Past this many miles or km, flags go every 5 instead of every 1.
    static let crowdedFlags = 20.0
    /// The cyclist bends over from this speed, and tucks from the next.
    static let ridingBentMph = 12.0
    static let ridingTuckedMph = 20.0
    /// Meters across the ride replay's side-scroller (a run's is 220): wider,
    /// since a ride covers several times the ground in the same 30 seconds.
    static let rideWindowMeters = 330.0

    // MARK: Replay music (requirements 11.6)

    /// Where each step of the music's intensity starts (1, 2 and 3; below the
    /// first is 0): the speed as a share of the workout's usual speed, or for
    /// hikes the grade (0.04 is 4% uphill). Rides swing widest.
    static func musicBands(_ activity: Activity) -> [Double] {
        switch activity {
        case .run: [0.85, 0.97, 1.06]
        case .walk: [0.85, 0.97, 1.08]
        case .hike: [-0.02, 0.04, 0.10]
        case .bike: [0.75, 0.93, 1.07]
        }
    }

    /// With no distance to follow (some indoor workouts), the music sits here.
    static let musicWithoutDistance = 2
}
