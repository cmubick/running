//
//  DogArt.swift
//  TimeToBanana
//
//  The ten running buddies, side on, trotting to the right. Angie is drawn as
//  in Skate. Each wears a bandana in the user's color, a little coat when it's
//  cold and a yellow raincoat in the rain.
//
//  Template letters:
//    n fur   m second fur   q light fur   o nose   e eye   w eye shine
//    r tongue   t bandana
//
//  The last `legRows` rows are legs; the second trotting frame moves them.
//

enum DogArt {
    struct Breed {
        let rows: [String]
        let legRows: Int
        /// The rows and columns a coat covers (counting from the top left).
        let coatRows: ClosedRange<Int>
        let coatColumns: ClosedRange<Int>
        let fur: (UInt32, UInt32, UInt32)
    }

    static let width = 18

    static func breed(_ dog: DogBreed) -> Breed {
        switch dog {
        case .angie:
            // A black and grey aussiedoodle with curly fur: Angie from Skate.
            return Breed(rows: [
                "..................",
                "..................",
                "..........nnmnnn..",
                ".........mnnnnwnn.",
                "m........mnnnnnnnn",
                "nm.......mnnnnnrr.",
                ".nm......ttttttt..",
                "..nnmnnnnnttttnn..",
                "..nmnnnmnnnnnmnn..",
                "..nnnnmnnnnmnnnn..",
                "...nnmnnnmnnnnn...",
                "...nn.nn...nn.nn..",
                "...mm.mm...mm.mm..",
            ], legRows: 2, coatRows: 7...10, coatColumns: 2...9, fur: (0x1C1C1C, 0x8C8C8C, 0xFCFCFC))
        case .corgi:
            // Orange and white, big ears, very short legs.
            return Breed(rows: [
                "..................",
                "............n..n..",
                "...........nnnnn..",
                "...........nnenno.",
                "n..........qnnqqqo",
                "nn.........qqqqrr.",
                ".nnnnnnnnnttttt...",
                "nnnnnnnnnnnttnn...",
                "nnnnnnnnnnqqqqn...",
                ".qnnnnnnnnqqqq....",
                "..qqq.....qqq.....",
                "..qq.......qq.....",
                "..................",
            ], legRows: 2, coatRows: 6...9, coatColumns: 0...9, fur: (0xE07020, 0xA04810, 0xFCFCFC))
        case .dachshund:
            // Long and low, with floppy ears.
            return Breed(rows: [
                "..................",
                "..................",
                "..............nn..",
                ".............nnnnn",
                "............nnnenn",
                "...........mnnnnno",
                ".........tttmnnnno",
                "nnnnnnnnnttttnnrr.",
                ".nnnnnnnnnnnnnn...",
                "..nnnnnnnnnnnnn...",
                "...mnnmmmmnnnm....",
                "...nn......nn.....",
                "..................",
            ], legRows: 1, coatRows: 7...10, coatColumns: 0...9, fur: (0x7C3C00, 0x4C2400, 0xC88848))
        case .golden:
            // A golden retriever, feathery tail up.
            return Breed(rows: [
                "..................",
                "...........nnnn...",
                "..........nnnnnn..",
                ".........mnnnennn.",
                ".........mnnnnnnno",
                "m........mmnnnnrr.",
                "nm.......ttttttt..",
                ".nnnnnnnnnttttnn..",
                ".nnnnnnnnnnnnnnn..",
                "..nnnnnnnnnnnnnn..",
                "..mnnmmmmmmnnnm...",
                "...nn.nn...nn.nn..",
                "...nn.nn...nn.nn..",
            ], legRows: 2, coatRows: 7...10, coatColumns: 1...9, fur: (0xE8A848, 0xC07C28, 0xF8D8A0))
        case .lab:
            // A black lab, shiny coat.
            return Breed(rows: [
                "..................",
                "...........nnnn...",
                "..........nnnnnn..",
                ".........mnnnwnnn.",
                ".........mnnnnnnno",
                ".........mnnnnnrr.",
                "n........ttttttt..",
                ".nnnnnnnnnttttnn..",
                ".nnnnnnnnnnnnnnn..",
                "..nnnnnnnnnnnnnn..",
                "..nnnnnnnnnnnnnn..",
                "...nn.nn...nn.nn..",
                "...nn.nn...nn.nn..",
            ], legRows: 2, coatRows: 7...10, coatColumns: 1...9, fur: (0x202020, 0x3C3C3C, 0x606060))
        case .pug:
            // Fawn with a black face and a curly tail.
            return Breed(rows: [
                "..................",
                "..................",
                "..........n...n...",
                "..........mqqqqm..",
                "..........qeqqeqm.",
                "..........qnnnnnq.",
                ".........qqnonnrq.",
                "..q......qttttttq.",
                "..qqqqqqqqqttttq..",
                "..qqqqqqqqqqqqqq..",
                "...qqqqqqqqqqqq...",
                "...qq.qq...qq.qq..",
                "...nn.nn...nn.nn..",
            ], legRows: 2, coatRows: 8...10, coatColumns: 2...9, fur: (0x1C1C1C, 0x3C3C3C, 0xE8C890))
        case .husky:
            // Grey and white, pointy ears, tail curled up.
            return Breed(rows: [
                "..................",
                "..........n...n...",
                "..........nn.nnn..",
                ".........nnqqqqnn.",
                "nn.......nqeqqeqn.",
                "nqn......nqqqqqqo.",
                ".nnn.....qqqqqqr..",
                "..nnnnnnnnttttttq.",
                "..nnnnnnnnnttttqq.",
                "..nnnnnnnnnqqqqq..",
                "...qqqqqqqqqqqqq..",
                "...qq.qq...qq.qq..",
                "...qq.qq...qq.qq..",
            ], legRows: 2, coatRows: 7...10, coatColumns: 2...9, fur: (0x7C7C8C, 0x4C4C5C, 0xFCFCFC))
        case .collie:
            // A black and white border collie.
            return Breed(rows: [
                "..................",
                "...........n..n...",
                "...........nnnn...",
                "..........nnnennn.",
                "n.........nqnnnnno",
                "nn........qqqqqrr.",
                ".nn.......ttttttt.",
                "..nnnnnnnnnttttqq.",
                "..nnnnnnnnnnqqqq..",
                "..nnnnnnnnnnnqqq..",
                "...qnnnnnnnnnqq...",
                "...qq.qq...qq.qq..",
                "...qq.qq...qq.qq..",
            ], legRows: 2, coatRows: 7...10, coatColumns: 2...9, fur: (0x1C1C1C, 0x3C3C3C, 0xFCFCFC))
        case .greyhound:
            // Long legs, deep chest, built for speed.
            return Breed(rows: [
                "..................",
                "..............nn..",
                ".............nnnnn",
                "............nnenno",
                "............nnnrr.",
                "..n.........nn....",
                ".n..........tt....",
                "n..nnnnnnnnttttn..",
                "...nnnnnnnnnnnnn..",
                "....nnn....nnnnn..",
                "....n.n.....n.n...",
                "....n.n.....n.n...",
                "...nn.nn...nn.nn..",
            ], legRows: 3, coatRows: 7...9, coatColumns: 3...10, fur: (0x9C8CA0, 0x6C5C70, 0xD8CCD8))
        case .mutt:
            // A scruffy mutt of no particular kind, patchy all over.
            return Breed(rows: [
                "..................",
                "..........m....m..",
                "..........mm..mm..",
                "..........mnnnnm..",
                "m.........nnmnenn.",
                "nm........nmnnnnno",
                ".nn.......nnmnnrr.",
                "..nmnnmnnmttttttn.",
                "..nnmmnnmnnttttmn.",
                "..mnnnnmnnnmnnnn..",
                "...nnmnnnmnnnnm...",
                "...nn.nn...nn.nn..",
                "...mm.mm...mm.mm..",
            ], legRows: 2, coatRows: 7...10, coatColumns: 2...9, fur: (0xB08C5C, 0x6C4C2C, 0xE8D8B8))
        }
    }

