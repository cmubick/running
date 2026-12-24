//
//  SavedDetailsCheckTests.swift
//  TimeToBananaTests
//
//  Which saved details get read, worked out again or fetched again, and that
//  reading them never holds up the main thread.
//

import Foundation
import Testing
@testable import TimeToBanana

struct SavedDetailsCheckTests {
    private let now = Date(timeIntervalSince1970: 1_796_000_000)

    private func folder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("check-\(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// A 6 km run at 5:00/km, so its best 5K is 1500 seconds.
    private func details(_ id: String, daysAgo: Double, route: Bool = true, samples: Int = 6) -> RunDetails {
        let distance = (0...samples).map {
            TimedValue(t: 1800 * Double($0) / Double(samples), v: 6000 * Double($0) / Double(samples))
        }
        var details = RunDetails(healthID: id, start: now.addingTimeInterval(-daysAgo * 86400), durationSeconds: 1800,
                                 source: "Watch", distance: distance)
        if route { details.route = distance.map { RoutePoint(t: $0.t, latitude: 45.5, longitude: -122.6, altitude: 30) } }
        details.formatVersion = RunDetails.currentFormat
        return details
    }

    private func entry(_ id: String, daysAgo: Double, efforts: [RecordDistance: Double] = [:]) -> JournalEntry {
        var entry = JournalEntry(date: now.addingTimeInterval(-daysAgo * 86400))
        entry.healthID = id
        entry.bestEfforts = Dictionary(uniqueKeysWithValues: efforts.map { ($0.key.rawValue, $0.value) })
        return entry
    }

    @Test func fullCheckFindsChangedEffortsAndOldFiles() async throws {
        let folder = try folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let good = details("good", daysAgo: 90)
        try RunDetailsFile.save(good, in: folder)
        try RunDetailsFile.save(details("stale", daysAgo: 90), in: folder)
        var old = details("old", daysAgo: 90)
        old.formatVersion = 1
        try RunDetailsFile.save(old, in: folder)
        let found = await SavedDetailsCheck.run([
            entry("good", daysAgo: 90, efforts: RunAnalysis.bestEfforts(good)),
            entry("stale", daysAgo: 90), entry("old", daysAgo: 90), entry("gone", daysAgo: 90),
            JournalEntry(date: now),
        ], full: true, now: now, folder: folder)
        #expect(Set(found.efforts.keys) == ["stale"])
        #expect(found.efforts["stale"]?[.fiveK] == 1500)
        #expect(found.refetch == ["old", "gone"])
    }

    @Test func quickCheckLeavesOlderFilesUnread() async throws {
        let folder = try folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        // Unreadable, so it would be fetched again if it were read.
        try Data("not json".utf8).write(to: RunDetailsFile.url(for: "older", in: folder))
        try RunDetailsFile.save(details("noRoute", daysAgo: 2, route: false), in: folder)
        try RunDetailsFile.save(details("recent", daysAgo: 2), in: folder)
        let found = await SavedDetailsCheck.run([
            entry("older", daysAgo: 90), entry("noRoute", daysAgo: 2), entry("recent", daysAgo: 2),
            entry("gone", daysAgo: 90),
        ], full: false, now: now, folder: folder)
        #expect(found.efforts.isEmpty)
        #expect(found.refetch == ["noRoute", "gone"])
    }

    @MainActor @Test func mainThreadStaysFreeDuringAFullCheck() async throws {
        let folder = try folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        var entries: [JournalEntry] = []
        for index in 0..<40 {
            try RunDetailsFile.save(details("\(index)", daysAgo: 90, samples: 2000), in: folder)
            entries.append(entry("\(index)", daysAgo: 90))
        }
        let all = entries
        // Main actor work gets turns while the files are being read. Drawing tests
        // running at the same time can keep the main actor busy for a whole check, so
        // a check that saw few turns is repeated. One that held it would fail them all.
        var turns = 0
        for _ in 0..<10 where turns <= 5 {
            turns = 0
            var finished = false
            let check = Task { @MainActor in
                let found = await SavedDetailsCheck.run(all, full: true, now: now, folder: folder)
                finished = true
                return found
            }
            while !finished {
                turns += 1
                try await Task.sleep(for: .milliseconds(1))
            }
            #expect(await check.value.efforts.count == 40)
        }
        #expect(turns > 5)
    }

    @MainActor @Test func bestEffortsAreSavedTogether() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("journal-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let model = JournalModel(url: url)
        model.save(entry("a", daysAgo: 1))
        model.save(entry("b", daysAgo: 2))
        model.setBestEfforts(["a": [.fiveK: 1500], "b": [.mile: 400], "unknown": [.mile: 300]])
        let saved = JournalFile.load(from: url)
        #expect(saved.entries.map(\.bestEffortTimes) == [[.fiveK: 1500], [.mile: 400]])
    }
}
