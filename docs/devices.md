# Devices

Catpaw Time supports every watch that has the following, but the Instinct Crossover AMOLED (below):

* an **AMOLED** screen: the trail fades through many steps of brightness and the irises are gradients,
  which a 64-colour MIP screen turns into a few visible bands;
* a **round** screen, or a **rectangular** one: the trail is a ring just inside the rim, and on a
  rectangle the face is a circle a little smaller than the largest that fits, centred, with the corners
  black;
* **Connect IQ 5.0** or newer.

[`manifest.xml`](../manifest.xml) has the list, and `manifest-premium.xml` the same one
(`make check-manifests`): 53 products, in seven resolutions:

| Resolution | Screen | Products | Artwork |
|:--|:--|--:|:--|
| 360 × 360 | round | 2 | `resources-round-360x360` |
| 390 × 390 | round | 18 | `resources-round-390x390` |
| 416 × 416 | round | 13 | `resources-round-416x416`, the reference |
| 454 × 454 | round | 16 | `resources-round-454x454` |
| 466 × 466 | round | 1 | `resources-round-466x466` |
| 320 × 360 | rectangular: Venu Sq 2, Venu Sq 2 Music | 2 | `resources-rectangle-320x360`, drawn for a 308 px circle |
| 448 × 486 | rectangular: Venu X1 | 1 | `resources-rectangle-448x486`, drawn for a 430 px circle |

On a rectangular screen the face keeps its shape: it is drawn in a circle 96 % as wide as the screen,
an even number of pixels, centred (308 px on the Venu Sq 2, with 6 px at either side and 26 px above and
below; 430 px on the Venu X1, with 9 px at either side and 28 px above and below), and nothing is drawn
in the corners. At the full width the hour ticks at 3 and 9 o'clock would reach the screen's flat sides;
at 96 % they stand 6 px clear of them on the Venu Sq 2 and 10 px on the Venu X1 (the owner's pick, 18
December 2026, [issue #36](https://github.com/wkusnierczyk/garmin-catpaw-time/issues/36)).

Left out (owner, 17 December 2026, [issue #7](https://github.com/wkusnierczyk/garmin-catpaw-time/issues/7)):

* the **Instinct Crossover AMOLED**: its physical hands pass over the face;
* the **MIP** watches, for now: the fade and the irises would band in 64 colours. The decision waits for a
  try on a fēnix 7X Solar
  ([issue #22](https://github.com/wkusnierczyk/garmin-catpaw-time/issues/22)), with the development
  build made for it alone (`make sideload TRIAL=fenix7x`, [`development.md`](development.md#a-trial-on-another-watch)).
  Its artwork, `resources-round-280x280`, is drawn with the rest, though no manifest lists a 280 × 280
  product; it goes if MIP is left out.
