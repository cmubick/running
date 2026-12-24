//
//  HealthImporter.swift
//  TimeToBanana
//
//  Brings running, walking, hiking and cycling workouts (requirements 11.2)
//  from Apple Health into the journal, read-only. Anything that writes workouts
//  to Health shows up: Apple Watch, Garmin Connect, Strava, Nike Run Club,
//  COROS, Polar and others. Treadmills and stationary bikes come from the
//  workout's indoor flag. Walks under half a mile are left out. After the runner turns it on,
//  it keeps up by itself: an observer query with background delivery wakes the
//  app when Health gets a new workout, and an anchored query fetches only what
//  changed since last time. Health data never leaves the phone.
//

import CoreLocation
import Foundation
import HealthKit
import Observation

@Observable
final class HealthImporter {
    static let shared = HealthImporter()

    enum Status: Equatable {
        case off
        case syncing
        /// Reading a lot of workouts (the first sync, or after an update): how far along.
        case importing(done: Int, of: Int)
        /// Synced; how many runs came in last time.
        case synced(added: Int)
        case unavailable
        case failed
    }

    private(set) var status: Status = .off
    private(set) var lastSync: Date?

    /// Where imported runs go. Set at launch.
    @ObservationIgnored var journal: JournalModel?

    @ObservationIgnored private let store = HKHealthStore()
    /// A sync is running. Health's observers, coming back to the app and SYNC NOW
    /// can all ask at once; only one runs, and it goes round again if asked meanwhile.
    @ObservationIgnored private var running = false
    @ObservationIgnored private var askedAgain = false
    /// Workouts merged into the journal this many at a time, so a long first sync
    /// shows its progress and keeps what it has done if the app is closed.
    private static let batch = 20
    @ObservationIgnored private var observer: HKObserverQuery?
    @ObservationIgnored private var routeObserver: HKObserverQuery?
    private static let anchorKey = "healthAnchor"
    /// Which workout types the saved anchor was made for. Bumped when new types
    /// come in, so the first sync after an update reads Health from the start:
    /// an anchor only returns what changed after it, so walks and rides recorded
    /// before the update would otherwise never come in.
    private static let typesVersionKey = "healthTypesVersion"
    /// The SavedDetailsCheck version every saved details file has been checked at.
    private static let checkedKey = "healthDetailsChecked"
    /// Health IDs whose details still have to be fetched again.
    private static let refetchKey = "healthDetailsToRefetch"
    /// 1: runs. 2: runs, walks, hikes and rides.
    static let typesVersion = 2

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    /// Everything worth keeping about a run. Health asks about any new ones the
    /// next time the app asks, so adding types later is fine.
    private var readTypes: Set<HKObjectType> {
        var types: Set<HKObjectType> = [HKObjectType.workoutType(), HKSeriesType.workoutRoute()]
        for identifier in Self.quantityTypes { types.insert(HKQuantityType(identifier)) }
        return types
    }

    private static let quantityTypes: [HKQuantityTypeIdentifier] = [
        .distanceWalkingRunning, .heartRate, .stepCount, .runningPower, .runningSpeed, .runningStrideLength,
        .runningVerticalOscillation, .runningGroundContactTime, .activeEnergyBurned,
        // Rides.
        .distanceCycling, .cyclingSpeed, .cyclingPower, .cyclingCadence,
    ]

    /// The workout types that come in, and what each is in the journal.
    private nonisolated static let activities: [(HKWorkoutActivityType, Activity)] = [
        (.running, .run), (.walking, .walk), (.hiking, .hike), (.cycling, .bike),
    ]

    nonisolated static func activity(of workout: HKWorkout) -> Activity {
        activities.first { $0.0 == workout.workoutActivityType }?.1 ?? .run
    }

    nonisolated static func isIndoors(_ workout: HKWorkout) -> Bool {
        (workout.metadata?[HKMetadataKeyIndoorWorkout] as? NSNumber)?.boolValue ?? false
    }

    /// Distance comes from a different type for rides.
    nonisolated static func distanceType(_ activity: Activity) -> HKQuantityTypeIdentifier {
        activity == .bike ? .distanceCycling : .distanceWalkingRunning
    }

    /// Asks for permission (Health shows its own sheet the first time), then syncs
    /// and starts watching for new runs.
    func turnOn() async {
        guard Self.isAvailable else {
            status = .unavailable
            return
        }
        do {
            try await store.requestAuthorization(toShare: [], read: readTypes)
        } catch {
            status = .failed
            return
        }
        startWatching()
        await sync()
    }

