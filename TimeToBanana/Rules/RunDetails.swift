//
//  RunDetails.swift
//  TimeToBanana
//
//  Everything Apple Health has about one run: the route, the distance as it
//  built up, heart rate, cadence, power, stride, vertical oscillation, ground
//  contact time, energy and the workout's own metadata. Kept whole, one file
//  per run, so later versions can show more without re-importing. Plus the
//  analysis the app shows now: splits, best efforts (the fastest mile, 5K and
//  so on anywhere inside the run), elevation gain and averages.
//
//  Saved field names are part of users' data: never rename one.
//

import Foundation

/// A value at a moment, seconds from the start of the run.
nonisolated struct TimedValue: Codable, Equatable, Sendable {
    var t: Double
    var v: Double
}

nonisolated struct RoutePoint: Codable, Equatable, Sendable {
    var t: Double
    var latitude: Double
    var longitude: Double
    var altitude: Double?
    var horizontalAccuracy: Double?
}

nonisolated struct RunDetails: Codable, Equatable, Sendable {
    var healthID: String
    var start: Date
    var durationSeconds: Double
    var source: String

    /// Cumulative meters at each moment (from Health's distance samples).
    var distance: [TimedValue] = []
    var route: [RoutePoint] = []
    var heartRate: [TimedValue] = []
    /// Steps per minute.
    var cadence: [TimedValue] = []
    /// Watts.
    var power: [TimedValue] = []
    /// Meters per second, as the watch measured it.
    var speed: [TimedValue] = []
    /// Meters.
    var strideLength: [TimedValue] = []
    /// Centimeters.
    var verticalOscillation: [TimedValue] = []
    /// Milliseconds.
    var groundContactTime: [TimedValue] = []
    var activeEnergyKilocalories: Double?
    /// Everything in the workout's metadata, as text (indoor, weather, elevation...).
    var metadata: [String: String] = [:]

    /// An outdoor run saved without its GPS route. The Watch saves a workout
    /// first and its route a little later, so a sync can land in between; these
    /// get asked for again.
    var isMissingRoute: Bool {
        route.isEmpty && metadata["HKIndoorWorkout"] != "1"
    }
    /// The workout's own total distance. The distance stream is scaled to it, so
    /// extra samples (say, from the phone as well as the watch) can't inflate a run.
    var workoutMeters: Double?
    /// Segments and laps the runner marked on the watch, as they were (not miles).
    var segments: [RunSegment] = []
    /// Bumped when the importer changes what it saves, so older files are fetched again.
    var formatVersion: Int?
    /// Run, walk, hike or bike. Missing in files saved before walks, hikes and
    /// rides came in: those are runs. For rides, `cadence` is pedal turns a minute,
    /// `power` and `speed` are the bike's.
    var activity: Activity?

    var kind: Activity { activity ?? .run }

    /// A treadmill or stationary bike, from the workout's indoor flag.
    var isIndoors: Bool { metadata["HKIndoorWorkout"] == "1" }

    static let currentFormat = 2

    var totalMeters: Double { workoutMeters ?? distance.last?.v ?? 0 }

    init(healthID: String, start: Date, durationSeconds: Double, source: String, distance: [TimedValue] = []) {
        self.healthID = healthID
        self.start = start
        self.durationSeconds = durationSeconds
        self.source = source
        self.distance = distance
    }

    // Decoding by hand so files saved by older versions, missing newer fields,
    // still load. Every field added later must be read with decodeIfPresent.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        healthID = try c.decode(String.self, forKey: .healthID)
        start = try c.decode(Date.self, forKey: .start)
        durationSeconds = try c.decode(Double.self, forKey: .durationSeconds)
        source = (try? c.decodeIfPresent(String.self, forKey: .source)) ?? ""
        distance = (try? c.decodeIfPresent([TimedValue].self, forKey: .distance)) ?? []
        route = (try? c.decodeIfPresent([RoutePoint].self, forKey: .route)) ?? []
        heartRate = (try? c.decodeIfPresent([TimedValue].self, forKey: .heartRate)) ?? []
        cadence = (try? c.decodeIfPresent([TimedValue].self, forKey: .cadence)) ?? []
        power = (try? c.decodeIfPresent([TimedValue].self, forKey: .power)) ?? []
        speed = (try? c.decodeIfPresent([TimedValue].self, forKey: .speed)) ?? []
        strideLength = (try? c.decodeIfPresent([TimedValue].self, forKey: .strideLength)) ?? []
        verticalOscillation = (try? c.decodeIfPresent([TimedValue].self, forKey: .verticalOscillation)) ?? []
        groundContactTime = (try? c.decodeIfPresent([TimedValue].self, forKey: .groundContactTime)) ?? []
        activeEnergyKilocalories = try? c.decodeIfPresent(Double.self, forKey: .activeEnergyKilocalories)
        metadata = (try? c.decodeIfPresent([String: String].self, forKey: .metadata)) ?? [:]
        workoutMeters = try? c.decodeIfPresent(Double.self, forKey: .workoutMeters)
        segments = (try? c.decodeIfPresent([RunSegment].self, forKey: .segments)) ?? []
        formatVersion = try? c.decodeIfPresent(Int.self, forKey: .formatVersion)
        activity = try? c.decodeIfPresent(Activity.self, forKey: .activity)
    }
}

