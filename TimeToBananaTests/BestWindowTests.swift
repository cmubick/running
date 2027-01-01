//
//  BestWindowTests.swift
//  TimeToBananaTests
//
//  The best time to run: what costs an hour points, which window wins, and
//  what it says when nothing is good.
//

import Foundation
import Testing
@testable import TimeToBanana

private let boston = TimeZone(identifier: "America/New_York")!
private var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = boston
    return calendar
}

/// A time in Boston on a day in May 2027 (sunrise 5:15, sunset 20:00).
private func at(_ hour: Int, _ minute: Int = 0, day: Int = 10) -> Date {
    calendar.date(from: DateComponents(year: 2027, month: 5, day: day, hour: hour, minute: minute))!
}

/// A dry, calm, 50° day, with changes by hour.
private func forecast(day: Int = 10, _ change: (Int, inout WeatherMoment) -> Void = { _, _ in }) -> [WeatherMoment] {
    (0..<24).map { hour in
        var moment = WeatherMoment(date: at(hour, day: day), temperature: 50, feelsLike: 50, windSpeed: 3, windGust: 3,
                                   precipitationChance: 0, precipitationAmount: 0, humidity: 0.5, dewPoint: 40,
                                   uvIndex: 2, condition: .cloudy, isDaylight: (6..<20).contains(hour),
                                   sunrise: at(5, 15, day: day), sunset: at(20, day: day))
        change(hour, &moment)
        return moment
    }
}

private func pick(_ hours: [WeatherMoment], now: Date = at(0), settings: AppSettings = AppSettings()) -> BestWindow? {
    BestWindow.pick(from: hours, on: now, now: now, settings: settings, calendar: calendar)
}

struct BestWindowTests {
    @Test func picksTheHourNearestTheIdealTemperature() throws {
        let hours = forecast { hour, moment in moment.feelsLike = hour == 14 ? 50 : 75 }
        let best = try #require(pick(hours))
        let window = try #require(best.window)
        #expect(best.outcome == .best(window))
        #expect(window.start == at(14) && window.end == at(15))
        #expect(window.feelsLike == 50)
        // And follows the runner's own ideal.
        var settings = AppSettings()
        settings.idealTemperature = 75
        #expect(pick(hours, settings: settings)?.window?.start == at(5, 30))
    }

    @Test func aPerfectDayPicksTheEarliestDaylight() {
        #expect(pick(forecast())?.window?.start == at(5, 30))
        #expect(pick(forecast())?.window?.score == 100)
    }

    @Test func avoidsRainWindHeatAndSun() {
        let settings = AppSettings()
        func cost(_ change: (inout WeatherMoment) -> Void) -> [RunFactor: Double] {
            var moment = forecast()[12]
            change(&moment)
            return BestWindow.costs(of: moment, settings: settings)
        }
        #expect(cost { _ in }.isEmpty)
        #expect(cost { $0.precipitationChance = 0.4 } == [.rain: 20])
        #expect(cost { $0.windSpeed = 18 } == [.wind: 15])
        #expect(cost { $0.dewPoint = 70 } == [.sticky: 15])
        #expect(cost { $0.uvIndex = 8 } == [.sun: 12])
        #expect(cost { $0.feelsLike = 63 } == [.hot: 20])
        #expect(cost { $0.feelsLike = 37 } == [.cold: 12.5])
    }

    @Test func oneWetHourSpoilsALongWindow() {
        var settings = AppSettings()
        settings.windowMinutes = 180
        // The mornings average warmer, but the afternoon has a downpour in the middle.
        let hours = forecast { hour, moment in
            moment.feelsLike = hour < 12 ? 62 : 50
            if hour == 15 || hour == 18 { moment.precipitationChance = 0.9 }
            if hour == 12 { moment.feelsLike = 62 }
        }
        #expect(pick(hours, settings: settings)?.window?.start == at(5, 30))
    }

    @Test func neverSuggestsAStorm() {
        var settings = AppSettings()
        settings.windowRain = .dontMind
        let some = forecast { hour, moment in
            moment.feelsLike = hour == 10 ? 50 : 70
            if hour == 10 { moment.condition = .thunderstorm }
        }
        let window = pick(some, settings: settings)?.window
        #expect(window != nil)
        #expect(window.map { $0.end <= at(10) || $0.start >= at(11) } == true)
        let all = forecast { _, moment in moment.condition = .thunderstorm }
        #expect(pick(all, settings: settings)?.outcome == .storms)
    }

