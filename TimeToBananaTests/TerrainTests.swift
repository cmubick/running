//
//  TerrainTests.swift
//  TimeToBananaTests
//

import Testing
@testable import TimeToBanana

struct TerrainTests {
    private func counts(building: Int, road: Int, green: Int = 0, land: Int = 0) -> TerrainCounts {
        var c = TerrainCounts()
        c.building = building; c.road = road; c.green = green; c.land = land
        return c
    }

    @Test func aTownOfHousesIsNotACity() {
        // Houses with yards and streets: plenty of buildings, but not packed solid.
        let near = counts(building: 35, road: 30, green: 10, land: 25)
        #expect(TerrainCounts.terrain(near: near, wide: near) == .suburb)
    }

    @Test func oneDenseBlockInATownIsAMainStreet() {
        let near = counts(building: 60, road: 30, land: 10)
        let wide = counts(building: 35, road: 30, green: 10, land: 25)
        #expect(TerrainCounts.terrain(near: near, wide: wide) == .downtown)
    }

    @Test func onlySolidBuildingsAllAroundAreACity() {
        let dense = counts(building: 70, road: 30)
        #expect(TerrainCounts.terrain(near: dense, wide: dense) == .city)
        let wideTown = counts(building: 40, road: 30, green: 10, land: 20)
        #expect(TerrainCounts.terrain(near: dense, wide: wideTown) == .downtown)
    }
}
