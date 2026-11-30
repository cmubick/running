//
//  RunReplay.swift
//  TimeToBanana
//
//  The run played back as an 8-bit side-scroller: the runner and their buddy
//  jog across ground shaped by the run's real elevation, past a flag at every
//  mile or kilometer, under a sky that drifts by. A mini map shows the dot
//  moving along the route, and a HUD shows distance, time, pace and heart rate.
//  A whole run plays in about 30 seconds; the slider scrubs.
//

import SwiftUI

struct RunReplay: View {
    let details: RunDetails
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var progress = 0.0
    @State private var playing = true
    @State private var lastTick: Date?
    @State private var mapBackground: PixelCanvas?

    /// Real seconds for the whole run.
    private static let playSeconds = 30.0
    private static let sceneWidth = 120
    private static let sceneHeight = 64
    /// Meters of the run across the screen.
    private static let window = 320.0

    private var unit: DistanceUnit { app.settings.distanceUnit }

    var body: some View {
        let elevation = RunAnalysis.elevationByDistance(details)
        VStack(spacing: 12) {
            HStack {
                PixelText("REPLAY", scale: 3, color: Palette.banana)
                Spacer()
                Button {
                    app.feedback()
                    dismiss()
                } label: { PixelText("DONE", scale: 2) }
                .buttonStyle(PixelButtonStyle())
            }
            TimelineView(.animation(minimumInterval: 1.0 / 20, paused: !playing)) { timeline in
                let t = progress * details.durationSeconds
                let frame = Int(timeline.date.timeIntervalSinceReferenceDate * 8)
                VStack(spacing: 10) {
                    ZStack(alignment: .topTrailing) {
                        PixelImage(canvas: scene(at: t, elevation: elevation, frame: frame), scale: 3,
                                   label: "Your runner, replaying the run")
                        if !details.route.isEmpty,
                           let projection = RunArt.Projection(details.route, width: 40, height: 30, padding: 2) {
                            PixelImage(canvas: miniMap(projection, at: t), scale: 2)
                                .overlay(Rectangle().stroke(Palette.black.color, lineWidth: 2))
                                .padding(4)
                        }
                    }
                    .overlay(Rectangle().stroke(Palette.black.color, lineWidth: 3))
                    hud(at: t)
                }
                .onChange(of: timeline.date) { _, now in advance(to: now) }
            }
            HStack(spacing: 10) {
                Button {
                    app.feedback()
                    if progress >= 1 { progress = 0 }
                    playing.toggle()
                    lastTick = nil
                } label: {
                    PixelText(playing ? "PAUSE" : (progress >= 1 ? "AGAIN" : "PLAY"), scale: 2).frame(minWidth: 60)
                }
                .buttonStyle(PixelButtonStyle(fill: Palette.green, edge: Palette.darkGreen))
                Slider(value: $progress, in: 0...1) { editing in
                    if editing { playing = false }
                }
                .tint(Palette.banana.color)
                .accessibilityLabel("Replay position")
            }
            Spacer()
        }
        .padding(16)
        .background(Palette.night.color.ignoresSafeArea())
        .task {
            guard !details.route.isEmpty,
                  let projection = RunArt.Projection(details.route, width: 40, height: 30, padding: 2) else { return }
            mapBackground = await RunArt.mapBackground(projection)
        }
    }

    private func advance(to now: Date) {
        guard playing else { return }
        defer { lastTick = now }
        guard let lastTick else { return }
        progress = min(1, progress + now.timeIntervalSince(lastTick) / Self.playSeconds)
        if progress >= 1 {
            playing = false
            Sounds.shared.play(.goalBeaten)
        }
    }

    // MARK: The scene

