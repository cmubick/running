//
//  ReplaySongsTests.swift
//  TimeToBananaTests
//

import Foundation
import Testing
@testable import TimeToBanana

struct ReplaySongsTests {
    @Test func everySongIsWrittenRight() {
        for song in ReplaySongs.all {
            #expect(Chiptune.problems(in: song).isEmpty, "\(Chiptune.problems(in: song))")
        }
    }

    @Test func replaysInARowGetDifferentSongs() {
        let first = ReplaySongs.song(.walk, replayNumber: 1)
        let second = ReplaySongs.song(.walk, replayNumber: 2)
        #expect(first.name != second.name)
        // Round the list again: the same song, in another key.
        let again = ReplaySongs.song(.walk, replayNumber: 3)
        #expect(again.name == first.name)
        #expect(again.sections[0].transpose != first.sections[0].transpose)
    }

    @Test func theActivityPicksTheSongs() {
        #expect(ReplaySongs.kind(.run, isRace: false) == .run)
        #expect(ReplaySongs.kind(.hike, isRace: false) == .walk)
        #expect(ReplaySongs.kind(.bike, isRace: false) == .ride)
        #expect(ReplaySongs.kind(.walk, isRace: true) == .race)
        // Walk songs are calm: slower, and never chugging.
        for song in ReplaySongs.songs(for: .walk) {
            #expect((100...120).contains(song.bpm))
            #expect(song.sections.allSatisfy { !$0.palmMuted })
        }
    }

    @Test func barsFollowTheirLevels() {
        let song = ReplaySongs.song(.run, replayNumber: 0)
        let levels = [3, 3, 0, 1, 2, 3, 0, 3, 3, 3]
        let arranged = ReplaySongs.arranged(song, levels: levels, kind: .run)
        // The intro, then one section a bar.
        #expect(arranged.sections.count == 1 + levels.count - 2)
        #expect(Chiptune.problems(in: arranged).isEmpty, "\(Chiptune.problems(in: arranged))")
        let calm = arranged.sections[1], full = arranged.sections[4]
        // Calm: no lead, a held bass note, a sparse beat. Full: as written.
        #expect(calm.lead == [". . . . . . . ."])
        #expect(calm.bass.first?.hasSuffix("- - - - - - -") == true)
        #expect(full.lead == [song.sections[1].lead[3]])
        #expect(full.drums == [song.sections[1].drums[3]])
        #expect(full.palmMuted)
    }

    @Test func racesLiftTheChorusSecondTimeRound() {
        let song = ReplaySongs.song(.race, replayNumber: 0)
        let arranged = ReplaySongs.arranged(song, levels: Array(repeating: 3, count: 2 + 32 + 8), kind: .race)
        let firstChorus = arranged.sections[1 + 8], secondChorus = arranged.sections[1 + 16 + 8]
        #expect(secondChorus.transpose == firstChorus.transpose + 1)
    }

    @Test func fillsTheReplay() {
        for kind in [ReplaySongs.Kind.run, .walk, .ride, .race] {
            for song in ReplaySongs.songs(for: kind) {
                let levels = Array(repeating: 2, count: ReplaySongs.bars(song, seconds: 30))
                let samples = ReplaySongs.render(ReplaySongs.arranged(song, levels: levels, kind: kind), seconds: 30)
                #expect(samples.count == Int(30 * Chiptune.sampleRate), "\(song.name)")
            }
        }
    }
}

struct MusicLevelTests {
    /// A workout with a sample every 10 s at these speeds, 60 s each.
    private func workout(_ speeds: [Double], activity: Activity = .run) -> RunDetails {
        var details = RunDetails(healthID: "m", start: Date(), durationSeconds: Double(speeds.count * 60), source: "W")
        details.activity = activity == .run ? nil : activity
        var meters = 0.0
        details.distance = [TimedValue(t: 0, v: 0)]
        for (minute, speed) in speeds.enumerated() {
            for step in 1...6 {
                meters += speed * 10
                details.distance.append(TimedValue(t: Double(minute * 60 + step * 10), v: meters))
            }
        }
        return details
    }

    @Test func fasterStretchesAreMoreIntense() {
        // Easy, then fast, then stopped, then easy.
        let details = workout(Array(repeating: 3, count: 10) + Array(repeating: 4, count: 10)
                              + Array(repeating: 0, count: 10) + Array(repeating: 3, count: 10))
        let levels = ReplayRules.musicLevels(details, bars: 40, barSeconds: 0.75, replaySeconds: 30)
        #expect(levels.count == 40)
        #expect(levels[15] > levels[5])
        #expect(levels[26] == 0)
        // One step a bar at most.
        #expect(zip(levels, levels.dropFirst()).allSatisfy { abs($0 - $1) <= 1 })
    }

    @Test func withoutDistanceTheMusicSitsInTheMiddle() {
        let details = RunDetails(healthID: "g", start: Date(), durationSeconds: 1800, source: "W")
        #expect(ReplayRules.musicLevels(details, bars: 5, barSeconds: 1, replaySeconds: 30) == Array(repeating: 2, count: 5))
    }
}
