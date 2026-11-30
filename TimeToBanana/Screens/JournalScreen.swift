//
//  JournalScreen.swift
//  TimeToBanana
//
//  Run Journal: runs and races, with upcoming races pinned on top.
//  (Built out in the Run Journal change; this is the scaffold.)
//

import SwiftUI

struct JournalScreen: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScreenHeader(title: "JOURNAL")
            ScrollView {
                PixelPanel {
                    PixelText("Your runs and races, coming soon.", scale: 2)
                }
                .padding(.horizontal, 16)
            }
        }
    }
}
