//
//  RunnerSideArt.swift
//  TimeToBanana
//
//  The runner seen side on, running to the right, for the replay. The head and
//  body are small templates; the arms and legs are drawn as thick lines between
//  joints, so a 6-frame running stride is just a table of joint positions. The
//  same body-part letters as RunnerArt, so the outfit and colors match.
//
//  Walkers and hikers (requirements 11.5) use the same figure with their own
//  gait: a heel-first stride, a small arm swing and no bounce. Hikers carry a
//  pack and a pole.
//

/// How the side-on figure moves.
enum SideGait {
    case run, walk, hike
    /// Standing still, for stops.
    case stand
    /// Standing with a pack and pole.
    case standHike
}

enum RunnerSideArt {
    static let width = 18
    static let height = 34
    static let frames = 6

    /// Head and neck, facing right. Rows from the top of the 34-row figure.
    static let head = [
        "..................",
        "..................",
        "......HHHHH.......",
        ".....HHHHHHH......",
        ".....HHHHHHH......",
        ".....rHHHHeH......",
        ".....HHHHHHHH.....",
        ".....HHHHHHH......",
        "......HHHHmH......",
        ".......HHHH.......",
        ".......NNN........",
    ]

    static let torso = [
        "......SSSSS.......",
        "......BBBBBB......",
        "......BBBBBB......",
        "......BBBBBB......",
        "......BBBBBB......",
        "......BBBBB.......",
        "......WWWWW.......",
        "......WWWWW.......",
    ]

    /// Hair on the side of the head, by style.
    static func hair(_ style: HairStyle, frame: Int) -> [(Int, Int)] {
        var pixels: [(Int, Int)] = []
        func row(_ y: Int, _ from: Int, _ to: Int) { for x in from...to { pixels.append((x, y)) } }
        switch style {
        case .buzz:
            row(2, 6, 10); row(3, 5, 8)
        case .short:
            row(2, 6, 10); row(3, 5, 10); row(4, 5, 7); row(5, 5, 5)
        case .curly:
            row(1, 5, 10); row(2, 4, 11); row(3, 4, 10); row(4, 4, 7); row(5, 4, 5); row(6, 4, 5); row(7, 4, 5)
        case .bob:
            row(2, 6, 10); row(3, 5, 10); row(4, 4, 7); row(5, 4, 6); row(6, 4, 6); row(7, 4, 6); row(8, 5, 6)
        case .long:
            row(2, 6, 10); row(3, 5, 10); row(4, 4, 7)
            for y in 5...13 { row(y, 4, 5) }
        case .ponytail:
            row(2, 6, 10); row(3, 5, 10); row(4, 5, 7)
            // The tail streams out behind, bouncing.
            let bounce = frame % 2
            row(4 + bounce, 2, 4); row(5 + bounce, 1, 3); row(6 + bounce, 1, 2)
        case .bun:
            row(0, 5, 7); row(1, 5, 7); row(2, 6, 10); row(3, 5, 10); row(4, 5, 7)
        }
        return pixels
    }

    /// A hat on the side of the head: (x, y, isBrim).
    static func hat(_ item: HeadItem) -> [(Int, Int, Bool)] {
        var pixels: [(Int, Int, Bool)] = []
        func row(_ y: Int, _ from: Int, _ to: Int, brim: Bool = false) { for x in from...to { pixels.append((x, y, brim)) } }
        switch item {
        case .none: break
        case .cap:
            row(1, 6, 10); row(2, 5, 11); row(3, 5, 11); row(3, 12, 14, brim: true)
        case .visor:
            row(3, 5, 11); row(3, 12, 14, brim: true)
        case .headband:
            row(4, 5, 11); row(5, 5, 6)
        case .beanie:
            row(0, 7, 8, brim: true); row(1, 6, 10); row(2, 5, 11); row(3, 5, 11); row(4, 5, 11, brim: true)
        case .sunHat:
            row(1, 6, 10); row(2, 5, 11); row(3, 2, 14, brim: true)
        case .helmet:
            row(0, 6, 10); row(1, 5, 12); row(2, 4, 12); row(3, 4, 6, brim: true)
        }
        return pixels
    }

    /// One stride: knee and ankle for a leg, elbow and hand for an arm, relative
    /// to the hip and shoulder. Frame i of the near leg is frame i+3 of the far one.
    private static let legs: [((Int, Int), (Int, Int))] = [
        ((3, 5), (5, 10)),    // reaching forward
        ((2, 6), (2, 11)),    // landing
        ((0, 6), (-1, 12)),   // under the body
        ((-1, 6), (-4, 11)),  // pushing off
        ((-1, 5), (-5, 8)),   // heel kicks up
        ((2, 4), (0, 7)),     // knee drives through
    ]

    private static let arms: [((Int, Int), (Int, Int))] = [
        ((-2, 3), (-1, 6)),   // back
        ((-1, 4), (1, 6)),
        ((0, 4), (3, 5)),
        ((1, 3), (4, 2)),     // forward
        ((0, 4), (3, 5)),
        ((-1, 4), (1, 6)),
    ]

    /// A walk: a shorter stride with straighter legs, landing heel first.
    private static let walkLegs: [((Int, Int), (Int, Int))] = [
        ((2, 6), (4, 11)),    // heel reaches forward
        ((1, 6), (2, 12)),    // heel down
        ((0, 6), (0, 12)),    // under the body
        ((-1, 6), (-2, 12)),
        ((-1, 6), (-4, 11)),  // up on the toes
        ((1, 5), (0, 11)),    // swinging through
    ]

