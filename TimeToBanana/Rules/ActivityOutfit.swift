//
//  ActivityOutfit.swift
//  TimeToBanana
//
//  What to wear for walks, hikes and rides (requirements 11.7). Walking makes
//  less heat than running, so a walk dresses for less extra warmth. A hike
//  asks how hard: an easy one dresses like a walk, harder ones move toward a
//  run's, and every hike adds trail shoes or boots, a pack with water and a
//  spare layer, plus a sun hat in the sun. A ride is everyday clothes with a
//  shift for the wind you make, and the helmet always; cycling gear the rider
//  turns on (on ME) takes over where it fits.
//

import Foundation

nonisolated enum HikeEffort: String, CaseIterable, Codable, Sendable {
    case easy, medium, hard

    var name: String { rawValue.uppercased() }
}

/// Cycling gear a rider can say they have. Saved by raw value: never rename.
nonisolated enum CyclingGear: String, CaseIterable, Codable, Sendable {
    case jersey, bibShorts, armWarmers, legWarmers, fullFingerGloves, helmetCap, shoeCovers

    var name: String {
        switch self {
        case .jersey: "JERSEY"
        case .bibShorts: "BIB SHORTS"
        case .armWarmers: "ARM WARMERS"
        case .legWarmers: "LEG WARMERS"
        case .fullFingerGloves: "FULL-FINGER GLOVES"
        case .helmetCap: "HELMET CAP"
        case .shoeCovers: "SHOE COVERS"
        }
    }
}

nonisolated extension OutfitPicker {
    /// Hike and ride changes on top of the outfit for the temperature and weather.
    static func addActivityGear(_ outfit: inout Outfit, reasons: inout [OutfitLineItem: OutfitReason],
                                activity: Activity, t: Double, weather: WeatherMoment, gear: [CyclingGear]) {
        switch activity {
        case .run, .walk:
            break
        case .hike:
            // A sun hat in the sun, when it's warm enough not to want a warm one.
            let sunny = weather.isDaylight && (weather.uvIndex >= Tuning.highUV || weather.condition == .clear)
            if sunny && !weather.isWet && t >= Tuning.longSleeveFrom {
                outfit.head = .sunHat
                reasons[.head(.sunHat)] = weather.uvIndex >= Tuning.highUV ? .uv(weather.uvIndex) : .clearSky
            }
            // Boots when it's wet or cold underfoot, trail shoes otherwise.
            if weather.isWet {
                outfit.extras.append(.hikingBoots)
                reasons[.extra(.hikingBoots)] = .rain(chance: weather.condition.isRain ? 1 : weather.precipitationChance)
            } else if t < Tuning.bootsBelow {
                outfit.extras.append(.hikingBoots)
                reasons[.extra(.hikingBoots)] = .runTemperature(t)
            } else {
                outfit.extras.append(.trailShoes)
                reasons[.extra(.trailShoes)] = .trail
            }
            // The pack carries the water.
            outfit.extras.removeAll { $0 == .water }
            outfit.extras.append(.pack)
            outfit.extras.append(.spareLayer)
            reasons[.extra(.pack)] = .trail
            reasons[.extra(.spareLayer)] = .trail
            outfit.extras.removeAll { $0 == .treadmill }
        case .bike:
            let wantedWarmHat = outfit.head == .beanie || outfit.head == .headband
            outfit.head = .helmet
            reasons[.head(.helmet)] = .helmet
            if wantedWarmHat && gear.contains(.helmetCap) {
                outfit.extras.append(.helmetCap)
                reasons[.extra(.helmetCap)] = .runTemperature(t)
            }
            if t < Tuning.headbandFrom && gear.contains(.shoeCovers) {
                outfit.extras.append(.shoeCovers)
                reasons[.extra(.shoeCovers)] = .runTemperature(t)
            }
            outfit.extras.removeAll { $0 == .treadmill }
        }
    }
}

extension OutfitLineItem {
    /// The item's name for the activity: plain names off a run ("CAP", "PANTS"),
    /// everyday clothes on a bike, or the cycling gear the rider has.
    nonisolated func name(for activity: Activity, gear: [CyclingGear] = []) -> String {
        switch activity {
        case .run:
            return name
        case .walk, .hike:
            return name.replacingOccurrences(of: "RUNNING ", with: "")
        case .bike:
            let has = Set(gear)
            switch self {
            case .top(let top):
                switch top {
                case .singlet: return has.contains(.jersey) ? "CYCLING JERSEY" : "TANK TOP"
                case .shortSleeve: return has.contains(.jersey) ? "CYCLING JERSEY" : "T-SHIRT"
                case .longSleeve:
                    if has.contains(.jersey) { return has.contains(.armWarmers) ? "JERSEY + ARM WARMERS" : "LONG SLEEVE JERSEY" }
                    return "LONG SLEEVE SHIRT"
                case .longSleeveBase:
                    return has.contains(.jersey) ? "LONG SLEEVE JERSEY + BASE LAYER" : "LONG SLEEVE + BASE LAYER"
                }
            case .bottoms(let bottoms):
                let bibs = has.contains(.bibShorts)
                switch bottoms {
                case .shorts: return bibs ? "BIB SHORTS" : "SHORTS"
                case .capris, .tights:
                    if bibs { return has.contains(.legWarmers) ? "BIB SHORTS + LEG WARMERS" : "BIB TIGHTS" }
                    return "PANTS"
                case .pants: return bibs ? "BIB TIGHTS" : "PANTS"
                case .tightsWindPants: return bibs ? "BIB TIGHTS + WIND PANTS" : "WARM PANTS + WIND PANTS"
                }
            case .hands(let hands):
                switch hands {
                case .none: return name
                case .lightGloves: return has.contains(.fullFingerGloves) ? "FULL-FINGER GLOVES" : "LIGHT GLOVES"
                case .mittens: return "WARM GLOVES"
                }
            default:
                return name.replacingOccurrences(of: "RUNNING ", with: "")
            }
        }
    }
}