    private func scene(at t: Double, elevation: [TimedValue], frame: Int) -> PixelCanvas {
        let width = Self.sceneWidth, height = Self.sceneHeight
        let here = RunAnalysis.value(at: t, in: details.distance) ?? 0
        var canvas = SkyArt.canvas(SkyLook(cover: .partly), width: width, height: height, frame: Int(here / 3))
        // The ground: elevation across the window, scaled so the run's whole climb fits.
        let altitudes = elevation.map(\.v)
        let low = altitudes.min() ?? 0, high = altitudes.max() ?? 0
        let range = max(high - low, 20)
        let metersPerPixel = Self.window / Double(width)
        let runnerX = width / 3
        func groundHeight(atMeters meters: Double) -> Int {
            let altitude = RunAnalysis.value(at: meters, in: elevation) ?? low
            return 6 + Int(((altitude - low) / range * 18).rounded())
        }
        for x in 0..<width {
            let meters = here + Double(x - runnerX) * metersPerPixel
            let top = groundHeight(atMeters: meters)
            canvas.fill(x: x, y: 0, width: 1, height: top, PixelColor(0xA88858))
            canvas.fill(x: x, y: top - 2, width: 1, height: 2, Palette.green)
            if Int(meters / 4) % 9 == 0 { canvas.set(x, top - 4, PixelColor(0x7C5C34)) }
        }
        // A flag at every mile or kilometer.
        let firstMarker = (Int((here - Double(runnerX) * metersPerPixel) / unit.meters) + 1)
        for marker in max(1, firstMarker)...max(1, firstMarker + 2) {
            let meters = Double(marker) * unit.meters
            guard meters <= details.totalMeters else { continue }
            let x = runnerX + Int(((meters - here) / metersPerPixel).rounded())
            guard x >= 0, x < width else { continue }
            let base = groundHeight(atMeters: meters)
            canvas.fill(x: x, y: base, width: 1, height: 14, Palette.white)
            canvas.fill(x: x + 1, y: base + 9, width: 6, height: 5, Palette.red)
            PixelFont.draw("\(marker)", into: &canvas, x: x + 1, y: base + 7, color: Palette.white)
        }
        // The finish line.
        let finishX = runnerX + Int(((details.totalMeters - here) / metersPerPixel).rounded())
        if finishX >= 0 && finishX < width - 2 {
            let base = groundHeight(atMeters: details.totalMeters)
            for y in base..<(base + 20) {
                canvas.set(finishX, y, y % 2 == 0 ? Palette.white : Palette.black)
                canvas.set(finishX + 1, y, y % 2 == 0 ? Palette.black : Palette.white)
            }
        }
        // The runner and buddy, jogging, side on to the camera as best a front-view sprite can.
        let done = t >= details.durationSeconds
        let step = done ? 1 : frame % 4
        let pose: RunnerPose = step == 0 ? .jogLeft : (step == 2 ? .jogRight : .stand)
        let runner = RunnerArt.canvas(look: app.look, outfit: Outfit(head: app.settings.defaultHat == .visor ? .visor : .cap),
                                      pose: pose, frame: frame / 2)
        let groundUnder = groundHeight(atMeters: here)
        canvas.draw(runner, x: runnerX - runner.width / 2, y: groundUnder - 1 + (step % 2 == 0 ? 1 : 0))
        if let buddy = app.look.buddy {
            let dog = DogArt.canvas(buddy, bandana: app.look.bandana, frame: done ? 0 : frame)
            canvas.draw(dog, x: runnerX + runner.width / 2 + 1, y: groundHeight(atMeters: here + 12) - 1)
        }
        return canvas
    }

    private func miniMap(_ projection: RunArt.Projection, at t: Double) -> PixelCanvas {
        let progress = details.durationSeconds > 0 ? t / details.durationSeconds : 0
        var canvas = RunArt.map(details.route, projection: projection, background: mapBackground, upTo: progress)
        // The dot: where the runner is now.
        if let point = details.route.last(where: { $0.t <= t }) ?? details.route.first {
            let (x, y) = projection.pixel(point.latitude, point.longitude)
            canvas.fill(x: x - 1, y: y - 1, width: 3, height: 3, Palette.red)
            canvas.set(x, y, Palette.white)
        }
        return canvas
    }

    // MARK: HUD

    private func hud(at t: Double) -> some View {
        let meters = RunAnalysis.value(at: t, in: details.distance) ?? 0
        // Pace over the last minute.
        let before = RunAnalysis.value(at: max(0, t - 60), in: details.distance) ?? 0
        let span = min(t, 60)
        let pace = meters - before > 1 ? span / ((meters - before) / unit.meters) : nil
        let heart = RunAnalysis.value(at: t, in: details.heartRate)
        return HStack(spacing: 14) {
            hudItem("DIST", JournalFormat.distance(meters, unit))
            hudItem("TIME", PaceMath.time(t))
            hudItem("PACE", pace.map { PaceMath.time($0) } ?? "-")
            if let heart { hudItem("HEART", "\(Int(heart.rounded()))") }
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(Palette.panel.color)
        .overlay(Rectangle().stroke(Palette.panelLight.color, lineWidth: 3))
    }

    private func hudItem(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            PixelText(label, scale: 1, color: Palette.lightGrey)
            PixelText(value, scale: 2, color: Palette.banana)
        }
        .accessibilityElement(children: .combine)
    }
}
