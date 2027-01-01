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
- **License:** Apache 2.0 (see `LICENSE`).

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

**Debug launch arguments** (Run > Arguments in the scheme, or after the bundle
ID in `xcrun simctl launch`). They only work in debug builds:

- `-gallery YES` shows every picture in the app on one page (`-gallerySkip 1`
  or `2` starts at the dogs or the icons).
- `-fakeWeather rain` uses made-up weather instead of WeatherKit: `clear`,
  `hot`, `cold`, `snow`, `rain`, `wind`, `night` or `fog`, the same all day, or
  `mixed`, which changes through the day (for the best time to run).
- `-sampleJournal YES` fills the journal with sample runs and races, including
  a year of weekly runs for testing a long list (not saved unless you edit one).

**WeatherKit** needs the capability on the App ID before real forecasts work:
enable WeatherKit under both App Services and Capabilities for
`com.tuesdaygames.timetobanana` in Certificates, Identifiers & Profiles, then
rebuild. Until then the Wear tab says it can't get the weather (use
`-fakeWeather` meanwhile).

---

## The tools

### What to Wear

`Rules/OutfitPicker.swift` follows requirements 3.5: feels like, plus the
runner's hot/cold offset (±5 or ±10 °F) and the run type (+5 for workouts and
races), looked up in the outfit table, then the runner's own lines (shorts down
to, gloves from, default hat, tights or pants), then rain, wind, sun, dark and
heat. Every number is in `Rules/Tuning.swift`, and every row has a test.
`Rules/Weather.swift` holds the weather model and `ForecastRouter`, which picks
a source by how far out the date is: WeatherKit (`Services/WeatherKitSource.swift`)
for 10 days, then long-range and typical-weather sources, which are protocols
with nothing behind them: forecasts stop at 10 days, so the time picker does
too. Current location (`Services/LocationService.swift`) is precise to about
100 m and labeled by neighborhood and ZIP ("SELLWOOD-MORELAND 97202"); with
approximate location only, it asks once a session for the precise spot, else
labels the town. It's found again after five minutes, on pull to refresh, and
when CURRENT LOCATION is picked, so moving across town moves the forecast. The
picker (`QuarterHourPicker` in `Screens/WearPickers.swift`) is UIKit's
date picker with a 15-minute step, since SwiftUI's can't step. Forecasts are fetched a whole day
at a time (today comes with tomorrow) and kept 30 minutes per place and day,
and the last moment shown is saved so the tab opens offline. Times are on the
clock of the place picked, not the phone's.

**Best time to run:** `Rules/BestWindow.swift` follows requirements 3.8. Each
hour starts at 100 and loses points for temperature, rain, wind, sticky air,
sun and darkness; the window with the best hours wins. The costs are in
`Rules/Tuning.swift`, the runner's choices on ME, and the panel in
`Screens/BestWindowPanel.swift`. REMIND ME sets a local notification 15 minutes
before (`Services/ReminderService.swift`).

### Pace Calculator

`Rules/PaceMath.swift`: one input in 15 kinds (400 m to 200 miles), every conversion at the same
pace, and race estimates that slow down with distance: Riegel's formula
(`T2 = T1 x (D2/D1)^k`) from a race-time input, or from a 5K at the input's
pace for a pace or speed. k comes from experience (1.08 / 1.06 / 1.05) unless
the runner moves the slider on ME. Tested against the requirements' 22:00 5K
example and Chris's pace chart (within 3% from an 8:00 mile).

### Apple Health import

`Services/HealthImporter.swift` reads running workouts from HealthKit (read
only) with an anchored query, so each sync fetches only what changed, and an
observer query with background delivery so new runs come in on their own.
`Journal.merge` in `Rules/Journal.swift` adds them without duplicates: each
entry keeps its Health workout ID, re-syncs keep the runner's notes, and a run
typed in by hand the same day with about the same distance is linked instead.
Debug builds: `-sampleHealthRun YES` saves a made-up 5-mile run to Health in the
simulator, to see the import work (it asks for write access; release builds
never do).

### Run details, records and replay

