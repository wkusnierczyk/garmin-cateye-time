"""The launcher icon's renderer: the face's two eyes over one paw print, on black.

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

# Fractions of the icon's edge.
EYE_WIDTH = 0.46
EYE_X, EYE_Y = 0.25, 0.37
PAW_WIDTH, PAW_Y = 0.36, 0.76

IRIS = dict(artwork.IRISES)['Green']
OPENNESS = dict(artwork.OPENNESS)['Wide']
PUPIL = artwork.PUPIL_WIDTHS[-1]
PAW_COLOUR = '#E9DCCB'


def _corner(size, x, y, cell):
    return round(x * size - cell.width / 2), round(y * size - cell.height / 2)


def render(size):
    # The screen on which the face's own eye, and its own print, would be this large.
    eye_side = size * EYE_WIDTH / (2 * artwork.EYE_HALF[0] * artwork.UNIT * artwork.EYE_SIZE)
    paw_side = size * PAW_WIDTH / artwork.PRINT

    eye = artwork.iris(eye_side, IRIS)
    black = Image.new('RGB', eye.size)
    eye.paste(black, (0, 0), artwork.pupil(eye_side, artwork.outline(artwork.lens(PUPIL))))
    shown = ImageChops.invert(artwork.lids(eye_side, OPENNESS))

    icon = Image.new('RGB', (size, size))
    for x, image, mask in zip((0.5 - EYE_X, 0.5 + EYE_X), artwork.both_eyes(eye), artwork.both_eyes(shown)):
        icon.paste(image, _corner(size, x, EYE_Y, image), mask)
    paw = artwork.paw(paw_side, 1, 0)
    icon.paste(artwork.rgb(PAW_COLOUR), _corner(size, 0.5, PAW_Y, paw) + tuple(
        c + s for c, s in zip(_corner(size, 0.5, PAW_Y, paw), paw.size)), paw)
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
