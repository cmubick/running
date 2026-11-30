//
//  HealthPanel.swift
//  TimeToBanana
//
//  Turning the Apple Health import on and off, and how the last sync went.
//  On ME, and at the top of the journal until it's on.
//

import SwiftUI

struct HealthPanel: View {
    /// The short version for the top of the journal.
    var compact = false
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    var body: some View {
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
                        PixelText("MISSING RUNS? IN THE HEALTH APP, CHECK THAT TTB RUNNING CAN READ WORKOUTS, AND THAT YOUR WATCH'S APP (GARMIN CONNECT, STRAVA...) WRITES TO HEALTH. FOR RUNS TO COME IN WHILE THE APP IS CLOSED, LEAVE BACKGROUND APP REFRESH ON.",
                                  scale: 1, color: Palette.lightGrey)
                    }
                } else {
                    PixelText("Bring in your runs from Apple Health, Garmin, Strava and anything else that saves to Health, then add notes. New runs keep coming in by themselves.",
                              scale: 2)
                    button("IMPORT MY RUNS", fill: Palette.green, edge: Palette.darkGreen) {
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
        case .synced(let added):
            let new = added == 0 ? "NO NEW RUNS" : (added == 1 ? "1 NEW RUN" : "\(added) NEW RUNS")
            return "UP TO DATE: \(new). NEW RUNS COME IN BY THEMSELVES."
        case .unavailable: return "APPLE HEALTH ISN'T ON THIS DEVICE."
        case .failed: return "COULDN'T READ APPLE HEALTH. TRY SYNC NOW."
        }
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
