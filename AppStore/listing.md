# App Store listing for Time to Banana (draft)

Nothing here is submitted yet. Before creating the app record, search the App
Store and Google Play for "Time to Banana" and "TTB" (requirements section 9).

## App information

- **Name (30 max):** Time to Banana: Runner Tools (28)
- **Subtitle (30 max):** What to wear, pace & journal (28)
- **Home screen name:** TTB Running (`CFBundleDisplayName`). "Time to Banana" nearly cut off under the icon.
- **Bundle ID:** com.tuesdaygames.timetobanana
- **Primary category:** Health & Fitness. **Secondary:** Sports.
- **Age rating:** 4+. No objectionable content, no web browsing (the race
  website link opens Safari), no user-generated content shared with others.

## App Privacy

- **Data collection:** Data Not Collected, like Skate. Location is used on the
  device and sent to Apple WeatherKit and Apple's geocoder only to get a
  forecast or a place name; it is not collected by the developer. The app asks
  for precise location (to show neighborhood and ZIP) but works with
  approximate. **Check
  Apple's current guidance on declaring WeatherKit location use before
  submitting** (requirements section 7).
- **Health:** the app reads running workouts from Apple Health (read only) to
  fill the journal, with their routes, heart rate, cadence, power, stride and
  energy, kept on the device for the run page. Health data stays on the device, so it is still Data Not
  Collected. HealthKit apps must have a privacy policy, and it covers Health.
- **Privacy policy URL:** https://cmubick.github.io/running/privacy.html
- **Support URL:** https://cmubick.github.io/running/
- `PrivacyInfo.xcprivacy` declares UserDefaults (CA92.1) and no tracking.

## Capabilities to set up **YOU**

- **WeatherKit** on the App ID: in Certificates, Identifiers & Profiles, enable
  WeatherKit under both **App Services** and **Capabilities** for
  `com.tuesdaygames.timetobanana`, then rebuild so Xcode fetches a new
  profile. Without it, the Wear tab shows "CAN'T GET THE WEATHER".

## In-app purchases

Three consumable tips that unlock nothing. Product IDs can't be renamed or
reused once created.

| Product ID | Type | Price | Display name | Description |
| --- | --- | --- | --- | --- |
| timetobanana.tip.small | Consumable | $0.99 | Small tip | A small thank-you to Time to Banana. |
| timetobanana.tip.medium | Consumable | $2.99 | Generous tip | A generous thank-you to Time to Banana. |
| timetobanana.tip.large | Consumable | $4.99 | Big tip | A very generous thank-you to Time to Banana. |

**Review notes for each tip:** "An optional tip. It unlocks nothing; every
feature of the app is free. Find it on the ME screen (top right of any tab),
under TIP JAR."

## Description (draft)

What's a Time to Banana? It's how we rate a race. Forget the medal and the
T-shirt: when you cross the finish line, how long does it take to get your
hands on a banana? Low TTB, good race.

Time to Banana is a free box of 8-bit tools to get you to that next finish
line, and the banana after it:

WHAT TO WEAR
Your runner, dressed for the weather where and when you run, from hat to socks,
with why for every item. Tell it you run hot or cold, how low you'll wear
shorts, and when you want gloves. Swap anything warmer or cooler for today.
Pick any place and time, like your race on Sunday at 7 AM.

PACE CALCULATOR
Type one pace, speed or race time and see every other pace, speed and finish
time, from 400 m to 200 miles, plus race predictions that know longer is slower.

RUN JOURNAL
Log runs and races. Upcoming races count down at the top, then ask how it went:
finish time, places, and your Time to Banana. Beat your goal, get a trophy.

Plus a running buddy: Angie and nine more dogs, in a bandana of your color.

No account. No ads. No tracking. Everything stays on your phone.

## Keywords (100 max)

running,runner,what to wear,pace,calculator,race,marathon,5k,journal,log,weather (91)

## Capabilities: HealthKit **YOU**

Enable **HealthKit** (with background delivery) on the App ID if Xcode doesn't
add it on its own when it builds for a device.

## Notes for App Review

The app needs no account. Location is optional: deny it and search for a city on
the Wear tab. Tips are on the ME screen.
