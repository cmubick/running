//
//  LogoArt.swift
//  TimeToBanana
//
//  The TTB banana: a ripe 8-bit banana curved like a smile, stem up on the left,
//  with TTB above it, sitting in the curve, in black pixel capitals ringed in white. The app icon
//  (AppStore/icon/make_icon.swift) draws the same rows; keep the two in step.
//
//  Template letters:
//    o outline   y banana   g shading   w highlight   b stem and tip
//    k the letters   W the white ring around them
//

enum LogoArt {
    static let banana = [
        ".....WWWWWWWWWWWWWWWWWW.......",
        ".....WkkkkkWkkkkkWkkkkWW......",
        ".....WWWkWWWWWkWWWkWWWkW......",
        ".......WkW...WkW.WkWWWkW......",
        ".......WkW...WkW.WkkkkWW......",
        ".......WkW...WkW.WkWWWkW...oo.",
        "bb.....WkW...WkW.WkWWWkW..obo.",
        ".bb....WkW...WkW.WkkkkWW.obbo.",
        "..ooo..WWW...WWW.WWWWWW.oyybo.",
        "..obwoo...............oowyyyo.",
        "..ogywwooo.........ooowwyyyyo.",
        "..ogyyywwwooooooooowwwyyyyyo..",
        "..oyyyyyyywwwwwwwwwyyyyyyyyo..",
        "...oyyyyyyyyyyyyyyyyyyyyyyyo..",
        "...ogyyyyyyyyyyyyyyyyyyyygo...",
        "....ogyyyyyyyyyyyyyyyyyyggo...",
        "....oggyyyyyyyyyyyyyyygggo....",
        ".....ogggyyyyyyyyyyyygggo.....",
        "......oggyyyyyyyyyyyggoo......",
        ".......oogggggggggggoo........",
        ".........ooooooooooo..........",
    ]

    static var colors: [Character: PixelColor] {
        [
            "o": Palette.black, "y": Palette.banana, "g": Palette.gold, "w": PixelColor(0xFCFCA0),
            "b": Palette.brown, "k": Palette.black, "W": Palette.white,
        ]
    }

    /// Rows above the banana that hold the letters.
    static let letterRows = 5

    /// The logo as a picture, 30 x 21.
    static func canvas() -> PixelCanvas {
        PixelSprite(banana, colors: colors).canvas()
    }

    /// Just the banana, without the letters, for small places like race cards.
    static func plainBanana() -> PixelCanvas {
        var colors = colors
        colors["k"] = nil
        colors["W"] = nil
        return PixelSprite(Array(banana.dropFirst(letterRows)), colors: colors).canvas()
    }
}
