//
//  MeScreen.swift
//  TimeToBanana
//
//  ME: the runner builder and personal settings, the tip jar and About.
//  Opened from the ME button at the top of every screen.
//

import StoreKit
import SwiftUI

struct MeScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 0) {
            HStack {
                PixelText("ME", scale: 3, color: Palette.banana)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button {
                    model.feedback()
                    dismiss()
                } label: {
                    PixelText("DONE", scale: 2)
                }
                .buttonStyle(PixelButtonStyle())
            }
            .padding(16)

            ScrollView {
                VStack(spacing: 16) {
                    RunnerBuilder()
                    BuddyPicker()
                    WearSettingsPanel()
                    WindowSettingsPanel()
                    CyclingGearPanel()
                    PaceSettingsPanel()
                    HealthPanel()
                    PixelPanel {
                        VStack(alignment: .leading, spacing: 12) {
                            PixelText("UNITS", scale: 2, color: Palette.banana)
                            PixelChoiceRow(title: "TEMPERATURE", choices: TemperatureUnit.allCases,
                                           selection: $model.settings.temperatureUnit) { $0.symbol }
                            PixelChoiceRow(title: "DISTANCE", choices: DistanceUnit.allCases,
                                           selection: $model.settings.distanceUnit) { $0.short }
                        }
                    }
                    PixelPanel {
                        VStack(alignment: .leading, spacing: 12) {
                            PixelText("SOUND AND FEEL", scale: 2, color: Palette.banana)
                            PixelToggleRow(title: "8-BIT SOUNDS", isOn: $model.settings.soundOn)
                            PixelToggleRow(title: "HAPTICS", isOn: $model.settings.hapticsOn)
                        }
                    }
                    TipJarPanel()
                    AboutPanel()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
        .background(Palette.night.color.ignoresSafeArea())
    }
}

/// A row of pixel buttons, one per choice, with the chosen one lit up.
struct PixelChoiceRow<Choice: Hashable>: View {
    let title: String
    let choices: [Choice]
    @Binding var selection: Choice
    let label: (Choice) -> String
    /// Buttons share the row's width equally, with smaller text, so a row of
    /// four fits on the narrowest iPhone.
    var fillsWidth = false
    @Environment(AppModel.self) private var model

    init(title: String, choices: [Choice], selection: Binding<Choice>, fillsWidth: Bool = false,
         label: @escaping (Choice) -> String) {
        self.title = title
        self.choices = choices
        _selection = selection
        self.fillsWidth = fillsWidth
        self.label = label
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            PixelText(title, scale: 2, color: Palette.lightGrey)
            HStack(spacing: fillsWidth ? 6 : 8) {
                ForEach(choices, id: \.self) { choice in
                    let chosen = choice == selection
                    Button {
                        guard !chosen else { return }
                        Haptics.tick()
                        Sounds.shared.play(.click)
                        selection = choice
                    } label: {
                        PixelText(label(choice), scale: fillsWidth ? 1.34 : 2, color: chosen ? Palette.black : Palette.white,
                                  shadow: chosen ? nil : Palette.black)
                            .frame(maxWidth: fillsWidth ? .infinity : nil)
                    }
                    .buttonStyle(PixelButtonStyle(fill: chosen ? Palette.banana : Palette.panelLight,
                                                  edge: chosen ? Palette.gold : Palette.black,
                                                  horizontalPadding: fillsWidth ? 4 : 12))
                    .accessibilityLabel(label(choice))
                    .accessibilityAddTraits(chosen ? .isSelected : [])
                }
            }
        }
    }
}

/// An on/off switch drawn as a pixel button.
struct PixelToggleRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            PixelText(title, scale: 2)
            Spacer()
            Button {
                isOn.toggle()
                Haptics.tick()
                // Turning sound on plays the toggle, so you hear that it worked.
                Sounds.shared.play(.toggle)
            } label: {
                PixelText(isOn ? "ON" : "OFF", scale: 2, color: isOn ? Palette.black : Palette.white,
                          shadow: isOn ? nil : Palette.black)
                    .frame(minWidth: 36)
            }
            .buttonStyle(PixelButtonStyle(fill: isOn ? Palette.green : Palette.panelLight,
                                          edge: isOn ? Palette.darkGreen : Palette.black))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title.capitalized)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { isOn.toggle() }
    }
}

/// Three optional tips. They unlock nothing: every tool is free.
struct TipJarPanel: View {
    @State private var thanks = false
    @State private var busy = false
    @Environment(\.self) private var environment

    var body: some View {
        let store = Store.shared
        PixelPanel {
            VStack(alignment: .leading, spacing: 12) {
                PixelText("TIP JAR", scale: 2, color: Palette.banana)
                PixelText("Time to Banana is free, with no ads. If it helps your running, a tip keeps the bananas coming.",
                          scale: 2)
                if thanks {
                    PixelText("THANK YOU!", scale: 2, color: Palette.banana)
                }
                if store.tips.isEmpty {
                    PixelText(store.hasLoaded ? "THE TIP JAR IS CLOSED RIGHT NOW." : "LOADING...", scale: 2,
                              color: Palette.lightGrey)
                } else {
                    HStack(spacing: 8) {
                        ForEach(Array(store.tips.enumerated()), id: \.element.id) { index, product in
                            Button {
                                Task { await tip(product) }
                            } label: {
                                VStack(spacing: 4) {
                                    PixelText(Store.tipNames[min(index, Store.tipNames.count - 1)], scale: 2)
                                    PixelText(product.displayPrice, scale: 2, color: Palette.banana)
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(PixelButtonStyle())
                            .disabled(busy)
                            .accessibilityLabel("\(Store.tipNames[min(index, Store.tipNames.count - 1)].capitalized) tip, \(product.displayPrice)")
                        }
                    }
                }
            }
        }
    }

    private func tip(_ product: Product) async {
        Haptics.tap()
        busy = true
        let scene = UIApplication.shared.connectedScenes.first { $0.activationState == .foregroundActive }
        let outcome = await Store.shared.buy(product, in: scene)
        busy = false
        if outcome == .success {
            Haptics.success()
            Sounds.shared.play(.goalBeaten)
            thanks = true
        }
    }
}

struct AboutPanel: View {
    var body: some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: 12) {
                PixelImage(canvas: LogoArt.canvas(), scale: 4, label: "Time to Banana logo")
                    .frame(maxWidth: .infinity)
                PixelText("WHAT'S A TIME TO BANANA?", scale: 2, color: Palette.banana)
                PixelText("It's how we rate a race. Forget the medal and the T-shirt: when you cross the finish line, how long does it take to get your hands on a banana? A great race has the bananas waiting right past the timing mat. A bad one sends you on a hunt through the crowd. Low TTB, good race.",
                          scale: 2)
                PixelText("Everything you save stays on this phone. Deleting the app deletes your journal.",
                          scale: 2, color: Palette.lightGrey)
                PixelText("MADE BY TUESDAY GAMES", scale: 2, color: Palette.lightGrey)
            }
        }
    }
}
