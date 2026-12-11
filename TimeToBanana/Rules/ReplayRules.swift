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
}
