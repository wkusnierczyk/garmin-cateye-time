# Changelog

Everything in Cateye Time that a user could notice, newest first. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); the project follows
[semantic versioning](https://semver.org/spec/v2.0.0.html). A section is a release, tagged `vX.Y.Z`.
Only Lite, the free edition, is released; its version is the one in `manifest.xml` at the tag, which a
release that changes only the pictures or the documentation carries over (0.3.1 carries 0.3.0's). A
Premium edition (`manifest-premium.xml`) is built but not released.

Each section is headed `## X.Y.Z -- YYYY-MM-DD`, two hyphens and the date the tag is pushed.

Issue numbers in parentheses point at
[the tracker](https://github.com/wkusnierczyk/garmin-cateye-time/issues), where the reasoning behind
each change is recorded in full.

## 0.3.1 -- 2026-12-26

Pictures and the product page; the watch face is 0.3.0's, unchanged.

### Changed

* The gallery shows the rainbow eyes and Split, and the hero a rainbow watch among its five. (#80)
* The product page says the AMOLED always-on screen keeps the eyes and the time, and that the
  always-on performance figure was measured on 0.1.0's stacked layout. (#80)

## 0.3.0 -- 2026-12-26

Rainbow eyes, more eye colours, and a new always-on screen. Lite alone.

### Added

* Five eye colours: Red pupil rainbow and Violet pupil rainbow, the rainbow's six colours in bands
  out from the pupil, with the time and the date in yellow; Split, one eye blue and one amber, with
  the time in amber; Adaptive, a colour that follows the day (violet at night, red at sunrise and
  sunset, blue in the middle of the day) from the actual sunrise and sunset where the watch is; and
  Changing, a colour for each day of the week. With *Time colour: Eyes*, the time and the date take
  Adaptive's and Changing's colour of the moment. (#71)
* On AMOLED screens, an *Intensity* setting: Soft, the colours so far, or Saturated, more vivid, for
  every eye colour, the always-on eyes included. (#71)
* *About* explains the Positioning permission. (#71)

### Changed

* AMOLED always-on: the eyes on the left and the time beside them on one row, `H:MM` as awake, in
  place of the hour over the minutes; under 4 % of the screen lit. The rainbows' always-on eyes are
  yellow; Split's keep their two colours. (#69, #71)
* MIP screens: the eyes are flat colours, without the fibres and the shadow, in place of the AMOLED
  shading snapped to the screen's 64 colours. (#71)
* The face asks for the *Positioning* permission, at install or when updating: Adaptive uses it for
  the sunrise and sunset. It starts no GPS; until the watch has a position, Adaptive uses 06:00 and
  18:00. (#71)

## 0.2.0 -- 2026-12-25

MIP watches, a date, a blink on wrist raise and a setting to turn the time off. Lite alone, now for
72 watches.

### Added

* MIP watches: the 19 on Connect IQ 5.0 or newer, 72 watches in all. In low power the whole face
  stays on, updated once a minute, with the eyes open. The paw prints need a screen of 280 px or more:
  on the fēnix 7S, 7S Pro, 7, 7 Pro, 8 Solar 47 mm and 9 Pro Solar 47 mm and the Forerunner 255, 255S
  and 955 the face has no trail, and *Seconds paws* and the trail's settings leave the watch's menu.
  (#61)
* The eyes blink as you raise your wrist, when *Casual blink* is on. (#23)
* The date above the eyes, as `Sat 19 Dec`, in English, in the time's colour; a *Date* setting, on by
  default. Not on the AMOLED always-on screen. (#24, #68)
* A *Time* setting, on by default. Off, the face has no time under the nose and keeps the rest; on an
  AMOLED screen the always-on time stays. (#66)

## 0.1.0 -- 2026-12-19

The first release of Cateye Time, the free Lite edition, for 53 AMOLED watches on Connect IQ 5.0 or
newer. (#21)

### Scope

* The seconds: a trail of paw prints round the rim, the newest print brightest, the older ones fading.
  15, 30, 45 or 60 seconds long, or off. (#2, #41)
* Two cat eyes in the centre. The right eye blinks as each minute begins, both as each hour begins.
  (#2)
* Casual blinks: now and then both eyes half close for a second. (#20)
* The time under the nose, `H:MM`, 12- or 24-hour as the watch is set, in the colour of the eyes or
  light grey. (#38)
* Hour ticks at the rim, a longer one at 12. (#29)
* Always-on: the hour over the minutes, large, with the eyes between them, in the colours and shape
  set for the face. Under 10 % of the screen lit; no pixel lit for more than a minute. (#4, #44, #46)
* Settings on the watch and in the Connect IQ app: the trail, the time's colour, the eyes, the blinks,
  the hour ticks and the nose. (#3, #41)
* On the rectangular Venu Sq 2 and Venu X1, the face is a circle 96 % as wide as the screen. (#21,
  #36)
* An About page, last in the watch's menu: the version, the build, a contact address, and the font's
  credit and licence. (#51)
* A launcher icon: a cat's eye. (#5, #37)
