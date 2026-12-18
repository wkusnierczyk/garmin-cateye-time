"""The launcher icon's renderer: one of the face's eyes, wide open with the slit pupil, filling
the icon, on black.

make icons hands render() to garmin-graphics-generator, which draws it at each size the products
ask for. The shapes are the face's own, from tools/make-artwork.py, at the icon's proportions.
Run as a script with "check", it compares every icon's pixels with what it draws, which the
generator's own check does not (with the tolerance of make check-artwork). Needs the Pillow the Makefile names.
"""
import glob
import importlib.util
import os
import sys

from PIL import Image, ImageChops

TOOLS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(TOOLS, '..')
_spec = importlib.util.spec_from_file_location('artwork', os.path.join(TOOLS, 'make-artwork.py'))
artwork = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(artwork)

# The width of the eye's box (its iris bitmap), a fraction of the icon's edge: a little over the
# whole of it. The lids are narrower than the box, so the eye itself ends 2 to 4 px inside the
# icon's sides (option C of the owner's pick, issue #37).
EYE_WIDTH = 1.04

IRIS = dict(artwork.IRISES)['Green']
OPENNESS = dict(artwork.OPENNESS)['Wide']
PUPIL = artwork.PUPIL_WIDTHS[-1]


def _corner(size, x, y, cell):
    return round(x * size - cell.width / 2), round(y * size - cell.height / 2)


def render(size):
    # The screen on which the face's own (right) eye would be this wide.
    eye_side = size * EYE_WIDTH / (2 * artwork.EYE_HALF[0] * artwork.UNIT * artwork.EYE_SIZE)

    eye = artwork.iris(eye_side, IRIS)
    black = Image.new('RGB', eye.size)
    eye.paste(black, (0, 0), artwork.pupil(eye_side, artwork.outline(artwork.lens(PUPIL))))
    shown = ImageChops.invert(artwork.lids(eye_side, OPENNESS))

    icon = Image.new('RGB', (size, size))
    icon.paste(eye, _corner(size, 0.5, 0.5, eye), shown)
    return icon


def check():
    icons = sorted(glob.glob(os.path.join(ROOT, 'resources-icon-*', 'drawables', 'launcher_icon.png')))
    wrong = [] if icons else ['resources-icon-*/: no icons']
    for path in icons + [os.path.join(ROOT, 'resources', 'drawables', 'launcher_icon.png')]:
        with Image.open(path) as image:
            if not artwork.alike(image.convert('RGB'), render(image.width)):
                wrong.append(os.path.relpath(path, ROOT))
    for name in wrong:
        print(f"  FAIL  {name} must be what tools/launcher_icon.py draws; run make icons")
    if not wrong:
        print(f"  OK    {len(icons) + 1} icons are what tools/launcher_icon.py draws")
    return 1 if wrong else 0


if __name__ == '__main__':
    sys.exit(check() if sys.argv[1:] == ['check'] else __doc__)
