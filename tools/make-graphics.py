#!/usr/bin/env python3
"""Capture the face's store and README images, or a contact sheet of them for review (#17).

Adapted from Heartrate Time's tools/make-graphics.py (wkusnierczyk/garmin-heartrate-time#21),
itself from Climber Time's (wkusnierczyk/garmin-climber-time#7) and Matrix Time's
(wkusnierczyk/garmin-matrix-time#125). Capturing and composing are not this project's work:
`garmin-graphics-generator` runs the Connect IQ simulator in a container under Xvfb -- no GUI,
no desktop simulator, no macOS permission -- returns each frame as the device's screen and as
the SDK's watch render around it. The hero comes from the family's hero generator, ghg
(wkusnierczyk/garmin-hero-generator), as Ferrata Time's does (tools/store-graphics.py there). What
is here is what is specific to this face: which moments and settings, under which names, at which
sizes, on which product.

A moment, not a run of the clock. The face draws its trail from the clock's second, so a frame
taken against the real clock shows whatever second the capture lands on, and no two runs agree;
the eyes blink at random; and the simulator will not enter always-on without its window. Each frame is therefore a build of its own, compiled through graphics.jungle (layered
before the edition's jungle, which stays last), with capture/Frame.mc rewritten to name its
moment and whether it is always-on, and resources/properties/properties.xml rewritten to its
settings as the defaults; all of them in one container, the tree copied and never written to.
The face reads the clock, the casual blink's seconds and the display mode through source/Now.mc,
which the capture build replaces with capture/Now.mc; everything it draws is its own code in the
real simulator. That makes the captures deterministic: the same face draws the same images.

  store/lite/graphics/
    CateyeTimeCapture.png              the first frame's raw screen, nothing composited
    CateyeTime1.png .. 6.png           watch renders at 200px, for the store gallery and the
                                       README
    CateyeTimeHero.png                 five screens on five epix Pro watches (5d-black), 1440x720,
                                       the size the store takes, by ghg
    CateyeTimeHero-small.png           the same, made by ghg at 900x450: the README's banner

A hero always shows an odd number of watches, five by default, never one per gallery frame (owner,
18 December 2026, PR #48): five of the six gallery scenes, the rainbow among them and Split left
out (issue #80), fill ghg's layout HERO_LAYOUT; a hero frame alone (Shot.gallery) would join them
only if the gallery had too few scenes. ghg places nothing at random, and it is pinned with the
Pillow and numpy its warp runs on (GHG, GHG_WITH; playbook, reference/graphics.md, Store imagery),
so the same captures give the same heroes, byte for byte: nothing to roll or adopt. It runs
through uv's uvx, which fetches it on a first run. The heroes carry no name and no icon: the cover
carries the eye, and tools/launcher_icon.py draws it, through make icons; this script leaves it
alone.

--preview DIR writes no store image. It captures the same frames, keeps each watch render at
full size, and lays them out on DIR/contact-sheet.png for review.

Usage:
  tools/make-graphics.py                       regenerate the images in store/lite/graphics
  tools/make-graphics.py --preview DIR         the contact sheet instead, into DIR
  tools/make-graphics.py --background none     keep the transparency instead of white

Needs Docker running, the tester image CI uses (private: docker login ghcr.io),
garmin-graphics-generator GENERATOR_VERSION or newer for the python3 running this, and uv's uvx
(with the network on ghg's first run).
"""
import argparse
import calendar
import datetime
import os
import re
import shutil
import subprocess
import sys
import tempfile
from importlib.metadata import PackageNotFoundError, version
from itertools import takewhile
from typing import Dict, List, NamedTuple

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GRAPHICS = os.path.join(PROJECT, "store", "lite", "graphics")

# The product every capture is taken on: the Makefile's DEVICE default, and the one CI
# compiles and tests, so the images show what is verified. Its screen is 416x416.
DEFAULT_DEVICE = "epix2pro47mm"

