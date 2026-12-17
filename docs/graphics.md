# Graphics

## The artwork

Everything the face draws is written by [`tools/make-artwork.py`](../tools/make-artwork.py) from the
outlines in [`design/DESIGN.md`](../design/DESIGN.md), once for each resolution, into
`resources-round-<W>x<H>/`. Nothing there is edited by hand: change the tool, then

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
| `Hands` | the same for the hour and minute paws on the trail |
| `RingHour`, `RingMinute` | the same for the two paws on the inner ring |
| `Ticks` | a 5-second dot (`A`) and the one at 12 o'clock (`B`) |
| `Nose` | the nose (`A`) |
| `Veil` | the mesh over the paws in always-on (`A`) |
| `Pupils` | the four pupils, each for the left and the right eye, from `A` on |
| `LidsSleepy`, `LidsRelaxed`, `LidsAlert`, `LidsWide` | what the eyelids cover when open, half shut and shut, each for the left and the right eye |

The irises are the only shaded parts and are ordinary bitmaps, `Iris<Colour><Side>.png`.

The font sheets are grey, not white with an alpha channel: `monkeyc` takes a pixel's coverage from its
brightness and ignores the alpha, so a white sheet compiles without smooth edges and without a warning.
