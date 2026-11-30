//
//  MiscArt.swift
//  TimeToBanana
//
//  Small pictures used around the app: the weather-line icons, the pixel
//  thermometer, the five "how it felt" faces and the trophy.
//
//  Template letters: o outline   x main   d shade   w white   r red   y yellow
//    b blue   k black   g grey
//

enum MiscArt {
    // MARK: Weather line icons, 8 x 8

    static let temperature = [
        "...oo...",
        "..owwo..",
        "..owwo..",
        "..orwo..",
        "..orro..",
        ".orrrro.",
        ".orrrro.",
        "..oooo..",
    ]

    static let feelsLike = [
        "..oooo..",
        ".oyyyyo.",
        "oykyykyo",
        "oyyyyyyo",
        "oykyykyo",
        "oyykkyyo",
        ".oyyyyo.",
        "..oooo..",
    ]

    static let wind = [
        "........",
        "wwwwww..",
        "......w.",
        "wwwwww..",
        "........",
        "wwww....",
        "....w...",
        "wwww....",
    ]

    static let rainDrop = [
        "...b....",
        "...b....",
        "..bbb...",
        ".bbwbb..",
        ".bwbbb..",
        ".bbbbb..",
        "..bbb...",
        "........",
    ]

    static let dark = [
        "..yyy...",
        ".yyy....",
        "yyy...w.",
        "yyy.....",
        "yyy.....",
        ".yyy..w.",
        "..yyy...",
        "........",
    ]

    static let sunny = [
        "y..y..y.",
        ".y.y.y..",
        "..yyy...",
        "yyyyyyy.",
        "..yyy...",
        ".y.y.y..",
        "y..y..y.",
        "........",
    ]

    static let pin = [
        "..oooo..",
        ".orrrro.",
        "orrwwrro",
        "orrwwrro",
        ".orrrro.",
        "..orro..",
        "...oo...",
        "........",
    ]

    static let clock = [
        "..oooo..",
        ".owwkwo.",
        "owwwkwwo",
        "owwwkwwo",
        "owwwwkwo",
        "owwwwwwo",
        ".owwwwo.",
        "..oooo..",
    ]

    static let colors: [Character: PixelColor] = [
        "o": Palette.black, "x": Palette.white, "w": Palette.white, "r": Palette.red, "y": Palette.yellow,
        "b": Palette.rain, "k": Palette.black, "g": Palette.grey, "d": Palette.lightGrey,
    ]

    static func icon(_ rows: [String]) -> PixelCanvas {
        PixelSprite(rows, colors: colors).canvas()
    }

    // MARK: Thermometer

    /// A tall thermometer, 9 wide and 28 high, filled to `level` (0 to 1).
    static func thermometer(level: Double, color: PixelColor = Palette.red) -> PixelCanvas {
        let height = 28
        var canvas = PixelCanvas(width: 9, height: height)
        let outline = Palette.black
        // The bulb.
        let bulb = [
            "..ooooo..",
            ".orrrrro.",
            "orrrrrrro",
            "orrwrrrro",
            "orrrrrrro",
            ".orrrrro.",
            "..ooooo..",
        ]
        canvas.draw(PixelSprite(bulb, colors: ["o": outline, "r": color, "w": Palette.white]), x: 0, y: 0)
        // The tube.
        let tubeBottom = 6, tubeTop = height - 1
        for y in tubeBottom..<tubeTop {
            canvas.set(2, y, outline)
            canvas.set(6, y, outline)
            for x in 3...5 { canvas.set(x, y, Palette.white) }
        }
        for x in 3...5 { canvas.set(x, tubeTop, outline) }
        let fillTop = tubeBottom + Int((Double(tubeTop - tubeBottom - 1) * max(0, min(1, level))).rounded())
        for y in tubeBottom...fillTop {
            for x in 3...5 { canvas.set(x, y, color) }
        }
        // Tick marks.
        for y in stride(from: tubeBottom + 3, to: tubeTop, by: 4) { canvas.set(7, y, Palette.lightGrey) }
        return canvas
    }

    // MARK: How it felt, 10 x 10, worst to best

