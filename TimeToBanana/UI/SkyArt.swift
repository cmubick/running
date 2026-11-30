//
//  SkyArt.swift
//  TimeToBanana
//
//  The pixel sky behind the runner on the Wear screen: sun or moon and stars,
//  clouds, rain, snow, fog and wind lines, over a strip of path. Drawn to any
//  size, with a frame number so rain, snow and wind can move.
//

import Foundation

/// What the sky looks like, boiled down from the forecast.
nonisolated struct SkyLook: Equatable, Sendable {
    enum Cover: Sendable { case clear, partly, cloudy, fog }
    enum Falling: Sendable { case none, rain, snow }

    var cover: Cover = .clear
    var falling: Falling = .none
    var night = false
    var windy = false
}

enum SkyArt {
    static let sun = [
        "...y..y...",
        "y..yyyy..y",
        "..yYYYYy..",
        ".yYYYYYYy.",
        "yyYYYYYYyy",
        "yyYYYYYYyy",
        ".yYYYYYYy.",
        "..yYYYYy..",
        "y..yyyy..y",
        "...y..y...",
    ]

    static let moon = [
        "..mmmm..",
        ".mmmm...",
        "mmmm....",
        "mmmd....",
        "mmmd....",
        "mmmm....",
        ".mmmmm..",
        "..mmmm..",
    ]

    static let cloud = [
        ".......wwww.......",
        ".....wwwwwwww.....",
        "...wwwwwwwwwwww...",
        "..wwwwwwwwwwwwwww.",
        ".wwwwwwwwwwwwwwwww",
        "wwwwwwwwwwwwwwwwww",
        "ssssssssssssssssss",
    ]

    static let smallCloud = [
        "....wwww....",
        "..wwwwwwww..",
        ".wwwwwwwwww.",
        "wwwwwwwwwwww",
        "ssssssssssss",
    ]

    /// The whole scene, `width` x `height` pixels. The path takes the bottom rows.
    static func canvas(_ look: SkyLook, width: Int, height: Int, frame: Int = 0) -> PixelCanvas {
        var canvas = PixelCanvas(width: width, height: height)
        let gloomy = look.cover == .cloudy || look.cover == .fog || look.falling != .none
        // Three bands of sky, lighter toward the horizon.
        let bands: [PixelColor]
        if look.night {
            bands = [PixelColor(0x0C1030), Palette.night, Palette.nightHill]
        } else if gloomy {
            bands = [PixelColor(0x6C7488), PixelColor(0x7C8498), PixelColor(0x9098AC)]
        } else {
            bands = [PixelColor(0x4C6CEC), Palette.sky, PixelColor(0x8CA8FC)]
        }
        let ground = 8
        let skyHeight = height - ground
        for y in ground..<height {
            let band = min(bands.count - 1, (height - 1 - y) * bands.count / max(1, skyHeight))
            canvas.fill(x: 0, y: y, width: width, height: 1, bands[band])
        }

        // Stars, the same every time.
        if look.night && !gloomy {
            var random = SeededGenerator(seed: 7)
            for _ in 0..<(width * height / 90) {
                let x = Int.random(in: 0..<width, using: &random)
                let y = Int.random(in: (ground + skyHeight / 3)..<height, using: &random)
                let twinkle = (x + y + frame) % 9 == 0
                canvas.set(x, y, twinkle ? Palette.white : Palette.star)
            }
        }
        // Sun or moon, top right, unless the clouds hide it.
        if look.cover != .cloudy && look.cover != .fog && look.falling == .none {
            if look.night {
                canvas.draw(PixelSprite(moon, colors: ["m": PixelColor(0xF8E8B0), "d": PixelColor(0xD8C890)]),
                            x: width - 16, y: height - 13)
            } else {
                canvas.draw(PixelSprite(sun, colors: ["y": Palette.yellow, "Y": PixelColor(0xF8D878)]),
                            x: width - 16, y: height - 14)
            }
        }
        // Clouds.
        let white = look.night ? PixelColor(0x5C6488) : (gloomy ? Palette.rainCloud : Palette.cloud)
        let shade = white.darker(0.82)
        let colors: [Character: PixelColor] = ["w": white, "s": shade]
        let drift = (frame / 4) % width
        switch look.cover {
        case .clear:
            break
        case .partly:
            canvas.draw(PixelSprite(cloud, colors: colors), x: (6 + drift) % (width + 18) - 18, y: height - 16)
            canvas.draw(PixelSprite(smallCloud, colors: colors), x: width / 2 - 4, y: height - 26)
        case .cloudy, .fog:
            for (index, x) in stride(from: -6, to: width, by: 14).enumerated() {
                canvas.draw(PixelSprite(cloud, colors: colors), x: x + (index % 2) * 3, y: height - 7 - (index % 2) * 3)
            }
            canvas.fill(x: 0, y: height - 3, width: width, height: 3, white)
        }

        // The path along the bottom: grass, then the trail.
        let grass = look.night ? PixelColor(0x0C3C18) : Palette.darkGreen
        let trail = look.night ? PixelColor(0x4C4034) : PixelColor(0xA88858)
        canvas.fill(x: 0, y: 0, width: width, height: ground, trail)
        canvas.fill(x: 0, y: ground - 2, width: width, height: 2, grass)
        for x in stride(from: 3, to: width, by: 7) { canvas.set(x, ground - 3, grass) }
        if look.falling == .snow {
            canvas.fill(x: 0, y: ground - 3, width: width, height: 3, Palette.white)
        }

        // Rain and snow, moving down a little each frame.
        switch look.falling {
        case .none:
            break
        case .rain:
            for column in stride(from: 1, to: width, by: 5) {
                for row in stride(from: ground, to: height - 6, by: 9) {
                    let y = row + (height - (frame * 2 + column * 3) % 9) % 9
                    canvas.set(column, y, Palette.rain)
                    canvas.set(column, y + 1, Palette.rain)
                    canvas.set(column - 1, y - 1, Palette.rain.darker(0.8))
                }
            }
        case .snow:
            for column in stride(from: 2, to: width, by: 6) {
                for row in stride(from: ground, to: height - 4, by: 8) {
                    let y = row + (frame + column) % 8
                    let x = column + ((y / 3 + frame / 2) % 2)
                    canvas.set(x, y, Palette.white)
                }
            }
        }
        // Fog: soft bands across the middle.
        if look.cover == .fog {
            for y in stride(from: ground + 2, to: height - 6, by: 4) {
                for x in 0..<width where (x + y / 4 + frame / 3) % 2 == 0 {
                    canvas.set(x, y, Palette.fog)
                }
            }
        }
        // Wind: streaks that blow across.
        if look.windy {
            let streak = look.night ? PixelColor(0x8C94C8) : PixelColor(0xE0E8FC)
            for (index, y) in [height - 20, height - 30, ground + 10].enumerated() where y > ground {
                let start = (frame * 3 + index * 23) % (width + 20) - 10
                for x in start..<(start + 9) { canvas.set(x, y, streak) }
                canvas.set(start + 9, y + 1, streak)
            }
        }
        return canvas
    }
}
