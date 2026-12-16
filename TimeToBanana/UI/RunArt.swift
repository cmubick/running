//
//  RunArt.swift
//  TimeToBanana
//
//  Pictures of a run: an 8-bit map (Apple's map, shrunk to a few dozen pixels
//  and squeezed into the app's palette) with the route drawn over it, and
//  chunky pixel charts for pace, heart rate and elevation.
//

import CoreGraphics
import MapKit
import UIKit

enum RunArt {
    // MARK: Map

    /// Where the route sits in a picture `width` x `height`: lat/lon to pixel.
    struct Projection {
        /// The whole canvas's edges, so a map of `region` lines up with every pixel.
        let minLat, maxLat, minLon, maxLon: Double
        let width, height: Int

        /// Room kept clear on each side, in pixels: the route fits inside the rest.
        struct Insets: Equatable {
            var left = 0, right = 0, top = 0, bottom = 0
            static func all(_ n: Int) -> Insets { Insets(left: n, right: n, top: n, bottom: n) }
        }

        init?(_ route: [RoutePoint], width: Int, height: Int, padding: Int = 4) {
            self.init(route, width: width, height: height, insets: .all(padding))
        }

        init?(_ route: [RoutePoint], width: Int, height: Int, insets: Insets) {
            guard let first = route.first, width > 1, height > 1 else { return nil }
            var minLat = first.latitude, maxLat = first.latitude, minLon = first.longitude, maxLon = first.longitude
            for point in route {
                minLat = min(minLat, point.latitude); maxLat = max(maxLat, point.latitude)
                minLon = min(minLon, point.longitude); maxLon = max(maxLon, point.longitude)
            }
            // The box the route fits in; never squeezed to nothing on a small screen.
            let boxWidth = Double(max(8, width - insets.left - insets.right - 1))
            let boxHeight = Double(max(8, height - insets.top - insets.bottom - 1))
            let left = Double(min(insets.left, width - 1)), bottom = Double(min(insets.bottom, height - 1))
            // Keep the shape true: one scale for both directions, the larger the route needs.
            let midLat = (minLat + maxLat) / 2
            let lonScale = cos(midLat * .pi / 180)
            let spanLat = max(maxLat - minLat, 0.0005)
            let spanLon = max((maxLon - minLon) * lonScale, 0.0005)
            let degreesPerPixel = max(spanLat / boxHeight, spanLon / boxWidth)
            // The route's middle at the box's middle, then out to the canvas edges.
            let midLon = (minLon + maxLon) / 2
            self.minLat = midLat - (bottom + boxHeight / 2) * degreesPerPixel
            self.maxLat = self.minLat + Double(height - 1) * degreesPerPixel
            self.minLon = midLon - (left + boxWidth / 2) * degreesPerPixel / lonScale
            self.maxLon = self.minLon + Double(width - 1) * degreesPerPixel / lonScale
            self.width = width
            self.height = height
        }

        /// Pixel, y counting up from the bottom like PixelCanvas.
        func pixel(_ latitude: Double, _ longitude: Double) -> (Int, Int) {
            let (x, y) = precisePixel(latitude, longitude)
            return (Int(x.rounded()), Int(y.rounded()))
        }

        func precisePixel(_ latitude: Double, _ longitude: Double) -> (Double, Double) {
            let x = (longitude - minLon) / (maxLon - minLon) * Double(width - 1)
            let y = (latitude - minLat) / (maxLat - minLat) * Double(height - 1)
            return (x, y)
        }