# The image CI builds and tests in (.github/workflows/build.yml): SDK 9.3.0 and the device
# definitions, pinned by digest. Bump the two together. It is built for amd64 only, so an
# arm64 machine runs it emulated (the Makefile's PLATFORM).
DEFAULT_IMAGE = (
    "ghcr.io/wkusnierczyk/connectiq-tester@sha256:"
    "43c0f915cf5dbb721c87dabf36bcb0109ce33d42414e05c9472b53bc0b14914e"
)

# The capture build, before Lite's jungle, which is always last (monkey.jungle), and the files
# each frame rewrites (see the module docstring). 0.1.0 is published as Lite alone, with every
# setting (issue #7), so the images are Lite's.
JUNGLE = "monkey.jungle;graphics.jungle;lite.jungle"
FRAME_SOURCE = "capture/Frame.mc"
PROPERTIES = "resources/properties/properties.xml"

# The day every frame is on: the date the face draws above the eyes (§4.5), Fri 18 Dec, in every
# frame alike.
DATE = datetime.date(2026, 12, 18)

# Covers the face appearing and its first update with room to spare. The frozen clock draws the
# same frame at every update after it.
SETTLE = 2.0


class Shot(NamedTuple):
    """One image of the inventory: a moment, the settings that differ from the defaults, and
    whether it is always-on."""

    label: str
    hour: int
    minute: int
    second: int
    settings: Dict[str, str]
    always_on: bool = False
    # In the gallery, CateyeTime<n>.png; a frame that is not is the hero's alone.
    gallery: bool = True

    def epoch(self) -> int:
        """Wall-clock seconds since the epoch, as if UTC, which is how Frame.mc takes them."""
        moment = datetime.datetime.combine(
            DATE, datetime.time(self.hour, self.minute, self.second)
        )
        return calendar.timegm(moment.timetuple())

    def clock(self) -> str:
        if self.always_on:
            return f"{self.hour:02d}:{self.minute:02d}, always-on"
        return f"{self.hour:02d}:{self.minute:02d}:{self.second:02d}"


# The gallery, in the order the files are numbered: the face as it comes, two others of its
# looks, always-on, and two looks 0.3.0 brought (issue #80): a rainbow, Saturated, and Split. They
# come after always-on so that the first four files, already in the store, keep their numbers.
# A list setting's value is its index in source/Options.mc (the colours: 0 cream, 1 red, 2 coral,
# 3 amber, 4 rose, 5 pink, 6 mint, 7 sky; Newest print 0 is "as the trail", then the colours from
# 1; Eye colour 0 amber, 1 green, 2 blue, 3 red pupil rainbow, 4 violet pupil rainbow, 5 split;
# Intensity 0 soft, 1 saturated). Casual blink is off in every frame: the frozen clock never
# blinks anyway (capture/Now.mc), and off says so. 10:08, the hands' pose of a watch
# advertisement, reads the same on 12 and 24 hours, so the images do not depend on the
# simulator's setting.
SHOTS = (
    Shot("The defaults", 10, 8, 42, {"casualBlink": "0"}),
    Shot(
        "Amber eyes, alert, slit pupils; a coral trail, the newest print amber",
        10, 8, 27,
        {"casualBlink": "0", "irisColour": "0", "eyeOpenness": "2", "pupil": "0",
         "trailColour": "2", "leaderColour": "4"},
    ),
    Shot(
        "Blue eyes, wide pupils; a sky trail, the time light grey",
        10, 8, 55,
        {"casualBlink": "0", "irisColour": "2", "pupil": "3", "trailColour": "7",
         "timeColour": "1"},
    ),
    Shot("Always-on", 10, 8, 42, {"casualBlink": "0"}, always_on=True),
    Shot(
        "Red pupil rainbow eyes, saturated; a pink trail, the newest print red",
        10, 8, 34,
        {"casualBlink": "0", "irisColour": "3", "intensity": "1", "trailColour": "5",
         "leaderColour": "2"},
    ),
    Shot(
        "Split eyes, blue and amber, narrow pupils; a sky trail, the newest print amber",
        10, 8, 19,
        {"casualBlink": "0", "irisColour": "5", "pupil": "1", "trailColour": "7",
         "leaderColour": "4"},
    ),
)

