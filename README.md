# Time to Banana: Runner Tools

A free, 8-bit box of tools for runners, for iPhone (Android later). Made by
Tuesday Games. Short name **TTB**.

v1 has three tools: **What to Wear**, a **Pace Calculator** and a **Run
Journal** with races. No account, no ads, no tracking: everything is saved on
the phone. The full v1 spec is [requirements-v1.md](requirements-v1.md);
decisions made while building are in [BACKLOG.md](BACKLOG.md).

- **Platform:** iOS 17 and later, iPhone, portrait only.
- **Framework:** **SwiftUI**, with every picture drawn in code into a pixel
  canvas and shown scaled up by whole numbers with no smoothing. No third-party
  code: no Swift packages, no CocoaPods.
- **Language:** Swift. Tests use **Swift Testing**.
- **Art and sound:** all drawn and generated **in code**, the Skate way. The
  repo has no image or audio files apart from the app icon, which a script
  also draws.
- **Bundle ID:** `com.tuesdaygames.timetobanana`, team `ZYW8AH3KQP`.
- **License:** MIT (see `LICENSE`).

---

## Quick start

1. Open `TimeToBanana.xcodeproj` in Xcode. It was last built with **Xcode 27.2**.
2. Pick the **TimeToBanana** scheme and an iPhone, real or simulator, and run.
3. To run the tests: **Product > Test**, or from the command line:

   ```sh
   xcodebuild -project TimeToBanana.xcodeproj -scheme TimeToBanana \
     -destination 'platform=iOS Simulator,name=iPhone 17' test
   ```

**Tips from Xcode:** the shared scheme's **Run > Options > StoreKit
Configuration** points at `TimeToBananaTests/TimeToBanana.storekit`, a local
test store, so the tip jar works from Xcode before App Store Connect has the
products.

---

## Layout

```
TimeToBanana/
  TimeToBananaApp.swift   the app; starts the store
  AppModel.swift          settings (saved on every change) and the current tab
  RootView.swift          the three tabs, the pixel tab bar, the ME button
  Rules/                  plain logic, no UI imports, tested. Ported file for file to Kotlin later.
    Settings.swift        everything on the ME screen, saved as JSON in UserDefaults
    Units.swift           °F/°C and miles/km, defaulting from the phone's region
    ColorChoice.swift     Skate's clothing colors
  UI/                     drawing and feel
    PixelArt.swift        Skate's palette, PixelCanvas and PixelSprite
    PixelFont.swift       the full pixel font (see below)
    PixelViews.swift      PixelImage, PixelText, pixel buttons and panels
    LogoArt.swift         the TTB banana
    TabIcons.swift        WEAR, PACE and JOURNAL icons
    Sounds.swift          8-bit sound effects, made in code; off by default
    Haptics.swift         light taps
    Store.swift           the tip jar (StoreKit 2)
  Screens/                WEAR, PACE, JOURNAL and ME
TimeToBananaTests/        Swift Testing tests, and the local StoreKit file
AppStore/icon/            make_icon.swift draws the app icon
```

---

## Art

Everything is drawn the Skate way: little text templates where each letter is
a color, drawn into a `PixelCanvas`, then shown as an image a whole number of
points per pixel with interpolation off. `PixelImage(canvas:scale:)` shows any
canvas.

### The pixel font

`PixelFont` is Skate's 5x7 capitals and digits plus lower case, the punctuation
people type (`: . , / ° % + - ? ! ' " & # @ ( ) ; = * _ [ ] ~`), and accented
Latin letters (à á â ä ã å è é ê ë ì í î ï ò ó ô ö õ ù ú û ü ñ ç ý ÿ, upper and
lower case) built from a plain letter and a mark. Each glyph sits in an 11-row
cell: two rows for accents over capitals, seven for the letter, two for
descenders.

`PixelText` draws a string in the font and wraps it like normal text. Anything
the font doesn't have (emoji, other scripts) is drawn in the system font at a
matching size, never as `?`. Larger accessibility text sizes step the pixels up
one point.

### The logo and app icon

`LogoArt.banana` is the TTB banana. The app icon is drawn by a script, from the
same rows plus a finish-line checker strip:

```sh
cd AppStore/icon
swift make_icon.swift ../../TimeToBanana/Assets.xcassets/AppIcon.appiconset/AppIcon.png light
swift make_icon.swift ../../TimeToBanana/Assets.xcassets/AppIcon.appiconset/AppIcon-Dark.png dark
swift make_icon.swift ../../TimeToBanana/Assets.xcassets/AppIcon.appiconset/AppIcon-Tinted.png tinted
```

If you change the banana, change it in both `LogoArt.swift` and `make_icon.swift`.

---

## Settings

`AppSettings` is one JSON blob in UserDefaults under `settings`. **Never rename a
saved field** once it has shipped; new fields need a default so older saves
still load (the decoder fills in anything missing).

## Sound

Off by default; the switch is on ME. The sounds are made in code by Skate's
square, triangle and noise synth. The audio session is ambient, so the silent
switch mutes the app and the user's music keeps playing.

## Store

A tip jar only: `timetobanana.tip.small`, `.medium` and `.large` ($0.99,
$2.99, $4.99, shown as SMALL / GENEROUS / BIG). Tips unlock nothing. Skate
already uses `com.tuesdaygames.*tip`, and product IDs can't repeat across an
account's apps, so this app uses the `<app>.tip.*` pattern from Sevens and
Mahjong. Create them in App Store Connect with exactly these IDs.
