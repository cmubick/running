//
//  MeBuilders.swift
//  TimeToBanana
//
//  The ME screen's runner builder, buddy picker, and Wear and Pace settings.
//

import SwiftUI

// MARK: - Runner builder

struct RunnerBuilder: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let preview = Outfit(head: .cap, top: .shortSleeve, jacket: .none, hands: .none, bottoms: .shorts)

    var body: some View {
        @Bindable var app = app
        PixelPanel {
            VStack(alignment: .leading, spacing: 14) {
                PixelText("YOUR RUNNER", scale: 2, color: Palette.banana)
                TimelineView(.periodic(from: .now, by: 0.25)) { timeline in
                    let frame = reduceMotion ? 1 : Int(timeline.date.timeIntervalSinceReferenceDate / 0.25)
                    let step = frame % 4
                    let pose: RunnerPose = step == 0 ? .jogLeft : (step == 2 ? .jogRight : .stand)
                    HStack(alignment: .bottom, spacing: 12) {
                        PixelImage(canvas: RunnerArt.canvas(look: app.look, outfit: previewOutfit, pose: pose,
                                                            frame: frame / 2), scale: 4,
                                   label: "Your runner")
                        PixelImage(canvas: RunnerArt.canvas(look: app.look, outfit: coldOutfit, pose: .stand), scale: 4)
                            .accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity)
                }

                FieldLabel("START FROM")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(RunnerLook.presets.enumerated()), id: \.offset) { index, preset in
                            Button {
                                app.feedback()
                                var look = preset
                                look.buddy = app.look.buddy
                                look.bandana = app.look.bandana
                                app.look = look
                            } label: {
                                PixelImage(canvas: RunnerArt.canvas(look: preset, outfit: preview), scale: 2)
                                    .padding(4)
                                    .background(Palette.panelLight.color)
                            }
                            .accessibilityLabel("Runner \(index + 1)")
                        }
                    }
                }

                FieldLabel("SKIN")
                SwatchRow(choices: SkinTone.allCases, selection: $app.look.skin) { PixelColor($0.hex) } label: { "\($0.rawValue) skin" }

                HStack {
                    FieldLabel("HAIR")
                    Spacer()
                    Stepper3(label: app.look.hairStyle.name) {
                        app.look.hairStyle = ColorChoice.cycle(app.look.hairStyle, in: HairStyle.allCases, step: $0)
                    }
                }
                SwatchRow(choices: HairColor.allCases, selection: $app.look.hairColor) { PixelColor($0.hex) } label: { "\($0.name.lowercased()) hair" }

                PixelText("CLOTHES COLORS", scale: 2, color: Palette.banana)
                    .padding(.top, 6)
                PixelText("WHATEVER THE WEATHER PICKS, IT DRAWS IN THESE.", scale: 1, color: Palette.lightGrey)
                clothes("HAT AND GAITER", $app.look.hatColor)
                clothes("TOP", $app.look.topColor)
                clothes("JACKET", $app.look.jacketColor)
                clothes("GLOVES", $app.look.glovesColor)
                clothes("BOTTOMS", $app.look.bottomsColor)
                clothes("SHOES", $app.look.shoesColor)
            }
        }
    }

    private var previewOutfit: Outfit {
        Outfit(head: .cap, top: .shortSleeve, hands: .none, bottoms: .shorts, extras: [])
    }

    private var coldOutfit: Outfit {
        Outfit(head: .beanie, top: .longSleeve, jacket: .light, hands: .lightGloves, bottoms: .tights)
    }

    private func clothes(_ title: String, _ selection: Binding<ColorChoice>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(title)
            SwatchRow(choices: ColorChoice.allCases, selection: selection) { PixelColor($0) } label: { "\($0.name.lowercased()) \(title.lowercased())" }
        }
    }
}

/// A row of color squares, the chosen one ringed in yellow.
struct SwatchRow<Choice: Hashable>: View {
    let choices: [Choice]
    @Binding var selection: Choice
    let color: (Choice) -> PixelColor
    let label: (Choice) -> String

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(choices, id: \.self) { choice in
                    let chosen = choice == selection
                    Button {
                        Haptics.tick()
                        Sounds.shared.play(.click)
                        selection = choice
                    } label: {
                        Rectangle()
                            .fill(color(choice).color)
                            .frame(width: 28, height: 28)
                            .overlay(Rectangle().stroke(Palette.black.color, lineWidth: 2))
                            .padding(3)
                            .overlay(Rectangle().stroke(chosen ? Palette.banana.color : .clear, lineWidth: 3))
                    }
                    .accessibilityLabel(label(choice).capitalized)
                    .accessibilityAddTraits(chosen ? .isSelected : [])
                }
            }
            .padding(2)
        }
    }
}

