//
//  OutfitPicker.swift
//  TimeToBanana
//
//  What to wear (requirements 3.5): dress for 15 to 20 °F warmer than it
//  feels. Start from feels like, shift it for how warm the runner runs and the
//  kind of run, look up the base outfit in the table, then let the weather
//  (rain, wind, sun, dark, heat) and the runner's own preferences adjust it.
//  Every line says why it's there.
//

import Foundation

nonisolated enum RunType: String, CaseIterable, Codable, Sendable {
    case easy, workout, long, race

    var name: String { rawValue.uppercased() }
}

/// Why something is in the outfit, for the line under it ("GLOVES: FEELS LIKE 34°").
nonisolated enum OutfitReason: Equatable, Sendable {
    /// The run temperature put it there.
    case runTemperature(Double)
    case rain(chance: Double)
    case wind(mph: Double)
    case uv(Int)
    case clearSky
    case dark
    case heat
    case tooCold
    /// The runner's own setting (default hat, shorts down to, gloves from).
    case preference
    /// The runner swapped it.
    case swapped
    /// Hiking gear.
    case trail
    /// Always on a bike.
    case helmet
}

nonisolated struct OutfitAdvice: Equatable, Sendable {
    var outfit: Outfit
    var reasons: [OutfitLineItem: OutfitReason]
    /// The temperature the outfit was picked for.
    var runTemperature: Double
    var dogGear: DogGear
    var mood: RunnerMoodRule

    /// The outfit as list lines, top to bottom: head, top, jacket, hands, bottoms, then the neck
    /// if anything is on it, socks, then extras. Head, jacket and hands show even when empty
    /// ("NO GLOVES"), so they can be swapped back.
    var lines: [OutfitLineItem] {
        var lines: [OutfitLineItem] = [.head(outfit.head), .top(outfit.top), .jacket(outfit.jacket),
                                       .hands(outfit.hands), .bottoms(outfit.bottoms)]
        if outfit.neck != .none { lines.append(.neck(outfit.neck)) }
        lines.append(.socks(outfit.socks))
        lines += outfit.extras.map { .extra($0) }
        return lines
    }
}

/// Fine, cold (shivering) or hot (sweating), for the avatar.
nonisolated enum RunnerMoodRule: Sendable {
    case fine, cold, hot
}

