# Graphics

## The artwork

Everything the face draws is written by [`tools/make-artwork.py`](../tools/make-artwork.py) from the
outlines in [`design/DESIGN.md`](../design/DESIGN.md), once for each resolution ([`devices.md`](devices.md)), into
`resources-<shape>-<W>x<H>/`, named after Connect IQ's device family (`round-416x416`,
`rectangle-320x360`), which is how the watch picks them. On a rectangular screen everything is drawn
for the face's circle there, 96 % of the screen's width ([`docs/devices.md`](devices.md)). Nothing there is edited by
hand: change the tool, then

```bash
make artwork         # draw everything again
make check-artwork   # compare what is there with what the tool draws
```

Both need Python with Pillow at the version the `Makefile` names, since another version may draw an edge
differently. `GRAPHICS_PYTHON` names the Python to use.

The shapes are glyphs of bitmap fonts, because the watch draws a glyph in any colour and blends its
smooth edge with what is behind it:

| Font | Glyphs |
|:--|:--|
| `Prints` | a seconds print for each of the 60 slots, already turned, from `0` on; none on a face narrower than 280 px (218, 240, 260), which has no paws: there the id names the `Nose` font, never loaded as prints, and `screen/screen.xml` sets `SecondsPaws` false ([`devices.md`](devices.md#mip-screens)) |
| `Digits` | the time: `0` to `9` and `:`, in Fredoka Light ([*The time*](#the-time)) |
| `Date` | the date: the letters of the English weekdays' and months' abbreviations, `0` to `9` and the space, in Fredoka Medium, the line cut about the capitals' middle ([*The time*](#the-time)) |
| `Ticks` | an hour tick, a short radial line, for each hour, already turned, from `A` at 12 o'clock on; the one at 12 is longer and wider |
| `Nose` | the nose (`A`) |
| `AlwaysOnDigits` | the always-on time: `0` to `9` in Fredoka Medium, each centred in a cell as wide as the widest, and `:`, the line as high as the digits' ink ([*The time*](#the-time)) |
| `AlwaysOnEyes` | the always-on eyes, left of the time: the two eyes filled, for each openness from `A` (Sleepy) to `D` (Wide), and their pupils, for each pupil from `E` (Slit) to `H` (Wide), all in one cell, the wide-open pair's ink with the space to the time on its right |
| `Veil` | the mesh over the always-on block, a little larger than it, as two copies of `A` side by side: a glyph is at most 255 px wide, which `make artwork` checks |
| `Pupils` | the four pupils, each for the left and the right eye, from `A` on |
| `LidsSleepy`, `LidsRelaxed`, `LidsAlert`, `LidsWide` | what the eyelids cover when open, half shut and shut, each for the left and the right eye |

The irises are the only shaded parts and are ordinary bitmaps, the right eye's alone (the watch
mirrors it for the left, `Eyes.mirrored`): `Iris<Hue><Intensity>.png` for the seven hues (red, amber,
yellow, green, blue, violet, pink), Soft and Saturated, and `Rainbow<Band><Pupil><Intensity>.png` for the
two rainbows, one per pupil so that the named band is against the pupil (`design/DESIGN.md` §5.5). On
a MIP screen (280 px and narrower) they are flat colours of its 64, Soft's ids alone, with
`dithering="none"`; Saturated's ids name a 1-pixel stand-in, `None.png`, which the face never loads
there, and `screen/screen.xml` sets `FlatIrises`.

The font sheets are grey, not white with an alpha channel: `monkeyc` takes a pixel's coverage from its
brightness and ignores the alpha, so a white sheet compiles without smooth edges and without a warning.

## The time

The time's digits are Fredoka Light, a rounded sans serif by The Fredoka Project Authors, under the SIL
Open Font License 1.1, which declares no Reserved Font Name:

| File | What |
|:--|:--|
| [`fonts/Fredoka-VF.ttf`](../fonts/Fredoka-VF.ttf) | the typeface, [google/fonts](https://github.com/google/fonts)' `ofl/fredoka/Fredoka[wdth,wght].ttf` at commit `9fafeffb0e3eb30a65af162335a04498692279f8`, unchanged; SHA-256 `2ba02e68b152868aef9ba28e24b3648c7d457fe6f25c761f2c2c53fb61a73fc8` |
| [`fonts/OFL-Fredoka.txt`](../fonts/OFL-Fredoka.txt) | its licence, `ofl/fredoka/OFL.txt` at the same commit |

It is a variable font; Light (weight 300, normal width) is its default instance, which `make artwork`
draws for the awake time, and Medium (weight 500) for the always-on one, `AlwaysOnDigits`, at 68 points
on the 416 px face and in proportion elsewhere (design/DESIGN.md §10). The bitmap font `Digits` holds `0` to `9` and the colon alone, at 42 points on the 416 px face
and in proportion to the face's side elsewhere (22, 24, 26 and 28 on the MIP screens' 218, 240, 260 and 280 px, 46 at 454, 31 and 43 on the rectangles'
308 and 430 px faces). Each glyph is drawn at 8 times its size by the FreeType in Pillow's wheels and
averaged down, as the shapes are, so that the result does not hang on hinting and `make check-artwork`
gets the same pixels on macOS and on Linux; its cell is its advance, rounded, and the line the
typeface's ascent and descent. The tool checks the typeface's SHA-256 before it draws. At 416 px it
matches the `ttf2bmp` font of the mock-up the owner picked from (issue #38) to within a level or two of
grey on average, with the same ink boxes; the advances agree but for the `5`, a pixel narrower.

The date, `Sat 19 Dec`, is Fredoka Medium (weight 500, as always-on's digits), the bitmap font `Date`,
at 30 points on the 416 px face, its capitals 21 px tall, and in proportion elsewhere (16, 17, 19 and 20
on the MIP screens' 218, 240, 260 and 280 px, 26 at 360, 28 at 390, 33 at 454, 34 at 466, 22 and 31 on
the rectangles' 308 and 430 px faces; design/DESIGN.md §4.5). It holds only what the date is written with: the 27 letters, capital and small, of the weekdays'
and months' English abbreviations (`DATE_WORDS`, which `source/utils/Clock.mc` repeats), the digits and
the space. Its line is cut about the capitals' middle, as high as the ascent above and the descent
below it need, so that the face, drawing it centred (`TEXT_JUSTIFY_VCENTER`), centres the capitals on
the date's point, whatever the descenders of `May`, `Aug` and `Sep`. `make check-date`
(`tools/check-date.py`) lays out every date the face can write in it, on every resolution, and fails
if their ink would come within 7 % of the face's side of the eyes, the seconds prints or the hour
ticks; it fails too if a character of a date is not in the font, which the watch would leave out.

## The launcher icon

[`tools/launcher_icon.py`](../tools/launcher_icon.py) draws the icon from the face's own shapes: one green eye,
wide open with the slit pupil, filling the icon.
[`garmin-graphics-generator`](https://github.com/wkusnierczyk/garmin-graphics-generator) writes it at
every size the products ask for into `resources-icon-<size>/`, with the mapping in `monkey.jungle` and the
table below:

```bash
make icons         # after a change to the drawing or to the products
make check-icons   # in CI too; needs no SDK
make check-icon-sizes   # each product's icon against its device's launcherIcon; needs the SDK's devices
```

The store cover, `store/lite/graphics/CateyeTimeCover.png`, is the face's left eye at the 500 × 500
the store asks for, under its 300 KB limit: about 65 % of the width (its box 75 %), the iris flat `#A9CF3E`, so that the
top-right corner stays free for a Premium star
([issue #59](https://github.com/wkusnierczyk/garmin-cateye-time/issues/59)). `make icons` writes it too, and `make check-icons` checks its
pixels, size and weight with the icons'.

`check-icons` compares the sizes with the SDK's device definitions only where it finds them, so CI's
checks job, which has none, would pass a product mapped to the wrong size. `check-icon-sizes` fails
without them, and CI runs it in the build job, in the tester image.

Each supported product is mapped to the icon its device asks for:

| Product             |    Icon |
| :------------------ | ------: |
| approachs7047mm     | 70 x 70 |
| d2airx10            | 70 x 70 |
| venu2               | 70 x 70 |
| venu2plus           | 70 x 70 |
| venu3               | 70 x 70 |
| venu3s              | 70 x 70 |
| approachs7247mm     | 65 x 65 |
| d2mach2             | 65 x 65 |
| d2mach2pro          | 65 x 65 |
| fenix847mm          | 65 x 65 |
| fenix8pro47mm       | 65 x 65 |
| fenix947mm          | 65 x 65 |
| fenix9pro47mm       | 65 x 65 |
| fenix9pro51mm       | 65 x 65 |
| fr57047mm           | 65 x 65 |
| fr965               | 65 x 65 |
| fr970               | 65 x 65 |
| marq3               | 65 x 65 |
| venu445mm           | 65 x 65 |
| venux1              | 65 x 65 |
| venu2s              | 61 x 61 |
| approachs7042mm     | 60 x 60 |
| approachs7243mm     | 60 x 60 |
| d2mach1             | 60 x 60 |
| descentg2           | 60 x 60 |
| descentmk343mm      | 60 x 60 |
| descentmk351mm      | 60 x 60 |
| epix2               | 60 x 60 |
| epix2pro42mm        | 60 x 60 |
| epix2pro47mm        | 60 x 60 |
| epix2pro51mm        | 60 x 60 |
| fenix843mm          | 60 x 60 |
| fenix943mm          | 60 x 60 |
| fenix9pro43mm       | 60 x 60 |
| fenixe              | 60 x 60 |
| fr265               | 60 x 60 |
| fr265s              | 60 x 60 |
| instinct3amoled45mm | 60 x 60 |
| instinct3amoled50mm | 60 x 60 |
| marq2               | 60 x 60 |
| marq2aviator        | 60 x 60 |
| approachs50         | 56 x 56 |
| vivoactive5         | 56 x 56 |
| fr165               | 54 x 54 |
| fr165m              | 54 x 54 |
| fr170               | 54 x 54 |
| fr170m              | 54 x 54 |
| fr57042mm           | 54 x 54 |
| fr70                | 54 x 54 |
| venu441mm           | 54 x 54 |
| vivoactive6         | 54 x 54 |
| enduro3             | 40 x 40 |
| enduro4             | 40 x 40 |
| fenix7              | 40 x 40 |
| fenix7pro           | 40 x 40 |
| fenix7pronowifi     | 40 x 40 |
| fenix7s             | 40 x 40 |
| fenix7spro          | 40 x 40 |
| fenix7x             | 40 x 40 |
| fenix7xpro          | 40 x 40 |
| fenix7xpronowifi    | 40 x 40 |
| fenix8solar47mm     | 40 x 40 |
| fenix8solar51mm     | 40 x 40 |
| fenix9prosolar47mm  | 40 x 40 |
| fenix9prosolar51mm  | 40 x 40 |
| fr255               | 40 x 40 |
| fr255m              | 40 x 40 |
| fr255s              | 40 x 40 |
| fr255sm             | 40 x 40 |
| fr955               | 40 x 40 |
| venusq2             | 40 x 40 |
| venusq2m            | 40 x 40 |

## Store and README images

`make graphics` captures the store gallery and the README's pictures, and makes the hero, into
`store/lite/graphics/`, on the epix Pro (Gen 2) 47 mm; `make preview` captures the same frames at
full size onto a labelled contact sheet, `.dev/scratchpad/preview/contact-sheet.png`, for review.

| File | What |
|:--|:--|
| `CateyeTimeCapture.png` | the first frame's screen, 416 × 416, nothing around it |
| `CateyeTime1.png` to `CateyeTime6.png` | the gallery, and the README's: the watch around the face, 200 px wide |
| `CateyeTimeHero.png`, `CateyeTimeHero-small.png` | the store's hero, 1440 × 720, and the README's banner, 900 × 450: five watches ([*The hero*](#the-hero)) |
| `CateyeTimeCover.png` | the store cover, from `make icons` ([*The launcher icon*](#the-launcher-icon)), the left eye, smaller and flat |

Each image is a moment and a set of settings, listed in
[`tools/make-graphics.py`](../tools/make-graphics.py), every one on Friday 18 December 2026, so that the
date is `Fri 18 Dec` in all of them: the face as it comes, at 10:08:42; amber eyes,
alert, with slit pupils, and a coral trail whose newest print is amber; blue eyes with wide pupils, a
sky trail and the time in light grey; always-on; red pupil rainbow eyes, saturated, with a pink
trail whose newest print is red; and *Split*'s odd eyes, blue and amber, with narrow pupils and a sky
trail whose newest print is amber. The rainbow and *Split* come after always-on (issue #80), so that
the first four files keep the numbers they have in the store. Each frame is a build of its own through
`graphics.jungle`, with its settings as the properties' defaults: the capture build puts `capture/` on
the source path, whose `Now.mc` answers the clock, the date, the casual blink's seconds and the
display mode from the frame's moment, in place of [`source/Now.mc`](../source/Now.mc)'s (`(:live)`, which it
excludes). So each frame shows a given second, the same on every run, the eyes are open and
always-on can be drawn, which the simulator will not do without its window; everything is drawn by the face's own code in the real simulator, and
the same face draws the same images. The capture build is never shipped: with `capture/` on any other
build's path, or the exclusion dropped, the build stops with `Redefinition of 'clockTime' in '$.Now'`.

The captures run the simulator in a container, CI's tester image, so they need Docker and nothing
else: no desktop simulator, no SDK and no screen-recording permission. The image is a private package
(`docker login ghcr.io`); it is amd64 only, and on an arm64 Mac it runs emulated (`PLATFORM`, by default
`linux/amd64`). They also need
[`garmin-graphics-generator`](https://github.com/wkusnierczyk/garmin-graphics-generator) 0.8.1 or newer
with Pillow 11.3.0, in `GRAPHICS_PYTHON`, as the icons do, and the heroes uv's `uvx`.

Run `make graphics` again whenever what the face draws changes: nothing reports the images stale.

The product page (`docs/index.html`) serves copies from `docs/img/`, outside LFS, which `make graphics`
does not write: after it, copy the gallery's PNGs and `CateyeTimeCapture.png` there unchanged
(`cp store/lite/graphics/CateyeTime[1-6].png store/lite/graphics/CateyeTimeCapture.png docs/img/`),
and make the banner's webp from the small hero,
`cwebp -q 85 store/lite/graphics/CateyeTimeHero-small.png -o docs/img/CateyeTimeHero-small.webp`.
Nothing checks the copies either.

### The hero

The store's hero must be exactly 1440 × 720. A hero shows an odd number of watches, five, never one
per gallery frame (the owner, 2026-12-14, in `garmin-hero-generator`'s
[design](https://github.com/wkusnierczyk/garmin-hero-generator/blob/main/docs/design.md), *How many
watches*; PR #48): five screens of the six gallery scenes, on five epix Pro watches, left to right
amber, blue, the face as it comes in the centre and largest, the rainbow and always-on, so that a
colourful screen stands on each side (the owner, 26 December 2026, PR #81); *Split* is left out, its
two colours already in the amber and the blue eyes (issue #80). `tools/make-graphics.py` can add a
frame for the hero alone (`gallery=False`) should the gallery ever have too few scenes; until 0.3.1
the fifth was one, green eyes, sleepy, with a mint trail.

`make graphics` makes both heroes with the family's hero generator,
[`ghg`](https://github.com/wkusnierczyk/garmin-hero-generator), as Ferrata Time does, in one of its
five-watch layouts, `5a` to `5d`, each on white or on black (`ghg list --watches 5`): `HERO_LAYOUT`,
`5d-black`, the owner's pick (18 December 2026): five in a row on black, the centre one largest. `tools/make-graphics.py`'s
`HERO_ORDERS` says which screen fills which slot in each arrangement: the defaults in the largest, the
others round them. `make preview HERO_LAYOUTS="5a-white 5d-black"` makes a candidate hero in each
layout named, and a sheet of them, `.dev/scratchpad/preview/heroes.png`, for picking one.

Each hero is made at its own size, `--size 1440x720` and `--size 900x450`, never one resized from the
other. `ghg` places nothing at random, and it is pinned,
`garmin-hero-generator==0.2.1` with `pillow==13.0.0` and `numpy==2.5.5`, which its warp runs on, and run
through uv's `uvx`, which fetches them on a first run; so the same captures give the same heroes, byte for
byte, and there is nothing to roll or adopt. Look at the heroes before committing a bump of any of the
three. The heroes carry no name and no icon: the cover carries the eye.
