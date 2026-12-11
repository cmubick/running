//
//  ActivityTests.swift
//  TimeToBananaTests
//
//  Walks, hikes and rides (requirements 11): the journal's activity field,
//  the Health import rules, and records that never mix activities.
//

import Foundation
import Testing
@testable import TimeToBanana

struct ActivityJournalTests {
    private let day = Date(timeIntervalSince1970: 1_796_000_000)

    private func workout(_ id: String, _ activity: Activity, meters: Double?, indoor: Bool = false) -> HealthRun {
        HealthRun(id: id, start: day, durationSeconds: 1800, meters: meters, source: "Apple Watch",
                  activity: activity, indoor: indoor)
    }

    @Test func journalsSavedBeforeActivitiesAreRuns() throws {
        let json = #"{"entries":[{"id":"9E0C1C4A-6D4B-4F55-9C3B-6A6B3E1C2D11","date":"2026-11-01T15:00:00Z","hasTime":true,"title":"","notes":""}],"version":1}"#
        let journal = try JournalFile.decoder.decode(Journal.self, from: Data(json.utf8))
        let entry = try #require(journal.entries.first)
        #expect(entry.kind == .run && !entry.isIndoors)
        #expect(entry.displayTitle == "Run")
    }

    @Test func runsAreSavedWithoutTheNewFields() throws {
        var entry = JournalEntry(date: day)
        entry.kind = .run
        entry.isIndoors = false
        let text = String(decoding: try JournalFile.encoder.encode(entry), as: UTF8.self)
        #expect(!text.contains("activity") && !text.contains("indoor"))
        entry.kind = .hike
        let saved = try JournalFile.decoder.decode(JournalEntry.self, from: JournalFile.encoder.encode(entry))
        #expect(saved.kind == .hike)
    }

    @Test func titles() {
        #expect(JournalEntry(date: day, activity: .walk).displayTitle == "Walk")
        #expect(JournalEntry(date: day, activity: .hike).displayTitle == "Hike")
        #expect(JournalEntry(date: day, activity: .bike).displayTitle == "Ride")
        #expect(JournalEntry(date: day, indoor: true).displayTitle == "Treadmill run")
        #expect(JournalEntry(date: day, activity: .bike, indoor: true).displayTitle == "Indoor ride")
    }

    @Test func shortWalksStayOut() {
        #expect(!Journal.shouldImport(workout("a", .walk, meters: 600)))
        #expect(!Journal.shouldImport(workout("b", .walk, meters: nil)))
        #expect(Journal.shouldImport(workout("c", .walk, meters: 900)))
        // Runs and rides have no floor.
        #expect(Journal.shouldImport(workout("d", .run, meters: 300)))
        #expect(Journal.shouldImport(workout("e", .bike, meters: 300)))
    }

    @Test func switchesLeaveActivitiesOut() {
        #expect(!Journal.shouldImport(workout("a", .walk, meters: 5000), walks: false))
        #expect(!Journal.shouldImport(workout("b", .hike, meters: 5000), hikes: false))
        #expect(!Journal.shouldImport(workout("c", .bike, meters: 5000), rides: false))
        #expect(Journal.shouldImport(workout("d", .run, meters: 5000), walks: false, hikes: false, rides: false))
    }

