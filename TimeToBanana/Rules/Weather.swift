//
//  Weather.swift
//  TimeToBanana
//
//  The weather for one moment, in the app's own terms, and where it can come
//  from. The rest of the app never talks to a weather service directly: it
//  asks a `ForecastRouter`, which picks a source by how far out the date is
//  (requirements 3.3.1). Sources plug in behind small protocols, so the
//  long-range ones (set aside for now: forecasts stop at 10 days) can be added later without
//  touching anything else.
//
//  Everything here is °F, mph and inches, like the outfit table.
//

import Foundation

nonisolated enum WeatherCondition: String, Codable, Sendable, CaseIterable {
    case clear, partlyCloudy, cloudy, fog, drizzle, rain, heavyRain, thunderstorm, snow, sleet, windy

    var isRain: Bool { [.drizzle, .rain, .heavyRain, .thunderstorm, .sleet].contains(self) }
    var isSnow: Bool { self == .snow || self == .sleet }

    var name: String {
        switch self {
        case .clear: "CLEAR"
        case .partlyCloudy: "PARTLY CLOUDY"
        case .cloudy: "CLOUDY"
        case .fog: "FOG"
        case .drizzle: "DRIZZLE"
        case .rain: "RAIN"
        case .heavyRain: "HEAVY RAIN"
        case .thunderstorm: "STORMS"
        case .snow: "SNOW"
        case .sleet: "SLEET"
        case .windy: "WINDY"
        }
    }
}

/// How sure the forecast can be, which the screen says out loud.
nonisolated enum ForecastKind: String, Codable, Sendable {
    /// An hourly forecast: now to 10 days out.
    case hourly
    /// A long-range daily forecast, with the hour estimated from the day's low and high.
    case longRange
    /// Typical weather for the place and date, from historical averages.
    case typical
}

nonisolated struct WeatherMoment: Codable, Equatable, Sendable {
    var date: Date
    var temperature: Double
    var feelsLike: Double
    var windSpeed: Double
    var windGust: Double
    /// 0 to 1.
    var precipitationChance: Double
    /// Inches in the hour.
    var precipitationAmount: Double
    /// 0 to 1.
    var humidity: Double
    var dewPoint: Double
    var uvIndex: Int
    var condition: WeatherCondition
    var isDaylight: Bool
    var sunrise: Date?
    var sunset: Date?
    var kind: ForecastKind = .hourly

    /// Raining (or sleeting) now, or likely to.
    var isWet: Bool {
        condition.isRain || precipitationChance >= Tuning.rainChance
    }
}

/// A place to get the weather for.
nonisolated struct Place: Codable, Equatable, Hashable, Sendable {
    var name: String
    var latitude: Double
    var longitude: Double
    /// "America/New_York". Nil for where the phone is, and for places saved before this was.
    var timeZoneID: String?

    /// The place's own time zone; the phone's if it isn't known.
    var timeZone: TimeZone { timeZoneID.flatMap(TimeZone.init(identifier:)) ?? .current }
}

nonisolated enum ClockTime {
    /// The same time on the clock in another time zone: 7 AM in Portland to 7 AM in Boston.
    static func moved(_ date: Date, from: TimeZone, to: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = from
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        calendar.timeZone = to
        return calendar.date(from: parts) ?? date
    }
}

nonisolated enum WeatherProblem: Error, Equatable, Sendable {
    /// No source covers a date this far out yet.
    case tooFarOut(daysOut: Int)
    /// The service couldn't be reached or said no.
    case unavailable(String)
}

/// Hour-by-hour forecasts: WeatherKit on iOS. Covers now to `range` days out.
nonisolated protocol HourlyWeatherSource: Sendable {
    var rangeDays: Int { get }
    /// A moment for each hour between two dates, in order, each dated when its hour starts.
    /// The calendar is in the place's time zone.
    func hours(at place: Place, from start: Date, to end: Date, calendar: Calendar) async throws -> [WeatherMoment]
}

/// The weather for a moment, and the hours around it when there's an hourly forecast.
nonisolated struct Forecast: Sendable {
    var moment: WeatherMoment
    var hours: [WeatherMoment] = []
}

/// A day's low and high, and the rest, for a day further out than hourly forecasts go.
nonisolated struct DailyWeather: Codable, Equatable, Sendable {
    var date: Date
    var low: Double
    var high: Double
    var precipitationChance: Double
    var windSpeed: Double
    var humidity: Double
    var dewPoint: Double
    var uvIndex: Int
    var condition: WeatherCondition
    var sunrise: Date?
    var sunset: Date?
}

/// A long-range daily forecast (AccuWeather's 45-day, through the token server,
/// if it is ever wanted). Covers up to `rangeDays` days out.
nonisolated protocol LongRangeWeatherSource: Sendable {
    var rangeDays: Int { get }
    func daily(at place: Place, on date: Date) async throws -> DailyWeather
}

/// Typical weather for a place and day of the year, for any date (Visual
/// Crossing's historical averages, through the token server).
nonisolated protocol TypicalWeatherSource: Sendable {
    func typical(at place: Place, on date: Date) async throws -> DailyWeather
}