    /// A small swing, elbows a little bent.
    private static let walkArms: [((Int, Int), (Int, Int))] = [
        ((-1, 4), (-2, 7)),   // back
        ((-1, 4), (-1, 8)),
        ((0, 4), (0, 8)),
        ((0, 4), (2, 7)),     // forward
        ((0, 4), (0, 8)),
        ((-1, 4), (-1, 8)),
    ]

    private static let standLegs: [((Int, Int), (Int, Int))] = Array(repeating: ((0, 6), (0, 12)), count: 6)
    private static let standArms: [((Int, Int), (Int, Int))] = Array(repeating: ((0, 4), (0, 8)), count: 6)

    static func canvas(look: RunnerLook, outfit: Outfit, frame: Int, gait: SideGait = .run) -> PixelCanvas {
        let f = ((frame % frames) + frames) % frames
        let colors = RunnerArt.partColors(look: look, outfit: outfit)
        var figure = PixelCanvas(width: width, height: height)
        let legs: [((Int, Int), (Int, Int))]
        let arms: [((Int, Int), (Int, Int))]
        switch gait {
        case .run: (legs, arms) = (Self.legs, Self.arms)
        case .walk, .hike: (legs, arms) = (walkLegs, walkArms)
        case .stand, .standHike: (legs, arms) = (standLegs, standArms)
        }
        let hiking = gait == .hike || gait == .standHike
        // Bob: up on the push, down on landing. Walkers don't bounce.
        let bob = gait == .run && (f == 2 || f == 5) ? 1 : 0
        /// (x, y) from the top-left.
        func put(_ x: Int, _ y: Int, _ key: Character, shade: Bool = false) {
            guard var color = colors[key] else { return }
            if shade { color = color.darker(0.75) }
            figure.set(x, height - 1 - (y + bob), color)
        }
        func line(_ a: (Int, Int), _ b: (Int, Int), _ key: Character, thick: Bool, shade: Bool) {
            let steps = max(abs(b.0 - a.0), abs(b.1 - a.1), 1)
            for s in 0...steps {
                let x = a.0 + (b.0 - a.0) * s / steps, y = a.1 + (b.1 - a.1) * s / steps
                put(x, y, key, shade: shade)
                if thick { put(x + 1, y, key, shade: shade) }
            }
        }
        let hip = (8, 18), shoulder = (8, 12)
        func leg(_ phase: Int, far: Bool) {
            let (knee, ankle) = legs[phase % frames]
            let k = (hip.0 + knee.0, hip.1 + knee.1), a = (hip.0 + ankle.0, hip.1 + ankle.1)
            line(hip, k, "T", thick: true, shade: far)
            line(k, a, "C", thick: true, shade: far)
            put(a.0, a.1, "A", shade: far)
            put(a.0 + 1, a.1, "A", shade: far)
            // The shoe points forward, with its sole underneath. A walker's front
            // foot lands on the heel, toes up.
            let heelFirst = gait != .run && phase % frames == 0
            for dx in 0...3 { put(a.0 + dx, a.1 + 1 - (heelFirst && dx == 3 ? 1 : 0), "F", shade: far) }
        }
        func arm(_ phase: Int, far: Bool) {
            let (elbow, hand) = arms[phase % frames]
            let e = (shoulder.0 + elbow.0, shoulder.1 + elbow.1), h = (shoulder.0 + hand.0, shoulder.1 + hand.1)
            line(shoulder, e, "U", thick: true, shade: far)
            line(e, h, "L", thick: false, shade: far)
            put(h.0, h.1, "P", shade: far)
            put(h.0 + 1, h.1, "P", shade: far)
            // A hiker's pole: from the hand down to the trail, planted a little ahead.
            if hiking {
                let tip = (h.0 + 3, 31)
                let steps = max(1, tip.1 - h.1)
                for s in 1...steps {
                    let x = h.0 + 1 + (tip.0 - h.0 - 1) * s / steps
                    let y = h.1 + s
                    guard x >= 0, x < width else { continue }
                    let color = far ? PixelColor(0x8C8C9C) : PixelColor(0xBCBCC8)
                    figure.set(x, height - 1 - (y + bob), y >= 30 ? Palette.black : color)
                }
            }
        }
        // Far side first, then the pack and body, then the near side over it.
        leg(f + 3, far: true)
        arm(f, far: true)
        if hiking {
            // A pack on the back: a khaki bag with a darker flap and strap.
            let pack = PixelColor(0x9C7C44), flap = PixelColor(0x6C5428)
            for y in 11...19 {
                for x in 3...6 { figure.set(x, height - 1 - (y + bob), y <= 12 ? flap : pack) }
            }
            figure.set(4, height - 1 - (16 + bob), flap)
            figure.set(5, height - 1 - (16 + bob), flap)
            // A water bottle in the side pocket.
            figure.set(3, height - 1 - (18 + bob), Palette.steel)
            figure.set(3, height - 1 - (17 + bob), Palette.steel)
        }
        for (y, row) in (head + torso).enumerated() {
            for (x, key) in row.enumerated() where key != "." { put(x, y, key) }
        }
        let hairColor = PixelColor(look.hairColor.hex)
        for (x, y) in hair(look.hairStyle, frame: f) { figure.set(x, height - 1 - (y + bob), hairColor) }
        let hatColor = PixelColor(look.hatColor)
        for (x, y, brim) in hat(outfit.head) {
            figure.set(x, height - 1 - (y + bob), brim ? hatColor.darker(0.75) : hatColor)
        }
        leg(f, far: false)
        arm(f + 3, far: false)
        return RunnerArt.outlined(figure)
    }
}
