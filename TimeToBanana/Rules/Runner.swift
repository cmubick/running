//
//  Runner.swift
//  TimeToBanana
//
//  Who runs: the user's avatar (body, skin, hair and the colors of their
//  clothes) and their running buddy. The avatar builder on ME edits a
//  `RunnerLook`; RunnerArt.swift and DogArt.swift draw it. Saved in
//  UserDefaults: never rename a saved field or case.
//

import Foundation

nonisolated enum SkinTone: String, CaseIterable, Codable, Sendable {
    case porcelain, fair, light, tan, olive, brown, dark, deep

    var hex: UInt32 {
        switch self {
        case .porcelain: 0xFCD8C0
        case .fair: 0xF4C0A0
        case .light: 0xE4A06C
        case .tan: 0xD08850
        case .olive: 0xB87848
        case .brown: 0x9C5C34
        case .dark: 0x7C4424
        case .deep: 0x5C3018
        }
    }

    /// A darker line for the mouth and shading.
    var shadeHex: UInt32 {
        switch self {
        case .porcelain: 0xE0A888
        case .fair: 0xD49878
        case .light: 0xB87448
        case .tan: 0xA06434
        case .olive: 0x8C5430
        case .brown: 0x6C3C1C
        case .dark: 0x542C14
        case .deep: 0x3C1C0C
        }
    }
}

nonisolated enum HairStyle: String, CaseIterable, Codable, Sendable {
    case short, buzz, curly, bob, long, ponytail, bun

    var name: String { rawValue.uppercased() }
}

nonisolated enum HairColor: String, CaseIterable, Codable, Sendable {
    case black, darkBrown, brown, auburn, blonde, red, grey, white, blue, pink

    var name: String {
        switch self {
        case .darkBrown: "DARK BROWN"
        default: rawValue.uppercased()
        }
    }

    var hex: UInt32 {
        switch self {
        case .black: 0x1C1008
        case .darkBrown: 0x3C2410
        case .brown: 0x6C4420
        case .auburn: 0x8C3418
        case .blonde: 0xE8C060
        case .red: 0xD05818
        case .grey: 0x9C9C9C
        case .white: 0xE8E8E8
        case .blue: 0x3C78F8
        case .pink: 0xF878B8
        }
    }
}

/// The ten running buddies. Angie, from Skate, is the default.
nonisolated enum DogBreed: String, CaseIterable, Codable, Sendable {
    case angie, corgi, dachshund, golden, lab, pug, husky, collie, greyhound, mutt

    var name: String {
        switch self {
        case .angie: "ANGIE"
        case .corgi: "CORGI"
        case .dachshund: "DACHSHUND"
        case .golden: "GOLDEN"
        case .lab: "BLACK LAB"
        case .pug: "PUG"
        case .husky: "HUSKY"
        case .collie: "BORDER COLLIE"
        case .greyhound: "GREYHOUND"
        case .mutt: "SCRUFFY MUTT"
        }
    }
}

/// What the buddy wears for the weather.
nonisolated enum DogGear: String, Codable, Sendable {
    case none, coat, raincoat
}

