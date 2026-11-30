//
//  SceneryArt.swift
//  TimeToBanana
//
//  Background scenery for the replay's side-scroller, by the kind of place the
//  run went through: trees and a fence in a park, a river and railing by the
//  water, tall buildings in the city, houses in a suburb, fields and a farm fence
//  out in the open. Objects are placed by world position so they scroll past
//  steadily, and the same spot always looks the same.
//

enum SceneryArt {
    static let tree = [
        "..ggg..",
        ".ggGgg.",
        "ggGgggg",
        "gggggGg",
        ".gGggg.",
        "...t...",
        "...t...",
    ]

    static let pine = [
        "...g...",
        "..ggg..",
        ".gGggg.",
        "..ggg..",
        ".ggGgg.",
        "ggggggg",
        "...t...",
    ]

    static let house = [
        "....rrrr....",
        "..rrrrrrrr..",
        "rrrrrrrrrrrr",
        ".wwwwwwwwww.",
        ".wkkwwwwkkw.",
        ".wkkwwddwkkw",
        ".wwwwwddwww.",
        ".wwwwwddwww.",
    ]

    static let barn = [
        "....RRRR....",
        "..RRRRRRRR..",
        "RRRRRRRRRRRR",
        "RRRwwwwwwRRR",
        "RRRwRwwRwRRR",
        "RRRwwRRwwRRR",
        "RRRwRwwRwRRR",
        "RRRwwwwwwRRR",
    ]

    static let bench = [
        "bbbbbb",
        "......",
        "bbbbbb",
        "k....k",
    ]

    static let hay = [
        ".yyy.",
        "yYyyy",
        "yyyYy",
        ".yyy.",
    ]

    private static var colors: [Character: PixelColor] {
        [
            "g": PixelColor(0x2C8C3C), "G": PixelColor(0x58B848), "t": PixelColor(0x6C4424),
            "r": PixelColor(0xB83C28), "w": PixelColor(0xF0E8D8), "k": PixelColor(0x3C78C8), "d": PixelColor(0x7C4C2C),
            "R": PixelColor(0xA82818), "b": PixelColor(0x8C5C34), "y": PixelColor(0xE8C060), "Y": PixelColor(0xC89C40),
        ]
    }

    /// A steady pseudo-random number for a world position, 0..<n.
    static func hash(_ x: Int, _ salt: Int = 0) -> Int {
        var v = UInt64(bitPattern: Int64(x &* 73856093 ^ salt &* 19349663))
        v ^= v >> 13; v = v &* 0x5bd1e995; v ^= v >> 15
        return Int(v % 1000)
    }