/// A segment or lap marked on the watch: seconds from the start.
nonisolated struct RunSegment: Codable, Equatable, Sendable {
    var start: Double
    var end: Double
    /// "segment" or "lap".
    var kind: String
}

/// One split: a mile or a kilometer.
nonisolated struct Split: Equatable, Sendable {
    var index: Int
    /// Meters in this split (the last one is usually short).
    var meters: Double
    var seconds: Double
    var averageHeartRate: Double?
    var elevationChange: Double?

    /// Seconds per full unit.
    func pace(_ unit: DistanceUnit) -> Double { seconds / (meters / unit.meters) }
}

nonisolated enum RunAnalysis {
    /// Bump when `bestEfforts` changes, so workouts already imported are worked out
    /// again (once, in the background: see SavedDetailsCheck).
    static let version = 1

    /// A distance stream scaled so it ends at the workout's own total. If the
    /// samples added up to much more or less (two devices both counting, or gaps),
    /// the shape is kept but the length is the workout's.
    static func normalized(_ distance: [TimedValue], toTotal total: Double?) -> [TimedValue] {
        guard let total, total > 0, let last = distance.last?.v, last > 0,
              abs(last - total) / total > 0.01 else { return distance }
        let scale = total / last
        return distance.map { TimedValue(t: $0.t, v: $0.v * scale) }
    }

    /// The distance covered in each watch segment.
    static func segmentDistances(_ details: RunDetails) -> [(segment: RunSegment, meters: Double)] {
        details.segments.filter { $0.kind != "pause" }.compactMap { segment in
            guard let a = value(at: segment.start, in: details.distance),
                  let b = value(at: segment.end, in: details.distance) else { return nil }
            return (segment, max(0, b - a))
        }
    }

    /// The time at which the run reached `meters`, interpolating between samples.
    static func time(at meters: Double, in distance: [TimedValue]) -> Double? {
        guard let last = distance.last, meters <= last.v else { return nil }
        guard let index = distance.firstIndex(where: { $0.v >= meters }) else { return nil }
        if index == 0 { return distance[0].t }
        let a = distance[index - 1], b = distance[index]
        guard b.v > a.v else { return b.t }
        return a.t + (b.t - a.t) * (meters - a.v) / (b.v - a.v)
    }

    /// Mile or kilometer splits.
    static func splits(_ details: RunDetails, unit: DistanceUnit) -> [Split] {
        let total = details.totalMeters
        guard total > 0 else { return [] }
        var splits: [Split] = []
        var start = 0.0
        var startTime = 0.0
        var index = 1
        while start < total - 1 {
            let end = min(total, start + unit.meters)
            guard let endTime = time(at: end, in: details.distance) else { break }
            let hr = average(details.heartRate, from: startTime, to: endTime)
            let elevation = elevationChange(details.route, from: startTime, to: endTime)
            splits.append(Split(index: index, meters: end - start, seconds: endTime - startTime,
                                averageHeartRate: hr, elevationChange: elevation))
            start = end
            startTime = endTime
            index += 1
        }
        return splits
    }

    /// The fastest time for `meters` anywhere in the run (a sliding window over the
    /// distance samples), or nil if the run is shorter.
    static func bestEffort(meters: Double, in distance: [TimedValue]) -> Double? {
        guard let last = distance.last, last.v >= meters, distance.count >= 2 else { return nil }
        var best: Double?
        // For each sample as a start, find when the run had gone `meters` further.
        var j = 0
        for i in 0..<distance.count {
            let target = distance[i].v + meters
            if target > last.v { break }
            if j < i { j = i }
            while j < distance.count && distance[j].v < target { j += 1 }
            guard j < distance.count, j > 0 else { break }
            let a = distance[j - 1], b = distance[j]
            let endTime = b.v > a.v ? a.t + (b.t - a.t) * (target - a.v) / (b.v - a.v) : b.t
            let elapsed = endTime - distance[i].t
            if elapsed > 0, best.map({ elapsed < $0 }) ?? true { best = elapsed }
        }
        return best
    }

    /// Faster than a runner goes, except in a sprint: 9 m/s is a 2:59 mile pace.
    static let maxRunningSpeed = 9.0
    /// Faster than a rider goes, except downhill in a race: 25 m/s is 90 km/h.
    static let maxRidingSpeed = 25.0

    static func maxSpeed(_ activity: Activity) -> Double {
        activity == .bike ? maxRidingSpeed : maxRunningSpeed
    }

    /// The distance stream with GPS jumps taken out: no stretch between two
    /// samples counts for more than `maxSpeed` would cover.
    static func despiked(_ distance: [TimedValue], maxSpeed: Double = maxRunningSpeed) -> [TimedValue] {
        guard var previous = distance.first else { return [] }
        var out = [previous]
        var total = previous.v
        for sample in distance.dropFirst() {
            let step = max(0, sample.v - previous.v)
            let dt = max(0, sample.t - previous.t)
            total += min(step, dt * maxSpeed)
            out.append(TimedValue(t: sample.t, v: total))
            previous = sample
        }
        return out
    }

    /// Best efforts at every one of the activity's record distances the workout
    /// covers, ignoring GPS jumps and anything faster than the world record.
    static func bestEfforts(_ details: RunDetails, activity: Activity = .run) -> [RecordDistance: Double] {
        var efforts: [RecordDistance: Double] = [:]
        let distanceRun = despiked(details.distance, maxSpeed: maxSpeed(activity))
        for distance in RecordDistance.distances(for: activity) {
            if let seconds = bestEffort(meters: distance.meters, in: distanceRun),
               distance.isPossible(seconds, activity) {
                efforts[distance] = seconds
            }
        }
        return efforts
    }

    /// A series' value at a moment, interpolated (the nearest end outside it).
    static func value(at t: Double, in values: [TimedValue]) -> Double? {
        guard let first = values.first, let last = values.last else { return nil }
        if t <= first.t { return first.v }
        if t >= last.t { return last.v }
        var low = 0, high = values.count - 1
        while high - low > 1 {
            let mid = (low + high) / 2
            if values[mid].t <= t { low = mid } else { high = mid }
        }
        let a = values[low], b = values[high]
        guard b.t > a.t else { return b.v }
        return a.v + (b.v - a.v) * (t - a.t) / (b.t - a.t)
    }

    /// Elevation by distance: each route point's altitude at the distance run by then.
    static func elevationByDistance(_ details: RunDetails) -> [TimedValue] {
        details.route.compactMap { point in
            guard let altitude = point.altitude, let meters = value(at: point.t, in: details.distance) else { return nil }
            return TimedValue(t: meters, v: altitude)
        }
    }

    /// Elevation by distance, evened out over `window` meters, so GPS altitude
    /// wobble doesn't look like hills. Sampled every 5 m.
    static func smoothedElevation(_ details: RunDetails, window: Double = 40) -> [TimedValue] {
        let raw = elevationByDistance(details)
        guard let first = raw.first, let last = raw.last, last.t > first.t else { return raw }
        var out: [TimedValue] = []
        var low = 0, high = 0
        var sum = 0.0
        var m = first.t
        while m <= last.t {
            while high < raw.count && raw[high].t <= m + window / 2 { sum += raw[high].v; high += 1 }
            while low < high && raw[low].t < m - window / 2 { sum -= raw[low].v; low += 1 }
            if high > low { out.append(TimedValue(t: m, v: sum / Double(high - low))) }
            m += 5
        }
        return out
    }

    /// The grade at a distance, as a fraction (0.05 is 5% uphill), over `span` meters.
    static func grade(at meters: Double, in elevation: [TimedValue], span: Double = 30) -> Double {
        guard let a = value(at: meters - span / 2, in: elevation),
              let b = value(at: meters + span / 2, in: elevation) else { return 0 }
        return (b - a) / span
    }

    /// When the runner stopped: the watch's pauses, or for runs without them,
    /// 20 seconds or more of barely moving (under 0.4 m/s).
    static func pauses(_ details: RunDetails) -> [RunSegment] {
        let marked = details.segments.filter { $0.kind == "pause" && $0.end > $0.start }
        if !marked.isEmpty { return marked.sorted { $0.start < $1.start } }
        var found: [RunSegment] = []
        var slowFrom: Double?
        var slowTo = 0.0
        func close() {
            if let from = slowFrom, slowTo - from >= 20 { found.append(RunSegment(start: from, end: slowTo, kind: "pause")) }
            slowFrom = nil
        }
        for (a, b) in zip(details.distance, details.distance.dropFirst()) {
            let dt = b.t - a.t
            guard dt > 0 else { continue }
            if (b.v - a.v) / dt < 0.4 {
                if slowFrom == nil { slowFrom = a.t }
                slowTo = b.t
            } else {
                close()
            }
        }
        close()
        return found
    }

    /// How long the replay covers: from the start to the last sample (pauses included).
    static func span(_ details: RunDetails) -> Double {
        max(details.durationSeconds, details.distance.last?.t ?? 0, details.route.last?.t ?? 0)
    }

    static func average(_ values: [TimedValue], from: Double = -.infinity, to: Double = .infinity) -> Double? {
        let inside = values.filter { $0.t >= from && $0.t <= to }
        guard !inside.isEmpty else { return nil }
        return inside.map(\.v).reduce(0, +) / Double(inside.count)
    }

    static func maximum(_ values: [TimedValue]) -> Double? { values.map(\.v).max() }

    /// Meters climbed over the whole route, ignoring wiggles under 2 m.
    static func elevationGain(_ route: [RoutePoint]) -> Double? {
        let altitudes = route.compactMap(\.altitude)
        guard altitudes.count >= 2 else { return nil }
        var gain = 0.0
        var base = altitudes[0]
        for altitude in altitudes.dropFirst() {
            if altitude - base >= 2 {
                gain += altitude - base
                base = altitude
            } else if altitude < base {
                base = altitude
            }
        }
        return gain
    }

    /// The highest point, evened out so one GPS altitude spike doesn't count.
    static func highestPoint(_ details: RunDetails) -> Double? {
        let smooth = smoothedElevation(details)
        if let top = smooth.map(\.v).max() { return top }
        return details.route.compactMap(\.altitude).max()
    }

    static func elevationChange(_ route: [RoutePoint], from: Double, to: Double) -> Double? {
        let inside = route.filter { $0.t >= from && $0.t <= to }.compactMap(\.altitude)
        guard let first = inside.first, let last = inside.last else { return nil }
        return last - first
    }
}

