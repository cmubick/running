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
- **Logo:** the TTB letters are ringed in white rather than only drop-shadowed,
  so they read on the banana at icon size. Easy to change in `LogoArt.swift`
  and `make_icon.swift`.

## Open questions (built behind seams, not blocking)

13. AccuWeather price for 11 to 45 days out.
14. Where the token server runs (needed for Android and for long-range sources).
15. The nine dogs besides Angie.
16. Keep the optional TTB field on race results?

## v1 to do

- [x] Scaffold: project, tabs, pixel canvas and font, logo and icon, settings,
      sounds, haptics, tip jar
- [ ] Art: runners and hair, every clothing item (icon and on the avatar),
      10 dogs with bandanas and gear, skies, thermometer, faces, trophy, bib
- [ ] What to Wear: weather (WeatherKit), outfit rules and tests, location and
      time picking, the screen
- [ ] Pace Calculator: the math and tests, the screen
- [ ] Run Journal: entries, races, pinned upcoming races, results, saving
- [ ] ME: avatar builder, buddy picker, Wear and Pace settings
- [ ] docs/ support and privacy pages, AppStore/listing.md
