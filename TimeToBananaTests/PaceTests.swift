//
//  PaceTests.swift
//  TimeToBananaTests
//
//  The pace calculator against known values.
//

import Foundation
import Testing
@testable import TimeToBanana

struct PaceInputTests {
    @Test func digitsReadAsTimes() {
        #expect(PaceMath.seconds(fromDigits: "2215") == 1335.0, "\(String(describing: PaceMath.seconds(fromDigits: "2215")))")
        #expect(PaceMath.seconds(fromDigits: "12215") == 4935.0)
        #expect(PaceMath.seconds(fromDigits: "45") == 45)
        #expect(PaceMath.seconds(fromDigits: "7500") == 4500.0)
        #expect(PaceMath.seconds(fromDigits: "875") == nil)      // 8:75
        #expect(PaceMath.seconds(fromDigits: "17500") == nil)    // 1:75:00
    }

    @Test func digitsShowWithColons() {
        #expect(PaceMath.display(digits: "2215", alwaysHours: false) == "22:15")
        #expect(PaceMath.display(digits: "815", alwaysHours: false) == "8:15")
        #expect(PaceMath.display(digits: "12215", alwaysHours: false) == "1:22:15")
        #expect(PaceMath.display(digits: "", alwaysHours: false) == "0:00")
        #expect(PaceMath.display(digits: "", alwaysHours: true) == "0:00:00")
        #expect(PaceMath.display(digits: "33000", alwaysHours: true) == "3:30:00")
        #expect(PaceMath.display(digits: "5", alwaysHours: false) == "0:05")
    }

    @Test func nonsenseIsHmm() {
        #expect(PaceMath.speed(input: .fiveK, text: "400") == .hmm)        // a 4-minute 5K
        #expect(PaceMath.speed(input: .mile, text: "30000") == .hmm)       // a 3-hour mile
        #expect(PaceMath.speed(input: .mph, text: "70") == .hmm)
        #expect(PaceMath.speed(input: .pacePerMile, text: "") == .empty)
        #expect(PaceMath.speed(input: .mph, text: "abc") == .hmm)
    }

    @Test func speedsAndPacesAgree() throws {
        guard case .ok(let speed) = PaceMath.speed(input: .pacePerMile, text: "800") else {
            Issue.record("8:00 a mile should be fine")
            return
        }
        #expect(abs(PaceMath.value(of: .mph, speed: speed) - 7.5) < 0.0001)
        #expect(PaceMath.text(PaceRow(kind: .pacePerKm, value: PaceMath.value(of: .pacePerKm, speed: speed))) == "4:58/KM")
        guard case .ok(let kmh) = PaceMath.speed(input: .kmh, text: "12") else {
            Issue.record("12 km/h should be fine")
            return
        }
        #expect(PaceMath.text(PaceRow(kind: .pacePerKm, value: PaceMath.value(of: .pacePerKm, speed: kmh))) == "5:00/KM")
    }

    @Test func conversionsCoverEveryKind() {
        let rows = PaceMath.conversions(speed: 5000 / 1320.0)
        #expect(rows.count == PaceInput.allCases.count)
        let marathon = rows.first { $0.kind == .marathon }!
        // Holding 22:00 5K pace for a marathon: 3:05:39.
        #expect(PaceMath.text(marathon) == "3:05:39")
    }
}

struct UltraTests {
    @Test func distancesRunShortestToLongest() {
        let meters = PaceInput.races.compactMap(\.raceMeters)
        #expect(meters == meters.sorted())
        #expect(PaceInput.races.filter(\.isUltra) == [.fiftyK, .fiftyMiles, .hundredK, .hundredMiles, .twoHundredMiles])
        #expect(!PaceInput.marathon.isUltra)
    }

    @Test func evenPaceFinishTimes() {
        let rows = PaceMath.conversions(speed: Units.metersPerMile / 600) // 10:00 a mile
        func time(_ kind: PaceInput) -> String { PaceMath.text(rows.first { $0.kind == kind }!) }
        #expect(time(.fiftyK) == "5:10:41")
        #expect(time(.fiftyMiles) == "8:20:00")
        #expect(time(.hundredK) == "10:21:22")
        #expect(time(.hundredMiles) == "16:40:00")
        #expect(time(.twoHundredMiles) == "33:20:00")
    }

