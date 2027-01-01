# Time to Banana: v1 requirements

Draft, 2026-11-30. Updated the same day with Chris's answers to both rounds of
open questions.

**Time to Banana: Runner Tools** (TTB for short).

A free, 8-bit runner support app for iPhone, then Android. It is a small box of
tools that each do one job well and look like they came out of an NES cartridge.
v1 ships three tools: **What to Wear**, **Pace Calculator** and **Run Journal**.

Where this doc says "default" or "guess", it filled a gap you didn't specify.
Change anything freely. The decisions so far and the questions still open are
at the end.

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

- **Platform:** iPhone first, **iOS 17 and later** (decided). iPad runs it as an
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
  App" permission, only when the Wear tab first opens. It uses the precise
  spot (about 100 m) so the forecast and label match the part of town the
  runner is in, shown as neighborhood and ZIP ("SELLWOOD 97202"). If only
  approximate location is allowed, it asks once a session for the precise
  spot; said no, it uses the town ("PORTLAND, OR"). The location is found again
  when it's over five minutes old, on pull to refresh, and whenever the runner
  picks CURRENT LOCATION.
- **If location is denied or unavailable:** the screen asks the user to search
  for a city. Nothing breaks.
- **Change location:** search by city or postal code. The last 5 places searched
  are kept as quick picks, and the user can star favorites (a guess). "Current
  location" is always the first choice.
- **Change time:** "NOW" by default. The user can pick **any date and time
  up to 10 days ahead** (decided), in 15-minute steps (7:00, 7:15...) so
  it's quick to land on, and the app gets the weather for that moment. The
  place and time sit side by side when they fit and stack when they don't,
  so a time like "TOMORROW 7:15 AM" never breaks across lines. Picking a different place and time together covers "what do I wear
  for my race in Boston on Sunday at 7 AM". See 3.3.1.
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
- **Source on Android:** WeatherKit's REST API, with tokens from a **small token
  server** we run (decided). The server signs short-lived WeatherKit tokens, and
  also holds the keys for the long-range sources in 3.3.1, so no key ships in
  either app. It stores nothing about users and logs no locations. Keep the
  weather fetch behind one small interface so the rest of the app doesn't care
  where the data came from.
- **Caching:** keep a forecast for 30 minutes per place, so flipping between
  tabs doesn't call the service again.

### 3.3.1 Dates more than a week out

Yes, it's possible, with a caveat the screen should be honest about.

| How far out | Where it comes from | What the screen says |
| --- | --- | --- |
| Now to 10 days | WeatherKit hourly forecast | The forecast, as today |
| 11 to 45 days | AccuWeather's long-range daily forecast, through our token server | "LONG-RANGE FORECAST: COULD CHANGE A LOT" |
| Beyond 45 days | Typical weather for that place and date, from historical averages | "TYPICAL WEATHER FOR THIS DATE" |

What the sources offer (checked 2026-11-30):

- **Apple WeatherKit:** a 10-day forecast. It also has daily statistics,
  historical averages for each day of the year built from decades of records,
  but only from 30 days back to 10 days ahead, and only on iOS 18, so it doesn't
  cover far-off dates for us.
- **AccuWeather:** daily forecasts of 1, 5, 10, 15, 25, 45 and 90 days, and
  hourly up to 15 days. This is the "months out" forecast you've seen. Its docs
  don't say which plans include the long ranges, so check the price before we
  commit (open question 13). The key would live on the token server, never in
  the app.
- **Visual Crossing:** a 15-day forecast, plus historical averages ("typical
  weather") from 30 years of data for any date. A good fallback for the
  "beyond 45 days" row, and also works through the token server.

Why the 45-day cutoff (a guess, easy to change): forecasts lose most of their
skill after about two weeks, so a day-60 "forecast" is close to the long-term
average anyway. Showing typical weather past 45 days says the same thing more
honestly. AccuWeather's 90-day range could replace that row if you'd rather.

For a day-level forecast or typical weather, there's no hourly detail, so the
app estimates the chosen hour from the day's low and high (cool in the
morning, warmest mid-afternoon) and says "ESTIMATED FOR 7 AM". A race more than
10 days out gets a "CHECK AGAIN CLOSER TO RACE DAY" nudge on its journal card.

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

   Chris has OK'd this table and the defaults in 3.6 as the starting point.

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

