//
//  ClothingIcons.swift
//  TimeToBanana
//
//  A 12 x 12 icon for every clothing item and extra, drawn in the user's
//  color for that slot, for the outfit list on the Wear screen.
//
//  Template letters:
//    x the item's color   d the color in shadow   l a light trim
//    o dark outline   w white   s skin   k black   y yellow   g lime
//

enum ClothingIcons {
    static let size = 12

    // MARK: Head

    static let visor = [
        "............",
        "............",
        "............",
        "............",
        "..oooooooo..",
        ".oxxxxxxxxo.",
        ".oxxxxxxxxo.",
        "oddddddddddo",
        "odddddddddo.",
        ".oooooooo...",
        "............",
        "............",
    ]

    static let cap = [
        "............",
        ".....oo.....",
        "...ooxxoo...",
        "..oxxxxxxo..",
        ".oxxxlxxxxo.",
        ".oxxxlxxxxo.",
        ".oxxxxxxxxo.",
        "oddddddddddo",
        "oddddddddddo",
        ".oooooooooo.",
        "............",
        "............",
    ]

    static let headband = [
        "............",
        "............",
        "............",
        "...oooooo...",
        "..oxxxxxxo..",
        ".oxdooooxxo.",
        "oxxo....oxxo",
        "oxxo....oxxo",
        "oxxo....oxxo",
        ".oo......oo.",
        "............",
        "............",
    ]

    static let beanie = [
        ".....ww.....",
        "....wwww....",
        "....oooo....",
        "...oxxxxo...",
        "..oxxdxxxo..",
        ".oxxxdxxxxo.",
        ".oxxxdxxxxo.",
        ".oxxxxxxxxo.",
        "oddddddddddo",
        "oldldldldldo",
        "oddddddddddo",
        ".oooooooooo.",
    ]

    // MARK: Tops

    static let singlet = [
        "...o....o...",
        "...ox..xo...",
        "..oxxooxxo..",
        "..oxxxxxxo..",
        "..oxxxxxxo..",
        "..oxxxxxxo..",
        "..oxxxxxxo..",
        "..oxxxxxxo..",
        "..oxxxxxxo..",
        "..oddddddo..",
        "..oooooooo..",
        "............",
    ]

    static let shortSleeve = [
        "...oo..oo...",
        ".ooxxooxxoo.",
        "oxxxxxxxxxxo",
        "oxxxxxxxxxxo",
        "oddxxxxxxddo",
        ".oooxxxxooo.",
        "...oxxxxo...",
        "...oxxxxo...",
        "...oxxxxo...",
        "...oddddo...",
        "...oooooo...",
        "............",
    ]

    static let longSleeve = [
        "...oo..oo...",
        ".ooxxooxxoo.",
        "oxxxxxxxxxxo",
        "oxxxxxxxxxxo",
        "oxxoxxxxoxxo",
        "oxxoxxxxoxxo",
        "oxxoxxxxoxxo",
        "oxxoxxxxoxxo",
        "oddoxxxxoddo",
        "oooxddddxooo",
        "...oooooo...",
        "............",
    ]

    static let longSleeveBase = [
        "....dddd....",
        "...oddddo...",
        ".ooxxooxxoo.",
        "oxxxxxxxxxxo",
        "oxxoxxxxoxxo",
        "oxxoxxxxoxxo",
        "oxxoxxxxoxxo",
        "oxxoxxxxoxxo",
        "olloxxxxollo",
        "oooxddddxooo",
        "...oooooo...",
        "............",
    ]

    // MARK: Jackets

    static let vest = [
        "...oo..oo...",
        "..oxxowoxxo.",
        "..oxxxwxxxo.",
        "..oxxxwxxxo.",
        "..oxxxwxxxo.",
        "..oxxxwxxxo.",
        "..oxxxwxxxo.",
        "..oxxxwxxxo.",
        "..odddwdddo.",
        "..oooooooo..",
        "............",
        "............",
    ]

    static let lightJacket = [
        "...oddddo...",
        ".ooxxdwdxxo.",
        "oxxxxxwxxxxo",
        "oxxxxxwxxxxo",
        "oxxoxxwxxoxo",
        "oxxoxxwxxoxo",
        "oxxoxxwxxoxo",
        "oxxoxxwxxoxo",
        "oddoxxwxxodo",
        "oooodddddooo",
        "....ooooo...",
        "............",
    ]

