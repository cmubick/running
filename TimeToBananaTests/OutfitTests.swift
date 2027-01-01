//
//  OutfitTests.swift
//  TimeToBananaTests
//
//  The outfit table, row by row, and the weather and preferences on top of it.
//

import Foundation
import Testing
@testable import TimeToBanana

/// Dry, calm, cloudy daytime weather at a given feels-like temperature.
private func weather(feelsLike: Double, wind: Double = 3, rain: Double = 0, condition: WeatherCondition = .cloudy,
                     uv: Int = 2, daylight: Bool = true, dewPoint: Double = 40) -> WeatherMoment {
    WeatherMoment(date: Date(), temperature: feelsLike, feelsLike: feelsLike, windSpeed: wind, windGust: wind,
                  precipitationChance: rain, precipitationAmount: 0, humidity: 0.5, dewPoint: dewPoint,
                  uvIndex: uv, condition: condition, isDaylight: daylight, sunrise: nil, sunset: nil)
}

private func pick(_ feelsLike: Double, settings: AppSettings = AppSettings(), runType: RunType = .easy) -> Outfit {
    OutfitPicker.advice(for: weather(feelsLike: feelsLike), settings: settings, runType: runType).outfit
}

struct OutfitTableTests {
    @Test func theRequirementsExample() {
        // "feels like 38 °F, runs neutral, easy run: long sleeve, tights, light gloves, headband"
        let outfit = pick(38)
        #expect(outfit.top == .longSleeve)
        #expect(outfit.bottoms == .tights)
        #expect(outfit.hands == .lightGloves)
        #expect(outfit.head == .headband)
        #expect(outfit.jacket == .none)
    }

    @Test func seventyAndUp() {
        let warm = pick(74)
        #expect(warm.top == .shortSleeve && warm.bottoms == .shorts && warm.jacket == .none && warm.hands == .none)
        #expect(warm.head == .cap)
        #expect(pick(85).top == .singlet)
        var visor = AppSettings()
        visor.defaultHat = .visor
        #expect(pick(74, settings: visor).head == .visor)
    }

    @Test func fiftyToSixtyNine() {
        for t in [50.0, 59, 60, 69] {
            let outfit = pick(t)
            #expect(outfit.top == .shortSleeve && outfit.bottoms == .shorts && outfit.head == .cap, "\(t)")
        }
        var bare = AppSettings()
        bare.defaultHat = .none
        #expect(pick(55, settings: bare).head == .none)
    }

    @Test func fortyFiveToFortyNine() {
        let outfit = pick(47)
        #expect(outfit.top == .longSleeve && outfit.bottoms == .shorts && outfit.hands == .none)
    }

    @Test func thirtyFiveToFortyFour() {
        let outfit = pick(40)
        #expect(outfit.top == .longSleeve && outfit.bottoms == .tights && outfit.hands == .lightGloves)
        #expect(outfit.head == .headband)
    }

    @Test func twentyFiveToThirtyFour() {
        let outfit = pick(30)
        #expect(outfit.jacket == .light && outfit.hands == .lightGloves && outfit.head == .beanie)
        #expect(outfit.top == .longSleeve)
    }

    @Test func fifteenToTwentyFour() {
        let outfit = pick(20)
        #expect(outfit.top == .longSleeveBase && outfit.jacket == .light && outfit.hands == .mittens)
        #expect(outfit.head == .beanie && outfit.neck == .gaiter)
    }

    @Test func zeroToFourteen() {
        let outfit = pick(5)
        #expect(outfit.bottoms == .tightsWindPants && outfit.jacket == .insulated && outfit.socks == .wool)
        #expect(!outfit.extras.contains(.treadmill))
    }

    @Test func belowZero() {
        let outfit = pick(-8)
        #expect(outfit.extras.contains(.treadmill))
        #expect(outfit.jacket == .insulated)
    }
}