    func turnOff() {
        if let observer { store.stop(observer) }
        observer = nil
        store.disableAllBackgroundDelivery { _, _ in }
        status = .off
    }

    /// At launch, if the runner turned it on before.
    func resume() {
        guard Self.isAvailable else { return }
        startWatching()
        Task {
            // Asks only about data types added since the runner last said yes.
            try? await store.requestAuthorization(toShare: [], read: readTypes)
            await sync()
        }
    }

    private func startWatching() {
        guard observer == nil else { return }
        let query = HKObserverQuery(sampleType: .workoutType(), predicate: nil) { [weak self] _, completion, error in
            guard error == nil else {
                completion()
                return
            }
            Task { @MainActor in
                await self?.sync()
                completion()
            }
        }
        observer = query
        store.execute(query)
        store.enableBackgroundDelivery(for: .workoutType(), frequency: .immediate) { _, _ in }
        // A workout's route can reach Health after the workout itself: sync again
        // when it does, so the run gets its map.
        let routes = HKObserverQuery(sampleType: HKSeriesType.workoutRoute(), predicate: nil) { [weak self] _, completion, error in
            guard error == nil else {
                completion()
                return
            }
            Task { @MainActor in
                await self?.sync()
                completion()
            }
        }
        routeObserver = routes
        store.execute(routes)
        store.enableBackgroundDelivery(for: HKSeriesType.workoutRoute(), frequency: .immediate) { _, _ in }
    }

    /// Fetches workouts from the start again, after a walks, hikes, rides or all
    /// time switch is turned on, so ones skipped before come in.
    func syncFromStart() async {
        UserDefaults.standard.removeObject(forKey: Self.anchorKey)
        await sync()
    }

    /// Fetches workouts added since the last sync and merges in the ones the
    /// runner's switches let through.
    func sync() async {
        guard journal != nil else { return }
        if running {
            askedAgain = true
            return
        }
        running = true
        repeat {
            askedAgain = false
            await syncOnce()
        } while askedAgain
        running = false
    }

    private func syncOnce() async {
        guard let journal else { return }
        status = .syncing
        let settings = AppSettings.load()
        if UserDefaults.standard.integer(forKey: Self.typesVersionKey) < Self.typesVersion {
            UserDefaults.standard.removeObject(forKey: Self.anchorKey)
            UserDefaults.standard.set(Self.typesVersion, forKey: Self.typesVersionKey)
        }
        let predicate = NSCompoundPredicate(orPredicateWithSubpredicates: Self.activities.map {
            HKQuery.predicateForWorkouts(with: $0.0)
        })
        let anchor = loadAnchor()
        let (workouts, newAnchor, failed): ([HKWorkout], HKQueryAnchor?, Bool) = await withCheckedContinuation { continuation in
            let query = HKAnchoredObjectQuery(type: .workoutType(), predicate: predicate, anchor: anchor,
                                              limit: HKObjectQueryNoLimit) { _, samples, _, newAnchor, error in
                if error != nil {
                    continuation.resume(returning: ([], nil, true))
                } else {
                    continuation.resume(returning: ((samples as? [HKWorkout]) ?? [], newAnchor, false))
                }
            }
            store.execute(query)
        }
        if failed {
            status = .failed
            return
        }
        // Only the workouts that will come in, newest first, so the latest show up first.
        let deleted = Set(journal.journal.deletedHealthIDs ?? [])
        let known = Set(journal.journal.entries.compactMap(\.healthID))
        let since = Journal.importStart(allTime: settings.importAllTime)
        let wanted = workouts
            .map { ($0, Self.run(from: $0)) }
            .filter { _, run in
                !deleted.contains(run.id) && Journal.shouldImport(run, walks: settings.importWalks,
                                                                  hikes: settings.importHikes, rides: settings.importRides,
                                                                  since: since)
            }
            .sorted { $0.1.start > $1.1.start }
        var added = 0
        var runs: [HealthRun] = []
        var fetched = 0
        for (index, (workout, start)) in wanted.enumerated() {
            var run = start
            // A workout already in the journal with its details saved needs only its
            // numbers refreshed, not its whole route and heart rate read again.
            if !(known.contains(run.id) && RunDetailsFile.exists(run.id)),
               let detailed = await importDetails(for: workout) {
                run = detailed
                fetched += 1
            }
            runs.append(run)
            // Every merge saves the whole journal, so only newly read workouts count
            // towards a batch; ones that just need their numbers refreshed go together.
            if fetched >= Self.batch {
                added += journal.importRuns(runs)
                runs = []
                fetched = 0
            }
            if wanted.count > Self.batch { status = .importing(done: index + 1, of: wanted.count) }
        }
        added += journal.importRuns(runs)
        if let newAnchor { saveAnchor(newAnchor) }
        await backfillDetails()
        lastSync = Date()
        status = .synced(added: added)
    }

