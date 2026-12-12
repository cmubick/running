//
//  RunReplay.swift
//  TimeToBanana
//
//  The run played back. Apple's map, clear, fills the screen, with the 8-bit
//  route drawing itself over it behind a moving dot. In a window at the bottom left, a side-scroller:
//  the runner, side on, chasing their dog to the right across ground shaped by
//  the run's real elevation, past scenery for the kind of place it was (park,
//  river, city, suburb, open fields) and a flag at every mile or kilometer. A
//  HUD shows distance, time, pace and heart rate. A whole run plays in about 30
//  seconds; the slider scrubs. With sound on, a chiptune plays (ReplaySongs,
//  the next one each time), louder and fuller on the fast stretches, and a
//  ding marks every flag.
//
//  Walks, hikes and rides (requirements 11.5) swap the runner: a walker, a
//  hiker with a pack and poles on a steeper trail under mountains, or a
//  cyclist leaning with the speed (no dog on rides). Treadmill workouts and
//  stationary rides have no map: a gym fills the window instead.
//

import SwiftUI

struct RunReplay: View {
    let details: RunDetails
    let isRace: Bool
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var progress = 0.0
    @State private var playing = true
    @State private var lastTick: Date?
    /// Apple's map, clear, under the 8-bit route and runner.
    @State private var mapImage: UIImage?
    /// What kind of place each route point passed through.
    @State private var terrain: [Terrain] = []

    private static let playSeconds = 30.0
    /// How long a stop's routine plays, however long the real stop was.
    private static let pauseShowSeconds = 2.4
    /// Ground height under the runner, in scene pixels.
    private static let groundLevel = 14
    /// The gym's floor, in pixels.
    private static let gymFloor = 10
    /// Seconds into the playback. The workout's place follows from it.
    @State private var clock = 0.0
    /// How far into the current stop's routine, while holding at one.
    @State private var holdClock: Double?
    /// Where the runner stopped, worked out once (a ride: only the timer's pauses).
    private let pauses: [RunSegment]
    /// Playback time to workout time, holds at stops included, so the music fits.
    private let timeline: ReplayTimeline
    private let span: Double
    private var activity: Activity { details.kind }
    /// A treadmill or stationary bike: the gym instead of the map.
    private var indoors: Bool { details.isIndoors && details.route.isEmpty }

    init(details: RunDetails, isRace: Bool = false) {
        self.details = details
        self.isRace = isRace
        pauses = ReplayRules.stops(details)
        span = max(1, RunAnalysis.span(details))
        timeline = ReplayTimeline(span: span, stops: pauses, playSeconds: Self.playSeconds,
                                  holdSeconds: Self.pauseShowSeconds)
        #if DEBUG
        // `-replayAt 0.5` opens the replay paused halfway, for checking the art.
        let at = UserDefaults.standard.double(forKey: "replayAt")
        if at > 0 {
            _progress = State(initialValue: at)
            _clock = State(initialValue: timeline.clock(atWorkoutTime: at * span))
            _playing = State(initialValue: false)
        }
        #endif
    }
    /// Counts replays, so each one gets a different song.
    private static let replayCountKey = "replayCount"
    @State private var songLoaded = false
    /// Points per map pixel. The map's size in pixels comes from the screen, so it
    /// fills any phone at any text size.
    private static let mapScale = 3
    private static let sceneScale = 2
    private static let sceneHeight = 50
    /// The map's size in pixels, set from the space available.
    @State private var mapSize = MapSize(width: 120, height: 120)
    /// What the map and terrain were made for, so a new size fetches them again.
    @State private var snapshotSize: MapSize?

    struct MapSize: Equatable {
        var width: Int
        var height: Int
    }
    /// Meters of the run across the side-scroller.
    private static let window = 220.0
    /// A ride covers so much ground that it gets a wider view, so the scenery
    /// doesn't rush by.
    private var windowMeters: Double { activity == .bike ? Tuning.rideWindowMeters : Self.window }

    private var unit: DistanceUnit { app.settings.distanceUnit }

    private var projection: RunArt.Projection? {
        RunArt.Projection(details.route, width: mapSize.width, height: mapSize.height, insets: mapInsets)
    }

