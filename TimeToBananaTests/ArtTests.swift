//
//  ArtTests.swift
//  TimeToBananaTests
//
//  Every template is a tidy rectangle, and every picture draws without
//  trouble in every combination the app can ask for.
//

import Testing
@testable import TimeToBanana

@MainActor
struct ArtTests {
    private func isRectangle(_ rows: [String]) -> Bool {
        Set(rows.map(\.count)).count <= 1
    }

    @Test func templatesAreRectangles() {
        for rows in RunnerArt.allTemplates where !rows.isEmpty {
            #expect(isRectangle(rows) && rows[0].count == RunnerArt.width, "\(rows.first ?? "")")
        }
        for rows in DogArt.allTemplates { #expect(isRectangle(rows) && rows[0].count == DogArt.width) }
        for rows in ClothingIcons.allTemplates {
            #expect(rows.count == ClothingIcons.size && rows.allSatisfy { $0.count == ClothingIcons.size })
        }
        for rows in MiscArt.allTemplates { #expect(isRectangle(rows)) }
        #expect(isRectangle(LogoArt.banana))
    }

    @Test func everyOutfitDrawsForEveryRunner() {
        for look in RunnerLook.presets {
            for top in TopItem.allCases {
                for jacket in JacketItem.allCases {
                    for bottoms in BottomsItem.allCases {
                        let outfit = Outfit(head: .beanie, top: top, jacket: jacket, hands: .mittens, bottoms: bottoms,
                                            neck: .gaiter, socks: .wool, extras: [.sunglasses, .reflective])
                        for pose in RunnerPose.allCases {
                            let canvas = RunnerArt.canvas(look: look, outfit: outfit, pose: pose, frame: 1,
                                                          mood: .hot, bib: true)
                            #expect(canvas.width == RunnerArt.canvasWidth && canvas.height == RunnerArt.canvasHeight)
                        }
                    }
                }
            }
        }
        for style in HairStyle.allCases {
            for head in HeadItem.allCases {
                var look = RunnerLook()
                look.hairStyle = style
                _ = RunnerArt.canvas(look: look, outfit: Outfit(head: head))
            }
        }
    }

    @Test func clothesTakeTheUsersColors() {
        var look = RunnerLook()
        look.topColor = .green
        let canvas = RunnerArt.canvas(look: look, outfit: Outfit(top: .shortSleeve))
        var found = false
        for y in 0..<canvas.height {
            for x in 0..<canvas.width where canvas.pixel(x, y) == PixelColor(ColorChoice.green) { found = true }
        }
        #expect(found)
    }

    @Test func everyDogDrawsWithEveryGear() {
        for dog in DogBreed.allCases {
            for gear in [DogGear.none, .coat, .raincoat] {
                for frame in 0..<2 {
                    let canvas = DogArt.canvas(dog, bandana: .teal, gear: gear, frame: frame)
                    #expect(canvas.width == DogArt.width + 2)
                }
            }
        }
    }

    @Test func everyIconAndSkyDraws() {
        let look = RunnerLook()
        let items: [OutfitLineItem] = HeadItem.allCases.map { .head($0) } + TopItem.allCases.map { .top($0) }
            + JacketItem.allCases.map { .jacket($0) } + HandsItem.allCases.map { .hands($0) }
            + BottomsItem.allCases.map { .bottoms($0) } + NeckItem.allCases.map { .neck($0) }
            + SocksItem.allCases.map { .socks($0) } + ExtraItem.allCases.map { .extra($0) }
        for item in items { _ = ClothingIcons.icon(for: item, look: look) }
        for cover in [SkyLook.Cover.clear, .partly, .cloudy, .fog] {
            for falling in [SkyLook.Falling.none, .rain, .snow] {
                for night in [false, true] {
                    for frame in 0..<12 {
                        let sky = SkyArt.canvas(SkyLook(cover: cover, falling: falling, night: night, windy: true),
                                                width: 80, height: 48, frame: frame)
                        #expect(sky.width == 80)
                    }
                }
            }
        }
        for index in 0..<5 { _ = MiscArt.face(index) }
        _ = MiscArt.thermometer(level: 1.5)
        _ = MiscArt.thermometer(level: -1)
    }
}
