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

    func weather(at place: Place, on date: Date) async throws -> WeatherMoment {
        let location = CLLocation(latitude: place.latitude, longitude: place.longitude)
        let calendar = Calendar.current
        let hourStart = calendar.dateInterval(of: .hour, for: date)?.start ?? date
        let dayStart = calendar.startOfDay(for: date)
        let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart
        do {
            let (hours, days) = try await WeatherService.shared.weather(
                for: location,
                including: .hourly(startDate: hourStart, endDate: hourStart.addingTimeInterval(3600)),
                .daily(startDate: dayStart, endDate: dayEnd))
            guard let hour = hours.first else { throw WeatherProblem.unavailable("no hourly forecast") }
            let day = days.first
            return WeatherMoment(
                date: date,
                temperature: hour.temperature.converted(to: .fahrenheit).value,
                feelsLike: hour.apparentTemperature.converted(to: .fahrenheit).value,
                windSpeed: hour.wind.speed.converted(to: .milesPerHour).value,
                windGust: hour.wind.gust?.converted(to: .milesPerHour).value ?? hour.wind.speed.converted(to: .milesPerHour).value,
                precipitationChance: hour.precipitationChance,
                precipitationAmount: hour.precipitationAmount.converted(to: .inches).value,
                humidity: hour.humidity,
                dewPoint: hour.dewPoint.converted(to: .fahrenheit).value,
                uvIndex: hour.uvIndex.value,
                condition: Self.condition(hour.condition, windMph: hour.wind.speed.converted(to: .milesPerHour).value),
                isDaylight: hour.isDaylight,
                sunrise: day?.sun.sunrise,
                sunset: day?.sun.sunset,
                kind: .hourly)
        } catch let problem as WeatherProblem {
            throw problem
        } catch {
            throw WeatherProblem.unavailable(error.localizedDescription)
        }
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
/// hot, cold, snow, wind, night, fog).
struct FakeWeatherSource: HourlyWeatherSource {
    let kind: String
    let rangeDays = Tuning.hourlyDays

    func weather(at place: Place, on date: Date) async throws -> WeatherMoment {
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