struct OutfitAdjustmentTests {
    @Test func runningHotOrColdShiftsTheTable() {
        var hot = AppSettings()
        hot.runsWarmth = .veryHot
        // 38 + 10 = 48: shorts weather.
        #expect(pick(38, settings: hot).bottoms == .shorts)
        var cold = AppSettings()
        cold.runsWarmth = .cold
        // 30 - 5 = 25: still the light jacket row.
        #expect(pick(30, settings: cold).jacket == .light)
        #expect(OutfitPicker.runTemperature(feelsLike: 30, warmth: .veryCold, runType: .easy) == 20)
    }

    @Test func racesRunWarmer() {
        #expect(OutfitPicker.runTemperature(feelsLike: 40, warmth: .neutral, runType: .race) == 45)
        #expect(OutfitPicker.runTemperature(feelsLike: 40, warmth: .neutral, runType: .long) == 40)
        #expect(pick(42, runType: .workout).bottoms == .shorts)
    }

    @Test func shortsInTheSnow() {
        var settings = AppSettings()
        settings.shortsDownTo = 20
        #expect(pick(25, settings: settings).bottoms == .shorts)
        settings.shortsDownTo = 55
        #expect(pick(50, settings: settings).bottoms == .tights)
    }

    @Test func pantsPeople() {
        var settings = AppSettings()
        settings.longBottoms = .pants
        #expect(pick(38, settings: settings).bottoms == .pants)
    }

    @Test func glovesFromTheRunnersLine() {
        var settings = AppSettings()
        settings.glovesFrom = 50
        #expect(pick(48, settings: settings).hands == .lightGloves)
        settings.glovesFrom = 30
        #expect(pick(38, settings: settings).hands == .none)
        // Mittens weather stays mittens.
        #expect(pick(20, settings: settings).hands == .mittens)
    }
}

struct OutfitWeatherTests {
    private let settings = AppSettings()

    @Test func rainSwapsTheLightJacket() {
        let advice = OutfitPicker.advice(for: weather(feelsLike: 30, rain: 0.7), settings: settings)
        #expect(advice.outfit.jacket == .rain)
        #expect(advice.reasons[.jacket(.rain)] == .rain(chance: 0.7))
        #expect(advice.dogGear == .raincoat)
    }

    @Test func warmRainIsAnOptionalJacket() {
        let advice = OutfitPicker.advice(for: weather(feelsLike: 62, condition: .rain), settings: settings)
        #expect(advice.outfit.jacket == .none)
        #expect(advice.outfit.extras.contains(.rainJacketOptional))
        #expect(advice.outfit.head == .cap)
    }

    @Test func rainSwapsAVisorForACap() {
        var visor = AppSettings()
        visor.defaultHat = .visor
        let outfit = OutfitPicker.advice(for: weather(feelsLike: 75, rain: 0.6), settings: visor).outfit
        #expect(outfit.head == .cap)
    }

    @Test func coolRainWithNoJacketGetsARainJacket() {
        let outfit = OutfitPicker.advice(for: weather(feelsLike: 47, rain: 0.8), settings: settings).outfit
        #expect(outfit.jacket == .rain)
    }

    @Test func windCallsForAJacketBelowFiftyFive() {
        let windy = OutfitPicker.advice(for: weather(feelsLike: 48, wind: 18), settings: settings)
        #expect(windy.outfit.jacket == .light)
        #expect(windy.reasons[.jacket(.light)] == .wind(mph: 18))
        #expect(OutfitPicker.advice(for: weather(feelsLike: 60, wind: 18), settings: settings).outfit.jacket == .none)
        #expect(OutfitPicker.advice(for: weather(feelsLike: 48, wind: 10), settings: settings).outfit.jacket == .none)
    }

    @Test func sunAndUV() {
        let strong = OutfitPicker.advice(for: weather(feelsLike: 75, uv: 8), settings: settings).outfit
        #expect(strong.extras.contains(.sunscreen) && strong.extras.contains(.sunglasses))
        let clear = OutfitPicker.advice(for: weather(feelsLike: 60, condition: .clear, uv: 3), settings: settings).outfit
        #expect(clear.extras == [.sunglasses])
        let cloudy = OutfitPicker.advice(for: weather(feelsLike: 60, uv: 3), settings: settings).outfit
        #expect(cloudy.extras.isEmpty)
    }