    /// Runs imported before the app kept full details, saved by an older version, or
    /// saved before their route reached Health: fetch them now. Best efforts are
    /// worked out again when the analysis changes, so a smarter one (like ignoring
    /// GPS jumps) reaches runs already imported.
    private func backfillDetails() async {
        guard let journal else { return }
        let defaults = UserDefaults.standard
        let full = defaults.string(forKey: Self.checkedKey) != SavedDetailsCheck.version
        let findings = await SavedDetailsCheck.run(journal.journal.entries, full: full)
        journal.setBestEfforts(findings.efforts)

        // Ones that couldn't be fetched last time (the phone was locked, say) are
        // tried again, unless their entry has been deleted since.
        let known = Set(journal.journal.entries.compactMap(\.healthID))
        let earlier = (defaults.stringArray(forKey: Self.refetchKey) ?? []).filter(known.contains)
        let wanted = earlier + findings.refetch.filter { !earlier.contains($0) }
        var waiting = Set(wanted)
        func saveWaiting() { defaults.set(wanted.filter(waiting.contains), forKey: Self.refetchKey) }
        saveWaiting()
        defaults.set(SavedDetailsCheck.version, forKey: Self.checkedKey)

        var efforts: [String: [RecordDistance: Double]] = [:]
        for id in wanted {
            guard let uuid = UUID(uuidString: id), let workout = await workout(uuid),
                  let run = await importDetails(for: workout) else { continue }
            efforts[id] = run.bestEfforts
            waiting.remove(id)
            if efforts.count >= Self.batch {
                journal.setBestEfforts(efforts)
                efforts = [:]
                saveWaiting()
            }
        }
        journal.setBestEfforts(efforts)
        saveWaiting()
    }

    /// Fetches one run's details again now (when its saved file is missing or
    /// unreadable). True if it worked.
    func refetch(healthID id: String) async -> Bool {
        guard Self.isAvailable, let uuid = UUID(uuidString: id), let workout = await workout(uuid),
              let run = await importDetails(for: workout) else { return false }
        journal?.setBestEfforts([id: run.bestEfforts])
        return true
    }

