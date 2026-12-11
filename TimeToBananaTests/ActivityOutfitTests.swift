//
//  ActivityOutfitTests.swift
//  TimeToBananaTests
//
//  What to wear for walks, hikes and rides (requirements 11.7).
//

import Foundation
import Testing
@testable import TimeToBanana

private func weather(feelsLike: Double, rain: Double = 0, condition: WeatherCondition = .cloudy, uv: Int = 2,
                     daylight: Bool = true) -> WeatherMoment {
    WeatherMoment(date: Date(), temperature: feelsLike, feelsLike: feelsLike, windSpeed: 3, windGust: 3,
                  precipitationChance: rain, precipitationAmount: 0, humidity: 0.5, dewPoint: 40,
                  uvIndex: uv, condition: condition, isDaylight: daylight, sunrise: nil, sunset: nil)
}

struct ActivityOutfitTests {
    private func advice(_ feelsLike: Double, _ activity: Activity, hike: HikeEffort = .medium,
                        settings: AppSettings = AppSettings(), condition: WeatherCondition = .cloudy,
                        rain: Double = 0, uv: Int = 2) -> OutfitAdvice {
        OutfitPicker.advice(for: weather(feelsLike: feelsLike, rain: rain, condition: condition, uv: uv),
                            settings: settings, activity: activity, hikeEffort: hike)
    }

    @Test func aWalkDressesWarmerThanARun() {
        // 55 feels like: shorts and a T for a run, long sleeves and long bottoms for a walk.
        let run = advice(55, .run).outfit, walk = advice(55, .walk).outfit
        #expect(run.top == .shortSleeve && run.bottoms == .shorts)
        #expect(walk.top == .longSleeve)
        #expect(advice(55, .walk).runTemperature == 45)
    }

    @Test func harderHikesMoveTowardARun() {
        let easy = advice(50, .hike, hike: .easy).runTemperature
        let medium = advice(50, .hike, hike: .medium).runTemperature
        let hard = advice(50, .hike, hike: .hard).runTemperature
        #expect(easy == advice(50, .walk).runTemperature)
        #expect(easy < medium && medium < hard && hard == advice(50, .run).runTemperature)
    }

    @Test func hikesBringTheirGear() {
        let dry = advice(60, .hike).outfit
        #expect(dry.extras.contains(.trailShoes) && dry.extras.contains(.pack) && dry.extras.contains(.spareLayer))
        #expect(!dry.extras.contains(.water))
        let wet = advice(60, .hike, condition: .rain, rain: 0.9).outfit
        #expect(wet.extras.contains(.hikingBoots) && !wet.extras.contains(.trailShoes))
        // A sun hat in the sun.
        #expect(advice(75, .hike, condition: .clear, uv: 8).outfit.head == .sunHat)
        #expect(advice(75, .hike).outfit.head != .sunHat)
    }

    @Test func theHelmetIsAlwaysOn() {
        for feelsLike in [-5.0, 30, 55, 90] {
            let ride = advice(feelsLike, .bike)
            #expect(ride.outfit.head == .helmet)
            #expect(ride.reasons[.head(.helmet)] == .helmet)
        }
        // And it can't be swapped away.
        #expect(OutfitPicker.swap(.head(.helmet), step: 1) == nil)
        #expect(OutfitPicker.swap(.head(.cap), step: 1) == .head(.headband))
    }

    @Test func ridesDressLikeAWalkALittleWarmer() {
        #expect(advice(50, .bike).runTemperature < advice(50, .walk).runTemperature)
    }

    @Test func everydayClothesUntilTheRiderHasGear() {
        let ride = advice(70, .bike)
        #expect(OutfitLineItem.top(ride.outfit.top).name(for: .bike) == "T-SHIRT")
        #expect(OutfitLineItem.bottoms(.shorts).name(for: .bike) == "SHORTS")
        let gear: [CyclingGear] = [.jersey, .bibShorts, .legWarmers, .fullFingerGloves]
        #expect(OutfitLineItem.top(.shortSleeve).name(for: .bike, gear: gear) == "CYCLING JERSEY")
        #expect(OutfitLineItem.bottoms(.shorts).name(for: .bike, gear: gear) == "BIB SHORTS")
        #expect(OutfitLineItem.bottoms(.tights).name(for: .bike, gear: gear) == "BIB SHORTS + LEG WARMERS")
        #expect(OutfitLineItem.hands(.lightGloves).name(for: .bike, gear: gear) == "FULL-FINGER GLOVES")
        #expect(OutfitLineItem.head(.cap).name(for: .walk) == "CAP")
    }

    @Test func cyclingGearAddsCapAndCovers() {
        var settings = AppSettings()
        settings.cyclingGear = [.helmetCap, .shoeCovers]
        let cold = advice(30, .bike, settings: settings).outfit
        #expect(cold.extras.contains(.helmetCap) && cold.extras.contains(.shoeCovers))
        let without = advice(30, .bike).outfit
        #expect(!without.extras.contains(.helmetCap) && !without.extras.contains(.shoeCovers))
    }

    @Test func gearSettingsSaveAndLoad() throws {
        var settings = AppSettings()
        settings.cyclingGear = [.jersey, .shoeCovers]
        let loaded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(loaded.cyclingGear == [.jersey, .shoeCovers])
        #expect(loaded.importWalks && loaded.importHikes && loaded.importRides)
        let old = try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))
        #expect(old.cyclingGear.isEmpty)
    }
}
