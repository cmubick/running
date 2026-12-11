//
//  FormFields.swift
//  TimeToBanana
//
//  Inputs for the journal's forms: text, times typed as digits (colons filled
//  in), distances in the runner's units, whole numbers and the feeling faces.
//  Typing uses the system keyboard; what's shown is in the pixel font.
//

import SwiftUI

/// A label over its input.
struct FieldLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        PixelText(text, scale: 2, color: Palette.lightGrey)
    }
}

struct PixelTextField: View {
    let label: String
    @Binding var text: String
    var placeholder = ""
    var axis: Axis = .horizontal
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(label)
            TextField(placeholder, text: $text, axis: axis)
                .keyboardType(keyboard)
                .font(.system(size: 17, weight: .semibold, design: .monospaced))
                .foregroundStyle(Palette.white.color)
                .lineLimit(axis == .vertical ? 3...8 : 1...1)
                .padding(10)
                .background(Palette.black.color.opacity(0.35))
                .overlay(Rectangle().stroke(Palette.panelLight.color, lineWidth: 2))
                .accessibilityLabel(label.capitalized)
        }
    }
}

/// A time typed as digits: "2215" shows as 22:15.
struct TimeDigitsField: View {
    let label: String
    @Binding var seconds: Double?
    var alwaysHours = false
    @State private var digits = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(label)
            ZStack(alignment: .leading) {
                PixelText(shown, scale: 3, color: digits.isEmpty ? Palette.grey : Palette.white)
                    .padding(10)
                TextField("", text: $digits)
                    .keyboardType(.numberPad)
                    .focused($focused)
                    .foregroundStyle(.clear)
                    .tint(.clear)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .accessibilityLabel(label.capitalized)
                    .accessibilityValue(digits.isEmpty ? "Empty" : shown)
            }
            .background(Palette.black.color.opacity(0.35))
            .overlay(Rectangle().stroke(focused ? Palette.banana.color : Palette.panelLight.color, lineWidth: 2))
            .contentShape(Rectangle())
            .onTapGesture { focused = true }
        }
        .onAppear { digits = TimeDigitsField.digits(for: seconds) }
        .onChange(of: digits) { _, new in
            let cleaned = String(new.filter(\.isNumber).prefix(6))
            if cleaned != new { digits = cleaned; return }
            if !cleaned.isEmpty { Sounds.shared.play(.digit) }
            seconds = cleaned.isEmpty ? nil : PaceMath.seconds(fromDigits: cleaned)
        }
    }

    private var shown: String {
        PaceMath.display(digits: digits, alwaysHours: alwaysHours || digits.count > 4)
    }

    static func digits(for seconds: Double?) -> String {
        guard let seconds, seconds > 0 else { return "" }
        let total = Int(seconds.rounded())
        let hours = total / 3600, minutes = (total % 3600) / 60, secs = total % 60
        return hours > 0 ? String(format: "%d%02d%02d", hours, minutes, secs) : String(format: "%d%02d", minutes, secs)
    }
}

/// A distance in the runner's units, stored in meters.
struct DistanceField: View {
    let label: String
    @Binding var meters: Double?
    let unit: DistanceUnit
    @State private var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel("\(label) (\(unit.short))")
            TextField("0.0", text: $text)
                .keyboardType(.decimalPad)
                .font(.system(size: 20, weight: .bold, design: .monospaced))
                .foregroundStyle(Palette.white.color)
                .padding(10)
                .background(Palette.black.color.opacity(0.35))
                .overlay(Rectangle().stroke(Palette.panelLight.color, lineWidth: 2))
                .accessibilityLabel("\(label.capitalized) in \(unit == .miles ? "miles" : "kilometers")")
        }
        .onAppear {
            if let meters { text = String(format: "%.2f", meters / unit.meters).replacingOccurrences(of: ".00", with: "") }
        }
        .onChange(of: text) { _, new in
            let value = Double(new.replacingOccurrences(of: ",", with: "."))
            meters = value.map { $0 * unit.meters }
        }
    }
}

/// A whole number, like a finishing place.
struct NumberField: View {
    let label: String
    @Binding var value: Int?
    @State private var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(label)
            TextField("-", text: $text)
                .keyboardType(.numberPad)
                .font(.system(size: 20, weight: .bold, design: .monospaced))
                .foregroundStyle(Palette.white.color)
                .padding(10)
                .background(Palette.black.color.opacity(0.35))
                .overlay(Rectangle().stroke(Palette.panelLight.color, lineWidth: 2))
                .accessibilityLabel(label.capitalized)
        }
        .onAppear { text = value.map(String.init) ?? "" }
        .onChange(of: text) { _, new in value = Int(new.filter(\.isNumber)) }
    }
}

/// Five pixel faces, awful to great. Tap the chosen one again to clear it.
struct FeelingPicker: View {
    @Binding var feeling: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel("HOW IT FELT")
            HStack(spacing: 10) {
                ForEach(0..<5, id: \.self) { index in
                    Button {
                        Haptics.tick()
                        Sounds.shared.play(.click)
                        feeling = feeling == index ? nil : index
                    } label: {
                        PixelImage(canvas: MiscArt.face(index, dimmed: feeling != nil && feeling != index), scale: 3)
                            .padding(3)
                            .overlay(Rectangle().stroke(feeling == index ? Palette.banana.color : .clear, lineWidth: 2))
                    }
                    .accessibilityLabel(MiscArt.faceNames[index].capitalized)
                    .accessibilityAddTraits(feeling == index ? .isSelected : [])
                }
            }
        }
    }
}

/// Run, walk, hike or bike, as four icon buttons, and INDOORS (a treadmill or
/// stationary bike) for the ones that can be.
struct ActivityPicker: View {
    @Binding var activity: Activity
    @Binding var indoors: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel("ACTIVITY")
            HStack(spacing: 6) {
                ForEach(Activity.allCases, id: \.self) { choice in
                    let chosen = activity == choice
                    Button {
                        Haptics.tick()
                        Sounds.shared.play(.click)
                        activity = choice
                        if !choice.canBeIndoors { indoors = false }
                    } label: {
                        VStack(spacing: 4) {
                            PixelImage(canvas: ActivityArt.canvas(choice, color: chosen ? Palette.black : Palette.white),
                                       scale: 2)
                            PixelText(choice.name, scale: 1, color: chosen ? Palette.black : Palette.white)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PixelButtonStyle(fill: chosen ? Palette.banana : Palette.panelLight,
                                                  edge: chosen ? Palette.gold : Palette.black))
                    .accessibilityLabel(choice.noun)
                    .accessibilityAddTraits(chosen ? .isSelected : [])
                }
            }
            if activity.canBeIndoors {
                PixelToggleRow(title: activity == .bike ? "STATIONARY BIKE" : "TREADMILL", isOn: $indoors)
            }
        }
    }
}
