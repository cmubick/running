//
//  ReplayRules.swift
//  TimeToBanana
//
//  The numbers behind the replay's side-scroller for each activity
//  (requirements 11.5): how steep the ground is drawn, how far apart the
//  flags go, how far over the cyclist leans and how fast the pedals turn.
//  Kept apart from the drawing so they can be tested.
//

import Foundation

/// How the cyclist sits: up on an easy spin, bent over faster, tucked at the top.
nonisolated enum RidePosture: Int, CaseIterable, Sendable {
    case upright, bent, tucked

    /// The torso's lean forward from straight up, in degrees.
    var leanDegrees: Double {
        switch self {
        case .upright: 28
        case .bent: 50
        case .tucked: 70
        }
    }

    /// The posture for a speed in meters per second.
    static func at(metersPerSecond speed: Double) -> RidePosture {
        let mph = speed * 3600 / Units.metersPerMile
        if mph >= Tuning.ridingTuckedMph { return .tucked }
        if mph >= Tuning.ridingBentMph { return .bent }
        return .upright
    }
}

nonisolated enum ReplayRules {
    /// How much steeper the ground is drawn than it really is, so the grade shows.
    /// Hikes are steeper still: the trail is the point.
    static func gradeScale(_ activity: Activity) -> Double {
        activity == .hike ? Tuning.hikeGradeScale : Tuning.gradeScale
    }

    /// A flag every this many miles or km: one each, unless the workout is long
    /// enough to crowd the 30 seconds (past 20), then every 5.
    static func flagEvery(totalMeters: Double, unit: DistanceUnit) -> Int {
        totalMeters / unit.meters > Tuning.crowdedFlags ? 5 : 1
    }

    /// Which crank position (of 8) the pedals are at, `frame` tenths of a second
    /// into the replay: turning with the cadence when Health has it, else with
    /// the speed. About one turn a second at 90 rpm; stopped, they don't turn.
    static func crankPosition(frame: Int, cadence: Double?, metersPerSecond speed: Double) -> Int {
        let rpm = cadence ?? speed * 9
        guard rpm > 5 else { return 0 }
        // 8 positions a turn, 10 frames a second: 90 rpm is about 1.1 turns a second.
        let step = rpm / 80
        return Int((Double(frame) * step).rounded(.down)) % 8
    }

    /// Speed in meters per second over the last minute up to `t`, from the
    /// distance stream (what the HUD shows too).
    static func recentSpeed(at t: Double, in distance: [TimedValue]) -> Double {
        let window = min(t, 60)
        guard window > 0, let now = RunAnalysis.value(at: t, in: distance),
              let before = RunAnalysis.value(at: t - window, in: distance) else { return 0 }
        return max(0, now - before) / window
    }

    // MARK: Music that follows the speed (requirements 11.6)

    /// Under this (meters a second) counts as stopped: the music goes calm.
    static let stoppedSpeed = 0.4

    /// The music's intensity, 0 (calm) to 3 (full), for each bar of a replay
    /// `replaySeconds` long whose bars are `barSeconds` each. Each bar looks at
    /// the stretch of the workout it plays over: its speed against the
    /// workout's usual speed (so the same pace is full-on for one runner and
    /// easy for another), or for hikes the climb. Stops are calm. The level moves
    /// one step a bar at most, so it builds and settles instead of jumping.
    static func musicLevels(_ details: RunDetails, bars: Int, barSeconds: Double, replaySeconds: Double) -> [Int] {
        guard bars > 0 else { return [] }
        let span = max(1, RunAnalysis.span(details))
        guard details.distance.count >= 2 else { return Array(repeating: Tuning.musicWithoutDistance, count: bars) }
        let activity = details.kind
        let elevation = activity == .hike ? RunAnalysis.smoothedElevation(details) : []
        var speeds: [Double] = []
        var grades: [Double?] = []
        for bar in 0..<bars {
            let t0 = min(span, Double(bar) * barSeconds / replaySeconds * span)
            let t1 = min(span, Double(bar + 1) * barSeconds / replaySeconds * span)
            let d0 = RunAnalysis.value(at: t0, in: details.distance) ?? 0
            let d1 = RunAnalysis.value(at: t1, in: details.distance) ?? d0
            speeds.append(t1 > t0 ? max(0, d1 - d0) / (t1 - t0) : 0)
            if d1 - d0 > 5, let a0 = RunAnalysis.value(at: d0, in: elevation),
               let a1 = RunAnalysis.value(at: d1, in: elevation) {
                grades.append((a1 - a0) / (d1 - d0))
            } else {
                grades.append(nil)
            }
        }
        let moving = speeds.filter { $0 >= stoppedSpeed }.sorted()
        let usual = moving.isEmpty ? 1 : moving[moving.count / 2]
        let bands = Tuning.musicBands(activity)
        var levels: [Int] = []
        for bar in 0..<bars {
            var target: Int
            if speeds[bar] < stoppedSpeed {
                target = 0
            } else if activity == .hike {
                // Hikes go by the climb: steeper is more intense.
                let grade = grades[bar] ?? 0
                target = bands.filter { grade >= $0 }.count
            } else {
                let ratio = speeds[bar] / usual
                target = bands.filter { ratio >= $0 }.count
            }
            if let last = levels.last { target = max(last - 1, min(last + 1, target)) }
            levels.append(target)
        }
        return levels
    }
}
