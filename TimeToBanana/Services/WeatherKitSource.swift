//
//  WeatherKitSource.swift
//  TimeToBanana
//
//  Hourly forecasts from Apple WeatherKit: no server and no key in the app,
//  500,000 calls a month free with the developer membership. Needs the
//  WeatherKit capability on the App ID (see the README). The Apple Weather
//  mark and legal link must show near the weather: see WeatherAttribution.
//

import CoreLocation
import Foundation
import WeatherKit

struct WeatherKitSource: HourlyWeatherSource {
    let rangeDays = Tuning.hourlyDays

    func hours(at place: Place, from start: Date, to end: Date, calendar: Calendar) async throws -> [WeatherMoment] {
        let location = CLLocation(latitude: place.latitude, longitude: place.longitude)
        // Some time zones are half an hour off, so their day can start partway through a forecast hour.
        let firstHour = Date(timeIntervalSince1970: (start.timeIntervalSince1970 / 3600).rounded(.down) * 3600)
        do {
            let (hours, days) = try await WeatherService.shared.weather(
                for: location,
                including: .hourly(startDate: firstHour, endDate: end),
                .daily(startDate: start, endDate: end))
            guard !hours.isEmpty else { throw WeatherProblem.unavailable("no hourly forecast") }
            return hours.map { hour in
                let day = days.last { $0.date <= hour.date } ?? days.first
                return Self.moment(hour, day: day)
            }
        } catch let problem as WeatherProblem {
            throw problem
        } catch {
            throw WeatherProblem.unavailable(error.localizedDescription)
        }
    }

    private static func moment(_ hour: HourWeather, day: DayWeather?) -> WeatherMoment {
        let wind = hour.wind.speed.converted(to: .milesPerHour).value
        return WeatherMoment(
            date: hour.date,
            temperature: hour.temperature.converted(to: .fahrenheit).value,
            feelsLike: hour.apparentTemperature.converted(to: .fahrenheit).value,
            windSpeed: wind,
            windGust: hour.wind.gust?.converted(to: .milesPerHour).value ?? wind,
            precipitationChance: hour.precipitationChance,
            precipitationAmount: hour.precipitationAmount.converted(to: .inches).value,
            humidity: hour.humidity,
            dewPoint: hour.dewPoint.converted(to: .fahrenheit).value,
            uvIndex: hour.uvIndex.value,
            condition: condition(hour.condition, windMph: wind),
            isDaylight: hour.isDaylight,
            sunrise: day?.sun.sunrise,
            sunset: day?.sun.sunset,
            kind: .hourly)
    }

    static func condition(_ condition: WeatherKit.WeatherCondition, windMph: Double) -> TimeToBanana.WeatherCondition {
        switch condition {
        case .clear, .mostlyClear, .hot, .frigid:
            return windMph >= Tuning.windyMph ? .windy : .clear
        case .partlyCloudy:
            return .partlyCloudy
        case .cloudy, .mostlyCloudy, .smoky, .haze, .blowingDust:
            return .cloudy
        case .foggy:
            return .fog
        case .drizzle, .sunShowers:
            return .drizzle
        case .rain, .freezingDrizzle, .freezingRain:
            return .rain
        case .heavyRain, .hurricane, .tropicalStorm:
            return .heavyRain
        case .thunderstorms, .isolatedThunderstorms, .scatteredThunderstorms, .strongStorms:
            return .thunderstorm
        case .snow, .flurries, .heavySnow, .blizzard, .blowingSnow, .sunFlurries:
            return .snow
        case .sleet, .hail, .wintryMix:
            return .sleet
        case .breezy, .windy:
            return .windy
        @unknown default:
            return .cloudy
        }
    }
}

/// The Apple Weather mark and legal link, which WeatherKit requires on screen.
struct WeatherAttributionInfo: Equatable {
    var darkMark: URL
    var legalPage: URL

    static func load() async -> WeatherAttributionInfo? {
        guard let attribution = try? await WeatherService.shared.attribution else { return nil }
        return WeatherAttributionInfo(darkMark: attribution.combinedMarkDarkURL, legalPage: attribution.legalPageURL)
    }
}

#if DEBUG
/// Pretend weather for the simulator and screenshots: `-fakeWeather rain` (or clear,
/// hot, cold, snow, wind, night, fog), the same all day. `mixed` changes through the
/// day, for the best time to run: a wet morning, a clear afternoon, a storm at 7 PM.
struct FakeWeatherSource: HourlyWeatherSource {
    let kind: String
    let rangeDays = Tuning.hourlyDays

    func hours(at place: Place, from start: Date, to end: Date, calendar: Calendar) async throws -> [WeatherMoment] {
        stride(from: start, to: end, by: 3600).map { date in
            kind == "mixed" ? mixed(date, calendar: calendar) : weather(on: date)
        }
    }

    private func mixed(_ date: Date, calendar: Calendar) -> WeatherMoment {
        let hour = calendar.component(.hour, from: date)
        var moment = weather(on: date)
        moment.temperature = ForecastRouter.estimatedTemperature(low: 38, high: 56, hour: Double(hour))
        moment.feelsLike = moment.temperature
        moment.sunrise = calendar.date(bySettingHour: 7, minute: 15, second: 0, of: date)
        moment.sunset = calendar.date(bySettingHour: 17, minute: 45, second: 0, of: date)
        moment.isDaylight = (8..<18).contains(hour)
        moment.uvIndex = moment.isDaylight ? 3 : 0
        if hour < 11 {
            moment.condition = .rain
            moment.precipitationChance = 0.8
            moment.precipitationAmount = 0.08
        } else if hour == 19 {
            moment.condition = .thunderstorm
            moment.precipitationChance = 0.9
        }
        return moment
    }

    private func weather(on date: Date) -> WeatherMoment {
        var moment = WeatherMoment(date: date, temperature: 52, feelsLike: 49, windSpeed: 6, windGust: 9,
                                   precipitationChance: 0.1, precipitationAmount: 0, humidity: 0.6, dewPoint: 40,
                                   uvIndex: 3, condition: .partlyCloudy, isDaylight: true, sunrise: nil, sunset: nil)
        switch kind {
        case "clear": moment.condition = .clear; moment.temperature = 68; moment.feelsLike = 68; moment.uvIndex = 7
        case "hot": moment.condition = .clear; moment.temperature = 88; moment.feelsLike = 94; moment.dewPoint = 70; moment.uvIndex = 9
        case "cold": moment.condition = .cloudy; moment.temperature = 22; moment.feelsLike = 14; moment.windSpeed = 12
        case "snow": moment.condition = .snow; moment.temperature = 28; moment.feelsLike = 20; moment.precipitationChance = 0.9
        case "rain": moment.condition = .rain; moment.temperature = 44; moment.feelsLike = 39; moment.precipitationChance = 0.8
        case "wind": moment.condition = .windy; moment.windSpeed = 22; moment.feelsLike = 41
        case "night": moment.condition = .clear; moment.isDaylight = false; moment.temperature = 38; moment.feelsLike = 34
        case "fog": moment.condition = .fog; moment.temperature = 47; moment.feelsLike = 45
        default: break
        }
        return moment
    }
}
#endif
