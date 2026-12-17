# Catpaw Time

A Garmin Connect IQ watch face with a cat and no digits. The seconds are a trail of paw prints walking
round the rim and fading behind the newest one, the hour and the minute are two coloured paws on that
trail, and two cat eyes in the centre blink as the time changes.

"Catpaw Time" is a working title.

> **Note**  
> Catpaw Time is part of a [collection of unconventional Garmin watch faces](https://github.com/wkusnierczyk/garmin-watch-faces), where it is tracked as [`wkusnierczyk/garmin-watch-faces#59`](https://github.com/wkusnierczyk/garmin-watch-faces/issues/59). It has been developed for fun, as a proof of concept, and as a learning experience.
> It is shared _as is_ as an open source project, with no commitment to long term maintenance and further feature development.
>
> Please use [issues](https://github.com/wkusnierczyk/garmin-catpaw-time/issues) to provide bug reports, feature requests or any other comments.
>
> All feedback is wholeheartedly welcome.

## Contents

* [The face](#the-face)
* [Status](#status)
* [Editions](#editions)
* [Devices](#devices)
* [Build, test, deploy](#build-test-deploy)
* [Design](#design)
* [Licence](#licence)

## The face

There are no digits. Read it like an analog watch:

* the **hour** is the large red paw just inside the trail, which moves a step every 12 minutes;
* the **minute** is the large orange paw just outside it;
* the **seconds** are the trail: the newest print is the brightest, and the prints behind it fade until
  the oldest, a minute old, is gone. Small dots mark every fifth second, with a larger one at 12.

The **eyes** blink with the time. The right one half closes as a minute begins, both as an hour
begins, and both shut for a second now and then, as a cat's do.

On watches with the always-on display set, the screen is dark between glances for now.

## Status

In development towards 0.1.0, the first release. Not in the Connect IQ store yet. What changes between
releases is in [`CHANGELOG.md`](CHANGELOG.md).

## Editions

Catpaw Time is laid out as two store apps built from one source tree: **Catpaw Time**, Lite, the free
edition, and **Catpaw Time Premium**, the paid one. What each offers is not decided yet; until it is,
they differ in their names alone.

## Devices

Garmin watches with a round AMOLED screen and Connect IQ 5.0 or newer. The face was designed on an
epix Pro (Gen 2) 47 mm. The list, and why other screens are left out, is in
[`docs/devices.md`](docs/devices.md).

## Build, test, deploy

```bash
git clone https://github.com/wkusnierczyk/garmin-catpaw-time.git
cd garmin-catpaw-time
make build       # CatpawTime.prg for the epix Pro (Gen 2) 47 mm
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
