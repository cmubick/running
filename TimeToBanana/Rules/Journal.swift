//
//  Journal.swift
//  TimeToBanana
//
//  The Run Journal (requirements 5): runs and races, newest first, with
//  upcoming races pinned above. Saved on the phone as one JSON file. The
//  field names are part of users' data: never rename one once shipped. The
//  entry keeps to what Apple Health and Health Connect give (date, distance,
//  duration, type) so imports fit later without a migration.
//

import Foundation

nonisolated enum RaceDistance: Codable, Equatable, Hashable, Sendable {
    case fiveK, tenK, half, marathon
    case custom(meters: Double)

    var meters: Double {
        switch self {
        case .fiveK: 5000
        case .tenK: 10000
        case .half: 21097.5
        case .marathon: 42195
        case .custom(let meters): meters
        }
    }

    func name(_ unit: DistanceUnit) -> String {
        switch self {
        case .fiveK: "5K"
        case .tenK: "10K"
        case .half: "HALF MARATHON"
        case .marathon: "MARATHON"
        case .custom(let meters): JournalFormat.distance(meters, unit)
        }
    }

    static let standard: [RaceDistance] = [.fiveK, .tenK, .half, .marathon]
}

nonisolated enum RaceOutcome: String, Codable, CaseIterable, Sendable {
    case finished, dnf, dns

    var name: String { self == .finished ? "FINISHED" : rawValue.uppercased() }
}

nonisolated struct RaceResult: Codable, Equatable, Sendable {
    var outcome: RaceOutcome = .finished
    var finishSeconds: Double?
    var overallPlace: Int?
    var genderPlace: Int?
    var ageGroupPlace: Int?
    /// Time to banana: finish line to banana in hand, in seconds. Optional; Chris chose to keep it.
    var bananaSeconds: Double?
}

nonisolated struct RaceInfo: Codable, Equatable, Sendable {
    var name: String
    var distance: RaceDistance
    /// A city, for "what to wear" on race morning.
    var place: Place?
    var goalSeconds: Double?
    var link: String?
    var result: RaceResult?
    /// The runner took it off the pinned list without adding results.
    var dismissed = false
}

/// What the Wear tab showed, copied onto an entry with "add today's weather".
nonisolated struct EntryWeather: Codable, Equatable, Sendable {
    var temperature: Double
    var feelsLike: Double
    var condition: WeatherCondition
    var outfit: Outfit
}

nonisolated struct JournalEntry: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var date: Date
    /// False when only the day matters.
    var hasTime = true
    var title: String = ""
    var distanceMeters: Double?
    var durationSeconds: Double?
    /// 0 (awful) to 4 (great), or nil.
    var feeling: Int?
    var notes: String = ""
    var weather: EntryWeather?
    /// Set for races, the only special kind of entry in v1.
    var race: RaceInfo?
    /// The Apple Health workout this entry came from, so it isn't imported twice.
    var healthID: String?
    /// The app that recorded it, like "Garmin Connect".
    var healthSource: String?
    /// The fastest mile, 5K and so on inside this run, from Health's detailed
    /// data: record distance raw value to seconds.
    var bestEfforts: [String: Double]?
    /// Records (record distance raw values) the runner said weren't real, like a
    /// GPS jump. The run stays; it just doesn't count for those.
    var ignoredRecords: [String]?
    /// Run, walk, hike or bike. Nil in journals saved before walks, hikes and
    /// rides, and for runs since: nil means a run. Use `kind`.
    var activity: Activity?
    /// True for a treadmill or stationary bike. Use `isIndoors`.
    var indoor: Bool?
    /// Meters climbed, from Health's route, for hike records.
    var climbMeters: Double?
    /// The highest point reached, in meters above sea level, for hike records.
    var highestMeters: Double?

    var isRace: Bool { race != nil }

    /// The name to show: the title, else the race name, else "Run", "Walk",
    /// "Hike", "Ride" or "Treadmill run".
    var displayTitle: String {
        if !title.trimmingCharacters(in: .whitespaces).isEmpty { return title }
        if let race, !race.name.isEmpty { return race.name }
        return isIndoors ? kind.indoorNoun : kind.noun
    }

    /// Seconds per `unit`, when there's a distance and a time.
    func pace(_ unit: DistanceUnit) -> Double? {
        let seconds = race?.result?.finishSeconds ?? durationSeconds
        let meters = race?.distance.meters ?? distanceMeters
        guard let seconds, let meters, meters > 0, seconds > 0 else { return nil }
        return seconds / (meters / unit.meters)
    }
}