    @Test func aTimeOverAHundredHoursReads() {
        #expect(PaceMath.display(digits: "1003000", alwaysHours: true) == "100:30:00")
        #expect(PaceMath.seconds(fromDigits: "1003000") == 361800)
        guard case .ok(let speed) = PaceMath.speed(input: .twoHundredMiles, text: "1003000") else {
            Issue.record("200 miles in 100:30:00 should be fine")
            return
        }
        #expect(abs(PaceMath.value(of: .twoHundredMiles, speed: speed) - 361800) < 0.001)
    }

    @Test func aTwentyFourHourHundredIsFineAndATwoHourOneIsNot() {
        #expect(PaceMath.speed(input: .hundredMiles, text: "240000") == .ok(speed: Units.metersPerMile * 100 / 86400))
        #expect(PaceMath.speed(input: .hundredMiles, text: "20000") == .hmm)
    }

    @Test func ultrasAreEstimatedSlowerThanTheMarathon() {
        let rows = PaceMath.estimates(input: .marathon, speed: 42195 / 14400, k: 1.06, unit: .miles)
        let paces = rows.filter { $0.kind.isUltra }.compactMap(\.pace)
        #expect(paces.count == 5)
        #expect(paces == paces.sorted())
        #expect(paces[0] > 14400 / (42195 / Units.metersPerMile))
    }
}

struct RiegelTests {
    /// The requirements' example: a 22:00 5K with k = 1.06.
    @Test func the22Minute5K() {
        let speed = 5000 / 1320.0
        let rows = PaceMath.estimates(input: .fiveK, speed: speed, k: 1.06, unit: .miles)
        func time(_ kind: PaceInput) -> String { PaceMath.text(rows.first { $0.kind == kind }!) }
        #expect(time(.tenK) == "45:52")
        #expect(time(.half) == "1:41:12")
        #expect(time(.marathon) == "3:31:00")
        // Each estimate carries its pace: the marathon at about 8:03 a mile.
        let marathon = rows.first { $0.kind == .marathon }!
        #expect(PaceMath.time(marathon.pace!) == "8:03")
        #expect(!rows.contains { $0.kind == .fiveK })
    }

    @Test func kOfOneHoldsTheSamePace() {
        let speed = 5000 / 1320.0
        let rows = PaceMath.estimates(input: .fiveK, speed: speed, k: 1.0, unit: .miles)
        #expect(PaceMath.text(rows.first { $0.kind == .tenK }!) == "44:00")
    }

    @Test func aPaceIsTreatedAsA5KRace() {
        // 8:00 a mile as a 5K pace: the 5K is the anchor, so it isn't listed, and longer races are slower.
        let speed = Units.metersPerMile / 480
        let rows = PaceMath.estimates(input: .pacePerMile, speed: speed, k: 1.06, unit: .miles)
        #expect(!rows.contains { $0.kind == .fiveK })
        let marathon = rows.first { $0.kind == .marathon }!
        #expect(marathon.pace! > 480)
        let mile = rows.first { $0.kind == .mile }!
        #expect(mile.pace! < 480)
    }

    /// Chris's pace chart: from an 8:00 mile, about 27:00 for 5K, 55:50 for 10K,
    /// 2:05:00 for the half and 4:15:00 for the marathon. The default k lands within 3%.
    @Test func matchesThePaceChart() {
        let speed = Units.metersPerMile / 480
        let rows = PaceMath.estimates(input: .mile, speed: speed, k: 1.06, unit: .miles)
        let chart: [PaceInput: Double] = [.fiveK: 27 * 60, .tenK: 55 * 60 + 50, .half: 125 * 60, .marathon: 255 * 60]
        for (race, expected) in chart {
            let predicted = rows.first { $0.kind == race }!.value
            #expect(abs(predicted - expected) / expected < 0.03, "\(race): \(PaceMath.time(predicted))")
        }
    }

    @Test func kOfOneIsEvenPace() {
        #expect(abs(PaceMath.riegel(time: 1320, from: 5000, to: 10000, k: 1) - 2640) < 0.001)
    }

    @Test func fatigueFromExperienceUnlessSet() {
        var settings = AppSettings()
        #expect(PaceMath.fatigue(settings: settings) == 1.06)
        settings.experience = .new
        #expect(PaceMath.fatigue(settings: settings) == 1.08)
        settings.experience = .seasoned
        #expect(PaceMath.fatigue(settings: settings) == 1.05)
        settings.customFatigue = 1.12
        #expect(PaceMath.fatigue(settings: settings) == 1.12)
    }
}
