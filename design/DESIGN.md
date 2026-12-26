# Cateye Time. Design

Status: 0.3.0 (the always-on row, rainbow eyes and new eye colours) released 26 December 2026; 0.3.1 (pictures and the product page) being released  
Version: 0.3  
Date: 2026-12-26  
Owner: Wacek  
Platform: Garmin Connect IQ watch face, Monkey C  
Repository: https://github.com/wkusnierczyk/garmin-cateye-time

"Cateye Time" is the name (owner, 18 December 2026, issue #37; until then the face was Catpaw Time, a name that now goes to a face of its own, `wkusnierczyk/garmin-apps#69`). This document records what has been decided, what is proposed, and what is open. Proposed values are marked as such; everything else is a decision. The design was worked out on an interactive canvas of mockups (§13); the files in `design/canvas/` are its source and hold the reference arithmetic for everything below.

## Contents

1. [Overview](#1-overview)
2. [Target device](#2-target-device)
3. [Seconds trail](#3-seconds-trail)
4. [Time](#4-time)
5. [Night eyes](#5-night-eyes)
6. [Blinking](#6-blinking)
7. [Wandering variant](#7-wandering-variant)
8. [Variants explored and set aside](#8-variants-explored-and-set-aside)
9. [Drawing on the watch](#9-drawing-on-the-watch)
10. [Always-on mode](#10-always-on-mode)
11. [User settings](#11-user-settings)
12. [Open questions](#12-open-questions)
13. [Mockups](#13-mockups)
14. [Decisions and rationale](#14-decisions-and-rationale)
15. [Proportions](#15-proportions)

## 1. Overview

A cat-themed round face. On a black ground:

- **Seconds** are a trail of small cat paw prints walking clockwise around the rim, one print per second, fading behind the newest one (§3).
- **Hours and minutes** are digits, `H:MM`, below the nose, in the eyes' colour or a light grey (§4), or none, for just the eyes (§4.6).
- **The date**, `Sat 19 Dec`, is above the eyes, in the time's colour (§4.5).
- **Two cat eyes** sit in the centre, shaped after a black cat's eyes in the dark (§5), in amber, green, blue, a rainbow, odd colours, or a colour that follows the sun or the day (§5.5). They blink when the minute or hour changes, and now and then at random (§6).
- A small dim nose sits between and below the eyes.

The current direction is the canvas's variant **F** ("Night eyes"), with the time as digits (owner, 18 December 2026, issue #38): the hour and minute paws it had on the trail until then are gone (§4.4). Variant **G** ("Wandering paws") is a sibling where the seconds roam the face instead of circling the rim (§7).

## 2. Target device

| Device | Display | Notes |
|:--|:--|:--|
| epix 2 Pro 47 mm | AMOLED, round, 416 × 416 px | the owner's watch; all mockup coordinates are in its pixels, centre (208, 208) |

At about 33 mm across, the screen has roughly 12.6 px per mm. The build expresses every size below as a fraction of the face's side ([§15](#15-proportions)), so the layout carries over to every resolution (`docs/devices.md`).

**Other watches (owner, 17 December 2026, issue #7).** The face ships on the AMOLED watches, round and rectangular, and on the round 8-bit MIP ones (19 December 2026):

- **Rectangular screens** (Venu Sq 2 and Sq 2 Music, 320 × 360; Venu X1, 448 × 486; issue #21): the face is a circle and stays one. It is drawn at **96 % of the largest circle that fits**, centred (owner, 18 December 2026, issue #36): 308 px on the Venu Sq 2, with 6 px of black at either side and 26 px above and below; 430 px on the Venu X1, with 9 px at either side and 28 px above and below. The side is 96 % of the screen's width rounded to an even number of pixels, so that the face is centred on whole pixels. The face's side is that circle's diameter, so every fraction below is of 308 or 430 px there, and the artwork is drawn at that size (`resources-rectangle-<W>x<H>/`). The corners stay black: the face is a ring at the rim, and nothing on it belongs in a corner.
  - Why 96 %: in the largest circle that fits, the hour ticks at 3 and 9 o'clock (§3.1) reach the screen's sides. The owner picked 96 % from a mock-up of 100, 96 and 92 %, so that they clear them. At 96 % the ticks at 3 and 9 o'clock stand 6 px clear of the sides on the Venu Sq 2 and 10 px on the Venu X1, counting the black columns before the first pixel their smooth edges touch (as drawn, the tips end about 6.7 and 10.4 px in), and nothing the face draws is cut off by the screen.
  - `Layout.RECTANGLE_SCALE` (`source/utils/Layout.mc`) places the face at that side, and `tools/make-artwork.py` draws the rectangles' artwork at it from its own `RECTANGLE_SCALE`; `make artwork` and `make check-artwork` refuse to run if the two differ. Round screens are unchanged.
- **Instinct Crossover AMOLED: out.** Its physical hands pass over the face.
- **MIP screens: in** (owner, 19 December 2026, after a try on a fēnix 7X Solar, issue #22; issue #61): the 19 products with Connect IQ 5.0 or newer, at 218, 240, 260 and 280 px. The colours are the AMOLED ones, snapped by the screen to its 64: the fade bands and its darkest prints turn black, Coral and Amber merge; all accepted. The irises alone have MIP colours of their own (owner, 25 December 2026, issue #71): flat, exact 64-colour values, with no gradient, fibres or shadow, where the AMOLED ones speckled (§5.5). In low power a MIP screen shows the awake face, not the always-on scene (§10). The paws only from 280 px (owner, 19 December 2026, issue #61): at 280 px the prints are about 11 px across, acceptable; on the screens below, 218, 240 and 260 px (Forerunner 255S, 255 and 955; fēnix 7S and 7S Pro; fēnix 7 and 7 Pro, 8 Solar 47 mm, 9 Pro Solar 47 mm), where they would be 8 to 10 px, the seconds paws are off and cannot be turned on (§3, §11).

## 3. Seconds trail

The trail can be turned off with the *Seconds paws* setting (§11; owner, 18 December 2026, issue #41), on by default. On a face narrower than 280 px (the MIP watches at 218, 240 and 260 px, §2) it is always off, and *Seconds paws* leaves the watch's menu with the trail's own settings; the phone keeps them all, doing nothing (owner, 19 December 2026, issue #61). `tools/make-artwork.py` draws no prints for those screens and sets their resource `SecondsPaws` false (`PAWS_SIDE`); `Settings.pawsOnScreen` reads it. Off, no print is drawn; the hour ticks (§3.1), the eyes, the nose and the time stay as they are. The trail's own settings (length, colours) leave the watch's menu while the paws are off, and come back in their places when they are on again (owner, 18 December 2026); the phone's list keeps them, doing nothing until the paws are on, since the phone's settings screen cannot hide one setting on another's value.

With the paws off the build skips the trail's work: the scene (§9) loads no print font and works out neither the 60 places nor the fade, and an awake update draws none of the up to 59 prints, which is most of its drawing. It still updates every second while awake: the system sends those updates, not the face, and the blinks (§6) are whole seconds. What it saves on the watch is not measured yet (issue #10).

### 3.1 Geometry

- 60 slots, one per second, at 6° steps, slot 0 at 12 o'clock, clockwise.
- Track radius R = 180 px. The prints alternate across the track like a walking gait: even slots at R + 5, odd slots at R − 5.
- Each print points along the direction of travel (toes clockwise): rotation = slot × 6° + 90°, then splayed outward by 10° (−10° on the outer foot, +10° on the inner).
- Print size 16 px. The print is drawn from a 24-unit path: a main pad and four toe beans (see `design/canvas/Main.dc.html`).
- **Hour ticks** (owner, 18 December 2026, issue #29; the *Hour ticks* setting, on by default): 12 short radial lines from radius 197.5 to 206.5 px, 9 px long and 3.5 px wide; the one at 12 o'clock from 194.5, 12 px long and 5.5 px wide. Colour `#B8AEA0`, drawn behind the trail. They replace the first build's 5-second dots (3 px at radius 201, 5 px at 12, `#4A4540`), too small and too dark to see on the watch.
  - The size is the owner's pick (18 December 2026), from a mock-up of four: the first mock-up's length (198 to 207, 195 at 12), and wider than built at first (3.5 px rather than 2.5). A first build drew them from 200.5 to 206.5, 6 px long and 2.5 px wide (4 at 12), to touch nothing; the owner preferred them longer and wider.
  - The trail's prints (to about 192) stay clear of the ticks, which start at 194.5, and so do the eyes (to about 156). The minute paw, while there was one, covered a tick's inner end on a 5-minute mark, by the owner's choice (§4.4).
  - 206.5 is the outer end so that the tips stay on the screen: no pixel the tips' smooth edges cover has its centre outside the face's circle, on any supported resolution, round or rectangular (where the face's circle is 96 % of the inscribed one, so the tips stand well inside the screen, §2). Ending at 207, a few faint tip pixels (2 % coverage) at 8, 10 and 11 o'clock lay just outside the 390 px screen (Venu 3S). The mock-up's ends are therefore moved in half a pixel, keeping its lengths.

### 3.2 Fade and length

- The trail has a length of N seconds, a user setting: 15, 30, 45 or 60.
- The newest print (the "leader") is fully opaque. A print of age a (in seconds) has opacity `max(0, 1 − a / (N − 1))`, so the oldest print is fully invisible.
- The trail never resets. At :00 the leader steps onto the slot of the invisible oldest print, so the ring rotates continuously. A 60-second trail starts full, as if the cat had been walking all along.
- The leader may have its own colour (accent). The canvas's current pick makes it the same cream as the trail (`#E9DCCB`).

### 3.3 Notes

- The faint end of the trail (below about 15 % opacity) will likely disappear on AMOLED in daylight; the trail may read as shorter than N. Accepted for now.
- The mockups animate a small "pop" of the newest print. A watch face cannot animate that at 1 redraw per second; drop it on the watch.

## 4. Time

The owner's decision (18 December 2026, issue #38): the hour and minute paws go, and the time is shown as digits. Picked from two mock-ups of places, fonts, sizes and colours (variant N of the second).

### 4.1 Format

- `H:MM`: the hour without a leading zero, the minutes with one, a colon between.
- 24 hours (`0:05`, `23:59`) or 12 (`12:05`, `11:59`, with no AM or PM), as the watch is set (`System.getDeviceSettings().is24Hour`), read once a minute, so a change shows within a minute.

### 4.2 Place, font and size

- **Place:** below the eyes and under the nose, centred across the face; the text's middle (Connect IQ's `TEXT_JUSTIFY_VCENTER`, the middle of the font's line) at 0.72115 of the face's side down, 300 px on the 416 px screen (`Layout.TIME_Y`).
- **Font:** Fredoka Light, a rounded sans serif by The Fredoka Project Authors, under the SIL Open Font License 1.1 (no Reserved Font Name). The typeface is `fonts/Fredoka-VF.ttf`, google/fonts' `ofl/fredoka/Fredoka[wdth,wght].ttf` at commit `9fafeffb0e3e`, unchanged, with its licence as `fonts/OFL-Fredoka.txt`; Light (weight 300, normal width) is its default instance.
- **Size:** 42 points on the 416 px face, the digits about 31 px high and `23:58` about 103 px wide; another face takes the size in proportion to its side, rounded (28 on the 280 px screen, 46 on 454, 31 and 43 on the rectangles' 308 and 430 px faces).
- The digits are proportional, as in the mock-up: a `1` is narrower than a `0`, so the text, centred, shifts by a pixel or two as the minutes change.
- On the watch it is a bitmap font per resolution, `Digits`, drawn by `tools/make-artwork.py` from the typeface (`docs/graphics.md`): only `0` to `9` and the colon.

### 4.3 Colour

The *Time colour* setting (§11):

- **Eyes** (the default): the middle stop of the chosen iris's gradient (§5.5), at the *Intensity*: Soft amber `#F5B42E`, green `#A9CF3E` or blue `#8EC9E8`; Saturated `#FF9A00`, `#7ED600`, `#1FA8FF`. Split takes its right eye's Amber; the rainbows yellow, Soft `#EED64E`, Saturated `#FFE500`; Adaptive and Changing their hue of the moment (issue #71). On MIP the flat colour of §5.5's table, the rainbows' `#FFFF00`.
- **Light grey**: light grey `#9A8F84`, whatever the eyes.

The always-on time follows the setting too, with a lighter grey of its own for Light grey (§10). With the time off (§4.6) the setting stays, as it colours the date (§4.5) and the always-on time.

### 4.4 Before: the hour and minute paws

Until 18 December 2026 the hour and the minute were two larger, coloured paws on the trail, like the hands of an analog watch: the hour paw (1.5 × a print, red by default) at R − 9, moving a slot every 12 minutes; the minute paw (coral) at R + 9; the trail's print under either left out. An *Inner ring* layout put them on a ring of their own at radius 162, inside a trail moved out to R = 186. The settings *Hour colour*, *Minute colour* and *Hour and minute* (the layout) went with them; their properties (`hourColour`, `minuteColour`, `timeMarks`) are no longer declared, and what an older build stored under them is never read. The mock-ups of the paws, `design/canvas/`, are kept.

### 4.5 Date

The owner's pick (19 December 2026, issue #24), from a mock-up of six places (A to F) and four formats, built in the simulator at 416, 280 and the Venu Sq 2's 308 px: place A, format `Sat 19 Dec`. Planned since 17 December 2026; it came in 0.2.0, after the MIP screens (issue #61) and the wake blink (issue #23). Then larger (20 December 2026, issue #68): the owner's pick D of six sizes and weights (A to F), from real simulator builds, Fredoka Medium at 30 points and moved up 6 px at 416, where the first build had Regular at 22 points, its capitals 15 px tall, at 118 px.

- **Place:** above the eyes, on the forehead, centred across the face; the capitals' middle at 0.26923 of the face's side down, 112 px on the 416 px screen (`Layout.DATE_Y`), and in proportion on every other face, the MIP ones and the rectangles' included (59 px at 218, 75 at 280, 109 on the Venu Sq 2's 360 px screen, its face's square 26 px down).
- **Format:** `Sat 19 Dec`: the weekday, the day of the month without a leading zero, the month, in mixed case. English abbreviations whatever the watch's language: the font holds their letters alone (`Clock.date`, `Clock.WEEKDAYS`, `Clock.MONTHS`).
- **Font:** Fredoka Medium (weight 500 of §4.2's typeface, as always-on's digits, §10), 30 points on the 416 px face, its capitals 21 px tall, in proportion to the face's side elsewhere, rounded (16 at 218, 20 at 280, 34 at 466, 22 and 31 on the rectangles' 308 and 430 px faces). On the watch the bitmap font `Date`, drawn by `tools/make-artwork.py` with only the glyphs the dates need, the 27 letters of the abbreviations, the digits and the space; its line is cut about the capitals' middle, so that the face, drawing it `TEXT_JUSTIFY_VCENTER`, centres the capitals on the point whatever the descenders (`May`, `Aug`, `Sep`).
- **Colour:** the time's, as *Time colour* sets it (§4.3): the eyes' or the light grey.
- **Setting:** *Date*, on or off, on by default, on the phone and on the watch (§11). Off, the date's font is not loaded.
- **Always-on:** none; always-on stays the eyes and the time (§10). On MIP, low power shows the awake face (§10), and the date with it.
- **Clearance:** the box of every date's ink is 172 px wide at most at 416 (`Wed 22 May`; `Wed 30 May` on every other face). `make check-date` (`tools/check-date.py`) lays out every date the face can write on every resolution, in the box of their ink a pixel larger each way, and fails if it comes within 7 % of the face's side of the eyes wide open, the seconds prints or the hour ticks, or if a date has a character the font lacks. On the box, at 416 px: 34 px to the eyes, 30 to the trail, 63 to the ticks, the least in proportion of every face (7.3 %; the limit 29.1); at 218 px, without the trail, 17 px to the eyes (the limit 15.3). The first, smaller date had 8 % and, at 416, 42 px to the eyes and 51 to the trail (issue #24); the larger one keeps to 7 % (issue #68).
- **Midnight:** `Face` writes the date once a minute, from `Gregorian.info` (`Now.today`), and draws the same text in between. The minute is counted from the epoch (`Now.seconds`), so midnight, which starts a minute, writes the new date at the first update after it, and the same time of day a day later is a new minute too. Awake that is the 0:00:00 update; on MIP in low power, the update at 0:00. The capture build answers `Now.today` from its frozen moment, so the store images show a fixed date, `Fri 18 Dec`.

### 4.6 Turning the time off

The owner's decision (20 December 2026, issue #66): the face can show just the eyes. In 0.2.0, after the date.

- **Setting:** *Time*, on or off, on by default, on the phone and on the watch, right after *Time colour* (§11).
- **Off:** the awake face draws no digits under the nose, and the `Digits` font is not loaded; the eyes, the nose, the ticks, the trail and the date (§4.5) are drawn as before. *Time colour* stays, for the date and the always-on time.
- **Always-on:** on AMOLED the always-on time stays whatever the setting: with the eyes it is the whole always-on face (§10), with fonts of its own. On MIP, low power is the awake face (§10), so the digits are off there too.

## 5. Night eyes

### 5.1 Shape

Traced from a photo of a black cat's eyes at night. Each eye is asymmetric in both directions:

- **Top and bottom:** the upper lid is a flatter line sloping down toward the nose; the lower lid is a fuller, rounder curve.
- **Inner and outer:** the inner corner (by the nose) is lower and pointed; the outer corner is higher and rounded.

The right eye's outline, in a 120 × 80 box centred on (0, 0), inner corner to the left:

```
M-54 14 C-34 -12 10 -34 38 -31 C48 -30 55 -22 54 -12 C54 18 24 36 -2 34 C-24 32 -42 24 -54 14 Z
```

The left eye is its exact horizontal mirror. A 2.5 px black outline is drawn along the edge.

### 5.2 Placement (settings, current picks)

| Setting | Range | Default in mockup | Current pick |
|:--|:--|:--|:--|
| size (scale) | 0.80 to 1.25 | 1.00 | 1.05 |
| gap (centre to centre) | 150 to 230 px | 184 | 182 |
| eye height (centre y) | 160 to 240 px | 196 | 194 |
| tilt (extra, per eye, mirrored) | −12° to 12° | 0° | −3° |

At size 1.00 the eye is about 108 px wide. These are design levers, probably fixed in the build rather than exposed as watch settings (§12).

### 5.3 Openness

How open the eye is, as a vertical scale of the eye outline used both as the clip and the outline. The iris and pupil are not scaled, so a sleepy eye looks covered by lids, not squashed.

| Value | Scale |
|:--|:--|
| Sleepy | 0.50 |
| Relaxed | 0.72 |
| Alert | 1.00 |
| Wide (current pick) | 1.15 |

### 5.4 Pupil

A vertical slit with its top under the upper lid, centred at x = −2, from y = −38 down. Width w per setting:

| Value | Shape |
|:--|:--|
| Slit | lens, w = 2.5 |
| Narrow | lens, w = 5 |
| Medium (current pick) | lens, w = 9 |
| Wide | round, radius 28, centre (−2, −3): a scared cat's dilated pupil |

The lens path for width w (from the mockup):

```
M-2 -38 C(-2+w) -24 (-2+1.2w) (-8+0.3w) -2 (6+0.6w) C(-2-1.2w) (-8+0.3w) (-2-w) -24 -2 -38 Z
```

### 5.5 Iris

*Eye colour* (§11): Amber, Green or Blue, as the first build had them; and since issue #71 (owner, 25 December 2026, three rounds of mock-ups) Red pupil rainbow, Violet pupil rainbow, Split, Adaptive and Changing. *Intensity*, Soft (the default, the first build's look) or Saturated, applies to every one of them.

- **A one-hue iris:** a radial gradient centred at (−2, −8), radius 62, three stops (0, 0.5, 1), inner, middle, rim. The middle is the Time colour (§4.3) and the always-on eyes' fill (§10). Soft Amber, Green and Blue are the first build's stops, unchanged; Saturated are the owner's round 3 (clearly more vivid: round 2's raised chroma differed too little); the other hues' stops are their middle with 55 % white inside and 50 % black at the rim, as mocked:

| Hue | Soft (inner, middle, rim) | Saturated | MIP |
|:--|:--|:--|:--|
| Red | `#F7C9C0` `#EE8672` `#774339` | `#FF9B9B` `#FF2020` `#801010` | `#FF0000` |
| Amber | `#FFE27A` `#F5B42E` `#B8650F` | `#FFE03A` `#FF9A00` `#8C3800` | `#FFAA00` |
| Yellow | `#F7EDAF` `#EED64E` `#776B27` | `#FFF38C` `#FFE500` `#807300` | `#FFFF00` |
| Green | `#EEF7A6` `#A9CF3E` `#4E7A12` | `#EAFF4A` `#7ED600` `#2B5E00` | `#55FF00` |
| Blue | `#DDF3FF` `#8EC9E8` `#2F6E96` | `#B5F0FF` `#1FA8FF` `#00427F` | `#00AAFF` |
| Violet | `#DBCEEF` `#B093DC` `#584A6E` | `#D2A1FF` `#9A2EFF` `#4D1780` | `#AA00FF` |
| Pink | `#F5D2E4` `#E99AC2` `#754D61` | `#FFA8D3` `#FF3D9E` `#801F4F` | `#FF55AA` |

- **Amber, Green, Blue:** their hue, both eyes. **Split:** odd eyes, Blue on the left and Amber on the right.
- **The rainbows:** six bands, red, orange, yellow, green, blue, violet, Soft `#EE8672` `#F5B42E` `#EED64E` `#A9CF3E` `#8EC9E8` `#B093DC`, Saturated `#FF2020` `#FF8C00` `#FFE500` `#22C83A` `#1E6CFF` `#9A2EFF`, from the pupil's edge (0) to the wide-open eye's rim (1), each band's colour pure at its middle and blended in OKLab between, a little lighter by the pupil and darker at the rim (18 % white at the pupil, 30 % black at the rim), the fibres and the lid's shadow over them. Named by the band against the pupil: *Red pupil rainbow* runs red to violet outward, *Violet pupil rainbow* the other way, violet to red: mocked as *Blue pupil rainbow*, it was renamed by the owner, as violet is the band against the pupil (25 December 2026). `make check` (`tools/check-irises.py`) holds the pixels touching the pupil's edge to the name, at every resolution, openness, pupil and intensity. The bands run from the pupil's own edge, so the named band is against the pupil at every openness and pupil: a rainbow iris is a bitmap per pupil (round 2 found rings about the iris's centre left red and orange hidden under the wide pupil).
- **Adaptive:** one hue at a time, following the sun: violet at night, from an hour after sunset to an hour before sunrise; red for the two hours around sunrise and around sunset; the day between in seven equal parts, orange (Amber), yellow, green, blue at midday, green, yellow, orange. Sunrise and sunset are the watch's own, from its last known position (`Position.getInfo`, else the activity's location, else the weather's observation location) and `Weather.getSunrise` and `getSunset`, which work them out on the watch for a place and a day, offline. Every source needs the *Positioning* permission: without it the weather's location is null too (the SDK says so, and the simulator shows it on the epix 2 Pro and the fēnix 7X, 25 December 2026). A watch face cannot ask for a permission while it runs: the store lists it at install, and installing accepts it, as does the update that first adds it for someone updating from 0.2.0; it cannot be declined then (Garmin: "permission must be requested from the user at the time of installation"). So 06:00 and 18:00 are for a watch with no position yet (owner, round 2; the permission kept by the owner's decision, 25 December 2026). The position is read once an hour, every five minutes while there is none; if the watch cannot work the sun out (no `Weather.getSunrise`, or it throws), 06:00 and 18:00, tried again at the next read of the position; sunrise and sunset, kept as moments, are worked out again only when the date (the whole date on the watch's clock) changes or the place moves by 0.1° (about 11 km), and turned into the clock's minutes again when those or the clock's offset from UTC (a time zone, a summer time) change; the hue itself once a minute. A day with a sunrise and no sunset runs to midnight, one with a sunset and no sunrise from midnight; with neither, the sun's altitude at noon, from the latitude and the date's solar declination (not the month), tells a polar day, with red only for the two hours about midnight and blue at midday, from a polar night, violet all day: near the poles the seasons turn at the equinoxes.
- **Changing:** one hue a day: Monday red, Tuesday orange (Amber), Wednesday yellow, Thursday green, Friday blue, Saturday violet, Sunday pink (round 2).
- 36 faint radial fibres alternating light (`#FFF6C4`, 22 %) and dark (`#6E3A08`, 20 %), on AMOLED.
- A shadow from the upper lid on AMOLED: black, 62 % at the top fading to 0 at y = 6.
- **MIP: flat colours, no Intensity** (owner, round 3): the gradients and blends make no sense on 64 colours. Each one-hue iris is its MIP colour of the table, flat; the rainbows six solid bands with crisp edges from the pupil's edge, `#FF0000` `#FFAA00` `#FFFF00` `#55FF00` `#00AAFF` `#AA00FF`; Changing's Sunday pink `#FF55AA`. No fibres and no lid shadow; the bitmaps are compiled with `dithering="none"`. *Intensity* leaves the watch's menu there, as *Seconds paws* does below 280 px; the phone keeps it, doing nothing.
- **No white highlights** (removed on request).

### 5.6 Nose

A small rounded triangle, 22 × 14 px, colour `#4A3A36`, centred under the eyes at about 42 px below the eye line. Can be switched off.

## 6. Blinking

### 6.1 What blinks

- **Minute change:** the right eye (the minutes side) closes for two seconds, :00 and :01.
- **Hour change:** both eyes close for two seconds.
- **Casual blinks:** both eyes, half closed for exactly one second, at random intervals; an eye a lap blink has further down stays there.
- **Wake blink:** one casual blink in the first second awake after a wrist raise (§6.3).

### 6.2 Parameters

| Setting | Values | Default |
|:--|:--|:--|
| Lap blink depth | Half (lid at 50 %), Full (lid nearly shut, 6 % left), Off | Half |
| Casual blink interval | Off, 3, 6, 10, 20, 30 s; each gap jittered by ±40 % | 10 s |

On waking, the build draws the first casual blink from anywhere in the interval rather than a whole gap away: the watch is awake for seconds at a time, and the longer intervals would otherwise never show a blink. A wrist raise starts with the wake blink instead (§6.3), and the next casual blink is a whole gap after it. An awake face drawn with no wrist raise before it (the face just started) draws the first from anywhere in the interval, as before.

### 6.3 Watch-accurate timing

The watch redraws at most once per second in high power, so a blink is whole frames with no in-between states. The mockups now show exactly that: a casual blink is one frame starting on the next second tick; a lap blink is two frames.

Observations from the mockup: a fully closed eye held for a whole second reads as abrupt, closer to a wink or a glitch than a blink. A half-closed casual blink reads better (a sleepy cat): decided, half (owner, 17 December 2026).

**Wake blink.** One casual blink when the wrist is raised, so the eyes react to being looked at (owner, 17 and 19 December 2026; issue #23, 0.2.0). No setting of its own: it comes whenever *Casual blink* is not Off, and never when it is (owner, 19 December 2026). As every casual blink, both eyes half shut for one second, an eye a lap blink holds further down staying there: at :00 of a minute the right eye stays as the lap blink has it, the left half shuts.

- **When.** The first update that draws the awake face after `onExitSleep`, the watch's wake event. Updates that draw always-on or nothing between `onExitSleep` and it (the display mode can lag the callback, §10) keep it waiting; going back to sleep first drops it. The face just started is no wrist raise and draws none.
- **On MIP**, leaving low power is the same `onExitSleep`: low power draws the awake face with the eyes open (§10), and the first awake update after it blinks.
- **With the casual blinks.** The wake blink is one of them: a casual blink due in that very second is the same blink, never two running, and the next casual blink is a whole gap after it (`Blink.gap`: at 10 s, 6 to 14 s on), as after any casual blink, rather than anywhere in the interval (§6.2). A glance therefore sees the wake blink, and more only at the shorter intervals.
- **Where.** `CasualBlink.blinks` blinks at once when told the face woke; `Face` sets that on `onExitSleep` and clears it at the first awake update, and on `onEnterSleep`. Matrix Time measured one to three always-on frames on the epix before `onExitSleep` arrives on waking, so the wake blink comes in the first second of the awake face, that long after the screen brightens.

### 6.4 Parked. Pre-rendered blink animation

A real quick blink would need a short pre-rendered animation played by the platform rather than frame-by-frame drawing. Parked as a future option; its spec is to be written later. Whether the epix 2 Pro supports animations on a watch face, and the battery cost, are unverified.

## 7. Wandering variant

Canvas variant G. The seconds trail leaves the rim and roams the face; the time stays where §4 puts it (how the walk passes it is for issue #8 to settle; the mock-up had hour and minute paws on the rim). It comes as a setting of this face, not a face of its own (owner, 17 December 2026); issue #8.

### 7.1 Walk

A correlated random walk, one step per second:

```
turn    = keep × turn + (1 − keep) × gauss() × sigma × 3
heading = heading + turn                        (heading 0 = up, clockwise positive)
```

The heading changes through a slowly varying turn rate, so the cat walks in curves and loops instead of jittering. Step length 19 px. Feet alternate ±5 px across the path, each print rotated along the heading and splayed ±10°.

| Temperament | sigma | keep | Character |
|:--|:--|:--|:--|
| Calm | 0.10 | 0.85 | long straight runs; tends to reach the edge and follow it |
| Curious (default) | 0.18 | 0.75 | curves and occasional changes of mind |
| Playful | 0.30 | 0.65 | tight curls near the middle |

### 7.2 Staying on the face

Beyond SOFT = 105 px from the centre the walk steers back toward it:

```
k       = min(0.7, (dist − SOFT) / (HARD − SOFT) × 0.5)       HARD = 135 px
heading = heading + k × (angle to centre − heading)            (difference wrapped to ±π)
turn    = turn × 0.5
```

In simulation over 20 000 steps the walk stays within about 128 px (Calm) to 140 px (Playful) of the centre, clear of the rim (where the hour and minute paws were when this was simulated).

### 7.3 Other rules

- The prints pass under the eyes (drawn behind them), as if the cat walked behind.
- The trail fades as in §3.2. A 15 s trail is short here; 30 or 45 s shows the curves better.
- The walk state (position, heading, turn rate, last N steps) lives in memory. After the watch has been idle, either fast-forward the missed steps or start a fresh walk; neither is noticeable.

## 8. Variants explored and set aside

All are still on the canvas.

| Variant | What it showed | Status |
|:--|:--|:--|
| A. Full lap trail | §3 trail with large centred digits HH:MM (Fredoka) and the date | trail kept; digits replaced by paws, which digits replaced in turn (§4) |
| B. Walking cat | the same face with a 15 s trail | merged into A as the trail-length setting |
| C. Always-on | dimmed digits and one paw marking the minute | superseded by the stacked time with the eyes as its colon, and that by the eyes with the time trailing them (§10) |
| D. Paw cutout time | two large paw prints in the centre, hours and minutes in black on their main pads | set aside for the eyes |
| E. Cat eyes time | two almond eyes with hours and minutes in black inside them | superseded by F's eye shape |
| F, time at the mouth | digits below the nose, where the mouth would be | dropped in favour of paws on the trail; the digits came back there (§4) |

## 9. Drawing on the watch

How the first build does it (issue #2). Not yet measured on a watch (issue #10).

- **Every shape is a glyph.** The prints, the ticks, the nose, the pupils and the eyelids are bitmap fonts, drawn per resolution by `tools/make-artwork.py` from the outlines above, and so are the time's digits and the date's characters, from the typeface (§4.2, §4.5). The watch draws a glyph in any colour with a smooth edge, so the colour settings and the fade need no bitmaps of their own.
- **Trail:** one glyph per visible print, 59 at most, the whole trail redrawn every second; none, and no print font loaded, with the *Seconds paws* off (§3). The fade is the print's colour scaled towards black, worked out once per age.
- **Rotations:** 60 glyphs per font, one per slot, already turned and splayed; the foot follows from the slot.
- **Eyes:** the iris (gradient, fibres and shadow) is a bitmap per hue and intensity, and a rainbow's per pupil too (§5.5): 30 per AMOLED resolution, 7 hues and 8 rainbows, Soft and Saturated; 15 on MIP. Only the right eye's is in the build: the face draws the left eye's as its exact mirror, once, into a bitmap of its own when the colour is loaded, a column at a time (`Eyes.mirrored`: `drawBitmap2`'s transform takes no bitmap with a palette, and monkeyc gives the irises one), which halves the build (the epix 2 Pro's `.prg` 488 KB rather than 918 KB). Only the chosen colour's pair is loaded; Adaptive and Changing load another when their hue changes. The pupil is a black glyph over it, and the lids another: everything outside the eye's outline, in black. So the lids close over the iris, as §5.3 wants, and an openness or a blink is a glyph, not a bitmap.
- The black of the lids would also cover anything drawn behind the eyes. That suits the rim face, and rules the method out for the wandering one (§7.3), whose eyes need a transparent surround.

What was proposed before the build:

- **Trail:** every print dims a little each second, so the whole visible trail is redrawn every second: N draws (15 to 60). If that is slow, quantise the fade into a handful of brightness levels with pre-coloured, pre-rotated paw bitmaps, so each draw is a plain bitmap copy.
- **Rotations:** 60 slot rotations × 2 feet. Pre-render the rotated prints (or a small set of angles) rather than rotating at draw time.
- **Eyes:** the gradient, fibres and lid shadow are best as pre-rendered bitmaps per eye. Each openness and each blink state (open, half, closed) needs its own bitmap; the mockup's vertical squash does not carry over. The left eye can be the right one mirrored at build time.
- **Hour and minute paws:** two bitmaps, redrawn every second as part of the scene (since replaced by digits, §4).
- **Wandering:** one step per second fits the redraw rate exactly.

## 10. Always-on mode

The face's two eyes on the left and the time trailing them, on one row: the owner's pick A of four (25 December 2026, issue #69), after the stacked layout of issue #44 was too big, lit too much, and the eyes as a colon looked off (*Before*, below). It follows the settings as the awake face does (owner, 18 December 2026, issue #46): *Time colour*, *Eye colour*, *Intensity*, *Eye openness* and *Pupil* (§11). Issue #25, the always-on screen's design, stays open for anything beyond it.

- **The eyes.** The face's eye (§5.1), mirrored as awake, filled flat in the eye colour's middle stop, at the intensity (§5.5): Amber, Green and Blue their own, as the awake time has it (§4.3); Split each eye its own, Blue and Amber, the one glyph drawn twice, each clipped to its eye at the middle of the gap between them; Adaptive and Changing their hue of the moment; the rainbows yellow, the brightest of the six bands and the middle one, which reads best on the dimmed screen, where red and violet are dark, and is the rainbows' Time colour, so the eyes and the time are one colour as with the other colours (issue #71). As open as *Eye openness* has it (§5.3), with *Pupil*'s pupil (§5.4) in black over each: the awake eyes' own shapes, scaled to the pair. Each eye is 72 px wide at 416 px (0.17308 of the face's side), the gap between them 0.30 of an eye's width: the pair is 166 × 53 px wide open. Its size and place are the wide-open pair's whatever the openness: only the lids and the pupils change, as awake. A pupil reaches past a narrower eye's edge, as it does under the awake lids: drawn in black on the black around the eye, that part shows nothing.
- **The time.** `H:MM` as the awake face writes it (§4.1, `Clock.text`): the hour without a leading zero, `0` to `23`, or on 12 hours `1` to `12`. Fredoka Medium (weight 500 of the typeface of §4), in the colour *Time colour* sets: with Eyes the eyes' colour, as awake (§4.3); with Light grey always-on's own light grey `#A8A8A8`, the owner's pick for it (issue #44), lighter than the awake `#9A8F84`. 68 points on the 416 px face, its digits' ink 50 px high, and in proportion to the face's side elsewhere (59 points at 360, 64 at 390, 74 at 454, 76 at 466, 50 and 70 on the rectangles' 308 and 430 px faces, §2). Every digit is centred in a cell as wide as the widest, the colon at its own advance, so no digit moves when another changes.
- **The block.** The time starts 0.26 of the digits' ink height (13 px at 416) after the eyes' ink, at the first digit's cell. The eyes and the time are centred as one block laid out for the widest time, `HH:MM`, so the eyes never move: an `H:MM` time leaves the block a little left of centre. The eyes' ink and the time's are each centred on the screen's middle height. On a rectangular screen it is drawn at the face's side (§2), centred on the screen.
- **Burn-in.** A one-pixel black checkerboard covers the block, the eyes and the widest time, with 2 px to spare on every side (360 × 57 px at 416), so that the one-pixel shift every other minute still leaves at least one, and swaps its black and clear pixels every minute, 59 to 00 included. No pixel is lit for more than a minute. The most is lit with the eyes wide open and the slit pupil: at most 3.51 % of the 416 px screen in any minute of a day (3.56 % at 360, the most of any AMOLED screen; 3.55 % at 390, 3.47 % at 454, 3.46 % at 466, 2.33 % and 2.32 % on the rectangles; Garmin's guideline is 10 %); with the defaults, wide open and medium, 3.41 %. The stacked layout lit 8.03 %. `make check` simulates a day on every resolution, the MIP ones included, which never show it (up to 3.84 %, at 218) for each of the 16 pairs of openness and pupil, and fails above 10 % or on a pixel lit two minutes running (`tools/check-always-on.py`). The colours play no part: they change what colour a pixel is lit in, not whether it is; Split's two colours light the same pixels as one.
- No date (§4.5): always-on is the eyes and the time alone (owner, 19 December 2026, issue #24). The *Time* setting (§4.6) leaves it as it is: with the time off, always-on still shows its time (owner, 20 December 2026, issue #66).
- Redrawn once a minute, as the watch asks; no seconds, no blinks. While the display is off (the watch's sleep mode), nothing is drawn.
- **On AMOLED only.** A MIP screen cannot burn in, and shows the awake face in low power instead, updated once a minute (owner, 19 December 2026, issue #61): the eyes open, whatever the time, since the update comes at :00, where the minute's blink (§6.1) would hold the right eye shut for the whole minute, and no casual blink; the trail as it stands at that update, its newest print at the update's second. `Face` tells the screens apart by `System.getDeviceSettings().requiresBurnInProtection`, read once; `Blink.at` keeps the eyes open. The always-on fonts are drawn for the MIP screens too, as the build names them on every screen, but never loaded there.

**Drawing it.** `tools/make-artwork.py` draws, per resolution, `AlwaysOnDigits` (the digits, each centred in the widest's cell, and the colon, the line cropped to the digits' ink), `AlwaysOnEyes` (the pair filled for each openness, `A` to `D`, and the pair's pupils for each pupil, `E` to `H`, in one cell, the wide-open pair's ink with the space to the time on its right) and `Veil` (the checkerboard over the block, drawn as two copies of its glyph side by side: `monkeyc` keeps a glyph's width in a byte, and a 360 px glyph measured 104 in the simulator; `make artwork` refuses a glyph wider than 255 px). The watch reads the layout off the fonts' sizes (`source/AlwaysOnScene.mc`) and loads them at the first always-on update, once per scene; a change of the settings makes the scene, and with it the always-on one, again. `Face` passes the hour as the watch shows it (`Clock.shownHour`), and the scene draws the hour, the colon and the minutes where `Clock.text`'s one text would put them, so an update makes two texts, the hour's and the minutes', as the stacked layout did. A glyph per openness and per pupil, rather than per pair of them, keeps the eyes' font at 8 glyphs, not 20.

**Before: the stacked time (18 to 25 December 2026).** The owner's pick X from three rounds of mock-ups (issue #44): the hour over the minutes, each two digits, zero-padded on 24 hours and on 12 (`00` to `23`, `01` to `12`), in Fredoka Medium at 145 points (105 px of ink at 416), and between them, in place of a colon, the pair of eyes, 60 × 43 px each, spanning the ink of `00` with the face's own gap of 0.61 of an eye's width, the rows 0.2 of the digits' height clear of them; at most 8.03 % lit at 416. On the wrist it was too big and lit too much, and the eyes as a colon looked off (owner, 20 December 2026, issue #69). Mock-ups of four replacements (A to D: the pair and the time balanced; a larger pair and a smaller time; one large eye and a larger time; one very large eye with the time low), all with the eyes on the left: A was picked.

| Variants mocked | Time | Eyes | Most lit in a day, 416 px |
|:--|:--|:--|--:|
| A to J, round 1 (issue #44) | `H:MM`, Light or Medium, 70 to 110 px of ink, grey or green | none, or the awake eyes' outline | 1.89 to 7.57 % |
| K to S, round 2 (#44) | stacked, Medium or Light, 90 or 120 px | as large as a colon's dots, filled or slit | 5.18 to 9.14 % |
| T to Y, round 3 (#44) | stacked, the hour padded, Medium 90, 105 or 120 px, grey or white | as wide as the time, filled or slit | 6.03 to 10.61 % |
| X, the pick of #44 | stacked, Medium, 105 px, grey | slit pupil | 7.96 % (8.03 % following the settings) |
| A to D (issue #69) | `H:MM` after the eyes, Medium or SemiBold, 39 to 59 px | the pair, 72 or 92 px each, or one eye, 124 or 150 px | 3.51 to 5.67 % |
| **A**, the pick | Medium, 50 px | the pair, 72 px each, gap 0.30 | 3.51 % (mock and built) |

## 11. User settings

Watch settings for the current direction (F, with the time as digits). Values as in the mockup. The owner decided the trail length and the palette (owner, 17 December 2026) and the time's colour (18 December 2026, §4.3); the other defaults are the canvas's picks, as built, and still proposed. The first build has them all but *Seconds style*, on the phone and on the watch (issue #3), with the defaults below and, for the colours, one palette of eight taken from the mockups' picks, kept as it is (owner, 17 December 2026): peach `#FF9E6B` stays out, as too close to coral. On the watch a colour is picked by name, without a preview of the face (owner, 17 December 2026):

| Cream | Red | Coral | Amber | Rose | Pink | Mint | Sky |
|:--|:--|:--|:--|:--|:--|:--|:--|
| `#E9DCCB` | `#FE0101` | `#FF8F5F` | `#F5B42E` | `#F47FA0` | `#F4B6C2` | `#7FD6C2` | `#9FD3E6` |

| Setting | Values | Default |
|:--|:--|:--|
| Seconds paws | on, off | on (owner, 18 December 2026, issue #41); off, the trail's settings leave the watch's menu; the phone keeps them, inert (§3). Below 280 px always off, and not in the watch's menu, nor the trail's settings (issue #61) |
| Trail length | 15, 30, 45, 60 s | 60 s |
| Time colour | Eyes, Light grey | Eyes |
| Time | on, off | on (owner, 20 December 2026, issue #66): the time under the nose, awake; off, just the eyes; always-on on AMOLED keeps its time (§4.6) |
| Trail colour | palette | `#E9DCCB` |
| Leader colour | palette | same as trail |
| Eye colour | Amber, Green, Blue, Red pupil rainbow, Violet pupil rainbow, Split, Adaptive, Changing | Green; the five after Blue since issue #71 (§5.5); Adaptive follows sunrise and sunset, from the watch's position (the *Positioning* permission, accepted at install), else 06:00 and 18:00 until it has one |
| Intensity | Soft, Saturated | Soft, the first build's look (issue #71, §5.5); not on MIP, where the irises are flat: not in the watch's menu there; the phone keeps it, doing nothing |
| Eye openness | Sleepy, Relaxed, Alert, Wide | Wide |
| Pupil | Slit, Narrow, Medium, Wide | Medium |
| Lap blink | Half, Full, Off | Half |
| Casual blink | Off, 3, 6, 10, 20, 30 s | 10 s; not Off, also the wake blink on a wrist raise (§6.3, issue #23); Off, neither |
| Hour ticks | on, off | on (owner, 18 December 2026) |
| Nose | on, off | on |
| Date | on, off | on (owner, 19 December 2026, issue #24): the date above the eyes, awake (§4.5) |
| Seconds style | Rim, Wandering (temperament) | Rim; Wandering is a later setting (#8) |

After the settings, the watch's menu ends with *About* (owner, 19 December 2026, issue #51: "a standard one: version, build, contact"), in every edition (the development build's own rows follow it): a page with the version, the build (the commit, which make stamps into every build), the contact address, what the *Positioning* permission is for and that until the watch has a position Adaptive takes 06:00 and 18:00 (issue #71: a watch face cannot ask for a permission itself; the store lists it at install, and installing accepts it), then Fredoka's credit (its copyright line, that the bitmaps are a modified version, the SIL Open Font License 1.1), and select or a tap opens the licence's full text. Heartrate Time's page, copied: the text scrolls in a column inside the round screen; a word too wide for the column breaks after `@`, `.`, `/` or `-`, else at the column, since the TrueType system fonts of the Forerunner 265S and others are about a fifth larger for their screen than the epix's.

Editions: Lite carries every setting, none locked, and 0.1.0 ships Lite alone. A Premium edition is split off only if new functionality calls for one later (owner, 18 December 2026, issue #7: "this app is fairly simple now. i'd keep a fully functional lite for now"). The Premium build stays in the repository and in CI meanwhile.

## 12. Open questions

| Item | Status | Notes |
|:--|:--|:--|
| Hour and minute colours | Decided: red and coral; then gone with the paws | §4.4 (owner, 17 and 18 December 2026) |
| How the time is shown | Decided: digits, H:MM, Fredoka Light below the nose, in the eyes' colour or light grey | §4 (owner, 18 December 2026, issue #38) |
| Casual blink depth | Decided: half | full shut for 1 s read abrupt (owner, 17 December 2026) |
| Blink on wrist raise | Decided: one casual blink on waking, no setting of its own, following *Casual blink* | §6.3, #23 (owner, 17 and 19 December 2026); in 0.2.0 |
| Pre-rendered blink animation | Parked | §6.4; spec later |
| Wandering as a setting or a separate face | Decided: a setting | §7, #8 (owner, 17 December 2026) |
| Eye placement as settings or fixed | Proposed fixed | §5.2 |
| Date | Decided: above the eyes, `Sat 19 Dec`, Fredoka Medium at 30 points (416 px), in the time's colour, a setting on by default, not in always-on | §4.5, #24, #68 (owner, 17, 19 and 20 December 2026); in 0.2.0 |
| Turning the time off | Decided: a setting *Time*, on by default, after *Time colour*; off hides the awake time, MIP's low power included; always-on on AMOLED unchanged; the date independent | §4.6, #66 (owner, 20 December 2026); in 0.2.0 |
| Rainbow eyes and new eye colours | Decided: Red and Violet pupil rainbows, Split, Adaptive, Changing, and *Intensity* Soft or Saturated; on MIP flat colours and no Intensity | §5.5, #71 (owner, 25 December 2026, three rounds of mock-ups) |
| Always-on face | Decided: the eyes on the left, the time `H:MM` trailing them | §10, #69 (owner, 25 December 2026; the stacked time of #44 before); #25 open for anything beyond it |
| Other devices and display policy | Decided | AMOLED, round and rectangular, without the Instinct Crossover; 8-bit MIP, round, with Connect IQ 5.0 or newer, its colours as they are and the awake face in low power (§2, §10; owner, 19 December 2026, issues #22, #61) |
| Faint trail end in daylight | Accepted for now | §3.3 |
| Hour ticks | Decided: short radial lines, 9 px long and 3.5 px wide, longer and wider at 12 | §3.1, #29 (owner, 18 December 2026) |

## 13. Mockups

- **Canvas:** the Claude design canvas "Cat Paw Watch Face" (private to the owner): https://claude.ai/artifact/6tD3WFB9RMRPH6eqrRsmRU. Each artboard has a Tweaks panel with every setting in this document, a clock section (start at a typed time, pause, speed 1 to 60 ×) and blinking controls.
- **Source:** `design/canvas/`, one `.dc.html` file per artboard plus `canvas.json`, the canvas index. They render only inside the canvas (they load its `support.js` runtime), but each file's `renderVals()` is plain JavaScript and is the reference for the arithmetic: `Glow.dc.html` for F, `Wander.dc.html` for G, `Main.dc.html` for the trail alone.

| Canvas artboard | File |
|:--|:--|
| A. Full lap trail | `Main.dc.html` |
| B. Walking cat | `Walking.dc.html` |
| C. Always-on mode | `AlwaysOn.dc.html` |
| D. Paw cutout time | `Paws.dc.html` |
| E. Cat eyes time | `Eyes.dc.html` |
| F. Night eyes | `Glow.dc.html` |
| G. Wandering paws | `Wander.dc.html` |

Per the playbook (`reference/mocks.md`), the next mock should be a standalone HTML page in the default layout, with every combination drawn statically.

## 14. Decisions and rationale

| Decision | Reason |
|:--|:--|
| Seconds as a paw-print trail around the rim | the concept |
| Trail never resets; the leader steps onto the invisible oldest print | no jump at :00; the walk looks continuous |
| Trail fades linearly to zero over its length | the tail ends cleanly; no visible stub |
| One trail-length setting replaces "full lap" and "walking" | they were the same design with different fade lengths |
| No digits; hours and minutes as coloured paws on the trail | keeps the face a picture rather than a clock with decoration (superseded 18 December 2026, below) |
| Hours and minutes as digits, `H:MM`, Fredoka Light at 42 points (416 px) below the nose, in the eyes' colour or light grey | the owner found the paws too much after mock-ups of six ways to draw them; the place, the font, its size and the colours are the owner's picks from two mock-ups of digits (18 Dec 2026, issue #38; §4) |
| The date above the eyes, `Sat 19 Dec` in English, Fredoka Regular at 22 points (416 px), in the time's colour; a setting, on by default; not in always-on | the owner's picks of place A of six and the format of four, from a mock-up built in the simulator; the forehead has the room, 47 px clear of the eyes and 53 inside the trail at 416 px (19 Dec 2026, issue #24; §4.5; the size and weight superseded 20 Dec 2026, below) |
| The date larger: Fredoka Medium at 30 points (416 px), its capitals 21 px, its middle moved up from 118 to 112 px; `make check-date`'s margin 7 % of the side, from 8 % | on the wrist the first date was nearly unreadable (owner, epix Pro 47 mm); the owner's pick D of six sizes and weights, from simulator builds, keeping the full format; at 416 px 34 px to the eyes and 30 to the trail (20 Dec 2026, issue #68; §4.5) |
| A setting to turn the awake time off, on by default; always-on on AMOLED keeps its time | the owner sees value in a face of just the eyes; always-on is the time and nothing else, so it keeps it (20 Dec 2026, issue #66; §4.6) |
| Eyes shaped after a real cat's eyes, mirrored, asymmetric | more cat-like than symmetric almonds |
| No highlights in the eyes | owner's choice |
| Wide pupil is round and large | a scared cat's dilated pupil |
| Minute change blinks the right eye, hour change both | ties the eyes to the time |
| Blinks shown as whole one-second frames in the mockups | that is what the watch can draw |
| Always-on mode deferred | focus on the awake face first; a stand-in showed the time's digits behind a mesh (§10) until 18 Dec 2026 |
| Always-on: the hour over the minutes, both two digits, Fredoka Medium 105 px of ink at 416, light grey; the eyes between them as the colon, in the iris's colour with slit pupils; all behind the minute's checkerboard | large and readable at arm's length, and the cat's still; the owner's pick X of three rounds of mock-ups, at 7.96 % of the screen lit at most, under Garmin's 10 % (18 Dec 2026, issue #44; §10) |
| Always-on follows the settings: the digits *Time colour* (light grey `#A8A8A8` its own), the eyes *Eye openness* and *Pupil* | the always-on face is the awake one's, not a fixed look; at most 8.03 % lit at 416, wide open with the slit (owner, 18 Dec 2026, issue #46; §10) |
| Always-on redone: the pair of eyes on the left, 72 px each at 416, and the time trailing them, `H:MM` as awake, Fredoka Medium 50 px of ink, centred as one block laid out for the widest time | the stacked time was too big and lit too much, and the eyes as a colon looked off; the eyes larger, the time smaller but readable on the dim screen; the owner's pick A of four mock-ups, at most 3.51 % lit at 416 against 8.03 % (25 Dec 2026, issue #69; §10) |
| Hour ticks as short radial lines from 197.5 to 206.5 (194.5 at 12), 3.5 px wide (5.5 at 12) | the first build's dots were too small and dark to read the time by; the owner picked the longer and wider lines from a mock-up, accepting that the minute paw, while there was one, covered a tick's inner end on a 5-minute mark (owner, 18 Dec 2026; §3.1) |
| On a rectangular screen, 96 % of the largest circle that fits, centred; the corners black | the face is a ring at the rim: stretched to the screen it would be an oval, and nothing on it belongs in a corner (§2; the rectangular watches are in by the owner's decision, 17 Dec 2026); at 96 % the hour ticks clear the screen's sides, which at 100 % they reach (the owner's pick from a mock-up, 18 Dec 2026, issue #36) |
| Instinct Crossover AMOLED left out | its physical hands pass over the face (owner, 17 Dec 2026) |
| No seconds paws below 280 px | the prints, 8 to 10 px across there, are too small; at 280 px, about 11 px, they were acceptable on the fēnix 7X Solar (owner, 19 Dec 2026, issue #61; §2, §3) |
| MIP screens in, with the AMOLED colours and the awake face in low power | on the fēnix 7X Solar the face looked fine as it was; a MIP screen cannot burn in and is on all the time, so the standard awake face is better there than the sparse always-on scene (owner, 19 Dec 2026, issues #22, #61; §2, §10) |
| Eye colour gains Red pupil rainbow, Violet pupil rainbow, Split, Adaptive and Changing; a setting *Intensity*, Soft (today's look) or Saturated | the owner's picks from three rounds of mock-ups: the rainbows' bands from the pupil's edge so the named band touches the pupil at every pupil and openness; Saturated pushed until it differs clearly from Soft; Adaptive by the actual sun, with the *Positioning* permission (accepted at install) and 06:00 and 18:00 until the watch has a position; on MIP one set of flat 64-colour values and no Intensity, as the gradients make no sense there (25 Dec 2026, issue #71; §5.5) |
| Always-on's rainbow eyes yellow, Split's each eye its own | yellow is the rainbows' brightest band and their Time colour: it reads best on the dimmed screen and keeps the eyes and the time one colour; Split's odd eyes are the colour's point (issue #71; §10) |
| Only the right eye's irises in the build, the left mirrored on the watch | 30 bitmaps a resolution rather than 60: the epix 2 Pro's build 488 KB rather than 918 KB, at the cost of a mirrored copy made once per colour loaded (issue #71; §9) |
| The name Cateye Time; as the launcher icon, one green eye with the slit pupil, filling the icon | the owner's naming, and option C of five icons in a mock-up (18 Dec 2026, issue #37); "Catpaw Time" goes to a face of its own. The eye is the face's own right eye, wide open, from `tools/make-artwork.py`'s shapes (`tools/launcher_icon.py`) |

## 15. Proportions

The sizes of §3 to §5 and §10 as the build states them, in fractions of the face's side (the screen's, or on a rectangular screen 96 % of the width, §2), with the pixels they have on the 416 px mockups. The places are in `source/utils/Layout.mc`, the shapes' sizes in `tools/make-artwork.py`.

| What | Fraction | At 416 px |
|:--|--:|--:|
| Trail radius | 0.43269 | 180 |
| Gait, out or in | 0.01202 | 5 |
| Hour ticks' middle, and the one at 12 o'clock's | 0.48558, 0.48197 | 202, 200.5 (ending at 206.5) |
| Hour tick, long, and the one at 12 o'clock | 0.02163, 0.02885 | 9, 12 |
| Hour tick, wide, and the one at 12 o'clock | 0.00841, 0.01322 | 3.5, 5.5 |
| Seconds print | 0.03846 | 16 |
| Eye centre, from the middle | 0.21875 | 91 (gap 182) |
| Eye centre, from the top | 0.46635 | 194 |
| Eye box, at size 1.05 | 0.30288 × 0.20192 | 126 × 84 |
| Nose, from the top | 0.58654 | 244 |
| Time's middle, from the top | 0.72115 | 300 |
| Time's point size | 0.10096 (42 / 416) | 42 |
| Date's middle (the capitals'), from the top | 0.26923 | 112 |
| Date's point size | 0.07212 (30 / 416) | 30 |
| Always-on eye's width | 0.17308 | 72 |
| Always-on time's point size | 0.16346 (68 / 416) | 68 |