CAPTURE_NAME = "CateyeTimeCapture.png"
GALLERY_NAME = "CateyeTime{index}.png"

# The family's sizes. The gallery's 200px is the width of the siblings' listings; the hero's
# 1440x720 is the only size the store takes (playbook, reference/graphics.md, Store imagery).
# ghg makes each hero at its own size: the banner is not the hero resized, which would not be
# byte for byte the same picture, and is made the one way always.
GALLERY_WIDTH = 200
HEROES = {"CateyeTimeHero.png": (1440, 720), "CateyeTimeHero-small.png": (900, 450)}

# The hero generator, pinned, and what its warp runs on, at the versions that made the committed
# heroes: ghg asks only for Pillow>=10.1 and numpy>=1.24, and another version can change its
# pixels. Bump them on purpose, and look at the heroes before committing them.
GHG = "garmin-hero-generator==0.2.1"
GHG_WITH = ("pillow==13.0.0", "numpy==2.5.5")
# The layout: one of ghg's five-watch ones, 5a to 5d, each white or black (ghg list --watches 5);
# the owner picked 5d-black (18 Dec 2026, PR #48): five in a row on black, the centre one largest, the
# face's black screens melting into the background. --hero-layout (HERO_LAYOUT) tries another.
HERO_LAYOUT = "5d-black"
# Which shot fills each slot, left to right, by index into SHOTS, per arrangement (a white layout
# and its black twin share one; ghg show <layout> lists the slots and their sizes): the defaults in
# the largest slot, the others round them; Split, the sixth, is left out, its two colours already
# in the amber and the blue eyes (issue #80). In 5d, the owner's balance (26 December 2026, PR #81):
# amber and blue on the left, the rainbow and always-on on the right, a colourful screen each side.
HERO_ORDERS = {
    "5a": (1, 4, 0, 2, 3),  # arc: 73, 83, 100, 82, 74 %
    "5b": (3, 0, 4, 1, 2),  # two near: 67, 100, 63, 87, 60 %
    "5c": (0, 4, 1, 2, 3),  # cascade from the largest: 100, 97, 90, 87, 79 %
    "5d": (1, 2, 0, 4, 3),  # row, centre largest: 58, 73, 100, 73, 58 %
}


def hero_order(layout: str):
    """The shots, by index, in the layout's slots; a layout this has no order for is refused."""
    order = HERO_ORDERS.get(layout.split("-")[0])
    if order is None or not re.fullmatch(r"5[a-d]-(white|black)", layout):
        sys.exit(f"unknown hero layout {layout}: the five-watch layouts are "
                 f"{', '.join(sorted(HERO_ORDERS))}, each -white or -black")
    return order

SHEET_NAME = "contact-sheet.png"
HEROES_SHEET_NAME = "heroes.png"
SHEET_COLUMNS = 2

# 0.6.0 brought several builds in one container, each with files laid over a copy of the
# tree, and the contact sheet; 0.8.1 is the release this was written and run against, and
# the minimum, as for the icons. The Makefile checks the same version.
GENERATOR = "garmin_graphics_generator"
GENERATOR_VERSION = "0.8.1"
INSTALL_HINT = """garmin-graphics-generator {version} or newer is needed, and {problem}.

Install it, with Pillow at the Makefile's GRAPHICS_PILLOW_VERSION, in the environment make
runs this in (GRAPHICS_VENV); this run used {python}. Or pass make
GRAPHICS_PYTHON=/path/to/python3."""

FRAME_TEMPLATE = """import Toybox.Lang;

// Written by tools/make-graphics.py for one capture build: {label}.
module Frame {{
    const MOMENT = {epoch};
    const ALWAYS_ON = {always_on};
}}
"""


def as_numbers(text: str):
    """A version as a tuple of integers, for comparing one release with another."""
    numbers = []
    for part in text.split("."):
        digits = "".join(takewhile(str.isdigit, part))
        if not digits:
            break
        numbers.append(int(digits))
    return tuple(numbers)


