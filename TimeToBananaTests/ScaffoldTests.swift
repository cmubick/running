//
//  ScaffoldTests.swift
//  TimeToBananaTests
//
//  Settings, units and the pixel font.
//

import Foundation
import Testing
@testable import TimeToBanana

struct SettingsTests {
    @Test func soundIsOffByDefault() {
        #expect(AppSettings().soundOn == false)
    }

    @Test func roundTripsThroughUserDefaults() throws {
        let defaults = try #require(UserDefaults(suiteName: "settings-test-\(UUID())"))
        var settings = AppSettings()
        settings.soundOn = true
        settings.runsWarmth = .hot
        settings.customFatigue = 1.09
        settings.save(to: defaults)
        #expect(AppSettings.load(from: defaults) == settings)
    }

    @Test func oldSavesMissingFieldsStillLoad() throws {
        let json = #"{"soundOn": true}"#.data(using: .utf8)!
        let settings = try JSONDecoder().decode(AppSettings.self, from: json)
        #expect(settings.soundOn)
        #expect(settings.idealTemperature == 50)
        #expect(settings.defaultHat == .cap)
    }

    @Test func regionDefaults() {
        #expect(TemperatureUnit.regionDefault(Locale(identifier: "en_US")) == .fahrenheit)
        #expect(TemperatureUnit.regionDefault(Locale(identifier: "fr_FR")) == .celsius)
        #expect(DistanceUnit.regionDefault(Locale(identifier: "en_GB")) == .miles)
        #expect(DistanceUnit.regionDefault(Locale(identifier: "de_DE")) == .kilometers)
    }

    @Test func temperatureConversions() {
        #expect(TemperatureUnit.celsius.display(fahrenheit: 50) == 10)
        #expect(TemperatureUnit.fahrenheit.display(fahrenheit: 49.6) == 50)
        #expect(Units.fahrenheit(fromCelsius: 100) == 212)
    }
}

@MainActor
struct PixelFontTests {
    @Test func everyGlyphIsAFullCellOfEvenRows() {
        for character in PixelFont.allCharacters {
            let rows = PixelFont.glyph(character)!
            #expect(rows.count == PixelFont.cellHeight, "\(character)")
            #expect(Set(rows.map(\.count)).count == 1, "\(character) has uneven rows")
        }
    }

    @Test func hasTheCharactersPeopleType() {
        let needed = "ABCabcxyz0189:.,/°%+-?!'\"&#@()éñüçÅ"
        for character in needed { #expect(PixelFont.has(character), "\(character)") }
        #expect(!PixelFont.has("🍌"))
        // Curly quotes draw as straight ones.
        #expect(PixelFont.glyph("\u{2019}") == PixelFont.glyph("'"))
    }

    @Test func accentsSitAboveCapitalsAndInsideLowerCase() {
        let capital = PixelFont.glyph("É")!
        #expect(capital[0].contains("#") || capital[1].contains("#"))
        let small = PixelFont.glyph("é")!
        #expect(!small[0].contains("#") && !small[1].contains("#"))
        #expect(small[2].contains("#") || small[3].contains("#"))
    }

    @Test func descendersHangBelowTheLine() {
        let g = PixelFont.glyph("g")!
        #expect(g[PixelFont.cellHeight - 1].contains("#"))
        let a = PixelFont.glyph("a")!
        #expect(!a[PixelFont.cellHeight - 1].contains("#"))
    }

    @Test func textCanvasHasRoomForTheShadow() {
        let canvas = PixelFont.canvas("Hi", color: Palette.white)
        #expect(canvas.height == PixelFont.cellHeight + 1)
        #expect(canvas.width == PixelFont.width(of: "Hi"))
    }
}

@MainActor
struct PixelCanvasTests {
    @Test func scalingKeepsColors() {
        var canvas = PixelCanvas(width: 2, height: 1)
        canvas.set(1, 0, Palette.red)
        let big = canvas.scaled(by: 3)
        #expect(big.width == 6 && big.height == 3)
        #expect(big.pixel(4, 2) == Palette.red)
        #expect(big.pixel(1, 1) == nil)
    }

    @Test func mirroring() {
        var canvas = PixelCanvas(width: 3, height: 2)
        canvas.set(0, 1, Palette.blue)
        let flipped = canvas.mirrored()
        #expect(flipped.pixel(2, 1) == Palette.blue)
        #expect(flipped.pixel(0, 1) == nil)
    }
}
