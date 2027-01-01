# Time to Banana backlog and decisions

The spec is [requirements-v1.md](requirements-v1.md). This file records what
was decided while building, and what's left.

## Decisions while building

- **2026-11-29: project scaffold.** SwiftUI app, iOS 17+, iPhone only, portrait.
  Same Xcode project format and build settings as Skate (default MainActor
  isolation, Swift Testing). Target and folder are `TimeToBanana`.
- **Tip product IDs:** `timetobanana.tip.small/.medium/.large`. Skate's
  `com.tuesdaygames.*tip` IDs are taken account-wide.
- **Pixel font:** an 11-row cell (accents, 7-row letters, descenders). Text the
  font can't draw falls back to the system font per character run.
- **Outfit table edges:** 80 °F and up gets a singlet, 70 to 79 a short sleeve
  ("singlet or short sleeve" in the table). At 70+ the hat is a cap unless the
  default hat is the visor. Light gloves are left out at 45 to 49 (the table
  says optional) unless "gloves from" is that warm. Rain at 50 °F or below with
  no jacket in the table gets a rain jacket; above 50, an optional one.
- **Swaps:** each line has − and + buttons (cooler, warmer), for this run only.
  Head, jacket and gloves always show ("NO GLOVES") so they can be swapped back.
- **Past 10 days:** with no long-range source yet, the Wear tab says there's no
  forecast that far out. Plugging in AccuWeather or Visual Crossing is one
  `LongRangeWeatherSource` or `TypicalWeatherSource` in `WearModel`.
- **Buddy gear:** a coat below 35 °F feels like, a raincoat when it's wet. The
  coat is the bandana color, darker.
- **Run type** is a row of buttons on the Wear tab (EASY, WORKOUT, LONG, RACE).
- **Journal race places:** a city typed on the race is looked up with Apple's
  geocoder when saved; WHAT TO WEAR on a race card appears once the race is
  within 10 days and sets the Wear tab to that city and start time.
- **Race done:** after adding results, a sheet shows the trophy (goal beaten) or
  the logo, with the thank-you and the tip jar, as the spec's quiet tip ask.
- **Logo:** TTB sits above the banana, in its curve (Chris, 2026-11-30), ringed in white rather than only drop-shadowed,
  so they read on the banana at icon size. Easy to change in `LogoArt.swift`
  and `make_icon.swift`.

- **2026-12-11: walks, hikes and rides** (Chris). Requirements section 11:
  four activities plus indoor, anything can be a race, walks under half a mile
  aren't imported, records filtered by activity, new walker, hiker and cyclist
  sprites (lean follows speed, helmet always, no dog on rides), a gym scene
  for treadmill and stationary bike, replay music that follows the speed for
  every activity, and an activity row on the Wear tab with hike difficulty and
  optional cycling gear.
- **2027-01-01: best time to run** (Chris). Requirements 3.8. Dark hours are
  PREFER NOT by default: clearly better weather still wins. Windows start every
  half hour. It's about runs, whatever activity is picked. Left for later: a
  notification and a widget.
- **2027-01-01: a reminder before the best time to run** (Chris), 15 minutes
  ahead. One at a time, and it doesn't move by itself when the forecast does:
  the panel offers to move it.
- **2026-12-16: no concurrency warnings.** App code stays main actor by default
  (the Skate pattern); pure rule and drawing types are marked `nonisolated` so
  any code can call them. Newly marked: the weather source protocols, the
  `OutfitPicker` extension in `ActivityOutfit.swift`, `PixelColor`, `Palette`,
  `PixelCanvas`, `PixelSprite`, `RunnerArt` (with its pose and mood), `Terrain`
  and `TerrainCounts`. New rule or art types should start `nonisolated`; no
  `@preconcurrency`, `nonisolated(unsafe)` or `MainActor.assumeIsolated` to hide
  a warning. A clean Debug build has zero compiler warnings.

- **2026-12-24: saved workout details are read off the main actor, once.**
  Every sync used to decode every details file twice on the main actor, which
  froze the app for up to a minute at launch with a big journal. Now
  `SavedDetailsCheck` reads them all in the background, once per version. Bump
  `RunAnalysis.version` whenever `bestEfforts` changes, or workouts already
  imported keep their old records.

## Open questions (built behind seams, not blocking)

13. AccuWeather price for 11 to 45 days out.
14. Where the token server runs (needed for Android and for long-range sources).
15. The nine dogs besides Angie.
16. Keep the optional TTB field on race results?
17. A new name now that it isn't only for runners.

## v1 to do

- [x] Scaffold: project, tabs, pixel canvas and font, logo and icon, settings,
      sounds, haptics, tip jar
- [x] Art: runners and hair, every clothing item (icon and on the avatar),
      10 dogs with bandanas and gear, skies, thermometer, faces, trophy, bib
- [x] What to Wear: weather (WeatherKit), outfit rules and tests, location and
      time picking, the screen
- [x] Pace Calculator: the math and tests, the screen
- [x] Run Journal: entries, races, pinned upcoming races, results, saving
- [x] ME: avatar builder, buddy picker, Wear and Pace settings
- [x] docs/ support and privacy pages, AppStore/listing.md (drafts)
- [ ] **Chris:** enable WeatherKit on the App ID (App Services and
      Capabilities), then check real forecasts on a phone
- [ ] Turn on GitHub Pages for `main` → `/docs` once the repo is public
- [ ] App Store screenshots
- [ ] Android port with parity tests

## Walks, hikes and rides to do

- [x] Journal: activity and indoor fields, icons, filter chips, races in any activity
- [x] Health import: walking, hiking and cycling workouts, the half-mile walk
      floor, indoor flag, cycling data types, per-activity switches
- [x] Records: filter button, walk, hike and bike records
- [x] Workout page: pace or speed, hike elevation first, bike cadence and power
- [x] Art: walker, hiker (pack, poles, trail scenery), cyclist and bike (three
      postures), gym, treadmills (runner and dog), stationary bike
- [x] Replay: new sprites, hike terrain, foot-down and look-around stops,
      flag spacing for long workouts
- [x] Music: intensity layers for the run songs, speed-following arrangement,
      new walk, hike and ride songs
- [x] Wear: activity row, walk and hike shifts, hike difficulty and gear,
      bike shift, helmet, optional cycling gear on ME