def load_generator():
    """Checks the shared generator is new enough, and returns what this uses of it."""

    def fail(problem):
        sys.exit(
            INSTALL_HINT.format(
                version=GENERATOR_VERSION, problem=problem, python=sys.executable
            )
        )

    try:
        installed = version(GENERATOR)
    except PackageNotFoundError:
        fail("it is not installed")
    if as_numbers(installed) < as_numbers(GENERATOR_VERSION):
        fail(f"{installed} is installed")
    try:
        from garmin_graphics_generator import sheet, variants
        from garmin_graphics_generator.capture import CaptureError
        from garmin_graphics_generator.shots import Build, ShotsError, take_builds
    except ImportError as error:
        fail(f"importing it failed: {error}")
    return {
        "Build": Build,
        "take_builds": take_builds,
        # Both: cutting the frames raises CaptureError, which is no ShotsError.
        "errors": (ShotsError, CaptureError),
        "sheet": sheet,
        "variants": variants,
    }


def frame_source(shot: Shot) -> str:
    """capture/Frame.mc for one shot's build."""
    return FRAME_TEMPLATE.format(
        label=f"{shot.label}, {shot.clock()}",
        epoch=shot.epoch(),
        always_on="true" if shot.always_on else "false",
    )


def properties(shot: Shot) -> str:
    """properties.xml with the shot's settings as their defaults."""
    with open(os.path.join(PROJECT, PROPERTIES), encoding="utf-8") as handle:
        text = handle.read()
    for key, value in shot.settings.items():
        pattern = re.compile(
            rf'(<property id="{re.escape(key)}" type="[a-z]+">)[^<]*(</property>)'
        )
        text, count = pattern.subn(rf"\g<1>{value}\g<2>", text)
        if count != 1:
            sys.exit(f"{shot.label}: no property {key} in {PROPERTIES}")
    return text


def capture(tools, shots: List[Shot], arguments, work: str):
    """Every shot a build, in one container; returns each one's frame, in order."""
    builds = [
        tools["Build"](
            f"{index:02d}",
            JUNGLE,
            {FRAME_SOURCE: frame_source(shot), PROPERTIES: properties(shot)},
        )
        for index, shot in enumerate(shots, start=1)
    ]
    if not arguments.silent:
        print(f"Capturing {len(builds)} frames of {arguments.device}:")
        for shot in shots:
            print(f"  {shot.clock():<17} {shot.label}")
    try:
        captured = tools["take_builds"](
            project=PROJECT,
            product=arguments.device,
            output_directory=os.path.join(work, "shots"),
            work_directory=os.path.join(work, "work"),
            builds=builds,
            count=1,
            settle=SETTLE,
            image=arguments.image,
            platform=arguments.platform or None,
        )
    except tools["errors"] as error:
        sys.exit(f"capture failed: {error}")
    return [frames[0] for frames in captured]


def flatten(image, background):
    """Puts an image on a solid background, or leaves its transparency alone."""
    if background == "none":
        return image
    from PIL import Image

    flattened = Image.new("RGBA", image.size, background)
    flattened.alpha_composite(image.convert("RGBA"))
    return flattened.convert("RGB")


def report(path: str, quiet: bool) -> None:
    """Says what was written, relative to the project where it is inside it."""
    if not quiet:
        relative = os.path.relpath(path, PROJECT)
        print(f"  {path if relative.startswith(os.pardir) else relative}")


