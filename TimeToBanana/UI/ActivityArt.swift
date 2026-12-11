//
//  ActivityArt.swift
//  TimeToBanana
//
//  Small icons for run, walk, hike and bike (requirements 11.1), 13 x 10,
//  for journal rows, filter chips and the records panel. Indoor workouts get
//  a little roof over the icon.
//

import SwiftUI

enum ActivityArt {
    static let run = [
        ".......oo....",
        ".......oo....",
        ".....oooo....",
        "....o.ooo.o..",
        "...o..oo.o...",
        "......oo.....",
        ".....o..o....",
        "....o....oo..",
        "...o.........",
        "..o..........",
    ]

    static let walk = [
        "......oo.....",
        "......oo.....",
        ".....oooo....",
        "....o.oo.o...",
        "....o.oo.o...",
        "......oo.....",
        "......oo.....",
        ".....o..o....",
        ".....o..o....",
        "....o....o...",
    ]

    static let hike = [
        "......oo.....",
        "......oo.....",
        "....pooo.....",
        "...ppoo.o....",
        "...ppoo..o...",
        ".....oo...l..",
        "....o..o..l..",
        "....o..o..l..",
        "...o....o.l..",
        "...o....o.l..",
    ]

    static let bike = [
        ".......oo....",
        ".......oo....",
        ".....ooo.....",
        "....o.oo.o...",
        ".....o..oo...",
        "...fffffff...",
        ".www.f...www.",
        "w...wf..w...w",
        "w...w.f.w...w",
        ".www.....www.",
    ]

    static func rows(_ activity: Activity) -> [String] {
        switch activity {
        case .run: run
        case .walk: walk
        case .hike: hike
        case .bike: bike
        }
    }

    /// The icon, white on clear, with a two-pixel roof on top when indoors.
    static func canvas(_ activity: Activity, indoors: Bool = false, color: PixelColor = Palette.white) -> PixelCanvas {
        var rows = rows(activity)
        if indoors {
            rows = ["......r......", "....rr.rr....", "..rr.....rr.."] + rows
        }
        return PixelSprite(rows, colors: ["o": color, "p": Palette.khaki, "l": Palette.lightGrey,
                                          "f": Palette.red, "w": Palette.lightGrey, "r": Palette.banana]).canvas()
    }
}
