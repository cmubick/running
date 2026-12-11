//
//  JournalScreen.swift
//  TimeToBanana
//
//  The Run Journal (requirements 5): upcoming races pinned on top as cards
//  with a countdown, then every run and race, newest first. Swipe a row to
//  delete it (with a confirm); tap to edit. With walks, hikes or rides in it,
//  chips at the top show one activity at a time (requirements 11.1).
//

import SwiftUI

/// Which editor sheet is open.
enum JournalSheet: Identifiable {
    case newRun(Activity), newRace(Activity)
    case edit(UUID)
    case results(UUID)
    case celebrate(UUID)
    case run(UUID)

    var id: String {
        switch self {
        case .newRun(let activity): "run-\(activity.rawValue)"
        case .newRace(let activity): "race-\(activity.rawValue)"
        case .edit(let id): "edit-\(id)"
        case .results(let id): "results-\(id)"
        case .celebrate(let id): "celebrate-\(id)"
        case .run(let id): "run-\(id)"
        }
    }
}

struct JournalScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(JournalModel.self) private var journal
    @State private var sheet: JournalSheet?
    @State private var deleting: JournalEntry?
    @State private var showAllPinned = false
    /// Shown only when you're more than three screens down; closer, you can just scroll.
    @State private var farDown = false
    /// Briefly true to stop the list coasting before scrolling to the top.
    @State private var holdScroll = false
    /// The filter chip: nil for ALL.
    @State private var filter: Activity?
    /// What the records panel shows; follows the chips.
    @State private var recordsActivity: Activity = .run

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "JOURNAL")
            ScrollViewReader { scroller in
            List {
                Group {
                    HStack(spacing: 8) {
                        let adding = filter ?? .run
                        addButton("+ " + adding.noun.uppercased()) { sheet = .newRun(adding) }
                        addButton("+ RACE") { sheet = .newRace(adding) }
                    }
                    .id(Self.top)
                    if journal.journal.activities.count > 1 {
                        filterChips
                    }
                    if HealthImporter.isAvailable && (!app.settings.healthImport || journal.journal.entries.isEmpty) {
                        HealthPanel(compact: true)
                    }
                    if Activity.allCases.contains(where: { hasRecords($0) }) {
                        RecordsPanel(sheet: $sheet, activity: $recordsActivity,
                                     choices: Activity.allCases.filter { hasRecords($0) })
                    }
                    let pinned = journal.journal.pinned(filter)
                    let shown = showAllPinned ? pinned : Array(pinned.prefix(Journal.pinnedShown))
                    ForEach(shown) { entry in
                        RaceCard(entry: entry, sheet: $sheet)
                    }
                    if pinned.count > shown.count {
                        Button {
                            Haptics.tick()
                            showAllPinned = true
                        } label: {
                            PixelText("+\(pinned.count - shown.count) MORE", scale: 2, color: Palette.banana)
                        }
                    }
                    let list = journal.journal.list(filter)
                    if list.isEmpty && pinned.isEmpty && filter == nil {
                        PixelPanel {
                            VStack(alignment: .leading, spacing: 8) {
                                PixelText("NOTHING HERE YET", scale: 2, color: Palette.banana)
                                PixelText("Add a run after you go, or a race you're training for. Everything stays on this phone.",
                                          scale: 2)
                            }
                        }
                    }
                    ForEach(list) { entry in
                        Button {
                            Haptics.tap()
                            // Runs with Health details open their run page; the rest, the editor.
                            if let id = entry.healthID, RunDetailsFile.exists(id) {
                                sheet = .run(entry.id)
                            } else {
                                sheet = .edit(entry.id)
                            }
                        } label: {
                            EntryRow(entry: entry)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                deleting = entry
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDisabled(holdScroll)
            .modifier(FarDownWatcher(farDown: $farDown))
            .overlay(alignment: .bottomTrailing) {
                if farDown {
                    Button {
                        app.feedback()
                        // Stop any momentum first (turning scrolling off for a
                        // moment does it), or the list keeps coasting after the jump.
                        holdScroll = true
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(30))
                            holdScroll = false
                            withAnimation { scroller.scrollTo(Self.top, anchor: .top) }
                        }
                    } label: {
                        PixelText("▲ TOP", scale: 2)
                    }
                    .buttonStyle(PixelButtonStyle())
                    .accessibilityLabel("Scroll to top")
                    .padding(16)
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: farDown)
            }
        }
        .sheet(item: $sheet) { which in
            switch which {
            case .newRun(let activity):
                EntryEditor(entry: JournalEntry(date: Date(), activity: activity == .run ? nil : activity), sheet: $sheet)
            case .newRace(let activity):
                EntryEditor(entry: JournalEntry(date: nextSaturday(),
                                                race: RaceInfo(name: "", distance: activity == .run ? .fiveK
                                                    : .custom(meters: activity == .bike ? 40000 : 5000)),
                                                activity: activity == .run ? nil : activity), sheet: $sheet)
            case .edit(let id):
                if let entry = journal.entry(id) { EntryEditor(entry: entry, sheet: $sheet) }
            case .results(let id):
                if let entry = journal.entry(id) { EntryEditor(entry: entry, sheet: $sheet, resultsFirst: true) }
            case .celebrate(let id):
                if let entry = journal.entry(id) { RaceDoneSheet(entry: entry) }
            case .run(let id):
                RunPage(entryID: id, sheet: $sheet)
            }
        }
        .confirmationDialog("Delete this entry?", isPresented: Binding(get: { deleting != nil },
                                                                       set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible, presenting: deleting) { entry in
            Button("Delete \(entry.displayTitle)", role: .destructive) {
                Haptics.warning()
                Sounds.shared.play(.delete)
                journal.delete(entry.id)
            }
        } message: { _ in
            Text("It can't be brought back.")
        }
        .onAppear(perform: countdownSound)
    }

    /// ALL, RUN, WALK, HIKE, BIKE.
    private var filterChips: some View {
        HStack(spacing: 6) {
            chip(nil)
            ForEach(Activity.allCases, id: \.self) { chip($0) }
        }
    }

    private func chip(_ activity: Activity?) -> some View {
        let chosen = filter == activity
        return Button {
            Haptics.tick()
            Sounds.shared.play(.click)
            filter = activity
            if let activity, hasRecords(activity) { recordsActivity = activity }
        } label: {
            Group {
                if let activity {
                    PixelImage(canvas: ActivityArt.canvas(activity, color: chosen ? Palette.black : Palette.white), scale: 2)
                } else {
                    PixelText("ALL", scale: 2, color: chosen ? Palette.black : Palette.white,
                              shadow: chosen ? nil : Palette.black)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 20)
        }
        .buttonStyle(PixelButtonStyle(fill: chosen ? Palette.banana : Palette.panelLight,
                                      edge: chosen ? Palette.gold : Palette.black))
        .accessibilityLabel(activity.map { "Show \($0.noun.lowercased())s only" } ?? "Show everything")
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }

    private func hasRecords(_ activity: Activity) -> Bool {
        !journal.records(activity).isEmpty || !journal.journal.farthestRecords(activity).isEmpty
    }

    private func addButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button {
            app.feedback()
            action()
        } label: {
            PixelText(title, scale: 2).frame(maxWidth: .infinity)
        }
        .buttonStyle(PixelButtonStyle())
    }

    private func nextSaturday() -> Date {
        let calendar = Calendar.current
        let next = calendar.nextDate(after: Date(), matching: DateComponents(hour: 8, weekday: 7),
                                     matchingPolicy: .nextTime) ?? Date()
        return next
    }

    /// A blip for a countdown, or a fanfare on race day (once a day).
    private func countdownSound() {
        let pinned = journal.journal.pinned()
        guard let soonest = pinned.first, Journal.status(of: soonest) == .upcoming
                || Calendar.current.isDateInToday(soonest.date) else { return }
        if Calendar.current.isDateInToday(soonest.date) {
            let key = "raceDayFanfare"
            let today = Format.dayMonth(Date())
            guard UserDefaults.standard.string(forKey: key) != today else { return }
            UserDefaults.standard.set(today, forKey: key)
            Sounds.shared.play(.raceDay)
        } else {
            Sounds.shared.play(.countdown)
        }
    }
}

private extension JournalScreen {
    static let top = "journalTop"
}

/// Sets `farDown` when the list is scrolled more than three screen heights from
/// the top. Needs iOS 18's scroll geometry; on iOS 17 the button never shows.
private struct FarDownWatcher: ViewModifier {
    @Binding var farDown: Bool

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > geometry.containerSize.height * 3
            } action: { _, far in
                farDown = far
            }
        } else {
            content
        }
    }
}

