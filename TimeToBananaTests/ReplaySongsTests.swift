//
//  ReplaySongsTests.swift
//  TimeToBananaTests
//

import Testing
@testable import TimeToBanana

struct ReplaySongsTests {
    @Test func everySongIsWrittenRight() {
        for song in ReplaySongs.all {
            #expect(Chiptune.problems(in: song).isEmpty, "\(Chiptune.problems(in: song))")
        }
    }

    @Test func replaysInARowGetDifferentSongs() {
        let first = ReplaySongs.song(meters: 5000, isRace: false, replayNumber: 1)
        let second = ReplaySongs.song(meters: 5000, isRace: false, replayNumber: 2)
        #expect(first.name != second.name)
        // Round the list again: the same song, in another key.
        let again = ReplaySongs.song(meters: 5000, isRace: false, replayNumber: 3)
        #expect(again.name == first.name)
        #expect(again.sections[0].transpose != first.sections[0].transpose)
    }

    @Test func theKindOfRunPicksTheSongs() {
        #expect(ReplaySongs.kind(meters: 5000, isRace: false) == .short)
        #expect(ReplaySongs.kind(meters: 10000, isRace: false) == .medium)
        #expect(ReplaySongs.kind(meters: 30000, isRace: false) == .long)
        #expect(ReplaySongs.kind(meters: 5000, isRace: true) == .race)
        let long = ReplaySongs.song(meters: 30000, isRace: false, replayNumber: 0)
        #expect(long.sections[3].transpose == long.sections[2].transpose + 2)
    }

    @Test func fillsTheReplay() {
        for kind in [ReplaySongs.Kind.short, .medium, .long, .race] {
            for song in ReplaySongs.songs(for: kind) {
                var full = song
                full.sections.append(song.sections[2])
                let samples = ReplaySongs.render(full, seconds: 30)
                #expect(samples.count == Int(30 * Chiptune.sampleRate), "\(song.name)")
            }
        }
    }
}
