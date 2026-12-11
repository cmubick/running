//
//  HealthPanel.swift
//  TimeToBanana
//
//  Turning the Apple Health import on and off, and how the last sync went.
//  On ME, and at the top of the journal until it's on. On ME, switches for
//  walks, hikes and rides (requirements 11.2); runs always come in.
//

import SwiftUI

struct HealthPanel: View {
    /// The short version for the top of the journal.
    var compact = false
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    var body: some View {
        @Bindable var app = app
        let importer = HealthImporter.shared
        PixelPanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    PixelImage(canvas: MiscArt.heartCanvas(), scale: 2)
                    PixelText("APPLE HEALTH", scale: 2, color: Palette.banana)
                }
                if app.settings.healthImport {
                    PixelText(statusText(importer.status), scale: 1, color: Palette.lightGrey)
                    HStack(spacing: 8) {
                        button("SYNC NOW", fill: Palette.panelLight, edge: Palette.black) {
                            Task { await importer.sync() }
                        }
                        if !compact {
                            button("TURN OFF", fill: Palette.panelLight, edge: Palette.black) {
                                app.settings.healthImport = false
                                importer.turnOff()
                            }
                        }
                    }
                    if !compact {
                        PixelText("ALONG WITH YOUR RUNS:", scale: 1, color: Palette.lightGrey)
                        switchRow("WALKS", isOn: $app.settings.importWalks)
                        PixelText("WALKS UNDER HALF A MILE STAY OUT.", scale: 1, color: Palette.lightGrey)
                        switchRow("HIKES", isOn: $app.settings.importHikes)
                        switchRow("RIDES", isOn: $app.settings.importRides)
                        switchRow("ALL TIME", isOn: $app.settings.importAllTime)
                        PixelText(app.settings.importAllTime
                                  ? "BRINGS IN EVERY WORKOUT HEALTH HAS. THE FIRST SYNC CAN TAKE A WHILE."
                                  : "BRINGS IN THE PAST 12 MONTHS. TURN ON ALL TIME FOR EVERYTHING BEFORE THAT.",
                                  scale: 1, color: Palette.lightGrey)
                        PixelText("MISSING WORKOUTS? IN THE HEALTH APP, CHECK THAT TTB RUNNING CAN READ WORKOUTS, AND THAT YOUR WATCH'S APP (GARMIN CONNECT, STRAVA...) WRITES TO HEALTH. FOR WORKOUTS TO COME IN WHILE THE APP IS CLOSED, LEAVE BACKGROUND APP REFRESH ON.",
                                  scale: 1, color: Palette.lightGrey)
                    }
                } else {
                    PixelText("Bring in your runs, walks, hikes and rides from Apple Health, Garmin, Strava and anything else that saves to Health, then add notes. Starts with the past 12 months; new ones keep coming in by themselves.",
                              scale: 2)
                    button("IMPORT MY WORKOUTS", fill: Palette.green, edge: Palette.darkGreen) {
                        app.settings.healthImport = true
                        Task { await importer.turnOn() }
                    }
                }
            }
        }
    }

    private func statusText(_ status: HealthImporter.Status) -> String {
        switch status {
        case .off, .syncing: return "SYNCING..."
        case .importing(let done, let total): return "BRINGING IN WORKOUTS: \(done) OF \(total)..."
        case .synced(let added):
            let new = added == 0 ? "NOTHING NEW" : (added == 1 ? "1 NEW WORKOUT" : "\(added) NEW WORKOUTS")
            return "UP TO DATE: \(new). NEW ONES COME IN BY THEMSELVES."
        case .unavailable: return "APPLE HEALTH ISN'T ON THIS DEVICE."
        case .failed: return "COULDN'T READ APPLE HEALTH. TRY SYNC NOW."
        }
    }

    /// A walks, hikes, rides or all time switch. Turning one on fetches from the start, so
    /// the ones skipped while it was off come in.
    private func switchRow(_ title: String, isOn: Binding<Bool>) -> some View {
        PixelToggleRow(title: title, isOn: Binding(get: { isOn.wrappedValue }, set: { on in
            isOn.wrappedValue = on
            if on { Task { await HealthImporter.shared.syncFromStart() } }
        }))
    }

    private func button(_ title: String, fill: PixelColor, edge: PixelColor, action: @escaping () -> Void) -> some View {
        Button {
            app.feedback()
            action()
        } label: {
            PixelText(title, scale: 2)
        }
        .buttonStyle(PixelButtonStyle(fill: fill, edge: edge))
    }
}
