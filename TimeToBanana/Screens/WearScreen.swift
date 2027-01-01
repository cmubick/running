//
//  WearScreen.swift
//  TimeToBanana
//
//  What to Wear (requirements 3): the runner, dressed for the weather, in
//  front of a sky that matches it, with their buddy. Under that: where and
//  when, the weather that matters, and the outfit list. Tap - or + on a line
//  to swap that item cooler or warmer for this run.
//

import SwiftUI

struct WearScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(WearModel.self) private var wear
    @State private var choosingPlace = false
    @State private var choosingTime = false

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "WEAR")
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    let advice = wear.advice(settings: app.settings)
                    WearScene(advice: advice, weather: wear.weather, look: app.look, settings: app.settings)
                    whereAndWhen
                    switch wear.status {
                    case .needsPlace:
                        message("WHERE ARE YOU RUNNING?",
                                "Location is off, so search for a city or postal code to get the weather.",
                                button: "FIND A PLACE") { choosingPlace = true }
                    case .tooFarOut:
                        message("NO FORECAST THIS FAR OUT YET",
                                "Forecasts reach 10 days ahead. Check back closer to your run.", button: nil) {}
                    case .failed:
                        message("CAN'T GET THE WEATHER",
                                "Check your connection and try again.", button: "TRY AGAIN") {
                            Task { await wear.refresh(force: true) }
                        }
                    case .loading where wear.weather == nil, .idle where wear.weather == nil:
                        PixelPanel { PixelText("GETTING THE WEATHER...", scale: 2, color: Palette.lightGrey) }
                    default:
                        if let weather = wear.weather, let advice {
                            WeatherLine(weather: weather, settings: app.settings, attribution: wear.attribution,
                                        fetchedAt: wear.fetchedAt, failed: wear.refreshFailed,
                                        when: Format.when(wear.date, calendar: wear.calendar))
                            if let best = wear.bestWindow(settings: app.settings) { BestWindowPanel(best: best) }
                            activityRow
                            if wear.activity == .run { runTypeRow }
                            if wear.activity == .hike { hikeRow }
                            OutfitList(advice: advice, feelsLike: weather.feelsLike)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .refreshable { await wear.refresh(force: true) }
        }
        .task { await wear.start() }
        .sheet(isPresented: $choosingPlace) { PlacePicker() }
        .sheet(isPresented: $choosingTime) { TimePicker() }
    }

    /// Place and time side by side when both fit on one line; otherwise each
    /// gets its own row, so a time like "TOMORROW 7 AM" never wraps.
    private var whereAndWhen: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                placeButton(fixed: true)
                timeButton.fixedSize(horizontal: true, vertical: false)
            }
            VStack(spacing: 8) {
                placeButton(fixed: false)
                timeButton
            }
        }
    }

    private func placeButton(fixed: Bool) -> some View {
        Button {
            app.feedback()
            choosingPlace = true
        } label: {
            HStack(spacing: 6) {
                PixelImage(canvas: MiscArt.icon(MiscArt.pin), scale: 2)
                PixelText(placeLabel, scale: 2)
                    .lineLimit(fixed ? 1 : nil)
                    .fixedSize(horizontal: fixed, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
        .accessibilityLabel("Place: \(placeLabel.capitalized). Change place")
    }

    private var timeButton: some View {
        Button {
            app.feedback()
            choosingTime = true
        } label: {
            HStack(spacing: 6) {
                PixelImage(canvas: MiscArt.icon(MiscArt.clock), scale: 2)
                PixelText(Format.when(wear.date, calendar: wear.calendar), scale: 2)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
        .accessibilityLabel("Time: \(Format.when(wear.date, calendar: wear.calendar).capitalized). Change time")
    }

    private var placeLabel: String {
        switch wear.location {
        case .here: wear.locationService.current?.name ?? wear.placeName ?? "HERE"
        case .place(let place): place.name
        }
    }

    /// RUN, WALK, HIKE, BIKE.
    private var activityRow: some View {
        @Bindable var wear = wear
        return PixelChoiceRow(title: "TODAY I'LL", choices: Activity.allCases, selection: $wear.activity,
                              fillsWidth: true) { $0.name }
    }

    /// How hard a hike is: an easy one dresses like a walk.
    private var hikeRow: some View {
        @Bindable var wear = wear
        return PixelChoiceRow(title: "HOW HARD A HIKE?", choices: HikeEffort.allCases, selection: $wear.hikeEffort,
                              fillsWidth: true) { $0.name }
    }

    private var runTypeRow: some View {
        @Bindable var wear = wear
        return PixelChoiceRow(title: "TODAY'S RUN", choices: RunType.allCases, selection: $wear.runType,
                              fillsWidth: true) { $0.name }
    }

    private func message(_ title: String, _ detail: String, button: String?, action: @escaping () -> Void) -> some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: 10) {
                PixelText(title, scale: 2, color: Palette.banana)
                PixelText(detail, scale: 2)
                if let button {
                    Button(action: {
                        app.feedback()
                        action()
                    }) {
                        PixelText(button, scale: 2)
                    }
                    .buttonStyle(PixelButtonStyle())
                }
            }
        }
    }
}

// MARK: - The scene

/// The sky, the runner jogging in place and the buddy, with a thermometer.
struct WearScene: View {
    let advice: OutfitAdvice?
    let weather: WeatherMoment?
    let look: RunnerLook
    let settings: AppSettings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let scale = 4
    private static let height = 52

    var body: some View {
        GeometryReader { geometry in
            let width = max(40, Int(geometry.size.width) / Self.scale)
            TimelineView(.periodic(from: .now, by: 0.22)) { timeline in
                let frame = reduceMotion ? 0 : Int(timeline.date.timeIntervalSinceReferenceDate / 0.22)
                ZStack(alignment: .topTrailing) {
                    PixelImage(canvas: scene(width: width, frame: frame), scale: Self.scale, label: description)
                    if let weather {
                        VStack(alignment: .trailing, spacing: 4) {
                            PixelText("FEELS LIKE", scale: 1)
                            PixelText(Format.temperature(weather.feelsLike, settings.temperatureUnit), scale: 3)
                            PixelImage(canvas: MiscArt.thermometer(level: (weather.feelsLike + 10) / 110), scale: 2)
                        }
                        .padding(8)
                        .accessibilityHidden(true)
                    }
                }
            }
        }
        .frame(height: CGFloat(Self.height * Self.scale))
        .overlay(Rectangle().stroke(Palette.black.color, lineWidth: 3))
        .overlay(alignment: .topLeading) {
            if let weather {
                PixelText(Format.comparedToIdeal(feelsLike: weather.feelsLike, ideal: settings.idealTemperature,
                                                 unit: settings.temperatureUnit), scale: 1)
                    .padding(6)
            }
        }
    }

    private var description: String {
        guard let weather else { return "Your runner" }
        return "Your runner, dressed for \(weather.condition.name.lowercased()) weather"
    }

    private func scene(width: Int, frame: Int) -> PixelCanvas {
        var sky = SkyLook()
        if let weather {
            switch weather.condition {
            case .clear, .windy: sky.cover = .clear
            case .partlyCloudy: sky.cover = .partly
            case .fog: sky.cover = .fog
            default: sky.cover = .cloudy
            }
            sky.falling = weather.condition.isSnow ? .snow : (weather.condition.isRain ? .rain : .none)
            sky.night = !weather.isDaylight
            sky.windy = weather.windSpeed >= Tuning.windyMph
        }
        var canvas = SkyArt.canvas(sky, width: width, height: Self.height, frame: frame)
        let outfit = advice?.outfit ?? Outfit()
        let mood: RunnerMood
        switch advice?.mood {
        case .cold: mood = .cold
        case .hot: mood = .hot
        default: mood = .fine
        }
        // Jog in place: stride, stand, other stride, stand, bobbing on the strides.
        let step = frame % 4
        let pose: RunnerPose = step == 0 ? .jogLeft : (step == 2 ? .jogRight : .stand)
        let runner = RunnerArt.canvas(look: look, outfit: outfit, pose: pose, frame: frame / 2, mood: mood)
        let shiver = mood == .cold && frame % 3 == 0 ? 1 : 0
        let runnerX = width / 2 - runner.width / 2 - 6 + shiver
        canvas.draw(runner, x: runnerX, y: 2 + (step % 2 == 0 ? 1 : 0))
        if let buddy = look.buddy {
            let dog = DogArt.canvas(buddy, bandana: look.bandana, gear: advice?.dogGear ?? .none, frame: frame)
            canvas.draw(dog, x: runnerX + runner.width + 2, y: 2)
        }
        return canvas
    }
}

// MARK: - The weather line

struct WeatherLine: View {
    let weather: WeatherMoment
    let settings: AppSettings
    let attribution: WeatherAttributionInfo?
    let fetchedAt: Date?
    let failed: Bool
    /// When the weather is for: "NOW" or "SUN 7 AM".
    let when: String

    var body: some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: 8) {
                // What the numbers are for: the weather at the picked hour, not the day's range.
                // One line if it fits; otherwise the time gets its own line, whole.
                ViewThatFits(in: .horizontal) {
                    PixelText("\(weather.condition.name) · \(when)", scale: 2, color: Palette.banana)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: true)
                    VStack(alignment: .leading, spacing: 4) {
                        PixelText(weather.condition.name, scale: 2, color: Palette.banana)
                        PixelText(when, scale: 2, color: Palette.banana)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: true)
                    }
                }
                // One line if it fits, otherwise two.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) {
                        temperatures
                        windAndRain
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 10) { temperatures }
                        HStack(spacing: 10) { windAndRain }
                    }
                }
                if weather.kind != .hourly {
                    PixelText(weather.kind == .typical ? "TYPICAL WEATHER FOR THIS DATE" : "LONG-RANGE FORECAST: COULD CHANGE A LOT",
                              scale: 1, color: Palette.banana)
                    PixelText("ESTIMATED FOR \(Format.clock(weather.date))", scale: 1, color: Palette.lightGrey)
                }
                if let fetchedAt {
                    PixelText(Format.age(of: fetchedAt) + (failed ? ". CAN'T REFRESH RIGHT NOW." : ""), scale: 1,
                              color: failed ? Palette.orange : Palette.lightGrey)
                }
                WeatherAttribution(info: attribution)
            }
        }
    }

    @ViewBuilder private var temperatures: some View {
        item(MiscArt.temperature, Format.temperature(weather.temperature, settings.temperatureUnit), "Temp")
        item(MiscArt.feelsLike, Format.temperature(weather.feelsLike, settings.temperatureUnit), "Feels like")
    }

    @ViewBuilder private var windAndRain: some View {
        item(MiscArt.wind, Format.wind(weather.windSpeed, settings.distanceUnit), "Wind")
        item(MiscArt.rainDrop, "\(Int((weather.precipitationChance * 100).rounded()))%", "Chance of rain")
        if !weather.isDaylight {
            PixelImage(canvas: MiscArt.icon(MiscArt.dark), scale: 2, label: "Dark")
        }
    }

    /// A value with its name over it: "FEELS LIKE / 39°".
    private func item(_ icon: [String], _ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            PixelText(label.uppercased(), scale: 1, color: Palette.lightGrey)
            HStack(spacing: 3) {
                PixelImage(canvas: MiscArt.icon(icon), scale: 2)
                PixelText(value, scale: 2)
            }
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label) \(value)")
    }
}