nonisolated enum RaceStatus: Equatable, Sendable {
    case upcoming
    /// Race day has come; results not in yet.
    case awaitingResults
    case done
}

nonisolated struct Journal: Codable, Equatable, Sendable {
    var entries: [JournalEntry] = []
    /// The file's format, for changes later.
    var version = 1
    /// Health workouts the runner deleted, so syncing doesn't bring them back.
    /// Optional so older files still load.
    var deletedHealthIDs: [String]?

    static let pinnedShown = 3

    static func status(of entry: JournalEntry, now: Date = Date(), calendar: Calendar = .current) -> RaceStatus? {
        guard let race = entry.race else { return nil }
        if race.result != nil { return .done }
        return calendar.startOfDay(for: now) < calendar.startOfDay(for: entry.date) ? .upcoming : .awaitingResults
    }

    /// Races pinned at the top: upcoming or waiting for results, soonest first.
    /// With an activity, only that activity's races (the journal's filter chips).
    func pinned(_ activity: Activity? = nil, now: Date = Date(), calendar: Calendar = .current) -> [JournalEntry] {
        entries.filter { entry in
            guard let race = entry.race, !race.dismissed, activity.map({ entry.kind == $0 }) ?? true else { return false }
            return Journal.status(of: entry, now: now, calendar: calendar) != .done
        }
        .sorted { $0.date < $1.date }
    }

    /// Everything else, newest first. With an activity, only that activity.
    func list(_ activity: Activity? = nil, now: Date = Date(), calendar: Calendar = .current) -> [JournalEntry] {
        let pinnedIDs = Set(pinned(now: now, calendar: calendar).map(\.id))
        return entries.filter { entry in !pinnedIDs.contains(entry.id) && (activity.map { entry.kind == $0 } ?? true) }
            .sorted { $0.date > $1.date }
    }

    /// The activities with at least one entry, in the usual order, for the filter chips.
    var activities: [Activity] {
        let used = Set(entries.map(\.kind))
        return Activity.allCases.filter(used.contains)
    }

    mutating func save(_ entry: JournalEntry) {
        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[index] = entry
        } else {
            entries.append(entry)
        }
    }

    /// Removes an entry. A run from Health is remembered as deleted so the next
    /// sync doesn't add it again.
    mutating func delete(_ id: UUID) {
        if let healthID = entries.first(where: { $0.id == id })?.healthID {
            var deleted = deletedHealthIDs ?? []
            if !deleted.contains(healthID) { deleted.append(healthID) }
            deletedHealthIDs = deleted
        }
        entries.removeAll { $0.id == id }
    }

    /// Stops a run counting for a record, without deleting it.
    mutating func ignoreRecord(_ distance: RecordDistance, in id: UUID) {
        ignoreRecord(key: distance.rawValue, in: id)
    }

    /// Stops a workout counting for its longest, most climb or highest point.
    mutating func ignoreRecord(_ kind: FarthestRecord.Kind, in id: UUID) {
        ignoreRecord(key: kind.rawValue, in: id)
    }

    private mutating func ignoreRecord(key: String, in id: UUID) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        var ignored = entries[index].ignoredRecords ?? []
        if !ignored.contains(key) { ignored.append(key) }
        entries[index].ignoredRecords = ignored
    }

    /// "12 DAYS TO GO", "TOMORROW!", "RACE DAY!", or "HOW DID IT GO?" once it's passed.
    static func countdown(to date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let days = ForecastRouter.daysOut(from: now, to: date, calendar: calendar)
        switch days {
        case ..<0: return "HOW DID IT GO?"
        case 0: return "RACE DAY!"
        case 1: return "TOMORROW!"
        default: return "\(days) DAYS TO GO"
        }
    }

    /// True when a finish time beat the goal.
    static func beatGoal(_ race: RaceInfo) -> Bool {
        guard let goal = race.goalSeconds, let finish = race.result?.finishSeconds,
              race.result?.outcome == .finished else { return false }
        return finish < goal
    }
}

