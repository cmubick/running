//
//  ReplayTerrainTests.swift
//  TimeToBananaTests
//

import Foundation
import Testing
@testable import TimeToBanana

struct ReplayTerrainTests {
    /// A run at 3 m/s with a sample every 10 s, standing still from 300 s to 360 s.
    private func runWithAStop() -> RunDetails {
        var details = RunDetails(healthID: "x", start: Date(), durationSeconds: 1200, source: "Watch")
        var meters = 0.0
        for t in stride(from: 0.0, through: 1260, by: 10) {
            details.distance.append(TimedValue(t: t, v: meters))
            if !(300..<360).contains(t) { meters += 30 }
        }
        return details
    }

    @Test func aStopIsFoundWithoutTheWatchsPauses() {
        let pauses = RunAnalysis.pauses(runWithAStop())
        #expect(pauses.count == 1)
        #expect(pauses.first.map { $0.start == 300 && $0.end == 360 } == true)
    }

    @Test func theWatchsPausesWinAndArentWatchSegments() {
        var details = runWithAStop()
        details.segments = [RunSegment(start: 500, end: 530, kind: "pause"), RunSegment(start: 0, end: 600, kind: "lap")]
        #expect(RunAnalysis.pauses(details).map(\.start) == [500])
        #expect(RunAnalysis.segmentDistances(details).count == 1)
    }

    @Test func theReplayCoversPauses() {
        #expect(RunAnalysis.span(runWithAStop()) == 1260)
    }

    @Test func gradeTellsGentleFromSteep() {
        // Flat, then 3% for 300 m, then 12% for 200 m.
        var elevation: [TimedValue] = []
        for m in stride(from: 0.0, through: 1000, by: 5) {
            let altitude = m < 300 ? 10 : m < 600 ? 10 + (m - 300) * 0.03 : m < 800 ? 19 + (m - 600) * 0.12 : 43
            elevation.append(TimedValue(t: m, v: altitude))
        }
        #expect(abs(RunAnalysis.grade(at: 150, in: elevation)) < 0.005)
        #expect(abs(RunAnalysis.grade(at: 450, in: elevation) - 0.03) < 0.005)
        #expect(abs(RunAnalysis.grade(at: 700, in: elevation) - 0.12) < 0.005)
    }
}
