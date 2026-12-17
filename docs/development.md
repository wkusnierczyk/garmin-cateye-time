# Development

## What you need

* [Git LFS](https://git-lfs.com/), installed before cloning: the PNG files are LFS objects. Without it a
  clone has small text files in their place, which `monkeyc` compiles without a word.
* The [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) and the definitions of the devices
  in `manifest.xml`, from the SDK manager. The `Makefile` follows whichever SDK is selected there.
* A developer key. The `Makefile` looks for `../garmin-keys/developer_key` beside the repository; pass
  another with `DEV_KEY=/path/to/developer_key`.
* `make` and Python 3. To draw the artwork or the icons, Pillow 11.3.0 and `garmin-graphics-generator` 0.8.1
  for the Python that `GRAPHICS_PYTHON` names ([`graphics.md`](graphics.md)). For `make sideload`, `libmtp` (`brew install libmtp`).

macOS and Linux are supported. On Linux, pass `SDK_BIN=/path/to/sdk/bin`.

## Targets

`make help` lists every target and variable. The ones used most:

| Command | Does |
|:--|:--|
| `make build` | builds the `.prg` for `DEVICE` (default `epix2pro47mm`) |
| `make run` | builds and loads it into the simulator |
| `make test` | runs the unit tests in the simulator |
| `make check` | the consistency checks, which need no SDK |
| `make artwork` | draws the paws and the eyes again for every resolution ([`graphics.md`](graphics.md)) |
| `make sideload` | builds for the watch connected over USB and copies it there |
| `make export` | the signed store bundle, `export/CatpawTime-<version>.iq` |

`EDITION=lite`, the default, or `EDITION=premium` picks the edition.

## Layout

| Path | Contents |
|:--|:--|
| `source/` | the face; `Options.mc` lists the settings (`make check-settings` holds it, the phone's screen and the properties together); `source/utils/` the arithmetic, `source/tests/` its tests |
| `resources/` | what every product shares |
| `resources-round-<W>x<H>/` | the artwork for one resolution, written by `make artwork` |
| `premium/` | what Premium alone has |
| `monkey.jungle` | the build settings both editions share; `lite.jungle` and `premium.jungle` add each edition's |
| `manifest.xml`, `manifest-premium.xml` | the editions' manifests |
| `design/` | the design and its mockups |
| `tools/` | the scripts behind the `Makefile` |

`make check-lite` proves that nothing of Premium reaches Lite: it builds Lite with and without the
Premium files and compares the two byte for byte.

## CI and releases

[`build.yml`](../.github/workflows/build.yml) runs on every push to `main` or a `dev-*` branch and on every
pull request: the checks, both editions for every resolution, both store bundles, and the unit tests at
every resolution.

A `v*` tag on `main` starts [`release.yml`](../.github/workflows/release.yml), which signs both editions'
bundles and drafts a GitHub release with them. It refuses a tag unless the manifests, a dated section in
`CHANGELOG.md` and the store texts (`store/<edition>/description.txt` and `whats-new-<version>.txt`) are
in place; `make check-release VERSION=x.y.z` says beforehand what is missing.

The key is the `DEVELOPER_KEY` secret of the `release` environment, the DER file in base64, and only a
`v*` tag can reach it. Uploading a bundle to the Connect IQ store is done by hand, and publishes at once.
