//
//  WearModel.swift
//  TimeToBanana
//
//  The Wear tab's state: where and when, the forecast for it, and the outfit.
//  Keeps forecasts for 30 minutes per place and day, remembers the last one
//  so the tab works offline, and goes back to "here, now" after an hour away.
//

import Foundation
import Observation

@Observable
final class WearModel {
    enum Where: Equatable {
        case here
        case place(Place)
    }

    enum Status: Equatable {
        case idle, loading, ready
        /// Location is off and no place is picked: ask for a city.
        case needsPlace
        case tooFarOut
        case failed
    }

    var location: Where = .here
    /// Nil for now.
    var date: Date?
    var runType: RunType = .easy
    /// Run, walk, hike or bike (requirements 11.7), and how hard a hike is.
    var activity: Activity = .run
    var hikeEffort: HikeEffort = .medium
    private(set) var status: Status = .idle
    private(set) var weather: WeatherMoment?
    /// The hourly forecast for the day being shown (and tomorrow, if that's today).
    private(set) var hours: [WeatherMoment] = []
    /// When `weather` was fetched.
    private(set) var fetchedAt: Date?
    /// The place the weather is for, named.
    private(set) var placeName: String?
    /// Swaps for this run only, by slot.
    var swaps: [ClothingSlot: OutfitLineItem] = [:]
    var savedPlaces: SavedPlaces {
        didSet { savedPlaces.save(to: defaults) }
    }
    private(set) var attribution: WeatherAttributionInfo?

    let locationService = LocationService()
    @ObservationIgnored private let router: ForecastRouter
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var cache: [String: (hours: [WeatherMoment], fetched: Date)] = [:]
    @ObservationIgnored private var leftAt: Date?
    @ObservationIgnored private var started = false