    @Test func aWetDayIsOnlyLeastBad() throws {
        let hours = forecast { hour, moment in
            moment.condition = .rain
            moment.precipitationChance = hour == 14 ? 0.6 : 0.95
        }
        let best = try #require(pick(hours))
        let window = try #require(best.window)
        #expect(best.outcome == .leastBad(window))
        #expect(window.start == at(14))
        #expect(window.worst == .rain)
        // Someone who likes running in the rain gets a good time.
        var settings = AppSettings()
        settings.windowRain = .dontMind
        let happy = try #require(pick(hours, settings: settings))
        #expect(happy.outcome == .best(try #require(happy.window)))
        // Never in the rain still hears when it's lightest.
        settings.windowRain = .never
        let refused = try #require(pick(hours, settings: settings))
        #expect(refused.outcome == .leastBad(try #require(refused.window)))
        #expect(refused.hours.allSatisfy { !$0.allowed })
    }

    @Test func darkness() {
        // Perfect before dawn, far too hot after.
        let hours = forecast { hour, moment in moment.feelsLike = hour < 5 ? 50 : 85 }
        var settings = AppSettings()
        settings.windowEarliest = 3
        // Prefer not: clearly better weather still wins.
        #expect(pick(hours, settings: settings)?.window?.start == at(3))
        settings.windowDark = .never
        #expect(pick(hours, settings: settings)?.window.map { $0.start >= at(5, 15) } == true)
        // Half of 7:30 to 8:30 PM is after sunset.
        #expect(BestWindow.darkness(from: at(19, 30), to: at(20, 30), in: hours[19]) == 0.5)
    }

    @Test func keepsToTheRunnersHoursAndWhatIsLeftOfToday() throws {
        let hours = forecast { hour, moment in moment.feelsLike = Double(50 + hour) }
        var settings = AppSettings()
        settings.windowEarliest = 9
        settings.windowLatest = 12
        #expect(pick(hours, settings: settings)?.window?.start == at(9))
        let later = try #require(pick(hours, now: at(10, 10), settings: settings))
        #expect(later.window?.start == at(10, 30))
        #expect(later.hours.map(\.start) == [at(10), at(11)])
    }

    @Test func showsTomorrowOnceTodayIsUsedUp() {
        let hours = forecast() + forecast(day: 11)
        #expect(pick(hours, now: at(20, 30))?.window?.start == at(5, 30, day: 11))
        // Hours are left, but all dark, and the runner won't run in the dark.
        var settings = AppSettings()
        settings.windowLatest = 24
        settings.windowDark = .never
        #expect(pick(hours, now: at(20, 30), settings: settings)?.window?.start == at(5, 30, day: 11))
        // Without tomorrow's forecast, it says so.
        #expect(pick(forecast(), now: at(20, 30), settings: settings)?.outcome == .nothingFits)
        #expect(pick(forecast(), now: at(20, 30)) == nil)
    }

    @Test func settingsKeepTheRunInsideTheHours() {
        var settings = AppSettings()
        settings.windowEarliest = 22
        settings.windowLatest = 23
        settings.stepWindowLength(1)
        #expect(settings.windowMinutes == 75)
        #expect(settings.windowEarliest == 22 && settings.windowLatest == 24)
        settings.stepWindowEarliest(1)
        #expect(settings.windowEarliest == 22)
        settings.stepWindowLatest(-1)
        #expect(settings.windowLatest == 24)
        settings.windowMinutes = 180
        settings.stepWindowLength(1)
        #expect(settings.windowMinutes == 180)
        #expect(settings.windowLatest - settings.windowEarliest == 3)
    }

    @Test func words() {
        #expect(Format.span(at(10), at(11), calendar: calendar) == "10 TO 11 AM")
        #expect(Format.span(at(11, 30), at(12, 30), calendar: calendar) == "11:30 AM TO 12:30 PM")
        #expect(Format.length(minutes: 90) == "1 HR 30 MIN")
        #expect(Format.length(minutes: 30) == "30 MIN")
        #expect(Format.hour(0) == "MIDNIGHT" && Format.hour(24) == "MIDNIGHT")
        #expect(Format.hour(12) == "12 PM" && Format.hour(21) == "9 PM")
    }
}

struct PlaceTimeZoneTests {
    @Test func keepsTheTimeOnTheClock() {
        let portland = TimeZone(identifier: "America/Los_Angeles")!
        let there = at(7)
        #expect(ClockTime.moved(there, from: boston, to: portland) == there.addingTimeInterval(3 * 3600))
        #expect(ClockTime.moved(there, from: boston, to: boston) == there)
    }

    @Test func placesSavedWithoutATimeZoneStillLoad() throws {
        let json = #"{"name": "BOSTON, MA", "latitude": 42.36, "longitude": -71.06}"#.data(using: .utf8)!
        var place = try JSONDecoder().decode(Place.self, from: json)
        #expect(place.timeZoneID == nil && place.timeZone == .current)
        var saved = SavedPlaces()
        saved.toggleFavorite(place)
        place.timeZoneID = "America/New_York"
        saved.used(place)
        #expect(saved.favorites == [place])
        #expect(place.timeZone == boston)
    }
}
