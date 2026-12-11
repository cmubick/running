//
//  EntryEditor.swift
//  TimeToBanana
//
//  Adding or editing a run, walk, hike or ride, or a race in any of them, and
//  a race's results.
//

import SwiftUI

struct EntryEditor: View {
    @State var entry: JournalEntry
    @Binding var sheet: JournalSheet?
    var resultsFirst = false

    @Environment(AppModel.self) private var app
    @Environment(WearModel.self) private var wear
    @Environment(JournalModel.self) private var journal
    @Environment(\.dismiss) private var dismiss
    @State private var placeText = ""
    @State private var customDistance: Double?
    @State private var confirmDelete = false

    private var isNew: Bool { journal.entry(entry.id) == nil }
    private var unit: DistanceUnit { app.settings.distanceUnit }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    app.feedback()
                    dismiss()
                } label: {
                    PixelText("CANCEL", scale: 2)
                }
                .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
                Spacer()
                PixelText(title, scale: 2, color: Palette.banana)
                Spacer()
                Button {
                    Task { await save() }
                } label: {
                    PixelText("SAVE", scale: 2)
                }
                .buttonStyle(PixelButtonStyle(fill: Palette.green, edge: Palette.darkGreen))
                .disabled(entry.isRace && (entry.race?.name.trimmingCharacters(in: .whitespaces).isEmpty ?? true))
            }
            .padding(16)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if entry.isRace {
                        if resultsFirst { resultsSection }
                        raceSection
                        if !resultsFirst, showsResults { resultsSection }
                    } else {
                        runSection
                    }
                    if !isNew {
                        Button {
                            confirmDelete = true
                        } label: {
                            PixelText("DELETE", scale: 2).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(PixelButtonStyle(fill: Palette.red, edge: Palette.brickDark))
                        .padding(.top, 12)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Palette.night.color.ignoresSafeArea())
        .onAppear {
            placeText = entry.race?.place?.name ?? ""
            if case .custom(let meters) = entry.race?.distance { customDistance = meters }
        }
        .confirmationDialog("Delete \(entry.displayTitle)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                Haptics.warning()
                Sounds.shared.play(.delete)
                journal.delete(entry.id)
                dismiss()
            }
        } message: {
            Text("It can't be brought back.")
        }
    }

    private var title: String {
        if resultsFirst { return "RESULTS" }
        if entry.isRace { return isNew ? "NEW RACE" : "RACE" }
        let noun = entry.kind.noun.uppercased()
        return isNew ? "NEW " + noun : noun
    }

    /// Results show once race day has come, or if there are some already.
    private var showsResults: Bool {
        entry.race?.result != nil || Journal.status(of: entry) != .upcoming
    }

    // MARK: Run

    private var runSection: some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: 14) {
                activityPicker
                PixelTextField(label: "TITLE", text: $entry.title, placeholder: entry.kind.noun)
                dateField
                HStack(alignment: .top, spacing: 10) {
                    DistanceField(label: "DISTANCE", meters: $entry.distanceMeters, unit: unit)
                    TimeDigitsField(label: "TIME", seconds: $entry.durationSeconds)
                }
                if let pace = entry.pace(unit) {
                    PixelText((entry.kind.usesSpeed ? "SPEED " : "PACE ")
                              + ActivityFormat.paceOrSpeed(secondsPerUnit: pace, unit, entry.kind),
                              scale: 2, color: Palette.banana)
                }
                FeelingPicker(feeling: $entry.feeling)
                weatherButton
                PixelTextField(label: "NOTES", text: $entry.notes, axis: .vertical)
                raceButtons
            }
        }
    }

    /// Turning a run into a race: link it to a race already in the journal (that
    /// day's races as buttons, any other from a list), or make it a new race.
    @ViewBuilder private var raceButtons: some View {
        let sameDay = journal.journal.races(sameDayAs: entry)
        let others = journal.journal.linkableRaces(for: entry).filter { race in !sameDay.contains { $0.id == race.id } }
        VStack(alignment: .leading, spacing: 8) {
            FieldLabel("WAS THIS A RACE?")
            ForEach(sameDay) { race in
                Button {
                    link(to: race)
                } label: {
                    PixelText("YES, IT WAS \(race.displayTitle.uppercased())", scale: 2)
                }
                .buttonStyle(PixelButtonStyle(fill: Palette.green, edge: Palette.darkGreen))
                .accessibilityHint("Uses this run as the results for that race")
            }
            if !others.isEmpty {
                Menu {
                    ForEach(others) { race in
                        Button("\(race.displayTitle) · \(Format.dayMonth(race.date))") { link(to: race) }
                    }
                } label: {
                    PixelText(sameDay.isEmpty ? "YES, PICK IT FROM MY RACES" : "YES, A DIFFERENT RACE OF MINE", scale: 2)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Palette.blue.color)
                        .overlay(Rectangle().stroke(Palette.black.color, lineWidth: 3))
                }
                .accessibilityHint("Pick a race you already added, to use this run as its results")
            }
            Button {
                app.feedback(.raceAdded)
                entry.makeRace()
                if case .custom(let meters) = entry.race?.distance { customDistance = meters }
            } label: {
                PixelText("YES, ADD IT AS A NEW RACE", scale: 2)
            }
            .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
        }
        .padding(.top, 6)
    }

    /// Uses this run as the results for a race already in the journal.
    private func link(to race: JournalEntry) {
        app.feedback(.raceAdded)
        journal.save(entry)
        journal.attach(run: entry.id, toRace: race.id)
        dismiss()
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            sheet = .celebrate(race.id)
        }
    }

    @ViewBuilder private var weatherButton: some View {
        if let saved = entry.weather {
            PixelText("WEATHER: \(Format.temperature(saved.feelsLike, app.settings.temperatureUnit)) FEELS LIKE, \(saved.condition.name)",
                      scale: 1, color: Palette.lightGrey)
        } else if Calendar.current.isDateInToday(entry.date), let weather = wear.weather,
                  let advice = wear.advice(settings: app.settings), wear.date == nil {
            Button {
                app.feedback()
                entry.weather = EntryWeather(temperature: weather.temperature, feelsLike: weather.feelsLike,
                                             condition: weather.condition, outfit: advice.outfit)
            } label: {
                PixelText("ADD TODAY'S WEATHER", scale: 2)
            }
            .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
        }
    }

    private var activityPicker: some View {
        ActivityPicker(activity: Binding(get: { entry.kind }, set: { entry.kind = $0 }),
                       indoors: Binding(get: { entry.isIndoors }, set: { entry.isIndoors = $0 }))
    }

    private var dateField: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel("DATE")
            DatePicker("Date", selection: $entry.date, displayedComponents: [.date, .hourAndMinute])
                .labelsHidden()
                .colorScheme(.dark)
                .tint(Palette.banana.color)
        }
    }

    // MARK: Race

    private var raceBinding: Binding<RaceInfo> {
        Binding(get: { entry.race ?? RaceInfo(name: "", distance: .fiveK) }, set: { entry.race = $0 })
    }

    private var raceSection: some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: 14) {
                activityPicker
                    .onChange(of: entry.kind) { _, kind in
                        // Only runs have the 5K, 10K, half and marathon; other races go by distance.
                        if kind != .run, !isCustom {
                            let meters = entry.race?.distance.meters ?? 5000
                            customDistance = meters
                            entry.race?.distance = .custom(meters: meters)
                        }
                    }
                PixelTextField(label: "RACE NAME", text: raceBinding.name,
                               placeholder: entry.kind == .bike ? "Century Ride" : "Shamrock Run")
                dateField
                VStack(alignment: .leading, spacing: 6) {
                    FieldLabel("DISTANCE")
                    if entry.kind == .run {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130))], alignment: .leading, spacing: 8) {
                            ForEach(RaceDistance.standard, id: \.self) { distance in
                                distanceChip(distance.name(unit) == "HALF MARATHON" ? "HALF" : distance.name(unit),
                                             chosen: entry.race?.distance == distance) {
                                    entry.race?.distance = distance
                                }
                            }
                            distanceChip("CUSTOM", chosen: isCustom) {
                                entry.race?.distance = .custom(meters: customDistance ?? 8000)
                            }
                        }
                    }
                    if isCustom {
                        DistanceField(label: entry.kind == .run ? "CUSTOM" : "HOW FAR", meters: $customDistance, unit: unit)
                            .onChange(of: customDistance) { _, meters in
                                if let meters, meters > 0 { entry.race?.distance = .custom(meters: meters) }
                            }
                    }
                }
                PixelTextField(label: "WHERE (A CITY, FOR RACE-DAY WEATHER)", text: $placeText, placeholder: "Boston, MA")
                TimeDigitsField(label: "GOAL TIME", seconds: raceBinding.goalSeconds)
                if let goal = entry.race?.goalSeconds, let meters = entry.race?.distance.meters, goal > 0,
                   entry.kind != .hike {
                    PixelText((entry.kind.usesSpeed ? "GOAL SPEED " : "GOAL PACE ")
                              + ActivityFormat.paceOrSpeed(secondsPerUnit: goal / (meters / unit.meters), unit, entry.kind),
                              scale: 2, color: Palette.banana)
                }
                PixelTextField(label: "WEBSITE", text: Binding(get: { entry.race?.link ?? "" },
                                                               set: { entry.race?.link = $0.isEmpty ? nil : $0 }),
                               placeholder: "https://", keyboard: .URL)
                if let link = entry.race?.link, let url = URL(string: link), url.scheme?.hasPrefix("http") == true {
                    Link(destination: url) {
                        PixelText("OPEN THE RACE WEBSITE", scale: 1, color: Palette.steel)
                    }
                }
                if !showsResults || resultsFirst {
                    PixelTextField(label: "NOTES", text: $entry.notes, axis: .vertical)
                }
                if entry.healthID != nil {
                    Button {
                        app.feedback()
                        entry.makeRun()
                    } label: {
                        PixelText("NOT A RACE, JUST A " + entry.kind.noun.uppercased(), scale: 1)
                    }
                    .buttonStyle(PixelButtonStyle(fill: Palette.panelLight, edge: Palette.black))
                }
            }
        }
    }

    private var isCustom: Bool {
        if case .custom = entry.race?.distance { return true }
        return false
    }

    private func distanceChip(_ title: String, chosen: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tick()
            Sounds.shared.play(.click)
            action()
        } label: {
            PixelText(title, scale: 2, color: chosen ? Palette.black : Palette.white, shadow: chosen ? nil : Palette.black)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(PixelButtonStyle(fill: chosen ? Palette.banana : Palette.panelLight,
                                      edge: chosen ? Palette.gold : Palette.black))
    }

    // MARK: Results

    private var resultBinding: Binding<RaceResult> {
        Binding(get: { entry.race?.result ?? RaceResult() }, set: { entry.race?.result = $0 })
    }

    private var resultsSection: some View {
        PixelPanel(fill: PixelColor(0x2C2448)) {
            VStack(alignment: .leading, spacing: 14) {
                PixelText("HOW DID IT GO?", scale: 2, color: Palette.banana)
                HStack(spacing: 8) {
                    ForEach(RaceOutcome.allCases, id: \.self) { outcome in
                        distanceChip(outcome.name, chosen: resultBinding.wrappedValue.outcome == outcome) {
                            resultBinding.wrappedValue.outcome = outcome
                        }
                    }
                }
                if resultBinding.wrappedValue.outcome == .finished {
                    TimeDigitsField(label: "FINISH TIME", seconds: resultBinding.finishSeconds)
                    if let finish = resultBinding.wrappedValue.finishSeconds, let meters = entry.race?.distance.meters,
                       entry.kind != .hike {
                        PixelText((entry.kind.usesSpeed ? "SPEED " : "PACE ")
                                  + ActivityFormat.paceOrSpeed(secondsPerUnit: finish / (meters / unit.meters), unit, entry.kind),
                                  scale: 2, color: Palette.banana)
                    }
                    HStack(alignment: .top, spacing: 8) {
                        NumberField(label: "OVERALL", value: resultBinding.overallPlace)
                        NumberField(label: "GENDER", value: resultBinding.genderPlace)
                        NumberField(label: "AGE GROUP", value: resultBinding.ageGroupPlace)
                    }
                    HStack(alignment: .bottom, spacing: 8) {
                        TimeDigitsField(label: "TIME TO BANANA", seconds: resultBinding.bananaSeconds)
                        PixelImage(canvas: LogoArt.plainBanana(), scale: 2)
                            .padding(.bottom, 8)
                    }
                    PixelText("FINISH LINE TO BANANA IN HAND. LOW IS GOOD.", scale: 1, color: Palette.lightGrey)
                }
                FeelingPicker(feeling: $entry.feeling)
                PixelTextField(label: "NOTES", text: $entry.notes, axis: .vertical)
            }
        }
    }

    // MARK: Saving

    private func save() async {
        var saved = entry
        let wasNew = isNew
        let recordsBefore = journal.records(entry.kind)
        let hadResult = journal.entry(entry.id)?.race?.result != nil
        if saved.isRace {
            let typed = placeText.trimmingCharacters(in: .whitespaces)
            if typed.isEmpty {
                saved.race?.place = nil
            } else if typed != saved.race?.place?.name {
                let previous = saved.race?.place
                let found = await wear.locationService.search(typed).first
                saved.race?.place = found ?? previous
            }
            // A result with nothing in it isn't a result.
            if let result = saved.race?.result, result.outcome == .finished, result.finishSeconds == nil,
               result.overallPlace == nil, result.bananaSeconds == nil, !resultsFirst {
                saved.race?.result = nil
            }
        }
        journal.save(saved)
        Haptics.success()
        let gotResults = saved.race?.result != nil && !hadResult
        let setRecord = Journal.newRecords(before: recordsBefore, after: journal.records(saved.kind))
            .contains { $0.entryID == saved.id }
        Sounds.shared.play(wasNew && saved.isRace ? .raceAdded : .save)
        dismiss()
        if gotResults || setRecord {
            // Wait for this sheet to go before showing the celebration.
            try? await Task.sleep(for: .milliseconds(600))
            sheet = .celebrate(saved.id)
        }
    }
}
