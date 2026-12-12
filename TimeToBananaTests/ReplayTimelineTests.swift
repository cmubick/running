//
//  ReplayTimelineTests.swift
//  TimeToBananaTests
//
//  The replay's clock: holds at stops count toward its length (so the music
//  can be made long enough), and a ride only stops for the timer's pauses.
//

import Foundation
import Testing
@testable import TimeToBanana

struct ReplayTimelineTests {
    /// A ride at 6 m/s for 20 minutes, standing at a light from 300 s to 360 s.
    private func rideWithALight() -> RunDetails {
        var details = RunDetails(healthID: "r", start: Date(), durationSeconds: 1200, source: "Watch")
        details.activity = .bike
        var meters = 0.0
        for t in stride(from: 0.0, through: 1200, by: 10) {
            details.distance.append(TimedValue(t: t, v: meters))
            if !(300..<360).contains(t) { meters += 60 }
        }
        return details
    }

    @Test func aRideOnlyStopsForTheTimersPauses() {
        var details = rideWithALight()
        #expect(ReplayRules.stops(details).isEmpty)
        details.segments = [RunSegment(start: 800, end: 900, kind: "pause")]
        #expect(ReplayRules.stops(details).map(\.start) == [800])
        // A run still finds its stops from the distance.
        details.activity = nil
        details.segments = []
        #expect(ReplayRules.stops(details).count == 1)
    }

    @Test func holdsAddToTheLength() {
        let stops = [RunSegment(start: 300, end: 360, kind: "pause"), RunSegment(start: 600, end: 700, kind: "pause")]
        let timeline = ReplayTimeline(span: 1200, stops: stops, playSeconds: 30, holdSeconds: 2.4)
        // 30 s spread over the whole span, less the skipped stops, plus two holds.
        let moving = 30.0 * (1200 - 60 - 100) / 1200
        #expect(abs(timeline.totalSeconds - (moving + 4.8)) < 0.001)
        let plain = ReplayTimeline(span: 1200, stops: [], playSeconds: 30, holdSeconds: 2.4)
        #expect(abs(plain.totalSeconds - 30) < 0.001)
    }

    @Test func theClockHoldsThenSkipsTheStop() {
        let stops = [RunSegment(start: 300, end: 360, kind: "pause")]
        let timeline = ReplayTimeline(span: 1200, stops: stops, playSeconds: 30, holdSeconds: 2.4)
        // 300 s of workout is 7.5 s of playback.
        #expect(timeline.moment(at: 5).holdClock == nil)
        #expect(abs(timeline.moment(at: 5).workoutTime - 200) < 0.001)
        let holding = timeline.moment(at: 8.5)
        #expect(holding.workoutTime == 300)
        #expect(abs((holding.holdClock ?? -1) - 1) < 0.001)
        // After the hold, on from the end of the stop.
        let after = timeline.moment(at: 7.5 + 2.4 + 1)
        #expect(after.holdClock == nil)
        #expect(abs(after.workoutTime - 400) < 0.001)
        #expect(abs(timeline.moment(at: timeline.totalSeconds).workoutTime - 1200) < 0.001)
    }

    @Test func theSliderFindsTheClock() {
        let stops = [RunSegment(start: 300, end: 360, kind: "pause")]
        let timeline = ReplayTimeline(span: 1200, stops: stops, playSeconds: 30, holdSeconds: 2.4)
        for t in [0.0, 150, 299, 400, 1000, 1200] {
            #expect(abs(timeline.moment(at: timeline.clock(atWorkoutTime: t)).workoutTime - t) < 0.01)
        }
        // Inside a stop: the start of its hold.
        #expect(abs(timeline.clock(atWorkoutTime: 330) - 7.5) < 0.001)
    }

    @Test func musicFollowsTheTimeline() {
        let details = rideWithALight()
        let stops = [RunSegment(start: 600, end: 610, kind: "pause")]
        let timeline = ReplayTimeline(span: 1200, stops: stops, playSeconds: 30, holdSeconds: 2.4)
        let levels = ReplayRules.musicLevels(details, bars: 40, barSeconds: 1, replaySeconds: timeline.totalSeconds,
                                             timeline: timeline)
        #expect(levels.count == 40)
        // Holding at the pause (15 s to 17.4 s of playback) is calm.
        #expect(levels[16] < levels[10])
    }
}
