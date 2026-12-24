//
//  JournalModel.swift
//  TimeToBanana
//
//  The journal, loaded from its file and saved after every change.
//

import Foundation
import Observation

@Observable
final class JournalModel {
    private(set) var journal: Journal
    private(set) var saveFailed = false
    @ObservationIgnored private let url: URL

    init(url: URL = JournalFile.url) {
        self.url = url
        journal = JournalFile.load(from: url)
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "sampleJournal") { journal = JournalModel.sample() }
        #endif
    }

    #if DEBUG
    /// A journal to look at, for screenshots: `-sampleJournal YES`. Not saved unless edited.
    static func sample(now: Date = Date()) -> Journal {
        let calendar = Calendar.current
        func day(_ offset: Int, _ hour: Int = 7) -> Date {
            let base = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: now) ?? now
            return calendar.date(byAdding: .day, value: offset, to: base) ?? now
        }
        let portland = Place(name: "PORTLAND, OR", latitude: 45.52, longitude: -122.68)
        var journal = Journal()
        journal.save(JournalEntry(date: day(12, 8), race: RaceInfo(name: "Holiday Half", distance: .half, place: portland,
                                                                  goalSeconds: 6300)))
        journal.save(JournalEntry(date: day(4, 9), race: RaceInfo(name: "Turkey Trot", distance: .fiveK, place: portland,
                                                                  goalSeconds: 1380)))
        journal.save(JournalEntry(date: day(-1), title: "Easy loop", distanceMeters: Units.metersPerMile * 4.2,
                                  durationSeconds: 2310, feeling: 3, notes: "Legs felt fresh."))
        journal.save(JournalEntry(date: day(-3), title: "Hills", distanceMeters: Units.metersPerMile * 6,
                                  durationSeconds: 3420, feeling: 1))
        journal.save(JournalEntry(date: day(-5), title: "Parkrun", distanceMeters: 5040, durationSeconds: 1418,
                                  feeling: 4))
        // A walk, a hike, a ride and a treadmill run.
        journal.save(JournalEntry(date: day(-2, 18), title: "Walk with Angie", distanceMeters: Units.metersPerMile * 2.1,
                                  durationSeconds: 2460, feeling: 4, activity: .walk))
        journal.save(JournalEntry(date: day(-4, 9), title: "Dog Mountain", distanceMeters: Units.metersPerMile * 6.9,
                                  durationSeconds: 14400, feeling: 3, activity: .hike, climbMeters: 870,
                                  highestMeters: 880))
        journal.save(JournalEntry(date: day(-6, 10), distanceMeters: 40500, durationSeconds: 5400, feeling: 3,
                                  activity: .bike))
        journal.save(JournalEntry(date: day(-8, 6), distanceMeters: Units.metersPerMile * 3, durationSeconds: 1620,
                                  indoor: true))
        var result = RaceResult(finishSeconds: 2680, overallPlace: 48, genderPlace: 30, ageGroupPlace: 5,
                                bananaSeconds: 95)
        result.outcome = .finished
        journal.save(JournalEntry(date: day(-20, 8), feeling: 4,
                                  race: RaceInfo(name: "Shamrock Run", distance: .tenK, goalSeconds: 2700,
                                                 result: result)))
        // A year of older runs, so the list is long and crosses into last year.
        for week in 4...60 {
            journal.save(JournalEntry(date: day(-week * 7, 6), title: week % 4 == 0 ? "Long run" : "Easy miles",
                                      distanceMeters: Units.metersPerMile * Double(week % 4 == 0 ? 10 : 4),
                                      durationSeconds: week % 4 == 0 ? 5700 : 2280, feeling: 3))
        }
        return journal
    }
    #endif

    /// The best mile, 5K, 10K, half and marathon run.
    var records: [PersonalRecord] { journal.personalRecords() }

    /// An activity's fastest times.
    func records(_ activity: Activity) -> [PersonalRecord] { journal.personalRecords(activity) }

    /// The distance an entry holds its activity's record for, if it does.
    func record(for entry: JournalEntry) -> PersonalRecord? {
        journal.personalRecords(entry.kind).first { $0.entryID == entry.id }
    }

    /// The longest, most climb or highest point an entry holds, if any.
    func farthestRecord(for entry: JournalEntry) -> FarthestRecord? {
        journal.farthestRecords(entry.kind).first { $0.entryID == entry.id }
    }

    func save(_ entry: JournalEntry) {
        journal.save(entry)
        write()
    }

    /// Joins a run to a race already in the journal (see Journal.attach) and saves.
    func attach(run runID: UUID, toRace raceID: UUID) {
        journal.attach(run: runID, toRace: raceID)
        write()
    }

    /// Records the best efforts found in runs' detailed data, by Health ID. Many at
    /// once, because every save writes the whole journal.
    func setBestEfforts(_ efforts: [String: [RecordDistance: Double]]) {
        var updated = journal
        for index in updated.entries.indices {
            guard let id = updated.entries[index].healthID, let found = efforts[id],
                  found != updated.entries[index].bestEffortTimes else { continue }
            updated.entries[index].bestEfforts = Dictionary(uniqueKeysWithValues: found.map { ($0.key.rawValue, $0.value) })
        }
        guard updated != journal else { return }
        journal = updated
        write()
    }

    /// Merges runs from Apple Health and saves. Returns how many were new.
    func importRuns(_ runs: [HealthRun]) -> Int {
        guard !runs.isEmpty else { return 0 }
        let added = journal.merge(runs)
        write()
        return added
    }

    func delete(_ id: UUID) {
        journal.delete(id)
        write()
    }

    /// "Not a real record": the run stays, but doesn't count for that distance.
    func ignoreRecord(_ distance: RecordDistance, in id: UUID) {
        journal.ignoreRecord(distance, in: id)
        write()
    }

    /// "Not a real record" for a longest, most climb or highest point.
    func ignoreRecord(_ kind: FarthestRecord.Kind, in id: UUID) {
        journal.ignoreRecord(kind, in: id)
        write()
    }

    func entry(_ id: UUID) -> JournalEntry? {
        journal.entries.first { $0.id == id }
    }

    private func write() {
        do {
            try JournalFile.save(journal, to: url)
            saveFailed = false
        } catch {
            saveFailed = true
        }
    }
}