    /// The route keeps clear of what sits on the map: the side-scroller along the
    /// bottom left, and the climb and grade in the bottom right. Both live in the
    /// bottom band, so the route fits above it.
    private var mapInsets: RunArt.Projection.Insets {
        let edge = 6
        let scenePoints = Self.sceneHeight * Self.sceneScale + 2 * 6
        let band = (scenePoints + Self.mapScale - 1) / Self.mapScale + 2
        return .init(left: edge, right: edge, top: edge, bottom: min(band, mapSize.height / 3))
    }

    /// The side-scroller is half the map's width, in its own pixels.
    private var sceneWidth: Int {
        max(60, mapSize.width * Self.mapScale / 2 / Self.sceneScale)
    }

    var body: some View {
        let elevation = RunAnalysis.smoothedElevation(details)
        let terrainByDistance = terrainStops()
        VStack(spacing: 10) {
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
                let t = progress * span
                let pauseClock = holdClock
                let frame = Int(timeline.date.timeIntervalSinceReferenceDate * 10)
                VStack(spacing: 10) {
                    // The map takes all the room there is.
                    GeometryReader { geometry in
                        ZStack(alignment: .bottomLeading) {
                            if indoors {
                                PixelImage(canvas: gym(at: t, frame: frame, pauseClock: pauseClock), scale: Self.mapScale,
                                           label: "You in the gym, replaying the workout")
                                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            } else {
                            if let mapImage {
                                Image(uiImage: mapImage)
                                    .resizable()
                                    .frame(width: CGFloat(mapSize.width * Self.mapScale),
                                           height: CGFloat(mapSize.height * Self.mapScale))
                                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            } else {
                                Palette.panel.color
                            }
                            if let projection {
                                PixelImage(canvas: map(projection, at: t), scale: Self.mapScale, label: "Map of the run")
                                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            }
                            PixelImage(canvas: scene(at: t, elevation: elevation, terrain: terrainByDistance, frame: frame,
                                                     pauseClock: pauseClock),
                                       scale: Self.sceneScale, label: "Your runner and buddy, replaying the run")
                                .overlay(Rectangle().stroke(Palette.black.color, lineWidth: 3))
                                .padding(6)
                            // How much climbed so far, and how steep it is right here,
                            // in the map's bottom right corner.
                            if !elevation.isEmpty {
                                VStack(alignment: .trailing, spacing: 4) {
                                    gainLabel(by: t)
                                    gradeLabel(at: RunAnalysis.value(at: t, in: details.distance) ?? 0, elevation: elevation)
                                }
                                    .padding(6)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                            }
                            }
                        }
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .onAppear { fit(geometry.size) }
                        .onChange(of: geometry.size) { _, size in fit(size) }
                    }
                    .overlay(Rectangle().stroke(Palette.black.color, lineWidth: 3))
                    hud(at: t, terrain: terrain(at: RunAnalysis.value(at: t, in: details.distance) ?? 0, in: terrainByDistance))
                }
                .onChange(of: timeline.date) { _, now in advance(to: now) }
            }
            HStack(spacing: 10) {
                Button {
                    app.feedback()
                    if progress >= 1 {
                        progress = 0
                        clock = 0
                    }
                    playing.toggle()
                    lastTick = nil
                } label: {
                    PixelText(playing ? "PAUSE" : (progress >= 1 ? "AGAIN" : "PLAY"), scale: 2).frame(minWidth: 60)
                }
                .buttonStyle(PixelButtonStyle(fill: Palette.green, edge: Palette.darkGreen))
                // The app's sound setting, right here: music and flag dings.
                Button {
                    app.settings.soundOn.toggle()
                    app.feedback()
                    if app.settings.soundOn && playing { Sounds.shared.playSong(from: songPosition) } else { Sounds.shared.stopSong() }
                } label: {
                    PixelText(app.settings.soundOn ? "SOUND ON" : "SOUND OFF", scale: 1)
                }
                .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
                .accessibilityLabel(app.settings.soundOn ? "Sound on" : "Sound off")
                Slider(value: $progress, in: 0...1) { editing in
                    if editing {
                        playing = false
                        holdClock = nil
                    } else {
                        clock = timeline.clock(atWorkoutTime: progress * span)
                    }
                }
                .tint(Palette.banana.color)
                .accessibilityLabel("Replay position")
            }
        }
        .padding(16)
        .background(Palette.night.color.ignoresSafeArea())
        .task {
            // The next song each replay, so replays in a row don't repeat.
            let count = UserDefaults.standard.integer(forKey: Self.replayCountKey) + 1
            UserDefaults.standard.set(count, forKey: Self.replayCountKey)
            let kind = ReplaySongs.kind(details.kind, isRace: isRace)
            let song = ReplaySongs.song(kind, replayNumber: count)
            // As long as the whole replay, stops and all.
            let seconds = timeline.totalSeconds
            let details = details, timeline = timeline
            let samples = await Task.detached(priority: .userInitiated) {
                // The music follows the speed: each bar's intensity from that stretch of the workout.
                let levels = ReplayRules.musicLevels(details, bars: ReplaySongs.bars(song, seconds: seconds),
                                                     barSeconds: ReplaySongs.barSeconds(song), replaySeconds: seconds,
                                                     timeline: timeline)
                return ReplaySongs.render(ReplaySongs.arranged(song, levels: levels, kind: kind), seconds: seconds)
            }.value
            Sounds.shared.loadSong(samples)
            songLoaded = true
            if playing { Sounds.shared.playSong(from: songPosition) }
        }
        .onChange(of: playing) { _, isPlaying in
            guard songLoaded else { return }
            if isPlaying { Sounds.shared.playSong(from: songPosition) } else { Sounds.shared.stopSong() }
        }
        .onDisappear { Sounds.shared.unloadSong() }
        .task(id: mapSize) {
            guard snapshotSize != mapSize, let projection, !details.route.isEmpty,
                  let snapshot = await RunArt.mapSnapshot(projection, route: details.route,
                                                          pointsPerPixel: Self.mapScale) else { return }
            mapImage = snapshot.image
            terrain = snapshot.terrain
            snapshotSize = mapSize
        }
    }

    /// Sizes the map in pixels to fill `size` points.
    private func fit(_ size: CGSize) {
        let fitted = MapSize(width: max(40, Int(size.width) / Self.mapScale),
                             height: max(40, Int(size.height) / Self.mapScale))
        if fitted != mapSize {
            mapSize = fitted
            mapImage = nil
        }
    }

    /// Where the song is, as a share of it: the same place as the picture.
    private var songPosition: Double { clock / max(1, timeline.totalSeconds) }

    private func advance(to now: Date) {
        guard playing else { return }
        defer { lastTick = now }
        guard let lastTick else { return }
        // The playback clock runs; at a stop the timeline holds for one little
        // routine, then skips the rest of the wait.
        let before = progress
        clock = min(timeline.totalSeconds, clock + now.timeIntervalSince(lastTick))
        let moment = timeline.moment(at: clock)
        progress = min(1, moment.workoutTime / span)
        holdClock = moment.holdClock
        // A ding at each mile or km flag passed (not the finish; that gets its own).
        let was = RunAnalysis.value(at: before * span, in: details.distance) ?? 0
        let isNow = RunAnalysis.value(at: progress * span, in: details.distance) ?? 0
        let flagMeters = unit.meters * Double(ReplayRules.flagEvery(totalMeters: details.totalMeters, unit: unit))
        if Int(isNow / flagMeters) > Int(was / flagMeters) && isNow < details.totalMeters - 1 {
            Sounds.shared.play(.mileFlag)
        }
        if clock >= timeline.totalSeconds {
            progress = 1
            playing = false
            Sounds.shared.play(.goalBeaten)
        }
    }

    // MARK: Terrain

    /// Each route point's terrain at the distance run by then.
    private func terrainStops() -> [(meters: Double, terrain: Terrain)] {
        guard terrain.count == details.route.count else { return [] }
        return zip(details.route, terrain).compactMap { point, kind in
            RunAnalysis.value(at: point.t, in: details.distance).map { ($0, kind) }
        }
    }

    private func terrain(at meters: Double, in stops: [(meters: Double, terrain: Terrain)]) -> Terrain {
        guard !stops.isEmpty else { return .park }
        var low = 0, high = stops.count - 1
        while high - low > 1 {
            let mid = (low + high) / 2
            if stops[mid].meters <= meters { low = mid } else { high = mid }
        }
        return stops[meters >= stops[high].meters ? high : low].terrain
    }

    // MARK: The map

    private func map(_ projection: RunArt.Projection, at t: Double) -> PixelCanvas {
        // How much of the route is behind the runner, by the time each point was
        // recorded (not by count: a watch logs few or no points while paused, so
        // a share of the points isn't the same share of the time).
        let reached = details.route.firstIndex { $0.t > t } ?? details.route.count
        let progress = details.route.isEmpty ? 0 : Double(reached) / Double(details.route.count)
        // Only the 8-bit route and dot; the clear map shows through.
        var canvas = RunArt.map(details.route, projection: projection,
                                background: PixelCanvas(width: projection.width, height: projection.height), upTo: progress)
        // The rest of the route, faint, so you can see where it's going.
        let points = details.route.map { projection.pixel($0.latitude, $0.longitude) }
        let shown = Int(Double(points.count) * progress)
        for index in stride(from: shown, to: points.count, by: 3) {
            canvas.set(points[index].0, points[index].1, PixelColor(0x5C5C6C))
        }
        // The dot: where the runner is now, blinking.
        if let point = details.route.last(where: { $0.t <= t }) ?? details.route.first {
            let (x, y) = projection.pixel(point.latitude, point.longitude)
            canvas.fill(x: x - 2, y: y - 2, width: 5, height: 5, Palette.black)
            canvas.fill(x: x - 1, y: y - 1, width: 3, height: 3, Palette.red)
            canvas.set(x, y, Palette.white)
        }
        return canvas
    }

    // MARK: The side-scroller

    private func scene(at t: Double, elevation: [TimedValue], terrain stops: [(meters: Double, terrain: Terrain)],
                       frame: Int, pauseClock: Double?) -> PixelCanvas {
        let width = sceneWidth, height = Self.sceneHeight
        let here = RunAnalysis.value(at: t, in: details.distance) ?? 0
        let metersPerPixel = windowMeters / Double(width)
        var canvas = SkyArt.canvas(SkyLook(cover: .partly), width: width, height: height,
                                   frame: Int(here / 4 * Self.window / windowMeters))
        let runnerX = width / 3
        func meters(atColumn x: Int) -> Double { here + Double(x - runnerX) * metersPerPixel }
        // The ground follows the real grade around the runner, steepened so you can
        // see it (four times as steep, six on a hike): a 5% climb tilts gently, a 15%
        // one really climbs.
        let altitudeHere = RunAnalysis.value(at: here, in: elevation) ?? 0
        let gradeScale = ReplayRules.gradeScale(activity)
        func groundHeight(atMeters m: Double) -> Int {
            guard let altitude = RunAnalysis.value(at: m, in: elevation) else { return Self.groundLevel }
            let rise = (altitude - altitudeHere) / metersPerPixel * gradeScale
            return max(3, min(height - 16, Self.groundLevel + Int(rise.rounded())))
        }
        // Scenery behind, scrolling at half speed, by the kind of place each column is.
        // A hike has mountains far behind (slower still) and its own trail scenery.
        let parallax = Int((here / metersPerPixel) / 2)
        let hiking = activity == .hike
        if hiking {
            for x in 0..<width {
                TrailArt.drawMountains(into: &canvas, x: x, world: x + parallax / 3,
                                       ground: Self.groundLevel + 4)
            }
        }
        for x in -14..<width {
            let m = meters(atColumn: max(0, x))
            if hiking {
                TrailArt.draw(terrain(at: m, in: stops), into: &canvas, x: x, world: x + parallax,
                              ground: groundHeight(atMeters: m) + 1)
            } else {
                SceneryArt.draw(terrain(at: m, in: stops), into: &canvas, x: x, world: x + parallax,
                                ground: groundHeight(atMeters: m) + 1)
            }
        }
        // The ground, shaped by the elevation.
        for x in 0..<width {
            let m = meters(atColumn: x)
            let top = groundHeight(atMeters: m)
            let colors = hiking ? TrailArt.groundColors : SceneryArt.groundColors(terrain(at: m, in: stops))
            canvas.fill(x: x, y: 0, width: 1, height: top, colors.fill)
            canvas.fill(x: x, y: top - 1, width: 1, height: 1, colors.top)
        }
        // Mile or kilometer flags (every 5 on a long ride or hike), and the finish.
        let every = ReplayRules.flagEvery(totalMeters: details.totalMeters, unit: unit)
        let flagMeters = unit.meters * Double(every)
        let firstMarker = Int(max(0, meters(atColumn: 0)) / flagMeters) + 1
        for step in firstMarker...(firstMarker + 1) {
            let marker = step * every
            let m = Double(step) * flagMeters
            guard m <= details.totalMeters else { continue }
            let x = runnerX + Int(((m - here) / metersPerPixel).rounded())
            guard x >= 0, x < width else { continue }
            let base = groundHeight(atMeters: m)
            canvas.fill(x: x, y: base, width: 1, height: 13, Palette.white)
            let label = "\(marker)"
            canvas.fill(x: x + 1, y: base + 7, width: 4 * label.count + 3, height: 6, Palette.red)
            PixelFont.draw(label, into: &canvas, x: x + 2, y: base + 5, color: Palette.white)
        }
        let finishX = runnerX + Int(((details.totalMeters - here) / metersPerPixel).rounded())
        if finishX >= 0 && finishX < width - 1 {
            let base = groundHeight(atMeters: details.totalMeters)
            for y in base..<(base + 18) {
                canvas.set(finishX, y, y % 2 == 0 ? Palette.white : Palette.black)
                canvas.set(finishX + 1, y, y % 2 == 0 ? Palette.black : Palette.white)
            }
        }
        // The runner, side on, chasing the dog to the right. Stopped (a light, the
        // dog...), they jog in place and do a spin; scrubbed into a pause, they jog.
        // Walkers and hikers stand and look around; a cyclist puts a foot down
        // (only at the timer's pauses: at a light they just stop pedaling).
        let done = t >= span
        let outfit = Outfit(head: app.settings.defaultHat == .visor ? .visor : .cap)
        let waiting = pauseClock != nil || pauses.contains { t > $0.start + 0.5 && t < $0.end - 0.5 }
        let runner = figure(at: t, frame: frame, pauseClock: pauseClock, waiting: waiting, done: done, outfit: outfit)
        // The cyclist's canvas has the bike under the rider, so it sits a row lower.
        let lift = activity == .bike ? 1 : 2
        canvas.draw(runner, x: runnerX - runner.width / 2, y: groundHeight(atMeters: here) - lift)
        if let buddy = app.look.buddy, activity != .bike {
            let dog = DogArt.canvas(buddy, bandana: app.look.bandana, frame: done || waiting ? 0 : frame / 2)
            let dogX = runnerX + runner.width / 2 - 2
            canvas.draw(dog, x: dogX, y: groundHeight(atMeters: meters(atColumn: dogX + 8)) - 1)
        }
        return canvas
    }

    /// The figure for this moment: runner, walker, hiker or cyclist.
    private func figure(at t: Double, frame: Int, pauseClock: Double?, waiting: Bool, done: Bool,
                        outfit: Outfit) -> PixelCanvas {
        let look = app.look
        switch activity {
        case .run:
            return waitingRunner(clock: pauseClock, frame: frame, outfit: outfit)
                ?? RunnerSideArt.canvas(look: look, outfit: outfit, frame: done ? 2 : frame)
        case .walk, .hike:
            let gait: SideGait = activity == .hike ? .hike : .walk
            if done || waiting { return lookingAround(clock: pauseClock, frame: frame, outfit: outfit) }
            // A walk's stride is slower than a run's.
            return RunnerSideArt.canvas(look: look, outfit: outfit, frame: frame * 2 / 3, gait: gait)
        case .bike:
            let speed = ReplayRules.recentSpeed(at: t, in: details.distance)
            let cadence = details.cadence.isEmpty ? nil : RunAnalysis.value(at: t, in: details.cadence)
            let crank = waiting || done ? 0 : ReplayRules.crankPosition(frame: frame, cadence: cadence, metersPerSecond: speed)
            return CyclistArt.canvas(look: look, outfit: outfit, posture: RidePosture.at(metersPerSecond: speed),
                                     crank: crank, footDown: waiting || done,
                                     bike: indoors ? .stationary : .road)
        }
    }

    /// A walker or hiker at a stop: standing, looking back, looking at you, and
    /// ahead again.
    private func lookingAround(clock: Double?, frame: Int, outfit: Outfit) -> PixelCanvas {
        let gait: SideGait = activity == .hike ? .standHike : .stand
        let side = RunnerSideArt.canvas(look: app.look, outfit: outfit, frame: 0, gait: gait)
        let beat = Int((clock ?? 0) / 0.5)
        switch beat {
        case 1: return side.mirrored()
        case 2: return RunnerArt.canvas(look: app.look, outfit: outfit, pose: .stand, frame: frame / 2)
        default: return side
        }
    }

    // MARK: The gym

    /// Indoors: you on a treadmill (your dog on its own next to you) or on a
    /// stationary bike, the belt or the pedals going while you move.
    private func gym(at t: Double, frame: Int, pauseClock: Double?) -> PixelCanvas {
        let width = mapSize.width, height = mapSize.height
        var canvas = GymArt.room(width: width, height: height, floorHeight: Self.gymFloor)
        let done = t >= span
        let waiting = pauseClock != nil || pauses.contains { t > $0.start + 0.5 && t < $0.end - 0.5 }
        let speed = ReplayRules.recentSpeed(at: t, in: details.distance)
        let moving = !done && !waiting && (speed > 0.2 || details.distance.count < 2)
        let outfit = Outfit(head: app.settings.defaultHat == .visor ? .visor : .cap)
        if activity == .bike {
            let bike = figure(at: t, frame: frame, pauseClock: pauseClock, waiting: waiting || !moving, done: done,
                              outfit: outfit)
            canvas.draw(bike, x: width / 2 - bike.width / 2, y: Self.gymFloor - 1)
            return canvas
        }
        let length = 34
        let treadmillX = width / 2 - length + 6
        canvas.draw(GymArt.treadmill(length: length, frame: frame, moving: moving), x: treadmillX, y: Self.gymFloor)
        let belt = Self.gymFloor + 4
        let person: PixelCanvas
        if moving {
            person = RunnerSideArt.canvas(look: app.look, outfit: outfit, frame: activity == .walk ? frame * 2 / 3 : frame,
                                          gait: activity == .walk ? .walk : .run)
        } else {
            person = RunnerSideArt.canvas(look: app.look, outfit: outfit, frame: 0, gait: .stand)
        }
        canvas.draw(person, x: treadmillX + 10, y: belt - 2)
        if let buddy = app.look.buddy {
            let dogLength = 24
            let dogX = treadmillX + length + 6
            canvas.draw(GymArt.treadmill(length: dogLength, frame: frame, moving: moving, small: true), x: dogX,
                        y: Self.gymFloor)
            let dog = DogArt.canvas(buddy, bandana: app.look.bandana, frame: moving ? frame / 2 : 0)
            canvas.draw(dog, x: dogX + 4, y: belt - 1)
        }
        return canvas
    }

    /// The runner at a stop, `clock` seconds into the routine: jogging in place,
    /// a spin (right, front, left, front, twice), then jogging facing you.
    /// Nil when not stopped. Scrubbed into a pause (no clock), they jog in place.
    private func waitingRunner(clock: Double?, frame: Int, outfit: Outfit) -> PixelCanvas? {
        let look = app.look
        let side = { (f: Int) in RunnerSideArt.canvas(look: look, outfit: outfit, frame: f) }
        let front = { (pose: RunnerPose) in RunnerArt.canvas(look: look, outfit: outfit, pose: pose, frame: frame / 2) }
        guard let clock else {
            let inPause = pauses.contains { progress * span > $0.start + 0.5 && progress * span < $0.end - 0.5 }
            return inPause ? side(frame % 2 == 0 ? 1 : 4) : nil
        }
        switch clock {
        case ..<0.8:
            // Jogging in place: the stride, without going anywhere.
            return side(frame % 2 == 0 ? 1 : 4)
        case ..<1.76:
            let turn = Int((clock - 0.8) / 0.12) % 4
            switch turn {
            case 0: return side(0)
            case 2: return side(0).mirrored()
            default: return front(.stand)
            }
        default:
            return front(frame % 2 == 0 ? .jogLeft : .jogRight)
        }
    }

    /// "+120 FT": the climbing so far, counted like the run page's gain.
    @ViewBuilder
    private func gainLabel(by t: Double) -> some View {
        if let text = climbed(by: t) {
            PixelText("+" + text, scale: 2, color: Palette.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(Palette.black.color)
                .accessibilityLabel("Climbed " + text.replacingOccurrences(of: " FT", with: " feet")
                    .replacingOccurrences(of: " M", with: " meters") + " so far")
        }
    }

    /// "FLAT", "4% UP", "9% DOWN": white when gentle, yellow from 3%, red from 8%.
    private func gradeLabel(at meters: Double, elevation: [TimedValue]) -> some View {
        let percent = Int((RunAnalysis.grade(at: meters, in: elevation) * 100).rounded())
        let text = abs(percent) < 1 ? "FLAT" : percent > 0 ? "\(percent)% UP" : "\(-percent)% DOWN"
        let color = abs(percent) >= 8 ? Palette.red : abs(percent) >= 3 ? Palette.banana : Palette.white
        return PixelText(text, scale: 2, color: color)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(Palette.black.color)
            .accessibilityLabel(abs(percent) < 1 ? "Flat" : percent > 0 ? "\(percent) percent uphill" : "\(-percent) percent downhill")
    }

    // MARK: HUD

    private func hud(at t: Double, terrain: Terrain) -> some View {
        let meters = RunAnalysis.value(at: t, in: details.distance) ?? 0
        let before = RunAnalysis.value(at: max(0, t - 60), in: details.distance) ?? 0
        let span = min(t, 60)
        let pace = meters - before > 1 ? span / ((meters - before) / unit.meters) : nil
        let heart = RunAnalysis.value(at: t, in: details.heartRate)
        return HStack(spacing: 14) {
            hudItem("DIST", JournalFormat.distance(meters, unit))
            hudItem("TIME", PaceMath.time(t))
            switch activity {
            case .bike:
                hudItem(unit == .miles ? "MPH" : "KM/H", pace.map { String(format: "%.1f", 3600 / $0) } ?? "-")
            case .hike:
                // On a trail the climb matters more than the pace.
                hudItem("CLIMB", climbed(by: t) ?? "-")
            default:
                hudItem("PACE", pace.map { PaceMath.time($0) } ?? "-")
            }
            if let heart { hudItem("HEART", "\(Int(heart.rounded()))") }
            if indoors {
                hudItem("PLACE", "GYM")
            } else {
                hudItem("PLACE", activity == .hike ? hikePlace(terrain) : terrain.name)
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(Palette.panel.color)
        .overlay(Rectangle().stroke(Palette.panelLight.color, lineWidth: 3))
    }

    /// Feet or meters climbed so far; nil when the route has no altitudes.
    private func climbed(by t: Double) -> String? {
        let reached = details.route.firstIndex { $0.t > t } ?? details.route.count
        guard details.route.contains(where: { $0.altitude != nil }) else { return nil }
        let gain = RunAnalysis.elevationGain(Array(details.route[..<reached])) ?? 0
        let value = unit == .miles ? gain * 3.28084 : gain
        return "\(Int(value.rounded()))" + (unit == .miles ? " FT" : " M")
    }

    /// A hike's places: woods, meadow or lake.
    private func hikePlace(_ terrain: Terrain) -> String {
        switch terrain {
        case .water: "LAKE"
        case .open: "MEADOW"
        default: "WOODS"
        }
    }

    private func hudItem(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            PixelText(label, scale: 1, color: Palette.lightGrey)
            PixelText(value, scale: 2, color: Palette.banana)
        }
        .accessibilityElement(children: .combine)
    }
}