/// Reading and writing the journal file in the app's support folder.
nonisolated enum JournalFile {
    static var url: URL {
        let folder = (try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                   appropriateFor: nil, create: true))
            ?? FileManager.default.temporaryDirectory
        return folder.appendingPathComponent("journal.json")
    }

    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    static func load(from url: URL = url) -> Journal {
        guard let data = try? Data(contentsOf: url),
              let journal = try? decoder.decode(Journal.self, from: data) else { return Journal() }
        return journal
    }

    static func save(_ journal: Journal, to url: URL = url) throws {
        let data = try encoder.encode(journal)
        try data.write(to: url, options: [.atomic])
    }
}

nonisolated enum JournalFormat {
    /// "5.0 MI", "10 KM", "13.1 MI".
    static func distance(_ meters: Double, _ unit: DistanceUnit) -> String {
        let value = meters / unit.meters
        let rounded = (value * 10).rounded() / 10
        let text = rounded == rounded.rounded() ? String(Int(rounded)) : String(format: "%.1f", rounded)
        return "\(text) \(unit.short)"
    }

    /// "8:03/MI".
    static func pace(_ secondsPerUnit: Double, _ unit: DistanceUnit) -> String {
        PaceMath.time(secondsPerUnit) + "/" + (unit == .miles ? "MI" : "KM")
    }

    /// "1ST", "22ND", "103RD".
    static func ordinal(_ number: Int) -> String {
        let tens = number % 100
        let suffix: String
        if (11...13).contains(tens) {
            suffix = "TH"
        } else {
            switch number % 10 {
            case 1: suffix = "ST"
            case 2: suffix = "ND"
            case 3: suffix = "RD"
            default: suffix = "TH"
            }
        }
        return "\(number)\(suffix)"
    }
}

// MARK: - Apple Health

/// A run as Apple Health has it: any app's running workout (Apple Watch, Garmin
/// Connect, Strava and others that write to Health).
nonisolated struct HealthRun: Equatable, Sendable {
    /// HealthKit's UUID for the workout. Stays the same every time it syncs.
    var id: String
    var start: Date
    var durationSeconds: Double
    var meters: Double?
    /// The app that recorded it, like "Garmin Connect".
    var source: String
    /// The fastest efforts inside the run, if Health had the detail to work them out.
    var bestEfforts: [RecordDistance: Double] = [:]
    /// Run, walk, hike or bike, from the workout's type.
    var activity: Activity = .run
    /// A treadmill or stationary bike, from the workout's indoor flag.
    var indoor = false
    /// Meters climbed and the highest point, from the route's altitudes.
    var climbMeters: Double?
    var highestMeters: Double?
}

extension Journal {
    /// Adds runs from Apple Health. A run already in the journal (by its Health ID)
    /// gets its date, distance and time refreshed, and keeps the runner's title,
    /// notes and feeling. A run typed in by hand on the same day with about the
    /// same distance is linked instead of duplicated. Returns how many were new.
    @discardableResult
    nonisolated mutating func merge(_ runs: [HealthRun], calendar: Calendar = .current) -> Int {
        var added = 0
        let deleted = Set(deletedHealthIDs ?? [])
        for run in runs where !deleted.contains(run.id) {
            if let index = entries.firstIndex(where: { $0.healthID == run.id }) {
                entries[index].refresh(from: run)
                continue
            }
            if let index = entries.firstIndex(where: { $0.matchesByHand(run, calendar: calendar) }) {
                entries[index].healthID = run.id
                entries[index].refresh(from: run)
                continue
            }
            var entry = JournalEntry(date: run.start)
            entry.healthID = run.id
            entry.refresh(from: run)
            entries.append(entry)
            added += 1
        }
        return added
    }
}

extension JournalEntry {
    /// Takes Health's numbers; leaves the runner's own words alone.
    nonisolated mutating func refresh(from run: HealthRun) {
        date = run.start
        hasTime = true
        durationSeconds = run.durationSeconds
        if let meters = run.meters, meters > 0 { distanceMeters = meters }
        healthSource = run.source
        kind = run.activity
        isIndoors = run.indoor
        if let climb = run.climbMeters { climbMeters = climb }
        if let highest = run.highestMeters { highestMeters = highest }
        if !run.bestEfforts.isEmpty {
            bestEfforts = Dictionary(uniqueKeysWithValues: run.bestEfforts.map { ($0.key.rawValue, $0.value) })
        }
    }