- **Body:** **six default runners** to start from (decided), with a mix of
  looks. Each can then be changed: **skin tone** (at least six), **hair style**
  (at least six, including a ponytail that bounces) and **hair color**.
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
- **Running buddy** (decided): a dog who runs with the avatar on the Wear screen,
  the journal's race cards and the TTB screens. **Angie is the default**, drawn
  as in Skate. The user can pick from **10 dogs** in all (Angie and nine more), or
  none. Each dog has a bandana in a color the user picks, and gets weather gear
  too where it's funny and cheap: a little coat in the cold, a raincoat in the
  rain. Suggested nine (swap freely): corgi, dachshund, golden retriever, black
  lab, pug, husky, border collie, greyhound and a scruffy mutt.
- The avatar also shows up small on the Journal's race cards and the ME button.

---

### 3.8 Best time to run

Added 2027-01-01 (Chris). A panel on the Wear tab, under the weather, gives the
best time to run on the day being shown, with a bar for each hour. Tapping the
time dresses the runner for it. Once today has no time left, it shows tomorrow.

- **Each hour** starts at 100 and loses points for being far from the ideal
  running temperature (feels like; heat costs more than cold), rain, wind, high
  dew point, strong sun and darkness. Temperature and rain count most.
- **The window** scores half its average and half its worst hour, so one
  downpour isn't averaged away. Near ties go to the earliest.
- **Thunderstorms** are never suggested.
- **A bad day says so:** "LEAST BAD TIME TO RUN", with the main reason.
- **Settings on ME:** run length (30 minutes to 3 hours, default 1 hour), the
  hours they'd run (default 5 AM to 9 PM), and DON'T MIND, PREFER NOT (default)
  or NEVER for rain and snow, wind, and the dark.
- **Reminder:** REMIND ME 15 MIN BEFORE sets one alert on the phone (a local
  notification, no server). It asks to send notifications on the first tap. If
  the best time changes afterward, the reminder stays put and the panel offers
  to move it. Only one is set at a time.
- **Time zones:** a picked city uses its own clock. Changing city keeps the
  time on the clock, and a race's start time is the time at the race.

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
| 50K, 50 mile, 100K and 100 mile times | h:mm:ss |
| 200 mile time | h:mm:ss (hours can pass 100) |

- Times use a number pad, with the colons filled in as you type (typing `2215`
  reads as 22:15).
- Half marathon times and longer need hours, so the time field grows to h:mm:ss
  for those, and for anything over 59:59.
- mph and km/h aren't times, so the field switches to a decimal number pad.
- Nonsense (a 5K in 4 minutes, a 3-hour mile) shows a gentle pixel "HMM?"
  instead of numbers.

### 4.3 Conversions

At the input's own pace, show every other choice in the dropdown: pace per mile,
pace per km, mph, km/h, and the finish times for 400 m, 1 mile, 5K, 10K, half,
marathon, 50K, 50 miles, 100K, 100 miles and 200 miles. The row matching the input is highlighted. These are straight math:
same pace, any distance.

### 4.4 Estimates

The conversions above already show every finish time at the same pace, so the
estimates are **real predictions: longer races are slower** (decided
2026-11-30, replacing the earlier even-pace default). There is no toggle.

- **From a race time** (400 m up to 200 miles): predict the
  other race distances from it.