Each imported run's full Health data (route, distance stream, heart rate,
cadence, power, speed, stride, vertical oscillation, ground contact time,
energy, metadata) is saved as `Application Support/runs/<workout id>.json`
(`Rules/RunDetails.swift`), separate from the journal. `RunAnalysis` works out
splits, best efforts (a sliding window over the distance stream), elevation
gain and averages; tested. `Rules/Records.swift` finds personal records from
races, runs near a standard distance, and best efforts. `Screens/RunPage.swift`
shows it all with an 8-bit map (`UI/RunArt.swift`: an MKMapSnapshotter image
pixelated into a map palette, route drawn on top) and pixel charts.
`UI/Chiptune.swift` is Skate's level-music synth and sequencer (plus section
transposing), and `UI/ReplaySongs.swift` has the replay soundtrack written for
it the same way: original pop punk on an NES, two songs each for short,
medium and long runs and races. Each replay takes the next song for its kind
and a new key each time round, so replays in a row differ. Long runs lift a
key for the last chorus; races open with a fanfare and lift into the last
chorus. It plays only with sound on (the replay has a SOUND button), and a
ding marks each mile or km flag.
`Screens/RunReplay.swift` is the replay: Apple's map big and clear (not
pixelated, so street names stay readable) with the 8-bit route and dot drawn
over it, a side-scroller window
with `UI/RunnerSideArt.swift` (the runner side on, limbs drawn from a 6-frame
joint table) and `UI/SceneryArt.swift` (scenery per `Terrain`). Terrain comes
from `RunArt.mapSnapshot`, which classifies the map's own colors around each
route point on the phone (no route data leaves the device). A flat map can't
tell a house from a tower, so built-up places default to houses; packed blocks
nearby make a main street, and towers need solid buildings over a wide area too
(`TerrainCounts.terrain(near:wide:)`). The side-scroller's ground follows
`RunAnalysis.smoothedElevation` around the runner at 4x the real grade, with
the grade (`RunAnalysis.grade`) in the map's bottom-right corner. Stops come from the workout's
pause events (saved as `RunSegment` kind "pause") or, for runs without them,
`RunAnalysis.pauses` finds stretches of barely moving; each plays one short
jog-and-spin routine. The replay spans `RunAnalysis.span` (start to the last
sample, pauses included). The debug sample run (`-sampleHealthRun YES`)
includes a GPS loop, heart rate, cadence, a gentle rise, a steep climb and a
one-minute stop; `-replayAt 0.5` opens a replay paused at that point.

### Run Journal

`Rules/Journal.swift`: runs and races in one JSON file
(`Application Support/journal.json`), upcoming races pinned soonest first,
countdowns, results, goals, and the optional Time to Banana. **Never rename a
saved field.** An outdoor run saved before its GPS route reached Health
(`RunDetails.isMissingRoute`; the Watch saves the route after the workout)
is fetched again when its page opens, on syncs for 30 days, and whenever a new
route arrives (a second observer on workout routes). Deleting a run from Health remembers its ID
(`deletedHealthIDs`) so sync doesn't bring it back. Pressing and holding a
personal record marks it not real (`ignoredRecords` on the entry). Best
efforts skip GPS jumps (`RunAnalysis.despiked`, capped at 9 m/s) and anything
faster than the world record, and are worked out again from saved details on
each sync. Dates show the year only when it isn't this year. A ▲ TOP
button appears once the list is more than three screens down (iOS 18+; it
needs scroll geometry).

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
    Clothing.swift        the clothing catalog and Outfit
    Runner.swift          the avatar's look, the ten dogs
    Weather.swift         the weather model, ForecastRouter and its source protocols
    Tuning.swift          every outfit and forecast number
    OutfitPicker.swift    what to wear, and why
    PaceMath.swift        the pace calculator
    Journal.swift         runs, races and the journal file
    SavedPlaces.swift     recent and starred places
    Format.swift          words and numbers for the screens
  Services/               WeatherKit and location
  UI/                     drawing and feel
    PixelArt.swift        Skate's palette, PixelCanvas and PixelSprite
    PixelFont.swift       the full pixel font (see below)
    PixelViews.swift      PixelImage, PixelText, pixel buttons and panels
    LogoArt.swift         the TTB banana
    TabIcons.swift        WEAR, PACE and JOURNAL icons
    RunnerArt.swift       the runner avatar, layered clothes, poses
    DogArt.swift          the ten running buddies
    ClothingIcons.swift   a 12x12 icon for every item
    SkyArt.swift          weather skies
    MiscArt.swift         weather icons, thermometer, faces, trophy
    Sounds.swift          8-bit sound effects, made in code; off by default
    Haptics.swift         light taps
    Store.swift           the tip jar (StoreKit 2)
  Screens/                WEAR, PACE, JOURNAL and ME, their models and sheets
docs/                     support and privacy pages (GitHub Pages)
AppStore/listing.md       draft listing, privacy answers, tip products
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

### The runner and buddies

`RunnerArt` draws the runner from the front with a body template whose letters
name body parts (head, shoulders, upper arm, shin and so on). Each clothing
item says which parts it covers, in the user's color for that slot, so every
mix of items draws from one set of templates. Hair (seven styles, the ponytail
swings) and hats are small templates over the head; zips, puffy stripes,
sunglasses, the reflective vest, a race bib and a sweat drop go on last, then a
one-pixel outline. Poses: standing and two jogging strides.

`DogArt` has the ten buddies side on, two trotting frames, a bandana, and a coat
or yellow raincoat that recolors the fur over the body.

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