nonisolated enum OutfitPicker {
    /// Feels like, shifted for the runner and the run. Walks, hikes and rides make
    /// less heat than a run, so they shift it down instead (dress warmer).
    static func runTemperature(feelsLike: Double, warmth: RunsWarmth, runType: RunType,
                               activity: Activity = .run, hikeEffort: HikeEffort = .medium) -> Double {
        let shift = activity == .run ? Tuning.runTypeOffset(runType) : Tuning.activityOffset(activity, hikeEffort)
        return feelsLike + Tuning.warmthOffset(warmth) + shift
    }

    static func advice(for weather: WeatherMoment, settings: AppSettings, runType: RunType = .easy,
                       activity: Activity = .run, hikeEffort: HikeEffort = .medium) -> OutfitAdvice {
        let t = runTemperature(feelsLike: weather.feelsLike, warmth: settings.runsWarmth, runType: runType,
                               activity: activity, hikeEffort: hikeEffort)
        var outfit = Outfit()
        var reasons: [OutfitLineItem: OutfitReason] = [:]
        let longBottoms: BottomsItem = settings.longBottoms == .tights ? .tights : .pants
        let defaultHat: HeadItem
        switch settings.defaultHat {
        case .none: defaultHat = .none
        case .cap: defaultHat = .cap
        case .visor: defaultHat = .visor
        }

        // 3. The table.
        switch t {
        case Tuning.warmFrom...:
            outfit.top = t >= Tuning.singletFrom ? .singlet : .shortSleeve
            outfit.bottoms = .shorts
            outfit.head = settings.defaultHat == .visor ? .visor : .cap
        case Tuning.shortSleeveFrom..<Tuning.warmFrom:
            outfit.top = .shortSleeve
            outfit.bottoms = .shorts
            outfit.head = defaultHat
        case Tuning.longSleeveFrom..<Tuning.shortSleeveFrom:
            outfit.top = .longSleeve
            outfit.bottoms = .shorts
            outfit.head = defaultHat
        case Tuning.headbandFrom..<Tuning.longSleeveFrom:
            outfit.top = .longSleeve
            outfit.bottoms = longBottoms
            outfit.hands = .lightGloves
            outfit.head = .headband
        case Tuning.lightJacketFrom..<Tuning.headbandFrom:
            outfit.top = .longSleeve
            outfit.bottoms = longBottoms
            outfit.jacket = .light
            outfit.hands = .lightGloves
            outfit.head = .beanie
        case Tuning.baseLayerFrom..<Tuning.lightJacketFrom:
            outfit.top = .longSleeveBase
            outfit.bottoms = longBottoms
            outfit.jacket = .light
            outfit.hands = .mittens
            outfit.head = .beanie
            outfit.neck = .gaiter
        default:
            outfit.top = .longSleeveBase
            outfit.bottoms = .tightsWindPants
            outfit.jacket = .insulated
            outfit.hands = .mittens
            outfit.head = .beanie
            outfit.neck = .gaiter
            outfit.socks = .wool
            if t < Tuning.insulatedFrom { outfit.extras.append(.treadmill) }
        }
        let byTemperature = OutfitReason.runTemperature(t)

        // The runner's own lines: shorts down to, gloves from.
        if t >= settings.shortsDownTo {
            if outfit.bottoms != .shorts {
                outfit.bottoms = .shorts
                reasons[.bottoms(.shorts)] = .preference
            }
        } else if outfit.bottoms == .shorts {
            outfit.bottoms = longBottoms
            reasons[.bottoms(longBottoms)] = .preference
        }
        if outfit.hands != .mittens {
            let wantsGloves = t <= settings.glovesFrom
            if wantsGloves && outfit.hands == .none { reasons[.hands(.lightGloves)] = .preference }
            outfit.hands = wantsGloves ? .lightGloves : .none
        }

        // 4. The weather on top.
        if weather.isWet {
            let rain = OutfitReason.rain(chance: weather.condition.isRain ? 1 : weather.precipitationChance)
            switch outfit.jacket {
            case .light:
                outfit.jacket = .rain
                reasons[.jacket(.rain)] = rain
            case .none, .vest:
                if t > Tuning.rainJacketOptionalAbove {
                    outfit.extras.append(.rainJacketOptional)
                    reasons[.extra(.rainJacketOptional)] = rain
                } else {
                    outfit.jacket = .rain
                    reasons[.jacket(.rain)] = rain
                }
            case .rain, .insulated:
                break
            }
            // A brim keeps rain out of your eyes.
            if outfit.head == .visor || outfit.head == .none {
                outfit.head = .cap
                reasons[.head(.cap)] = rain
            }
        }
        if weather.windSpeed >= Tuning.windyMph && t < Tuning.windJacketBelow
            && (outfit.jacket == .none || outfit.jacket == .vest) {
            outfit.jacket = .light
            reasons[.jacket(.light)] = .wind(mph: weather.windSpeed)
        }
        if weather.isDaylight && weather.uvIndex >= Tuning.highUV {
            outfit.extras.append(.sunscreen)
            outfit.extras.append(.sunglasses)
            reasons[.extra(.sunscreen)] = .uv(weather.uvIndex)
            reasons[.extra(.sunglasses)] = .uv(weather.uvIndex)
        } else if weather.isDaylight && weather.condition == .clear {
            outfit.extras.append(.sunglasses)
            reasons[.extra(.sunglasses)] = .clearSky
        }
        if !weather.isDaylight {
            outfit.extras.append(.reflective)
            reasons[.extra(.reflective)] = .dark
        }
        if weather.feelsLike >= Tuning.heatFrom && weather.dewPoint >= Tuning.stickyDewPoint {
            outfit.extras.append(.water)
            reasons[.extra(.water)] = .heat
        }
        if outfit.extras.contains(.treadmill) { reasons[.extra(.treadmill)] = .tooCold }
        addActivityGear(&outfit, reasons: &reasons, activity: activity, t: t, weather: weather, gear: settings.cyclingGear)

        // Everything else is there because of the temperature.
        let advice = OutfitAdvice(outfit: outfit, reasons: [:], runTemperature: t,
                                  dogGear: weather.isWet ? .raincoat : (weather.feelsLike < Tuning.dogCoatBelow ? .coat : .none),
                                  mood: weather.feelsLike < Tuning.shiverBelow ? .cold
                                      : (weather.feelsLike >= Tuning.sweatFrom ? .hot : .fine))
        var all = reasons
        for line in advice.lines where all[line] == nil {
            if case .head = line, outfit.head == defaultHat, t >= Tuning.longSleeveFrom, t < Tuning.warmFrom {
                all[line] = .preference
            } else {
                all[line] = byTemperature
            }
        }
        var result = advice
        result.reasons = all
        return result
    }

    /// The next warmer (step +1) or cooler (-1) choice for one line, or nil at the end of the list.
    static func swap(_ item: OutfitLineItem, step: Int) -> OutfitLineItem? {
        func next<T: CaseIterable & Equatable>(_ value: T) -> T? where T.AllCases == [T] {
            guard let index = T.allCases.firstIndex(of: value) else { return nil }
            let to = index + step
            return T.allCases.indices.contains(to) ? T.allCases[to] : nil
        }
        switch item {
        case .head(let head):
            // Runners' hats only: a sun hat or helmet stays put.
            guard let index = HeadItem.swaps.firstIndex(of: head) else { return nil }
            let to = index + step
            return HeadItem.swaps.indices.contains(to) ? .head(HeadItem.swaps[to]) : nil
        case .top(let top): return next(top).map { .top($0) }
        case .jacket(let jacket): return next(jacket).map { .jacket($0) }
        case .hands(let hands): return next(hands).map { .hands($0) }
        case .bottoms(let bottoms): return next(bottoms).map { .bottoms($0) }
        case .neck(let neck): return next(neck).map { .neck($0) }
        case .socks(let socks): return next(socks).map { .socks($0) }
        case .extra: return nil
        }
    }
}

extension Outfit {
    /// The outfit with one line changed.
    nonisolated func replacing(_ item: OutfitLineItem) -> Outfit {
        var outfit = self
        switch item {
        case .head(let head): outfit.head = head
        case .top(let top): outfit.top = top
        case .jacket(let jacket): outfit.jacket = jacket
        case .hands(let hands): outfit.hands = hands
        case .bottoms(let bottoms): outfit.bottoms = bottoms
        case .neck(let neck): outfit.neck = neck
        case .socks(let socks): outfit.socks = socks
        case .extra: break
        }
        return outfit
    }
}
