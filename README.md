# Cateye Time

[![build](https://github.com/wkusnierczyk/garmin-cateye-time/actions/workflows/build.yml/badge.svg)](https://github.com/wkusnierczyk/garmin-cateye-time/actions/workflows/build.yml)
[![license](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

A Garmin Connect IQ watch face with a cat and no digits. The seconds are a trail of paw prints walking
round the rim and fading behind the newest one, the hour and the minute are two coloured paws on that
trail, and two cat eyes in the centre blink as the time changes.

> **Note**  
> Cateye Time is part of a [collection of unconventional Garmin watch faces](https://github.com/wkusnierczyk/garmin-watch-faces), where it is tracked as [`wkusnierczyk/garmin-watch-faces#59`](https://github.com/wkusnierczyk/garmin-watch-faces/issues/59). It has been developed for fun, as a proof of concept, and as a learning experience.
> It is shared _as is_ as an open source project, with no commitment to long term maintenance and further feature development.
>
> Please use [issues](https://github.com/wkusnierczyk/garmin-cateye-time/issues) to provide bug reports, feature requests or any other comments.
>
> All feedback is wholeheartedly welcome.

## Contents

* [The face](#the-face)
* [Settings](#settings)
* [Status](#status)
* [Editions](#editions)
* [Devices](#devices)
* [Build, test, deploy](#build-test-deploy)
* [Design](#design)
* [Licence](#licence)

## The face

There are no digits. Read it like an analog watch:

* the **hour** is the large paw, red unless you change it, just inside the trail, which moves a step every 12 minutes;
* the **minute** is the large paw, coral unless you change it, just outside it;
* the **seconds** are the trail: the newest print is the brightest, and the prints behind it fade until
  the oldest, a minute old, is gone.

Short lines at the rim mark the hours, with a longer and wider one at 12.

The **eyes** blink with the time. The right one half closes as a minute begins, both as an hour
begins, and both half close for a second now and then, as a sleepy cat's do.

With the watch's always-on display set, only the hour and the minute paws stay on the screen between
glances, dimmed behind a fine mesh that moves every minute, so that they do not mark the screen. This
is a stand-in until always-on has a design of its own.

## Settings

Every setting is on the watch, in the face's *Customize* menu, and on the phone, in the Connect IQ app.
On the watch, select steps a setting to its next value.

| Setting | Values | Default |
|:--|:--|:--|
| Trail length | 15, 30, 45 or 60 s | 60 s |
| Hour and minute | on the trail, inner ring | on the trail |
| Hour colour | cream, red, coral, amber, rose, pink, mint, sky | red |
| Minute colour | the same | coral |
| Trail colour | the same | cream |
| Newest print | as the trail, or any of the same | as the trail |
| Eye colour | amber, green, blue | green |
| Eyes | sleepy, relaxed, alert, wide open | wide open |
| Pupils | slit, narrow, medium, wide | medium |
| Minute and hour blink | half, full, off | half |
| Casual blink | off, about every 3, 6, 10, 20 or 30 s | about every 10 s |
| Hour ticks | on, off | on |
| Nose | on, off | on |

With *inner ring*, the hour and minute paws walk a ring of their own inside the trail, the minute the
smaller of the two; the hour ticks stay at the rim, outside the trail.

## Status

In development towards 0.1.0, the first release. Not in the Connect IQ store yet. What changes between
releases is in [`CHANGELOG.md`](CHANGELOG.md).

## Editions

Cateye Time is laid out as two store apps built from one source tree: **Cateye Time**, Lite, the free
edition, and **Cateye Time Premium**, the paid one. The first release, 0.1.0, is published as Lite
alone; Premium is built but not released for now. What it would add is not decided yet (today the
two differ in their names alone). A third build, **Cateye Time Dev**, is for development only: it
switches between the two and measures the face on the watch
([`docs/development.md`](docs/development.md#the-development-build)).

## Devices

Garmin watches with an AMOLED screen and Connect IQ 5.0 or newer: 50 round ones, and the rectangular
Venu Sq 2 and Venu X1, where the face is a circle 96 % as wide as the screen, with the corners black. Not the
Instinct Crossover AMOLED, whose hands would pass over the face. The face was designed on an epix Pro
(Gen 2) 47 mm. The list, and why other screens are left out, is in [`docs/devices.md`](docs/devices.md).

## Build, test, deploy

```bash
git clone https://github.com/wkusnierczyk/garmin-cateye-time.git
cd garmin-cateye-time
make build       # the development build, CateyeTimeDev.prg, for the epix Pro (Gen 2) 47 mm
make run         # ... and into the simulator
make test        # the unit tests
make sideload    # onto the watch connected over USB
make help        # every target and variable
```

You need [Git LFS](https://git-lfs.com/) before cloning, the Connect IQ SDK and a developer key. The
details are in [`docs/development.md`](docs/development.md).

## Design

* [`design/DESIGN.md`](design/DESIGN.md): the design, with decisions, proposals and open questions
* [`design/canvas/`](design/canvas/): source of the interactive mockups the design was worked out on

## Licence

[MIT](LICENSE).
