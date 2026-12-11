//
//  GymArt.swift
//  TimeToBanana
//
//  The gym for indoor workouts (requirements 11.5): a wall with windows, a
//  wood floor, and treadmills with moving belts, a big one for you and a
//  small one for your dog. The stationary bike is in CyclistArt.
//

enum GymArt {
    private static let wall = PixelColor(0xC8B898)
    private static let wallShade = PixelColor(0xB4A484)
    private static let floor = PixelColor(0xA8784C)
    private static let floorLine = PixelColor(0x8C603C)
    private static let metal = PixelColor(0x9C9CA8)
    private static let base = PixelColor(0x3C3C44)

    /// The room: wall, windows with sky, a clock, a baseboard and a wood floor
    /// `floorHeight` pixels tall.
    static func room(width: Int, height: Int, floorHeight: Int) -> PixelCanvas {
        var canvas = PixelCanvas(width: width, height: height, fill: wall)
        // A darker band low on the wall.
        canvas.fill(x: 0, y: floorHeight, width: width, height: 6, wallShade)
        canvas.fill(x: 0, y: floorHeight, width: width, height: 1, PixelColor(0x6C5438))
        // The floor, boards running across.
        canvas.fill(x: 0, y: 0, width: width, height: floorHeight, floor)
        for y in stride(from: 2, to: floorHeight, by: 3) {
            canvas.fill(x: 0, y: y, width: width, height: 1, floorLine)
        }
        for x in stride(from: 5, to: width, by: 17) {
            canvas.set(x, floorHeight - 2, floorLine)
        }
        // Windows along the wall.
        let windowBottom = floorHeight + 14
        let windowHeight = min(16, height - windowBottom - 6)
        if windowHeight > 6 {
            for x in stride(from: 8, to: width - 16, by: 44) {
                canvas.fill(x: x - 1, y: windowBottom - 1, width: 18, height: windowHeight + 2, Palette.white)
                canvas.fill(x: x, y: windowBottom, width: 16, height: windowHeight, Palette.sky)
                canvas.fill(x: x + 2, y: windowBottom + windowHeight - 4, width: 5, height: 2, Palette.cloud)
                canvas.fill(x: x + 7, y: windowBottom, width: 2, height: windowHeight, Palette.white)
                canvas.fill(x: x, y: windowBottom + windowHeight / 2, width: 16, height: 1, Palette.white)
            }
        }
        // A clock high on the wall.
        let clockX = width - 14, clockY = height - 12
        if clockY > windowBottom {
            canvas.fill(x: clockX, y: clockY, width: 7, height: 7, Palette.black)
            canvas.fill(x: clockX + 1, y: clockY + 1, width: 5, height: 5, Palette.white)
            canvas.fill(x: clockX + 3, y: clockY + 3, width: 1, height: 2, Palette.black)
            canvas.set(clockX + 4, clockY + 3, Palette.black)
        }
        return canvas
    }

    /// A treadmill `length` long, side on, facing right. The belt's stripes move
    /// back with `frame` while `moving`. `small` is the dog's: low, no handrails.
    static func treadmill(length: Int, frame: Int, moving: Bool, small: Bool = false) -> PixelCanvas {
        let height = small ? 10 : 24
        var canvas = PixelCanvas(width: length + 2, height: height)
        // The deck and its feet.
        canvas.fill(x: 0, y: 1, width: length, height: 2, base)
        canvas.fill(x: 1, y: 0, width: 2, height: 1, Palette.black)
        canvas.fill(x: length - 3, y: 0, width: 2, height: 1, Palette.black)
        // The belt on top, with stripes that run backward under your feet.
        let shift = moving ? frame : 0
        for x in 0..<length {
            canvas.set(x, 3, (x + shift) % 5 == 0 ? Palette.grey : Palette.black)
        }
        canvas.set(0, 2, metal)
        canvas.set(length - 1, 2, metal)
        // The upright and console at the front.
        let consoleHeight = small ? 6 : 19
        canvas.fill(x: length - 1, y: 3, width: 2, height: consoleHeight - 3, metal)
        canvas.fill(x: length - (small ? 3 : 5), y: consoleHeight, width: small ? 5 : 7, height: small ? 2 : 4, base)
        canvas.fill(x: length - (small ? 2 : 4), y: consoleHeight + 1, width: small ? 2 : 4, height: 1, PixelColor(0x3CBCFC))
        if !small {
            // A handrail back along the side.
            canvas.fill(x: length - 12, y: consoleHeight - 3, width: 11, height: 1, metal)
            canvas.fill(x: length - 12, y: consoleHeight - 6, width: 1, height: 3, metal)
            // A red light that blinks while it runs.
            canvas.set(length - 3, consoleHeight + 2, moving && frame % 10 < 5 ? Palette.red : PixelColor(0x5C1C1C))
        }
        return canvas
    }
}
