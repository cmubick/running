//
//  ReplaySongTests.swift
//  TimeToBananaTests
//

import Testing
@testable import TimeToBanana

struct ReplaySongTests {
    private func song(_ meters: Double, race: Bool = false, replay: Int = 1) -> ReplaySong {
        ReplaySong(meters: meters, isRace: race, seed: ReplaySong.seed(runID: "run-1", replayNumber: replay), seconds: 30)
    }

    @Test func fillsTheReplayWithoutClipping() {
        let samples = song(5000).render()
        #expect(samples.count == Int(30 * ReplaySong.sampleRate))
        #expect(samples.allSatisfy { abs($0) <= 1 })
        #expect(samples.contains { abs($0) > 0.1 })
    }

    @Test func theSameRunGetsADifferentSongNextTime() {
        #expect(song(5000, replay: 1).render() != song(5000, replay: 2).render())
        #expect(song(5000, replay: 3).render() == song(5000, replay: 3).render())
    }

    @Test func shortRunsAreFasterAndRacesFasterStill() {
        #expect(song(5000).tempo > song(21000).tempo)
        #expect(song(5000, race: true).tempo > song(5000).tempo)
        #expect(song(30000).hasKeyChange && !song(5000).hasKeyChange)
    }
}
