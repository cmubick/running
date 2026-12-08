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

struct RunAnalysisTests {
    /// A steady run at `pace` seconds per km, with one faster km in the middle.
    private func details(km: Int, pace: Double, fastKm: Int? = nil, fastPace: Double = 0) -> RunDetails {
        var t = 0.0
        var series = [TimedValue(t: 0, v: 0)]
        for k in 1...km {
            t += k == fastKm ? fastPace : pace
            series.append(TimedValue(t: t, v: Double(k) * 1000))
        }
        return RunDetails(healthID: "h", start: Date(timeIntervalSince1970: 1_796_000_000), durationSeconds: t,
                          source: "Watch", distance: series)
    }

    @Test func timeAtADistanceInterpolates() {
        let run = details(km: 2, pace: 300)
        #expect(RunAnalysis.time(at: 500, in: run.distance) == 150)
        #expect(RunAnalysis.time(at: 2500, in: run.distance) == nil)
    }

    @Test func kilometerSplits() {
        let run = details(km: 3, pace: 300, fastKm: 2, fastPace: 270)
        let splits = RunAnalysis.splits(run, unit: .kilometers)
        #expect(splits.map(\.seconds) == [300, 270, 300])
        #expect(splits[1].pace(.kilometers) == 270)
    }

    @Test func mileSplitsEndWithAShortOne() {
        let run = details(km: 5, pace: 300)
        let splits = RunAnalysis.splits(run, unit: .miles)
        #expect(splits.count == 4)
        #expect(abs(splits.last!.meters - (5000 - 3 * Units.metersPerMile)) < 0.01)
    }

    @Test func bestEffortFindsTheFastestStretch() {
        // 16 km at 5:00/km, with km 9 at 4:00: the best 5K includes that km.
        let run = details(km: 16, pace: 300, fastKm: 9, fastPace: 240)
        #expect(RunAnalysis.bestEffort(meters: 5000, in: run.distance) == 1440)
        #expect(RunAnalysis.bestEffort(meters: 21097.5, in: run.distance) == nil)
        let efforts = RunAnalysis.bestEfforts(run)
        #expect(efforts[.fiveK] == 1440 && efforts[.tenK] == 2940)
        #expect(efforts[.half] == nil)
    }

    @Test func aBest5KInsideALongerRunIsARecord() {
        var journal = Journal()
        journal.save(JournalEntry(date: Date(), race: RaceInfo(name: "5K", distance: .fiveK,
                                                              result: RaceResult(finishSeconds: 1500))))
        var long = JournalEntry(date: Date(), distanceMeters: 16000, durationSeconds: 4740)
        long.bestEfforts = ["fiveK": 1440, "tenK": 2940]
        journal.save(long)
        let records = journal.personalRecords()
        let five = records.first { $0.distance == .fiveK }!
        #expect(five.seconds == 1440 && five.withinLongerRun && five.entryID == long.id)
        #expect(records.first { $0.distance == .tenK }?.seconds == 2940)
    }

    /// Chris's 5K: the phone and the watch both wrote distance, so the samples added
    /// up to 5.6 miles. The workout's own total (3.2 miles) wins, splits are real
    /// miles, and the best 5K is the whole run, not a too-fast fake.
    @Test func doubledSamplesDontStretchTheRun() {
        let total = Units.metersPerMile * 3.2
        // Samples that add up to 1.75 times the real distance, evenly over 26 minutes.
        let series = (0...156).map { TimedValue(t: Double($0) * 10, v: Double($0) / 156 * total * 1.75) }
        var run = RunDetails(healthID: "h", start: Date(timeIntervalSince1970: 1_796_000_000), durationSeconds: 1560,
                             source: "Watch", distance: RunAnalysis.normalized(series, toTotal: total))
        run.workoutMeters = total
        #expect(abs(run.totalMeters - total) < 0.01)
        #expect(abs((run.distance.last?.v ?? 0) - total) < 0.01)
        let splits = RunAnalysis.splits(run, unit: .miles)
        #expect(splits.count == 4)
        #expect(splits.prefix(3).allSatisfy { abs($0.meters - Units.metersPerMile) < 0.01 })
        let five = RunAnalysis.bestEffort(meters: 5000, in: run.distance)!
        #expect(abs(five - 1560 * 5000 / total) < 1)
    }

    @Test func watchSegmentsKeepTheirRealLengths() {
        let total = 5000.0
        let series = (0...100).map { TimedValue(t: Double($0) * 15, v: Double($0) * 50) }
        var run = RunDetails(healthID: "h", start: Date(), durationSeconds: 1500, source: "Watch", distance: series)
        run.workoutMeters = total
        // Six segments, including short ones from an accidental tap.
        run.segments = [(0, 300), (300, 310), (310, 600), (600, 900), (900, 905), (905, 1500)].map {
            RunSegment(start: $0.0, end: $0.1, kind: "segment")
        }
        let lengths = RunAnalysis.segmentDistances(run).map { Int($0.meters.rounded()) }
        #expect(lengths == [1000, 33, 967, 1000, 17, 1983])
        #expect(RunAnalysis.splits(run, unit: .miles).count == 4)
    }

    @Test func normalizingLeavesAGoodStreamAlone() {
        let series = [TimedValue(t: 0, v: 0), TimedValue(t: 100, v: 1000)]
        #expect(RunAnalysis.normalized(series, toTotal: 1005) == series)
        #expect(RunAnalysis.normalized(series, toTotal: nil) == series)
    }