def heroes(shots, frames, work: str, quiet: bool, layout: str, outputs) -> None:
    """Each hero as ghg writes it, at its size, from the screens in the layout's order: outputs
    maps each file's path to its size."""
    from PIL import Image

    if not shutil.which("uvx"):
        sys.exit(f"the heroes need uv's uvx, which runs the hero generator ({GHG}): install uv")
    order = hero_order(layout)
    faces = []
    for index in order:
        face = os.path.join(work, f"hero-face-{index + 1}.png")
        with Image.open(frames[index].screen_path) as screen:
            screen.convert("RGB").save(face)
        faces.append(face)
    if not quiet:
        print(f"The heroes: ghg ({GHG}, {layout}) by uvx, which fetches it on a first run:")
        for slot, index in enumerate(order, start=1):
            print(f"  slot {slot}  {shots[index].label}")
    pins = [arg for pin in GHG_WITH for arg in ("--with", pin)]
    for path, (width, height) in outputs.items():
        name = os.path.basename(path)
        run = subprocess.run(
            ["uvx", "--from", GHG, *pins, "ghg", "generate", "--layout", layout,
             "--faces", *faces, "--size", f"{width}x{height}", "-o", path, "--force"],
            capture_output=True, text=True,
        )
        if run.returncode != 0:
            sys.exit(f"ghg generate ({GHG}) failed for {name}:\n{run.stderr.strip()}")
        with Image.open(path) as image:
            if image.size != (width, height):
                sys.exit(f"{name} came out at {image.size}, not {width}x{height}")
        report(path, quiet)


def write_graphics(shots, frames, arguments, work: str):
    """The raw capture, the gallery and the heroes, into store/lite/graphics."""
    from PIL import Image

    os.makedirs(GRAPHICS, exist_ok=True)
    quiet = arguments.silent
    # A gallery image left from a longer SHOTS would otherwise survive beside the new ones.
    # Only the numbered ones: the cover lives here too.
    numbered = re.compile(r"CateyeTime[0-9]+\.png$")
    for name in os.listdir(GRAPHICS):
        if numbered.match(name):
            os.remove(os.path.join(GRAPHICS, name))
    if not quiet:
        print(f"Writing {os.path.relpath(GRAPHICS, PROJECT)}:")

    path = os.path.join(GRAPHICS, CAPTURE_NAME)
    with Image.open(frames[0].screen_path) as screen:
        screen.convert("RGB").save(path)
    report(path, quiet)

    gallery = [frame for shot, frame in zip(shots, frames) if shot.gallery]
    for index, frame in enumerate(gallery, start=1):
        path = os.path.join(GRAPHICS, GALLERY_NAME.format(index=index))
        with Image.open(frame.watch_path) as watch:
            height = round(GALLERY_WIDTH * watch.height / watch.width)
            resized = watch.convert("RGBA").resize(
                (GALLERY_WIDTH, height), Image.LANCZOS
            )
        flatten(resized, arguments.background).save(path)
        report(path, quiet)

    heroes(shots, frames, work, quiet, arguments.hero_layout[0],
           {os.path.join(GRAPHICS, name): size for name, size in HEROES.items()})


