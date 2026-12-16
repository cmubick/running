//
//  RunnerArt.swift
//  TimeToBanana
//
//  The runner avatar, seen from the front, drawn from a body template whose
//  letters name body parts. Each clothing item says which parts it covers and
//  in what color, so any mix of items, in any of the user's colors, draws
//  correctly from one set of drawings. Hair and hats are small templates laid
//  over the head; details (zips, puffy stripes, sunglasses, the reflective
//  vest, a race bib) go on last, then a dark outline around everything.
//
//  Body template letters:
//    H head   r ear   e eye   m mouth   N neck
//    S shoulders   B chest and belly   U upper arm   L forearm   P hand
//    W hips   T thigh   K knee   C shin   A ankle   F shoe (bottom row is the sole)
//
//  Hair: X hair   x hair in shadow.   Hats: c hat   k brim or fold   p pom-pom.
//

import Foundation

nonisolated enum RunnerPose: CaseIterable, Sendable {
    case stand
    /// Mid-stride: left knee up and left hand forward.
    case jogLeft
    /// The other stride, a mirror of jogLeft.
    case jogRight
}

/// How the runner feels about the weather, for a sweat drop or a cold blue nose.
nonisolated enum RunnerMood: Sendable {
    case fine, cold, hot
}

nonisolated enum RunnerArt {
    static let width = 18
    /// Rows above the head, for big hair, buns and pom-poms.
    static let headroom = 2
    /// The finished picture, with the outline all round.
    static let canvasWidth = width + 2
    static let canvasHeight = headroom + 32 + 2

    // MARK: Body

    static let head = [
        "......HHHHHH......",
        ".....HHHHHHHH.....",
        "....HHHHHHHHHH....",
        "....HHHHHHHHHH....",
        "...rHHHHHHHHHHr...",
        "...rHHeHHHHeHHr...",
        "....HHeHHHHeHH....",
        "....HHHHHHHHHH....",
        ".....HHHmmHHH.....",
        "......HHHHHH......",
    ]

    static let standBody = [
        ".......NNNN.......",
        ".....SSBBBBSS.....",
        "....USSBBBBSSU....",
        "...UUBBBBBBBBUU...",
        "...UUBBBBBBBBUU...",
        "...UUBBBBBBBBUU...",
        "...LLBBBBBBBBLL...",
        "...LLBBBBBBBBLL...",
        "...LLBBBBBBBBLL...",
        "...PPWWWWWWWWPP...",
        "...PPWWWWWWWWPP...",
        ".....TTTTTTTT.....",
        ".....TTT..TTT.....",
        ".....TTT..TTT.....",
        ".....TTT..TTT.....",
        ".....KKK..KKK.....",
        ".....CCC..CCC.....",
        ".....CCC..CCC.....",
        ".....CCC..CCC.....",
        ".....AAA..AAA.....",
        "....FFFF..FFFF....",
        "....FFFF..FFFF....",
    ]

    /// Left knee up, left hand forward (higher), right arm back.
    static let jogBody = [
        ".......NNNN.......",
        ".....SSBBBBSS.....",
        "....USSBBBBSSU....",
        "...UUBBBBBBBBUU...",
        "...UUBBBBBBBBUU...",
        "...UUBBBBBBBBUU...",
        "...LLBBBBBBBBLL...",
        "...PPBBBBBBBBLL...",
        "...PPBBBBBBBBLL...",
        ".....WWWWWWWWPP...",
        ".....WWWWWWWWPP...",
        ".....TTTTTTTT.....",
        ".....TTT..TTT.....",
        ".....TTT..TTT.....",
        ".....KKK..TTT.....",
        ".....CCC..KKK.....",
        ".....CCC..CCC.....",
        ".....AAA..CCC.....",
        "....FFFF..CCC.....",
        "....FFFF..AAA.....",
        "..........FFFF....",
        "..........FFFF....",
    ]

    static func body(for pose: RunnerPose) -> [String] {
        switch pose {
        case .stand: standBody
        case .jogLeft: jogBody
        case .jogRight: jogBody.map { String($0.reversed()) }
        }
    }

    // MARK: Hair (12 rows: two above the head, then the head's ten)

    static func hair(_ style: HairStyle, tailUp: Bool) -> [String] {
        switch style {
        case .short:
            return [
                "..................",
                "..................",
                "......XXXXXX......",
                ".....XXXXXXXX.....",
                "....XXXXXXXXXX....",
                "....XxXXXXXXXX....",
                "....X........X....",
            ]
        case .buzz:
            return [
                "..................",
                "..................",
                "......xxxxxx......",
                ".....xXxXxXxx.....",
                "....xx......xx....",
            ]
        case .curly:
            return [
                "......XXXXXX......",
                "....XXXxXXXXXX....",
                "...XXXXXXXXxXXX...",
                "..XXxXXXXXXXXXXX..",
                "..XXXXXXXXXXxXXX..",
                "..XXXxXXXXXXXXXX..",
                "..XXX........XXX..",
                "..XX..........XX..",
                "..XX..........XX..",
                "...X..........X...",
            ]
        case .bob:
            return [
                "..................",
                "..................",
                "......XXXXXX......",
                ".....XXXXXXXX.....",
                "....XXXXXXXXXX....",
                "...XXXXXXXXXXXX...",
                "...XX........XX...",
                "...XX........XX...",
                "...XX........XX...",
                "...XX........XX...",
                "...XXx......xXX...",
            ]
        case .long:
            return [
                "..................",
                "..................",
                "......XXXXXX......",
                ".....XXXXXXXX.....",
                "....XXXXXXXXXX....",
                "...XXXXXXXXXXXX...",
                "...XX........XX...",
                "...XX........XX...",
                "...XX........XX...",
                "...XX........XX...",
                "...XX........XX...",
                "...XX........XX...",
                "...Xx........xX...",
                "...xx........xx...",
                "...x..........x...",
            ]
        case .ponytail:
            // The tail swings up a pixel on alternate frames.
            let tail = tailUp
                ? ["....XXXXXXXXXX.XX.", "....X........X.XX.", "...............XX.", "...............Xx.", "................x."]
                : ["....XXXXXXXXXX....", "....X........X.XX.", "...............XX.", "...............XX.", "...............Xx."]
            return [
                "..................",
                "..................",
                "......XXXXXX......",
                ".....XXXXXXXXx....",
                "....XXXXXXXXXXx...",
            ] + tail + ["................x."]
        case .bun:
            return [
                ".......XXXX.......",
                ".......XxXX.......",
                "......XXXXXX......",
                ".....XXXXXXXX.....",
                "....XXXXXXXXXX....",
                "....XX......XX....",
                "....X........X....",
            ]
        }
    }

    // MARK: Hats (same 12-row grid as hair)

    static func hat(_ item: HeadItem) -> [String] {
        switch item {
        case .none:
            return []
        case .cap:
            return [
                "..................",
                "..................",
                "......cccccc......",
                ".....cccccccc.....",
                "....cccccccccc....",
                "...kkkkkkkkkkkk...",
            ]
        case .visor:
            return [
                "..................",
                "..................",
                "..................",
                "..................",
                "....cccccccccc....",
                "...kkkkkkkkkkkk...",
            ]
        case .headband:
            return [
                "..................",
                "..................",
                "..................",
                "..................",
                "..................",
                "....cccccccccc....",
                "...cc........cc...",
                "...cc........cc...",
            ]
        case .beanie:
            return [
                "........pp........",
                ".......pppp.......",
                "......cccccc......",
                ".....cccccccc.....",
                "....cccccccccc....",
                "....kkkkkkkkkk....",
                "...kk........kk...",
            ]
        case .sunHat:
            return [
                "..................",
                "..................",
                "......cccccc......",
                ".....cccccccc.....",
                ".....cccccccc.....",
                "..kkkkkkkkkkkkkk..",
            ]
        case .helmet:
            // A bike helmet with vents, and its straps down past the ears.
            return [
                "......cccccc......",
                "....cccpccpccc....",
                "...cccccccccccc...",
                "...cccpccccpccc...",
                "...kkkkkkkkkkkk...",
                "...k..........k...",
                "...k..........k...",
                "....k........k....",
            ]
        }
    }

    // MARK: Drawing

    /// Which color each body part takes, from the skin out, for any view of the runner.
    static func partColors(look: RunnerLook, outfit: Outfit, mood: RunnerMood = .fine) -> [Character: PixelColor] {
        let skin = PixelColor(look.skin.hex)
        let skinShade = PixelColor(look.skin.shadeHex)
        let top = PixelColor(look.topColor)
        let jacket = PixelColor(look.jacketColor)
        let bottoms = PixelColor(look.bottomsColor)
        let gloves = PixelColor(look.glovesColor)
        let shoes = PixelColor(look.shoesColor)
        // Which color each body part takes, from the skin out.
        var part: [Character: PixelColor] = [
            "H": skin, "r": skin, "e": Palette.black, "m": skinShade, "N": skin, "S": skin, "B": skin,
            "U": skin, "L": skin, "P": skin, "W": skin, "T": skin, "K": skin, "C": skin,
            "A": outfit.socks == .wool ? PixelColor(0xC8C0B0) : Palette.white, "F": shoes,
        ]
        if mood == .cold { part["m"] = PixelColor(0x9CB8E8) }

        // Top.
        switch outfit.top {
        case .singlet:
            part["B"] = top
        case .shortSleeve:
            for key in "BSU" { part[key] = top }
        case .longSleeve, .longSleeveBase:
            for key in "BSUL" { part[key] = top }
        }
        if outfit.top == .longSleeveBase { part["N"] = top.darker(0.8) }
        // Jacket over the top.
        switch outfit.jacket {
        case .none: break
        case .vest:
            for key in "BS" { part[key] = jacket }
        case .light, .rain, .insulated:
            for key in "BSUL" { part[key] = jacket }
        }
        // Bottoms.
        let covered: String
        switch outfit.bottoms {
        case .shorts: covered = "WT"
        case .capris: covered = "WTK"
        case .tights: covered = "WTKC"
        case .pants, .tightsWindPants: covered = "WTKCA"
        }
        for key in covered { part[key] = bottoms }
        if outfit.hands != .none { part["P"] = gloves }

        return part
    }

    /// The runner in an outfit, in one pose. `frame` swings the ponytail.
    static func canvas(look: RunnerLook, outfit: Outfit, pose: RunnerPose = .stand, frame: Int = 0,
                       mood: RunnerMood = .fine, bib: Bool = false) -> PixelCanvas {
        let jacket = PixelColor(look.jacketColor)
        let bottoms = PixelColor(look.bottomsColor)
        let gloves = PixelColor(look.glovesColor)
        let shoes = PixelColor(look.shoesColor)
        let hatColor = PixelColor(look.hatColor)

        let part = partColors(look: look, outfit: outfit, mood: mood)

        let rows = head + body(for: pose)
        var figure = PixelCanvas(width: width, height: headroom + rows.count)
        figure.draw(PixelSprite(rows, colors: part), x: 0, y: 0)

        // Places a 12-row overlay (hair, hats) at the top of the figure.
        func overlay(_ template: [String], _ colors: [Character: PixelColor]) {
            guard !template.isEmpty else { return }
            figure.draw(PixelSprite(template, colors: colors), x: 0, y: figure.height - template.count)
        }
        /// (x, y) counted from the top-left of the figure.
        func put(_ x: Int, _ y: Int, _ color: PixelColor) {
            figure.set(x, figure.height - 1 - y, color)
        }
        let rowsDown = headroom  // where the head starts
        let bodyTop = headroom + head.count

        // Details on the clothes, by pose-independent rows.
        let torsoRows = (bodyTop + 1)...(bodyTop + 8)
        if outfit.jacket != .none {
            // A zip down the middle.
            for y in torsoRows { put(8, y, jacket.darker(0.7)) }
        }
        if outfit.jacket == .insulated {
            // Puffy stripes.
            for y in stride(from: bodyTop + 3, through: bodyTop + 8, by: 2) {
                for x in 3...14 where figure.isSet(x, figure.height - 1 - y) {
                    let here = figure.pixel(x, figure.height - 1 - y)
                    if here == jacket { put(x, y, jacket.darker(0.8)) }
                }
            }
        }
        if outfit.jacket == .rain {
            // A shiny highlight on the chest and a hood behind the neck.
            put(6, bodyTop + 2, jacket.lighter(0.5))
            put(6, bodyTop + 3, jacket.lighter(0.5))
            for x in 6...11 { put(x, bodyTop, jacket.darker(0.8)) }
        }
        if outfit.bottoms == .tightsWindPants {
            // A light stripe down the outside of each leg.
            for y in (bodyTop + 11)..<(figure.height - 2) {
                for x in [5, 12] where figure.pixel(x, figure.height - 1 - y) == bottoms {
                    put(x, y, bottoms.isLightish ? bottoms.darker(0.75) : bottoms.lighter())
                }
            }
        }
        if outfit.hands == .mittens {
            // Mittens are chunkier: a thumb sticking in.
            for y in 0..<figure.height {
                for x in [5, 12] where figure.pixel(x - (x == 5 ? 1 : -1), y) == gloves
                    && !figure.isSet(x, y) {
                    figure.set(x, y, gloves.darker(0.8))
                }
            }
        }
        // Shoe soles: the bottom row of each shoe.
        for x in 0..<width where figure.pixel(x, 0) == shoes {
            figure.set(x, 0, shoes == Palette.white || look.shoesColor == .white ? Palette.lightGrey : Palette.white)
        }

        // Hair, then the hat over it.
        let hairColor = PixelColor(look.hairColor.hex)
        overlay(hair(look.hairStyle, tailUp: frame % 2 == 1), ["X": hairColor, "x": hairColor.darker(0.75)])
        overlay(hat(outfit.head), ["c": hatColor, "k": hatColor.darker(0.75),
                                   "p": look.hatColor == .white ? Palette.lightGrey : Palette.white])

        if outfit.neck == .gaiter {
            let gaiter = hatColor.darker(0.85)
            for x in 6...11 { put(x, rowsDown + 9, gaiter) }
            for x in 5...12 { put(x, bodyTop, gaiter) }
        }
        if outfit.extras.contains(.sunglasses) {
            let lens = PixelColor(0x101010)
            for x in [4, 5, 6, 7, 10, 11, 12, 13] { put(x, rowsDown + 5, lens) }
            for x in [8, 9] { put(x, rowsDown + 5, PixelColor(0x3C3C3C)) }
            for x in [5, 6, 7, 10, 11, 12] { put(x, rowsDown + 6, lens) }
            put(5, rowsDown + 5, PixelColor(0x6888FC))
            put(10, rowsDown + 5, PixelColor(0x6888FC))
        }
        if outfit.extras.contains(.reflective) {
            let neon = PixelColor(0xB8F818)
            for y in torsoRows {
                put(6, y, neon)
                put(11, y, neon)
            }
            for x in 5...12 { put(x, bodyTop + 7, neon) }
        }
        if bib {
            // A race bib pinned to the chest, with a number on it.
            for y in (bodyTop + 3)...(bodyTop + 6) {
                for x in 6...11 { put(x, y, Palette.white) }
            }
            for (x, y) in [(7, 4), (8, 4), (8, 5), (8, 6), (10, 4), (10, 5), (10, 6)] {
                put(x, bodyTop + y - 0, Palette.black)
            }
        }
        if mood == .hot {
            // A sweat drop by the forehead.
            let drop = PixelColor(0x3CBCFC)
            put(15, rowsDown + 1, drop)
            put(15, rowsDown + 2, drop)
            put(16, rowsDown + 2, drop)
            put(15, rowsDown + 3, Palette.white)
            put(16, rowsDown + 3, drop)
        }

        return outlined(figure)
    }

    /// The figure with a one-pixel dark outline all round, for reading on any sky.
    static func outlined(_ figure: PixelCanvas, color: PixelColor = PixelColor(0x101010)) -> PixelCanvas {
        var out = PixelCanvas(width: figure.width + 2, height: figure.height + 2)
        for y in 0..<out.height {
            for x in 0..<out.width {
                let fx = x - 1, fy = y - 1
                guard !figure.isSet(fx, fy) else { continue }
                if figure.isSet(fx - 1, fy) || figure.isSet(fx + 1, fy) || figure.isSet(fx, fy - 1) || figure.isSet(fx, fy + 1) {
                    out.set(x, y, color)
                }
            }
        }
        out.draw(figure, x: 1, y: 1)
        return out
    }

    /// Every body and hair template, for checking widths in tests.
    static var allTemplates: [[String]] {
        [head, standBody, jogBody]
            + HairStyle.allCases.flatMap { [hair($0, tailUp: false), hair($0, tailUp: true)] }
            + HeadItem.allCases.map(hat)
    }
}

nonisolated extension PixelColor {
    /// The same color lifted toward white.
    func lighter(_ amount: Double = 0.35) -> PixelColor {
        var color = self
        color.r = UInt8(Double(r) + (255 - Double(r)) * amount)
        color.g = UInt8(Double(g) + (255 - Double(g)) * amount)
        color.b = UInt8(Double(b) + (255 - Double(b)) * amount)
        return color
    }

    var isLightish: Bool { (Int(r) * 30 + Int(g) * 59 + Int(b) * 11) / 100 > 140 }
}
