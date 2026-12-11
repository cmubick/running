//
//  ReplayActivityTests.swift
//  TimeToBananaTests
//
//  The replay for walks, hikes and rides (requirements 11.5): posture, pedals,
//  flags, grade, and every new figure drawing in every state.
//

import Foundation
import Testing
@testable import TimeToBanana

struct ReplayRulesTests {
    private func mph(_ value: Double) -> Double { value * Units.metersPerMile / 3600 }

    @Test func theCyclistLeansWithTheSpeed() {
        #expect(RidePosture.at(metersPerSecond: mph(9)) == .upright)
        #expect(RidePosture.at(metersPerSecond: mph(15)) == .bent)
        #expect(RidePosture.at(metersPerSecond: mph(24)) == .tucked)
        #expect(RidePosture.upright.leanDegrees < RidePosture.bent.leanDegrees)
    }

    @Test func pedalsFollowCadenceElseSpeed() {
        // Stopped: the pedals stay put.
        #expect(ReplayRules.crankPosition(frame: 37, cadence: 0, metersPerSecond: 0) == 0)
        // Faster cadence, further round in the same time.
        let slow = (0..<20).map { ReplayRules.crankPosition(frame: $0, cadence: 40, metersPerSecond: 0) }
        let fast = (0..<20).map { ReplayRules.crankPosition(frame: $0, cadence: 100, metersPerSecond: 0) }
        #expect(Set(fast).count > Set(slow).count || fast != slow)
        #expect((0..<100).allSatisfy { (0..<8).contains(ReplayRules.crankPosition(frame: $0, cadence: nil, metersPerSecond: 8)) })
    }

    @Test func longWorkoutsSpaceTheirFlags() {
        #expect(ReplayRules.flagEvery(totalMeters: 10 * Units.metersPerMile, unit: .miles) == 1)
        #expect(ReplayRules.flagEvery(totalMeters: 40 * Units.metersPerMile, unit: .miles) == 5)
        #expect(ReplayRules.flagEvery(totalMeters: 30000, unit: .kilometers) == 5)
    }

    @Test func hikesAreDrawnSteeper() {
        #expect(ReplayRules.gradeScale(.hike) > ReplayRules.gradeScale(.run))
        #expect(ReplayRules.gradeScale(.walk) == ReplayRules.gradeScale(.run))
    }

    @Test func recentSpeed() {
        let distance = (0...20).map { TimedValue(t: Double($0) * 10, v: Double($0) * 50) }
        #expect(abs(ReplayRules.recentSpeed(at: 120, in: distance) - 5) < 0.001)
        #expect(ReplayRules.recentSpeed(at: 0, in: distance) == 0)
    }
}

@MainActor
struct ActivityArtTests {
    @Test func everyFigureDraws() {
        let look = RunnerLook.presets[0]
        let outfit = Outfit(head: .cap)
        for gait in [SideGait.run, .walk, .hike, .stand, .standHike] {
            for frame in 0..<6 {
                let canvas = RunnerSideArt.canvas(look: look, outfit: outfit, frame: frame, gait: gait)
                #expect(canvas.width == RunnerSideArt.width + 2 && canvas.height == RunnerSideArt.height + 2)
            }
        }
        for posture in RidePosture.allCases {
            for crank in 0..<8 {
                for footDown in [false, true] {
                    for bike in [CyclistArt.Bike.road, .stationary] {
                        let canvas = CyclistArt.canvas(look: look, outfit: outfit, posture: posture, crank: crank,
                                                       footDown: footDown, bike: bike)
                        #expect(canvas.width == CyclistArt.width + 2 && canvas.height == CyclistArt.height + 2)
                    }
                }
            }
        }
    }

    @Test func theHelmetIsAlwaysOn() {
        var look = RunnerLook.presets[0]
        look.hatColor = .yellow
        let helmet = PixelColor(look.hatColor)
        for posture in RidePosture.allCases {
            let canvas = CyclistArt.canvas(look: look, outfit: Outfit(head: .none), posture: posture, crank: 0)
            let found = (0..<canvas.width).contains { x in (0..<canvas.height).contains { y in canvas.pixel(x, y) == helmet } }
            #expect(found)
        }
    }

    @Test func gymAndTrailDraw() {
        let room = GymArt.room(width: 120, height: 90, floorHeight: 10)
        #expect(room.width == 120 && room.height == 90)
        for small in [false, true] {
            _ = GymArt.treadmill(length: 30, frame: 3, moving: true, small: small)
        }
        var canvas = PixelCanvas(width: 80, height: 50)
        for terrain in [Terrain.park, .water, .open, .city] {
            for x in 0..<80 {
                TrailArt.drawMountains(into: &canvas, x: x, world: x, ground: 18)
                TrailArt.draw(terrain, into: &canvas, x: x, world: x * 3, ground: 14)
            }
        }
        #expect((0..<200).contains { TrailArt.skyline(at: $0).height > 0 })
        #expect(TrailArt.boulder.allSatisfy { $0.count == TrailArt.boulder[0].count })
    }
}
