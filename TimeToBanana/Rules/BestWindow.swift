//
//  BestWindow.swift
//  TimeToBanana
//
//  The best time to run in a day (requirements 3.8). Each hour of the forecast
//  starts at 100 and loses points for being far from the runner's ideal
//  temperature, and for rain, wind, sticky air, strong sun and darkness. Then
//  every start time, half an hour apart, is tried, and the window with the best
//  hours wins. Every number is in Tuning.swift.
//

import Foundation

/// How a runner feels about rain, wind or the dark.
nonisolated enum Tolerance: String, CaseIterable, Codable, Sendable {
    case dontMind, preferNot, never

    var name: String {
        switch self {
        case .dontMind: "DON'T MIND"
        case .preferNot: "PREFER NOT"
        case .never: "NEVER"
        }
    }
}

/// Something that costs an hour points.
nonisolated enum RunFactor: CaseIterable, Sendable {
    case cold, hot, rain, wind, sticky, sun, dark
}

nonisolated struct RunWindow: Equatable, Sendable {
    var start: Date
    var end: Date
    /// 0 to 100.
    var score: Double
    /// The average over the window.
    var feelsLike: Double
    /// The worst of the window.
    var rainChance: Double
    var windSpeed: Double
    /// What costs it the most, or nil for perfect weather.
    var worst: RunFactor?
}

/// One bar of the day's chart.
nonisolated struct HourScore: Equatable, Sendable {
    var start: Date
    var score: Double
    /// False for storms and for anything the runner said "never" to.
    var allowed: Bool
}