/// < LABEL > buttons for stepping through choices.
struct Stepper3: View {
    let label: String
    let step: (Int) -> Void

    var body: some View {
        HStack(spacing: 6) {
            arrow("<", -1)
            PixelText(label, scale: 2)
                .frame(minWidth: 60)
            arrow(">", 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label.capitalized)
        .accessibilityAdjustableAction { direction in step(direction == .increment ? 1 : -1) }
    }

    private func arrow(_ text: String, _ by: Int) -> some View {
        Button {
            Haptics.tick()
            Sounds.shared.play(.click)
            step(by)
        } label: {
            PixelText(text, scale: 2)
        }
        .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black, horizontalPadding: 10))
        // Arrows keep their size; the label beside them gives way first.
        .fixedSize()
    }
}

// MARK: - Buddy

struct BuddyPicker: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var app = app
        PixelPanel {
            VStack(alignment: .leading, spacing: 12) {
                PixelText("RUNNING BUDDY", scale: 2, color: Palette.banana)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96))], spacing: 8) {
                    ForEach(DogBreed.allCases, id: \.self) { dog in
                        buddyButton(dog)
                    }
                    buddyButton(nil)
                }
                FieldLabel("BANDANA")
                SwatchRow(choices: ColorChoice.allCases, selection: $app.look.bandana) { PixelColor($0) }
                    label: { "\($0.name.lowercased()) bandana" }
            }
        }
    }

    private func buddyButton(_ dog: DogBreed?) -> some View {
        let chosen = app.look.buddy == dog
        return Button {
            Haptics.tick()
            Sounds.shared.play(dog == nil ? .click : .bark)
            app.look.buddy = dog
        } label: {
            VStack(spacing: 4) {
                if let dog {
                    PixelImage(canvas: DogArt.canvas(dog, bandana: app.look.bandana), scale: 2)
                } else {
                    PixelText("NONE", scale: 2).frame(height: 30)
                }
                PixelText(dog?.name ?? "RUN ALONE", scale: 1, color: chosen ? Palette.banana : Palette.lightGrey)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(4)
            .background(chosen ? Palette.panelLight.color : Color.clear)
            .overlay(Rectangle().stroke(chosen ? Palette.banana.color : Palette.panelLight.color, lineWidth: 2))
        }
        .accessibilityLabel(dog?.name.capitalized ?? "No buddy")
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}

// MARK: - Wear settings

struct WearSettingsPanel: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var app = app
        let unit = app.settings.temperatureUnit
        PixelPanel {
            VStack(alignment: .leading, spacing: 14) {
                PixelText("WHAT TO WEAR", scale: 2, color: Palette.banana)
                HStack {
                    FieldLabel("I RUN")
                    Spacer()
                    Stepper3(label: app.settings.runsWarmth.name) {
                        let all = RunsWarmth.allCases
                        guard let index = all.firstIndex(of: app.settings.runsWarmth) else { return }
                        app.settings.runsWarmth = all[max(0, min(all.count - 1, index + $0))]
                    }
                }
                temperatureRow("IDEAL TEMPERATURE", $app.settings.idealTemperature, unit)
                temperatureRow("SHORTS DOWN TO", $app.settings.shortsDownTo, unit)
                temperatureRow("GLOVES FROM", $app.settings.glovesFrom, unit)
                PixelChoiceRow(title: "DEFAULT HAT", choices: DefaultHat.allCases,
                               selection: $app.settings.defaultHat) { $0.name }
                PixelChoiceRow(title: "FULL-LENGTH BOTTOMS", choices: LongBottoms.allCases,
                               selection: $app.settings.longBottoms) { $0.name }
            }
        }
    }

    /// A temperature setting stepped one degree at a time in the runner's unit.
    private func temperatureRow(_ title: String, _ value: Binding<Double>, _ unit: TemperatureUnit) -> some View {
        HStack {
            FieldLabel(title)
            Spacer()
            Stepper3(label: Format.temperature(value.wrappedValue, unit)) { step in
                // Whole degrees in the unit shown.
                let shown = Double(unit.display(fahrenheit: value.wrappedValue) + step)
                value.wrappedValue = unit == .fahrenheit ? shown : Units.fahrenheit(fromCelsius: shown)
            }
        }
    }
}

