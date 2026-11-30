import AppKit
import ImageIO

// Draws the Time to Banana app icon: the TTB banana logo (from LogoArt.swift)
// (TTB above the banana) over a finish-line checker strip, on a 32 x 32 grid blown up to 1024, or to
// another multiple of 32 (Google Play's icon is 512).
// usage: swift make_icon.swift <out.png> <light|dark|tinted> [size]
let args = CommandLine.arguments
let out = args[1]
let mode = args.count > 2 ? args[2] : "light"
let size = args.count > 3 ? Int(args[3])! : 1024
let grid = 32
precondition(size % grid == 0, "the size must be a multiple of \(grid)")
let cell = size / grid

func hex(_ value: UInt32) -> (UInt8, UInt8, UInt8) {
    (UInt8((value >> 16) & 0xFF), UInt8((value >> 8) & 0xFF), UInt8(value & 0xFF))
}

let tinted = mode == "tinted"
let dark = mode == "dark"

/// Tinted icons are greyscale on black; iOS colors them.
func tone(_ value: UInt32) -> (UInt8, UInt8, UInt8) {
    let (r, g, b) = hex(value)
    guard tinted else { return (r, g, b) }
    let grey = UInt8((Int(r) * 30 + Int(g) * 59 + Int(b) * 11) / 100)
    return (grey, grey, grey)
}

var pixels = [[(UInt8, UInt8, UInt8)?]](repeating: [(UInt8, UInt8, UInt8)?](repeating: nil, count: grid), count: grid)
func set(_ x: Int, _ y: Int, _ color: UInt32) {
    guard x >= 0, x < grid, y >= 0, y < grid else { return }
    pixels[y][x] = tone(color)
}
func fill(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: UInt32) {
    for row in y..<(y + h) { for column in x..<(x + w) { set(column, row, color) } }
}
/// Rows top first, drawn with the top-left at (x, y) where y counts down from the top.
func draw(_ rows: [String], _ x: Int, _ y: Int, _ colors: [Character: UInt32]) {
    for (r, row) in rows.enumerated() {
        for (c, key) in row.enumerated() { if let color = colors[key] { set(x + c, y + r, color) } }
    }
}

// Sky (with stars at night), and a finish-line checker strip along the bottom.
if tinted {
    fill(0, 0, grid, grid, 0x000000)
} else {
    fill(0, 0, grid, grid, dark ? 0x1C2048 : 0x6888FC)
    if dark { for (x, y) in [(3, 3), (9, 5), (16, 2), (22, 6), (29, 9), (5, 9)] { set(x, y, 0xF8D878) } }
    fill(0, 26, grid, 1, 0x101010)
    for y in 27..<grid {
        for x in 0..<grid { set(x, y, ((x / 2) + (y - 27) / 2) % 2 == 0 ? 0xFCFCFC : 0x101010) }
    }
}

// The banana, from LogoArt.banana. Keep the two in step.
let banana = [
    ".....WWWWWWWWWWWWWWWWWW.......",
    ".....WkkkkkWkkkkkWkkkkWW......",
    ".....WWWkWWWWWkWWWkWWWkW......",
    ".......WkW...WkW.WkWWWkW......",
    ".......WkW...WkW.WkkkkWW......",
    ".......WkW...WkW.WkWWWkW...oo.",
    "bb.....WkW...WkW.WkWWWkW..obo.",
    ".bb....WkW...WkW.WkkkkWW.obbo.",
    "..ooo..WWW...WWW.WWWWWW.oyybo.",
    "..obwoo...............oowyyyo.",
    "..ogywwooo.........ooowwyyyyo.",
    "..ogyyywwwooooooooowwwyyyyyo..",
    "..oyyyyyyywwwwwwwwwyyyyyyyyo..",
    "...oyyyyyyyyyyyyyyyyyyyyyyyo..",
    "...ogyyyyyyyyyyyyyyyyyyyygo...",
    "....ogyyyyyyyyyyyyyyyyyyggo...",
    "....oggyyyyyyyyyyyyyyygggo....",
    ".....ogggyyyyyyyyyyyygggo.....",
    "......oggyyyyyyyyyyyggoo......",
    ".......oogggggggggggoo........",
    ".........ooooooooooo..........",
]
let colors: [Character: UInt32] = [
    "o": 0x101010, "y": 0xF8D800, "g": 0xAC7C00, "w": 0xFCFCA0, "b": 0x7C3C00, "k": 0x101010, "W": 0xFCFCFC,
]
draw(banana, 1, 4, colors)

// Paint the grid at full size.
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSColor.black.setFill()
NSRect(x: 0, y: 0, width: size, height: size).fill()
for y in 0..<grid {
    for x in 0..<grid {
        guard let (r, g, b) = pixels[y][x] else { continue }
        NSColor(deviceRed: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: 1).setFill()
        NSRect(x: x * cell, y: (grid - 1 - y) * cell, width: cell, height: cell).fill()
    }
}
NSGraphicsContext.restoreGraphicsState()

// App icons must be opaque.
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let opaque = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                       space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
opaque.draw(rep.cgImage!, in: CGRect(x: 0, y: 0, width: size, height: size))
let destination = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out) as CFURL, "public.png" as CFString, 1, nil)!
CGImageDestinationAddImage(destination, opaque.makeImage()!, nil)
CGImageDestinationFinalize(destination)
