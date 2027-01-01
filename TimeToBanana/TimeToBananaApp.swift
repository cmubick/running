//
//  TimeToBananaApp.swift
//  TimeToBanana
//
//  Time to Banana: Runner Tools. A small box of 8-bit tools for runners:
//  what to wear, a pace calculator and a run journal.
//

import SwiftUI

@main
struct TimeToBananaApp: App {
    @State private var model = AppModel()
    @State private var wear = WearModel()
    @State private var journal = JournalModel()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        Store.shared.start()
        ReminderService.shared.start()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(wear)
                .environment(journal)
                .preferredColorScheme(.dark)
                .task {
                    HealthImporter.shared.journal = journal
                    if model.settings.healthImport { HealthImporter.shared.resume() }
                    #if DEBUG
                    if UserDefaults.standard.bool(forKey: "sampleHealthRun") { await HealthImporter.shared.addSampleRun() }
                    // `-sampleHealthWorkout walk` (or hike, bike, treadmill, gymbike).
                    if let kind = UserDefaults.standard.string(forKey: "sampleHealthWorkout") {
                        switch kind {
                        case "treadmill": await HealthImporter.shared.addSampleRun(activity: .run, indoor: true)
                        case "gymbike": await HealthImporter.shared.addSampleRun(activity: .bike, indoor: true)
                        default: await HealthImporter.shared.addSampleRun(activity: Activity(rawValue: kind) ?? .run)
                        }
                    }
                    #endif
                }
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .background: wear.wentToBackground()
                    case .active:
                        Task { await wear.cameBack() }
                        Task { await ReminderService.shared.checkPermission() }
                        // Catch up on runs that came in while the app was closed.
                        if model.settings.healthImport { Task { await HealthImporter.shared.sync() } }
                    default: break
                    }
                }
        }
    }
}
