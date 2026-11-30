//
//  LogoArt.swift
//  TimeToBanana
//
//  The TTB banana: a ripe 8-bit banana curved like a smile, stem up on the left,
//  with TTB across it in black pixel capitals ringed in white. The app icon
//  (AppStore/icon/make_icon.swift) draws the same rows; keep the two in step.
//
//  Template letters:
//    o outline   y banana   g shading   w highlight   b stem and tip
//    k the letters   W the white ring around them
//

enum LogoArt {
    static let banana = [
        "...........................oo.",
        "bb........................obo.",
        ".bb......................obbo.",
        "..ooo...................oyybo.",
        "..obwoo...............oowyyyo.",
        "..ogywwooo.........ooowwyyyyo.",
        "..ogyWWWWWWWWWWWWWWWWWWyyyyo..",
        "..oyyWkkkkkWkkkkkWkkkkWWyyyo..",
        "...oyWWWkWWWWWkWWWkWWWkWyyyo..",
        "...ogyyWkWyyyWkWyWkWWWkWygo...",
        "....ogyWkWyyyWkWyWkkkkWWggo...",
        "....oggWkWyyyWkWyWkWWWkWgo....",
        ".....ogWkWyyyWkWyWkWWWkWo.....",
        "......oWkWyyyWkWyWkkkkWW......",
        ".......WWWgggWWWgWWWWWW.......",
        ".........ooooooooooo..........",
    ]

    static var colors: [Character: PixelColor] {
        [
            "o": Palette.black, "y": Palette.banana, "g": Palette.gold, "w": PixelColor(0xFCFCA0),
            "b": Palette.brown, "k": Palette.black, "W": Palette.white,
        ]
    }

    /// The logo as a picture, 30 x 16.
    static func canvas() -> PixelCanvas {
        PixelSprite(banana, colors: colors).canvas()
    }

    /// Just the banana, without the letters, for small places like race cards.
    static func plainBanana() -> PixelCanvas {
        var colors = colors
        colors["k"] = Palette.banana
        colors["W"] = Palette.banana
        return PixelSprite(banana, colors: colors).canvas()
    }
}