    /// The dog in one of two trotting frames, wearing its bandana and any gear.
    static func canvas(_ dog: DogBreed, bandana: ColorChoice, gear: DogGear = .none, frame: Int = 0) -> PixelCanvas {
        let breed = breed(dog)
        var rows = breed.rows.map(Array.init)
        if frame % 2 == 1 {
            // Mid-stride: back legs reach forward, front legs reach back.
            for index in (rows.count - breed.legRows)..<rows.count {
                let row = rows[index]
                var moved = [Character](repeating: ".", count: row.count)
                for (x, pixel) in row.enumerated() where pixel != "." {
                    let to = x < width / 2 ? x + 1 : x - 1
                    if to >= 0, to < row.count { moved[to] = pixel }
                }
                rows[index] = moved
            }
        }
        // Gear: recolor the fur under the coat, with a lighter collar row.
        if gear != .none {
            for y in breed.coatRows where y < rows.count {
                for x in breed.coatColumns where x < rows[y].count && "nmq".contains(rows[y][x]) {
                    rows[y][x] = y == breed.coatRows.lowerBound ? "j" : "g"
                }
            }
        }
        let coat: PixelColor = gear == .raincoat ? Palette.yellow : PixelColor(bandana).darker(0.8)
        let colors: [Character: PixelColor] = [
            "n": PixelColor(breed.fur.0), "m": PixelColor(breed.fur.1), "q": PixelColor(breed.fur.2),
            "o": Palette.black, "e": Palette.black, "w": Palette.white, "r": PixelColor(0xF878A0),
            "t": PixelColor(bandana), "g": coat, "j": coat.lighter(0.3),
        ]
        return RunnerArt.outlined(PixelSprite(rows.map { String($0) }, colors: colors).canvas())
    }

    /// Every template, for checking widths in tests.
    static var allTemplates: [[String]] { DogBreed.allCases.map { breed($0).rows } }
}
