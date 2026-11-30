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
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(wear)
                .environment(journal)
                .preferredColorScheme(.dark)
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .background: wear.wentToBackground()
                    case .active: Task { await wear.cameBack() }
                    default: break
                    }
                }
        }
    }
}