        /// The whole canvas: pixel centers run edge to edge, plus half a pixel each side.
        var region: MKCoordinateRegion {
            let latPerPixel = (maxLat - minLat) / Double(height - 1)
            let lonPerPixel = (maxLon - minLon) / Double(width - 1)
            return MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2),
                                      span: MKCoordinateSpan(latitudeDelta: latPerPixel * Double(height),
                                                             longitudeDelta: lonPerPixel * Double(width)))
        }
    }

    /// Map colors: Apple's map squeezed into these.
    static let mapPalette: [PixelColor] = [
        PixelColor(0x2C7C3C), PixelColor(0x58A848), PixelColor(0x9CCC6C),   // parks and grass
        PixelColor(0x3C78C8), PixelColor(0x78A8E8),                          // water
        PixelColor(0xE8E0D0), PixelColor(0xC8C0B0), PixelColor(0xFCFCFC),   // land and roads
        PixelColor(0xA89C8C), PixelColor(0x8C8474), PixelColor(0xF8D878),   // buildings, highways
    ]

    /// Apple's map of the route's area as a clear picture, `pointsPerPixel` points
    /// for each projection pixel, and what kind of place each route point passes
    /// through. Worked out on the phone from the map's own colors (green parks,
    /// blue water, gray buildings, white streets), so the route itself is never
    /// sent anywhere new: Apple only sees the map area, as for any map in the app.
    /// Nil offline.
    static func mapSnapshot(_ projection: Projection, route: [RoutePoint],
                            pointsPerPixel: Int) async -> (image: UIImage, terrain: [Terrain])? {
        let options = MKMapSnapshotter.Options()
        options.region = projection.region
        options.size = CGSize(width: projection.width * pointsPerPixel, height: projection.height * pointsPerPixel)
        options.scale = 2
        options.pointOfInterestFilter = .excludingAll
        options.showsBuildings = true
        options.traitCollection = UITraitCollection(userInterfaceStyle: .light)
        guard let snapshot = try? await MKMapSnapshotter(options: options).start(),
              let image = snapshot.image.cgImage else { return nil }
        // Read the full-size map once to classify around each point. Radii were
        // tuned at 4 image pixels per projection pixel; scale them to this image.
        let width = image.width, height = image.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(data: &bytes, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return (snapshot.image, []) }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let k = Double(width) / Double(projection.width) / 4
        func scaled(_ n: Int) -> Int { max(1, Int((Double(n) * k).rounded())) }
        let sx = Double(width) / Double(projection.width), sy = Double(height) / Double(projection.height)
        let terrain = route.map { point -> Terrain in
            let (px, py) = projection.precisePixel(point.latitude, point.longitude)
            let cx = Int(px * sx), cy = height - 1 - Int(py * sy)
            func counts(radius: Int, step: Int) -> TerrainCounts {
                var counts = TerrainCounts()
                for y in stride(from: cy - radius, through: cy + radius, by: step) where y >= 0 && y < height {
                    for x in stride(from: cx - radius, through: cx + radius, by: step) where x >= 0 && x < width {
                        let i = (y * width + x) * 4
                        counts.add(r: bytes[i], g: bytes[i + 1], b: bytes[i + 2])
                    }
                }
                return counts
            }
            // Close by for what's beside the path, and a wider look so one dense block
            // doesn't turn a small town into a city.
            return TerrainCounts.terrain(near: counts(radius: scaled(14), step: scaled(2)),
                                        wide: counts(radius: scaled(48), step: scaled(4)))
        }
        return (snapshot.image, Terrain.smoothed(terrain))
    }

    /// Apple's map of the route's area, as a pixel picture. Nil offline.
    static func mapBackground(_ projection: Projection) async -> PixelCanvas? {
        let options = MKMapSnapshotter.Options()
        options.region = projection.region
        options.size = CGSize(width: projection.width * 4, height: projection.height * 4)
        options.scale = 1
        options.pointOfInterestFilter = .excludingAll
        options.showsBuildings = false
        guard let snapshot = try? await MKMapSnapshotter(options: options).start(),
              let image = snapshot.image.cgImage else { return nil }
        return pixelate(image, width: projection.width, height: projection.height)
    }

    /// Shrinks a picture to `width` x `height`, then snaps every pixel to the map palette.
    static func pixelate(_ image: CGImage, width: Int, height: Int) -> PixelCanvas? {
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(data: &bytes, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.interpolationQuality = .medium
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        var canvas = PixelCanvas(width: width, height: height)
        for row in 0..<height {
            for x in 0..<width {
                let i = (row * width + x) * 4
                let color = nearest(r: bytes[i], g: bytes[i + 1], b: bytes[i + 2])
                // Context rows run top-down; canvas y counts up.
                canvas.set(x, height - 1 - row, color)
            }
        }
        return canvas
    }

    static func nearest(r: UInt8, g: UInt8, b: UInt8) -> PixelColor {
        var best = mapPalette[0]
        var bestDistance = Int.max
        for color in mapPalette {
            let dr = Int(color.r) - Int(r), dg = Int(color.g) - Int(g), db = Int(color.b) - Int(b)
            let distance = dr * dr * 3 + dg * dg * 4 + db * db * 2
            if distance < bestDistance { bestDistance = distance; best = color }
        }
        return best
    }

    /// The map with the route drawn on: a dark-edged yellow line, a green start
    /// and a checkered finish. With no background, plain grass.
    static func map(_ route: [RoutePoint], projection: Projection, background: PixelCanvas?,
                    upTo progress: Double = 1) -> PixelCanvas {
        var canvas = background ?? PixelCanvas(width: projection.width, height: projection.height, fill: PixelColor(0x58A848))
        let points = route.map { projection.pixel($0.latitude, $0.longitude) }
        let shown = Int((Double(points.count) * max(0, min(1, progress))).rounded())
        func line(_ a: (Int, Int), _ b: (Int, Int), _ color: PixelColor, thick: Bool) {
            let steps = max(abs(b.0 - a.0), abs(b.1 - a.1), 1)
            for s in 0...steps {
                let x = a.0 + (b.0 - a.0) * s / steps, y = a.1 + (b.1 - a.1) * s / steps
                canvas.set(x, y, color)
                if thick {
                    canvas.set(x + 1, y, color); canvas.set(x, y + 1, color)
                    canvas.set(x - 1, y, color); canvas.set(x, y - 1, color)
                }
            }
        }
        // The outline first, then the bright line on top.
        for pass in 0..<2 {
            for index in stride(from: 1, to: max(1, shown), by: 1) {
                line(points[index - 1], points[index], pass == 0 ? Palette.black : Palette.banana, thick: pass == 0)
            }
        }
        if let start = points.first {
            canvas.fill(x: start.0 - 1, y: start.1 - 1, width: 3, height: 3, Palette.black)
            canvas.set(start.0, start.1, Palette.green)
        }
        if progress >= 1, let finish = points.last {
            for dy in -2...1 {
                for dx in -2...1 { canvas.set(finish.0 + dx, finish.1 + dy, (dx + dy) % 2 == 0 ? Palette.white : Palette.black) }
            }
        }
        return canvas
    }

    // MARK: Charts

    /// A bar chart: one bar per column, scaled between the values' low and high.
    /// `invert` puts small values high (for pace, where lower is faster).
    static func bars(_ values: [Double], width: Int, height: Int, color: PixelColor, invert: Bool = false,
                     highlight: Int? = nil) -> PixelCanvas {
        var canvas = PixelCanvas(width: width, height: height)
        guard !values.isEmpty else { return canvas }
        let columns = resample(values, to: width)
        guard let low = columns.min(), let high = columns.max() else { return canvas }
        let span = max(high - low, 0.0001)
        for (x, value) in columns.enumerated() {
            var fraction = (value - low) / span
            if invert { fraction = 1 - fraction }
            let barHeight = max(1, Int((0.15 + 0.85 * fraction) * Double(height - 1)))
            let shade = x == highlight ? Palette.white : color
            canvas.fill(x: x, y: 0, width: 1, height: barHeight, shade)
            canvas.set(x, barHeight - 1, shade.lighter(0.4))
        }
        return canvas
    }

    /// Averages values into `count` buckets.
    static func resample(_ values: [Double], to count: Int) -> [Double] {
        guard !values.isEmpty, count > 0 else { return [] }
        return (0..<count).map { bucket in
            let from = bucket * values.count / count
            let to = max(from + 1, (bucket + 1) * values.count / count)
            let slice = values[from..<min(to, values.count)]
            return slice.reduce(0, +) / Double(slice.count)
        }
    }

    /// Pace through the run, seconds per `unit`, smoothed over a minute.
    static func paceSeries(_ details: RunDetails, unit: DistanceUnit) -> [Double] {
        let points = details.distance
        guard points.count >= 3 else { return [] }
        var values: [Double] = []
        var j = 0
        for i in 1..<points.count {
            while j < i && points[i].t - points[j].t > 60 { j += 1 }
            let meters = points[i].v - points[j].v, seconds = points[i].t - points[j].t
            if meters > 1, seconds > 0 { values.append(seconds / (meters / unit.meters)) }
        }
        return values
    }
}