    static let rainJacket = [
        "...oooooo...",
        "..oxxxxxxo..",
        ".oxxdddddxo.",
        "oxxxdwwwdxxo",
        "oxlxxxwxxxxo",
        "oxlxoxwxxoxo",
        "oxxxoxwxxoxo",
        "oxxxoxwxxoxo",
        "oddooxwxxodo",
        "oooodddddooo",
        "....ooooo...",
        "............",
    ]

    static let insulated = [
        "...oddddo...",
        ".ooxxdwdxxo.",
        "oxxxxxwxxxxo",
        "oddddddddddo",
        "oxxxxxwxxxxo",
        "oddddddddddo",
        "oxxxxxwxxxxo",
        "oddddddddddo",
        "oxxxxxwxxxxo",
        "oooodddddooo",
        "....ooooo...",
        "............",
    ]

    // MARK: Hands

    static let lightGloves = [
        "............",
        "...o.o.o....",
        "..oxoxoxo...",
        "..oxoxoxo...",
        "..oxxxxxo.o.",
        "..oxxxxxxoxo",
        "..oxxxxxxxo.",
        "..oxxxxxxo..",
        "...oxxxxo...",
        "...oddddo...",
        "...oooooo...",
        "............",
    ]

    static let mittens = [
        "............",
        "....oooo....",
        "...oxxxxo...",
        "..oxxxxxxo..",
        "..oxxxxxxooo",
        "..oxxxxxxoxo",
        "..oxxxxxxxo.",
        "..oxxxxxxo..",
        "...oxxxxo...",
        "...ollllo...",
        "...oooooo...",
        "............",
    ]

    // MARK: Bottoms

    static let shorts = [
        "............",
        "............",
        "..oooooooo..",
        "..oddddddo..",
        "..oxxxxxxo..",
        ".oxxxxxxxxo.",
        ".oxxxooxxxo.",
        ".oxxo..oxxo.",
        ".oooo..oooo.",
        "............",
        "............",
        "............",
    ]

    static let capris = [
        "..oooooooo..",
        "..oddddddo..",
        "..oxxxxxxo..",
        ".oxxxxxxxxo.",
        ".oxxxooxxxo.",
        ".oxxo..oxxo.",
        ".oxxo..oxxo.",
        ".oxxo..oxxo.",
        ".oddo..oddo.",
        ".oooo..oooo.",
        "............",
        "............",
    ]

    static let tights = [
        "..oooooooo..",
        "..oddddddo..",
        "..oxxxxxxo..",
        "..oxxxxxxo..",
        "..oxxooxxo..",
        "..oxxooxxo..",
        "..oxo..oxo..",
        "..oxo..oxo..",
        "..oxo..oxo..",
        "..oxo..oxo..",
        "..odo..odo..",
        "..ooo..ooo..",
    ]

    static let pants = [
        "..oooooooo..",
        "..oddddddo..",
        ".oxxxxxxxxo.",
        ".oxxxxxxxxo.",
        ".oxxxooxxxo.",
        ".oxxo..oxxo.",
        ".oxxo..oxxo.",
        ".oxxo..oxxo.",
        ".oxxo..oxxo.",
        ".oxxo..oxxo.",
        ".oddo..oddo.",
        ".oooo..oooo.",
    ]

    static let windPants = [
        "..oooooooo..",
        "..oddddddo..",
        ".olxxxxxxlo.",
        ".olxxxxxxlo.",
        ".olxxooxxlo.",
        ".olxo..oxlo.",
        ".olxo..oxlo.",
        ".olxo..oxlo.",
        ".olxo..oxlo.",
        ".olxo..oxlo.",
        ".oddo..oddo.",
        ".oooo..oooo.",
    ]

    // MARK: Neck and feet

    static let gaiter = [
        "............",
        "............",
        "..oooooooo..",
        ".oxxxxxxxxo.",
        ".oddddddddo.",
        ".oxxxxxxxxo.",
        ".oxlxlxlxxo.",
        ".oxxxxxxxxo.",
        ".oddddddddo.",
        "..oooooooo..",
        "............",
        "............",
    ]

    static let socks = [
        "............",
        "...oooo.....",
        "...owwo.....",
        "...oxxo.....",
        "...owwo.....",
        "...owwo.....",
        "...owwo.....",
        "...owwwooo..",
        "...owwwwwwo.",
        "...owwwwwwo.",
        "....oooooo..",
        "............",
    ]

