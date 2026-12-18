# Graphics

## The artwork

Everything the face draws is written by [`tools/make-artwork.py`](../tools/make-artwork.py) from the
outlines in [`design/DESIGN.md`](../design/DESIGN.md), once for each resolution (and for the fēnix 7X
Solar's 280 × 280, which no manifest lists, for its trial: [`devices.md`](devices.md)), into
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
| `Prints` | a seconds print for each of the 60 slots, already turned, from `0` on |
| `Digits` | the time: `0` to `9` and `:`, in Fredoka Light ([*The time*](#the-time)) |
| `Ticks` | an hour tick, a short radial line, for each hour, already turned, from `A` at 12 o'clock on; the one at 12 is longer and wider |
| `Nose` | the nose (`A`) |
| `AlwaysOnDigits` | the always-on time: `0` to `9` in Fredoka Medium, each centred in a cell as wide as the widest, the line as high as their ink ([*The time*](#the-time)) |
| `AlwaysOnEyes` | the always-on colon: the two eyes filled, for each openness from `A` (Sleepy) to `D` (Wide), and their pupils, for each pupil from `E` (Slit) to `H` (Wide), all in one cell as wide as the ink of `00`, with the gaps to the rows above and below |
| `Veil` | the mesh over the always-on block (`A`), a little larger than it |
| `Pupils` | the four pupils, each for the left and the right eye, from `A` on |
| `LidsSleepy`, `LidsRelaxed`, `LidsAlert`, `LidsWide` | what the eyelids cover when open, half shut and shut, each for the left and the right eye |

The irises are the only shaded parts and are ordinary bitmaps, `Iris<Colour><Side>.png`.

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
draws for the awake time, and Medium (weight 500) for the always-on one, `AlwaysOnDigits`, at 145 points
on the 416 px face and in proportion elsewhere (design/DESIGN.md §10). The bitmap font `Digits` holds `0` to `9` and the colon alone, at 42 points on the 416 px face
and in proportion to the face's side elsewhere (28 at 280 px, 46 at 454, 31 and 43 on the rectangles'
308 and 430 px faces). Each glyph is drawn at 8 times its size by the FreeType in Pillow's wheels and
averaged down, as the shapes are, so that the result does not hang on hinting and `make check-artwork`
gets the same pixels on macOS and on Linux; its cell is its advance, rounded, and the line the
typeface's ascent and descent. The tool checks the typeface's SHA-256 before it draws. At 416 px it
matches the `ttf2bmp` font of the mock-up the owner picked from (issue #38) to within a level or two of
grey on average, with the same ink boxes; the advances agree but for the `5`, a pixel narrower.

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
| venusq2             | 40 x 40 |
| venusq2m            | 40 x 40 |
