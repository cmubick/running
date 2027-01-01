//
//  BestWindowPanel.swift
//  TimeToBanana
//
//  The best time to run on the day the Wear tab is showing (requirements 3.8),
//  with a bar for each hour. Tap the time to dress for it.
//

import SwiftUI

struct BestWindowPanel: View {
    let best: BestWindow
    @Environment(AppModel.self) private var app
    @Environment(WearModel.self) private var wear

    private static let barHeight = 40.0

    var body: some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: 8) {
                PixelText(title, scale: 2, color: Palette.banana)
                switch best.outcome {
                case .best(let window):
                    timeButton(window)
                    details(window)
                case .leastBad(let window):
                    timeButton(window)
                    if let worst = window.worst {
                        PixelText(Format.complaint(worst), scale: 2, color: Palette.orange)
                    }
                    details(window)
                case .storms:
                    PixelText("STORMS \(day). STAY IN, OR TRY THE TREADMILL.", scale: 2)
                case .nothingFits:
                    PixelText("IT'S DARK FOR ALL THE HOURS YOU'D RUN \(day). CHANGE THEM ON ME.", scale: 2)
                }
                ReminderRow(window: best.window, calendar: wear.calendar)
                bars
            }
        }
    }

    private var title: String {
        switch best.outcome {
        case .best: "BEST TIME TO RUN"
        case .leastBad: "LEAST BAD TIME TO RUN"
        case .storms, .nothingFits: "NO GOOD TIME TO RUN"
        }
    }

    private var day: String {
        Format.day(best.hours.first?.start ?? wear.date ?? Date(), calendar: wear.calendar)
    }

    private func timeButton(_ window: RunWindow) -> some View {
        let chosen = wear.date == window.start
        let time = Format.day(window.start, calendar: wear.calendar) + " "
            + Format.span(window.start, window.end, calendar: wear.calendar)
        return VStack(alignment: .leading, spacing: 4) {
            Button {
                app.feedback()
                Task { await wear.pick(date: window.start) }
            } label: {
                PixelText(time, scale: 2).frame(maxWidth: .infinity)
            }
            .buttonStyle(PixelButtonStyle(fill: Palette.green, edge: Palette.darkGreen))
            .disabled(chosen)
            .accessibilityLabel(time.capitalized)
            .accessibilityHint(chosen ? "The outfit is for this time" : "Shows the outfit for this time")
            PixelText(chosen ? "THE OUTFIT BELOW IS FOR THIS TIME" : "TAP TO DRESS FOR THIS TIME", scale: 1,
                      color: Palette.lightGrey)
        }
    }

    private func details(_ window: RunWindow) -> some View {
        PixelText(["FEELS LIKE \(Format.temperature(window.feelsLike, app.settings.temperatureUnit))",
                   "\(Int((window.rainChance * 100).rounded()))% RAIN",
                   "WIND \(Format.wind(window.windSpeed, app.settings.distanceUnit))"].joined(separator: " · "), scale: 1)
    }

    /// Taller is better. The window is banana yellow; hours ruled out are dark.
    @ViewBuilder private var bars: some View {
        if let first = best.hours.first, let last = best.hours.last, best.hours.count > 1 {
            VStack(spacing: 4) {
                HStack(alignment: .bottom, spacing: 3) {
                    ForEach(best.hours, id: \.start) { hour in
                        Rectangle()
                            .fill(color(hour).color)
                            .frame(maxWidth: .infinity)
                            .frame(height: max(3, Self.barHeight * hour.score / 100))
                    }
                }
                .frame(height: Self.barHeight, alignment: .bottom)
                HStack {
                    PixelText(Format.clock(first.start, calendar: wear.calendar), scale: 1, color: Palette.lightGrey)
                    Spacer()
                    PixelText("TALLER IS BETTER", scale: 1, color: Palette.lightGrey)
                    Spacer()
                    PixelText(Format.clock(last.start.addingTimeInterval(3600), calendar: wear.calendar), scale: 1,
                              color: Palette.lightGrey)
                }
            }
            .accessibilityHidden(true)
        }
    }

    private func color(_ hour: HourScore) -> PixelColor {
        if let window = best.window, hour.start < window.end, hour.start.addingTimeInterval(3600) > window.start {
            return Palette.banana
        }
        return hour.allowed ? Palette.farCityLight : Palette.darkGrey
    }
}
