//
//  RecordsTests.swift
//  TimeToBananaTests
//
//  Personal records from races and runs.
//

import Foundation
import Testing
@testable import TimeToBanana

struct RecordsTests {
    private let day = Date(timeIntervalSince1970: 1_796_000_000)

    private func race(_ distance: RaceDistance, _ finish: Double, outcome: RaceOutcome = .finished) -> JournalEntry {
        JournalEntry(date: day, race: RaceInfo(name: "R", distance: distance,
                                              result: RaceResult(outcome: outcome, finishSeconds: finish)))
    }

    private func run(_ meters: Double, _ seconds: Double) -> JournalEntry {
        JournalEntry(date: day, distanceMeters: meters, durationSeconds: seconds)
    }

    @Test func fastestAtEachDistance() {
        var journal = Journal()
        for entry in [race(.fiveK, 1500), race(.fiveK, 1440), race(.tenK, 3000), race(.marathon, 14400)] {
            journal.save(entry)
        }
        let records = journal.personalRecords()
        #expect(records.map(\.distance) == [.fiveK, .tenK, .marathon])
        #expect(records.first { $0.distance == .fiveK }?.seconds == 1440)
    }

    @Test func runsCountWhenTheyreCloseToARaceDistance() {
        var journal = Journal()
        journal.save(run(5050, 1515))          // a GPS 5K: scaled to 1500 s for exactly 5K
        journal.save(run(Units.metersPerMile, 420))
        journal.save(run(6000, 1500))          // not a standard distance
        let records = journal.personalRecords()
        #expect(records.map(\.distance) == [.mile, .fiveK])
        #expect(abs(records[1].seconds - 1500) < 0.001)
        #expect(records[1].fromRace == false)
    }

    @Test func dnfAndNonsenseDontCount() {
        var journal = Journal()
        journal.save(race(.fiveK, 1300, outcome: .dnf))
        journal.save(run(5000, 300))           // a 5-minute 5K is a typo
        #expect(journal.personalRecords().isEmpty)
    }

    @Test func aCustomMileRaceCountsAsAMile() {
        var journal = Journal()
        journal.save(race(.custom(meters: Units.metersPerMile), 330))
        #expect(journal.personalRecords().first?.distance == .mile)
    }

    @Test func spotsNewRecords() {
        var journal = Journal()
        journal.save(race(.fiveK, 1500))
        let before = journal.personalRecords()
        journal.save(race(.fiveK, 1490))
        journal.save(race(.tenK, 3100))
        let new = Journal.newRecords(before: before, after: journal.personalRecords())
        #expect(new.map(\.distance) == [.fiveK, .tenK])
        #expect(Journal.newRecords(before: journal.personalRecords(), after: journal.personalRecords()).isEmpty)
    }
}
