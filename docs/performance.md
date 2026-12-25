# Performance

Measured on an epix Pro (Gen 2) 47 mm (AMOLED, 416 × 416, firmware 28.08), worn, with the development
build set to Premium (the editions draw the same). The build times and counts every
update by kind and shows the figures on screens of its own
([`development.md`](development.md#a-day-of-measurement)). Times are in ms; a percentile is the top of
its histogram bucket, exact to 15 ms and up to a quarter high above that, and never above the largest;
the largest is exact, the mean truncated to whole milliseconds.

## The current build

`94d1b1f`, with the time stacked in always-on: 3.0 hours from 19 December 2026, 11:36. The always-on
screen has since become the eyes and the time on one row (issue #69), which draws less; it has not
been measured on the watch yet.

| Update | Count | An hour | Median | 95th pct. | Largest | Mean |
|:--|--:|--:|--:|--:|--:|--:|
| Awake | 889 | 296 | 8 | 9 | 266 | 8 |
| Always-on | 8615 | 2871 | 3 | 4 | 263 | 3 |
| Display off | 0 | 0 | | | | |
| The update making the scene | 4 | | 60 | 60 | 60 | 58 |

Wakes 98 (32 an hour), settings changed 0, starts 4. Least free memory 86 KB of the 123 KB the watch
gives the face.

## A day on earlier builds

25.6 hours from 17 December 2026, 22:23: `4173b16` (as *Catpaw Time Dev*) until 18 December, 14:46,
then `3a201de`, with the earlier always-on time.

| Update | Count | An hour | Median | 95th pct. | Largest | Mean |
|:--|--:|--:|--:|--:|--:|--:|
| Awake | 4505 | 175 | 19 | 47 | 229 | 19 |
| Always-on | 10630 | 415 | 3 | 4 | 260 | 3 |
| Display off | 26 | 1 | 1 | 19 | 48 | 2 |
| The update making the scene | 108 | | 191 | 255 | 270 | 160 |

Wakes 239 (9 an hour), settings changed 67, starts 88. Least free memory 83 KB of 123 KB.

## Reading

- **Always-on.** 3 ms at the median on both builds. How often the watch asks for one is its choice:
  the face requests an update only when it goes to sleep or wakes and when a setting changes. The
  watch asked 415 times an hour on the day and 2871 (about one every 1.3 s) in the current window,
  though the always-on screen changes once a minute; Heartrate Time saw about 1,000 an hour on the
  same watch. At 2871 an hour and a mean of 3 ms, that is about 9 s of work an hour.
- **The update making the scene** comes once after each start and each settings change, and includes
  its drawing. The always-on scene is made at the first always-on update after those, and counted under
  Always-on.
- **The largest** awake and in always-on, 229 to 266 ms, are rare. In always-on they are likely the
  update that makes the always-on scene; not measured apart.
- The two windows are not comparable awake: different builds, and the day had 67 settings changes.
- **Not measured:** the parts of an awake update (the trail, the eyes, the time) apart.

## Background work

None: no background service, no timer. The one permission, *Positioning* (0.3.0, issue #71), reads
the watch's last known position once an hour for *Adaptive*'s sunrise and sunset, and only with that
eye colour; it starts no GPS. The face keeps nothing in storage and writes a setting only when it is changed on the watch. The development build's saves,
every ten minutes, are its cost of measuring, not the face's.

## Battery

**Not measured.** The battery rose in both windows (62.9 → 97.3 %, charged, and 94.1 → 95.7 %), so
neither gives a drain figure.