    static let faceRows: [[String]] = [
        // Awful
        [
            "..oooooo..",
            ".oxxxxxxo.",
            "oxkxxxxkxo",
            "oxxkxxkxxo",
            "oxxxxxxxxo",
            "oxxxkkxxxo",
            "oxxkxxkxxo",
            "oxkxxxxkxo",
            ".oxxxxxxo.",
            "..oooooo..",
        ],
        // Rough
        [
            "..oooooo..",
            ".oxxxxxxo.",
            "oxxxxxxxxo",
            "oxxkxxkxxo",
            "oxxxxxxxxo",
            "oxxxxxxxxo",
            "oxxkkkkxxo",
            "oxkxxxxkxo",
            ".oxxxxxxo.",
            "..oooooo..",
        ],
        // OK
        [
            "..oooooo..",
            ".oxxxxxxo.",
            "oxxxxxxxxo",
            "oxxkxxkxxo",
            "oxxxxxxxxo",
            "oxxxxxxxxo",
            "oxxkkkkxxo",
            "oxxxxxxxxo",
            ".oxxxxxxo.",
            "..oooooo..",
        ],
        // Good
        [
            "..oooooo..",
            ".oxxxxxxo.",
            "oxxxxxxxxo",
            "oxxkxxkxxo",
            "oxxxxxxxxo",
            "oxkxxxxkxo",
            "oxxkkkkxxo",
            "oxxxxxxxxo",
            ".oxxxxxxo.",
            "..oooooo..",
        ],
        // Great
        [
            "..oooooo..",
            ".oxxxxxxo.",
            "oxkxxxxkxo",
            "oxkxxxxkxo",
            "oxxxxxxxxo",
            "okkkkkkkko",
            "oxkwwwwkxo",
            "oxxkkkkxxo",
            ".oxxxxxxo.",
            "..oooooo..",
        ],
    ]

    static let faceColors: [PixelColor] = [
        PixelColor(0xD82800), PixelColor(0xF87800), Palette.yellow, PixelColor(0x88D838), Palette.green,
    ]

    static func face(_ index: Int, dimmed: Bool = false) -> PixelCanvas {
        let fill = dimmed ? Palette.grey : faceColors[max(0, min(4, index))]
        return PixelSprite(faceRows[max(0, min(4, index))],
                           colors: ["o": Palette.black, "x": fill, "k": Palette.black, "w": Palette.white]).canvas()
    }

    static let faceNames = ["AWFUL", "ROUGH", "OK", "GOOD", "GREAT"]

    // MARK: Heart, 8 x 7, for Apple Health

    static let heart = [
        ".rr..rr.",
        "rwrrrrrr",
        "rwrrrrrr",
        "rrrrrrrr",
        ".rrrrrr.",
        "..rrrr..",
        "...rr...",
    ]

    static func heartCanvas() -> PixelCanvas {
        PixelSprite(heart, colors: ["r": PixelColor(0xF83858), "w": Palette.white]).canvas()
    }

    // MARK: PR medal, 10 x 13

    static let medal = [
        "rr....bb..",
        ".rr..bb...",
        "..rrbb....",
        "...rb.....",
        "..oooooo..",
        ".oyyyyyyo.",
        "oyywyyyyyo",
        "oywyyyyyyo",
        "oyyyykyyyo",
        "oyyyyyyddo",
        ".oyyyyddo.",
        "..oooooo..",
        "..........",
    ]

    static func medalCanvas() -> PixelCanvas {
        PixelSprite(medal, colors: ["o": Palette.black, "y": Palette.yellow, "w": Palette.white, "d": Palette.gold,
                                    "k": Palette.gold, "r": Palette.red, "b": Palette.blue]).canvas()
    }

    // MARK: Trophy, 12 x 12

    static let trophy = [
        "..oooooooo..",
        "ooyyyyyyyyoo",
        "oyoywyyyyoyo",
        "oyoywyyyyoyo",
        ".ooyyyyyyoo.",
        "...oyyyyo...",
        "....oyyo....",
        ".....yy.....",
        "....oyyo....",
        "...oddddo...",
        "..oddddddo..",
        "..oooooooo..",
    ]

    static func trophyCanvas() -> PixelCanvas {
        PixelSprite(trophy, colors: ["o": Palette.black, "y": Palette.yellow, "w": Palette.white,
                                     "d": Palette.brown]).canvas()
    }

    /// Every fixed template, for checking widths in tests.
    static var allTemplates: [[String]] {
        [temperature, feelsLike, wind, rainDrop, dark, sunny, pin, clock, trophy, heart, medal] + faceRows
    }
}