nonisolated struct RunnerLook: Codable, Equatable, Sendable {
    var skin: SkinTone = .light
    var hairStyle: HairStyle = .short
    var hairColor: HairColor = .brown
    // A color for each clothing slot.
    var hatColor: ColorChoice = .yellow
    var topColor: ColorChoice = .blue
    var jacketColor: ColorChoice = .red
    var glovesColor: ColorChoice = .black
    var bottomsColor: ColorChoice = .black
    var shoesColor: ColorChoice = .white
    /// Nil for running alone.
    var buddy: DogBreed? = .angie
    var bandana: ColorChoice = .red

    init() {}

    init(skin: SkinTone, hairStyle: HairStyle, hairColor: HairColor, hat: ColorChoice, top: ColorChoice,
         jacket: ColorChoice, gloves: ColorChoice, bottoms: ColorChoice, shoes: ColorChoice) {
        self.skin = skin
        self.hairStyle = hairStyle
        self.hairColor = hairColor
        hatColor = hat
        topColor = top
        jacketColor = jacket
        glovesColor = gloves
        bottomsColor = bottoms
        shoesColor = shoes
    }

    // Decoding by hand so older saves missing newer fields still load.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = RunnerLook()
        skin = (try? c.decodeIfPresent(SkinTone.self, forKey: .skin)) ?? d.skin
        hairStyle = (try? c.decodeIfPresent(HairStyle.self, forKey: .hairStyle)) ?? d.hairStyle
        hairColor = (try? c.decodeIfPresent(HairColor.self, forKey: .hairColor)) ?? d.hairColor
        hatColor = (try? c.decodeIfPresent(ColorChoice.self, forKey: .hatColor)) ?? d.hatColor
        topColor = (try? c.decodeIfPresent(ColorChoice.self, forKey: .topColor)) ?? d.topColor
        jacketColor = (try? c.decodeIfPresent(ColorChoice.self, forKey: .jacketColor)) ?? d.jacketColor
        glovesColor = (try? c.decodeIfPresent(ColorChoice.self, forKey: .glovesColor)) ?? d.glovesColor
        bottomsColor = (try? c.decodeIfPresent(ColorChoice.self, forKey: .bottomsColor)) ?? d.bottomsColor
        shoesColor = (try? c.decodeIfPresent(ColorChoice.self, forKey: .shoesColor)) ?? d.shoesColor
        // A saved nil means "no buddy"; a missing key means an old save, so Angie.
        if c.contains(.buddy) {
            buddy = try? c.decodeIfPresent(DogBreed.self, forKey: .buddy)
        } else {
            buddy = d.buddy
        }
        bandana = (try? c.decodeIfPresent(ColorChoice.self, forKey: .bandana)) ?? d.bandana
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(skin, forKey: .skin)
        try c.encode(hairStyle, forKey: .hairStyle)
        try c.encode(hairColor, forKey: .hairColor)
        try c.encode(hatColor, forKey: .hatColor)
        try c.encode(topColor, forKey: .topColor)
        try c.encode(jacketColor, forKey: .jacketColor)
        try c.encode(glovesColor, forKey: .glovesColor)
        try c.encode(bottomsColor, forKey: .bottomsColor)
        try c.encode(shoesColor, forKey: .shoesColor)
        try c.encode(buddy, forKey: .buddy)
        try c.encode(bandana, forKey: .bandana)
    }

    private enum CodingKeys: String, CodingKey {
        case skin, hairStyle, hairColor, hatColor, topColor, jacketColor, glovesColor, bottomsColor, shoesColor
        case buddy, bandana
    }

    /// The six runners to start from (requirements 3.7). Each can be changed freely.
    static let presets: [RunnerLook] = [
        RunnerLook(skin: .light, hairStyle: .short, hairColor: .brown, hat: .yellow, top: .blue,
                   jacket: .red, gloves: .black, bottoms: .black, shoes: .white),
        RunnerLook(skin: .brown, hairStyle: .ponytail, hairColor: .black, hat: .pink, top: .teal,
                   jacket: .purple, gloves: .pink, bottoms: .navy, shoes: .pink),
        RunnerLook(skin: .fair, hairStyle: .long, hairColor: .blonde, hat: .white, top: .orange,
                   jacket: .navy, gloves: .grey, bottoms: .black, shoes: .orange),
        RunnerLook(skin: .deep, hairStyle: .curly, hairColor: .black, hat: .green, top: .yellow,
                   jacket: .green, gloves: .black, bottoms: .grey, shoes: .yellow),
        RunnerLook(skin: .olive, hairStyle: .buzz, hairColor: .darkBrown, hat: .red, top: .white,
                   jacket: .teal, gloves: .red, bottoms: .navy, shoes: .red),
        RunnerLook(skin: .tan, hairStyle: .bun, hairColor: .auburn, hat: .purple, top: .pink,
                   jacket: .black, gloves: .purple, bottoms: .purple, shoes: .teal),
    ]
}
