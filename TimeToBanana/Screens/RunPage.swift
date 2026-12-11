//
//  RunPage.swift
//  TimeToBanana
//
//  One run from Apple Health, with everything Health had: an 8-bit map of the
//  route, the main numbers, best efforts, splits, charts of pace, heart rate
//  and elevation, the running form numbers, and the raw metadata.
//
//  Walks, hikes and rides use the same page (requirements 11.4): walks like a
//  run without the form numbers; hikes lead with the climb and elevation, with
//  pace played down; rides show speed, cadence in rpm and power.
//

import SwiftUI

struct RunPage: View {
    let entryID: UUID
    @Binding var sheet: JournalSheet?
    @Environment(AppModel.self) private var app
    @Environment(JournalModel.self) private var journal
    @Environment(\.dismiss) private var dismiss
    @State private var mapBackground: PixelCanvas?
    @State private var replaying = false
    /// Bumped after fetching details again, to redraw.
    @State private var reloads = 0
    @State private var fetching = false

    private static let mapWidth = 110
    private static let mapHeight = 80

    var body: some View {
        let entry = journal.entry(entryID)
        let details = reloads >= 0 ? entry?.healthID.flatMap { RunDetailsFile.load($0) } : nil
        VStack(spacing: 0) {
            HStack {
                Button {
                    app.feedback()
                    dismiss()
                } label: { PixelText("DONE", scale: 2) }
                .buttonStyle(PixelButtonStyle())
                Spacer()
                Button {
                    app.feedback()
                    dismiss()
                    Task {
                        try? await Task.sleep(for: .milliseconds(500))
                        sheet = .edit(entryID)
                    }
                } label: { PixelText("EDIT", scale: 2) }
                .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
            }
            .padding(16)
            if let entry, let details {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        let activity = entry.kind
                        heading(entry)
                        if !details.route.isEmpty {
                            mapPanel(details)
                        } else if details.isIndoors {
                            // No route indoors: the replay is in the gym.
                            PixelPanel { replayButton(details) }
                        } else if details.isMissingRoute {
                            PixelPanel {
                                VStack(alignment: .leading, spacing: 6) {
                                    PixelText(fetching ? "LOOKING FOR THE MAP..." : "NO MAP YET", scale: 2, color: Palette.banana)
                                    PixelText("Apple Health hasn't shared this run's route. A watch can take a few minutes to send it. If it never shows, check Health > Sharing > Apps > TTB Running and turn on Workout Routes.",
                                              scale: 2)
                                }
                            }
                        }
                        numbers(entry, details)
                        if activity == .hike { elevationChart(details) }
                        if activity != .hike { efforts(details, activity) }
                        splits(details, activity)
                        segments(details, activity)
                        charts(details, activity)
                        if activity == .run { form(details) }
                        if activity == .hike { hikePace(details) }
                        rawData(details)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 32)
                }
            } else {
                PixelText(fetching ? "GETTING THE DETAILS FROM APPLE HEALTH..." : "NO DETAILS FROM APPLE HEALTH FOR THIS RUN.",
                          scale: 2, color: Palette.lightGrey)
                    .padding(16)
                Spacer()
            }
        }
        .background(Palette.night.color.ignoresSafeArea())
        .task {
            // No readable details, saved by an older version, or an outdoor run saved
            // before its route reached Health: ask Health for them again.
            guard let id = entry?.healthID,
                  details == nil || (details?.formatVersion ?? 0) < RunDetails.currentFormat
                    || details?.isMissingRoute == true else { return }
            fetching = true
            if await HealthImporter.shared.refetch(healthID: id) { reloads += 1 }
            fetching = false
        }
        .task(id: details?.healthID) {
            guard let details, !details.route.isEmpty,
                  let projection = RunArt.Projection(details.route, width: Self.mapWidth, height: Self.mapHeight) else { return }
            mapBackground = await RunArt.mapBackground(projection)
        }
        .fullScreenCover(isPresented: $replaying) {
            if let details { RunReplay(details: details, isRace: entry?.isRace ?? false) }
        }
    }

    private var unit: DistanceUnit { app.settings.distanceUnit }

    private func heading(_ entry: JournalEntry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                PixelImage(canvas: ActivityArt.canvas(entry.kind, indoors: entry.isIndoors), scale: 2,
                           label: entry.isIndoors ? entry.kind.indoorNoun : entry.kind.noun)
                PixelText(entry.displayTitle, scale: 3, color: entry.isRace ? Palette.banana : Palette.white)
            }
            PixelText("\(Format.weekday(entry.date)) \(Format.dayMonth(entry.date)) · \(Format.clock(entry.date))"
                      + (entry.healthSource.map { " · FROM \($0.uppercased())" } ?? ""), scale: 1, color: Palette.lightGrey)
            if !entry.notes.isEmpty { PixelText(entry.notes, scale: 2) }
        }
    }

    // MARK: Map

    private func mapPanel(_ details: RunDetails) -> some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: 8) {
                if let projection = RunArt.Projection(details.route, width: Self.mapWidth, height: Self.mapHeight) {
                    PixelImage(canvas: RunArt.map(details.route, projection: projection, background: mapBackground),
                               scale: 3, label: "Map of the run")
                        .frame(maxWidth: .infinity)
                }
                replayButton(details)
            }
        }
    }

    private func replayButton(_ details: RunDetails) -> some View {
        Button {
            app.feedback(.raceDay)
            replaying = true
        } label: {
            PixelText("▶ REPLAY THE " + details.kind.noun.uppercased(), scale: 2).frame(maxWidth: .infinity)
        }
        .buttonStyle(PixelButtonStyle(fill: Palette.green, edge: Palette.darkGreen))
    }

    // MARK: Numbers

    private func numbers(_ entry: JournalEntry, _ details: RunDetails) -> some View {
        let activity = entry.kind
        let meters = details.totalMeters
        let pace = meters > 0 ? details.durationSeconds / (meters / unit.meters) : nil
        let gain = RunAnalysis.elevationGain(details.route) ?? entry.climbMeters
        var items: [(String, String)] = []
        if activity == .hike {
            // Hikes are about the climb: it leads, next to the distance.
            if let gain { items.append(("CLIMB", ActivityFormat.elevation(gain, unit))) }
            items.append(("DISTANCE", JournalFormat.distance(meters, unit)))
            if let top = RunAnalysis.highestPoint(details) ?? entry.highestMeters {
                items.append(("HIGHEST", ActivityFormat.elevation(top, unit)))
            }
            items.append(("TIME", PaceMath.time(details.durationSeconds)))
        } else {
            items.append(("DISTANCE", JournalFormat.distance(meters, unit)))
            items.append(("TIME", PaceMath.time(details.durationSeconds)))
            if let pace {
                items.append(activity.usesSpeed ? ("AVG SPEED", ActivityFormat.speed(3600 / pace, unit))
                                                : ("PACE", JournalFormat.pace(pace, unit)))
            }
            if activity == .bike, let top = RunAnalysis.maximum(details.speed) {
                items.append(("TOP SPEED", ActivityFormat.speed(metersPerSecond: top, unit)))
            }
            if let gain { items.append(("CLIMB", ActivityFormat.elevation(gain, unit))) }
        }
        if let hr = RunAnalysis.average(details.heartRate) {
            items.append(("AVG HEART", "\(Int(hr.rounded())) BPM"))
            if let max = RunAnalysis.maximum(details.heartRate) { items.append(("MAX HEART", "\(Int(max.rounded())) BPM")) }
        }
        if let cadence = RunAnalysis.average(details.cadence) {
            items.append(("CADENCE", "\(Int(cadence.rounded())) " + (activity == .bike ? "RPM" : "SPM")))
        }
        if activity == .bike, let power = RunAnalysis.average(details.power) {
            items.append(("POWER", "\(Int(power.rounded())) W"))
        }
        if let kcal = details.activeEnergyKilocalories { items.append(("ENERGY", "\(Int(kcal.rounded())) KCAL")) }
        return PixelPanel {
            LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)],
                      alignment: .leading, spacing: 10) {
                ForEach(items, id: \.0) { item in
                    VStack(alignment: .leading, spacing: 2) {
                        PixelText(item.0, scale: 1, color: Palette.lightGrey)
                        PixelText(item.1, scale: 2)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private func efforts(_ details: RunDetails, _ activity: Activity) -> some View {
        let efforts = RunAnalysis.bestEfforts(details, activity: activity)
        let records = journal.records(activity)
        return Group {
            if !efforts.isEmpty {
                PixelPanel {
                    VStack(alignment: .leading, spacing: 8) {
                        PixelText("BEST EFFORTS", scale: 2, color: Palette.banana)
                        PixelText("THE FASTEST STRETCH OF EACH DISTANCE INSIDE THIS " + activity.noun.uppercased(),
                                  scale: 1, color: Palette.lightGrey)
                        ForEach(RecordDistance.distances(for: activity).filter { efforts[$0] != nil }, id: \.self) { distance in
                            let seconds = efforts[distance] ?? 0
                            let isRecord = records.contains { $0.distance == distance && abs($0.seconds - seconds) < 0.5 }
                            HStack {
                                PixelText(distance.name, scale: 2, color: Palette.lightGrey)
                                if isRecord {
                                    PixelImage(canvas: MiscArt.medalCanvas(), scale: 1)
                                    PixelText("PR", scale: 1, color: Palette.banana)
                                }
                                Spacer()
                                PixelText(PaceMath.time(seconds) + " · "
                                          + ActivityFormat.paceOrSpeed(secondsPerUnit: seconds / (distance.meters / unit.meters),
                                                                       unit, activity), scale: 2)
                            }
                        }
                    }
                }
            }
        }
    }

    private func splits(_ details: RunDetails, _ activity: Activity) -> some View {
        let splits = RunAnalysis.splits(details, unit: unit)
        let fastest = splits.filter { $0.meters > unit.meters * 0.5 }.min { $0.pace(unit) < $1.pace(unit) }?.index
        let slowest = splits.map { $0.pace(unit) }.max() ?? 1
        return Group {
            if splits.count > 1 {
                PixelPanel {
                    VStack(alignment: .leading, spacing: 6) {
                        PixelText("SPLITS", scale: 2, color: Palette.banana)
                        ForEach(splits, id: \.index) { split in
                            HStack(spacing: 8) {
                                PixelText(split.meters < unit.meters * 0.98
                                          ? String(format: "%.2f", split.meters / unit.meters) : "\(split.index)",
                                          scale: 2, color: Palette.lightGrey)
                                    .frame(width: 44, alignment: .leading)
                                // A bar: longer is faster.
                                GeometryReader { geometry in
                                    Rectangle()
                                        .fill((split.index == fastest ? Palette.banana : Palette.blue).color)
                                        .frame(width: geometry.size.width * CGFloat(min(1, max(0.15, 1.6 - split.pace(unit) / slowest))))
                                }
                                .frame(height: 10)
                                PixelText(ActivityFormat.paceOrSpeed(secondsPerUnit: split.pace(unit), unit, activity), scale: 2,
                                          color: split.index == fastest ? Palette.banana : Palette.white)
                                if let hr = split.averageHeartRate {
                                    PixelText("\(Int(hr.rounded()))", scale: 1, color: PixelColor(0xF83858))
                                        .frame(width: 22, alignment: .trailing)
                                }
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Split \(split.index): \(ActivityFormat.paceOrSpeed(secondsPerUnit: split.pace(unit), unit, activity))")
                        }
                        if details.heartRate.isEmpty == false {
                            PixelText("NUMBERS ON THE RIGHT: AVERAGE HEART RATE", scale: 1, color: Palette.lightGrey)
                        }
                    }
                }
            }
        }
    }

    /// Segments or laps marked on the watch during the run, with their real lengths.
    @ViewBuilder private func segments(_ details: RunDetails, _ activity: Activity) -> some View {
        let segments = RunAnalysis.segmentDistances(details)
        if !segments.isEmpty {
            PixelPanel {
                VStack(alignment: .leading, spacing: 6) {
                    PixelText("WATCH SEGMENTS", scale: 2, color: Palette.banana)
                    PixelText("THE ONES YOU MARKED ON YOUR WATCH", scale: 1, color: Palette.lightGrey)
                    ForEach(Array(segments.enumerated()), id: \.offset) { index, item in
                        let seconds = item.segment.end - item.segment.start
                        HStack {
                            PixelText("\(index + 1)", scale: 2, color: Palette.lightGrey)
                                .frame(width: 30, alignment: .leading)
                            PixelText(JournalFormat.distance(item.meters, unit), scale: 2)
                            Spacer()
                            PixelText(PaceMath.time(seconds) + (item.meters > 10
                                ? " · " + ActivityFormat.paceOrSpeed(secondsPerUnit: seconds / (item.meters / unit.meters),
                                                                     unit, activity) : ""), scale: 2)
                        }
                    }
                }
            }
        }
    }

    // MARK: Charts

    @ViewBuilder private func charts(_ details: RunDetails, _ activity: Activity) -> some View {
        let pace = RunArt.paceSeries(details, unit: unit)
        if pace.count > 4 && activity != .hike {
            chart(activity.usesSpeed ? "SPEED" : "PACE", note: "HIGHER IS FASTER",
                  canvas: RunArt.bars(pace, width: 100, height: 24, color: Palette.blue, invert: true))
        }
        if details.heartRate.count > 4 {
            chart("HEART RATE", note: "\(Int(RunAnalysis.average(details.heartRate)?.rounded() ?? 0)) BPM AVERAGE",
                  canvas: RunArt.bars(details.heartRate.map(\.v), width: 100, height: 24, color: PixelColor(0xF83858)))
        }
        if activity != .hike { elevationChart(details) }
    }

    @ViewBuilder private func elevationChart(_ details: RunDetails) -> some View {
        let elevation = details.route.compactMap(\.altitude)
        if elevation.count > 4 {
            chart("ELEVATION", note: nil, canvas: RunArt.bars(elevation, width: 100, height: 20, color: Palette.green))
        }
    }

    /// A hike's pace, small and near the bottom: on a trail the climb matters more.
    @ViewBuilder private func hikePace(_ details: RunDetails) -> some View {
        let meters = details.totalMeters
        if meters > 0 {
            PixelText("AVERAGE PACE " + JournalFormat.pace(details.durationSeconds / (meters / unit.meters), unit),
                      scale: 1, color: Palette.lightGrey)
        }
    }

    private func chart(_ title: String, note: String?, canvas: PixelCanvas) -> some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    PixelText(title, scale: 2, color: Palette.banana)
                    Spacer()
                    if let note { PixelText(note, scale: 1, color: Palette.lightGrey) }
                }
                PixelImage(canvas: canvas, scale: 3, label: "\(title.capitalized) chart")
                    .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: Form and raw data

    private func form(_ details: RunDetails) -> some View {
        var items: [(String, String)] = []
        if let power = RunAnalysis.average(details.power) { items.append(("POWER", "\(Int(power.rounded())) W")) }
        if let stride = RunAnalysis.average(details.strideLength) { items.append(("STRIDE", String(format: "%.2f M", stride))) }
        if let vo = RunAnalysis.average(details.verticalOscillation) { items.append(("BOUNCE", String(format: "%.1f CM", vo))) }
        if let gct = RunAnalysis.average(details.groundContactTime) { items.append(("GROUND TIME", "\(Int(gct.rounded())) MS")) }
        if let speed = RunAnalysis.maximum(details.speed) {
            items.append(("TOP SPEED", JournalFormat.pace(unit.meters / speed, unit)))
        }
        return Group {
            if !items.isEmpty {
                PixelPanel {
                    VStack(alignment: .leading, spacing: 8) {
                        PixelText("RUNNING FORM", scale: 2, color: Palette.banana)
                        ForEach(items, id: \.0) { item in
                            HStack {
                                PixelText(item.0, scale: 2, color: Palette.lightGrey)
                                Spacer()
                                PixelText(item.1, scale: 2)
                            }
                        }
                    }
                }
            }
        }
    }

    private func rawData(_ details: RunDetails) -> some View {
        let counts: [(String, Int)] = [
            ("GPS POINTS", details.route.count), ("DISTANCE SAMPLES", details.distance.count),
            ("HEART RATE SAMPLES", details.heartRate.count), ("CADENCE SAMPLES", details.cadence.count),
            ("POWER SAMPLES", details.power.count), ("SPEED SAMPLES", details.speed.count),
        ].filter { $0.1 > 0 }
        return PixelPanel {
            VStack(alignment: .leading, spacing: 6) {
                PixelText("ALL THE DATA", scale: 2, color: Palette.banana)
                PixelText("EVERYTHING APPLE HEALTH HAD FOR THIS " + details.kind.noun.uppercased() + " IS SAVED ON THIS PHONE.",
                          scale: 1, color: Palette.lightGrey)
                // The raw file, to send if something looks wrong. Only goes where the runner sends it.
                ShareLink(item: RunDetailsFile.url(for: details.healthID)) {
                    PixelText("SHARE THIS RUN'S DATA FILE", scale: 1)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Palette.panelLight.color)
                        .overlay(Rectangle().stroke(Palette.black.color, lineWidth: 2))
                }
                .accessibilityLabel("Share this run's data file")
                ForEach(counts, id: \.0) { item in
                    HStack {
                        PixelText(item.0, scale: 1, color: Palette.lightGrey)
                        Spacer()
                        PixelText("\(item.1)", scale: 1)
                    }
                }
                ForEach(details.metadata.keys.sorted(), id: \.self) { key in
                    HStack(alignment: .top) {
                        PixelText(key.replacingOccurrences(of: "HKMetadataKey", with: "")
                                     .replacingOccurrences(of: "HK", with: ""), scale: 1, color: Palette.lightGrey)
                        Spacer()
                        PixelText(details.metadata[key] ?? "", scale: 1)
                    }
                }
            }
        }
    }
}
