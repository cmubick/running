//
//  WearScreen.swift
//  TimeToBanana
//
//  What to Wear: the avatar dressed for the weather, and the outfit list.
//  (Built out in the What to Wear change; this is the scaffold.)
//

import SwiftUI

struct WearScreen: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScreenHeader(title: "WEAR")
            ScrollView {
                PixelPanel {
                    VStack(spacing: 16) {
                        PixelImage(canvas: LogoArt.canvas(), scale: 6, label: "Time to Banana logo")
                        PixelText("What to wear for your run, coming soon.", scale: 2)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 16)
            }
        }
    }
}