// MARK: - Rows and cards

struct EntryRow: View {
    let entry: JournalEntry
    @Environment(AppModel.self) private var app
    @Environment(JournalModel.self) private var journal

    var body: some View {
        let unit = app.settings.distanceUnit
        PixelPanel {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        PixelImage(canvas: ActivityArt.canvas(entry.kind, indoors: entry.isIndoors, color: Palette.lightGrey),
                                   scale: 1, label: entry.isIndoors ? entry.kind.indoorNoun : entry.kind.noun)
                        PixelText(Format.dayMonth(entry.date) + " · " + Format.weekday(entry.date), scale: 1,
                                  color: Palette.lightGrey)
                    }
                    PixelText(entry.displayTitle, scale: 2, color: entry.isRace ? Palette.banana : Palette.white)
                    PixelText(details(unit), scale: 1, color: Palette.lightGrey)
                    if let source = entry.healthSource {
                        HStack(spacing: 4) {
                            PixelImage(canvas: MiscArt.heartCanvas(), scale: 1)
                            PixelText("FROM " + source.uppercased(), scale: 1, color: Palette.lightGrey)
                        }
                    }
                    if let race = entry.race, let banana = race.result?.bananaSeconds {
                        HStack(spacing: 4) {
                            PixelImage(canvas: LogoArt.plainBanana(), scale: 1)
                            PixelText("TIME TO BANANA " + PaceMath.time(banana), scale: 1, color: Palette.banana)
                        }
                    }
                }
                Spacer(minLength: 4)
                VStack(spacing: 4) {
                    if let record = journal.record(for: entry) {
                        VStack(spacing: 2) {
                            PixelImage(canvas: MiscArt.medalCanvas(), scale: 2)
                            PixelText("\(record.distance.name) PR", scale: 1, color: Palette.banana)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(record.distance.name.capitalized) personal record")
                    } else if let record = journal.farthestRecord(for: entry) {
                        VStack(spacing: 2) {
                            PixelImage(canvas: MiscArt.medalCanvas(), scale: 2)
                            PixelText(record.kind.name, scale: 1, color: Palette.banana)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(record.kind.name.capitalized) record")
                    }
                    if let race = entry.race, Journal.beatGoal(race) {
                        PixelImage(canvas: MiscArt.trophyCanvas(), scale: 2, label: "Beat the goal")
                    }
                    if let feeling = entry.feeling {
                        PixelImage(canvas: MiscArt.face(feeling), scale: 2, label: MiscArt.faceNames[feeling].capitalized)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func details(_ unit: DistanceUnit) -> String {
        var parts: [String] = []
        if let race = entry.race {
            parts.append(race.distance.name(unit))
            if let result = race.result {
                if result.outcome != .finished {
                    parts.append(result.outcome.name)
                } else if let finish = result.finishSeconds {
                    parts.append(PaceMath.time(finish))
                }
                if let place = result.overallPlace { parts.append(JournalFormat.ordinal(place)) }
            }
        } else {
            if let meters = entry.distanceMeters { parts.append(JournalFormat.distance(meters, unit)) }
            if let seconds = entry.durationSeconds { parts.append(PaceMath.time(seconds)) }
        }
        if let pace = entry.pace(unit), entry.race?.result?.outcome ?? .finished == .finished, entry.kind != .hike {
            parts.append(ActivityFormat.paceOrSpeed(secondsPerUnit: pace, unit, entry.kind))
        }
        if entry.kind == .hike, let climb = entry.climbMeters, climb > 0 {
            parts.append(ActivityFormat.elevation(climb, unit) + " UP")
        }
        return parts.joined(separator: " · ")
    }
}

/// A pinned race: countdown, the runner in a bib, and what to do next.
struct RaceCard: View {
    let entry: JournalEntry
    @Binding var sheet: JournalSheet?
    @Environment(AppModel.self) private var app
    @Environment(WearModel.self) private var wear
    @Environment(JournalModel.self) private var journal

    var body: some View {
        let race = entry.race ?? RaceInfo(name: "", distance: .fiveK)
        let status = Journal.status(of: entry) ?? .upcoming
        let days = ForecastRouter.daysOut(from: Date(), to: entry.date)
        PixelPanel(fill: PixelColor(0x2C2448)) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 10) {
                    VStack(spacing: 2) {
                        PixelImage(canvas: runner, scale: 2)
                        if let buddy = app.look.buddy {
                            PixelImage(canvas: DogArt.canvas(buddy, bandana: app.look.bandana), scale: 2)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .top) {
                            PixelText(Journal.countdown(to: entry.date), scale: 2, color: Palette.banana)
                            Spacer()
                            if status == .awaitingResults && days < 0 {
                                Button {
                                    Haptics.tap()
                                    var dismissed = entry
                                    dismissed.race?.dismissed = true
                                    journal.save(dismissed)
                                } label: {
                                    PixelText("X", scale: 2, color: Palette.lightGrey)
                                }
                                .accessibilityLabel("Unpin this race")
                            }
                        }
                        PixelText(entry.displayTitle, scale: 2)
                        PixelText([Format.when(entry.date), race.distance.name(app.settings.distanceUnit)]
                                    .joined(separator: " · "), scale: 1, color: Palette.lightGrey)
                        if let goal = race.goalSeconds {
                            PixelText("GOAL " + PaceMath.time(goal) + " · " + JournalFormat.pace(
                                goal / (race.distance.meters / app.settings.distanceUnit.meters), app.settings.distanceUnit),
                                      scale: 1, color: Palette.lightGrey)
                        }
                    }
                }
                HStack(spacing: 8) {
                    if status == .awaitingResults {
                        cardButton("ADD RESULTS", fill: Palette.green, edge: Palette.darkGreen) { sheet = .results(entry.id) }
                    }
                    if status == .upcoming || days == 0, let place = race.place, days <= Tuning.hourlyDays {
                        cardButton("WHAT TO WEAR", fill: Palette.blue, edge: Palette.navyEdge) {
                            Task { await wear.pick(place); await wear.pick(date: entry.date) }
                            app.tab = .wear
                        }
                    }
                    cardButton("EDIT", fill: Palette.panelLight, edge: Palette.black) { sheet = .edit(entry.id) }
                }
                if status == .upcoming, race.place != nil, days >= Tuning.checkAgainDays {
                    PixelText("CHECK AGAIN CLOSER TO RACE DAY FOR WHAT TO WEAR", scale: 1, color: Palette.lightGrey)
                }
            }
        }
    }

    private var runner: PixelCanvas {
        RunnerArt.canvas(look: app.look, outfit: Outfit(head: app.settings.defaultHat == .visor ? .visor : .cap),
                         pose: .stand, bib: true)
    }

    private func cardButton(_ title: String, fill: PixelColor, edge: PixelColor, action: @escaping () -> Void) -> some View {
        Button {
            app.feedback()
            action()
        } label: {
            PixelText(title, scale: 1)
        }
        .buttonStyle(PixelButtonStyle(fill: fill, edge: edge))
    }
}

/// After adding race results: a trophy if the goal fell, and a quiet thank-you.
struct RaceDoneSheet: View {
    let entry: JournalEntry
    @Environment(\.dismiss) private var dismiss
    @Environment(JournalModel.self) private var journal
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let beat = entry.race.map(Journal.beatGoal) ?? false
        let record = journal.record(for: entry)
        VStack(spacing: 16) {
            SheetHeader(title: record != nil ? "NEW PR!" : (beat ? "GOAL BEATEN!" : "NICE RACE!")) { dismiss() }
            if let record {
                // The medal bobs up and down, 8-bit style.
                TimelineView(.periodic(from: .now, by: 0.3)) { timeline in
                    let bob = reduceMotion ? 0 : Int(timeline.date.timeIntervalSinceReferenceDate / 0.3) % 2
                    PixelImage(canvas: MiscArt.medalCanvas(), scale: 8, label: "Personal record medal")
                        .offset(y: CGFloat(bob * -8))
                }
                .frame(height: 13 * 8 + 8)
                PixelText("\(record.distance.name) IN \(PaceMath.time(record.seconds))", scale: 3, color: Palette.banana)
                if beat { PixelText("AND YOU BEAT YOUR GOAL!", scale: 2) }
            } else if beat {
                PixelImage(canvas: MiscArt.trophyCanvas(), scale: 8, label: "Trophy")
            } else {
                PixelImage(canvas: LogoArt.canvas(), scale: 6, label: "Time to Banana logo")
            }
            PixelText(entry.displayTitle, scale: 2, color: Palette.banana)
            ScrollView {
                VStack(spacing: 12) {
                    PixelText("Thanks for running with Time to Banana. If it helped, a tip keeps the bananas coming.",
                              scale: 2)
                    TipJarPanel()
                }
                .padding(.horizontal, 16)
            }
        }
        .background(Palette.night.color.ignoresSafeArea())
        .presentationDetents([.large])
        .onAppear {
            if beat || record != nil {
                Haptics.success()
                Sounds.shared.play(record != nil ? .raceDay : .goalBeaten)
            }
        }
    }
}