    /// Files saved before segments and the workout total were added must still load
    /// (they didn't, and every run said "no details").
    @Test func olderDetailFilesStillLoad() throws {
        let json = #"{"healthID":"h","start":"2026-11-29T15:00:00Z","durationSeconds":1500,"source":"Watch","distance":[{"t":0,"v":0},{"t":1500,"v":5000}],"route":[],"heartRate":[],"cadence":[],"power":[],"speed":[],"strideLength":[],"verticalOscillation":[],"groundContactTime":[],"metadata":{}}"#
        let details = try JournalFile.decoder.decode(RunDetails.self, from: Data(json.utf8))
        #expect(details.totalMeters == 5000)
        #expect(details.segments.isEmpty && details.formatVersion == nil)
    }

    @Test func elevationGainIgnoresWiggles() {
        let points = [100.0, 101, 100, 105, 104, 110, 108].enumerated().map {
            RoutePoint(t: Double($0.offset), latitude: 0, longitude: 0, altitude: $0.element)
        }
        // Up 5, a 1 m dip, then up 6: 11 m climbed. The 1 m wiggle at the start is ignored.
        #expect(RunAnalysis.elevationGain(points) == 11)
    }

    @Test func detailsSaveAndLoad() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("runs-\(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var run = details(km: 2, pace: 300)
        run.route = [RoutePoint(t: 0, latitude: 45.5, longitude: -122.6, altitude: 30)]
        run.heartRate = [TimedValue(t: 10, v: 150)]
        run.metadata = ["HKIndoorWorkout": "0"]
        try RunDetailsFile.save(run, in: folder)
        #expect(RunDetailsFile.load("h", in: folder) == run)
    }
}

struct DateYearTests {
    @Test func datesFromAnotherYearShowTheYear() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 11, day: 29))!
        let thisYear = calendar.date(from: DateComponents(year: 2026, month: 3, day: 14))!
        let lastYear = calendar.date(from: DateComponents(year: 2025, month: 3, day: 14))!
        #expect(Format.dayMonth(thisYear, now: now, calendar: calendar) == "MAR 14")
        #expect(Format.dayMonth(lastYear, now: now, calendar: calendar) == "MAR 14 2025")
    }
}

struct BadRecordTests {
    @Test func aDeletedHealthRunIsNotImportedAgain() {
        var journal = Journal()
        let run = HealthRun(id: "abc", start: Date(), durationSeconds: 1800, meters: 5000, source: "Watch")
        journal.merge([run])
        journal.delete(journal.entries[0].id)
        #expect(journal.merge([run]) == 0)
        #expect(journal.entries.isEmpty)
    }

    @Test func aRecordMarkedNotRealStopsCounting() {
        var journal = Journal()
        var entry = JournalEntry(date: Date(), distanceMeters: 10000, durationSeconds: 3000)
        entry.bestEfforts = ["mile": 400]
        journal.save(entry)
        #expect(journal.personalRecords().contains { $0.distance == .mile })
        journal.ignoreRecord(.mile, in: entry.id)
        #expect(!journal.personalRecords().contains { $0.distance == .mile })
        #expect(journal.personalRecords().contains { $0.distance == .tenK })
    }

    @Test func aGPSJumpDoesNotMakeAFastMile() {
        // 8-minute miles (3.35 m/s), sampled every 10 s, with a 500 m jump at 5 minutes.
        var samples: [TimedValue] = []
        var meters = 0.0
        for i in 0...360 {
            samples.append(TimedValue(t: Double(i * 10), v: meters))
            meters += 33.5 + (i == 30 ? 500 : 0)
        }
        let raw = RunAnalysis.bestEffort(meters: Units.metersPerMile, in: samples) ?? 0
        let best = RunAnalysis.bestEffort(meters: Units.metersPerMile, in: RunAnalysis.despiked(samples)) ?? 0
        #expect(raw < 340)
        #expect(best > 450)
        #expect(!RecordDistance.mile.isPossible(200))
    }

    @Test func olderJournalFilesStillLoad() throws {
        let json = #"{"entries":[],"version":1}"#.data(using: .utf8)!
        let journal = try JSONDecoder().decode(Journal.self, from: json)
        #expect(journal.deletedHealthIDs == nil)
    }
}

struct MissingRouteTests {
    @Test func anOutdoorRunWithNoRouteIsAskedForAgain() {
        var details = RunDetails(healthID: "x", start: Date(), durationSeconds: 1800, source: "Watch")
        #expect(details.isMissingRoute)
        details.metadata["HKIndoorWorkout"] = "1"
        #expect(!details.isMissingRoute)
        details.metadata = [:]
        details.route = [RoutePoint(t: 0, latitude: 38.5, longitude: -121.7)]
        #expect(!details.isMissingRoute)
    }
}

struct QuarterHourTests {
    @Test func timesSnapToQuarterHours() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let at = { (h: Int, m: Int) in calendar.date(from: DateComponents(year: 2026, month: 12, day: 8, hour: h, minute: m))! }
        #expect(QuarterHourPicker.rounded(at(7, 7)) == at(7, 0))
        #expect(QuarterHourPicker.rounded(at(7, 8)) == at(7, 15))
        #expect(QuarterHourPicker.earliest(after: at(11, 7)) == at(11, 15))
        #expect(QuarterHourPicker.earliest(after: at(11, 15)) == at(11, 15))
    }
}
