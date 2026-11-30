//
//  HealthImporter.swift
//  TimeToBanana
//
//  Brings running workouts from Apple Health into the Run Journal, read-only.
//  Anything that writes runs to Health shows up: Apple Watch, Garmin Connect,
//  Strava, Nike Run Club, COROS, Polar and others. After the runner turns it on,
//  it keeps up by itself: an observer query with background delivery wakes the
//  app when Health gets a new workout, and an anchored query fetches only what
//  changed since last time. Health data never leaves the phone.
//

import Foundation
import HealthKit
import Observation

@Observable
final class HealthImporter {
    static let shared = HealthImporter()

    enum Status: Equatable {
        case off
        case syncing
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
    @ObservationIgnored private var observer: HKObserverQuery?
    private static let anchorKey = "healthAnchor"

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    private var readTypes: Set<HKObjectType> {
        [HKObjectType.workoutType(), HKQuantityType(.distanceWalkingRunning)]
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
        Task { await sync() }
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
    }

    /// Fetches running workouts added since the last sync and merges them in.
    func sync() async {
        guard let journal else { return }
        status = .syncing
        let predicate = HKQuery.predicateForWorkouts(with: .running)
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
        let runs = workouts.map(Self.run(from:))
        let added = journal.importRuns(runs)
        if let newAnchor { saveAnchor(newAnchor) }
        lastSync = Date()
        status = .synced(added: added)
    }

    static func run(from workout: HKWorkout) -> HealthRun {
        let distance = workout.statistics(for: HKQuantityType(.distanceWalkingRunning))?.sumQuantity()
        return HealthRun(id: workout.uuid.uuidString, start: workout.startDate, durationSeconds: workout.duration,
                         meters: distance?.doubleValue(for: .meter()),
                         source: workout.sourceRevision.source.name)
    }

    #if DEBUG
    /// Saves a made-up 5-mile run to Health, for checking the import in the simulator:
    /// `-sampleHealthRun YES`. Asks for permission to write workouts.
    func addSampleRun() async {
        guard Self.isAvailable else { return }
        let types: Set<HKSampleType> = [.workoutType(), HKQuantityType(.distanceWalkingRunning)]
        guard (try? await store.requestAuthorization(toShare: types, read: readTypes)) != nil else { return }
        let end = Date().addingTimeInterval(-3600)
        let start = end.addingTimeInterval(-45 * 60)
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .running
        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: .local())
        do {
            try await builder.beginCollection(at: start)
            let distance = HKQuantitySample(type: HKQuantityType(.distanceWalkingRunning),
                                            quantity: HKQuantity(unit: .mile(), doubleValue: 5),
                                            start: start, end: end)
            try await builder.addSamples([distance])
            try await builder.endCollection(at: end)
            _ = try await builder.finishWorkout()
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