    static let woolSocks = [
        "............",
        "...oooo.....",
        "...oddo.....",
        "...oxxo.....",
        "...olxo.....",
        "...oxlo.....",
        "...olxo.....",
        "...oxlxooo..",
        "...olxlxlxo.",
        "...oxlxlxlo.",
        "....oooooo..",
        "............",
    ]

    // MARK: Extras

    static let sunglasses = [
        "............",
        "............",
        "............",
        "o..........o",
        "oo........oo",
        ".oooooooooo.",
        ".okwko.okwko",
        ".okkko.okkko",
        "..ooo...ooo.",
        "............",
        "............",
        "............",
    ]

    static let sunscreen = [
        "....oooo....",
        "....okko....",
        "...oooooo...",
        "...owwwwo...",
        "...oyyyyo...",
        "...oyoyyo...",
        "...oyyyyo...",
        "...oyyoyo...",
        "...oyyyyo...",
        "...owwwwo...",
        "...oooooo...",
        "............",
    ]

    static let reflective = [
        "...oo..oo...",
        "..ogo..ogo..",
        "..ogoooogo..",
        "..ogwwwwgo..",
        "..ogkkkkgo..",
        "..ogwwwwgo..",
        "..oggggggo..",
        "..owwwwwwo..",
        "..oggggggo..",
        "..oooooooo..",
        "............",
        "............",
    ]

    static let water = [
        "....oooo....",
        "....okko....",
        "...oooooo...",
        "..owwwwwwo..",
        "..obbbbbbo..",
        "..obwbbbbo..",
        "..obwbbbbo..",
        "..obbbbbbo..",
        "..obbbbbbo..",
        "..obbbbbbo..",
        "...oooooo...",
        "............",
    ]

    static let treadmill = [
        "............",
        "........oo..",
        "........ko..",
        ".......ok...",
        "......ok....",
        "......k.....",
        ".....ok.....",
        "....ok......",
        "oooooooooooo",
        "okkkkkkkkkko",
        ".o........o.",
        "............",
    ]


    // MARK: Walks, hikes and rides (requirements 11.7)

    static let sunHat = [
        "............",
        "............",
        "....oooo....",
        "...oxxxxo...",
        "...oxlxxo...",
        "...oddddo...",
        ".oxxxxxxxxo.",
        "oxxxxxxxxxxo",
        ".oooooooooo.",
        "............",
        "............",
        "............",
    ]

    static let helmet = [
        "............",
        "...oooooo...",
        "..oxwxxwxo..",
        ".oxxxxxxxxxo",
        ".oxwxxwxxwxo",
        "oxxxxxxxxxxo",
        "oddddddddddo",
        ".oo......oo.",
        "..k......k..",
        "...k....k...",
        "....kkkk....",
        "............",
    ]

    static let trailShoes = [
        "............",
        "............",
        "............",
        "............",
        "............",
        "............",
        "..ooooo.....",
        ".oxxxxxoo...",
        ".oxlxlxxxoo.",
        "oxxxxxxxxxxo",
        "okkkkkkkkkko",
        ".k.k.k.k.k..",
    ]

    static let hikingBoots = [
        "............",
        "............",
        "..ooooo.....",
        "..oxdxo.....",
        "..oxwxo.....",
        "..oxdxo.....",
        ".oxxwxxoo...",
        ".oxxxxxxxo..",
        "oxxxxxxxxxxo",
        "oxxxxxxxxxxo",
        "okkkkkkkkkko",
        ".k.k.k.k.k..",
    ]

    static let pack = [
        "............",
        "...oooooo...",
        "..oxxxxxxo..",
        "..oddddddo..",
        "..oxxxxxxob.",
        "..oxlxxxxobb",
        "..oxxxxxxobb",
        "..oxxxxxxobb",
        "..oddddddobb",
        "..oxxxxxxo..",
        "...oooooo...",
        "............",
    ]

    static let spareLayer = [
        "............",
        "............",
        "............",
        "..oooooooo..",
        ".oxxxlxxxxo.",
        ".oxxxlxxxxo.",
        ".oddddddddo.",
        ".oxxxxxxxxo.",
        ".oxxxxxxxxo.",
        ".oddddddddo.",
        "..oooooooo..",
        "............",
    ]

