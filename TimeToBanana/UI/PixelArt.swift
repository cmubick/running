//
//  PixelArt.swift
//  TimeToBanana
//
//  The palette, and the little bitmaps every picture in the app is drawn into,
//  made in code from strings of pixels (the same approach as Skate). Pictures
//  are shown scaled up by whole numbers with no smoothing, so pixels stay square.
//

import CoreGraphics
import SwiftUI

// MARK: - Colors

nonisolated struct PixelColor: Hashable, Sendable {
    var r: UInt8, g: UInt8, b: UInt8, a: UInt8

    init(_ hex: UInt32, alpha: UInt8 = 255) {
        r = UInt8((hex >> 16) & 0xFF)
        g = UInt8((hex >> 8) & 0xFF)
        b = UInt8(hex & 0xFF)
        a = alpha
    }

    static let clear = PixelColor(0, alpha: 0)

    init(_ choice: ColorChoice) {
        self.init(choice.hex)
    }

    /// The same color in shadow.
    func darker(_ amount: Double = 0.65) -> PixelColor {
        var color = self
        color.r = UInt8(Double(r) * amount)
        color.g = UInt8(Double(g) * amount)
        color.b = UInt8(Double(b) * amount)
        return color
    }

    var color: Color {
        Color(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}

/// One fixed palette for the whole app, NES style: Skate's palette, plus a few
/// colors for skies, bananas and paper.
nonisolated enum Palette {
    static let black = PixelColor(0x101010)
    static let white = PixelColor(0xFCFCFC)
    static let lightGrey = PixelColor(0xBCBCBC)
    static let grey = PixelColor(0x7C7C7C)
    static let darkGrey = PixelColor(0x545454)
    static let asphalt = PixelColor(0x3C3C3C)

    static let sky = PixelColor(0x6888FC)
    static let farCity = PixelColor(0x4C5CB8)
    static let farCityLight = PixelColor(0x8CA4FC)
    static let window = PixelColor(0xF8D878)
    static let brick = PixelColor(0x883C24)
    static let brickDark = PixelColor(0x5C2414)

    static let yellow = PixelColor(0xF8B800)
    static let gold = PixelColor(0xAC7C00)
    static let orange = PixelColor(0xF83800)
    static let red = PixelColor(0xD82800)
    static let blue = PixelColor(0x0058F8)
    static let denim = PixelColor(0x24489C)
    static let green = PixelColor(0x00A844)
    static let darkGreen = PixelColor(0x005800)
    static let brown = PixelColor(0x7C3C00)
    static let hair = PixelColor(0x503000)
    static let skin = PixelColor(0xE4A06C)
    /// A dark brown line around faces, so heads read as heads.
    static let outline = PixelColor(0x6C2C10)
    static let shirt = PixelColor(0x1C1C1C)
    static let khaki = PixelColor(0xC8A870)
    static let khakiDark = PixelColor(0x907444)
    static let steel = PixelColor(0xA4E4FC)

    // Time to Banana's own additions.
    static let night = PixelColor(0x1C2048)
    static let nightHill = PixelColor(0x2C3478)
    static let star = PixelColor(0xF8D878)
    static let cloud = PixelColor(0xE0E8FC)
    static let rainCloud = PixelColor(0x8C94A8)
    static let rain = PixelColor(0x3CBCFC)
    static let fog = PixelColor(0xC4CCD8)
    static let banana = PixelColor(0xF8D800)
    static let paper = PixelColor(0xFCF0D8)
    static let panel = PixelColor(0x24283C)
    static let panelLight = PixelColor(0x383E5C)

    /// A see-through dark for shadows on the ground.
    static let shadow = PixelColor(0x000000, alpha: 90)
}

// MARK: - Canvas

/// A small RGBA bitmap. `y` counts up from the bottom, so art stacks from the ground up.
nonisolated struct PixelCanvas: Sendable {
    let width: Int
    let height: Int
    private var pixels: [UInt8]

    init(width: Int, height: Int, fill: PixelColor = .clear) {
        self.width = max(1, width)
        self.height = max(1, height)
        pixels = [UInt8](repeating: 0, count: self.width * self.height * 4)
        if fill != .clear { self.fill(x: 0, y: 0, width: self.width, height: self.height, fill) }
    }

    mutating func set(_ x: Int, _ y: Int, _ color: PixelColor) {
        guard x >= 0, x < width, y >= 0, y < height, color.a > 0 else { return }
        let index = ((height - 1 - y) * width + x) * 4
        // Premultiplied, as Core Graphics wants it.
        let alpha = Int(color.a)
        pixels[index] = UInt8(Int(color.r) * alpha / 255)
        pixels[index + 1] = UInt8(Int(color.g) * alpha / 255)
        pixels[index + 2] = UInt8(Int(color.b) * alpha / 255)
        pixels[index + 3] = color.a
    }

    mutating func fill(x: Int, y: Int, width w: Int, height h: Int, _ color: PixelColor) {
        for row in y..<(y + max(0, h)) {
            for column in x..<(x + max(0, w)) { set(column, row, color) }
        }
    }

    /// Makes pixels see-through again.
    mutating func erase(x: Int, y: Int, width w: Int, height h: Int) {
        for row in max(0, y)..<min(height, y + max(0, h)) {
            for column in max(0, x)..<min(width, x + max(0, w)) {
                let index = ((height - 1 - row) * width + column) * 4
                pixels[index] = 0; pixels[index + 1] = 0; pixels[index + 2] = 0; pixels[index + 3] = 0
            }
        }
    }

    /// Draws another canvas with its bottom-left corner at (x, y). See-through pixels are skipped.
    mutating func draw(_ other: PixelCanvas, x: Int, y: Int) {
        for row in 0..<other.height {
            for column in 0..<other.width {
                let px = x + column, py = y + row
                guard px >= 0, px < width, py >= 0, py < height else { continue }
                let from = ((other.height - 1 - row) * other.width + column) * 4
                guard other.pixels[from + 3] > 0 else { continue }
                let to = ((height - 1 - py) * width + px) * 4
                for channel in 0..<4 { pixels[to + channel] = other.pixels[from + channel] }
            }
        }
    }

    /// Draws a sprite with its bottom-left corner at (x, y).
    mutating func draw(_ sprite: PixelSprite, x: Int, y: Int, mirrored: Bool = false) {
        for (rowIndex, row) in sprite.rows.enumerated() {
            let py = y + sprite.height - 1 - rowIndex
            for (columnIndex, key) in row.enumerated() {
                guard let color = sprite.colors[key] else { continue }
                let px = mirrored ? x + sprite.width - 1 - columnIndex : x + columnIndex
                set(px, py, color)
            }
        }
    }

    func cgImage() -> CGImage? {
        let data = Data(pixels) as CFData
        guard let provider = CGDataProvider(data: data) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                       bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }

    /// The canvas flipped left to right.
    func mirrored() -> PixelCanvas {
        var out = PixelCanvas(width: width, height: height)
        for row in 0..<height {
            for column in 0..<width {
                let from = (row * width + column) * 4
                let to = (row * width + (width - 1 - column)) * 4
                for channel in 0..<4 { out.pixels[to + channel] = pixels[from + channel] }
            }
        }
        return out
    }

    /// True if the pixel at (x, y) is drawn. For tests.
    func isSet(_ x: Int, _ y: Int) -> Bool {
        guard x >= 0, x < width, y >= 0, y < height else { return false }
        return pixels[((height - 1 - y) * width + x) * 4 + 3] > 0
    }

    /// The color at (x, y), or nil if it's see-through.
    func pixel(_ x: Int, _ y: Int) -> PixelColor? {
        guard x >= 0, x < width, y >= 0, y < height else { return nil }
        let index = ((height - 1 - y) * width + x) * 4
        let alpha = Int(pixels[index + 3])
        guard alpha > 0 else { return nil }
        // Stored premultiplied; undo that.
        func channel(_ value: UInt8) -> UInt32 { UInt32(min(255, Int(value) * 255 / alpha)) }
        return PixelColor(channel(pixels[index]) << 16 | channel(pixels[index + 1]) << 8 | channel(pixels[index + 2]),
                          alpha: UInt8(alpha))
    }
}

/// A sprite drawn as rows of characters, top row first. Each character is looked up
/// in `colors`; anything not in it (like ".") is see-through. Short rows are padded.
nonisolated struct PixelSprite: Sendable {
    let rows: [[Character]]
    let colors: [Character: PixelColor]
    let width: Int
    var height: Int { rows.count }

    init(_ rows: [String], colors: [Character: PixelColor]) {
        width = rows.map(\.count).max() ?? 0
        self.rows = rows.map { Array($0) + Array(repeating: ".", count: (rows.map(\.count).max() ?? 0) - $0.count) }
        self.colors = colors
    }

    func canvas(mirrored: Bool = false) -> PixelCanvas {
        var canvas = PixelCanvas(width: width, height: height)
        canvas.draw(self, x: 0, y: 0, mirrored: mirrored)
        return canvas
    }
}

// MARK: - Randomness

/// The same "random" numbers every launch, so generated art doesn't change.
nonisolated struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