    @Test func darkAddsTheReflectiveVest() {
        let outfit = OutfitPicker.advice(for: weather(feelsLike: 40, condition: .clear, daylight: false),
                                         settings: settings).outfit
        #expect(outfit.extras.contains(.reflective))
        #expect(!outfit.extras.contains(.sunglasses))
    }

    @Test func hotAndSticky() {
        let advice = OutfitPicker.advice(for: weather(feelsLike: 88, dewPoint: 70), settings: settings)
        #expect(advice.outfit.extras.contains(.water))
        #expect(advice.mood == .hot)
        let dry = OutfitPicker.advice(for: weather(feelsLike: 88, dewPoint: 45), settings: settings)
        #expect(!dry.outfit.extras.contains(.water))
    }

    @Test func everyLineHasAReason() {
        for t in stride(from: -15.0, through: 95, by: 5) {
            let advice = OutfitPicker.advice(for: weather(feelsLike: t, wind: 16, rain: 0.6, uv: 7), settings: settings)
            for line in advice.lines { #expect(advice.reasons[line] != nil, "\(t) \(line)") }
        }
    }

    @Test func dogsGetCoatsInTheCold() {
        #expect(OutfitPicker.advice(for: weather(feelsLike: 20), settings: settings).dogGear == .coat)
        #expect(OutfitPicker.advice(for: weather(feelsLike: 50), settings: settings).dogGear == .none)
    }

    @Test func swapping() {
        #expect(OutfitPicker.swap(.top(.longSleeve), step: 1) == .top(.longSleeveBase))
        #expect(OutfitPicker.swap(.top(.longSleeveBase), step: 1) == nil)
        #expect(OutfitPicker.swap(.hands(.none), step: 1) == .hands(.lightGloves))
        #expect(OutfitPicker.swap(.hands(.none), step: -1) == nil)
        #expect(OutfitPicker.swap(.extra(.sunscreen), step: 1) == nil)
        #expect(Outfit().replacing(.jacket(.vest)).jacket == .vest)
    }
}

// MARK: - Forecast routing

private struct FakeHourly: HourlyWeatherSource {
    let rangeDays = 10
    func hours(at place: Place, from start: Date, to end: Date, calendar: Calendar) async throws -> [WeatherMoment] {
        stride(from: start, to: end, by: 3600).map { date in
            var moment = TimeToBanana_weather(55)
            moment.date = date
            return moment
        }
    }
}

private struct FakeLongRange: LongRangeWeatherSource {
    let rangeDays = 45
    func daily(at place: Place, on date: Date) async throws -> DailyWeather {
        DailyWeather(date: date, low: 40, high: 60, precipitationChance: 0.2, windSpeed: 5, humidity: 0.5,
                     dewPoint: 40, uvIndex: 4, condition: .partlyCloudy, sunrise: nil, sunset: nil)
    }
}

private struct FakeTypical: TypicalWeatherSource {
    func typical(at place: Place, on date: Date) async throws -> DailyWeather {
        DailyWeather(date: date, low: 30, high: 50, precipitationChance: 0.3, windSpeed: 5, humidity: 0.5,
                     dewPoint: 30, uvIndex: 3, condition: .cloudy, sunrise: nil, sunset: nil)
    }
}

private func TimeToBanana_weather(_ t: Double) -> WeatherMoment { weather(feelsLike: t) }

struct ForecastRouterTests {
    private let place = Place(name: "BOSTON", latitude: 42.36, longitude: -71.06)
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }

    private func date(daysOut: Int, hour: Int, from now: Date) -> Date {
        let day = calendar.date(byAdding: .day, value: daysOut, to: calendar.startOfDay(for: now))!
        return calendar.date(byAdding: .hour, value: hour, to: day)!
    }