// MARK: - Best time to run

struct WindowSettingsPanel: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var app = app
        PixelPanel {
            VStack(alignment: .leading, spacing: 14) {
                PixelText("BEST TIME TO RUN", scale: 2, color: Palette.banana)
                row("RUN LENGTH", Format.length(minutes: app.settings.windowMinutes)) { app.settings.stepWindowLength($0) }
                row("NOT BEFORE", Format.hour(app.settings.windowEarliest)) { app.settings.stepWindowEarliest($0) }
                row("DONE BY", Format.hour(app.settings.windowLatest)) { app.settings.stepWindowLatest($0) }
                tolerance("RAIN AND SNOW", $app.settings.windowRain)
                tolerance("WIND", $app.settings.windowWind)
                tolerance("THE DARK", $app.settings.windowDark)
                PixelText("IT ALSO AIMS FOR YOUR IDEAL TEMPERATURE, ABOVE.", scale: 1, color: Palette.lightGrey)
            }
        }
    }

    private func row(_ title: String, _ value: String, step: @escaping (Int) -> Void) -> some View {
        HStack {
            FieldLabel(title)
            Spacer()
            Stepper3(label: value, step: step)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title.capitalized)
    }

    private func tolerance(_ title: String, _ value: Binding<Tolerance>) -> some View {
        PixelChoiceRow(title: title, choices: Tolerance.allCases, selection: value, fillsWidth: true) { $0.name }
    }
}

// MARK: - Pace settings

struct PaceSettingsPanel: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var app = app
        let k = PaceMath.fatigue(settings: app.settings)
        PixelPanel {
            VStack(alignment: .leading, spacing: 14) {
                PixelText("RACE ESTIMATES", scale: 2, color: Palette.banana)
                PixelChoiceRow(title: "EXPERIENCE", choices: Experience.allCases,
                               selection: Binding(get: { app.settings.experience },
                                                  set: { app.settings.experience = $0; app.settings.customFatigue = nil })) { $0.name }
                HStack {
                    FieldLabel("FADE FACTOR K")
                    Spacer()
                    PixelText(String(format: "%.2f", k), scale: 2, color: Palette.banana)
                }
                Slider(value: Binding(get: { k }, set: { app.settings.customFatigue = ($0 * 100).rounded() / 100 }),
                       in: 1.0...1.15, step: 0.01)
                    .tint(Palette.banana.color)
                    .accessibilityLabel("Fade factor")
                    .accessibilityValue(String(format: "%.2f", k))
                HStack {
                    PixelText("MACHINE", scale: 1, color: Palette.lightGrey)
                    Spacer()
                    PixelText("I FADE", scale: 1, color: Palette.lightGrey)
                }
                if app.settings.customFatigue != nil {
                    Button {
                        Haptics.tap()
                        app.settings.customFatigue = nil
                    } label: {
                        PixelText("USE MY EXPERIENCE", scale: 1)
                    }
                    .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
                }
            }
        }
    }
}

/// Cycling gear the rider has, for the bike outfit on the Wear tab
/// (requirements 11.7). All off: a ride dresses in everyday clothes.
struct CyclingGearPanel: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    PixelImage(canvas: ActivityArt.canvas(.bike), scale: 2)
                    PixelText("CYCLING GEAR", scale: 2, color: Palette.banana)
                }
                PixelText("TURN ON WHAT YOU HAVE. RIDES DRESS IN EVERYDAY CLOTHES UNTIL YOU DO.", scale: 1,
                          color: Palette.lightGrey)
                ForEach(CyclingGear.allCases, id: \.self) { gear in
                    PixelToggleRow(title: gear.name, isOn: Binding(
                        get: { app.settings.cyclingGear.contains(gear) },
                        set: { on in
                            var all = app.settings.cyclingGear.filter { $0 != gear }
                            if on { all.append(gear) }
                            app.settings.cyclingGear = CyclingGear.allCases.filter(all.contains)
                        }))
                }
            }
        }
    }
}