/// The Apple Weather mark and the link to its data sources, as WeatherKit requires.
struct WeatherAttribution: View {
    let info: WeatherAttributionInfo?

    var body: some View {
        HStack(spacing: 8) {
            if let info {
                AsyncImage(url: info.darkMark) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    Text(" Weather").font(.caption2)
                }
                .frame(height: 12)
                .accessibilityLabel("Apple Weather")
                Link(destination: info.legalPage) {
                    Text("Other data sources").font(.caption2).underline()
                        .foregroundStyle(Palette.lightGrey.color)
                }
            } else {
                Text(" Weather").font(.caption2).foregroundStyle(Palette.lightGrey.color)
            }
        }
    }
}

// MARK: - The outfit list

struct OutfitList: View {
    let advice: OutfitAdvice
    let feelsLike: Double
    @Environment(AppModel.self) private var app
    @Environment(WearModel.self) private var wear

    var body: some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: 10) {
                PixelText("WEAR THIS", scale: 2, color: Palette.banana)
                ForEach(advice.lines, id: \.self) { line in
                    row(line)
                }
            }
        }
    }

    private func row(_ line: OutfitLineItem) -> some View {
        let empty = ClothingIcons.template(for: line).isEmpty
        let reason = advice.reasons[line].map {
            Format.reason($0, feelsLike: feelsLike, unit: app.settings.temperatureUnit, distance: app.settings.distanceUnit)
        }
        return HStack(spacing: 8) {
            Group {
                if empty {
                    Color.clear
                } else {
                    PixelImage(canvas: ClothingIcons.icon(for: line, look: app.look), scale: 3)
                }
            }
            .frame(width: 36, height: 36)
            VStack(alignment: .leading, spacing: 2) {
                PixelText(name(line), scale: 2, color: empty ? Palette.grey : Palette.white)
                if let reason, !empty {
                    PixelText(reason, scale: 1, color: Palette.lightGrey)
                }
            }
            Spacer(minLength: 4)
            if line.slot != nil {
                swapButton(line, step: -1, label: "-")
                swapButton(line, step: 1, label: "+")
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel([name(line).capitalized, reason?.capitalized].compactMap { $0 }.joined(separator: ". "))
        .accessibilityAdjustableAction { direction in
            _ = wear.swap(line, step: direction == .increment ? 1 : -1)
        }
    }

    /// The item's name for today's activity, with the rider's cycling gear.
    private func name(_ line: OutfitLineItem) -> String {
        line.name(for: wear.activity, gear: app.settings.cyclingGear)
    }

    private func swapButton(_ line: OutfitLineItem, step: Int, label: String) -> some View {
        let possible = OutfitPicker.swap(line, step: step) != nil
        return Button {
            if wear.swap(line, step: step) {
                Haptics.tick()
                Sounds.shared.play(.swap)
            }
        } label: {
            PixelText(label, scale: 2, color: possible ? Palette.white : Palette.grey)
                .frame(width: 14)
        }
        .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
        .disabled(!possible)
        .accessibilityLabel(step > 0 ? "Warmer" : "Cooler")
    }
}