/// Picks a source by how far out the date is, and turns daily forecasts into
/// an estimate for the chosen hour.
nonisolated struct ForecastRouter: Sendable {
    var hourly: any HourlyWeatherSource
    var longRange: (any LongRangeWeatherSource)?
    var typical: (any TypicalWeatherSource)?
    var calendar = Calendar.current

    func weather(at place: Place, on date: Date, now: Date = Date()) async throws -> WeatherMoment {
        try await forecast(at: place, on: date, now: now).moment
    }

    /// The whole day's hours come in one request, for the outfit and the best time
    /// to run. Today comes with tomorrow, for when today's hours have gone by.
    func forecast(at place: Place, on date: Date, now: Date = Date()) async throws -> Forecast {
        let days = ForecastRouter.daysOut(from: now, to: date, calendar: calendar)
        if days <= hourly.rangeDays {
            let start = calendar.startOfDay(for: date)
            let end = calendar.date(byAdding: .day, value: days == 0 ? 2 : 1, to: start) ?? start.addingTimeInterval(86400)
            let hours = try await hourly.hours(at: place, from: start, to: end, calendar: calendar)
            guard let moment = ForecastRouter.moment(at: date, in: hours) else {
                throw WeatherProblem.unavailable("no hourly forecast")
            }
            return Forecast(moment: moment, hours: hours)
        }
        if let longRange, days <= longRange.rangeDays {
            let day = try await longRange.daily(at: place, on: date)
            return Forecast(moment: ForecastRouter.estimate(day, at: date, kind: .longRange, calendar: calendar))
        }
        if let typical {
            let day = try await typical.typical(at: place, on: date)
            return Forecast(moment: ForecastRouter.estimate(day, at: date, kind: .typical, calendar: calendar))
        }
        throw WeatherProblem.tooFarOut(daysOut: days)
    }

    /// The hour a date falls in, as the weather for that date. Nil if the hours don't reach it.
    static func moment(at date: Date, in hours: [WeatherMoment]) -> WeatherMoment? {
        guard var moment = hours.last(where: { $0.date <= date }),
              date.timeIntervalSince(moment.date) < 3600 else { return nil }
        moment.date = date
        return moment
    }

    /// Whole calendar days from `now` to `date` (0 for later today).
    static func daysOut(from now: Date, to date: Date, calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: now)
        let end = calendar.startOfDay(for: date)
        return calendar.dateComponents([.day], from: start, to: end).day ?? 0
    }

    /// The temperature at a time of day, from the day's low and high: lowest
    /// around sunrise, highest mid-afternoon, a smooth curve between.
    static func estimatedTemperature(low: Double, high: Double, hour: Double) -> Double {
        let coolest = Tuning.coolestHour, warmest = Tuning.warmestHour
        let fraction: Double
        if hour >= coolest && hour <= warmest {
            fraction = (hour - coolest) / (warmest - coolest)
        } else {
            // Cooling from mid-afternoon to the next morning.
            let sinceWarmest = hour > warmest ? hour - warmest : hour + 24 - warmest
            fraction = 1 - sinceWarmest / (24 - (warmest - coolest))
        }
        let eased = (1 - cos(Double.pi * max(0, min(1, fraction)))) / 2
        return low + (high - low) * eased
    }

    static func estimate(_ day: DailyWeather, at date: Date, kind: ForecastKind,
                         calendar: Calendar = .current) -> WeatherMoment {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let hour = Double(parts.hour ?? 12) + Double(parts.minute ?? 0) / 60
        let temperature = estimatedTemperature(low: day.low, high: day.high, hour: hour)
        let daylight: Bool
        if let sunrise = day.sunrise, let sunset = day.sunset {
            daylight = date >= sunrise && date < sunset
        } else {
            daylight = hour >= 6.5 && hour < 18.5
        }
        return WeatherMoment(
            date: date, temperature: temperature,
            feelsLike: FeelsLike.apparent(temperature: temperature, windSpeed: day.windSpeed, humidity: day.humidity),
            windSpeed: day.windSpeed, windGust: day.windSpeed * 1.4, precipitationChance: day.precipitationChance,
            precipitationAmount: 0, humidity: day.humidity, dewPoint: day.dewPoint,
            uvIndex: daylight ? day.uvIndex : 0, condition: day.condition, isDaylight: daylight,
            sunrise: day.sunrise, sunset: day.sunset, kind: kind)
    }
}

/// Feels-like temperature for sources that only give the air temperature:
/// the US National Weather Service's wind chill and heat index.
nonisolated enum FeelsLike {
    static func apparent(temperature t: Double, windSpeed v: Double, humidity: Double) -> Double {
        if t <= 50 && v > 3 {
            let p = pow(v, 0.16)
            return 35.74 + 0.6215 * t - 35.75 * p + 0.4275 * t * p
        }
        if t >= 80 {
            let r = humidity * 100
            return -42.379 + 2.04901523 * t + 10.14333127 * r - 0.22475541 * t * r - 0.00683783 * t * t
                - 0.05481717 * r * r + 0.00122874 * t * t * r + 0.00085282 * t * r * r - 0.00000199 * t * t * r * r
        }
        return t
    }
}
