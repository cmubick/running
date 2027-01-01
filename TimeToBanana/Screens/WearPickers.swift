//
//  WearPickers.swift
//  TimeToBanana
//
//  Changing where and when on the Wear tab. Places: current location first,
//  then starred and recent places, then a search by city or postal code.
//  Time: now, or any date and time up to 10 days ahead (as far as forecasts go).
//

import SwiftUI
import UIKit

struct PlacePicker: View {
    @Environment(WearModel.self) private var wear
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [Place] = []
    @State private var searching = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SheetHeader(title: "WHERE?") { dismiss() }
            TextField("City or postal code", text: $query)
                .textFieldStyle(.plain)
                .font(.system(size: 17, weight: .bold, design: .monospaced))
                .foregroundStyle(Palette.white.color)
                .padding(10)
                .background(Palette.panel.color)
                .overlay(Rectangle().stroke(Palette.panelLight.color, lineWidth: 3))
                .submitLabel(.search)
                .autocorrectionDisabled()
                .onSubmit { Task { await search() } }
                .task(id: query) {
                    try? await Task.sleep(for: .milliseconds(450))
                    await search()
                }
                .padding(.horizontal, 16)
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if wear.locationService.status != .denied {
                        row(nil, label: "CURRENT LOCATION")
                    }
                    if !results.isEmpty {
                        PixelText("FOUND", scale: 2, color: Palette.banana)
                        ForEach(results, id: \.self) { row($0, label: $0.name) }
                    } else if searching {
                        PixelText("LOOKING...", scale: 2, color: Palette.lightGrey)
                    } else if query.count >= 2 {
                        PixelText("NO PLACES FOUND", scale: 2, color: Palette.lightGrey)
                    }
                    if !wear.savedPlaces.quickPicks.isEmpty {
                        PixelText("YOUR PLACES", scale: 2, color: Palette.banana)
                            .padding(.top, 8)
                        ForEach(wear.savedPlaces.quickPicks, id: \.self) { place in
                            HStack {
                                row(place, label: place.name)
                                Button {
                                    Haptics.tick()
                                    wear.savedPlaces.toggleFavorite(place)
                                } label: {
                                    PixelText(wear.savedPlaces.isFavorite(place) ? "★" : "☆", scale: 2,
                                              color: Palette.banana)
                                }
                                .accessibilityLabel(wear.savedPlaces.isFavorite(place) ? "Unstar" : "Star")
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .background(Palette.night.color.ignoresSafeArea())
        .presentationDetents([.large])
    }

    private func row(_ place: Place?, label: String) -> some View {
        Button {
            app.feedback()
            Task { await wear.pick(place) }
            dismiss()
        } label: {
            HStack(spacing: 6) {
                PixelImage(canvas: MiscArt.icon(MiscArt.pin), scale: 2)
                PixelText(label, scale: 2)
                Spacer()
            }
        }
        .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
    }

    private func search() async {
        guard query.trimmingCharacters(in: .whitespaces).count >= 2 else {
            results = []
            return
        }
        searching = true
        results = await wear.locationService.search(query)
        searching = false
    }
}

struct TimePicker: View {
    @Environment(WearModel.self) private var wear
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date()

    /// The end of the last day with an hourly forecast.
    private var latest: Date {
        let calendar = wear.calendar
        let start = calendar.startOfDay(for: Date())
        let end = calendar.date(byAdding: .day, value: Tuning.hourlyDays + 1, to: start) ?? Date()
        return end.addingTimeInterval(-60)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SheetHeader(title: "WHEN?") { dismiss() }
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    app.feedback()
                    Task { await wear.pick(date: nil) }
                    dismiss()
                } label: {
                    PixelText("NOW", scale: 2).frame(maxWidth: .infinity)
                }
                .buttonStyle(PixelButtonStyle())
                PixelText("OR PICK A DAY AND TIME", scale: 2, color: Palette.banana)
                QuarterHourPicker(date: $date, range: Date()...latest, timeZone: wear.calendar.timeZone)
                    .tint(Palette.banana.color)
                    .colorScheme(.dark)
                Button {
                    app.feedback()
                    Task { await wear.pick(date: date) }
                    dismiss()
                } label: {
                    PixelText("USE \(Format.when(date, calendar: wear.calendar))", scale: 2).frame(maxWidth: .infinity)
                }
                .buttonStyle(PixelButtonStyle(fill: Palette.green, edge: Palette.darkGreen))
                PixelText("FORECASTS GO 10 DAYS AHEAD.", scale: 1, color: Palette.lightGrey)
            }
            .padding(.horizontal, 16)
            Spacer()
        }
        .background(Palette.night.color.ignoresSafeArea())
        .onAppear {
            date = max(QuarterHourPicker.earliest(), QuarterHourPicker.rounded(min(wear.date ?? Date(), latest)))
        }
    }
}

/// The calendar and a time that moves in 15-minute steps, so a run time is
/// quick to pick (7:00, 7:15, 7:30...) instead of scrolling past every minute.
/// SwiftUI's DatePicker can't step, so this is UIKit's.
struct QuarterHourPicker: UIViewRepresentable {
    @Binding var date: Date
    let range: ClosedRange<Date>
    /// The place's, so 7:00 is 7:00 there.
    var timeZone = TimeZone.current

    static let minutes = 15

    /// The nearest quarter hour.
    static func rounded(_ date: Date) -> Date {
        let step = Double(minutes * 60)
        return Date(timeIntervalSinceReferenceDate: (date.timeIntervalSinceReferenceDate / step).rounded() * step)
    }

    /// The first quarter hour that hasn't passed yet.
    static func earliest(after now: Date = Date()) -> Date {
        let step = Double(minutes * 60)
        return Date(timeIntervalSinceReferenceDate: (now.timeIntervalSinceReferenceDate / step).rounded(.up) * step)
    }

    func makeUIView(context: Context) -> UIDatePicker {
        let picker = UIDatePicker()
        picker.datePickerMode = .dateAndTime
        picker.preferredDatePickerStyle = .inline
        picker.minuteInterval = Self.minutes
        picker.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .valueChanged)
        picker.setContentHuggingPriority(.defaultHigh, for: .vertical)
        return picker
    }

    func updateUIView(_ picker: UIDatePicker, context: Context) {
        context.coordinator.parent = self
        picker.timeZone = timeZone
        // The first choice is the next quarter hour, not one already past.
        picker.minimumDate = Self.earliest(after: range.lowerBound)
        picker.maximumDate = range.upperBound
        if abs(picker.date.timeIntervalSince(date)) > 1 { picker.setDate(date, animated: false) }
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject {
        var parent: QuarterHourPicker
        init(parent: QuarterHourPicker) { self.parent = parent }

        @objc func changed(_ picker: UIDatePicker) {
            parent.date = picker.date
        }
    }
}

/// A sheet's title with a DONE button.
struct SheetHeader: View {
    let title: String
    let done: () -> Void
    @Environment(AppModel.self) private var app

    var body: some View {
        HStack {
            PixelText(title, scale: 3, color: Palette.banana)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button {
                app.feedback()
                done()
            } label: {
                PixelText("DONE", scale: 2)
            }
            .buttonStyle(PixelButtonStyle())
        }
        .padding(16)
    }
}