    /// Draws the scenery band for one column, `ground` pixels up, at world column `world`.
    /// Objects are drawn whole when their left edge comes up, so call for every column.
    static func draw(_ terrain: Terrain, into canvas: inout PixelCanvas, x: Int, world: Int, ground: Int) {
        let palette = colors
        switch terrain {
        case .park:
            if world % 9 == 0 && hash(world) < 600 {
                let sprite = hash(world, 1) < 500 ? tree : pine
                canvas.draw(PixelSprite(sprite, colors: palette), x: x, y: ground)
            }
            if world % 31 == 0 && hash(world, 2) < 400 {
                canvas.draw(PixelSprite(bench, colors: palette), x: x, y: ground)
            }
            // A low fence along the path.
            if world % 4 == 0 { canvas.fill(x: x, y: ground, width: 1, height: 3, PixelColor(0x8C5C34)) }
            canvas.set(x, ground + 2, PixelColor(0xA87C4C))
        case .open:
            // Field rows to the horizon, a farm fence, now and then a barn or a hay bale.
            for row in 0..<6 {
                canvas.set(x, ground + 1 + row * 2, (row + world / 6) % 2 == 0 ? PixelColor(0x7CB84C) : PixelColor(0x5C9C3C))
            }
            if world % 6 == 0 { canvas.fill(x: x, y: ground, width: 1, height: 4, PixelColor(0x6C4424)) }
            canvas.set(x, ground + 3, PixelColor(0x8C5C34))
            if world % 47 == 0 && hash(world) < 500 {
                canvas.draw(PixelSprite(barn, colors: palette), x: x, y: ground + 4)
            } else if world % 13 == 0 && hash(world, 3) < 450 {
                canvas.draw(PixelSprite(hay, colors: palette), x: x, y: ground)
            }
        case .city:
            // Towers shoulder to shoulder, windows lit at random.
            if world % 11 == 0 {
                let tall = 22 + hash(world) % 16
                let shade = [PixelColor(0x5C6478), PixelColor(0x707890), PixelColor(0x4C5468)][hash(world, 4) % 3]
                canvas.fill(x: x, y: ground, width: 10, height: tall, shade)
                for wy in stride(from: ground + 2, to: ground + tall - 1, by: 3) {
                    for wx in stride(from: x + 1, to: x + 9, by: 2) {
                        let lit = hash(wx * 31 + wy, 5) < 450
                        canvas.set(wx, wy, lit ? PixelColor(0xF8D878) : PixelColor(0x2C3040))
                    }
                }
            }
        case .downtown:
            // A main street: two- to four-story shops with awnings, a tree now and then.
            if world % 13 == 0 && hash(world, 11) < 800 {
                let stories = 2 + hash(world) % 3
                let tall = stories * 4 + 1
                let shade = [PixelColor(0xB8745C), PixelColor(0xC8A878), PixelColor(0x9C8CA0), PixelColor(0xD8C8A8)][hash(world, 9) % 4]
                canvas.fill(x: x, y: ground, width: 12, height: tall, shade)
                canvas.fill(x: x, y: ground + tall - 1, width: 12, height: 1, shade.darker(0.7))
                // Shop window and awning on the ground floor, windows above.
                canvas.fill(x: x + 2, y: ground + 1, width: 8, height: 2, PixelColor(0x3C78C8))
                let awning = [PixelColor(0x2C8C3C), PixelColor(0xB83C28), PixelColor(0x3C78C8)][hash(world, 10) % 3]
                canvas.fill(x: x + 1, y: ground + 3, width: 10, height: 1, awning)
                for story in 1..<stories {
                    for wx in stride(from: x + 2, to: x + 10, by: 3) {
                        canvas.fill(x: wx, y: ground + story * 4 + 1, width: 2, height: 2, PixelColor(0xF0E8D8))
                    }
                }
            } else if world % 13 == 0 {
                canvas.draw(PixelSprite(tree, colors: palette), x: x, y: ground)
            }
        case .suburb:
            if world % 17 == 0 && hash(world) < 750 {
                canvas.draw(PixelSprite(house, colors: palette), x: x, y: ground)
            } else if world % 7 == 0 && hash(world, 6) < 500 {
                canvas.draw(PixelSprite(tree, colors: palette), x: x, y: ground)
            }
            // A white picket fence.
            if world % 3 == 0 { canvas.fill(x: x, y: ground, width: 1, height: 3, Palette.white) }
            canvas.set(x, ground + 1, Palette.white)
        case .water:
            // The river beyond a railing, with glints that drift.
            canvas.fill(x: x, y: ground + 3, width: 1, height: 7, PixelColor(0x3C78C8))
            if hash(world, 7) < 120 { canvas.set(x, ground + 4 + hash(world, 8) % 5, PixelColor(0xA8D0F8)) }
            canvas.set(x, ground + 2, PixelColor(0x9C9C9C))
            if world % 5 == 0 { canvas.fill(x: x, y: ground, width: 1, height: 3, PixelColor(0x9C9C9C)) }
        }
    }

    /// The ground's color by terrain: sidewalk in town, a dirt path elsewhere, boards by the water.
    static func groundColors(_ terrain: Terrain) -> (top: PixelColor, fill: PixelColor) {
        switch terrain {
        case .city, .downtown: (PixelColor(0xBCBCBC), PixelColor(0x8C8C8C))
        case .suburb: (PixelColor(0xD8D0C0), PixelColor(0xA89C8C))
        case .water: (PixelColor(0xA87C4C), PixelColor(0x7C5C34))
        case .park, .open: (Palette.green, PixelColor(0xA88858))
        }
    }
}
