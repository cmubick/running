//
//  WearModel.swift
//  TimeToBanana
//
//  The Wear tab's state: where and when, the forecast for it, and the outfit.
//  Keeps forecasts for 30 minutes per place and hour, remembers the last one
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
    @ObservationIgnored private var cache: [String: (moment: WeatherMoment, fetched: Date, name: String)] = [:]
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

    // MARK: Advice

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

    func pick(_ place: Place?) async {
        if let place {
            location = .place(place)
            savedPlaces.used(place)
        } else {
            location = .here
        }
        swaps = [:]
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
        let hour = Calendar.current.dateInterval(of: .hour, for: when)?.start ?? when
        let key = String(format: "%.2f,%.2f,%.0f", place.latitude, place.longitude, hour.timeIntervalSince1970)
        if !force, let cached = cache[key], Date().timeIntervalSince(cached.fetched) < Tuning.cacheSeconds {
            show(cached.moment, fetched: cached.fetched, name: place.name)
            return
        }
        if weather == nil || placeName != place.name { status = .loading }
        do {
            var moment = try await router.weather(at: place, on: when)
            if date == nil { moment.date = Date() }
            let now = Date()
            cache[key] = (moment, now, place.name)
            show(moment, fetched: now, name: place.name)
            if let data = try? JSONEncoder().encode(LastWeather(moment: moment, fetched: now, name: place.name)) {
                defaults.set(data, forKey: Self.lastKey)
            }
        } catch WeatherProblem.tooFarOut {
            placeName = place.name
            weather = nil
            status = .tooFarOut
        } catch {
            // Keep showing the last forecast, with its age, if there is one for here.
            status = weather != nil && placeName == place.name ? .ready : .failed
            refreshFailed = true
        }
    }

    /// True when the last refresh didn't reach the weather service.
    private(set) var refreshFailed = false

    private func show(_ moment: WeatherMoment, fetched: Date, name: String) {
        weather = moment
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
