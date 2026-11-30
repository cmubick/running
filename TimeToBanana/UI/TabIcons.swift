//
//  TabIcons.swift
//  TimeToBanana
//
//  The tab bar's icons: a T-shirt for WEAR, a stopwatch for PACE and a notebook
//  for JOURNAL. 12 x 12, banana yellow when selected.
//
//  Template letters: x ink   w white   d shading
//

enum TabIcons {
    static let shirt = [
        "..xx....xx..",
        ".xxxx..xxxx.",
        "xxxxxxxxxxxx",
        "xxxxxxxxxxxx",
        "xxdxxxxxxdxx",
        "..xxxxxxxx..",
        "..xxxxxxxx..",
        "..xxxxxxxx..",
        "..xxxxxxxx..",
        "..xxxxxxxx..",
        "..xxxxxxxx..",
        "..dddddddd..",
    ]

    static let stopwatch = [
        "....xxxx....",
        ".....xx..x..",
        "...xxxxxx.x.",
        "..xwwwwwwx..",
        ".xwwwwxwwwx.",
        ".xwwwwxwwwx.",
        ".xwwwwxwwwx.",
        ".xwwwwwxwwx.",
        ".xwwwwwwxwx.",
        "..xwwwwwwx..",
        "...xxxxxx...",
        "............",
    ]

    static let notebook = [
        ".xxxxxxxxxx.",
        "dxwwwwwwwwx.",
        ".xwxxxxxxwx.",
        "dxwwwwwwwwx.",
        ".xwxxxxxwwx.",
        "dxwwwwwwwwx.",
        ".xwxxxxxxwx.",
        "dxwwwwwwwwx.",
        ".xwxxxxwwwx.",
        "dxwwwwwwwwx.",
        ".xxxxxxxxxx.",
        "............",
    ]

    static func template(for tab: AppTab) -> [String] {
        switch tab {
        case .wear: shirt
        case .pace: stopwatch
        case .journal: notebook
        }
    }

    static func icon(for tab: AppTab, selected: Bool) -> PixelCanvas {
        let ink = selected ? Palette.banana : Palette.lightGrey
        let colors: [Character: PixelColor] = [
            "x": ink, "d": ink.darker(), "w": selected ? Palette.white : Palette.grey,
        ]
        return PixelSprite(template(for: tab), colors: colors).canvas()
    }
}