extension JournalEntry {
    /// Saved per entry so records can be worked out from the journal alone:
    /// record distance raw value to seconds.
    nonisolated var bestEffortTimes: [RecordDistance: Double] {
        var times: [RecordDistance: Double] = [:]
        for (key, value) in bestEfforts ?? [:] {
            if let distance = RecordDistance(rawValue: key) { times[distance] = value }
        }
        return times
    }
}

/// Reading and writing run details, one file per run in the app's support folder.
nonisolated enum RunDetailsFile {
    static var folder: URL {
        let base = (try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                 appropriateFor: nil, create: true))
            ?? FileManager.default.temporaryDirectory
        let folder = base.appendingPathComponent("runs", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    static func url(for healthID: String, in folder: URL = folder) -> URL {
        folder.appendingPathComponent("\(healthID).json")
    }

    static func load(_ healthID: String, in folder: URL = folder) -> RunDetails? {
        guard let data = try? Data(contentsOf: url(for: healthID, in: folder)) else { return nil }
        return try? JournalFile.decoder.decode(RunDetails.self, from: data)
    }

    static func save(_ details: RunDetails, in folder: URL = folder) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(details).write(to: url(for: details.healthID, in: folder), options: [.atomic])
    }

    static func exists(_ healthID: String, in folder: URL = folder) -> Bool {
        FileManager.default.fileExists(atPath: url(for: healthID, in: folder).path)
    }
}
