//
//  JournalTests.swift
//  TimeToBananaTests
//
//  Pinned races, the list, countdowns, goals and saving.
//

import Foundation
import Testing
@testable import TimeToBanana

struct JournalTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        return calendar
    }
    private var now: Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 9))! }

    private func day(_ offset: Int, hour: Int = 8) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.date(bySettingHour: hour, minute: 0, second: 0, of: now)!)!
    }

    private func race(_ name: String, _ offset: Int, result: RaceResult? = nil, dismissed: Bool = false) -> JournalEntry {
        JournalEntry(date: day(offset), race: RaceInfo(name: name, distance: .half, result: result, dismissed: dismissed))
    }

    @Test func upcomingRacesArePinnedSoonestFirst() {
        var journal = Journal()
        journal.save(race("LATER", 30))
        journal.save(race("SOON", 3))
        journal.save(JournalEntry(date: day(-1), title: "Easy"))
        journal.save(race("DONE", -10, result: RaceResult(finishSeconds: 6000)))
        journal.save(race("WAITING", -2))
        journal.save(race("GAVE UP", -5, dismissed: true))
        #expect(journal.pinned(now: now, calendar: calendar).map(\.displayTitle) == ["WAITING", "SOON", "LATER"])
        #expect(journal.list(now: now, calendar: calendar).map(\.displayTitle) == ["Easy", "GAVE UP", "DONE"])
    }

    @Test func raceStatus() {
        #expect(Journal.status(of: race("A", 2), now: now, calendar: calendar) == .upcoming)
        #expect(Journal.status(of: race("A", 0), now: now, calendar: calendar) == .awaitingResults)
        #expect(Journal.status(of: race("A", -1, result: RaceResult()), now: now, calendar: calendar) == .done)
        #expect(Journal.status(of: JournalEntry(date: now), now: now, calendar: calendar) == nil)
    }

    @Test func countdowns() {
        #expect(Journal.countdown(to: day(12), now: now, calendar: calendar) == "12 DAYS TO GO")
        #expect(Journal.countdown(to: day(1), now: now, calendar: calendar) == "TOMORROW!")
        #expect(Journal.countdown(to: day(0, hour: 18), now: now, calendar: calendar) == "RACE DAY!")
        #expect(Journal.countdown(to: day(-1), now: now, calendar: calendar) == "HOW DID IT GO?")
    }

    @Test func goals() {
        var info = RaceInfo(name: "X", distance: .tenK, goalSeconds: 2700)
        info.result = RaceResult(finishSeconds: 2650)
        #expect(Journal.beatGoal(info))
        info.result = RaceResult(outcome: .dnf, finishSeconds: 2650)
        #expect(!Journal.beatGoal(info))
        info.result = RaceResult(finishSeconds: 2750)
        #expect(!Journal.beatGoal(info))
    }

    @Test func paceFromDistanceAndTime() {
        let run = JournalEntry(date: now, distanceMeters: Units.metersPerMile * 5, durationSeconds: 2400)
        #expect(run.pace(.miles) == 480)
        let finished = JournalEntry(date: now, race: RaceInfo(name: "R", distance: .fiveK,
                                                               result: RaceResult(finishSeconds: 1500)))
        #expect(finished.pace(.kilometers) == 300)
        #expect(JournalEntry(date: now).pace(.miles) == nil)
    }

    @Test func titles() {
        #expect(JournalEntry(date: now).displayTitle == "Run")
        #expect(race("Shamrock Run", 1).displayTitle == "Shamrock Run")
        #expect(JournalEntry(date: now, title: "Hills").displayTitle == "Hills")
    }

    @Test func savesAndLoads() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("journal-\(UUID()).json")
        var journal = Journal()
        var entry = race("Café Run", 5)
        entry.race?.result = RaceResult(finishSeconds: 1300, overallPlace: 12, bananaSeconds: 45)
        entry.race?.distance = .custom(meters: 8000)
        entry.weather = EntryWeather(temperature: 40, feelsLike: 35, condition: .rain, outfit: Outfit(head: .beanie))
        journal.save(entry)
        try JournalFile.save(journal, to: url)
        #expect(JournalFile.load(from: url) == journal)
        journal.delete(entry.id)
        #expect(journal.entries.isEmpty)
    }

    @Test func formats() {
        #expect(JournalFormat.distance(Units.metersPerMile * 13.1, .miles) == "13.1 MI")
        #expect(JournalFormat.distance(10000, .kilometers) == "10 KM")
        #expect(JournalFormat.ordinal(1) == "1ST")
        #expect(JournalFormat.ordinal(12) == "12TH")
        #expect(JournalFormat.ordinal(22) == "22ND")
        #expect(JournalFormat.ordinal(103) == "103RD")
    }
}
