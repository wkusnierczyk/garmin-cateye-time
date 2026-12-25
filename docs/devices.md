# Devices

Cateye Time supports every watch that has the following, but the Instinct Crossover AMOLED (below):

* an **AMOLED** screen, or a **MIP** screen of 64 colours (below);
* a **round** screen, or a **rectangular** one: the trail is a ring just inside the rim, and on a
  rectangle the face is a circle a little smaller than the largest that fits, centred, with the corners
  black;
* **Connect IQ 5.0** or newer.

[`manifest.xml`](../manifest.xml) has the list, and `manifest-premium.xml` the same one
(`make check-manifests`): 72 products, 53 AMOLED and 19 MIP, in eleven resolutions:

| Resolution | Screen | Products | Artwork |
|:--|:--|--:|:--|
| 218 × 218 | round, MIP: Forerunner 255S, 255S Music; no paws | 2 | `resources-round-218x218` |
| 240 × 240 | round, MIP: fēnix 7S, 7S Pro; no paws | 2 | `resources-round-240x240` |
| 260 × 260 | round, MIP: fēnix 7, 7 Pro, 8 Solar 47 mm, 9 Pro Solar 47 mm; Forerunner 255, 255 Music, 955; no paws | 8 | `resources-round-260x260` |
| 280 × 280 | round, MIP: fēnix 7X, 7X Pro, 8 Solar 51 mm, 9 Pro Solar 51 mm; Enduro 3, 4 | 7 | `resources-round-280x280` |
| 360 × 360 | round | 2 | `resources-round-360x360` |
| 390 × 390 | round | 18 | `resources-round-390x390` |
| 416 × 416 | round | 13 | `resources-round-416x416`, the reference |
| 454 × 454 | round | 16 | `resources-round-454x454` |
| 466 × 466 | round | 1 | `resources-round-466x466` |
| 320 × 360 | rectangular: Venu Sq 2, Venu Sq 2 Music | 2 | `resources-rectangle-320x360`, drawn for a 308 px circle |
| 448 × 486 | rectangular: Venu X1 | 1 | `resources-rectangle-448x486`, drawn for a 430 px circle |

The fēnix 7 Pro and 7X Pro each have a Solar Edition without Wi-Fi, a product of its own, counted here;
the fēnix 7 product is also the quatix 7, and the fēnix 7X the tactix 7, quatix 7X Solar and Enduro 2.

On a rectangular screen the face keeps its shape: it is drawn in a circle 96 % as wide as the screen,
an even number of pixels, centred (308 px on the Venu Sq 2, with 6 px at either side and 26 px above and
below; 430 px on the Venu X1, with 9 px at either side and 28 px above and below), and nothing is drawn
in the corners. At the full width the hour ticks at 3 and 9 o'clock would reach the screen's flat sides;
at 96 % they stand 6 px clear of them on the Venu Sq 2 and 10 px on the Venu X1 (the owner's pick, 18
December 2026, [issue #36](https://github.com/wkusnierczyk/garmin-cateye-time/issues/36)).

## MIP screens

The MIP watches with Connect IQ 5.0 or newer, 8-bit, round (owner, 19 December 2026, after a try on a
fēnix 7X Solar, [issue #22](https://github.com/wkusnierczyk/garmin-cateye-time/issues/22);
[issue #61](https://github.com/wkusnierczyk/garmin-cateye-time/issues/61)):

* **The colours are as on AMOLED.** The screen has 64 colours, and snaps each to the nearest: the trail's
  fade becomes a few flat bands, and its oldest prints, the darkest, turn black, so a 60 s trail shows
  about 48 s; Coral and Amber become the same orange. Accepted as they are. The irises alone have MIP
  colours of their own (issue #71): flat, exact 64-colour values, the rainbows six crisp bands, with
  no fibres or shadow, where the gradients became a coarse speckle; and no *Intensity*, which leaves the
  watch's menu there.
* **No always-on scene.** A MIP screen cannot burn in, and is on all the time: when the watch leaves high
  power, a few seconds after a glance, the face stays as it is awake, updated once a minute, with the
  eyes open and the trail as it stands at that update. No blink is drawn then: the update comes at the
  minute's change, where the minute's blink would hold the right eye shut for the whole minute. A raised
  wrist brings back high power, and with it the blinks, the first one as you look. The face tells the
  screens apart by `System.getDeviceSettings().requiresBurnInProtection`.
* **No paws below 280 px** (owner, 19 December 2026, issue #61). At 280 px the prints are about 11 px
  across, acceptable; at 218, 240 and 260 px they would be 8 to 10 px. There the face has no trail: the
  seconds paws are off and cannot be turned on, and *Seconds paws* and the trail's settings leave the
  watch's menu (the phone keeps them, doing nothing). That is the Forerunner 255S, 255S Music, 255, 255
  Music and 955; the fēnix 7S, 7S Pro, 7, 7 Pro (with its Solar Edition), 8 Solar 47 mm and 9 Pro Solar
  47 mm. The fēnix 7X, 7X Pro, 8 Solar 51 mm and 9 Pro Solar 51 mm and the Enduro 3 and 4, at 280 px,
  have the paws.

The 51 other 8-bit MIP watches (the fēnix 5 and 6, the Forerunner 245, 645, 745, 935 and 945, the
vívoactive 3 and 4, the MARQ (Gen 1), and others) have Connect IQ 3 or older, below the face's 5.0.
The 1- and 4-bit MIP screens (the Instinct watches, the fēnix 3, older Forerunners) cannot show the
face's colours at all.

## Left out

Left out (owner, 17 December 2026, [issue #7](https://github.com/wkusnierczyk/garmin-cateye-time/issues/7)):
the **Instinct Crossover AMOLED**, whose physical hands pass over the face.
