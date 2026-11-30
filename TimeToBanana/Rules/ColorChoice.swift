//
//  ColorChoice.swift
//  TimeToBanana
//
//  The colors you can pick for clothes and bandanas. The same list as Skate's
//  outfits, so the two apps look like they belong together.
//

import Foundation

nonisolated enum ColorChoice: String, CaseIterable, Codable, Sendable {
    case black, white, grey, red, orange, yellow, green, teal, blue, navy, purple, pink, khaki, brown

    var name: String { rawValue.uppercased() }

    var hex: UInt32 {
        switch self {
        case .black: 0x1C1C1C
        case .white: 0xF0F0F0
        case .grey: 0x8C8C8C
        case .red: 0xD82800
        case .orange: 0xF87800
        case .yellow: 0xF8B800
        case .green: 0x00A844
        case .teal: 0x00A8A8
        case .blue: 0x0058F8
        case .navy: 0x24308C
        case .purple: 0x8C38C8
        case .pink: 0xF878B8
        case .khaki: 0xC8A870
        case .brown: 0x7C3C00
        }
    }

    /// Light colors get dark trim and prints, dark ones light.
    var isLight: Bool {
        let r = (hex >> 16) & 0xFF, g = (hex >> 8) & 0xFF, b = hex & 0xFF
        return (r * 30 + g * 59 + b * 11) / 100 > 140
    }

    /// The next choice in a list, wrapping around. `step` is +1 or -1.
    static func cycle<T: Equatable>(_ value: T, in all: [T], step: Int) -> T {
        guard let index = all.firstIndex(of: value) else { return all.first ?? value }
        return all[(index + step + all.count) % all.count]
    }
}