nonisolated struct BestWindow: Equatable, Sendable {
    enum Outcome: Equatable, Sendable {
        case best(RunWindow)
        /// The best there is, but it's wet, or poor, or breaks a "never" on rain or wind.
        case leastBad(RunWindow)
        /// Thunderstorms in every window.
        case storms
        /// Only dark hours, and the runner said never in the dark.
        case nothingFits
    }

    var outcome: Outcome
    var hours: [HourScore]

    var window: RunWindow? {
        switch outcome {
        case .best(let window), .leastBad(let window): window
        case .storms, .nothingFits: nil
        }
    }

    // MARK: Picking

    /// The best window on the day of `date`. Once today has nothing left to offer, tomorrow's.
    /// Nil when the forecast doesn't cover the runner's hours.
    static func pick(from forecast: [WeatherMoment], on date: Date, now: Date, settings: AppSettings,
                     calendar: Calendar) -> BestWindow? {
        let found = find(in: forecast, on: date, now: now, settings: settings, calendar: calendar)
        let usedUp = found == nil || found?.outcome == .nothingFits
        guard usedUp, calendar.isDate(date, inSameDayAs: now),
              let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) else { return found }
        return find(in: forecast, on: tomorrow, now: now, settings: settings, calendar: calendar) ?? found
    }

    private static func find(in forecast: [WeatherMoment], on date: Date, now: Date, settings: AppSettings,
                             calendar: Calendar) -> BestWindow? {
        guard let opens = clock(settings.windowEarliest, on: date, calendar: calendar),
              let closes = clock(settings.windowLatest, on: date, calendar: calendar) else { return nil }
        let length = Double(settings.windowMinutes) * 60
        var candidates: [Candidate] = []
        var start = opens
        while start.addingTimeInterval(length) <= closes {
            if start >= now, let candidate = Candidate(start: start, length: length, forecast: forecast, settings: settings) {
                candidates.append(candidate)
            }
            start = start.addingTimeInterval(Tuning.windowStep)
        }
        guard !candidates.isEmpty else { return nil }

        let hours = forecast.filter { $0.date >= opens && $0.date < closes && $0.date.addingTimeInterval(3600) > now }
            .compactMap { hour -> HourScore? in
                Candidate(start: hour.date, length: 3600, forecast: [hour], settings: settings).map {
                    HourScore(start: hour.date, score: $0.window.score, allowed: $0.allowed)
                }
            }
        return BestWindow(outcome: outcome(of: candidates), hours: hours)
    }

    private static func outcome(of candidates: [Candidate]) -> Outcome {
        if let best = top(candidates.filter(\.allowed)) {
            return best.unwelcomeRain || best.window.score < Tuning.goodWindow ? .leastBad(best.window) : .best(best.window)
        }
        // Rain or wind all day: still say when it's lightest. Never suggest a storm,
        // or the dark to someone who won't run in it.
        let light = candidates.filter { !$0.tooDark }
        if let best = top(light.filter { !$0.stormy }) { return .leastBad(best.window) }
        return light.isEmpty ? .nothingFits : .storms
    }

    /// The highest score, or the earliest of those as good as tied with it.
    private static func top(_ candidates: [Candidate]) -> Candidate? {
        guard let highest = candidates.map(\.window.score).max() else { return nil }
        return candidates.first { $0.window.score >= highest - Tuning.windowTie }
    }

    /// An hour of the day, 0 to 24 (midnight at the end), on the day of `date`.
    private static func clock(_ hour: Int, on date: Date, calendar: Calendar) -> Date? {
        let day = calendar.startOfDay(for: date)
        if hour >= 24 { return calendar.date(byAdding: .day, value: 1, to: day) }
        return calendar.date(bySettingHour: max(0, hour), minute: 0, second: 0, of: day)
    }

    // MARK: Scoring

    /// The points an hour's weather costs, apart from darkness.
    static func costs(of weather: WeatherMoment, settings: AppSettings) -> [RunFactor: Double] {
        var costs: [RunFactor: Double] = [:]
        let off = weather.feelsLike - settings.idealTemperature
        let past = abs(off) - Tuning.idealSlack
        if past > 0 {
            costs[off > 0 ? .hot : .cold] = min(Tuning.temperatureCostMost,
                                                past * (off > 0 ? Tuning.hotCost : Tuning.coldCost))
        }
        if settings.windowRain != .dontMind {
            costs[.rain] = weather.precipitationChance * Tuning.rainCost
                + min(Tuning.rainAmountCostMost, weather.precipitationAmount * Tuning.rainAmountCost)
        }
        if settings.windowWind != .dontMind {
            costs[.wind] = min(Tuning.windCostMost, max(0, weather.windSpeed - Tuning.breezeMph) * Tuning.windCost)
        }
        costs[.sticky] = min(Tuning.stickyCostMost, max(0, weather.dewPoint - Tuning.stickyFrom) * Tuning.stickyCost)
        costs[.sun] = min(Tuning.sunCostMost, Double(max(0, weather.uvIndex - Tuning.highUV + 1)) * Tuning.sunCost)
        return costs.filter { $0.value > 0 }
    }

    /// How much of a stretch of an hour is before sunrise or after sunset, 0 to 1.
    static func darkness(from start: Date, to end: Date, in hour: WeatherMoment) -> Double {
        guard let sunrise = hour.sunrise, let sunset = hour.sunset else { return hour.isDaylight ? 0 : 1 }
        let length = end.timeIntervalSince(start)
        guard length > 0 else { return 0 }
        let light = min(end, sunset).timeIntervalSince(max(start, sunrise))
        return 1 - max(0, light) / length
    }

    /// One window being considered.
    private struct Candidate {
        var window: RunWindow
        var stormy = false
        var tooDark = false
        /// Wet or windy for someone who said never.
        var refused = false
        /// Wet, and the runner minds.
        var unwelcomeRain = false

        var allowed: Bool { !stormy && !tooDark && !refused }

        /// Nil if the forecast doesn't cover the whole window.
        init?(start: Date, length: Double, forecast: [WeatherMoment], settings: AppSettings) {
            let end = start.addingTimeInterval(length)
            var covered = 0.0, average = 0.0, feelsLike = 0.0, lowest = 100.0
            var rainChance = 0.0, windSpeed = 0.0
            var totals: [RunFactor: Double] = [:]
            for hour in forecast {
                let from = max(start, hour.date), to = min(end, hour.date.addingTimeInterval(3600))
                let seconds = to.timeIntervalSince(from)
                guard seconds > 0 else { continue }
                let share = seconds / length
                var costs = BestWindow.costs(of: hour, settings: settings)
                let dark = BestWindow.darkness(from: from, to: to, in: hour)
                if settings.windowDark != .dontMind, dark > 0 { costs[.dark] = dark * Tuning.darkCost }
                let score = max(0, 100 - costs.values.reduce(0, +))
                covered += seconds
                average += score * share
                lowest = min(lowest, score)
                feelsLike += hour.feelsLike * share
                rainChance = max(rainChance, hour.precipitationChance)
                windSpeed = max(windSpeed, hour.windSpeed)
                for (factor, cost) in costs { totals[factor, default: 0] += cost * share }

                let wet = hour.isWet || hour.condition.isSnow
                if hour.condition == .thunderstorm { stormy = true }
                if settings.windowDark == .never && dark > 0 { tooDark = true }
                if settings.windowRain == .never && wet { refused = true }
                if settings.windowWind == .never && hour.windSpeed >= Tuning.windyMph { refused = true }
                if settings.windowRain != .dontMind && wet { unwelcomeRain = true }
            }
            guard covered >= length - 1 else { return nil }
            // Half the average, half the worst hour, so an average can't hide a downpour.
            window = RunWindow(start: start, end: end, score: (average + lowest) / 2, feelsLike: feelsLike,
                               rainChance: rainChance, windSpeed: windSpeed,
                               worst: RunFactor.allCases.filter { totals[$0] != nil }.max { totals[$0]! < totals[$1]! })
        }
    }
}

extension AppSettings {
    /// The lengths of run the window can be, in minutes.
    nonisolated static let windowLengths = [30, 45, 60, 75, 90, 105, 120, 150, 180]

    /// The fewest hours that hold the run.
    nonisolated private var windowHoursNeeded: Int { (windowMinutes + 59) / 60 }

    /// Steps the run's length, opening up the hours if it no longer fits in them.
    nonisolated mutating func stepWindowLength(_ step: Int) {
        let all = AppSettings.windowLengths
        let index = all.firstIndex(of: windowMinutes) ?? 2
        windowMinutes = all[max(0, min(all.count - 1, index + step))]
        windowLatest = min(24, max(windowLatest, windowEarliest + windowHoursNeeded))
        windowEarliest = min(windowEarliest, windowLatest - windowHoursNeeded)
    }

    nonisolated mutating func stepWindowEarliest(_ step: Int) {
        windowEarliest = max(0, min(windowLatest - windowHoursNeeded, windowEarliest + step))
    }

    nonisolated mutating func stepWindowLatest(_ step: Int) {
        windowLatest = min(24, max(windowEarliest + windowHoursNeeded, windowLatest + step))
    }
}
