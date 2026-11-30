# Runner app: v1 requirements

Draft, 2026-11-30. Working name until we pick one (see [Name](#name)).

A free, 8-bit runner support app for iPhone, then Android. It is a small box of
tools that each do one job well and look like they came out of an NES cartridge.
v1 ships three tools: **What to Wear**, **Pace Calculator** and **Run Journal**.

Where this doc says "default" or "guess", it filled a gap you didn't specify.
Change anything freely. The open questions are at the end.

---

## 1. Pillars

- **Useful in five seconds.** Open the app, see what to wear. Type a time, see
  every pace. No sign-up, no onboarding wall.
- **Fun to look at.** Every screen is pixel art in the same palette and fonts as
  Skate. The runner avatar is the star.
- **Yours, on your phone.** No account, no ads, no tracking. Everything is saved
  on the device.
- **Same app on both platforms.** The rules (outfit picking, pace math) are plain
  code with no UI, unit tested, and ported file for file to Kotlin, the way Skate
  was.

**Not in v1:** GPS run tracking, Apple Health / Strava sync, social features,
accounts, a calendar, goals, training plans (see [Backlog](#8-backlog)).

---

## 2. App shape

- **Platform:** iPhone first (iOS 17 and later, a guess). iPad runs it as an
  iPhone app. Android follows (Android 8.0 and later, like Skate).
- **Orientation:** portrait. Unlike Skate, this is a one-hand utility.
- **Navigation:** a pixel-art tab bar with three tabs, plus settings:
  1. **WEAR** (opens here by default)
  2. **PACE**
  3. **JOURNAL**
  4. A gear or avatar button at the top of each screen opens **ME**: the avatar
     builder and personal settings.
- **Units:** one setting for °F / °C and one for miles / km, defaulting from the
  phone's region. Every tool respects them.
- **Offline:** Pace and Journal work fully offline. Wear shows the last forecast
  it fetched, with its age ("UPDATED 3 HR AGO"), and says when it can't refresh.

---

## 3. What to Wear

### 3.1 What the user sees

The top of the screen is the user's avatar, big, standing in front of a pixel
sky that matches the weather (sun, clouds, rain, snow, night, wind lines). The
avatar is dressed in the suggested outfit. Under it:

- **Where and when:** "PORTLAND, OR · NOW". Tapping either changes it.
- **The weather that matters:** temperature, feels like, wind, rain chance, and
  whether it's dark. Small pixel icons, one line.
- **The outfit list:** each item with its 8-bit icon and a name, top to bottom:
  head, top, jacket, hands, bottoms, extras. Each line can say why
  ("GLOVES: FEELS LIKE 34°").
- **Tap an item to swap it** for the next warmer or cooler option, for this run
  only. The avatar updates. (A guess at a nice touch: if people swap the same
  item often, the app could learn from it later. Not in v1.)

### 3.2 Location and time

- **Default:** the phone's current location, asked for with "While Using the
  App" permission, only when the Wear tab first opens. Approximate location is
  enough, so the app works either way the user answers the precision prompt.
- **If location is denied or unavailable:** the screen asks the user to search
  for a city. Nothing breaks.
- **Change location:** search by city or postal code. The last 5 places searched
  are kept as quick picks, and the user can star favorites (a guess). "Current
  location" is always the first choice.
- **Change time:** "NOW" by default, or pick a time from the hourly forecast:
  later today, or up to the next 7 days (a guess at how far ahead is useful).
  Picking a different place and time together covers "what do I wear for my race
  in Boston on Sunday at 7 AM".
- The chosen place and time stay until the user changes them or leaves the app
  for more than an hour, after which it goes back to current location and now (a
  guess, so stale picks don't fool anyone).

### 3.3 Weather data

- **Needed for each hour:** temperature, feels like (apparent temperature), wind
  speed and gusts, precipitation chance and amount, humidity or dew point, UV
  index, condition (clear, cloudy, rain, snow and so on), and sunrise and sunset.
- **Source on iOS:** Apple **WeatherKit**. It is included with the Apple
  Developer membership (500,000 calls a month free), needs no server, and needs
  no API key in the app. It requires the Apple Weather mark and a legal link on
  screen, which we can tuck under the weather line.
- **Source on Android:** WeatherKit's REST API needs a signed token from a
  server, which we don't otherwise need. Decide at port time between a tiny
  token server and another provider (see open question 4). Keep the weather
  fetch behind one small interface so the rest of the app doesn't care.
- **Caching:** keep a forecast for 30 minutes per place, so flipping between
  tabs doesn't call the service again.

### 3.4 Clothing catalog

Each item has its own 8-bit icon and can be drawn on the avatar. v1 list:

| Slot | Options, warmest last |
| --- | --- |
| Head | none · visor · running cap · headband / ear warmer · beanie |
| Top | singlet / tank · short sleeve · long sleeve · long sleeve + base layer |
| Jacket | none · vest · light jacket (wind shell) · rain jacket · insulated jacket |
| Hands | none · light gloves · mittens |
| Bottoms | shorts · capris / 3-4 tights · leggings / tights · running pants · tights + wind pants |
| Neck | none · neck gaiter / buff |
| Socks | regular · wool |
| Extras | sunglasses · sunscreen · reflective vest or lights (in the dark) · "consider the treadmill" (extreme weather) |

"Leggings / tights" and "running pants" are separate because people have a
strong preference; the user's preference (below) decides which one shows when
the weather calls for full-length bottoms.

### 3.5 How the outfit is picked

The rule of thumb runners use is to **dress for 15 to 20 °F warmer than it
feels**, because you heat up once you're moving. The app turns that into a
"run temperature" and looks it up in a table.

1. Start from **feels like** at the chosen hour.
2. Adjust for the user:
   - **Runs hot / runs cold:** a five-step setting (very cold, cold, neutral,
     hot, very hot) that shifts the run temperature by −10, −5, 0, +5, +10 °F
     (guesses).
   - **Run type** for this run: easy, workout, long run or race. A race or a hard
     workout runs warmer (+5 °F), a long run slightly cooler at the end (no
     change in v1, a guess). Defaults to easy, and changes from a small picker on
     the Wear screen.
3. Look up the base outfit by run temperature (starting table, °F feels like
   after the adjustments above, to tune):

   | Feels like | Top | Bottoms | Jacket | Hands | Head |
   | --- | --- | --- | --- | --- | --- |
   | 70 and up | singlet or short sleeve | shorts | none | none | cap or visor |
   | 60 to 69 | short sleeve | shorts | none | none | default hat |
   | 50 to 59 | short sleeve | shorts | none | none | default hat |
   | 45 to 49 | long sleeve | shorts | none | light gloves (optional) | default hat |
   | 35 to 44 | long sleeve | tights or pants | none | light gloves | headband |
   | 25 to 34 | long sleeve | tights or pants | light jacket | light gloves | beanie |
   | 15 to 24 | long sleeve + base layer | tights or pants | light jacket | mittens | beanie + gaiter |
   | 0 to 14 | long sleeve + base layer | tights + wind pants | insulated jacket | mittens | beanie + gaiter, wool socks |
   | below 0 | all of the above | tights + wind pants | insulated jacket | mittens | all, and "consider the treadmill" |

4. Apply the weather on top:
   - **Rain** (chance 50% or more, or rain now): a rain jacket in place of the
     light jacket. Above 50 °F, where the table says no jacket, it adds "light
     rain jacket (optional)" instead. A brimmed cap replaces a visor or no hat.
   - **Wind** 15 mph or more: at least a light jacket below 55 °F.
   - **Sun:** UV 6 or more adds sunscreen and sunglasses. A clear sky in daylight
     adds sunglasses.
   - **Dark:** before sunrise or after sunset adds the reflective vest or lights.
   - **Heat:** 80 °F and up with a high dew point adds "hot and sticky: slow down
     and carry water".
5. **Default hat** from settings (none, cap, visor) is used wherever the table
   says "default hat". The user's beanie threshold uses the table.

The thresholds live in one tuning file, like Skate's `Tuning.swift`, and every
row has a unit test (for example "feels like 38 °F, runs neutral, easy run:
long sleeve, tights, light gloves, headband").

### 3.6 Personal settings for Wear

On the ME screen:

- **Runs hot or cold** (five steps, default neutral).
- **Ideal running temperature** (default 50 °F). Shown on the Wear screen as a
  pixel thermometer: "6° WARMER THAN YOU LIKE". Later, it can help pick the best
  hour to run. In v1 it doesn't change the outfit.
- **Default hat:** none, running cap or visor (default cap).
- **Full-length bottoms:** leggings / tights or running pants (default tights).
- **Shorts down to:** the coldest feels-like where the user still wants shorts
  (default 45 °F). Some runners wear shorts in the snow.
- **Gloves from:** the warmest feels-like where the user wants gloves (default
  44 °F).

### 3.7 Avatar

Like the skater builder in Skate:

- **Body:** two or three base runners (a guess: a mix of looks, like Pat, Sammy
  and Angie). Plus **skin tone** (at least six), **hair style** (at least six,
  including a ponytail that bounces) and **hair color**.
- **Clothing colors:** the user picks a color for each clothing slot, from the
  same color list as Skate's outfits (black, white, grey, red, orange, yellow,
  green, teal, blue, navy, purple, pink, khaki, brown). The outfit the app
  suggests always draws in the user's colors.
- **Drawn the Skate way:** templates where letters stand for outfit colors, so
  one drawing makes every color combination. Each clothing item is its own
  layer, so any mix of items draws correctly.
- **Animation:** an idle bounce and a jog-in-place loop on the Wear screen (a
  guess). A shiver when it's cold and a sweat drop when it's hot would be fun
  and cheap.
- **Angie cameo** (a guess, your call): Angie the dog as an optional running
  buddy who stands next to the avatar, with her own bandana color.
- The avatar also shows up small on the Journal's race cards and the ME button.

---

## 4. Pace Calculator

### 4.1 The screen

Dead simple. From top to bottom:

1. **One input:** a time or speed, with a **dropdown** for what it is.
2. **Conversions:** what that input means in every other unit.
3. **Estimates:** race times at other distances.

Nothing to submit: the lists update as the user types. Clearing the input clears
the lists. The last input and unit are remembered.

### 4.2 Input

The dropdown choices (default **pace per mile**, or per km in a metric region):

| Choice | Input format |
| --- | --- |
| Pace per mile | mm:ss |
| Pace per km | mm:ss |
| Speed, mph | number (one decimal) |
| Speed, km/h | number (one decimal) |
| 400 m time | mm:ss |
| 1 mile time | mm:ss |
| 5K time | mm:ss (or h:mm:ss) |
| 10K time | h:mm:ss |
| Half marathon time | h:mm:ss |
| Marathon time | h:mm:ss |

- Times use a number pad, with the colons filled in as you type (typing `2215`
  reads as 22:15).
- Half and full marathon times need hours, so the time field grows to h:mm:ss
  for those, and for anything over 59:59.
- mph and km/h aren't times, so the field switches to a decimal number pad.
- Nonsense (a 5K in 4 minutes, a 3-hour mile) shows a gentle pixel "HMM?"
  instead of numbers.

### 4.3 Conversions

At the input's own pace, show every other choice in the dropdown: pace per mile,
pace per km, mph, km/h, and the finish times for 400 m, 1 mile, 5K, 10K, half and
marathon. The row matching the input is highlighted. These are straight math:
same pace, any distance.

### 4.4 Estimates

When the input is a **race time** (400 m, mile, 5K, 10K, half or marathon), show
estimated finish times for the other race distances. When the input is a pace or
speed, the estimates use it as the user's 5K pace (a guess; see open question
6).

- **Default: even pace.** As you asked, the default assumes you hold the input
  pace at every distance. In this mode the estimates match the conversions, and
  the section says "SAME PACE AT EVERY DISTANCE".
- **Dynamic pacing** (a setting on ME, or a toggle right on the section): longer
  races are slower. It uses **Riegel's formula**, the standard race predictor:
  `T2 = T1 × (D2 / D1) ^ k`, with k = **1.06** by default. A 22:00 5K predicts
  about 45:52 for 10K, 1:41:12 for the half and 3:31:00 for the marathon.
- **Editable ratio:** the "fatigue factor" k is a slider on ME from 1.00 (even
  pace, same as the default) to 1.15, labeled from "machine" to "I fade". This
  covers both your cases: people who want straight math and people who want
  realism.
- **Personal settings that tune it** (a guess at what's reasonable in v1):
  - **Experience:** new, regular, or seasoned. Sets k to 1.08, 1.06 or 1.05
    unless the user moved the slider themselves.
  - **Use my races** (v1.1): once the journal has two race results at different
    distances, offer to fit k to them: "BASED ON YOUR 10K AND HALF".
- Each estimate shows its pace too ("3:31:00 · 8:03/MI").
- A one-line note under the estimates: "ESTIMATES ASSUME YOU TRAINED FOR THE
  DISTANCE." Marathon predictions from a 5K are optimistic for people who
  haven't done the long runs; k > 1.06 is the honest fix and the note says so.

The pace math is plain code with unit tests against known values, so the
Kotlin port can check it gives the same answers.

---

## 5. Run Journal

### 5.1 Entries

A list of entries, newest first, with **upcoming races pinned above them**.

Every entry has:

- **Date** (and optional time), defaulting to now
- **Title** (optional; defaults to "Run" or the race name)
- **Distance** (optional) in the user's units
- **Time** (optional); with distance, the pace is worked out and shown
- **How it felt:** five pixel faces, optional
- **Notes:** free text
- **Weather and outfit** (a guess, cheap to add): if the entry is for today, a
  "add today's weather" button copies what the Wear tab showed, including the
  outfit. This is the start of the app learning what the user actually wears.

Entries can be edited and deleted (with a confirm). Swipe to delete in the list.

### 5.2 Races

The only special entry type in v1. Adding one asks for:

- **Race name**
- **Date and start time**
- **Distance:** 5K, 10K, half, marathon, or custom (with units)
- **Location** (optional, a city): used to offer "what to wear" for race
  morning once the race is within the forecast window
- **Goal time** (optional), with its pace shown
- **Link** (optional): the race's website
- **Notes** (optional)

A race is **upcoming** until its date passes, then **awaiting results**, then
**done** once the user adds results:

- **Finish time** (and its pace)
- **Place:** overall, gender and age group, each optional
- **Result:** finished, DNF or DNS
- **How it felt** and **notes**
- Beat the goal time: a pixel trophy and a short chiptune jingle.

### 5.3 Pinned races

- Upcoming races sit at the top of the journal as cards, soonest first, with a
  countdown: "12 DAYS TO GO", "TOMORROW!", "RACE DAY!".
- The card shows the name, date, distance and goal time, with the avatar in a
  race bib.
- On race day and after, the card changes to "HOW DID IT GO?" with a button to
  add results. It stays pinned until results are in (or the user dismisses it),
  then drops into the list by date.
- If there are more than three upcoming races, show three and a "+2 MORE" line
  (a guess).

### 5.4 Saving

- Everything is saved on the device as a JSON file in the app's support folder
  (a guess: easy to read from both Swift and Kotlin, easy to export later).
  Settings and the avatar go in UserDefaults, like Skate.
- Saved field names are part of users' data. Never rename them once shipped
  (same rule as Skate).
- No iCloud sync in v1. Deleting the app deletes the journal; the App Store
  listing and the ME screen should say so (see open question 8).

---

## 6. Art, sound and feel

Match Skate. That means:

- **Same palette** (Skate's `Palette` and `ColorChoice` colors), **same 5x7
  `PixelFont`** and 3x5 `SignFont`, the same drop-shadowed pixel text and pixel
  buttons.
- **All art drawn in code** from text sprites, no image files except the app
  icon, which a script draws. Scaled up by whole numbers with nearest-neighbour
  filtering so it stays crisp.
- **The pixel font needs more characters** than Skate's: lowercase or not
  (Skate is all caps), digits, `:`, `.`, `/`, `°`, `%`, `+`, `-`, `?`, `!`. User
  text such as notes and race names may contain anything, so it shows in a
  readable system font, or in a full pixel font if we draw one (open question 7).
- **New art to draw:** every clothing item in 3.4 (as an icon and on the
  avatar), the runner bodies and hair, weather skies (sun, cloud, rain, snow,
  fog, wind, night with stars), icons for the tabs, the thermometer, the five
  feeling faces, the trophy, the race bib, and the app icon.
- **Sound:** chip-style taps and a few jingles (race added, goal beaten), off by
  default or following the silent switch (a guess: a utility shouldn't beep in a
  quiet room). No music in v1.
- **Haptics:** a light tap on buttons and dropdown changes.
- **Accessibility:** every pixel icon and button has a VoiceOver label, the
  outfit list reads as text, and the pixel UI scales a step up for larger text
  sizes. Colors are never the only signal.

---

## 7. Technical notes

Following the conventions in Skate:

- **Swift, no third-party code.** For a form-heavy utility, **SwiftUI** is a
  better fit than SpriteKit (text fields, lists, pickers and accessibility come
  for free). The pixel art is drawn the Skate way, into a pixel canvas, and
  shown as images with interpolation off. The avatar animation can be a small
  SpriteKit view or a timer swapping frames.
- **Rules apart from drawing.** `Rules/` holds the outfit picker, the pace math,
  the journal model and the tuning numbers, with no UI imports, marked
  `nonisolated`, and fully tested with Swift Testing.
- **Android:** Kotlin and Gradle with a plain-Kotlin `rules` module ported file
  for file, and parity tests that check the Kotlin gives the same outfits, paces
  and pictures as the Swift, as Skate does.
- **Bundle ID:** `com.tuesdaygames.<name>` once the name is picked.
- **Tip jar:** Skate and the other Tuesday Games apps have one. Free means free,
  but a tip jar fits (open question 1).
- **Privacy:** location is used only to get the forecast and is never stored
  off the phone. No analytics. The privacy label should be close to Skate's
  "Data Not Collected", but check how Apple wants WeatherKit's location use
  declared before submitting.
- **Docs:** this file plus a `BACKLOG.md` decision log once building starts, and
  `docs/` for the support and privacy pages (GitHub Pages), same as Skate.

---

## 8. Backlog

In rough order:

1. **Calendar:** see runs and races on a month view; the journal already holds
   the data.
2. **Running goals:** weekly or monthly distance, a race time goal, streaks,
   with pixel progress bars.
3. **Personalized training program:** pick a race from the journal, get a plan
   that counts down to it, built from the user's pace and experience.
4. **Use my races** for the pace estimates (5.2 feeds 4.4).
5. **Best time to run today:** score each hour against the ideal temperature.
6. **Learn from swaps and logged outfits** to tune the user's hot/cold offset.
7. **Race morning reminder** with the race-day forecast and outfit (needs
   notifications).
8. **Widgets:** today's outfit on the home screen and lock screen; race
   countdown.
9. **Apple Health / Strava import** to fill the journal automatically.
10. **iCloud sync and export** (CSV or JSON) of the journal.
11. **Apple Watch** glance of what to wear.
12. **More tools:** split calculator, treadmill incline converter, VO2max /
    training zones, shoe mileage tracker (pairs well with the journal).

---

## 9. Name

Your options, quickly:

- **8-bit Runs.** Short and clear about the style. The catch: "the runs" is
  slang for an upset stomach, and runners make that joke more than most. It also
  sounds like a game rather than a tool.
- **Retro Runner.** Friendly, but it's the kind of name endless-runner games
  use, so App Store search would bury it among games.
- **8-bit Runner.** Same problem as Retro Runner: reads as a game.
- **Runner Tools.** Says what it does and searches well, but it's bland and
  doesn't hint at the art, which is the thing that makes it different.

**Recommendation:** pair a fun short name with a descriptive subtitle, the way
Skate is "Skate: Tuesday Games". The App Store gives 30 characters for the name
and 30 for the subtitle, and both count for search. For example:

- **Pixel Pace** · "Runner tools: wear, pace, log" (my pick: says pixel and
  running in two words, and pace is a word every runner searches)
- **Bit Run** · "Retro runner tools"
- **Run Kit** · "8-bit tools for runners"
- **Start Line** · "8-bit runner tools"
- **Tuesday Run Club** · "Runner tools" (ties to Tuesday Games, and lots of run
  clubs meet on Tuesdays)

I haven't checked which of these are free on the App Store, Google Play or as
domains. Worth a search before you settle.

---

## 10. Open questions

1. **Tip jar or completely free?** The other apps have one; it costs nothing to
   the user who ignores it.
2. **Name:** see section 9.
3. **iOS version:** 17 and later is assumed (modern SwiftUI). Skate is 16.
4. **Android weather:** a tiny token server so Android can use WeatherKit too,
   or another weather provider on Android only?
5. **Wear thresholds:** are the table and the defaults in 3.5 and 3.6 close to
   how you dress? You're the first test user.
6. **Pace or speed input and estimates:** when the user enters a pace (not a
   race time), should estimates treat it as their 5K pace, or hide the estimates
   until a race time is entered?
7. **Fonts for user text:** draw a full pixel font (upper and lower case,
   punctuation) or show notes and race names in a system font?
8. **Journal backup:** is "saved on this phone only" OK for v1, or is iCloud
   sync needed at launch? Losing a race history would hurt.
9. **Avatar cast:** how many base runners, and should Angie appear as a running
   buddy?
10. **Sounds:** on or off by default?
11. **Weather forecast range:** 7 days ahead for Wear, or just the next 48
    hours?
12. **Distance on journal entries:** v1 has no GPS tracking. Is manual entry
    enough for now?
