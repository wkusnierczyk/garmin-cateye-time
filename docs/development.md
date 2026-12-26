# Development

## What you need

* [Git LFS](https://git-lfs.com/), installed before cloning: the PNG files are LFS objects. Without it a
  clone has small text files in their place, which `monkeyc` compiles without a word.
* The [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) and the definitions of the devices
  in `manifest.xml`, from the SDK manager. The `Makefile` follows whichever SDK is selected there.
* A developer key. The `Makefile` looks for `../garmin-keys/developer_key` beside the repository; pass
  another with `DEV_KEY=/path/to/developer_key`.
* `make` and Python 3. To draw the artwork or the icons, Pillow 11.3.0 and `garmin-graphics-generator` 0.8.1
  for the Python that `GRAPHICS_PYTHON` names ([`graphics.md`](graphics.md)); to capture the store
  images, Docker as well. For `make sideload`, `libmtp` (`brew install libmtp`).

macOS and Linux are supported. On Linux, pass `SDK_BIN=/path/to/sdk/bin`.

## Targets

`make help` lists every target and variable. The ones used most:

| Command | Does |
|:--|:--|
| `make build` | builds the development build, `CateyeTimeDev.prg`, for `DEVICE` (default `epix2pro47mm`) |
| `make run` | builds and loads it into the simulator |
| `make test` | runs the unit tests in the simulator |
| `make check` | the consistency checks, which need no SDK |
| `make artwork` | draws the paw prints, the eyes and the time's digits again for every resolution ([`graphics.md`](graphics.md)) |
| `make graphics` | captures the store gallery and the README's pictures, and makes the hero, into `store/lite/graphics/` ([`graphics.md`](graphics.md#store-and-readme-images)) |
| `make sideload` | builds for the watch connected over USB and copies it there; for the development build, also creates its log file there |
| `make export EDITION=lite` | the signed store bundle, `export/CateyeTime-<version>.iq` (`EDITION=premium`: `CateyeTimePremium-<version>.iq`) |
| `make check-store` | builds all three and checks that nothing of the development build is in a store build |

`EDITION` picks the build: `dev`, the default, the [development build](#the-development-build);
`lite` and `premium` the store editions, which are built only when named. `make export` refuses `dev`.
`TRIAL=<product>` makes the development build for a product no manifest lists, to try the face on it
([below](#a-trial-on-another-watch)).

Every build, test and export first stamps the version (the edition's manifest's; Lite's
`manifest.xml` for the development and trial builds) and the commit, with `-dirty` for
uncommitted work, into `<edition>/resources-stamp/` (gitignored), which the watch's *About* page
shows. Outside a git checkout, name the commit: `APP_COMMIT=<seven hex digits>`.

## Layout

| Path | Contents |
|:--|:--|
| `source/` | the face; `Options.mc` lists the settings (`make check-settings` holds it, the phone's screen and the properties together); `source/utils/` the arithmetic, `source/tests/` its tests |
| `resources/` | what every product shares |
| `resources-<shape>-<W>x<H>/` | the artwork for one resolution, round or rectangular, written by `make artwork` |
| `premium/` | what Premium alone has |
| `dev/` | what the development build alone has: `dev/source/` its code, `dev/resources-base/` its name and switch |
| `store/lite/` | the store texts, `description.txt` and `whats-new-<version>.txt`, and in `graphics/` the store and README images |
| `capture/`, `graphics.jungle` | the capture build of `make graphics`, which freezes the clock; never shipped |
| `monkey.jungle` | the build settings every build shares; `lite.jungle`, `premium.jungle` and `dev.jungle` add each build's |
| `manifest.xml`, `manifest-premium.xml`, `manifest-dev.xml` | the manifests, one per build, each with its own application id; the development build shows Lite's version, read from `manifest.xml`, and `manifest-dev.xml`'s own version is not read (issue #76) |
| `design/` | the design and its mockups |
| `tools/` | the scripts behind the `Makefile` |

`make check-lite` proves that nothing of Premium or of the development build reaches Lite: it builds
Lite with and without their files and compares the two byte for byte. `make check-store` proves that
nothing of the development build is in a store binary: it checks each jungle's exclusions, every
line of them, and that no file a store build compiles declares or names a class of the development
build; then it searches the Lite and Premium `.prg` files and the files beside them, and every member
of each bundle in `export/`, for the development build's strings, ids and names, which it reads from
`dev/` (`tools/check-dev-leak.py`; `make check` runs the parts that need no build). `BUILD_DIR` and
`EXPORT_DIR` say where the builds and the bundles are, here and `export/` by default.

## The development build

The build to sideload and wear: an app of its own, **Cateye Dev**, beside a store install of either
edition. It has everything Premium has, a switch between Lite and Premium, and the instruments that
measure the face on the watch, which no store build carries.

* **The switch.** *Edition* in the face's menu on the watch (*Customize*), or *Premium edition* on the
  phone. Code that differs between the editions asks `Edition.isPremium()` at run time, so the switch
  reaches it; today the editions differ in their names alone.
* **No label.** The face looks as the store builds' do, awake and in always-on: a label under the
  nose disturbed it on the wrist. The face list names the build *Cateye Dev*, and *Edition* in
  its menu shows the edition it runs as.
* **The measurements.** Every update is timed and counted, by kind: awake, always-on, display off, and
  the one that makes the scene (the first after a start or a change of the settings). Besides: the
  wakes, the settings changed, the app's starts, the battery, and the least free memory after an
  update that drew.
* **What measuring costs in always-on**, where nothing of it is drawn: each update, three
  `System.getTimer` calls, a `System.getDisplayMode` (where the watch has it) and a histogram count; once a minute a
  `System.getSystemStats` for the battery; every ten minutes six `Storage.setValue` calls, about
  18 ms each on the watch, inside whichever update is running and in no histogram, so they lengthen
  that update without showing in its time; every two hours a summary line.
* **What browsing adds.** The face keeps updating under the menu and under the measurement screens,
  so time spent in them adds awake updates to the figures, and an *Edition* toggle or any setting
  changed there makes the scene again, one more scene-made update. Browse briefly, or reset after.

A watch sideloaded before the face was renamed
([issue #37](https://github.com/wkusnierczyk/garmin-cateye-time/issues/37)) has the old build installed
as *Catpaw Time Dev* (or *Catpaw Time*, *Catpaw Time Premium*), a separate app from the renamed one:
the watch files an app's settings and storage by its program's name, so `CateyeTimeDev.prg` starts
with default settings and no stored measurements. Before installing the renamed build:

1. If a day of measurement is running on the old build, photograph its four *Measurements* screens
   first; the figures live in its storage, which cannot be read back.
2. Copy its logs off: `GARMIN/Apps/LOGS/CatpawTimeDev.TXT` and `.BAK`.
3. After the renamed build is installed, remove *Catpaw Time Dev* in the watch's Connect IQ list;
   its `.prg` has left `GARMIN/Apps` at the watch's first restart anyway. Its files in
   `GARMIN/Apps/SETTINGS` and `DATA` (`CatpawTimeDev.*`) may stay behind; they can be deleted.

### A trial on another watch

To try the face on a watch it does not ship on yet, before that is decided, the development build is
made for it with `TRIAL`. The fēnix 7X Solar was the first, for the MIP screens
([issue #22](https://github.com/wkusnierczyk/garmin-cateye-time/issues/22)), which the face ships on
since [issue #61](https://github.com/wkusnierczyk/garmin-cateye-time/issues/61):

```bash
make sideload TRIAL=<product>
```

The manifests stay as they are, so nothing of the trial reaches a store build: `tools/trial.py` writes
`manifest-trial.xml`, `manifest-dev.xml` with the product added, and `trial/trial.jungle`, `dev.jungle`
naming it with the product's launcher icon; `make build`, `test`, `run` and `sideload` take them, and
refuse another `DEVICE`. `make sideload` refuses a watch that is not the product, as for an explicit
`DEVICE`, and the other targets refuse `TRIAL`, and so does `tools/trial.py` for a product a manifest
lists already. CI built the fēnix 7X's trial while it lasted; no trial is built there now. Both files
are build output, which `make clean` removes. It is the same app, **Cateye Dev**, with its log. The product needs its artwork
(`tools/make-artwork.py`'s screens) and an icon of its size; `tools/trial.py` refuses it without them.
`make sideload` without `TRIAL`, with such a watch plugged in, says the manifest does not list it.

### A day of measurement

The published figures are in [`performance.md`](performance.md).

1. `make sideload` installs `CateyeTimeDev.prg` and creates the empty log file
   `GARMIN/Apps/LOGS/CateyeTimeDev.TXT`, without which the watch logs nothing. Unplug the cable.
2. On the watch, choose the face, then in its menu *Reset measurements*: the figures start from there.
   Set the display to always-on for the always-on figures.
3. Wear it for the day. The figures are stored every ten minutes and when the face stops, so they
   survive a restart: one value per histogram and one for the rest, each written only with 8 KB
   free, since running out of memory inside a write cannot be caught. There are two copies, and a
   save writes the older one, then a header naming it, so a save cut short leaves the last whole one
   to read. A save without the room is skipped, counted on screen 3 and logged.
4. In the menu, *Measurements*: four screens, stepped through with up and down or a swipe, for a
   photograph each. Then pull the log (below).

The screens, each headed with its number, the edition and the hours since the reset:

| Screen | Shows |
|:--|:--|
| 1 | awake and always-on (`AOD`) updates: the count and the count an hour, the median and the 95th percentile, the largest and the mean, in ms |
| 2 | the same for the updates with the display off (`Off`), and for the updates that made the scene |
| 3 | the wakes (and an hour), the settings changed, the app's starts, the saves skipped |
| 4 | the reset's date and time, the battery then and now, its drop an hour (or that it was charged), the watch's own estimate in days, the least free memory and the memory the face has |

A percentile is the top of its bucket: exact to 15 ms, then up to a quarter too high, never too low
(`dev/source/DevPerf.mc`). The largest is exact, the mean truncated to whole ms.

### The log

The log has events, and a summary every two hours and when the face stops, never a line an update:
the file rotates into `CateyeTimeDev.BAK` at about 5 KB. Each line starts `CTD <month>-<day> <hh>:<mm>`.
The shape, with made-up figures:

```
CTD 12-17 08:05 reset Lite
CTD 12-17 08:05 start Lite 96.5%
CTD 12-17 10:05 P h=2.0 aw=1530/39/47/88/31 lo=6900/3/3/12/2 off=0/0/0/0/0 bld=2/223/223/240/231 wk=41 bat=96.5>94.1 free=74512
CTD 12-17 10:12 settings Premium
CTD 12-17 13:40 charged 71.0>76.0
CTD 12-17 18:40 stop
```

A summary gives the hours since the reset, then each kind (`aw` awake, `lo` always-on, `off` the
display off, `bld` the scene made) as count/median/95th percentile/largest/mean in ms, the wakes,
the battery at the reset and now (`c` after it when it was charged since the reset, which a
`charged` line, with the lowest reading and the first five percent or more above it, also marks once;
or when the watch said it was charging), and the least free memory
in bytes. Connecting the cable stops the face, so the last lines are its stop. Pull `.TXT` and `.BAK`
with `mtp-files` and `mtp-getfile <id> <name>`.

Not measured: the parts of an awake update (the trail, the eyes, the time) apart; the simulator's
profiler (`monkeyc --profile`) splits them, in proportion though not in time on the watch.

## CI and releases

[`build.yml`](../.github/workflows/build.yml) runs on every push to `main` or a `dev-*` branch and on every
pull request: the checks, both editions and the development build for every resolution, both store
bundles, the check that nothing of the development build is in them, and the unit tests of all three
at every resolution.

A `v*` tag on `main` starts [`release.yml`](../.github/workflows/release.yml), which signs the bundle
of each released edition and drafts a GitHub release with them. The released editions are `RELEASED` in
`tools/release-notes.py`: Lite alone, so Premium gets no bundle, version or store text (issue #7). It
refuses a tag unless the released manifests, a dated section in `CHANGELOG.md` and the store texts
(`store/<edition>/description.txt`, and `whats-new-<version>.txt` for an edition with a new version
at the tag) are in place;
`make check-release VERSION=x.y.z` says beforehand what is missing.

The key is the `DEVELOPER_KEY` secret of the `release` environment, the DER file in base64, and only a
`v*` tag can reach it. Uploading a bundle to the Connect IQ store is done by hand, and publishes at once.

## The product page

`docs/index.html`, served by GitHub Pages from `main`'s `/docs` at
[wkusnierczyk.github.io/garmin-cateye-time](https://wkusnierczyk.github.io/garmin-cateye-time/): the
playbook's product-page template (Matrix Time's), filled for one edition, with the face drawn live in
its header. Its fonts and images are under `docs/fonts/` and `docs/img/`, outside LFS
(`.gitattributes`), and `docs/_config.yml` keeps the `docs/*.md` pages and any theme off the site.
Its store buttons link to the face's [Connect IQ listing](https://apps.garmin.com/apps/eb0e8421-f5c3-4ca6-82d7-1973d870cd5e).