    @Test func picksTheSourceByDaysOut() async throws {
        let now = Date()
        let router = ForecastRouter(hourly: FakeHourly(), longRange: FakeLongRange(), typical: FakeTypical(),
                                    calendar: calendar)
        let soon = try await router.weather(at: place, on: date(daysOut: 3, hour: 7, from: now), now: now)
        #expect(soon.kind == .hourly)
        let later = try await router.weather(at: place, on: date(daysOut: 20, hour: 7, from: now), now: now)
        #expect(later.kind == .longRange)
        let far = try await router.weather(at: place, on: date(daysOut: 90, hour: 7, from: now), now: now)
        #expect(far.kind == .typical)
    }

    @Test func todayComesWithTomorrow() async throws {
        let now = Date()
        let router = ForecastRouter(hourly: FakeHourly(), calendar: calendar)
        let today = try await router.forecast(at: place, on: now, now: now)
        #expect(today.moment.date == now)
        #expect((47...49).contains(today.hours.count))
        let later = date(daysOut: 3, hour: 7, from: now)
        let other = try await router.forecast(at: place, on: later, now: now)
        #expect(other.moment.date == later)
        #expect((23...25).contains(other.hours.count))
    }

    @Test func withoutLongRangeSourcesFarDatesSaySo() async {
        let now = Date()
        let router = ForecastRouter(hourly: FakeHourly(), longRange: nil, typical: nil, calendar: calendar)
        await #expect(throws: WeatherProblem.tooFarOut(daysOut: 30)) {
            try await router.weather(at: place, on: date(daysOut: 30, hour: 7, from: now), now: now)
        }
    }

    @Test func withOnlyTypicalWeatherItCoversEverythingPastTenDays() async throws {
        let now = Date()
        let router = ForecastRouter(hourly: FakeHourly(), longRange: nil, typical: FakeTypical(), calendar: calendar)
        let moment = try await router.weather(at: place, on: date(daysOut: 20, hour: 7, from: now), now: now)
        #expect(moment.kind == .typical)
    }

    @Test func estimatesTheHourFromLowAndHigh() {
        #expect(ForecastRouter.estimatedTemperature(low: 40, high: 60, hour: 6) == 40)
        #expect(ForecastRouter.estimatedTemperature(low: 40, high: 60, hour: 15) == 60)
        let morning = ForecastRouter.estimatedTemperature(low: 40, high: 60, hour: 9)
        #expect(morning > 40 && morning < 50)
        let evening = ForecastRouter.estimatedTemperature(low: 40, high: 60, hour: 21)
        #expect(evening > 40 && evening < 60)
        let night = ForecastRouter.estimatedTemperature(low: 40, high: 60, hour: 3)
        #expect(night < evening)
    }

    @Test func feelsLike() {
        // Wind chill: 30 °F in a 15 mph wind feels like about 19 °F.
        #expect(abs(FeelsLike.apparent(temperature: 30, windSpeed: 15, humidity: 0.5) - 19.0) < 1)
        // Heat index: 90 °F at 60% humidity feels like about 100 °F.
        #expect(abs(FeelsLike.apparent(temperature: 90, windSpeed: 5, humidity: 0.6) - 100) < 2)
        #expect(FeelsLike.apparent(temperature: 65, windSpeed: 10, humidity: 0.5) == 65)
    }
}

struct SavedPlacesTests {
    private func place(_ name: String) -> Place { Place(name: name, latitude: 0, longitude: 0) }

    @Test func keepsTheLastFive() {
        var saved = SavedPlaces()
        for name in ["A", "B", "C", "D", "E", "F"] { saved.used(place(name)) }
        #expect(saved.recent.map(\.name) == ["F", "E", "D", "C", "B"])
        saved.used(place("C"))
        #expect(saved.recent.map(\.name) == ["C", "F", "E", "D", "B"])
    }

    @Test func favoritesComeFirst() {
        var saved = SavedPlaces()
        saved.used(place("A"))
        saved.used(place("B"))
        saved.toggleFavorite(place("A"))
        #expect(saved.quickPicks.map(\.name) == ["A", "B"])
        saved.toggleFavorite(place("A"))
        #expect(saved.favorites.isEmpty)
    }
}
