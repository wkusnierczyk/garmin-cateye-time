# Cateye Time

![SOURCE](.github/badges/source.svg)
[![license](https://img.shields.io/badge/license-MIT-blue)](LICENSE)
[![Garmin build](https://img.shields.io/github/actions/workflow/status/wkusnierczyk/garmin-cateye-time/build.yml?branch=main&label=Garmin%20build&logo=github)](https://github.com/wkusnierczyk/garmin-cateye-time/actions/workflows/build.yml)
[![GitHub release](https://img.shields.io/github/v/release/wkusnierczyk/garmin-cateye-time?label=GitHub%20release&logo=github&color=orange)](https://github.com/wkusnierczyk/garmin-cateye-time/releases/latest)<br/>
![CONNECT IQ](.github/badges/connect-iq.svg)
[![Connect IQ](https://img.shields.io/badge/dynamic/regex?url=https%3A%2F%2Fapps.garmin.com%2Fapi%2FappsLibraryExternalServices%2Fapi%2Fasw%2Fapps%2Feb0e8421-f5c3-4ca6-82d7-1973d870cd5e&search=%22latestExternalVersion%22%3A%22v%3F%28%5B0-9.%5D%2B%29&replace=v%241&label=Connect%20IQ&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAxNiAxNiI%2BPHBhdGggZD0iTTggMS41IDE1IDE0LjVIMXoiIGZpbGw9IiNjMGMwYzAiIHN0cm9rZT0iI2MwYzBjMCIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWpvaW49InJvdW5kIi8%2BPC9zdmc%2B&color=007CC3)](https://apps.garmin.com/apps/eb0e8421-f5c3-4ca6-82d7-1973d870cd5e)
[![downloads](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fapps.garmin.com%2Fapi%2FappsLibraryExternalServices%2Fapi%2Fasw%2Fapps%2Feb0e8421-f5c3-4ca6-82d7-1973d870cd5e&query=%24.downloadCount&label=downloads&suffix=%2B&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAxNiAxNiI%2BPHBhdGggZD0iTTggMS41IDE1IDE0LjVIMXoiIGZpbGw9IiNjMGMwYzAiIHN0cm9rZT0iI2MwYzBjMCIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWpvaW49InJvdW5kIi8%2BPC9zdmc%2B&color=007CC3)](https://apps.garmin.com/apps/eb0e8421-f5c3-4ca6-82d7-1973d870cd5e)

![Cateye Time on five watches](store/lite/graphics/CateyeTimeHero-small.png)

A Garmin Connect IQ watch face with a cat. The seconds are a trail of paw prints walking round the rim
and fading behind the newest one, the time is written under the cat's nose and the date above the eyes,
and two cat eyes in the centre blink as the time changes.

Product page: [wkusnierczyk.github.io/garmin-cateye-time](https://wkusnierczyk.github.io/garmin-cateye-time/).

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
* [Performance](#performance)
* [Build, test, deploy](#build-test-deploy)
* [Design](#design)
* [Licence](#licence)

## The face

<img src="store/lite/graphics/CateyeTime1.png" align="right" width="200" alt="Cateye Time at 10:08, as it comes: green eyes, wide open, the date above them, and a cream trail of paw prints round the rim">

* The **time** is under the nose, hours and minutes, `H:MM`: on 24 hours or 12, as the watch is set.
  It is in the colour of the eyes unless you choose light grey. With *Time* off there is none: just
  the eyes, and the date above them.
* The **date** is above the eyes, `Sat 19 Dec`: the weekday, the day and the month, in English whatever
  the watch's language, in the time's colour. With *Date* off there is none. Always-on has none either.
* The **seconds** are the trail: the newest print is the brightest, and the prints behind it fade until
  the oldest, a minute old, is gone. With *Seconds paws* off there is no trail; the rest of the face
  stays as it is. On the watches with a screen narrower than 280 px (the fēnix 7S and 7S Pro, 7 and 7 Pro, 8 Solar
  47 mm and 9 Pro Solar 47 mm, the Forerunner 255, 255S and 955) there is no trail at all: the prints
  would be too small.

Short lines at the rim mark the hours, with a longer and wider one at 12.

The **eyes** blink with the time. The right one half closes as a minute begins, both as an hour
begins, and both half close for a second now and then, as a sleepy cat's do, and once as you raise
your wrist to look. With *Casual blink* off they do neither, and only the minute's and the hour's
blinks remain.

<img src="store/lite/graphics/CateyeTime4.png" align="right" width="200" alt="Cateye Time in always-on at 10:08: the hour over the minutes, the cat's eyes between them">

With the watch's always-on display set, the time stays on the screen between glances, large and
stacked: the hour over the minutes, always two digits (`09`, and `01` to `12` on 12 hours), and between
them, in place of a colon, the cat's two eyes in their colour, as open and with the pupils you choose
for them awake. The digits follow *Time colour* too: the colour of the eyes, or a light grey. A
fine mesh over it all moves every minute, so that no pixel stays lit for more than a minute and the
screen is not marked; under 10 % of the screen is lit at any time. That is on an AMOLED screen; a MIP
screen, which cannot be marked, keeps the whole face between glances, updated once a minute, with the
eyes open.

## Settings

Every setting is on the watch, in the face's *Customize* menu, and on the phone, in the Connect IQ app.
On the watch, select steps a setting to its next value.

| Setting | Values | Default |
|:--|:--|:--|
| Seconds paws | on, off | on |
| Trail length | 15, 30, 45 or 60 s | 60 s |
| Time colour | eyes, light grey | eyes |
| Time | on, off | on |
| Trail colour | cream, red, coral, amber, rose, pink, mint, sky | cream |
| Newest print | as the trail, or any of the same | as the trail |
| Eye colour | amber, green, blue | green |
| Eyes | sleepy, relaxed, alert, wide open | wide open |
| Pupils | slit, narrow, medium, wide | medium |
| Minute and hour blink | half, full, off | half |
| Casual blink | off, about every 3, 6, 10, 20 or 30 s | about every 10 s |
| Hour ticks | on, off | on |
| Nose | on, off | on |
| Date | on, off | on |

With *eyes*, the time and the date take the colour of the eyes, whichever you choose: amber, green or
blue. The always-on time follows *Time colour*, *Eye colour*, *Eyes* and *Pupils* too.

*Time* off takes the time from under the nose, awake, and on a MIP screen between glances too, which
show the awake face. On an AMOLED screen the always-on time stays, as it is the whole always-on face.
*Time colour* still colours the date.

With *Seconds paws* off, the trail's settings (*Trail length*, *Trail colour*, *Newest print*) leave
the watch's menu, and come back when the paws are on again. The phone's list keeps them; there they
do nothing until the paws are on. On a watch with no paws (below 280 px, above), *Seconds paws* leaves the menu too,
and the phone's paws and trail settings do nothing.

Last in the watch's menu, *About* shows the version on the watch, the build (the commit it was made
from) and a contact address, then the font's credit and licence; select there, or a tap, shows the
licence's full text. Up and down, or a swipe, scroll.

<p>
<img src="store/lite/graphics/CateyeTime2.png" width="200" alt="Cateye Time with amber eyes, alert, with slit pupils, and a coral trail whose newest print is amber">
<img src="store/lite/graphics/CateyeTime3.png" width="200" alt="Cateye Time with blue eyes and wide pupils, a sky trail, and the time in light grey">
</p>

The store and README images are generated: [`docs/graphics.md`](docs/graphics.md#store-and-readme-images).

## Status

0.2.0 is the latest release, of Lite alone ([Editions](#editions)), in the Connect IQ store as
[Cateye Time](https://apps.garmin.com/apps/eb0e8421-f5c3-4ca6-82d7-1973d870cd5e).
What changes between releases is in [`CHANGELOG.md`](CHANGELOG.md).

## Editions

**Cateye Time** is free, with every setting. The repository is laid out for two store apps built from
one source tree, Lite and **Cateye Time Premium**, the paid one; a Premium edition will be split off
only if new functionality calls for one, and until then it is built but not released (today the two
differ in their names alone). A third build, **Cateye Dev**, is for development only: it
switches between the two and measures the face on the watch
([`docs/development.md`](docs/development.md#the-development-build)).

## Devices

Garmin watches with Connect IQ 5.0 or newer and an AMOLED or a 64-colour MIP screen, 72 products: 50
round AMOLED ones; the rectangular Venu Sq 2 and Venu X1, where the face is a circle 96 % as wide as the
screen, with the corners black; and 19 round MIP ones, the fēnix 7, 8 Solar and 9 Pro Solar, the Enduro 3
and 4, and the Forerunner 255 and 955, where the colours are fewer and the face stays on between
glances, and those below 280 px have no paws. Not the Instinct Crossover AMOLED, whose hands would pass over the face. The face was designed
on an epix Pro (Gen 2) 47 mm. The list, and why other screens are left out, is in
[`docs/devices.md`](docs/devices.md).

## Performance

On an epix Pro (Gen 2) 47 mm, an update takes 8 ms at the median awake and 3 ms in always-on, and the
face does no background work. The battery is not measured yet. The figures:
[`docs/performance.md`](docs/performance.md).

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

The time is set in [Fredoka](https://github.com/hafontia/Fredoka-One), Light awake and Medium in
always-on, copyright 2016 The Fredoka Project Authors, under the
[SIL Open Font License 1.1](fonts/OFL-Fredoka.txt); the typeface is in [`fonts/`](fonts/), and how the
face's bitmap fonts are made from it is in
[`docs/graphics.md`](docs/graphics.md#the-time).
