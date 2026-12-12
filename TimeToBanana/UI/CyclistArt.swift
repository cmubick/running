//
//  CyclistArt.swift
//  TimeToBanana
//
//  The rider and bike seen side on, riding to the right, for a ride's replay
//  (requirements 11.5). The bike is drawn from lines and circles; the rider's
//  legs follow the pedals (a knee worked out from hip and foot), and the
//  torso leans more the faster they go. The helmet is always on. When the
//  timer was paused the rider slides forward and puts a foot down. The same body-part colors as
//  RunnerArt, so the outfit matches.
//
//  Also the stationary bike, for indoor rides: the same rider on a gym bike
//  with a flywheel.
//

import Foundation

enum CyclistArt {
    static let width = 30
    static let height = 31

    enum Bike {
        case road, stationary
    }

    /// Where things are, in pixels from the top left (y down), before the outline.
    /// About a runner's height, so the bike doesn't swamp the scene.
    private static let ground = 30
    private static let rearHub = (6, 25)
    private static let frontHub = (22, 25)
    private static let wheelRadius = 5
    private static let bottomBracket = (13, 25)
    private static let seatTop = (10, 16)
    private static let headTop = (20, 16)
    private static let headBottom = (21, 19)
    private static let crank = 2
    private static let thigh = 6.5
    private static let shin = 7.0

