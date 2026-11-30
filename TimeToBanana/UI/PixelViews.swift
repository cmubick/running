//
//  PixelViews.swift
//  TimeToBanana
//
//  SwiftUI pieces that show pixel art: a canvas as an image, pixel text, and
//  the chunky buttons and panels every screen is built from.
//

import SwiftUI
import UIKit

extension PixelCanvas {
    /// The canvas blown up by a whole number, so it stays sharp wherever it's drawn
    /// (inside Text, SwiftUI can't be asked to skip smoothing).
    func scaled(by factor: Int) -> PixelCanvas {
        guard factor > 1 else { return self }
        var out = PixelCanvas(width: width * factor, height: height * factor)
        for y in 0..<height {
            for x in 0..<width {
                guard let color = pixel(x, y) else { continue }
                out.fill(x: x * factor, y: y * factor, width: factor, height: factor, color)
            }
        }
        return out
    }

    /// A UIImage `devicePixels` screen pixels per canvas pixel, at the screen's own resolution.
    func uiImage(devicePixels: Int, screenScale: Int) -> UIImage {
        let factor = max(1, devicePixels)
        guard let image = scaled(by: factor).cgImage() else { return UIImage() }
        return UIImage(cgImage: image, scale: CGFloat(screenScale), orientation: .up)
    }
}

/// Points per pixel for art and text. Bigger text sizes step everything up one.
struct PixelScale {
    /// Text draws a little smaller than its nominal scale: at scale 2 the font's
    /// pixels are 1.67 points, which reads well without crowding a small phone.
    static let textFactor = 5.0 / 6.0

    /// Larger accessibility text sizes step text up by a fifth, not a whole size,
    /// so layouts still fit.
    static func adjusted(_ base: Double, for size: DynamicTypeSize) -> Double {
        size >= .xxLarge ? base * 1.2 : base
    }

    /// Whole screen pixels per font pixel for a scale in points, so text stays sharp
    /// at in-between sizes. Never under one point, so the smallest text stays legible.
    static func devicePixels(_ points: Double, screenScale: Int) -> Int {
        max(screenScale, Int((points * Double(screenScale)).rounded()))
    }
}

/// A pixel picture shown `scale` points per pixel, with no smoothing.
struct PixelImage: View {
    let canvas: PixelCanvas
    var scale: Int = 3
    var label: String?

    var body: some View {
        Group {
            if let image = canvas.cgImage() {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.none)
                    .frame(width: CGFloat(canvas.width * scale), height: CGFloat(canvas.height * scale))
            } else {
                Color.clear.frame(width: CGFloat(canvas.width * scale), height: CGFloat(canvas.height * scale))
            }
        }
        .accessibilityHidden(label == nil)
        .accessibilityLabel(label ?? "")
    }
}

/// Text in the pixel font, wrapping like normal text. `scale` is points per font
/// pixel and can be fractional (1.5): it's rounded to whole screen pixels. Characters the font doesn't
/// have (emoji, other scripts) are drawn in the system font at a matching size.
struct PixelText: View {
    let text: String
    var scale: Double = 2
    var color: PixelColor = Palette.white
    var shadow: PixelColor? = Palette.black
    /// False for labels that must keep their size, like the tab bar's.
    var growsWithTextSize = true

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.displayScale) private var displayScale

    init(_ text: String, scale: Double = 2, color: PixelColor = Palette.white, shadow: PixelColor? = Palette.black,
         growsWithTextSize: Bool = true) {
        self.growsWithTextSize = growsWithTextSize
        self.text = text
        self.scale = scale
        self.color = color
        self.shadow = shadow
    }

    var body: some View {
        let screenScale = max(1, Int(displayScale.rounded()))
        let nominal = scale * PixelScale.textFactor
        let device = PixelScale.devicePixels(growsWithTextSize ? PixelScale.adjusted(nominal, for: typeSize) : nominal,
                                             screenScale: screenScale)
        return PixelText.compose(text, devicePixels: device, color: color, shadow: shadow, screenScale: screenScale)
            .lineSpacing(CGFloat(device) / CGFloat(screenScale))
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
    }

    private static var cache: [String: UIImage] = [:]

    private static func image(_ word: String, devicePixels: Int, color: PixelColor, shadow: PixelColor?,
                              screenScale: Int) -> UIImage {
        let shadowKey = shadow.map { "\($0.r),\($0.g),\($0.b)" } ?? "-"
        let key = "\(word)|\(devicePixels)|\(screenScale)|\(color.r),\(color.g),\(color.b),\(color.a)|\(shadowKey)"
        if let cached = cache[key] { return cached }
        let image = PixelFont.canvas(word, color: color, shadow: shadow).uiImage(devicePixels: devicePixels, screenScale: screenScale)
        if cache.count > 600 { cache.removeAll() }
        cache[key] = image
        return image
    }

    /// Splits text into runs the pixel font can draw (as images) and runs it can't
    /// (as system text), with a break allowed after every space.
    static func compose(_ text: String, devicePixels: Int, color: PixelColor, shadow: PixelColor?,
                        screenScale: Int) -> Text {
        let points = CGFloat(devicePixels) / CGFloat(screenScale)
        var result = Text(verbatim: "")
        // The image's bottom is the descender plus the shadow row, below the baseline.
        let drop = CGFloat(PixelFont.descent + 1) * points
        let systemSize = CGFloat(PixelFont.capHeight) * points / 0.7
        var run = ""
        var inFont = true

        func flush() {
            guard !run.isEmpty else { return }
            if inFont {
                let image = image(run, devicePixels: devicePixels, color: color, shadow: shadow, screenScale: screenScale)
                result = result + Text(Image(uiImage: image)).baselineOffset(-drop)
            } else {
                result = result + Text(verbatim: run)
                    .font(.system(size: systemSize, weight: .bold, design: .monospaced))
                    .foregroundColor(color.color)
            }
            run = ""
        }

        for character in text {
            if character == "\n" {
                flush()
                result = result + Text(verbatim: "\n")
                continue
            }
            let drawable = PixelFont.has(character)
            if drawable != inFont {
                flush()
                inFont = drawable
            }
            run.append(character)
            if character == " " {
                flush()
                // A zero-width space: somewhere a line can break between two pictures.
                result = result + Text(verbatim: "\u{200B}").font(.system(size: 1))
            }
        }
        flush()
        return result
    }
}

/// A chunky pixel button: a raised block with a dark edge that presses down when tapped.
struct PixelButtonStyle: ButtonStyle {
    var fill: PixelColor = Palette.blue
    var edge: PixelColor = Palette.navyEdge
    var horizontalPadding: CGFloat = 12

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return configuration.label
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, 8)
            .background(fill.color)
            .overlay(Rectangle().stroke(Palette.black.color, lineWidth: 3))
            .background(edge.color.offset(y: pressed ? 0 : 4))
            .offset(y: pressed ? 4 : 0)
            .padding(.bottom, 4)
    }
}

/// A dark panel with a light pixel border, for grouping things on a screen.
struct PixelPanel<Content: View>: View {
    var fill: PixelColor = Palette.panel
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill.color)
            .overlay(Rectangle().stroke(Palette.panelLight.color, lineWidth: 3))
            .overlay(Rectangle().inset(by: 3).stroke(Palette.black.color, lineWidth: 2))
    }
}

extension Palette {
    /// The shadow under a blue button.
    static let navyEdge = PixelColor(0x24308C)
}
