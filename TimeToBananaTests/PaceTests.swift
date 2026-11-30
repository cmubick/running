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

struct RiegelTests {
    /// The requirements' example: a 22:00 5K with k = 1.06.
    @Test func the22Minute5K() {
        let speed = 5000 / 1320.0
        let rows = PaceMath.estimates(input: .fiveK, speed: speed, dynamic: true, k: 1.06, unit: .miles)
        func time(_ kind: PaceInput) -> String { PaceMath.text(rows.first { $0.kind == kind }!) }
        #expect(time(.tenK) == "45:52")
        #expect(time(.half) == "1:41:12")
        #expect(time(.marathon) == "3:31:00")
        // Each estimate carries its pace: the marathon at about 8:03 a mile.
        let marathon = rows.first { $0.kind == .marathon }!
        #expect(PaceMath.time(marathon.pace!) == "8:03")
        #expect(!rows.contains { $0.kind == .fiveK })
    }

    @Test func evenPaceByDefault() {
        let speed = 5000 / 1320.0
        let rows = PaceMath.estimates(input: .fiveK, speed: speed, dynamic: false, k: 1.06, unit: .miles)
        #expect(PaceMath.text(rows.first { $0.kind == .tenK }!) == "44:00")
    }

    @Test func pacesAreNeverRaceResults() {
        // A pace input holds that pace everywhere, even with dynamic pacing on.
        let speed = Units.metersPerMile / 480
        let rows = PaceMath.estimates(input: .pacePerMile, speed: speed, dynamic: true, k: 1.06, unit: .miles)
        let marathon = rows.first { $0.kind == .marathon }!
        #expect(PaceMath.time(marathon.pace!) == "8:00")
        #expect(rows.count == PaceInput.races.count)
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
