"""The launcher icon's renderer, and the store cover's: one of the face's eyes, wide open with the
slit pupil, filling the icon, on black.

make icons hands render() to garmin-graphics-generator, which draws it at each size the products
ask for. The shapes are the face's own, from tools/make-artwork.py, at the icon's proportions.
The store cover, store/lite/graphics/CateyeTimeCover.png, is the face's left eye at the 500 x 500
the store asks for, smaller and flat (#59): the top-right corner stays free for a Premium star. The
generator knows nothing of it, so this writes it:

  tools/launcher_icon.py cover   write the store cover, as make icons does
  tools/launcher_icon.py check   compare every icon's pixels, and the cover's, with what this
                                 draws (with the tolerance of make check-artwork), and the
                                 cover's size and weight; the generator's own check does not

Needs the Pillow the Makefile names.
"""
import glob
import importlib.util
import os
import sys

from PIL import Image, ImageChops, ImageOps

TOOLS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(TOOLS, '..')
_spec = importlib.util.spec_from_file_location('artwork', os.path.join(TOOLS, 'make-artwork.py'))
artwork = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(artwork)

# The width of the eye's box (its iris bitmap), a fraction of the icon's edge: a little over the
# whole of it. The lids are narrower than the box, so the eye itself ends 2 to 4 px inside the
# icon's sides (option C of the owner's pick, issue #37).
EYE_WIDTH = 1.04

IRIS = {name: soft for name, soft, _, _ in artwork.HUES}['Green']
OPENNESS = dict(artwork.OPENNESS)['Wide']
PUPIL = artwork.PUPIL_WIDTHS[-1]

# The store cover: the size the developer dashboard asks for, and its limit on the file
# (playbook, reference/graphics.md, *Store imagery*).
COVER = os.path.join(ROOT, 'store', 'lite', 'graphics', 'CateyeTimeCover.png')
COVER_SIZE = 500
# The cover's eye: its box 75 % of the width (the eye itself about 65 %), the iris in one colour, its middle stop (owner's pick C, #59).
COVER_EYE_WIDTH = 0.75
COVER_COLOUR = IRIS[1]
COVER_LIMIT = 300 * 1000


def _corner(size, x, y, cell):
    return round(x * size - cell.width / 2), round(y * size - cell.height / 2)


def render(size, width=EYE_WIDTH, colour=None):
    # The screen on which the face's own (right) eye would be this wide.
    eye_side = size * width / (2 * artwork.EYE_HALF[0] * artwork.UNIT * artwork.EYE_SIZE)

    eye = artwork.iris(eye_side, IRIS)
    if colour is not None:
        eye = Image.new('RGB', eye.size, colour)
    black = Image.new('RGB', eye.size)
    eye.paste(black, (0, 0), artwork.pupil(eye_side, artwork.outline(artwork.lens(PUPIL))))
    shown = ImageChops.invert(artwork.lids(eye_side, OPENNESS))

    icon = Image.new('RGB', (size, size))
    icon.paste(eye, _corner(size, 0.5, 0.5, eye), shown)
    return icon


def render_cover(size=COVER_SIZE):
    # The left eye: the right one mirrored, as on the face.
    return ImageOps.mirror(render(size, COVER_EYE_WIDTH, COVER_COLOUR))


def write_cover(path=COVER):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    render_cover().save(path, optimize=True)
    print(f"  {COVER_SIZE}x{COVER_SIZE}  {os.path.relpath(path, ROOT)}  "
          f"({os.path.getsize(path)} bytes, the store cover)")


def check():
    icons = sorted(glob.glob(os.path.join(ROOT, 'resources-icon-*', 'drawables', 'launcher_icon.png')))
    wrong = [] if icons else ['resources-icon-*/: no icons']
    for path in icons + [os.path.join(ROOT, 'resources', 'drawables', 'launcher_icon.png'), COVER]:
        if not os.path.exists(path):
            wrong.append(f"{os.path.relpath(path, ROOT)} is missing")
            continue
        draw = render_cover if path == COVER else render
        with Image.open(path) as image:
            if image.width != image.height or not artwork.alike(image.convert('RGB'), draw(image.width)):
                wrong.append(f"{os.path.relpath(path, ROOT)} must be what tools/launcher_icon.py draws")
    if os.path.exists(COVER):
        with Image.open(COVER) as image:
            if image.size != (COVER_SIZE, COVER_SIZE):
                wrong.append(f"{os.path.relpath(COVER, ROOT)} is {image.width}x{image.height}, "
                             f"not {COVER_SIZE}x{COVER_SIZE}")
        if os.path.getsize(COVER) >= COVER_LIMIT:
            wrong.append(f"{os.path.relpath(COVER, ROOT)} is {os.path.getsize(COVER)} bytes, "
                         f"not under {COVER_LIMIT // 1000} KB")
    for problem in wrong:
        print(f"  FAIL  {problem}; run make icons")
    if not wrong:
        print(f"  OK    {len(icons) + 1} icons and the store cover are what tools/launcher_icon.py draws")
    return 1 if wrong else 0


if __name__ == '__main__':
    if sys.argv[1:] == ['cover']:
        write_cover()
    elif sys.argv[1:] == ['check']:
        sys.exit(check())
    else:
        sys.exit(__doc__)
