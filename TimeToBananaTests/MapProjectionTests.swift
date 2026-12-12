//
//  MapProjectionTests.swift
//  TimeToBananaTests
//

import Foundation
import Testing
import MapKit
import CoreLocation
@testable import TimeToBanana

@MainActor
struct MapProjectionTests {
    /// A route about 1 km square in Portland.
    private let route = [
        RoutePoint(t: 0, latitude: 45.50, longitude: -122.66),
        RoutePoint(t: 1, latitude: 45.51, longitude: -122.65),
        RoutePoint(t: 2, latitude: 45.505, longitude: -122.64),
    ]

    @Test func routeStaysOutOfTheInsets() throws {
        let insets = RunArt.Projection.Insets(left: 6, right: 6, top: 6, bottom: 40)
        let projection = try #require(RunArt.Projection(route, width: 120, height: 160, insets: insets))
        for point in route {
            let (x, y) = projection.pixel(point.latitude, point.longitude)
            #expect(x >= 6 && x <= 120 - 1 - 6)
            #expect(y >= 40 && y <= 160 - 1 - 6)
        }
    }

    @Test func routeFillsTheBoxOneWay() throws {
        let projection = try #require(RunArt.Projection(route, width: 200, height: 100, insets: .all(4)))
        let ys = route.map { projection.pixel($0.latitude, $0.longitude).1 }
        // Taller than wide in this box: it reaches both the top and bottom insets.
        #expect(ys.min() == 4)
        #expect(ys.max() == 100 - 1 - 4)
    }

    @Test func regionCoversTheWholeCanvas() throws {
        let projection = try #require(RunArt.Projection(route, width: 120, height: 160, insets: .all(6)))
        let region = projection.region
        #expect(region.center.latitude - region.span.latitudeDelta / 2 < projection.minLat)
        #expect(region.center.latitude + region.span.latitudeDelta / 2 > projection.maxLat)
    }
}