    private static let lastKey = "lastWeather"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        savedPlaces = SavedPlaces.load(from: defaults)
        var hourly: any HourlyWeatherSource = WeatherKitSource()
        #if DEBUG
        if let fake = defaults.string(forKey: "fakeWeather") { hourly = FakeWeatherSource(kind: fake) }
        // `-wearActivity bike` opens the Wear tab on a walk, hike or ride, for screenshots.
        if let kind = defaults.string(forKey: "wearActivity"), let picked = Activity(rawValue: kind) { activity = picked }
        #endif
        // Forecasts stop at 10 days (decided 2026-11-30). The long-range and
        // typical-weather seams stay, empty, in case that changes.
        router = ForecastRouter(hourly: hourly, longRange: nil, typical: nil)
        // The last forecast, for opening offline.
        if let data = defaults.data(forKey: Self.lastKey),
           let last = try? JSONDecoder().decode(LastWeather.self, from: data) {
            weather = last.moment
            fetchedAt = last.fetched
            placeName = last.name
            status = .ready
        }
    }

    private struct LastWeather: Codable {
        var moment: WeatherMoment
        var fetched: Date
        var name: String
    }

    /// Times are on the clock of the place being shown, not the phone's.
    var calendar: Calendar {
        var calendar = Calendar.current
        if case .place(let place) = location { calendar.timeZone = place.timeZone }
        return calendar
    }

    // MARK: Advice

    /// The best time to run on the day being shown.
    func bestWindow(settings: AppSettings, now: Date = Date()) -> BestWindow? {
        BestWindow.pick(from: hours, on: date ?? now, now: now, settings: settings, calendar: calendar)
    }

    func advice(settings: AppSettings) -> OutfitAdvice? {
        guard let weather else { return nil }
        var advice = OutfitPicker.advice(for: weather, settings: settings, runType: runType, activity: activity,
                                         hikeEffort: hikeEffort)
        for (_, item) in swaps {
            advice.outfit = advice.outfit.replacing(item)
            advice.reasons[item] = .swapped
        }
        return advice
    }

    func swap(_ item: OutfitLineItem, step: Int) -> Bool {
        guard let next = OutfitPicker.swap(item, step: step), let slot = item.slot else { return false }
        swaps[slot] = next
        return true
    }

    // MARK: Lifecycle

    /// The first time the tab opens: ask where we are, then fetch.
    func start() async {
        guard !started else { return }
        started = true
        attribution = await WeatherAttributionInfo.load()
        await refresh()
    }

    func wentToBackground() {
        leftAt = Date()
    }

    func cameBack() async {
        if let leftAt, Date().timeIntervalSince(leftAt) > Tuning.pickResetSeconds {
            location = .here
            date = nil
            swaps = [:]
        }
        leftAt = nil
        if started { await refresh() }
    }

    /// Goes to a place, keeping the time on the clock: 7 AM here becomes 7 AM there.
    /// `raceTime` also sets the time, from a race typed in on this phone's clock.
    func pick(_ place: Place?, raceTime: Date? = nil) async {
        let oldZone = raceTime == nil ? calendar.timeZone : .current
        let clockTime = raceTime ?? date
        swaps = [:]
        if let place {
            location = .place(place)
            let zoned = await locationService.withTimeZone(place)
            // Another place was picked while this one's time zone was being looked up.
            guard location == .place(place) else { return }
            location = .place(zoned)
            savedPlaces.used(zoned)
        } else {
            location = .here
        }
        date = clockTime.map { ClockTime.moved($0, from: oldZone, to: calendar.timeZone) }
        // That time may already have gone by there.
        if raceTime == nil, let moved = date, moved < Date() { date = nil }
        // Choosing current location always finds it again.
        await refresh(force: place == nil)
    }

    func pick(date: Date?) async {
        self.date = date
        swaps = [:]
        await refresh()
    }

    // MARK: Fetching

    func refresh(force: Bool = false) async {
        let place: Place
        switch location {
        case .place(let picked):
            place = picked
        case .here:
            // Found again when it's a few minutes old (or on pull to refresh), so
            // moving across town moves the forecast too.
            if let current = locationService.current, !force, !locationService.isStale {
                place = current
            } else if let current = locationService.current {
                place = await locationService.locate() ?? current
            } else {
                if weather == nil { status = .loading }
                guard let found = await locationService.locate() else {
                    status = weather == nil ? .needsPlace : status
                    if weather == nil || locationService.status == .denied { status = .needsPlace }
                    return
                }
                place = found
            }
        }
        let when = date ?? Date()
        var router = self.router
        router.calendar = calendar
        let day = router.calendar.startOfDay(for: when)
        let key = String(format: "%.2f,%.2f,%.0f", place.latitude, place.longitude, day.timeIntervalSince1970)
        if !force, let cached = cache[key], Date().timeIntervalSince(cached.fetched) < Tuning.cacheSeconds,
           let moment = ForecastRouter.moment(at: when, in: cached.hours) {
            show(Forecast(moment: moment, hours: cached.hours), fetched: cached.fetched, name: place.name)
            return
        }
        if weather == nil || placeName != place.name { status = .loading }
        do {
            let forecast = try await router.forecast(at: place, on: when)
            let now = Date()
            cache[key] = (forecast.hours, now)
            show(forecast, fetched: now, name: place.name)
            if let data = try? JSONEncoder().encode(LastWeather(moment: forecast.moment, fetched: now, name: place.name)) {
                defaults.set(data, forKey: Self.lastKey)
            }
        } catch WeatherProblem.tooFarOut {
            placeName = place.name
            weather = nil
            hours = []
            status = .tooFarOut
        } catch {
            // Keep showing the last forecast, with its age, if there is one for here.
            status = weather != nil && placeName == place.name ? .ready : .failed
            refreshFailed = true
        }
    }

    /// True when the last refresh didn't reach the weather service.
    private(set) var refreshFailed = false

    private func show(_ forecast: Forecast, fetched: Date, name: String) {
        weather = forecast.moment
        hours = forecast.hours
        fetchedAt = fetched
        placeName = name
        status = .ready
        refreshFailed = false
    }
}

extension OutfitLineItem {
    var slot: ClothingSlot? {
        switch self {
        case .head: .head
        case .top: .top
        case .jacket: .jacket
        case .hands: .hands
        case .bottoms: .bottoms
        case .neck: .neck
        case .socks: .socks
        case .extra: nil
        }
    }
}