    /// A hand-typed workout of the same activity (not from Health, not a race) on
    /// the workout's day, with no distance or one within 10% of it.
    nonisolated func matchesByHand(_ run: HealthRun, calendar: Calendar) -> Bool {
        guard healthID == nil, race == nil, kind == run.activity,
              calendar.isDate(date, inSameDayAs: run.start) else { return false }
        guard let mine = distanceMeters, let theirs = run.meters, theirs > 0 else { return true }
        return abs(mine - theirs) / theirs <= 0.1
    }
}

// MARK: - Turning a run into a race

extension RaceDistance {
    /// The standard race a measured distance was, if it's within 5% (GPS reads a
    /// little long or short), or a custom distance.
    nonisolated static func closest(to meters: Double) -> RaceDistance {
        for distance in standard where abs(meters - distance.meters) / distance.meters <= 0.05 {
            return distance
        }
        return .custom(meters: meters)
    }
}

extension JournalEntry {
    /// Marks a workout (say, one from Apple Health) as a race that's already been
    /// done: the distance becomes the race distance and the time its finish time.
    /// The title, notes, feeling, activity and Health link stay. Only runs snap to
    /// the 5K, 10K, half and marathon; other races keep their own distance.
    nonisolated mutating func makeRace() {
        guard race == nil else { return }
        let distance = distanceMeters.map { kind == .run ? RaceDistance.closest(to: $0) : .custom(meters: $0) }
            ?? .fiveK
        var info = RaceInfo(name: title, distance: distance)
        if let durationSeconds { info.result = RaceResult(finishSeconds: durationSeconds) }
        race = info
        title = ""
    }

    /// Back to a plain run.
    nonisolated mutating func makeRun() {
        guard let race else { return }
        if title.isEmpty { title = race.name }
        if distanceMeters == nil { distanceMeters = race.distance.meters }
        if durationSeconds == nil { durationSeconds = race.result?.finishSeconds }
        self.race = nil
    }
}

extension Journal {
    /// Races of the same activity on the same day as a workout, for "this was my
    /// race": a workout from Health can fill in the results of a race already in
    /// the journal.
    nonisolated func races(sameDayAs entry: JournalEntry, calendar: Calendar = .current) -> [JournalEntry] {
        entries.filter { $0.race != nil && $0.id != entry.id && $0.healthID == nil && $0.kind == entry.kind
            && calendar.isDate($0.date, inSameDayAs: entry.date) }
    }

    /// Every race of the same activity a workout could be linked to (not already
    /// linked to a Health workout), closest in date first, so the race you mean is
    /// usually at the top.
    nonisolated func linkableRaces(for entry: JournalEntry) -> [JournalEntry] {
        entries.filter { $0.race != nil && $0.id != entry.id && $0.healthID == nil && $0.kind == entry.kind }
            .sorted { abs($0.date.timeIntervalSince(entry.date)) < abs($1.date.timeIntervalSince(entry.date)) }
    }

    /// Joins a run to a race already in the journal: the race takes the run's Health
    /// link, distance and time (as the finish time, unless one is already there) and
    /// its notes, and the separate run goes away.
    nonisolated mutating func attach(run runID: UUID, toRace raceID: UUID) {
        guard let runIndex = entries.firstIndex(where: { $0.id == runID }),
              let raceIndex = entries.firstIndex(where: { $0.id == raceID }),
              entries[raceIndex].race != nil else { return }
        let run = entries[runIndex]
        var race = entries[raceIndex]
        // The run is when it really happened (a race's date may have been a guess).
        race.date = run.date
        race.healthID = run.healthID
        race.healthSource = run.healthSource
        race.bestEfforts = run.bestEfforts
        race.distanceMeters = run.distanceMeters
        race.durationSeconds = run.durationSeconds
        race.indoor = run.indoor
        race.climbMeters = run.climbMeters
        race.highestMeters = run.highestMeters
        if race.race?.result == nil { race.race?.result = RaceResult() }
        if race.race?.result?.finishSeconds == nil { race.race?.result?.finishSeconds = run.durationSeconds }
        if race.feeling == nil { race.feeling = run.feeling }
        let notes = [race.notes, run.notes].filter { !$0.isEmpty }
        race.notes = notes.joined(separator: "\n\n")
        entries[raceIndex] = race
        entries.remove(at: runIndex)
    }
}
