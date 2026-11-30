//
//  PaceScreen.swift
//  TimeToBanana
//
//  Pace Calculator: one time or speed in, every pace and race time out.
//  (Built out in the Pace Calculator change; this is the scaffold.)
//

import SwiftUI

struct PaceScreen: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScreenHeader(title: "PACE")
            ScrollView {
                PixelPanel {
                    PixelText("Paces and race times, coming soon.", scale: 2)
                }
                .padding(.horizontal, 16)
            }
        }
    }
}