    @Test func importsThePast12MonthsUnlessAllTime() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago")!
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 14)))
        let start = try #require(Journal.importStart(now: now, allTime: false, calendar: calendar))
        // 12 months to the day, not since January.
        #expect(start == calendar.date(from: DateComponents(year: 2025, month: 12, day: 11)))
        #expect(Journal.importStart(now: now, allTime: true, calendar: calendar) == nil)

        func ride(daysAgo: Double) -> HealthRun {
            HealthRun(id: "r\(daysAgo)", start: now.addingTimeInterval(-daysAgo * 86400), durationSeconds: 3600,
                      meters: 20000, source: "Apple Watch", activity: .bike, indoor: false)
        }
        #expect(Journal.shouldImport(ride(daysAgo: 300), since: start))
        #expect(!Journal.shouldImport(ride(daysAgo: 400), since: start))
        #expect(Journal.shouldImport(ride(daysAgo: 4000), since: nil))
    }

    @Test func importsKeepTheActivityAndIndoorFlag() {
        var journal = Journal()
        journal.merge([workout("w", .walk, meters: 3000), workout("t", .run, meters: 5000, indoor: true),
                       workout("s", .bike, meters: 20000, indoor: true)])
        let byID = Dictionary(uniqueKeysWithValues: journal.entries.map { ($0.healthID!, $0) })
        #expect(byID["w"]?.kind == .walk && byID["w"]?.isIndoors == false)
        #expect(byID["t"]?.kind == .run && byID["t"]?.isIndoors == true)
        #expect(byID["s"]?.displayTitle == "Indoor ride")
    }

    @Test func aWalkIsntLinkedToARunTypedByHand() {
        var journal = Journal()
        journal.save(JournalEntry(date: day, distanceMeters: 3000))
        #expect(journal.merge([workout("w", .walk, meters: 3000)]) == 1)
        journal.save(JournalEntry(date: day, distanceMeters: 20000, activity: .bike))
        #expect(journal.merge([workout("b", .bike, meters: 20100)]) == 0)
    }

    @Test func anyActivityCanBeARace() {
        var walk = JournalEntry(date: day, distanceMeters: 5010, durationSeconds: 2700, activity: .walk)
        walk.makeRace()
        #expect(walk.race?.distance == .custom(meters: 5010))
        #expect(walk.race?.result?.finishSeconds == 2700 && walk.kind == .walk)
        var run = JournalEntry(date: day, distanceMeters: 5010, durationSeconds: 1500)
        run.makeRace()
        #expect(run.race?.distance == .fiveK)
    }

    @Test func racesLinkOnlyToTheSameActivity() {
        var journal = Journal()
        let runRace = JournalEntry(date: day, race: RaceInfo(name: "Trot", distance: .fiveK))
        let walkRace = JournalEntry(date: day, race: RaceInfo(name: "Walk 5K", distance: .custom(meters: 5000)),
                                    activity: .walk)
        journal.save(runRace)
        journal.save(walkRace)
        let walk = JournalEntry(date: day, distanceMeters: 5000, activity: .walk)
        #expect(journal.races(sameDayAs: walk).map(\.id) == [walkRace.id])
        #expect(journal.linkableRaces(for: walk).map(\.id) == [walkRace.id])
    }

    @Test func filterChips() {
        var journal = Journal()
        journal.save(JournalEntry(date: day, title: "R"))
        journal.save(JournalEntry(date: day, title: "W", activity: .walk))
        journal.save(JournalEntry(date: day, title: "B", activity: .bike))
        #expect(journal.activities == [.run, .walk, .bike])
        #expect(journal.list(.walk).map(\.title) == ["W"])
        #expect(journal.list().count == 3)
    }

    @Test func speeds() {
        let ride = JournalEntry(date: day, distanceMeters: Units.metersPerMile * 15, durationSeconds: 3600, activity: .bike)
        #expect(abs((ride.speed(.miles) ?? 0) - 15) < 0.001)
        #expect(ActivityFormat.speed(15, .miles) == "15.0 MPH")
        #expect(ActivityFormat.paceOrSpeed(secondsPerUnit: 240, .kilometers, .bike) == "15.0 KM/H")
        #expect(ActivityFormat.paceOrSpeed(secondsPerUnit: 480, .miles, .walk) == "8:00/MI")
    }
}

struct ActivityRecordsTests {
    private let day = Date(timeIntervalSince1970: 1_796_000_000)

