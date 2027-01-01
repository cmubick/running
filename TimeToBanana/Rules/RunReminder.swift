//
//  RunReminder.swift
//  TimeToBanana
//
//  One alert, a little before the best time to run, to go and get ready
//  (requirements 3.8). Saved in UserDefaults; never rename a field.
//

import Foundation

nonisolated struct RunReminder: Codable, Equatable, Sendable {
    /// When the run starts and ends.
    var start: Date
    var end: Date
    /// The clock the times are shown on: the place's, not the phone's.
    var timeZoneID: String

    init(window: RunWindow, timeZone: TimeZone) {
        start = window.start
        end = window.end
        timeZoneID = timeZone.identifier
    }

    /// When the alert goes off.
    var fires: Date { RunReminder.fires(for: start) }

    static func fires(for start: Date) -> Date { start.addingTimeInterval(-Tuning.reminderLead) }

    /// False once it has gone off.
    func isPending(now: Date = Date()) -> Bool { fires > now }

    var calendar: Calendar {
        var calendar = Calendar.current
        calendar.timeZone = TimeZone(identifier: timeZoneID) ?? .current
        return calendar
    }

    static let title = "Time to get ready"

    /// "Your best time to run is 10 to 11 AM." No weather: the forecast may have moved on.
    var message: String {
        let span = Format.span(start, end, calendar: calendar).replacingOccurrences(of: " TO ", with: " to ")
        return "Your best time to run is \(span)."
    }

    private static let key = "runReminder"

    static func load(from defaults: UserDefaults = .standard) -> RunReminder? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(RunReminder.self, from: $0) }
    }

    static func save(_ reminder: RunReminder?, to defaults: UserDefaults = .standard) {
        defaults.set(reminder.flatMap { try? JSONEncoder().encode($0) }, forKey: key)
    }
}
