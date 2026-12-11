//
//  TrailArt.swift
//  TimeToBanana
//
//  A hike's scenery (requirements 11.5): a more dramatic version of the
//  terrain the map shows. A far mountain skyline behind everything; tall pines
//  in the woods, boulders and meadow flowers out in the open, a lake near
//  water; and a dirt trail underfoot. Placed by world position like
//  SceneryArt, so the same spot always looks the same.
//

enum TrailArt {
    static let boulder = [
        "..ssss..",
        ".sSsssk.",
        "sSsssssk",
        "ssssskkk",
    ]

    private static let colors: [Character: PixelColor] = [
        "s": PixelColor(0x8C8C94), "S": PixelColor(0xBCBCC4), "k": PixelColor(0x5C5C68),
    ]

    private static let mountain = PixelColor(0x5C6C9C)
    private static let mountainShade = PixelColor(0x4C5888)
    private static let snow = PixelColor(0xF0F4FC)

    /// The far skyline's height at a world column: overlapping peaks, some with snow.
    static func skyline(at world: Int) -> (height: Int, snowLine: Int?) {
        var best = 0
        var snowLine: Int?
        let spacing = 37
        let base = Int((Double(world) / Double(spacing)).rounded(.down))
        for p in (base - 1)...(base + 1) {
            let peakX = p * spacing + SceneryArt.hash(p, 21) % 20
            let peak = 12 + SceneryArt.hash(p, 22) % 16
            let h = peak - abs(world - peakX) * 4 / 5
            if h > best {
                best = h
                // Tall peaks keep snow on top.
                snowLine = peak >= 20 ? peak - 4 : nil
            }
        }
        return (max(0, best), snowLine)
    }

    /// The mountains for one column, behind everything else.
    static func drawMountains(into canvas: inout PixelCanvas, x: Int, world: Int, ground: Int) {
        let (height, snowLine) = skyline(at: world)
        guard height > 0 else { return }
        let shaded = SceneryArt.hash(world / 3, 23) < 300
        canvas.fill(x: x, y: ground, width: 1, height: height, shaded ? mountainShade : mountain)
        if let snowLine, height > snowLine {
            canvas.fill(x: x, y: ground + snowLine, width: 1, height: height - snowLine, snow)
        }
    }

    /// Draws the trail scenery band for one column, `ground` pixels up.
    static func draw(_ terrain: Terrain, into canvas: inout PixelCanvas, x: Int, world: Int, ground: Int) {
        switch terrain {
        case .water:
            // A lake below the mountains, with glints that drift and a far shore.
            canvas.fill(x: x, y: ground + 1, width: 1, height: 6, PixelColor(0x3C78C8))
            canvas.set(x, ground + 7, PixelColor(0x2C6C3C))
            if SceneryArt.hash(world, 24) < 140 {
                canvas.set(x, ground + 2 + SceneryArt.hash(world, 25) % 4, PixelColor(0xA8D0F8))
            }
        case .open:
            // Meadow: grass with flowers, and now and then a boulder.
            canvas.fill(x: x, y: ground + 1, width: 1, height: 3, PixelColor(0x6CB84C))
            let flower = SceneryArt.hash(world, 26)
            if flower < 160 {
                let petals = [PixelColor(0xF8D878), Palette.white, PixelColor(0xF878A8)][flower % 3]
                canvas.set(x, ground + 1 + flower % 3, petals)
            }
            if world % 19 == 0 && SceneryArt.hash(world, 27) < 550 {
                canvas.draw(PixelSprite(boulder, colors: colors), x: x, y: ground)
            }
        default:
            // Woods: tall pines, close together.
            if world % 6 == 0 && SceneryArt.hash(world, 28) < 750 {
                drawPine(into: &canvas, x: x, ground: ground, height: 13 + SceneryArt.hash(world, 29) % 8,
                         dark: SceneryArt.hash(world, 30) < 400)
            }
        }
    }

    /// A tall pine, `height` pixels, 7 wide at the bottom of its branches.
    static func drawPine(into canvas: inout PixelCanvas, x: Int, ground: Int, height: Int, dark: Bool) {
        let needles = dark ? PixelColor(0x1C5C2C) : PixelColor(0x2C7C3C)
        let light = dark ? PixelColor(0x2C7C3C) : PixelColor(0x48A048)
        canvas.fill(x: x + 3, y: ground, width: 1, height: 3, PixelColor(0x5C3C1C))
        for row in 0..<(height - 2) {
            // Tiers: wider at the bottom of each, narrowing to the top.
            let fromTop = height - 3 - row
            let tier = fromTop % 4
            let half = min(3, fromTop / 4 + tier / 2)
            let y = ground + 2 + row
            canvas.fill(x: x + 3 - half, y: y, width: half * 2 + 1, height: 1, needles)
            if half > 0 { canvas.set(x + 3 - half + 1, y, light) }
        }
    }

    /// The trail: packed dirt with a few stones.
    static let groundColors = (top: PixelColor(0xB89058), fill: PixelColor(0x7C5C34))
}