    private func workout(_ uuid: UUID) async -> HKWorkout? {
        await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: .workoutType(), predicate: HKQuery.predicateForObject(with: uuid),
                                      limit: 1, sortDescriptors: nil) { _, samples, _ in
                continuation.resume(returning: samples?.first as? HKWorkout)
            }
            store.execute(query)
        }
    }

    // MARK: Details

    /// Fetches a workout's details, saves them and works out its best efforts and
    /// climb. Off the main actor: it's thousands of samples, and the app would freeze.
    @concurrent
    private nonisolated func importDetails(for workout: HKWorkout) async -> HealthRun? {
        guard let details = await details(for: workout) else { return nil }
        try? RunDetailsFile.save(details)
        var run = Self.run(from: workout)
        run.bestEfforts = RunAnalysis.bestEfforts(details, activity: run.activity)
        Self.addElevation(details, workout: workout, to: &run)
        return run
    }

    /// Everything Health has for one workout.
    nonisolated func details(for workout: HKWorkout) async -> RunDetails? {
        let start = workout.startDate
        func offset(_ date: Date) -> Double { date.timeIntervalSince(start) }
        var details = RunDetails(healthID: workout.uuid.uuidString, start: start, durationSeconds: workout.duration,
                                 source: workout.sourceRevision.source.name)
        let activity = Self.activity(of: workout)
        // Runs are saved without it, as they always were.
        details.activity = activity == .run ? nil : activity
        let distanceType = Self.distanceType(activity)

        // Distance, as it built up.
        let distanceSamples = await quantitySamples(distanceType, for: workout)
        var total = 0.0
        details.distance = [TimedValue(t: 0, v: 0)]
        for sample in distanceSamples {
            total += sample.quantity.doubleValue(for: .meter())
            details.distance.append(TimedValue(t: offset(sample.endDate), v: total))
        }
        let workoutMeters = workout.statistics(for: HKQuantityType(distanceType))?
            .sumQuantity()?.doubleValue(for: .meter())
        details.workoutMeters = workoutMeters
        if distanceSamples.isEmpty, let workoutMeters {
            // Only a total: a straight line, so splits are even and only whole-run records count.
            details.distance.append(TimedValue(t: workout.duration, v: workoutMeters))
        }
        // The workout's total wins: the samples can't make the run longer than it was.
        details.distance = RunAnalysis.normalized(details.distance, toTotal: workoutMeters)
        // Segments and laps the runner marked on the watch, kept as they were.
        let events = workout.workoutEvents ?? []
        details.segments = events.compactMap { event in
            guard event.type == .segment || event.type == .lap else { return nil }
            return RunSegment(start: offset(event.dateInterval.start), end: offset(event.dateInterval.end),
                              kind: event.type == .lap ? "lap" : "segment")
        }
        // Pauses, by hand or automatic: each pause to the resume after it.
        var pausedAt: Date?
        for event in events.sorted(by: { $0.dateInterval.start < $1.dateInterval.start }) {
            switch event.type {
            case .pause, .motionPaused:
                if pausedAt == nil { pausedAt = event.dateInterval.start }
            case .resume, .motionResumed:
                if let from = pausedAt {
                    details.segments.append(RunSegment(start: offset(from), end: offset(event.dateInterval.start), kind: "pause"))
                    pausedAt = nil
                }
            default: break
            }
        }
        details.formatVersion = RunDetails.currentFormat

        func series(_ identifier: HKQuantityTypeIdentifier, unit: HKUnit, perMinute: Bool = false) async -> [TimedValue] {
            await quantitySamples(identifier, for: workout).map { sample in
                var value = sample.quantity.doubleValue(for: unit)
                if perMinute {
                    let minutes = max(sample.endDate.timeIntervalSince(sample.startDate) / 60, 1.0 / 60)
                    value /= minutes
                }
                return TimedValue(t: offset(sample.startDate), v: value)
            }
        }
        details.heartRate = await series(.heartRate, unit: HKUnit.count().unitDivided(by: .minute()))
        let metersPerSecond = HKUnit.meter().unitDivided(by: .second())
        if activity == .bike {
            details.cadence = await series(.cyclingCadence, unit: HKUnit.count().unitDivided(by: .minute()))
            details.power = await series(.cyclingPower, unit: .watt())
            details.speed = await series(.cyclingSpeed, unit: metersPerSecond)
        } else {
            details.cadence = await series(.stepCount, unit: .count(), perMinute: true)
        }
        if activity == .run {
            details.power = await series(.runningPower, unit: .watt())
            details.speed = await series(.runningSpeed, unit: metersPerSecond)
            details.strideLength = await series(.runningStrideLength, unit: .meter())
            details.verticalOscillation = await series(.runningVerticalOscillation, unit: .meterUnit(with: .centi))
            details.groundContactTime = await series(.runningGroundContactTime, unit: .secondUnit(with: .milli))
        }
        details.activeEnergyKilocalories = workout.statistics(for: HKQuantityType(.activeEnergyBurned))?
            .sumQuantity()?.doubleValue(for: .kilocalorie())
        details.route = await route(for: workout).map { location in
            RoutePoint(t: offset(location.timestamp), latitude: location.coordinate.latitude,
                       longitude: location.coordinate.longitude,
                       altitude: location.verticalAccuracy >= 0 ? location.altitude : nil,
                       horizontalAccuracy: location.horizontalAccuracy)
        }
        for (key, value) in workout.metadata ?? [:] {
            details.metadata[key] = "\(value)"
        }
        return details
    }

    /// Samples of one type recorded during the workout, oldest first.
    /// Samples recorded with the workout. First the ones attached to it (Apple
    /// Watch and most apps), else ones from the app that recorded it during the run,
    /// and only then anything during the run. Never samples from every device at
    /// once: a phone and a watch both counting the same run would double it.
    private nonisolated func quantitySamples(_ identifier: HKQuantityTypeIdentifier, for workout: HKWorkout) async -> [HKQuantitySample] {
        let during = HKQuery.predicateForSamples(withStart: workout.startDate, end: workout.endDate,
                                                 options: .strictStartDate)
        let attempts: [NSPredicate] = [
            HKQuery.predicateForObjects(from: workout),
            NSCompoundPredicate(andPredicateWithSubpredicates: [
                during, HKQuery.predicateForObjects(from: [workout.sourceRevision.source]),
            ]),
        ]
        for predicate in attempts {
            let samples = await quantitySamples(identifier, matching: predicate)
            if !samples.isEmpty { return samples }
        }
        // Last resort: everything during the run, from one device only (the first seen).
        let all = await quantitySamples(identifier, matching: during)
        guard let source = all.first?.sourceRevision.source else { return [] }
        return all.filter { $0.sourceRevision.source == source }
    }

    private nonisolated func quantitySamples(_ identifier: HKQuantityTypeIdentifier, matching predicate: NSPredicate) async -> [HKQuantitySample] {
        let sort = [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: HKQuantityType(identifier), predicate: predicate,
                                      limit: HKObjectQueryNoLimit, sortDescriptors: sort) { _, samples, _ in
                continuation.resume(returning: (samples as? [HKQuantitySample]) ?? [])
            }
            store.execute(query)
        }
    }

    /// The GPS route, if the workout has one.
    private nonisolated func route(for workout: HKWorkout) async -> [CLLocation] {
        let routes: [HKWorkoutRoute] = await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: HKSeriesType.workoutRoute(),
                                      predicate: HKQuery.predicateForObjects(from: workout),
                                      limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                continuation.resume(returning: (samples as? [HKWorkoutRoute]) ?? [])
            }
            store.execute(query)
        }
        var locations: [CLLocation] = []
        for route in routes {
            let batch: [CLLocation] = await withCheckedContinuation { continuation in
                var all: [CLLocation] = []
                let query = HKWorkoutRouteQuery(route: route) { _, batch, done, error in
                    all += batch ?? []
                    if done || error != nil { continuation.resume(returning: all) }
                }
                store.execute(query)
            }
            locations += batch
        }
        return locations.sorted { $0.timestamp < $1.timestamp }
    }

    nonisolated static func run(from workout: HKWorkout) -> HealthRun {
        let activity = activity(of: workout)
        let distance = workout.statistics(for: HKQuantityType(distanceType(activity)))?.sumQuantity()
        return HealthRun(id: workout.uuid.uuidString, start: workout.startDate, durationSeconds: workout.duration,
                         meters: distance?.doubleValue(for: .meter()),
                         source: workout.sourceRevision.source.name,
                         activity: activity, indoor: isIndoors(workout))
    }

    /// Meters climbed and the highest point, for hike records: from the route's
    /// altitudes, else the climb the watch saved with the workout.
    nonisolated static func addElevation(_ details: RunDetails, workout: HKWorkout, to run: inout HealthRun) {
        run.climbMeters = RunAnalysis.elevationGain(details.route)
            ?? (workout.metadata?[HKMetadataKeyElevationAscended] as? HKQuantity)?.doubleValue(for: .meter())
        run.highestMeters = RunAnalysis.highestPoint(details)
    }

    #if DEBUG
    /// Saves a made-up 5-mile run to Health, with a GPS loop, distance every 10
    /// seconds, heart rate and cadence, for checking the import and the run page in
    /// the simulator: `-sampleHealthRun YES`. Asks for permission to write.
    /// Also a walk (2 miles), hike (5 miles, climbs six times as much), ride
    /// (15 miles, with cadence) or indoor workout with no route.
    func addSampleRun(activity: Activity = .run, indoor: Bool = false) async {
        guard Self.isAvailable else { return }
        let distanceType = Self.distanceType(activity)
        let types: Set<HKSampleType> = [.workoutType(), HKSeriesType.workoutRoute(), HKQuantityType(distanceType),
                                        HKQuantityType(.heartRate), HKQuantityType(.stepCount),
                                        HKQuantityType(.cyclingCadence)]
        guard (try? await store.requestAuthorization(toShare: types, read: readTypes)) != nil else { return }
        let duration: Double
        let miles: Double
        switch activity {
        case .run: (duration, miles) = (45 * 60, 5)
        case .walk: (duration, miles) = (40 * 60, 2)
        case .hike: (duration, miles) = (150 * 60, 5)
        case .bike: (duration, miles) = (60 * 60, 15)
        }
        let end = Date().addingTimeInterval(-3600)
        let start = end.addingTimeInterval(-duration)
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = Self.activities.first { $0.1 == activity }?.0 ?? .running
        configuration.locationType = indoor ? .indoor : .outdoor
        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: .local())
        let routeBuilder = HKWorkoutRouteBuilder(healthStore: store, device: .local())
        let totalMeters = miles * Units.metersPerMile
        do {
            try await builder.beginCollection(at: start)
            var samples: [HKSample] = []
            var locations: [CLLocation] = []
            let step = 10.0
            var t = 0.0
            var meters = 0.0
            // A minute waiting at a light, ten minutes in.
            let stop = 600.0..<660.0
            while t < duration {
                // Faster in the middle mile, slower up the hill at the end, stopped at the light.
                let progress = t / duration
                let speed = stop.contains(t) ? 0
                    : totalMeters / (duration - 60) * (progress > 0.4 && progress < 0.6 ? 1.15 : (progress > 0.85 ? 0.85 : 0.98))
                let a = start.addingTimeInterval(t), b = start.addingTimeInterval(t + step)
                let piece = speed * step
                meters += piece
                samples.append(HKQuantitySample(type: HKQuantityType(distanceType),
                                                quantity: HKQuantity(unit: .meter(), doubleValue: piece), start: a, end: b))
                samples.append(HKQuantitySample(type: HKQuantityType(.heartRate),
                                                quantity: HKQuantity(unit: HKUnit.count().unitDivided(by: .minute()),
                                                                     doubleValue: 140 + 25 * progress + 6 * sin(t / 60)),
                                                start: a, end: a))
                if activity == .bike {
                    samples.append(HKQuantitySample(type: HKQuantityType(.cyclingCadence),
                                                    quantity: HKQuantity(unit: HKUnit.count().unitDivided(by: .minute()),
                                                                         doubleValue: speed > 0 ? 85 + 10 * sin(t / 120) : 0),
                                                    start: a, end: b))
                } else {
                    samples.append(HKQuantitySample(type: HKQuantityType(.stepCount),
                                                    quantity: HKQuantity(unit: .count(), doubleValue: 28 + 2 * sin(t / 90)),
                                                    start: a, end: b))
                }
                // A loop around a park: flat, a gentle 3% rise, rollers, a steep 12%
                // climb, a long 4% descent, flat home.
                let angle = meters / totalMeters * 2 * Double.pi
                let latitude = 45.53 + 0.012 * sin(angle) + 0.003 * sin(3 * angle)
                let longitude = -122.68 + 0.018 * cos(angle)
                let profile: [(Double, Double)] = [(0, 30), (0.2, 30), (0.275, 48), (0.5, 46), (0.54, 86), (0.7, 86),
                                                   (0.85, 34), (1, 32)]
                let f = min(1, meters / totalMeters)
                let index = max(1, profile.firstIndex { $0.0 >= f } ?? profile.count - 1)
                let (f0, a0) = profile[index - 1], (f1, a1) = profile[index]
                var altitude = a0 + (a1 - a0) * (f1 > f0 ? (f - f0) / (f1 - f0) : 0)
                if f > 0.275 && f < 0.5 { altitude += 3 * sin((f - 0.275) * 60) }
                // A hike climbs a mountain: the same shape, much bigger.
                if activity == .hike { altitude = 200 + (altitude - 30) * 12 }
                locations.append(CLLocation(coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
                                            altitude: altitude, horizontalAccuracy: 5, verticalAccuracy: 3,
                                            timestamp: b))
                t += step
            }
            try await builder.addSamples(samples)
            try await builder.addWorkoutEvents([
                HKWorkoutEvent(type: .pause, dateInterval: DateInterval(start: start.addingTimeInterval(stop.lowerBound), duration: 0),
                               metadata: nil),
                HKWorkoutEvent(type: .resume, dateInterval: DateInterval(start: start.addingTimeInterval(stop.upperBound), duration: 0),
                               metadata: nil),
            ])
            if indoor {
                try await builder.addMetadata([HKMetadataKeyIndoorWorkout: true])
            } else {
                try await routeBuilder.insertRouteData(locations)
            }
            try await builder.endCollection(at: end)
            if let workout = try await builder.finishWorkout(), !indoor {
                try await routeBuilder.finishRoute(with: workout, metadata: nil)
            }
        } catch {
            print("sample run failed: \(error)")
        }
    }
    #endif

    // MARK: Anchor

    private func loadAnchor() -> HKQueryAnchor? {
        guard let data = UserDefaults.standard.data(forKey: Self.anchorKey) else { return nil }
        return try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: data)
    }

    private func saveAnchor(_ anchor: HKQueryAnchor) {
        if let data = try? NSKeyedArchiver.archivedData(withRootObject: anchor, requiringSecureCoding: true) {
            UserDefaults.standard.set(data, forKey: Self.anchorKey)
        }
    }
}
