//
//  PaceScreen.swift
//  TimeToBanana
//
//  The Pace Calculator (requirements 4): one input with a dropdown for what it
//  is, then what it means in every other unit, then race estimates. Nothing
//  to submit: the lists update as you type. The last input is remembered.
//

import SwiftUI

struct PaceScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(JournalModel.self) private var journal
    @State private var kind: PaceInput = .pacePerMile
    @State private var text = ""
    @State private var loaded = false
    @FocusState private var typing: Bool

    private static let kindKey = "paceKind"
    private static let textKey = "paceText"

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "PACE")
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    inputPanel
                    let result = PaceMath.speed(input: kind, text: text)
                    switch result {
                    case .empty:
                        PixelPanel {
                            PixelText("Type a pace, a speed or a race time to see all the rest.", scale: 2,
                                      color: Palette.lightGrey)
                        }
                    case .hmm:
                        PixelPanel {
                            HStack(spacing: 12) {
                                PixelImage(canvas: MiscArt.face(1), scale: 3)
                                VStack(alignment: .leading, spacing: 4) {
                                    PixelText("HMM?", scale: 3, color: Palette.banana)
                                    PixelText("That doesn't look like a real run. Check the time?", scale: 2)
                                }
                            }
                        }
                    case .ok(let speed):
                        conversions(speed: speed)
                        estimates(speed: speed)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onAppear(perform: load)
        .onChange(of: text) { old, new in
            if new.count > old.count { Sounds.shared.play(.digit) }
            UserDefaults.standard.set(new, forKey: Self.textKey)
        }
        .onChange(of: kind) { _, new in
            UserDefaults.standard.set(new.rawValue, forKey: Self.kindKey)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { typing = false }
            }
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        let defaults = UserDefaults.standard
        kind = defaults.string(forKey: Self.kindKey).flatMap(PaceInput.init(rawValue:))
            ?? PaceInput.regionDefault(app.settings.distanceUnit)
        text = defaults.string(forKey: Self.textKey) ?? ""
    }

    // MARK: Input

    private var inputPanel: some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: 10) {
                Menu {
                    ForEach(PaceInput.allCases, id: \.self) { choice in
                        Button(choice.name.capitalized) {
                            Haptics.tick()
                            Sounds.shared.play(.click)
                            if choice.isSpeed != kind.isSpeed { text = "" }
                            kind = choice
                        }
                    }
                } label: {
                    HStack {
                        PixelText(kind.name, scale: 2)
                        Spacer()
                        PixelText("▼", scale: 2, color: Palette.banana)
                    }
                    .padding(10)
                    .background(Palette.panelLight.color)
                    .overlay(Rectangle().stroke(Palette.black.color, lineWidth: 3))
                }
                .accessibilityLabel("Input type: \(kind.name.capitalized)")

                if !journal.records.isEmpty {
                    Menu {
                        ForEach(journal.records, id: \.distance) { record in
                            Button("\(record.distance.name.capitalized) PR · \(PaceMath.time(record.seconds))") {
                                Haptics.tick()
                                if let input = record.distance.paceInput { kind = input }
                                text = TimeDigitsField.digits(for: record.seconds)
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            PixelImage(canvas: MiscArt.medalCanvas(), scale: 1)
                            PixelText("START FROM MY PR", scale: 1, color: Palette.banana)
                        }
                    }
                    .accessibilityLabel("Start from one of my personal records")
                }
                ZStack(alignment: .leading) {
                    // What's shown: the digits with their colons, in big pixels.
                    HStack {
                        PixelText(shown, scale: 5, color: text.isEmpty ? Palette.grey : Palette.white)
                        Spacer()
                        if !text.isEmpty {
                            Button {
                                Haptics.tap()
                                text = ""
                            } label: {
                                PixelText("CLEAR", scale: 2)
                            }
                            .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
                        }
                    }
                    // The real text field, invisible, on top of the number.
                    TextField("", text: $text)
                        .keyboardType(kind.isSpeed ? .decimalPad : .numberPad)
                        .focused($typing)
                        .foregroundStyle(.clear)
                        .tint(.clear)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .padding(.trailing, text.isEmpty ? 0 : 90)
                        .onChange(of: text) { _, new in
                            let cleaned = clean(new)
                            if cleaned != new { text = cleaned }
                        }
                        .accessibilityLabel(kind.name.capitalized)
                        .accessibilityValue(shown)
                }
                .contentShape(Rectangle())
                .onTapGesture { typing = true }
            }
        }
    }

    private var shown: String {
        if kind.isSpeed { return text.isEmpty ? "0.0" : text }
        let digits = text.filter(\.isNumber)
        let hours = kind.alwaysHours || digits.count > 4
        return PaceMath.display(digits: digits, alwaysHours: hours)
    }

    /// Digits only for times (up to the kind's longest); a number with one decimal for speeds.
    private func clean(_ value: String) -> String {
        if kind.isSpeed {
            var whole = "", decimal = ""
            var seenPoint = false
            for character in value {
                if character == "." || character == "," {
                    seenPoint = true
                } else if character.isNumber {
                    if seenPoint {
                        if decimal.isEmpty { decimal.append(character) }
                    } else if whole.count < 3 {
                        whole.append(character)
                    }
                }
            }
            return seenPoint ? (whole.isEmpty ? "0" : whole) + "." + decimal : whole
        }
        return String(value.filter(\.isNumber).prefix(kind.maxDigits))
    }

    // MARK: Results

    private func conversions(speed: Double) -> some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: 8) {
                PixelText("AT THIS PACE", scale: 2, color: Palette.banana)
                ForEach(PaceMath.conversions(speed: speed), id: \.kind) { row in
                    resultRow(label: row.kind.short, value: PaceMath.text(row), highlighted: row.kind == kind)
                }
            }
        }
    }

    private func estimates(speed: Double) -> some View {
        let k = PaceMath.fatigue(settings: app.settings)
        let rows = PaceMath.estimates(input: kind, speed: speed, k: k, unit: app.settings.distanceUnit)
        let unit = app.settings.distanceUnit == .miles ? "/MI" : "/KM"
        let source = kind.isRace ? "FROM YOUR \(kind.short) TIME" : "IF YOU CAN RACE A 5K AT THIS PACE"
        return PixelPanel {
            VStack(alignment: .leading, spacing: 8) {
                PixelText("RACE ESTIMATES", scale: 2, color: Palette.banana)
                PixelText("\(source). LONGER RACES ARE SLOWER (K = \(String(format: "%.2f", k))).", scale: 1,
                          color: Palette.lightGrey)
                ForEach(rows, id: \.kind) { row in
                    resultRow(label: row.kind.short,
                              value: PaceMath.text(row) + " · " + PaceMath.time(row.pace ?? 0) + unit,
                              highlighted: false)
                }
                PixelText("ESTIMATES ASSUME YOU TRAINED FOR THE DISTANCE. FADE MORE OR LESS? CHANGE K ON ME.", scale: 1,
                          color: Palette.lightGrey)
                PixelText("ULTRA TIMES ARE A BEST CASE: FLAT GROUND, NO LONG STOPS OR SLEEP. TRAILS AND CLIMBS TAKE LONGER.",
                          scale: 1, color: Palette.lightGrey)
            }
        }
    }

    private func resultRow(label: String, value: String, highlighted: Bool) -> some View {
        HStack {
            PixelText(label, scale: 2, color: highlighted ? Palette.black : Palette.lightGrey, shadow: highlighted ? nil : Palette.black)
            Spacer()
            PixelText(value, scale: 2, color: highlighted ? Palette.black : Palette.white, shadow: highlighted ? nil : Palette.black)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(highlighted ? Palette.banana.color : Color.clear)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label.capitalized): \(value)")
    }
}
