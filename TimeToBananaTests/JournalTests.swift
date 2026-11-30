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

struct HealthMergeTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        return calendar
    }
    private var morning: Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 7))! }

    private func run(_ id: String, meters: Double? = 8000, at date: Date? = nil) -> HealthRun {
        HealthRun(id: id, start: date ?? morning, durationSeconds: 2400, meters: meters, source: "Garmin Connect")
    }

    @Test func importsNewRuns() {
        var journal = Journal()
        #expect(journal.merge([run("a"), run("b", at: morning.addingTimeInterval(86400))], calendar: calendar) == 2)
        #expect(journal.entries.count == 2)
        #expect(journal.entries[0].distanceMeters == 8000)
        #expect(journal.entries[0].healthSource == "Garmin Connect")
    }

    @Test func syncingAgainKeepsNotesAndAddsNoDuplicates() {
        var journal = Journal()
        journal.merge([run("a")], calendar: calendar)
        journal.entries[0].notes = "Windy on the bridge"
        journal.entries[0].title = "Bridge loop"
        journal.entries[0].feeling = 3
        var edited = run("a", meters: 8100)
        edited.durationSeconds = 2450
        #expect(journal.merge([edited], calendar: calendar) == 0)
        #expect(journal.entries.count == 1)
        let entry = journal.entries[0]
        #expect(entry.notes == "Windy on the bridge" && entry.title == "Bridge loop" && entry.feeling == 3)
        #expect(entry.distanceMeters == 8100 && entry.durationSeconds == 2450)
    }

    @Test func linksARunTypedInByHand() {
        var journal = Journal()
        journal.save(JournalEntry(date: morning.addingTimeInterval(3600), title: "Easy", distanceMeters: 7900,
                                  notes: "Typed it myself"))
        #expect(journal.merge([run("a")], calendar: calendar) == 0)
        #expect(journal.entries.count == 1)
        #expect(journal.entries[0].healthID == "a")
        #expect(journal.entries[0].notes == "Typed it myself")
    }

    @Test func aDifferentRunTheSameDayIsItsOwnEntry() {
        var journal = Journal()
        journal.save(JournalEntry(date: morning, distanceMeters: 3000))
        #expect(journal.merge([run("a", meters: 10000)], calendar: calendar) == 1)
        #expect(journal.entries.count == 2)
    }

    @Test func racesAreNeverLinkedToImportedRuns() {
        var journal = Journal()
        journal.save(JournalEntry(date: morning, race: RaceInfo(name: "Turkey Trot", distance: .fiveK)))
        #expect(journal.merge([run("a", meters: 5000)], calendar: calendar) == 1)
    }

    @Test func oldJournalsWithoutHealthFieldsStillLoad() throws {
        let json = #"{"entries":[{"id":"9E0C1C4A-6D4B-4F55-9C3B-6A6B3E1C2D11","date":"2026-11-01T15:00:00Z","hasTime":true,"title":"","notes":""}],"version":1}"#
        let journal = try JournalFile.decoder.decode(Journal.self, from: Data(json.utf8))
        #expect(journal.entries.first?.healthID == nil)
    }
}

struct RunToRaceTests {
    private let day = Date(timeIntervalSince1970: 1_796_000_000)

    @Test func snapsToTheRaceDistance() {
        #expect(RaceDistance.closest(to: 5120) == .fiveK)
        #expect(RaceDistance.closest(to: Units.metersPerMile * 26.4) == .marathon)
        #expect(RaceDistance.closest(to: 8000) == .custom(meters: 8000))
    }

    @Test func aRunBecomesARaceWithItsTimeAsTheResult() {
        var entry = JournalEntry(date: day, title: "Turkey Trot", distanceMeters: 5080, durationSeconds: 1500,
                                 feeling: 4, notes: "Bananas at the line!", healthID: "h1")
        entry.makeRace()
        #expect(entry.race?.name == "Turkey Trot")
        #expect(entry.race?.distance == .fiveK)
        #expect(entry.race?.result?.finishSeconds == 1500)
        #expect(entry.notes == "Bananas at the line!" && entry.healthID == "h1" && entry.feeling == 4)
        #expect(Journal.status(of: entry, now: day) == .done)
        entry.makeRun()
        #expect(entry.race == nil && entry.title == "Turkey Trot")
    }

    @Test func aMadeRaceStillSyncsWithoutDuplicating() {
        var journal = Journal()
        journal.merge([HealthRun(id: "h1", start: day, durationSeconds: 1500, meters: 5050, source: "Garmin Connect")])
        journal.entries[0].makeRace()
        journal.merge([HealthRun(id: "h1", start: day, durationSeconds: 1500, meters: 5050, source: "Garmin Connect")])
        #expect(journal.entries.count == 1)
        #expect(journal.entries[0].race != nil)
    }

    @Test func anyUnlinkedRaceCanBeLinkedClosestFirst() {
        var journal = Journal()
        let run = JournalEntry(date: day, distanceMeters: 5000, durationSeconds: 1500, healthID: "h1")
        let far = JournalEntry(date: day.addingTimeInterval(-30 * 86400), race: RaceInfo(name: "Spring 10K", distance: .tenK))
        let near = JournalEntry(date: day.addingTimeInterval(-86400), race: RaceInfo(name: "Turkey Trot", distance: .fiveK))
        var linked = JournalEntry(date: day, race: RaceInfo(name: "Linked", distance: .fiveK))
        linked.healthID = "other"
        for entry in [run, far, near, linked] { journal.save(entry) }
        #expect(journal.linkableRaces(for: run).map(\.displayTitle) == ["Turkey Trot", "Spring 10K"])
        journal.attach(run: run.id, toRace: near.id)
        #expect(journal.entries.count == 3)
        #expect(journal.entries.first { $0.id == near.id }?.healthID == "h1")
        #expect(journal.entries.first { $0.id == near.id }?.date == day)
    }

    @Test func aRunCanFillInARaceAlreadyInTheJournal() {
        var journal = Journal()
        let race = JournalEntry(date: day, notes: "Goal: sub 25", race: RaceInfo(name: "Turkey Trot", distance: .fiveK,
                                                                                 goalSeconds: 1500))
        var run = JournalEntry(date: day.addingTimeInterval(1800), distanceMeters: 5050, durationSeconds: 1460,
                               notes: "Felt great", healthID: "h1")
        run.healthSource = "Garmin Connect"
        journal.save(race)
        journal.save(run)
        #expect(journal.races(sameDayAs: run).map(\.id) == [race.id])
        journal.attach(run: run.id, toRace: race.id)
        #expect(journal.entries.count == 1)
        let merged = journal.entries[0]
        #expect(merged.race?.result?.finishSeconds == 1460)
        #expect(merged.healthID == "h1")
        #expect(merged.notes == "Goal: sub 25\n\nFelt great")
        #expect(Journal.beatGoal(merged.race!))
        // The next sync finds the race by its Health ID, so no duplicate run.
        journal.merge([HealthRun(id: "h1", start: run.date, durationSeconds: 1460, meters: 5050, source: "Garmin Connect")])
        #expect(journal.entries.count == 1)
    }
}
