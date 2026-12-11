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
//  Each activity has its own records and they never mix (requirements 11.3):
//  walks the fastest mile, 5K and 10K; rides the fastest 10 miles, 20K, 40K
//  and 100K; walks and rides the longest too; hikes the longest, the most climb
//  and the highest point, with no speed records.
//

import Foundation

nonisolated enum RecordDistance: String, CaseIterable, Codable, Sendable {
    case mile, fiveK, tenK, half, marathon
    // Rides.
    case tenMiles, twentyK, fortyK, hundredK

    var meters: Double {
        switch self {
        case .mile: Units.metersPerMile
        case .fiveK: 5000
        case .tenK: 10000
        case .half: 21097.5
        case .marathon: 42195
        case .tenMiles: Units.metersPerMile * 10
        case .twentyK: 20000
        case .fortyK: 40000
        case .hundredK: 100000
        }
    }

    /// The record distances for an activity, shortest first. Hikes have none.
    static func distances(for activity: Activity) -> [RecordDistance] {
        switch activity {
        case .run: [.mile, .fiveK, .tenK, .half, .marathon]
        case .walk: [.mile, .fiveK, .tenK]
        case .hike: []
        case .bike: [.tenMiles, .twentyK, .fortyK, .hundredK]
        }
    }

    /// About the men's world record, rounded down: nothing a watch says is faster
    /// than this is real (it's a GPS jump or a typo). Walks use race walking's
    /// records, rides a steady 70 km/h.
    func worldRecordSeconds(_ activity: Activity = .run) -> Double {
        switch activity {
        case .run, .hike:
            switch self {
            case .mile: return 223
            case .fiveK: return 755
            case .tenK: return 1571
            case .half: return 3451
            case .marathon: return 7235
            default: return meters / RecordDistance.fastestRideSpeed
            }
        case .walk:
            switch self {
            case .mile: return 330
            case .fiveK: return 1080
            case .tenK: return 2220
            default: return meters / 4.5
            }
        case .bike:
            return meters / RecordDistance.fastestRideSpeed
        }
    }

    /// 70 km/h in meters per second: no one holds that for 10 miles.
    static let fastestRideSpeed = 70 / 3.6

    /// Whether a time at this distance could really have happened.
    func isPossible(_ seconds: Double, _ activity: Activity = .run) -> Bool {
        seconds >= worldRecordSeconds(activity)
    }

    var name: String {
        switch self {
        case .mile: "MILE"
        case .fiveK: "5K"
        case .tenK: "10K"
        case .half: "HALF"
        case .marathon: "MARATHON"
        case .tenMiles: "10 MI"
        case .twentyK: "20K"
        case .fortyK: "40K"
        case .hundredK: "100K"
        }
    }

    /// The matching pace calculator input, for "start from my PR". Runs only.
    var paceInput: PaceInput? {
        switch self {
        case .mile: .mile
        case .fiveK: .fiveK
        case .tenK: .tenK
        case .half: .half
        case .marathon: .marathon
        default: nil
        }
    }

    /// How far off a run's distance can be and still count.
    static let tolerance = 0.02

    /// The activity's record distance a measured one is, if it's close enough.
    static func matching(_ meters: Double, _ activity: Activity = .run) -> RecordDistance? {
        distances(for: activity).first { abs(meters - $0.meters) / $0.meters <= tolerance }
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
    var activity: Activity = .run
}

/// Records that aren't about speed: the longest walk or ride, and a hike's
/// longest, most climb and highest point.
nonisolated struct FarthestRecord: Equatable, Sendable {
    nonisolated enum Kind: String, CaseIterable, Sendable {
        // Saved in `ignoredRecords`: never rename.
        case longest, mostClimb, highest

        var name: String {
            switch self {
            case .longest: "LONGEST"
            case .mostClimb: "MOST CLIMB"
            case .highest: "HIGHEST"
            }
        }

        static func kinds(for activity: Activity) -> [Kind] {
            switch activity {
            case .run: []
            case .walk, .bike: [.longest]
            case .hike: [.longest, .mostClimb, .highest]
            }
        }
    }

    var kind: Kind
    /// Meters: distance, meters climbed or meters above sea level.
    var meters: Double
    var entryID: UUID
    var date: Date
    var activity: Activity
}

extension Journal {
    /// The time an entry counts for, and at which of its activity's distances, if any.
    nonisolated static func recordEffort(_ entry: JournalEntry) -> (RecordDistance, Double)? {
        if let race = entry.race {
            guard let result = race.result, result.outcome == .finished, let finish = result.finishSeconds, finish > 0,
                  let distance = RecordDistance.matching(race.distance.meters, entry.kind) else { return nil }
            return (distance, finish * distance.meters / race.distance.meters)
        }
        guard let meters = entry.distanceMeters, meters > 0, let seconds = entry.durationSeconds, seconds > 0,
              let distance = RecordDistance.matching(meters, entry.kind) else { return nil }
        return (distance, seconds * distance.meters / meters)
    }

    /// The best time at each of the activity's distances, in distance order (mile
    /// to marathon). Only that activity's workouts count. Times faster than the
    /// world record are ignored, as typos or GPS jumps, and so are records the
    /// runner marked as not real.
    nonisolated func personalRecords(_ activity: Activity = .run) -> [PersonalRecord] {
        let distances = RecordDistance.distances(for: activity)
        var best: [RecordDistance: PersonalRecord] = [:]
        func considerAny(_ record: PersonalRecord) {
            guard distances.contains(record.distance), record.distance.isPossible(record.seconds, activity) else { return }
            if let current = best[record.distance], current.seconds <= record.seconds { return }
            best[record.distance] = record
        }
        for entry in entries where entry.kind == activity {
            // Records the runner said weren't real.
            let ignored = Set(entry.ignoredRecords ?? [])
            func consider(_ record: PersonalRecord) {
                guard !ignored.contains(record.distance.rawValue) else { return }
                considerAny(record)
            }
            if let (distance, seconds) = Journal.recordEffort(entry) {
                consider(PersonalRecord(distance: distance, seconds: seconds, entryID: entry.id, date: entry.date,
                                        fromRace: entry.race != nil, activity: activity))
            }
            // The fastest stretches inside the run count too, like a best 5K in a 10-miler,
            // when Apple Health had the detail to find them.
            for (distance, seconds) in entry.bestEffortTimes {
                consider(PersonalRecord(distance: distance, seconds: seconds, entryID: entry.id, date: entry.date,
                                        fromRace: false, withinLongerRun: true, activity: activity))
            }
        }
        return distances.compactMap { best[$0] }
    }

    /// The longest walk or ride, and a hike's longest, most climb and highest
    /// point. DNF and DNS races don't count; records marked not real don't either.
    nonisolated func farthestRecords(_ activity: Activity) -> [FarthestRecord] {
        FarthestRecord.Kind.kinds(for: activity).compactMap { kind in
            var best: FarthestRecord?
            for entry in entries where entry.kind == activity && !(entry.ignoredRecords ?? []).contains(kind.rawValue) {
                guard let meters = Journal.farthestValue(kind, entry), meters > 0 else { continue }
                if let current = best, current.meters >= meters { continue }
                best = FarthestRecord(kind: kind, meters: meters, entryID: entry.id, date: entry.date, activity: activity)
            }
            return best
        }
    }

    nonisolated static func farthestValue(_ kind: FarthestRecord.Kind, _ entry: JournalEntry) -> Double? {
        if let result = entry.race?.result, result.outcome != .finished { return nil }
        switch kind {
        case .longest: return entry.distanceMeters ?? (entry.race?.result != nil ? entry.race?.distance.meters : nil)
        case .mostClimb: return entry.climbMeters
        case .highest: return entry.highestMeters
        }
    }

    /// Records set by entries that weren't records before: compare before and after a change.
    nonisolated static func newRecords(before: [PersonalRecord], after: [PersonalRecord]) -> [PersonalRecord] {
        after.filter { record in
            guard let old = before.first(where: { $0.distance == record.distance }) else { return true }
            return record.seconds < old.seconds
        }
    }
}