/// What kind of place a stretch of the run went through, for the replay's scenery.
nonisolated enum Terrain: Equatable, Sendable {
    case park, water, city, downtown, suburb, open

    var name: String {
        switch self {
        case .park: "PARK"
        case .water: "RIVER"
        case .city: "CITY"
        case .downtown: "MAIN ST"
        case .suburb: "TOWN"
        case .open: "OPEN"
        }
    }

    /// A single odd reading between two of the same is probably noise.
    static func smoothed(_ values: [Terrain]) -> [Terrain] {
        guard values.count > 4 else { return values }
        var out = values
        let window = 4
        for i in values.indices {
            let from = max(0, i - window), to = min(values.count - 1, i + window)
            var tally: [Terrain: Int] = [:]
            for value in values[from...to] { tally[value, default: 0] += 1 }
            out[i] = tally.max { $0.value < $1.value }?.key ?? values[i]
        }
        return out
    }
}

nonisolated extension Terrain: Hashable {}

/// Tallies of map colors around a point.
nonisolated struct TerrainCounts: Sendable {
    var green = 0, water = 0, building = 0, road = 0, land = 0
    var total: Int { green + water + building + road + land }

    mutating func add(r: UInt8, g: UInt8, b: UInt8) {
        let r = Int(r), g = Int(g), b = Int(b)
        let brightest = max(r, g, b), darkest = min(r, g, b)
        if b > r + 18 && b >= g { water += 1 }
        else if g > r + 8 && g > b + 4 { green += 1 }
        else if darkest > 246 { road += 1 }
        else if brightest - darkest < 10 && brightest < 238 { building += 1 }
        else { land += 1 }
    }

    func share(_ count: Int) -> Double { Double(count) / Double(max(total, 1)) }

    /// What the path itself ran through, from the colors close by.
    var terrain: Terrain {
        if share(water) > 0.3 { return .water }
        if share(green) > 0.3 { return .park }
        if share(road) > 0.12 || share(building) > 0.08 { return .suburb }
        return share(green) > 0.12 ? .park : .open
    }

    /// The flat map can't tell a house from a tower, so built-up places are houses
    /// unless the buildings are packed solid, close by and all around. Big-city
    /// towers need that over a wide area too; a few packed blocks are a main street.
    static func terrain(near: TerrainCounts, wide: TerrainCounts) -> Terrain {
        let base = near.terrain
        guard base == .suburb else { return base }
        if near.share(near.building) > 0.55 && wide.share(wide.building) > 0.5 && wide.share(wide.green) < 0.08 { return .city }
        if near.share(near.building) > 0.4 && wide.share(wide.building) > 0.3 { return .downtown }
        return .suburb
    }
}
