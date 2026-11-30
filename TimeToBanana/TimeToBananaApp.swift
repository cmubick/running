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

    init() {
        Store.shared.start()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .preferredColorScheme(.dark)
        }
    }
}