def write_preview(tools, shots, frames, arguments, work: str):
    """Each watch render at full size, and the contact sheet, into the preview directory."""
    variants, sheet = tools["variants"], tools["sheet"]
    directory = os.path.abspath(arguments.preview)
    # Only what an earlier preview wrote is removed, so a shorter run leaves no stale frame.
    if os.path.isdir(directory):
        for name in os.listdir(directory):
            if (re.fullmatch(r"(frame-\d+-.*|hero-.*)\.png", name)
                    or name in (SHEET_NAME, HEROES_SHEET_NAME)):
                os.remove(os.path.join(directory, name))
    os.makedirs(directory, exist_ok=True)
    quiet = arguments.silent
    if not quiet:
        print(f"Writing {directory}:")

    images = []
    for index, (shot, frame) in enumerate(zip(shots, frames), start=1):
        slug = re.sub(r"[^a-z0-9]+", "-", shot.label.lower()).strip("-")
        path = os.path.join(directory, f"frame-{index:02d}-{slug}.png")
        shutil.copyfile(frame.watch_path, path)
        report(path, quiet)
        images.append(path)

    labels = [
        f"{index}. {shot.label}\n{shot.clock()}{'' if shot.gallery else ', the hero alone'}"
        for index, shot in enumerate(shots, start=1)
    ]
    rows = tuple(
        variants.Row(
            "",
            tuple(
                variants.Tile(i, labels[i])
                for i in range(start, min(start + SHEET_COLUMNS, len(labels)))
            ),
        )
        for start in range(0, len(labels), SHEET_COLUMNS)
    )
    plan = variants.Plan("cases", (), tuple({} for _ in labels), rows)
    path = sheet.compose(
        [sheet.Block("The gallery (make graphics)", plan, images)],
        os.path.join(directory, SHEET_NAME),
        title=f"Cateye Time on {arguments.device}",
    )
    report(path, quiet)

    # A hero in each layout asked for, at the store's size, and all of them on one sheet, one
    # under another with the layout's name, for picking a layout.
    from PIL import Image, ImageDraw

    candidates = []
    if arguments.device != DEFAULT_DEVICE:
        # ghg's layouts are epix Pro watches and take only its 416x416 screens.
        if not arguments.silent:
            print(f"no hero candidates: ghg takes {DEFAULT_DEVICE}'s screens, not {arguments.device}'s")
        return
    for layout in arguments.hero_layout:
        path = os.path.join(directory, f"hero-{layout}.png")
        heroes(shots, frames, work, quiet, layout, {path: HEROES["CateyeTimeHero.png"]})
        candidates.append((layout, path))
    width, height = HEROES["CateyeTimeHero.png"]
    band = 60
    board = Image.new("RGB", (width, len(candidates) * (height + band)), "#808080")
    draw = ImageDraw.Draw(board)
    for row, (layout, path) in enumerate(candidates):
        top = row * (height + band)
        draw.text((20, top + 12), layout, fill="white", font_size=32)
        with Image.open(path) as hero:
            board.paste(hero.convert("RGB"), (0, top + band))
    path = os.path.join(directory, HEROES_SHEET_NAME)
    board.save(path)
    report(path, quiet)


def main():
    parser = argparse.ArgumentParser(
        description="Capture Cateye Time's store and README images into "
        "store/lite/graphics, or with --preview a contact sheet of them for review."
    )
    parser.add_argument(
        "-d",
        "--device",
        default=DEFAULT_DEVICE,
        help=f"Product to capture on (default: {DEFAULT_DEVICE})",
    )
    parser.add_argument(
        "--preview",
        metavar="DIR",
        help="Write the frames at full size and a contact sheet into DIR, and no "
        "store image",
    )
    parser.add_argument(
        "--background",
        default="white",
        help="Background for the gallery images, or 'none' to keep them transparent "
        "(default: white); the heroes' is their layout's",
    )
    parser.add_argument(
        "--hero-layout",
        action="append",
        metavar="LAYOUT",
        help=f"ghg's layout for the hero (default: {HERO_LAYOUT}); with --preview, repeat it "
        "to write a candidate hero in each, and a sheet of them",
    )
    parser.add_argument(
        "--platform",
        help="Container platform; linux/amd64 on an arm64 machine",
    )
    parser.add_argument(
        "--image",
        default=DEFAULT_IMAGE,
        help="Container image carrying the SDK and the device definitions "
        "(default: CI's)",
    )
    parser.add_argument(
        "-q", "--silent", action="store_true", help="Print nothing but errors"
    )
    arguments = parser.parse_args()
    arguments.hero_layout = arguments.hero_layout or [HERO_LAYOUT]
    if not arguments.preview and len(arguments.hero_layout) > 1:
        parser.error("the store has one hero: name one --hero-layout, or use --preview")
    for layout in arguments.hero_layout:
        hero_order(layout)
    if not shutil.which("uvx"):
        sys.exit(f"the heroes need uv's uvx, which runs the hero generator ({GHG}): install uv")
    if not arguments.preview and arguments.device != DEFAULT_DEVICE:
        parser.error(
            f"the store images are taken on {DEFAULT_DEVICE}; --device is for --preview"
        )

    tools = load_generator()
    shots = list(SHOTS)
    with tempfile.TemporaryDirectory(prefix="cateye-graphics-") as work:
        frames = capture(tools, shots, arguments, work)
        if arguments.preview:
            write_preview(tools, shots, frames, arguments, work)
        else:
            write_graphics(shots, frames, arguments, work)
    return 0


if __name__ == "__main__":
    sys.exit(main())
