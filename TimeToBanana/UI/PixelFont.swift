//
//  PixelFont.swift
//  TimeToBanana
//
//  The app's pixel font. Skate's 5x7 capitals and digits, plus lower case,
//  the punctuation people type, and accented Latin letters for place and race
//  names. Anything else (emoji, other scripts) is drawn in the system font by
//  PixelText instead of as a "?".
//
//  Every glyph sits in a cell 11 pixels high, top row first:
//    rows 0-1   room for accents over capitals
//    rows 2-8   the letter itself (capitals and ascenders fill all 7)
//    rows 9-10  descenders (g, j, p, q, y, the cedilla)
//

import CoreGraphics
import Foundation

enum PixelFont {
    static let accentRows = 2
    static let capHeight = 7
    static let descent = 2
    /// Rows in one line of text, before the drop shadow.
    static let cellHeight = accentRows + capHeight + descent
    /// Space between letters.
    static let gap = 1

    /// Capitals, digits and punctuation: 7 rows, from Skate.
    private static let main: [Character: [String]] = [
        "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
        "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
        "C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
        "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
        "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
        "F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
        "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"],
        "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
        "I": ["###", ".#.", ".#.", ".#.", ".#.", ".#.", "###"],
        "J": ["..###", "...#.", "...#.", "...#.", "...#.", "#..#.", ".##.."],
        "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
        "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
        "M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
        "N": ["#...#", "#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#"],
        "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
        "P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
        "Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
        "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
        "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
        "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
        "U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
        "V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
        "W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "#.#.#", ".#.#."],
        "X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
        "Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
        "Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
        "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
        "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
        "2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
        "3": ["#####", "...#.", "..#..", "...#.", "....#", "#...#", ".###."],
        "4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
        "5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
        "6": ["..##.", ".#...", "#....", "####.", "#...#", "#...#", ".###."],
        "7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
        "8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
        "9": [".###.", "#...#", "#...#", ".####", "....#", "...#.", ".##.."],
        "+": [".....", "..#..", "..#..", "#####", "..#..", "..#..", "....."],
        "-": ["...", "...", "...", "###", "...", "...", "..."],
        "▲": [".......", ".......", "...#...", "..###..", ".#####.", "#######", "......."],
        "▶": ["#....", "##...", "###..", "####.", "###..", "##...", "#...."],
        "!": ["#", "#", "#", "#", "#", ".", "#"],
        "'": ["#", "#", ".", ".", ".", ".", "."],
        ",": ["..", "..", "..", "..", "..", ".#", "#."],
        "$": ["..#..", ".####", "#.#..", ".###.", "..#.#", "####.", "..#.."],
        ":": [".", ".", "#", ".", ".", "#", "."],
        ".": [".", ".", ".", ".", ".", ".", "#"],
        "/": ["....#", "....#", "...#.", "..#..", ".#...", "#....", "#...."],
        "?": [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."],
        "<": ["...#", "..#.", ".#..", "#...", ".#..", "..#.", "...#"],
        ">": ["#...", ".#..", "..#.", "...#", "..#.", ".#..", "#..."],
        "\"": ["#.#", "#.#", "...", "...", "...", "...", "..."],
        "°": [".#.", "#.#", ".#.", "...", "...", "...", "..."],
        "%": ["##...", "##..#", "...#.", "..#..", ".#...", "#..##", "...##"],
        "&": [".##..", "#..#.", "#.#..", ".#...", "#.#.#", "#..#.", ".##.#"],
        "#": [".#.#.", ".#.#.", "#####", ".#.#.", "#####", ".#.#.", ".#.#."],
        "@": [".###.", "#...#", "#.###", "#.#.#", "#.###", "#....", ".###."],
        "(": ["..#", ".#.", "#..", "#..", "#..", ".#.", "..#"],
        ")": ["#..", ".#.", "..#", "..#", "..#", ".#.", "#.."],
        ";": ["..", "..", ".#", "..", "..", ".#", "#."],
        "=": [".....", ".....", "#####", ".....", "#####", ".....", "....."],
        "*": [".....", "#.#.#", ".###.", "#####", ".###.", "#.#.#", "....."],
        "_": [".....", ".....", ".....", ".....", ".....", ".....", "#####"],
        "×": [".....", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "....."],
        "[": ["##", "#.", "#.", "#.", "#.", "#.", "##"],
        "]": ["##", ".#", ".#", ".#", ".#", ".#", "##"],
        "~": [".....", ".....", ".#...", "#.#.#", "...#.", ".....", "....."],
        "|": ["#", "#", "#", "#", "#", "#", "#"],
        " ": ["...", "...", "...", "...", "...", "...", "..."],

        // Lower case. Rows past the seventh hang below the line.
        "a": [".....", ".....", ".###.", "....#", ".####", "#...#", ".####"],
        "b": ["#....", "#....", "####.", "#...#", "#...#", "#...#", "####."],
        "c": ["....", "....", ".###", "#...", "#...", "#...", ".###"],
        "d": ["....#", "....#", ".####", "#...#", "#...#", "#...#", ".####"],
        "e": [".....", ".....", ".###.", "#...#", "#####", "#....", ".###."],
        "f": ["..##", ".#..", "####", ".#..", ".#..", ".#..", ".#.."],
        "g": [".....", ".....", ".####", "#...#", "#...#", "#...#", ".####", "....#", ".###."],
        "h": ["#....", "#....", "####.", "#...#", "#...#", "#...#", "#...#"],
        "i": [".#.", "...", "##.", ".#.", ".#.", ".#.", "###"],
        "j": ["...#", "....", "..##", "...#", "...#", "...#", "...#", "#..#", ".##."],
        "k": ["#...", "#...", "#..#", "#.#.", "##..", "#.#.", "#..#"],
        "l": ["##.", ".#.", ".#.", ".#.", ".#.", ".#.", "###"],
        "m": [".....", ".....", "##.#.", "#.#.#", "#.#.#", "#.#.#", "#.#.#"],
        "n": [".....", ".....", "####.", "#...#", "#...#", "#...#", "#...#"],
        "o": [".....", ".....", ".###.", "#...#", "#...#", "#...#", ".###."],
        "p": [".....", ".....", "####.", "#...#", "#...#", "#...#", "####.", "#....", "#...."],
        "q": [".....", ".....", ".####", "#...#", "#...#", "#...#", ".####", "....#", "....#"],
        "r": ["....", "....", "#.##", "##..", "#...", "#...", "#..."],
        "s": [".....", ".....", ".####", "#....", ".###.", "....#", "####."],
        "t": [".#..", ".#..", "####", ".#..", ".#..", ".#..", "..##"],
        "u": [".....", ".....", "#...#", "#...#", "#...#", "#...#", ".####"],
        "v": [".....", ".....", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
        "w": [".....", ".....", "#...#", "#...#", "#.#.#", "#.#.#", ".#.#."],
        "x": [".....", ".....", "#...#", ".#.#.", "..#..", ".#.#.", "#...#"],
        "y": [".....", ".....", "#...#", "#...#", "#...#", "#...#", ".####", "....#", ".###."],
        "z": [".....", ".....", "#####", "...#.", "..#..", ".#...", "#####"],
        // i without its dot, for i with an accent.
        "ı": ["...", "...", "##.", ".#.", ".#.", ".#.", "###"],
    ]

    /// Marks that go over a letter, 2 rows high.
    private enum Accent {
        case acute, grave, circumflex, diaeresis, tilde, ring, cedilla

        var rows: [String] {
            switch self {
            case .acute: ["..#", ".#."]
            case .grave: ["#..", ".#."]
            case .circumflex: [".#.", "#.#"]
            case .diaeresis: ["#.#", "..."]
            case .tilde: [".#.#", "#.#."]
            case .ring: ["###", "#.#"]
            case .cedilla: [".#.", "##."]
            }
        }
    }

    /// Accented letters, built from a plain letter and a mark.
    private static let accented: [Character: (Character, Accent)] = {
        var table: [Character: (Character, Accent)] = [:]
        let sets: [(String, Character, Character)] = [
            ("ÀÁÂÄÃÅ", "A", "a"), ("ÈÉÊË", "E", "e"), ("ÌÍÎÏ", "I", "ı"), ("ÒÓÔÖÕ", "O", "o"),
            ("ÙÚÛÜ", "U", "u"), ("Ñ", "N", "n"), ("Ý", "Y", "y"),
        ]
        let marks: [Character: Accent] = [
            "À": .grave, "Á": .acute, "Â": .circumflex, "Ä": .diaeresis, "Ã": .tilde, "Å": .ring,
            "È": .grave, "É": .acute, "Ê": .circumflex, "Ë": .diaeresis,
            "Ì": .grave, "Í": .acute, "Î": .circumflex, "Ï": .diaeresis,
            "Ò": .grave, "Ó": .acute, "Ô": .circumflex, "Ö": .diaeresis, "Õ": .tilde,
            "Ù": .grave, "Ú": .acute, "Û": .circumflex, "Ü": .diaeresis, "Ñ": .tilde, "Ý": .acute,
        ]
        for (letters, upper, lower) in sets {
            for letter in letters {
                guard let mark = marks[letter] else { continue }
                table[letter] = (upper, mark)
                if let small = String(letter).lowercased().first { table[small] = (lower, mark) }
            }
        }
        table["ÿ"] = ("y", .diaeresis)
        table["Ç"] = ("C", .cedilla)
        table["ç"] = ("c", .cedilla)
        return table
    }()

    /// Typographers' quotes and dashes, drawn as their plain versions.
    private static let lookalikes: [Character: Character] = [
        "\u{2018}": "'", "\u{2019}": "'", "\u{201C}": "\"", "\u{201D}": "\"",
        "\u{2013}": "-", "\u{2014}": "-", "\u{00A0}": " ",
    ]

    private static var cache: [Character: [String]] = [:]

    /// The glyph for a character as 11 rows of equal width, or nil if the font doesn't have it.
    static func glyph(_ character: Character) -> [String]? {
        let character = lookalikes[character] ?? character
        if let cached = cache[character] { return cached }
        let built: [String]?
        if let rows = main[character] {
            built = cell(rows, accent: nil, onCapital: false)
        } else if let (base, accent) = accented[character], let rows = main[base] {
            built = cell(rows, accent: accent, onCapital: base.isUppercase)
        } else {
            built = nil
        }
        if let built { cache[character] = built }
        return built
    }

    static func has(_ character: Character) -> Bool { glyph(character) != nil }

    /// Places a 7-row (or 9-row, with a descender) letter in an 11-row cell, with its accent.
    private static func cell(_ rows: [String], accent: Accent?, onCapital: Bool) -> [String] {
        var width = rows.map(\.count).max() ?? 1
        if let accent { width = max(width, accent.rows[0].count) }
        let blank = String(repeating: ".", count: width)
        func padded(_ row: String) -> String { row + String(repeating: ".", count: width - row.count) }
        var out = [blank, blank] + rows.map(padded)
        while out.count < cellHeight { out.append(blank) }
        guard let accent else { return out }
        // Capitals carry the mark in the rows above; lower case in the empty top of the letter.
        let top = accent == .cedilla ? accentRows + capHeight : (onCapital ? 0 : accentRows)
        let offset = (width - accent.rows[0].count) / 2
        for (index, markRow) in accent.rows.enumerated() {
            var row = Array(out[top + index])
            for (column, pixel) in markRow.enumerated() where pixel == "#" { row[offset + column] = "#" }
            out[top + index] = String(row)
        }
        return out
    }

    /// The width of one glyph, or of the "?" drawn for a character the font doesn't have.
    static func advance(_ character: Character) -> Int {
        (glyph(character) ?? glyph("?")!)[0].count
    }

    /// The width of a line of text in pixels.
    static func width(of text: String) -> Int {
        max(1, text.reduce(0) { $0 + advance($1) + gap } - gap)
    }

    /// Draws text with the bottom of its cell at `y` (so the baseline is `descent` above it).
    /// Characters the font doesn't have draw as "?"; PixelText avoids that by sending
    /// them to the system font.
    static func draw(_ text: String, into canvas: inout PixelCanvas, x: Int, y: Int, color: PixelColor) {
        var cursor = x
        for character in text {
            let rows = glyph(character) ?? glyph("?")!
            canvas.draw(PixelSprite(rows.map { $0.replacingOccurrences(of: "#", with: "x") }, colors: ["x": color]),
                        x: cursor, y: y)
            cursor += rows[0].count + gap
        }
    }

    /// One line of text in `color`, with an optional drop shadow straight below each
    /// letter. The canvas is `cellHeight + 1` pixels high either way, so lines match.
    static func canvas(_ text: String, color: PixelColor, shadow: PixelColor? = Palette.black) -> PixelCanvas {
        var canvas = PixelCanvas(width: width(of: text), height: cellHeight + 1)
        if let shadow { draw(text, into: &canvas, x: 0, y: 0, color: shadow) }
        draw(text, into: &canvas, x: 0, y: 1, color: color)
        return canvas
    }

    /// Every character the font draws, for tests.
    static var allCharacters: [Character] { Array(main.keys) + Array(accented.keys) }
}
