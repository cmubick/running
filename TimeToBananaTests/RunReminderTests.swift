//
//  RunReminderTests.swift
//  TimeToBananaTests
//
//  The reminder before the best time to run: when it goes off and what it says.
//

import Foundation
import Testing
@testable import TimeToBanana

struct RunReminderTests {
    private let boston = TimeZone(identifier: "America/New_York")!

    /// 10 to 11 AM in Boston.
    private var reminder: RunReminder {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = boston
        let start = calendar.date(from: DateComponents(year: 2027, month: 5, day: 10, hour: 10))!
        return RunReminder(window: RunWindow(start: start, end: start.addingTimeInterval(3600), score: 90, feelsLike: 50,
                                             rainChance: 0, windSpeed: 3), timeZone: boston)
    }

    @Test func goesOffFifteenMinutesBefore() {
        #expect(reminder.start.timeIntervalSince(reminder.fires) == 15 * 60)
        #expect(reminder.isPending(now: reminder.fires.addingTimeInterval(-1)))
        #expect(!reminder.isPending(now: reminder.fires))
    }

    @Test func saysTheTimeOnThePlacesClock() {
        #expect(reminder.message == "Your best time to run is 10 to 11 AM.")
    }

    @Test func savesAndClears() throws {
        let defaults = try #require(UserDefaults(suiteName: "reminder-test-\(UUID())"))
        #expect(RunReminder.load(from: defaults) == nil)
        RunReminder.save(reminder, to: defaults)
        #expect(RunReminder.load(from: defaults) == reminder)
        RunReminder.save(nil, to: defaults)
        #expect(RunReminder.load(from: defaults) == nil)
    }
}
