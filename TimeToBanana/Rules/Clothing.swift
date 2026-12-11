//
//  Clothing.swift
//  TimeToBanana
//
//  The clothing catalog (requirements 3.4): every item, by slot, warmest last.
//  The saved names (raw values) are part of users' data: never rename one.
//

import Foundation

nonisolated enum HeadItem: String, CaseIterable, Codable, Sendable {
    case none, visor, cap, headband, beanie
    /// For hikes in the sun, and a bike's helmet (requirements 11.7). Not in a
    /// runner's warmer-cooler swaps.
    case sunHat, helmet

    var name: String {
        switch self {
        case .none: "NO HAT"
        case .visor: "VISOR"
        case .cap: "RUNNING CAP"
        case .headband: "EAR WARMER"
        case .beanie: "BEANIE"
        case .sunHat: "SUN HAT"
        case .helmet: "HELMET"
        }
    }

    /// The head items a runner steps through with − and +, coolest first.
    static let swaps: [HeadItem] = [.none, .visor, .cap, .headband, .beanie]
}

nonisolated enum TopItem: String, CaseIterable, Codable, Sendable {
    case singlet, shortSleeve, longSleeve, longSleeveBase

    var name: String {
        switch self {
        case .singlet: "SINGLET"
        case .shortSleeve: "SHORT SLEEVE"
        case .longSleeve: "LONG SLEEVE"
        case .longSleeveBase: "LONG SLEEVE + BASE LAYER"
        }
    }
}

nonisolated enum JacketItem: String, CaseIterable, Codable, Sendable {
    case none, vest, light, rain, insulated

    var name: String {
        switch self {
        case .none: "NO JACKET"
        case .vest: "VEST"
        case .light: "LIGHT JACKET"
        case .rain: "RAIN JACKET"
        case .insulated: "INSULATED JACKET"
        }
    }
}

nonisolated enum HandsItem: String, CaseIterable, Codable, Sendable {
    case none, lightGloves, mittens

    var name: String {
        switch self {
        case .none: "NO GLOVES"
        case .lightGloves: "LIGHT GLOVES"
        case .mittens: "MITTENS"
        }
    }
}

nonisolated enum BottomsItem: String, CaseIterable, Codable, Sendable {
    case shorts, capris, tights, pants, tightsWindPants

    var name: String {
        switch self {
        case .shorts: "SHORTS"
        case .capris: "CAPRIS"
        case .tights: "TIGHTS"
        case .pants: "RUNNING PANTS"
        case .tightsWindPants: "TIGHTS + WIND PANTS"
        }
    }
}

nonisolated enum NeckItem: String, CaseIterable, Codable, Sendable {
    case none, gaiter

    var name: String { self == .none ? "NOTHING ON YOUR NECK" : "NECK GAITER" }
}

nonisolated enum SocksItem: String, CaseIterable, Codable, Sendable {
    case regular, wool

    var name: String { self == .regular ? "RUNNING SOCKS" : "WOOL SOCKS" }
}

/// Things that go with an outfit rather than replacing anything.
nonisolated enum ExtraItem: String, CaseIterable, Codable, Sendable {
    case sunglasses, sunscreen, reflective, water, treadmill, rainJacketOptional
    // Hikes.
    case trailShoes, hikingBoots, pack, spareLayer
    // Cycling gear.
    case shoeCovers, helmetCap

    var name: String {
        switch self {
        case .sunglasses: "SUNGLASSES"
        case .sunscreen: "SUNSCREEN"
        case .reflective: "REFLECTIVE VEST OR LIGHTS"
        case .water: "CARRY WATER"
        case .treadmill: "CONSIDER THE TREADMILL"
        case .rainJacketOptional: "LIGHT RAIN JACKET (OPTIONAL)"
        case .trailShoes: "TRAIL SHOES"
        case .hikingBoots: "HIKING BOOTS"
        case .pack: "A PACK WITH WATER"
        case .spareLayer: "A SPARE LAYER IN THE PACK"
        case .shoeCovers: "SHOE COVERS"
        case .helmetCap: "CAP UNDER THE HELMET"
        }
    }
}

/// One whole outfit.
nonisolated struct Outfit: Codable, Equatable, Sendable {
    var head: HeadItem = .cap
    var top: TopItem = .shortSleeve
    var jacket: JacketItem = .none
    var hands: HandsItem = .none
    var bottoms: BottomsItem = .shorts
    var neck: NeckItem = .none
    var socks: SocksItem = .regular
    var extras: [ExtraItem] = []
}

/// The slots, in the order the outfit list shows them.
nonisolated enum ClothingSlot: String, CaseIterable, Codable, Sendable {
    case head, top, jacket, hands, bottoms, neck, socks

    var name: String { rawValue.uppercased() }
}

/// One line of the outfit list: an item in its slot, or an extra.
nonisolated enum OutfitLineItem: Equatable, Hashable, Sendable {
    case head(HeadItem), top(TopItem), jacket(JacketItem), hands(HandsItem), bottoms(BottomsItem)
    case neck(NeckItem), socks(SocksItem), extra(ExtraItem)

    var name: String {
        switch self {
        case .head(let item): item.name
        case .top(let item): item.name
        case .jacket(let item): item.name
        case .hands(let item): item.name
        case .bottoms(let item): item.name
        case .neck(let item): item.name
        case .socks(let item): item.name
        case .extra(let item): item.name
        }
    }
}
