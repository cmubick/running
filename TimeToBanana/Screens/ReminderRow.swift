//
//  ReminderRow.swift
//  TimeToBanana
//
//  Under the best time to run: a button to be told 15 minutes before it, or
//  the reminder that's set, to cancel or move.
//

import SwiftUI
import UIKit

struct ReminderRow: View {
    /// The best time being shown, or nil on a day without one.
    let window: RunWindow?
    let calendar: Calendar
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    private var service: ReminderService { .shared }

    var body: some View {
        let pending = service.pending()
        VStack(alignment: .leading, spacing: 8) {
            if let pending {
                PixelText("REMINDER SET FOR \(Format.when(pending.fires, calendar: pending.calendar))", scale: 2,
                          color: Palette.banana)
                if service.denied { notificationsOff }
                if let window, window.start != pending.start, canRemind(window) {
                    setButton("MOVE IT TO \(Format.when(RunReminder.fires(for: window.start), calendar: calendar))", window)
                }
                Button {
                    app.feedback()
                    service.cancel()
                } label: {
                    PixelText("CANCEL REMINDER", scale: 2).frame(maxWidth: .infinity)
                }
                .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
            } else if let window {
                if canRemind(window) {
                    setButton("REMIND ME \(Self.minutes) MIN BEFORE", window)
                    if service.denied { notificationsOff }
                } else if window.start > Date() {
                    PixelText("STARTS SOON: GET READY!", scale: 2, color: Palette.banana)
                }
            }
        }
    }

    private static let minutes = Int(Tuning.reminderLead / 60)

    private func canRemind(_ window: RunWindow) -> Bool { RunReminder.fires(for: window.start) > Date() }

    private func setButton(_ title: String, _ window: RunWindow) -> some View {
        Button {
            app.feedback()
            Task {
                if await service.set(RunReminder(window: window, timeZone: calendar.timeZone)) { Haptics.success() }
            }
        } label: {
            PixelText(title, scale: 2).frame(maxWidth: .infinity)
        }
        .buttonStyle(PixelButtonStyle())
    }

    private var notificationsOff: some View {
        VStack(alignment: .leading, spacing: 6) {
            PixelText("NOTIFICATIONS ARE OFF, SO THERE'S NO WAY TO REMIND YOU.", scale: 1, color: Palette.orange)
            Button {
                app.feedback()
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
            } label: {
                PixelText("TURN THEM ON IN SETTINGS", scale: 1)
            }
            .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
        }
    }
}