    @Test func walksAndRunsNeverMix() {
        var journal = Journal()
        journal.save(JournalEntry(date: day, distanceMeters: Units.metersPerMile, durationSeconds: 420))
        journal.save(JournalEntry(date: day, distanceMeters: Units.metersPerMile, durationSeconds: 840, activity: .walk))
        #expect(journal.personalRecords(.run).first?.seconds == 420)
        #expect(journal.personalRecords(.walk).first?.seconds == 840)
        #expect(journal.personalRecords(.walk).first?.activity == .walk)
    }

    @Test func eachActivityHasItsOwnDistances() {
        var journal = Journal()
        // A walk half marathon isn't a walk record distance.
        journal.save(JournalEntry(date: day, distanceMeters: 21097.5, durationSeconds: 12000, activity: .walk))
        journal.save(JournalEntry(date: day, distanceMeters: 40100, durationSeconds: 4800, activity: .bike))
        journal.save(JournalEntry(date: day, distanceMeters: 10000, durationSeconds: 4000, activity: .hike))
        #expect(journal.personalRecords(.walk).isEmpty)
        #expect(journal.personalRecords(.bike).map(\.distance) == [.fortyK])
        #expect(journal.personalRecords(.hike).isEmpty)
        #expect(journal.personalRecords(.run).isEmpty)
    }

    @Test func impossibleRidesAndWalksDontCount() {
        var journal = Journal()
        journal.save(JournalEntry(date: day, distanceMeters: 40000, durationSeconds: 1500, activity: .bike))  // 96 km/h
        journal.save(JournalEntry(date: day, distanceMeters: 5000, durationSeconds: 900, activity: .walk))    // 15-minute 5K
        #expect(journal.personalRecords(.bike).isEmpty)
        #expect(journal.personalRecords(.walk).isEmpty)
    }

    @Test func longestClimbAndHighest() {
        var journal = Journal()
        let long = JournalEntry(date: day, distanceMeters: 16000, activity: .hike, climbMeters: 400, highestMeters: 600)
        let steep = JournalEntry(date: day, distanceMeters: 9000, activity: .hike, climbMeters: 900, highestMeters: 1400)
        journal.save(long)
        journal.save(steep)
        journal.save(JournalEntry(date: day, distanceMeters: 30000))  // a run: never a hike record
        let records = journal.farthestRecords(.hike)
        #expect(records.map(\.kind) == [.longest, .mostClimb, .highest])
        #expect(records[0].entryID == long.id && records[0].meters == 16000)
        #expect(records[1].entryID == steep.id && records[2].meters == 1400)
        #expect(journal.farthestRecords(.run).isEmpty)
        journal.ignoreRecord(.mostClimb, in: steep.id)
        #expect(journal.farthestRecords(.hike).first { $0.kind == .mostClimb }?.entryID == long.id)
    }

    @Test func longestRide() {
        var journal = Journal()
        journal.save(JournalEntry(date: day, distanceMeters: 50000, activity: .bike))
        journal.save(JournalEntry(date: day, distanceMeters: 160000, activity: .bike))
        #expect(journal.farthestRecords(.bike).map(\.meters) == [160000])
    }

    @Test func bestEffortsInsideARideUseRideDistances() {
        // 45 km at 10 m/s (36 km/h): too fast for a runner's GPS-jump filter, fine for a bike.
        let series = (0...450).map { TimedValue(t: Double($0) * 10, v: Double($0) * 100) }
        let ride = RunDetails(healthID: "r", start: day, durationSeconds: 4500, source: "Watch", distance: series)
        let efforts = RunAnalysis.bestEfforts(ride, activity: .bike)
        #expect(efforts[.fortyK] == 4000 && efforts[.twentyK] == 2000)
        #expect(efforts[.fiveK] == nil && efforts[.hundredK] == nil)
    }

    @MainActor @Test func iconsAreRectangles() {
        for activity in Activity.allCases {
            let rows = ActivityArt.rows(activity)
            #expect(Set(rows.map(\.count)) == [13] && rows.count == 10)
        }
    }
}