    static let shoeCovers = [
        "............",
        "............",
        "............",
        "............",
        "............",
        "...oooo.....",
        "..okkkko....",
        "..okkkkkoo..",
        ".okkkwkkkko.",
        "okkkkkkkkkko",
        "oddddddddddo",
        ".oooooooooo.",
    ]

    static let helmetCap = [
        "............",
        "............",
        "............",
        "............",
        "....oooo....",
        "...oxxxxo...",
        "..oxlxxlxo..",
        "..oxxxxxxo..",
        "..okkkkkkoo.",
        "............",
        "............",
        "............",
    ]

    static func template(for item: OutfitLineItem) -> [String] {
        switch item {
        case .head(let head):
            switch head {
            case .none: return []
            case .visor: return visor
            case .cap: return cap
            case .headband: return headband
            case .beanie: return beanie
            case .sunHat: return sunHat
            case .helmet: return helmet
            }
        case .top(let top):
            switch top {
            case .singlet: return singlet
            case .shortSleeve: return shortSleeve
            case .longSleeve: return longSleeve
            case .longSleeveBase: return longSleeveBase
            }
        case .jacket(let jacket):
            switch jacket {
            case .none: return []
            case .vest: return vest
            case .light: return lightJacket
            case .rain: return rainJacket
            case .insulated: return insulated
            }
        case .hands(let hands):
            switch hands {
            case .none: return []
            case .lightGloves: return lightGloves
            case .mittens: return mittens
            }
        case .bottoms(let bottoms):
            switch bottoms {
            case .shorts: return shorts
            case .capris: return capris
            case .tights: return tights
            case .pants: return pants
            case .tightsWindPants: return windPants
            }
        case .neck(let neck):
            return neck == .gaiter ? gaiter : []
        case .socks(let socks):
            return socks == .wool ? woolSocks : self.socks
        case .extra(let extra):
            switch extra {
            case .sunglasses: return sunglasses
            case .sunscreen: return sunscreen
            case .reflective: return reflective
            case .water: return water
            case .treadmill: return treadmill
            case .rainJacketOptional: return rainJacket
            case .trailShoes: return trailShoes
            case .hikingBoots: return hikingBoots
            case .pack: return pack
            case .spareLayer: return spareLayer
            case .shoeCovers: return shoeCovers
            case .helmetCap: return helmetCap
            }
        }
    }

    /// The icon for an item, in the color the user picked for its slot.
    static func icon(for item: OutfitLineItem, look: RunnerLook) -> PixelCanvas {
        let color: PixelColor
        switch item {
        case .head, .neck: color = PixelColor(look.hatColor)
        case .top: color = PixelColor(look.topColor)
        case .jacket: color = PixelColor(look.jacketColor)
        case .hands: color = PixelColor(look.glovesColor)
        case .bottoms: color = PixelColor(look.bottomsColor)
        case .socks: color = PixelColor(look.shoesColor)
        case .extra(.rainJacketOptional), .extra(.spareLayer): color = PixelColor(look.jacketColor)
        case .extra(.pack): color = Palette.khaki
        case .extra(.trailShoes), .extra(.hikingBoots): color = PixelColor(0x9C6C3C)
        case .extra(.helmetCap): color = PixelColor(look.hatColor)
        case .extra: color = Palette.grey
        }
        // Black clothes get a lighter outline so they still read on the dark panel.
        let outline = Int(color.r) + Int(color.g) + Int(color.b) > 120 ? Palette.black : Palette.grey
        let colors: [Character: PixelColor] = [
            "x": color, "d": color.darker(0.75), "l": color.isLightish ? color.darker(0.6) : color.lighter(0.45),
            "o": outline, "w": Palette.white, "s": Palette.skin, "k": Palette.black, "y": Palette.yellow,
            "g": PixelColor(0xB8F818), "b": Palette.rain,
        ]
        var canvas = PixelCanvas(width: size, height: size)
        canvas.draw(PixelSprite(template(for: item), colors: colors), x: 0, y: 0)
        return canvas
    }

    /// Every icon template, for checking sizes in tests.
    static var allTemplates: [[String]] {
        [visor, cap, headband, beanie, singlet, shortSleeve, longSleeve, longSleeveBase, vest, lightJacket,
         rainJacket, insulated, lightGloves, mittens, shorts, capris, tights, pants, windPants, gaiter, socks,
         woolSocks, sunglasses, sunscreen, reflective, water, treadmill, sunHat, helmet, trailShoes, hikingBoots,
         pack, spareLayer, shoeCovers, helmetCap]
    }
}