- **From a pace or speed:** treat it as a 5K race pace ("IF YOU CAN RACE A 5K AT
  THIS PACE") and predict the other distances from that 5K.
- **Riegel's formula**, the standard race predictor: `T2 = T1 × (D2 / D1) ^ k`,
  with k = **1.06** by default. A 22:00 5K predicts about 45:52 for 10K,
  1:41:12 for the half and 3:31:00 for the marathon. Checked against Chris's
  pace chart: from an 8:00 mile, k = 1.06 gives 26:37 / 55:30 / 2:02:19 /
  4:14:28 against the chart's 27:00 / 55:50 / 2:05:00 / 4:15:00, all within 3%.
- **Editable ratio:** the "fatigue factor" k is a slider on ME from 1.00 (even
  pace) to 1.15, labeled from "machine" to "I fade".
- **Personal settings that tune it** (a guess at what's reasonable in v1):
  - **Experience:** new, regular, or seasoned. Sets k to 1.08, 1.06 or 1.05
    unless the user moved the slider themselves.
  - **Use my races** (v1.1): once the journal has two race results at different
    distances, offer to fit k to them: "BASED ON YOUR 10K AND HALF".
- Each estimate shows its pace too ("3:31:00 · 8:03/MI").
- A one-line note under the estimates: "ESTIMATES ASSUME YOU TRAINED FOR THE
  DISTANCE." Marathon predictions from a 5K are optimistic for people who
  haven't done the long runs; k > 1.06 is the honest fix and the note says so.
- **Ultras** (added 2026-12-25) use the same formula and k. Riegel fitted it to
  races up to about four hours, so past the marathon it runs optimistic; a second
  note calls those times a best case (flat ground, no long stops or sleep).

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
- **TTB, time to banana** (optional, mm:ss, a guess that fits the name): how
  long from the finish line to a banana. Shown with the pixel banana on the
  race card. Low is good.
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

### 5.3.1 Personal records (Chris, 2026-11-30)

- The best **mile, 5K, 10K, half and marathon**, in a PERSONAL RECORDS panel at
  the top of the journal. Tap one to open the run or race that set it. A record
  from the last week says NEW!
- **What counts:** finished race results at their distance, and runs within 2%
  of a standard distance, scaled to the exact distance (a GPS "5K" is rarely
  exactly 5,000 m). DNF, DNS and impossible times never count.
- The entry holding a record shows a pixel medal and "5K PR".
- **A new PR** gets its own celebration after saving: NEW PR!, a bobbing pixel
  medal, the time, and the race-day fanfare.
- **Pace calculator:** START FROM MY PR fills the input with any record.

### 5.4 Saving

- Everything is saved on the device as a JSON file in the app's support folder
  (a guess: easy to read from both Swift and Kotlin, easy to export later).
  Settings and the avatar go in UserDefaults, like Skate.
- Saved field names are part of users' data. Never rename them once shipped
  (same rule as Skate).
- **On device only** in v1 (decided): no iCloud sync. Deleting the app deletes
  the journal; the App Store listing and the ME screen should say so.
- **Runs come in from Apple Health** (decided 2026-11-30, moved up from the
  backlog). See 5.5. Entries can still be added by hand.

### 5.5 Apple Health import

- **What:** every running workout in Apple Health becomes a journal entry
  (date and time, distance, duration), ready for the runner's title, notes and
  feeling. Anything that saves runs to Health counts: Apple Watch, Garmin
  Connect, Strava, Nike Run Club, COROS, Polar and others. Garmin users who
  don't sync to Health can turn it on in Garmin Connect, so no separate Garmin
  or Strava integration is needed for now.
- **Turning it on:** an IMPORT MY RUNS button at the top of the journal (until
  there's something in it) and on ME. Health asks for read access to workouts
  and walking + running distance, and how far back to share. Read only: the app
  never writes to Health.
- **Automatic:** after that it keeps up by itself. An observer with background
  delivery wakes the app when Health gets a new workout (needs Background App
  Refresh on), and the app also syncs each time it opens. An anchored query
  fetches only what changed. SYNC NOW is there too.
- **No duplicates:** each entry keeps its Health workout ID. Syncing again
  updates the numbers and keeps the runner's title, notes and feeling. A run
  typed in by hand on the same day with about the same distance (within 10%) is
  linked instead of duplicated. Races are never linked to imported runs.
- **Shows** a small heart and "FROM GARMIN CONNECT" (the recording app) on the
  entry.
- **Was it a race?** (Chris, 2026-11-30) Any run, imported or not, has a WAS
  THIS A RACE? choice, answered with one of three YES buttons. If a race is
  already in the journal that day, YES, IT WAS TURKEY TROT fills in its results from the run (finish time, Health link,
  notes) and the separate run goes away. YES, PICK IT FROM MY RACES lists
  every other race not yet linked, closest date first, for a race added on a
  different day; linking moves the race to the run's date. Otherwise YES, ADD IT
  AS A NEW RACE turns
  the run into a finished race: its distance becomes the race distance
  (snapped to 5K, 10K, half or marathon when within 5%) and its time the
  finish time. An imported race can go back with NOT A RACE, JUST A RUN.
- **Everything about the run is kept** (Chris, 2026-11-30): the GPS route, the
  distance as it built up, heart rate, cadence, power, speed, stride,
  vertical oscillation, ground contact time, energy and the workout's metadata,
  one file per run on the phone, so later versions can show more. Runs imported
  earlier get their details fetched on the next sync. Health asks once for the
  extra data types.
- **Run page:** tapping an imported run opens it: an 8-bit map (Apple's map
  shrunk and squeezed into the palette) with the route, distance, time, pace,
  climb, heart rate, cadence and energy, best efforts, mile or km splits with
  bars and heart rate, pixel charts of pace, heart rate and elevation, running
  form numbers, and ALL THE DATA. EDIT opens the usual editor.
- **Best efforts count as PRs:** the fastest mile, 5K, 10K, half or marathon
  anywhere inside a longer run, from the distance samples, like Strava.
- **Replay** (redesigned with Chris, 2026-11-30): the 8-bit map fills the
  screen, the route drawing itself behind a moving dot, the rest of it faint
  ahead. The map itself is Apple's, clear and readable;
  the route, dot and markers over it are 8-bit. A side-scroller window at the bottom left shows the runner side on,
  running right just behind their dog, over ground that follows the real
  grade (smoothed, and drawn four times as steep so a gentle 3% rise and a
  12% climb look different), with the grade in the map's bottom-right corner ("FLAT", "4% UP",
  "9% DOWN"), past a flag at each mile or km to a checkered finish. At each
  stop (the watch's pauses, or 20 seconds or more of barely moving), the
  runner jogs in place, spins twice and jogs facing you: one 2.4-second
  routine however long the stop was, then the replay carries on past it. The scenery
  follows where the run went: trees, benches and a fence in a park; a river and
  railing by the water; houses, trees and a picket fence in town (the
  default for any built-up place); two- to four-story shops with awnings on a
  main street; towers only where the map shows buildings packed solid over a
  wide area; fields, fences, hay and a barn in the open. The HUD
  shows distance, time, pace, heart rate and the kind of place. About 30
  seconds a run, with play, pause and a scrubber.
- **Replay music:** with sound on, an 8-bit pop punk song plays, written in
  code like Skate's level music. Two songs each for short, medium and long
  runs and races, taken in turn and in a new key each time round, so replays
  in a row differ. Short runs get the fastest songs; long runs lift a key for
  the last chorus; races open with a fanfare and lift into the last chorus. A coin ding marks every mile or km flag. A SOUND button in the
  replay flips the app's sound setting.
- **How the scenery is chosen, privately:** from the colors of Apple's map
  around each point (green parks, blue water, gray buildings, white streets),
  worked out on the phone. The only thing sent anywhere is the map area,
  to Apple, the same as any map in the app; the route itself never leaves the
  phone. OpenStreetMap land-use data (Overpass) would be richer but would mean
  sending the route to a third party, so it isn't used.
- **Privacy:** Health data stays on the phone; nothing is collected.
- **Android:** Health Connect later, the same way.
- **Walks, hikes and rides** come in too, with their own replays, music and
  records: see section 11.

---

## 6. Art, sound and feel

Match Skate. That means:

- **Same palette** (Skate's `Palette` and `ColorChoice` colors), **same 5x7
  `PixelFont`** and 3x5 `SignFont`, the same drop-shadowed pixel text and pixel
  buttons.
- **All art drawn in code** from text sprites, no image files except the app
  icon, which a script draws. Scaled up by whole numbers with nearest-neighbour
  filtering so it stays crisp.
- **A full pixel font for everything** (decided), including user text like
  notes and race names. Skate's 5x7 font is caps only with just the characters
  it needs, so this app draws a fuller one: upper and lower case, digits, and
  common punctuation and symbols (`:`, `.`, `,`, `/`, `°`, `%`, `+`, `-`, `?`, `!`,
  `'`, `"`, `&`, `#`, `@`, `(`, `)`), plus accented Latin letters for place and
  race names. If it isn't readable enough at small sizes or for long notes, fall
  back to the system font for those. Any character the pixel font doesn't have
  draws in the system font rather than as `?`.
- **New art to draw:** every clothing item in 3.4 (as an icon and on the
  avatar), the six runners and their hair, the 10 dogs and their bandanas and
  gear, weather skies (sun, cloud, rain, snow, fog, wind, night with stars),
  icons for the tabs, the thermometer, the five feeling faces, the trophy, the
  race bib, the banana logo (6.1) and the app icon.

### 6.1 The TTB banana logo

An 8-bit banana, in the same palette and outline style as Skate's art, with
**TTB** across it in pixel letters. Starting idea (a guess):

- A ripe yellow banana (`Palette.yellow`, with `Palette.gold` for shading and a
  brown tip and stem), curved like a smile, slightly tilted.
- "TTB" in bold black pixel capitals with a white drop shadow, set across the
  middle of the banana.
- Optional: a tiny finish-line checker strip or a stopwatch hand behind it, if
  it still reads at small sizes.
- Used as the **app icon** (drawn by a script, light, dark and tinted, like
  Skate's `make_icon.swift`), on the launch screen, on the About screen and in
  the store listings.
- **Sound:** **off by default** (decided), with a switch on ME. When on, every
  action has an 8-bit sound, generated in code like Skate's `Sounds.swift`: taps,
  tab changes, dropdown clicks, toggles, typing digits, swapping a clothing item,
  saving an entry, deleting, a dog bark when picking a buddy, a race-added
  jingle, a countdown blip, a race-day fanfare, and a goal-beaten jingle with
  the trophy. It follows the silent switch and doesn't stop the user's music. No
  background music in v1.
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
- **Bundle ID:** `com.tuesdaygames.timetobanana` (a guess from the name).
- **Tip jar** (decided): yes, like Skate and the other Tuesday Games apps. Three
  consumable tips (small, medium, large, Skate's prices of $0.99, $2.99 and
  $4.99), StoreKit 2 on iOS and Google Play Billing on Android. Quieter than
  Skate's: a button on the ME screen and the About screen, plus a thank-you
  line after adding race results. Product IDs can't be renamed once created, so
  pick them carefully when the app record exists.
- **Token server** (decided): see 3.3. Small and stateless: one AWS Lambda on
  Chris's AWS account. Needed for the Android version.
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
5. **Best time to run today:** done, see 3.8. Later: a widget.
6. **Learn from swaps and logged outfits** to tune the user's hot/cold offset.
7. **Race morning reminder** with the race-day forecast and outfit (needs
   notifications).
8. **Widgets:** today's outfit on the home screen and lock screen; race
   countdown.
9. **Health Connect import on Android**, like the Apple Health import in 5.5
   (done on iOS). Strava directly, maybe, for people who don't sync to Health.
10. **TTB leaderboard:** your lowest Times to Banana across races, and a
    "best banana" badge.
11. **iCloud sync and export** (CSV or JSON) of the journal.
12. **Apple Watch** glance of what to wear.
13. **More tools:** split calculator, treadmill incline converter, VO2max /
    training zones, shoe mileage tracker (pairs well with the journal).

---

## 9. Name

**Time to Banana: Runner Tools** (decided). "Time to Banana" is the name and
"Runner Tools" the subtitle, which gives search the plain words while the name
gives the personality. Short form: **TTB**.

### The story behind the name

For the About screen, the App Store description and the website. A draft:

> **What's a Time to Banana?**
> It's how we rate a race. Forget the medal and the T-shirt: when you cross the
> finish line, how long does it take to get your hands on a banana? A great race
> has the bananas waiting right past the timing mat. A bad one sends you on a
> hunt through the crowd. Low TTB, good race.
>
> Time to Banana is a box of free tools to help you get to that next finish
> line, and the banana after it: what to wear, a pace calculator, and a journal
> for your races.

Before submitting, search the App Store and Google Play for "Time to Banana"
and "TTB" to check nobody else uses them for a running app, and check the
domain.

---

## 11. Walks, hikes and rides (Chris, 2026-12-11)

The app grows from runs to four activities: **run, walk, hike and bike**, each
also indoors (treadmill or stationary bike). Walks, hikes and rides come in
together in one release. Lines marked *(a guess)* are open to change.

### 11.1 The journal

- Every entry gets an **activity** (run, walk, hike, bike) and an **indoor**
  flag. Saved as new optional fields, so a missing activity means run and
  older journals load unchanged. As always, the saved names never change once
  shipped.
- The list shows a small pixel icon for each activity, with ALL / RUN / WALK /
  HIKE / BIKE filter chips at the top *(a guess)*.
- **Anything can be a race**: a walk 5K, a hike race, a bike race or a century
  ride. Runs keep the 5K, 10K, half and marathon choices; the other activities
  use custom distances *(a guess)*. WAS THIS A RACE? works the same for all
  four, and a race's activity picks its outfit, replay and music.

### 11.2 Apple Health import

- Imports running, walking, hiking and cycling workouts. Indoor ones are
  recognized from the workout's indoor flag: treadmill runs and walks, and
  stationary bike rides.
- **Walks under half a mile are skipped**, even ones started by hand on the
  watch, so short walks don't flood the journal. (The watch's "it looks like
  you're walking" prompts only save a workout if you accept them, so this
  floor is the main filter.)
- A switch for each of walks, hikes and rides on ME, all on by default *(a
  guess)*.
- **Only the past 12 months by default** (Chris, 2026-12-11, after his first
  sync had 2,007 workouts to read). "Past 12 months", counted back from today,
  so nobody takes it for the calendar year. An ALL TIME switch on ME brings in
  everything; turning it on reads Health from the start again. Workouts
  already in the journal stay when it's off.
- Rides read Health's cycling distance, speed, power and cadence, so Health
  asks once more for those types. Walks and hikes use the walking and running
  distance already read.
- IMPORT MY RUNS becomes IMPORT MY WORKOUTS; the permission text and privacy
  page say walks, hikes and rides too.
- **Android:** Health Connect has the same exercise types (walking, hiking,
  biking, stationary biking, treadmill running).

### 11.3 Records

- The PERSONAL RECORDS panel gets a filter button at the top to switch it
  between run, walk, hike and bike. Records never mix activities.
- **Run:** as now. **Walk:** fastest mile, 5K and 10K, and the longest walk
  *(a guess)*. **Bike:** fastest 10 mi, 20K, 40K and 100K, and the longest ride
  *(a guess)*. **Hike:** longest hike, most climb and highest point; no speed
  records.
- Best efforts inside a longer workout count only for that activity.

### 11.4 Run page (the workout page)

- **Walk:** like a run, with pace. Running form numbers hide.
- **Hike:** elevation gain and the elevation chart lead, next to distance;
  time is shown, pace is played down (small, near the bottom).
- **Bike:** speed in mph or km/h instead of pace, cadence in rpm, power if
  recorded. Mile or km splits as for runs.
- The units setting carries over: pace for runs and walks, speed for bikes.

### 11.5 Replay

The map, HUD, scrubber and stop rule stay the same. What changes is the
side-scroller window:

- **Walker:** a new side-on sprite with a heel-first stride, a small arm
  swing and no bounce. The dog comes along. At a stop they stand and look
  around instead of spinning.
- **Hiker:** a new sprite with a pack and poles, in a more dramatic version of
  the terrain the map shows: tall pines in woods, boulders and meadow in the
  open, a lake with mountains behind near water, and a far mountain skyline,
  on a dirt trail. The ground is drawn steeper than for runs *(a guess: six
  times the real grade instead of four)*. The dog comes along.
- **Cyclist:** a new bike and rider. **The lean follows the speed:** sitting
  up on an easy spin, bent over more as it gets faster, tucked at the top
  *(a guess: three postures, around 12 and 20 mph)*. Pedals turn with the
  cadence when Health has it, else with the speed. **Helmet always on.** No
  dog on rides for now. At a stop, the rider puts a foot down.
- **Indoors:** a gym scene. Treadmill runs and walks show you on a treadmill
  with the belt moving; your dog is on its own treadmill next to you.
  Stationary rides show you on a gym bike, no dog. With no route there's no
  map, so the gym fills the replay with the HUD over it *(a guess)*.
- **Flags:** one each mile or km, as now, for most workouts. Rides and hikes
  long enough to crowd the 30 seconds space them out *(a guess: every 5 mi or
  km past 20)*.

### 11.6 Music that follows the speed

- **Every replay's music follows the speed as it plays**, runs included,
  replacing the pick-by-length rule in 5.5. Faster stretches are more intense,
  slower ones calmer. Since the whole route is known before playing, the
  soundtrack is still written ahead of time: each bar takes its intensity
  from the speed at that point of the replay, so there's no live engine.
- **Intensity** comes in steps *(a guess: four)*: drums thin to full, the
  bass from long notes to chugging, the lead coming in at the top. It changes
  only at bar lines so it stays musical. Each activity has its own speed bands
  in `Tuning`.
- **Runs:** today's pop punk songs, rearranged into intensity layers.
- **Walks:** new calm songs in major keys, slower (around 100 to 120 bpm),
  soft drums, no palm-muted chugging. They lift gently on brisk stretches.
- **Hikes:** calm like walks *(a guess)*, with intensity from the climb rather
  than the speed, since speed is played down for hikes.
- **Rides:** new songs with the widest range, from easy cruising to flat out.
- Races keep their fanfare. Two songs a kind and a new key each time round, as
  now.

### 11.7 What to Wear

- The home (Wear) tab gets an **activity row**: RUN, WALK, HIKE, BIKE. Runs
  keep the EASY / WORKOUT / LONG / RACE row.
- **Walk:** dress for less extra warmth than a run, because walking makes less
  heat *(a guess: 5 to 10 °F warmer than it feels, not 15 to 20)*.
- **Hike:** asks EASY, MEDIUM or HARD. An easy hike dresses like a walk; harder
  hikes make more heat, so the shift moves toward a run's. Hikes add trail
  shoes or boots, a pack with water, and a spare layer, plus a sun hat when
  it's sunny *(a guess, needs new clothing art)*.
- **Bike:** everyday clothes by default, with only a temperature shift for
  the wind you make *(a guess: dress as for a walk, a little warmer)*. The
  helmet always shows. **Cycling gear** is an option on ME: turn on items like
  shoe covers, bib shorts, a cycling jersey, arm and leg warmers, full-finger
  gloves and a cap under the helmet, and the outfit uses them.
- The pace calculator stays running only.

### 11.8 Still open

- **The app's name.** "Runner Tools" no longer fits. Chris is leaning toward
  something about what to wear or an 8-bit activity tracker; not decided.
- Walk and bike record distances, the posture speeds, intensity bands, the
  hike shifts and the indoor replay are first guesses to try on a phone.

---

## 10. Decisions and open questions

### Decided (2026-11-30)

| # | Question | Decision |
| --- | --- | --- |
| 1 | Tip jar? | Yes (section 7) |
| 2 | Name | Time to Banana: Runner Tools, with a TTB banana logo (sections 6.1 and 9) |
| 3 | iOS version | 17 and later |
| 4 | Android weather | A token server for WeatherKit (section 3.3) |
| 5 | Wear table and defaults | Good as written |
| 6 | Pace or speed input | Same-pace finish times in the conversions; the estimates predict from it as a 5K race pace, slower for longer races (section 4.4, changed 2026-11-30) |
| 7 | Fonts | A full pixel font for everything, with the system font as a fallback (section 6) |
| 8 | Journal backup | On device only |
| 9 | Avatar cast | Six default runners; a running buddy picked from 10 dogs, Angie by default (section 3.7) |
| 10 | Sounds | Off by default, 8-bit sounds for everything (section 6) |
| 11 | Forecast range | Now by default, any date and time allowed; long range as in section 3.3.1 |
| 12 | Journal entries | Manual for now; Apple Health and Health Connect later |

### Still open

13. **AccuWeather's price** for the 45-day forecast (or the 90-day one, if we
    want it instead of typical weather past 45 days). If it's too much, use
    Visual Crossing's typical weather from day 11 on.
14. **Where the token server runs** (for example a Cloudflare Worker or an AWS
    Lambda) and who pays for it. Light use should fit free tiers.
15. **The nine other dogs:** the list in 3.7 is a suggestion.
16. **TTB on race results:** keep the optional field in 5.2?
17. **A new name** now that the app covers walks, hikes and rides (section 11.8).
