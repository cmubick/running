//
//  Records.swift
//  TimeToBanana
//
//  Personal records: the fastest mile, 5K, 10K, half and marathon in the
//  journal. Race results count at their race distance. Runs (typed in or from
//  Apple Health) count when their distance is within 2% of a standard one,
//  with the time scaled to the exact distance, since a "5K" run on GPS is
//  rarely exactly 5,000 m. DNF and DNS results never count.
//

import Foundation

nonisolated enum RecordDistance: String, CaseIterable, Codable, Sendable {
    case mile, fiveK, tenK, half, marathon

    var meters: Double {
        switch self {
        case .mile: Units.metersPerMile
        case .fiveK: 5000
        case .tenK: 10000
        case .half: 21097.5
        case .marathon: 42195
        }
    }

    /// About the men's world record, rounded down: nothing a watch says is faster
    /// than this is real (it's a GPS jump or a typo).
    var worldRecordSeconds: Double {
        switch self {
        case .mile: 223
        case .fiveK: 755
        case .tenK: 1571
        case .half: 3451
        case .marathon: 7235
        }
    }

    /// Whether a time at this distance could really have happened.
    func isPossible(_ seconds: Double) -> Bool { seconds >= worldRecordSeconds }

    var name: String {
        switch self {
        case .mile: "MILE"
        case .fiveK: "5K"
        case .tenK: "10K"
        case .half: "HALF"
        case .marathon: "MARATHON"
        }
    }

    /// The matching pace calculator input, for "start from my PR".
    var paceInput: PaceInput {
        switch self {
        case .mile: .mile
        case .fiveK: .fiveK
        case .tenK: .tenK
        case .half: .half
        case .marathon: .marathon
        }
    }

    /// How far off a run's distance can be and still count.
    static let tolerance = 0.02

    /// The standard distance a measured one is, if it's close enough.
    static func matching(_ meters: Double) -> RecordDistance? {
        allCases.first { abs(meters - $0.meters) / $0.meters <= tolerance }
    }
}

nonisolated struct PersonalRecord: Equatable, Sendable {
    var distance: RecordDistance
    /// Seconds for exactly the record distance.
    var seconds: Double
    var entryID: UUID
    var date: Date
    var fromRace: Bool
    /// Set inside a longer run (a best effort), rather than over the whole run.
    var withinLongerRun = false
}

extension Journal {
    /// The time an entry counts for, and at which distance, if any.
    nonisolated static func recordEffort(_ entry: JournalEntry) -> (RecordDistance, Double)? {
        if let race = entry.race {
            guard let result = race.result, result.outcome == .finished, let finish = result.finishSeconds, finish > 0,
                  let distance = RecordDistance.matching(race.distance.meters) else { return nil }
            return (distance, finish * distance.meters / race.distance.meters)
        }
        guard let meters = entry.distanceMeters, meters > 0, let seconds = entry.durationSeconds, seconds > 0,
              let distance = RecordDistance.matching(meters) else { return nil }
        return (distance, seconds * distance.meters / meters)
    }

    /// The best time at each distance, fastest first by distance order (mile to marathon).
    /// Times faster than the world record are ignored, as typos or GPS jumps, and
    /// so are records the runner marked as not real.
    nonisolated func personalRecords() -> [PersonalRecord] {
        var best: [RecordDistance: PersonalRecord] = [:]
        func considerAny(_ record: PersonalRecord) {
            guard record.distance.isPossible(record.seconds) else { return }
            if let current = best[record.distance], current.seconds <= record.seconds { return }
            best[record.distance] = record
        }
        for entry in entries {
            // Records the runner said weren't real.
            let ignored = Set(entry.ignoredRecords ?? [])
            func consider(_ record: PersonalRecord) {
                guard !ignored.contains(record.distance.rawValue) else { return }
                considerAny(record)
            }
            if let (distance, seconds) = Journal.recordEffort(entry) {
                consider(PersonalRecord(distance: distance, seconds: seconds, entryID: entry.id, date: entry.date,
                                        fromRace: entry.race != nil))
            }
            // The fastest stretches inside the run count too, like a best 5K in a 10-miler,
            // when Apple Health had the detail to find them.
            for (distance, seconds) in entry.bestEffortTimes {
                consider(PersonalRecord(distance: distance, seconds: seconds, entryID: entry.id, date: entry.date,
                                        fromRace: false, withinLongerRun: true))
            }
        }
        return RecordDistance.allCases.compactMap { best[$0] }
    }

    /// Records set by entries that weren't records before: compare before and after a change.
    nonisolated static func newRecords(before: [PersonalRecord], after: [PersonalRecord]) -> [PersonalRecord] {
        after.filter { record in
            guard let old = before.first(where: { $0.distance == record.distance }) else { return true }
            return record.seconds < old.seconds
        }
    }
}