    /// - Parameters:
    ///   - crank: which of 8 pedal positions (0 is forward).
    ///   - footDown: the timer was paused: slid forward with the near foot on the ground.
    static func canvas(look: RunnerLook, outfit: Outfit, posture: RidePosture, crank position: Int,
                       footDown: Bool = false, bike: Bike = .road) -> PixelCanvas {
        let colors = RunnerArt.partColors(look: look, outfit: outfit)
        var figure = PixelCanvas(width: width, height: height)
        func put(_ x: Int, _ y: Int, _ color: PixelColor) { figure.set(x, height - 1 - y, color) }
        func put(_ x: Int, _ y: Int, _ key: Character, shade: Bool) {
            guard var color = colors[key] else { return }
            if shade { color = color.darker(0.75) }
            put(x, y, color)
        }
        func line(_ a: (Int, Int), _ b: (Int, Int), _ color: PixelColor, thick: Bool = false) {
            let steps = max(abs(b.0 - a.0), abs(b.1 - a.1), 1)
            for s in 0...steps {
                let x = a.0 + (b.0 - a.0) * s / steps, y = a.1 + (b.1 - a.1) * s / steps
                put(x, y, color)
                if thick { put(x, y + 1, color) }
            }
        }
        /// Arms and legs two pixels thick every way, so they don't look like sticks.
        func limb(_ a: (Int, Int), _ b: (Int, Int), _ key: Character, shade: Bool) {
            guard var color = colors[key] else { return }
            if shade { color = color.darker(0.75) }
            let steps = max(abs(b.0 - a.0), abs(b.1 - a.1), 1)
            for s in 0...steps {
                let x = a.0 + (b.0 - a.0) * s / steps, y = a.1 + (b.1 - a.1) * s / steps
                for (dx, dy) in [(0, 0), (1, 0), (0, 1), (1, 1)] { put(x + dx, y + dy, color) }
            }
        }

        let frameColor = PixelColor(look.jacketColor)
        let tire = PixelColor(0x202020), spoke = PixelColor(0x9C9CA8), metal = PixelColor(0x6C6C78)
        let angle = Double(position % 8) * .pi / 4

        // The far pedal and leg go behind the bike.
        let pedal = { (offset: Double) -> (Int, Int) in
            let a = angle + offset
            return (bottomBracket.0 + Int((Double(crank) * cos(a)).rounded()),
                    bottomBracket.1 + Int((Double(crank) * sin(a)).rounded()))
        }
        let hip = footDown ? (12, 17) : (10, 14)
        let farFoot = pedal(.pi)
        let nearFoot = footDown ? (15, ground - 2) : pedal(0)

        func leg(_ foot: (Int, Int), far: Bool) {
            let knee = joint(hip, foot, thigh, shin, bendForward: true)
            limb(hip, knee, "T", shade: far)
            limb(knee, foot, "C", shade: far)
            for dx in -1...2 { put(foot.0 + dx, foot.1 + 1, "F", shade: far) }
        }
        leg(farFoot, far: true)

        switch bike {
        case .road:
            // Wheels: tire, two spokes that turn, the hub.
            for hub in [rearHub, frontHub] {
                for step in 0..<40 {
                    let a = Double(step) / 40 * 2 * .pi
                    put(hub.0 + Int((Double(wheelRadius) * cos(a)).rounded()),
                        hub.1 + Int((Double(wheelRadius) * sin(a)).rounded()), tire)
                }
                for spokeAngle in [angle / 2, angle / 2 + .pi / 2] {
                    let dx = Int((Double(wheelRadius - 1) * cos(spokeAngle)).rounded())
                    let dy = Int((Double(wheelRadius - 1) * sin(spokeAngle)).rounded())
                    line((hub.0 - dx, hub.1 - dy), (hub.0 + dx, hub.1 + dy), spoke)
                }
                put(hub.0, hub.1, metal)
            }
            // The frame: chainstay, seatstay, seat tube, top tube, down tube, fork.
            line(rearHub, bottomBracket, frameColor)
            line(rearHub, seatTop, frameColor)
            line(seatTop, bottomBracket, frameColor)
            line(seatTop, headTop, frameColor)
            line(bottomBracket, headBottom, frameColor)
            line(headTop, headBottom, frameColor)
            line(headBottom, frontHub, metal)
            // Stem and drop bars.
            line(headTop, (21, 14), metal)
            line((21, 14), (23, 15), metal)
            line((23, 15), (23, 18), metal)
            put(22, 19, metal)
        case .stationary:
            // A gym bike: a heavy base, an upright, the flywheel up front.
            line((1, ground - 1), (28, ground - 1), metal)
            line((3, ground - 2), (26, ground - 2), PixelColor(0x3C3C44))
            line((7, ground - 2), seatTop, frameColor, thick: true)
            line(bottomBracket, (21, ground - 2), frameColor, thick: true)
            line((21, ground - 2), headTop, frameColor, thick: true)
            let flywheel = (23, 24)
            for step in 0..<32 {
                let a = Double(step) / 32 * 2 * .pi
                for r in 2...4 {
                    put(flywheel.0 + Int((Double(r) * cos(a)).rounded()), flywheel.1 + Int((Double(r) * sin(a)).rounded()),
                        r == 4 ? metal : PixelColor(0x4C4C58))
                }
            }
            put(flywheel.0 + Int((3 * cos(angle)).rounded()), flywheel.1 + Int((3 * sin(angle)).rounded()), Palette.banana)
            line(headTop, (21, 14), metal)
            line((21, 14), (23, 14), metal)
            // A little screen on the bars.
            for x in 20...22 { put(x, 13, PixelColor(0x3CBCFC)) }
        }
        // Saddle, crank and chainring.
        line((seatTop.0 - 2, seatTop.1 - 1), (seatTop.0 + 2, seatTop.1 - 1), Palette.black)
        put(bottomBracket.0, bottomBracket.1, metal)
        line(bottomBracket, pedal(0), metal)
        line(bottomBracket, farFoot, metal)

        // The rider: a torso as broad as the runner's, leaning with the speed.
        let lean = (footDown ? 15 : posture.leanDegrees) * .pi / 180
        let torso = 7.0
        let up = (sin(lean), -cos(lean)), across = (cos(lean), sin(lean))
        let shoulder = (hip.0 + Int((torso * up.0).rounded()), hip.1 + Int((torso * up.1).rounded()))
        for along in stride(from: 0.0, through: torso, by: 0.5) {
            for side in stride(from: -2.0, through: 2.0, by: 0.5) {
                let x = Double(hip.0) + up.0 * along + across.0 * side
                let y = Double(hip.1) + up.1 * along + across.1 * side
                put(Int(x.rounded()), Int(y.rounded()), along < 1.5 ? "W" : "B", shade: false)
            }
        }
        // Head, above the shoulders and a little ahead, looking forward.
        let headX = shoulder.0 + 1 + Int((2 * sin(lean)).rounded()), headY = shoulder.1 - 5
        let headRows = [".HHHH.", "HHHHHH", "HHHHHH", "HHHHHH", ".HHHH."]
        for (y, row) in headRows.enumerated() {
            for (x, cell) in row.enumerated() where cell == "H" { put(headX - 3 + x, headY + y, "H", shade: false) }
        }
        put(headX + 1, headY + 2, Palette.black)
        // Helmet: always on, a shell over the top with vents, tipped forward.
        let helmet = PixelColor(look.hatColor)
        for x in -4...2 { put(headX + x, headY - 1, helmet) }
        for x in -3...1 { put(headX + x, headY - 2, helmet) }
        put(headX - 4, headY, helmet)
        put(headX + 3, headY - 1, helmet.darker(0.75))
        put(headX - 1, headY - 2, helmet.darker(0.75))
        put(headX + 1, headY - 1, helmet.darker(0.75))
        // Arms to the hoods when sitting up, the drops when tucked.
        let hands: (Int, Int)
        switch footDown ? RidePosture.upright : posture {
        case .upright: hands = (21, 14)
        case .bent: hands = (23, 16)
        case .tucked: hands = (23, 18)
        }
        let elbow = joint(shoulder, hands, 5, 5, bendForward: false)
        limb(shoulder, elbow, "U", shade: false)
        line(elbow, hands, colors["L"] ?? Palette.white, thick: true)
        put(hands.0, hands.1, colors["P"] ?? Palette.white)

        leg(nearFoot, far: false)
        return RunnerArt.outlined(figure)
    }

    /// A knee or elbow between two ends of a limb with segments `a` and `b` long.
    /// Legs bend forward (and up); arms bend down.
    private static func joint(_ start: (Int, Int), _ end: (Int, Int), _ a: Double, _ b: Double,
                              bendForward: Bool) -> (Int, Int) {
        let dx = Double(end.0 - start.0), dy = Double(end.1 - start.1)
        let d = max(0.001, min(a + b - 0.01, (dx * dx + dy * dy).squareRoot()))
        let along = (a * a - b * b + d * d) / (2 * d)
        let off = (max(0, a * a - along * along)).squareRoot()
        let length = max(0.001, (dx * dx + dy * dy).squareRoot())
        let ux = dx / length, uy = dy / length
        let mx = Double(start.0) + ux * along, my = Double(start.1) + uy * along
        // The two choices, either side of the line.
        let one = (mx - uy * off, my + ux * off), two = (mx + uy * off, my - ux * off)
        let pick: (Double, Double)
        if bendForward {
            pick = one.0 > two.0 ? one : two
        } else {
            pick = one.1 > two.1 ? one : two
        }
        return (Int(pick.0.rounded()), Int(pick.1.rounded()))
    }
}
