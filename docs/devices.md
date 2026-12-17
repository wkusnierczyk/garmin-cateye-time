# Devices

Catpaw Time supports every watch that has

* an **AMOLED** screen: the trail fades through many steps of brightness and the irises are gradients,
  which a 64-colour MIP screen turns into a few visible bands;
* a **round** screen: the trail is a ring just inside the rim;
* **Connect IQ 5.0** or newer.

[`manifest.xml`](../manifest.xml) has the list, and `manifest-premium.xml` the same one
(`make check-manifests`). They come in five resolutions:

| Resolution | Artwork |
|:--|:--|
| 360 × 360 | `resources-round-360x360` |
| 390 × 390 | `resources-round-390x390` |
| 416 × 416 | `resources-round-416x416`, the reference |
| 454 × 454 | `resources-round-454x454` |
| 466 × 466 | `resources-round-466x466` |

The AMOLED watches with a rectangular screen (Venu Sq 2, Venu X1) are left out for now. Neither rule is
final: the policy is one of the open questions in
[issue #7](https://github.com/wkusnierczyk/garmin-catpaw-time/issues/7).
