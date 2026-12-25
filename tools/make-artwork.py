#!/usr/bin/env python3
"""Draw the face's artwork, for every resolution the manifests' products have, and for the trial's.

The paw prints, the eyelids, the pupils, the ticks and the nose are glyphs of bitmap fonts:
the watch blends a glyph's smooth edge in any colour, so one set of shapes serves every colour
setting and every step of the trail's fade, and one Dc.drawText draws one shape. Rotations are
drawn here rather than on the watch. The irises, the only shaded parts, are bitmaps. The time's
digits are a bitmap font too, drawn from the typeface in fonts/ (§4).

For each resolution, resources-<shape>-<W>x<H>/ (Connect IQ's device family) gets

  fonts/Prints        a seconds print for each of the 60 slots, turned as the gait has it (§3.1);
                      on a face narrower than PAWS_SIDE, no prints: the id names the Nose's font,
                      which the build needs for the name and the face never loads as prints there
  screen/screen.xml   on a face narrower than PAWS_SIDE, SecondsPaws false, which turns the paws
                      off on that screen (§2, §11), over resources/screen/screen.xml's true; on a
                      MIP face, FlatIrises true, below
  fonts/Digits        the time's digits and colon, Fredoka Light, 42 points at 416 px (§4)
  fonts/Date          the date's characters (§4.5), Fredoka Medium, 30 points at 416 px: only those
                      of the English weekdays' and months' abbreviations, the digits and the space,
                      the line cut so that its middle is the capitals' (TEXT_JUSTIFY_VCENTER
                      centres them)
  fonts/Ticks         the 12 hour ticks, short radial lines already turned, the one at
                      12 o'clock longer and wider (§3.1)
  fonts/Nose          the nose (§5.6)
  fonts/Lids<How>     per openness (§5.3): everything outside the eye, to be drawn in black
                      over the iris, for the left and the right eye, open, half shut and shut
  fonts/AlwaysOnDigits  the always-on time's digits and colon (§10): Fredoka Medium, 68 points at
                      416 px, each digit centred in a cell as wide as the widest, the colon at its
                      own advance, the line cropped to the digits' ink
  fonts/AlwaysOnEyes  the always-on eyes (§10), left of the time: the pair filled, per openness
                      (A to D, §5.3), and their pupils, per pupil (E to H, §5.4), all in one cell,
                      the wide-open pair's ink with the space to the time on its right
  fonts/Veil          the always-on mask: every other pixel, as a checkerboard, over a little
                      more than the always-on block, the eyes and the time (§10), when drawn
                      VEIL_PIECES times side by side
  fonts/Pupils        the four pupils (§5.4), for the left and the right eye
  fonts/fonts.xml
  drawables/Iris<Hue><Intensity>.png   the one-hue irises (§5.5), the right eye's (the watch
                      mirrors it for the left, Eyes): each of HUES, Soft and Saturated; on a MIP
                      face (FLAT_SIDE) its one flat colour, Soft's id, and Saturated's the stand-in
                      None.png, which the face never loads there
  drawables/Rainbow<Band><Pupil><Intensity>.png   the rainbows (§5.5), the right eye's, named by
                      the band against the pupil, one per pupil, the bands from the pupil's edge
  drawables/irises.xml
  screen/screen.xml   on a MIP face, FlatIrises true (and SecondsPaws false narrower than PAWS_SIDE)

with the sections those of design/DESIGN.md. Its reference arithmetic, design/canvas/Glow.dc.html,
is what the shapes below are taken from. Sizes are fractions of the face's side (§15 there): the
screen's on a round one, and on a rectangular one RECTANGLE_SCALE of the largest circle's that
fits, its width, rounded to an even number of pixels (§2; face_side).
A shape's own outline stays in the box the design draws it in.

Every cell of a font is as wide and as high as the next, with the shape's centre at the cell's
centre, so the face reads the cell's size from the font and centres it where it wants it. Digits,
Date and AlwaysOnDigits are a typeface's: in Digits and Date each glyph as wide as its own advance,
on the typeface's baseline; in AlwaysOnDigits each digit as wide as the widest, and the line their ink alone.

Usage:
  tools/make-artwork.py            write the artwork
  tools/make-artwork.py --check    compare it with what would be written, pixel by pixel

Needs Pillow, the version the Makefile names (GRAPHICS_PILLOW_VERSION): another may draw an
edge differently, and --check compares pixels; and numpy (GRAPHICS_NUMPY_VERSION) for the rainbows,
imported only there, so that tools/launcher_icon.py, which takes the shapes from here, needs none. The irises may differ by IRIS_ROUNDING: their
shading is rounded from fractions, which another processor can work out a hair apart. The
digits are drawn by the FreeType that Pillow's wheels bundle, from the outlines at SUPERSAMPLE
times their size and averaged down, as the shapes are, so that no hinting decides a pixel; the
typeface is checked against its SHA-256 first.
"""
import hashlib
import math
import os
import re
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
# The screens drawn, as Connect IQ's device families name them: shape, width, height
# (docs/devices.md). Every manifest product's screen is here, or that product has no fonts and
# its build fails. 218, 240, 260 and 280 are MIP screens alone (issue #61), which never show the
# always-on scene: its fonts are drawn there all the same, as the build names them on every screen.
SCREENS = (('round', 218, 218), ('round', 240, 240), ('round', 260, 260), ('round', 280, 280),
           ('round', 360, 360), ('round', 390, 390), ('round', 416, 416), ('round', 454, 454),
           ('round', 466, 466), ('rectangle', 320, 360), ('rectangle', 448, 486))

# The narrowest face the seconds paws are drawn on (owner, 19 December 2026, issue #61): at 280 px
# the prints are about 11 px across, acceptable; below, too small. Narrower faces (the MIP watches at
# 218, 240 and 260 px) have no prints and SecondsPaws false.
PAWS_SIDE = 280

# On a rectangular screen, the face's side as a fraction of the largest circle's that fits (§2).
# source/utils/Layout.mc's RECTANGLE_SCALE places the face at the same side: the tool reads it
# there and refuses to run if the two differ (layout_scale).
RECTANGLE_SCALE = 0.96
LAYOUT = os.path.join(ROOT, 'source', 'utils', 'Layout.mc')

# How many samples each way make a pixel's coverage.
SUPERSAMPLE = 8
BEZIER_STEPS = 24

SLOTS = 60
# The first slot's character: 60 codes from '0' on are all printable.
FIRST_SLOT = ord('0')

# ------------------------------------------------------------------ sizes, of the screen's side

PRINT = 0.03846       # a seconds print (16 px of 416)
TICK_LENGTH = 0.02163      # an hour tick, along the radius (9 px)
TICK_WIDTH = 0.00841       # ... and across it (3.5 px)
TICK_TOP_LENGTH = 0.02885  # the one at 12 o'clock, along (12 px)
TICK_TOP = 0.01322         # ... and across (5.5 px)
VEIL_MARGIN = 2       # pixels the always-on mask reaches past the always-on block
# The always-on mask is wider than a glyph can be, so it is drawn as VEIL_PIECES copies of one
# glyph side by side (source/AlwaysOnScene.mc's VEIL): monkeyc keeps a glyph's width and advance in
# a byte, so a wider one wraps (a 360 px veil measured 104 in the simulator). typeset refuses any.
VEIL_PIECES = 2
GLYPH_LIMIT = 255
UNIT = 0.0024038      # one unit of the boxes the eyes and the nose are drawn in (1 px)

# ------------------------------------------------------------------ the paw, in a 24 x 24 box

PAD = ('M12 12.5c-3.2 0-6.2 3.1-6.2 5.9 0 1.9 1.4 2.9 3.2 2.9 1.2 0 2-.6 3-.6s1.8.6 3 .6'
       'c1.8 0 3.2-1 3.2-2.9 0-2.8-3-5.9-6.2-5.9z')
# Centre, radii, turn in degrees.
TOES = ((4.6, 10.2, 2.1, 2.7, -20), (8.9, 5.4, 2.2, 2.9, -8),
        (15.1, 5.4, 2.2, 2.9, 8), (19.4, 10.2, 2.1, 2.7, 20))
PAW_BOX = 24
SPLAY = 10            # degrees each foot turns outward

# ------------------------------------------------------------------ the eye, in a 120 x 80 box
# centred on (0, 0): the right eye, its inner corner to the left; the left one is its mirror.

EYE = 'M-54 14C-34 -12 10 -34 38 -31C48 -30 55 -22 54 -12C54 18 24 36 -2 34C-24 32 -42 24 -54 14Z'
EYE_OUTLINE = 2.5     # the black line along the edge, half of it inside
EYE_SIZE = 1.05       # §5.2's current picks
EYE_TILT = -3
EYE_HALF = (60, 40)

OPENNESS = (('Sleepy', 0.5), ('Relaxed', 0.72), ('Alert', 1.0), ('Wide', 1.15))
# How far the lids are open, of the openness, in the order of the glyphs (§6.2).
LIDS = (1.0, 0.5, 0.06)

PUPIL_WIDTHS = (2.5, 5, 9)
PUPIL_ROUND = (-2, -3, 28)    # centre and radius of the widest

IRIS_CENTRE = (-2, -8)
IRIS_RADIUS = 62
# The one-hue irises (§5.5; issue #71), in the order of source/utils/Hues.mc: each hue's three stops
# (inner, middle, rim) Soft and Saturated, and its flat colour on MIP, one of the 64. Soft Amber,
# Green and Blue are the first build's irises, unchanged; Saturated's are the owner's round 3 stops
# (25 December 2026); Amber is the orange of Adaptive's day. The other hues' stops are their middle
# with 55 % white inside and 50 % black at the rim, as mocked. The middle stop is the Time colour.
HUES = (('Red', ('#F7C9C0', '#EE8672', '#774339'), ('#FF9B9B', '#FF2020', '#801010'), '#FF0000'),
        ('Amber', ('#FFE27A', '#F5B42E', '#B8650F'), ('#FFE03A', '#FF9A00', '#8C3800'), '#FFAA00'),
        ('Yellow', ('#F7EDAF', '#EED64E', '#776B27'), ('#FFF38C', '#FFE500', '#807300'), '#FFFF00'),
        ('Green', ('#EEF7A6', '#A9CF3E', '#4E7A12'), ('#EAFF4A', '#7ED600', '#2B5E00'), '#55FF00'),
        ('Blue', ('#DDF3FF', '#8EC9E8', '#2F6E96'), ('#B5F0FF', '#1FA8FF', '#00427F'), '#00AAFF'),
        ('Violet', ('#DBCEEF', '#B093DC', '#584A6E'), ('#D2A1FF', '#9A2EFF', '#4D1780'), '#AA00FF'),
        ('Pink', ('#F5D2E4', '#E99AC2', '#754D61'), ('#FFA8D3', '#FF3D9E', '#801F4F'), '#FF55AA'))
INTENSITIES = ('Soft', 'Saturated')
# The rainbows' six bands, red to violet (§5.5): Soft, Saturated, and MIP's flat ones. A rainbow is
# named by the band against the pupil: Red runs red to violet outward, Violet the other way, violet to
# red (the owner's name for it, 25 December 2026, issue #71; tools/check-irises.py holds the pixels
# against the pupil to the name).
BANDS = {'Soft': ('#EE8672', '#F5B42E', '#EED64E', '#A9CF3E', '#8EC9E8', '#B093DC'),
         'Saturated': ('#FF2020', '#FF8C00', '#FFE500', '#22C83A', '#1E6CFF', '#9A2EFF'),
         'Flat': ('#FF0000', '#FFAA00', '#FFFF00', '#55FF00', '#00AAFF', '#AA00FF')}
RAINBOWS = (('Red', False), ('Violet', True))     # name, the bands reversed
PUPILS = ('Slit', 'Narrow', 'Medium', 'Wide')   # the pupil setting's values, for the rainbows' names
# Samples each way per pixel of a rainbow's colour on AMOLED; on MIP one, for crisp bands.
RAINBOW_SAMPLES = 3
# The rainbow's depth: lighter by the pupil, darker at the rim, as mocked.
RAINBOW_LIGHT, RAINBOW_DARK = 0.18, 0.30
# The widest face with a MIP screen (§2, issue #61: 218, 240, 260 and 280 px are MIP alone, the
# others AMOLED alone). Its irises are flat, of the 64 colours, with no fibres and no shadow, and drawn
# with no dithering; it has no Intensity (owner, 25 December 2026, issue #71).
FLAT_SIDE = 280
FIBRES = 36
FIBRE_FROM, FIBRE_TO, FIBRE_WIDTH, FIBRE_TURN = 9, 66, 0.9, 0.05
FIBRE_LIGHT = ('#FFF6C4', 0.22)
FIBRE_DARK = ('#6E3A08', 0.20)
# Levels a channel of an iris may be off by, and still be the same drawing.
IRIS_ROUNDING = 2
IRIS_MARGIN = 3       # pixels drawn beyond the eye's edge
SHADOW_TOP, SHADOW_END, SHADOW = -34, 6, 0.62

NOSE = 'M-11 -5C-11 -8.5 11 -8.5 11 -5C11 0 3 7 0 7C-3 7 -11 0 -11 -5Z'
NOSE_HALF = (12, 8)

# ------------------------------------------------------------------ the time's digits (§4)
# Fredoka, google/fonts' ofl/fredoka/Fredoka[wdth,wght].ttf at commit 9fafeffb0e3e, unchanged, under
# the SIL Open Font License 1.1 (fonts/OFL-Fredoka.txt), drawn at its Light weight and normal width,
# which are its default instance.
TYPEFACE = os.path.join(ROOT, 'fonts', 'Fredoka-VF.ttf')
TYPEFACE_SHA256 = '2ba02e68b152868aef9ba28e24b3648c7d457fe6f25c761f2c2c53fb61a73fc8'
TYPEFACE_AXES = (300, 100)    # wght, wdth
# The point size, the em in pixels, on the 416 px face; other faces take it in proportion to
# their side, rounded (42 is the owner's pick, 18 December 2026, issue #38).
TIME_POINTS = 42
TIME_REFERENCE = 416
TIME_GLYPHS = '0123456789:'

# ------------------------------------------------------------------ the date (§4.5)
# Above the eyes, in English whatever the watch's language: Sat 19 Dec (owner, 19 December 2026,
# issue #24), in Fredoka Medium at 30 points, larger than the first build's Regular at 22 (owner's
# pick D, 20 December 2026, issue #68). source/utils/Clock.mc writes it from the same abbreviations, which DATE_WORDS must
# repeat: the font has only their characters, and the watch draws nothing for one it lacks.
DATE_POINTS = 30              # at TIME_REFERENCE, in proportion elsewhere
DATE_WEIGHT = 500             # Fredoka Medium
DATE_WORDS = ('Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
              'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec')
DATE_GLYPHS = ''.join(sorted(set(''.join(DATE_WORDS) + '0123456789 ')))

# ------------------------------------------------------------------ the always-on time (§10)
# The face's two eyes on the left, mirrored as awake, open and with the pupils the settings choose,
# as awake (issue #46), and the time trailing them on one row, H:MM as awake: the owner's pick A,
# 25 December 2026, issue #69 (before, the hour over the minutes with the eyes as the colon, #44).
ALWAYS_ON_POINTS = 68         # at TIME_REFERENCE, in proportion elsewhere: 50 px of ink at 416
ALWAYS_ON_WEIGHT = 500        # Fredoka Medium
ALWAYS_ON_GLYPHS = '0123456789:'
ALWAYS_ON_EYE = 0.17308       # one eye's width, of the face's side (72 px of 416)
ALWAYS_ON_EYE_GAP = 0.30      # between the two eyes, of an eye's width
ALWAYS_ON_SPACE = 0.26        # from the eyes' ink to the time's first cell, of the digits' ink (13 px)


# ------------------------------------------------------------------ outlines

def bezier(p0, p1, p2, p3):
    for i in range(1, BEZIER_STEPS + 1):
        t = i / BEZIER_STEPS
        u = 1 - t
        yield tuple(u ** 3 * a + 3 * u * u * t * b + 3 * u * t * t * c + t ** 3 * d
                    for a, b, c, d in zip(p0, p1, p2, p3))


def outline(path):
    """The points of a closed SVG path of M, C, c, s and Z."""
    points, at, last = [], (0.0, 0.0), None
    for command, body in re.findall(r'([MCcsZz])([^MCcsZz]*)', path):
        numbers = [float(n) for n in re.findall(r'-?(?:\d+\.?\d*|\.\d+)', body)]
        pairs = list(zip(numbers[::2], numbers[1::2]))
        if command == 'M':
            at = pairs[0]
            points.append(at)
            continue
        size = {'C': 3, 'c': 3, 's': 2}.get(command, 0)
        for k in range(0, len(pairs), size or 1):
            group = pairs[k:k + size]
            if command in 'cs':
                group = [(at[0] + x, at[1] + y) for x, y in group]
            if command == 's':
                group.insert(0, (2 * at[0] - last[0], 2 * at[1] - last[1]))
            points.extend(bezier(at, *group))
            last, at = group[1], group[2]
    return points


def ellipse(cx, cy, rx, ry, turn=0.0):
    a = math.radians(turn)
    return [(cx + rx * math.cos(t) * math.cos(a) - ry * math.sin(t) * math.sin(a),
             cy + rx * math.cos(t) * math.sin(a) + ry * math.sin(t) * math.cos(a))
            for t in (2 * math.pi * i / 96 for i in range(96))]


def turned(points, degrees, scale):
    """Points about (0, 0), scaled and then turned clockwise, as a screen's y goes down."""
    a = math.radians(degrees)
    c, s = math.cos(a) * scale, math.sin(a) * scale
    return [(x * c - y * s, x * s + y * c) for x, y in points]


# ------------------------------------------------------------------ cells

class Cell:
    """One glyph's coverage, drawn large; (0, 0) is the cell's centre, a unit is a pixel."""

    def __init__(self, width, height, fill=0):
        self.size = (width, height)
        self.image = Image.new('L', (width * SUPERSAMPLE, height * SUPERSAMPLE), fill)
        self.draw = ImageDraw.Draw(self.image)

    def points(self, points):
        w, h = self.size
        # Pillow fills the pixels whose centres are on or in the polygon: half a sample back.
        return [((x + w / 2) * SUPERSAMPLE - 0.5, (y + h / 2) * SUPERSAMPLE - 0.5) for x, y in points]

    def fill(self, points, value=255):
        self.draw.polygon(self.points(points), fill=value)

    def stroke(self, points, width, value=255):
        big = self.points(points)
        w = width * SUPERSAMPLE
        self.draw.line(big + [big[0]], fill=value, width=max(1, round(w)))
        for x, y in big:
            self.draw.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=value)

    def coverage(self):
        return self.image.reduce(SUPERSAMPLE)


def paw(side, size, degrees):
    """A paw of `size` prints, turned; its cell holds it whichever way it points."""
    width = side * PRINT * size
    scale = width / PAW_BOX
    half = PAW_BOX / 2
    cell = Cell(*[2 * math.ceil(width * 0.5 * 1.15)] * 2)
    for shape in [outline(PAD)] + [ellipse(*toe) for toe in TOES]:
        cell.fill(turned([(x - half, y - half) for x, y in shape], degrees, scale))
    return cell.coverage()


def gait(slot):
    """The turn of the print in a slot (§3.1): along the walk, the foot splayed outward."""
    return slot * 6 + 90 + (-SPLAY if slot % 2 == 0 else SPLAY)


def tick(side, hour):
    """An hour's tick: a short line along the radius, turned to its hour, centred in its cell;
    the cell holds the one at 12 o'clock, the longest and widest."""
    cell = Cell(*[2 * math.ceil(math.hypot(side * TICK_TOP_LENGTH, side * TICK_TOP) / 2 + 0.5)] * 2)
    length = side * (TICK_TOP_LENGTH if hour == 0 else TICK_LENGTH)
    width = side * (TICK_TOP if hour == 0 else TICK_WIDTH)
    line = [(-width / 2, -length / 2), (width / 2, -length / 2), (width / 2, length / 2), (-width / 2, length / 2)]
    cell.fill(turned(line, hour * 30, 1))
    return cell.coverage()


def time_points(side):
    return math.floor(side * TIME_POINTS / TIME_REFERENCE + 0.5)


def typeface(points, weight=TYPEFACE_AXES[0]):
    """Fredoka at `points` x SUPERSAMPLE, Light unless another weight is named, laid out glyph by
    glyph (no kerning, no shaping, whichever libraries Pillow finds)."""
    with open(TYPEFACE, 'rb') as source:
        found = hashlib.sha256(source.read()).hexdigest()
    if found != TYPEFACE_SHA256:
        sys.exit(f"{os.path.relpath(TYPEFACE, ROOT)} is not the typeface the digits are drawn from:"
                 f" its SHA-256 is {found}, not {TYPEFACE_SHA256}")
    face = ImageFont.truetype(TYPEFACE, points * SUPERSAMPLE, layout_engine=ImageFont.Layout.BASIC)
    face.set_variation_by_axes([weight] + list(TYPEFACE_AXES[1:]))
    return face


def digits(side):
    """The time's glyphs, each (coverage, xoffset, xadvance), and the font's line height and
    baseline: the typeface's ascent and descent, rounded up. A glyph's cell is its advance, rounded,
    on the baseline; it reaches further only where the glyph's ink does."""
    return lettering(time_points(side), TYPEFACE_AXES[0], TIME_GLYPHS)


def lettering(points, weight, chars):
    """Glyphs of the typeface at a size and weight, as digits has them."""
    face = typeface(points, weight)
    ascent, descent = (math.ceil(m / SUPERSAMPLE) for m in face.getmetrics())
    height = ascent + descent
    pad = points    # room for ink outside the advance, which the cell then takes in
    glyphs = []
    for char in chars:
        advance = math.floor(face.getlength(char) / SUPERSAMPLE + 0.5)
        big = Image.new('L', ((advance + 2 * pad) * SUPERSAMPLE, height * SUPERSAMPLE), 0)
        ImageDraw.Draw(big).text((pad * SUPERSAMPLE, ascent * SUPERSAMPLE), char, font=face, fill=255, anchor='ls')
        drawn = big.reduce(SUPERSAMPLE)
        ink = drawn.getbbox()
        left = min(pad, ink[0]) if ink else pad
        right = max(pad + advance, ink[2]) if ink else pad + advance
        glyphs.append((drawn.crop((left, 0, right, height)), left - pad, advance))
    return glyphs, height, ascent


def date_points(side):
    return math.floor(side * DATE_POINTS / TIME_REFERENCE + 0.5)


def date(side):
    """The date's glyphs (coverage, xoffset, xadvance), as digits has them, and the font's line
    height and baseline. The line is cut about the capitals' middle, as high as it must be for the
    ascent above it and the descent below it, so that a text drawn TEXT_JUSTIFY_VCENTER has its
    capitals centred on the point: the point is where the capitals stand, whatever the descenders
    (the y of May, the g of Aug, the p of Sep)."""
    points = date_points(side)
    cap = -typeface(points, DATE_WEIGHT).getbbox('H', anchor='ls')[1] / SUPERSAMPLE
    glyphs, height, ascent = lettering(points, DATE_WEIGHT, DATE_GLYPHS)
    half = math.ceil(max(ascent - cap / 2, height - ascent + cap / 2))
    shift = math.floor(half - (ascent - cap / 2) + 0.5)
    cells = []
    for image, xoffset, advance in glyphs:
        cell = Image.new('L', (image.width, 2 * half), 0)
        cell.paste(image, (0, shift))
        cells.append((cell, xoffset, advance))
    return cells, 2 * half, ascent + shift


def veil(width, height):
    """Every other pixel, the top left one among them, over a box and VEIL_MARGIN about it: one of
    VEIL_PIECES equal pieces, an even number of pixels wide, so that the copies side by side are one
    checkerboard, together as wide as the box and its margins or a pixel or few wider."""
    width, height = width + 2 * VEIL_MARGIN, height + 2 * VEIL_MARGIN
    width = 2 * math.ceil(width / (2 * VEIL_PIECES))
    cell = Image.new('L', (width, height), 0)
    cell.putdata([255 if (x + y) % 2 == 0 else 0 for y in range(height) for x in range(width)])
    return cell


def always_on_points(side):
    return math.floor(side * ALWAYS_ON_POINTS / TIME_REFERENCE + 0.5)


def always_on(side):
    """The always-on block (§10): the time's glyphs (coverage, xoffset, xadvance), their line's
    baseline, the eyes' cells, the pair filled per openness and then the pair's pupils per pupil,
    and the veil's cell.

    One row: the eyes' cell, then the time, H:MM or HH:MM, from the cell's right edge. The digits
    are each centred in a cell as wide as the widest, the colon at its own advance, so every HH:MM
    is as wide as every other; the line is cropped to the digits' ink, so it is as high as the ink.
    The eyes' cell is the ink of the widest open pair, with ALWAYS_ON_SPACE on its right, and holds
    every other openness and every pupil at the same place: only the lids and the pupils change, as
    on the face. A pupil may reach past a narrower eye's edge, as it does under the face's lids:
    drawn in black over the black around the eye, that part shows nothing. The watch lays the block
    out for the widest time, the eyes' cell and HH:MM, centred on the screen, so the eyes never
    move; it reads the whole layout off the fonts' sizes."""
    glyphs, _, ascent = lettering(always_on_points(side), ALWAYS_ON_WEIGHT, ALWAYS_ON_GLYPHS)
    digits = glyphs[:-1]
    cell = max(advance for _, _, advance in digits)
    boxes = [image.getbbox() for image, _, _ in digits]
    top, bottom = min(b[1] for b in boxes), max(b[3] for b in boxes)
    colon = glyphs[-1]
    glyphs = [(image.crop((0, top, image.width, bottom)), xoffset + (cell - advance) // 2, cell)
              for image, xoffset, advance in digits]
    glyphs.append((colon[0].crop((0, top, colon[0].width, bottom)), colon[1], colon[2]))
    ink = bottom - top
    space = math.floor(ink * ALWAYS_ON_SPACE + 0.5)

    width = side * ALWAYS_ON_EYE
    across = [x for x, _ in outline(EYE)]
    scale = width / ((max(across) - min(across)) * UNIT * EYE_SIZE)
    apart = width * (1 + ALWAYS_ON_EYE_GAP) / 2
    reach = 2 * math.ceil(width * (2 + ALWAYS_ON_EYE_GAP))
    eyes = []
    for shape in ([eye_points(scale, [(x, y * opening) for x, y in outline(EYE)]) for _, opening in OPENNESS]
                  + [eye_points(scale, shape) for shape in pupil_shapes()]):
        pair = Cell(reach, reach)
        # The right eye as the face has it, and the left its mirror.
        pair.fill([(apart + x, y) for x, y in shape])
        pair.fill([(-apart - x, y) for x, y in shape])
        eyes.append(pair.coverage())
    # The widest open pair's ink, which every other openness is inside of.
    widest = max(range(len(OPENNESS)), key=lambda k: OPENNESS[k][1])
    box = eyes[widest].getbbox()
    cells = []
    for image in eyes:
        padded = Image.new('L', (box[2] - box[0] + space, box[3] - box[1]), 0)
        padded.paste(image.crop(box), (0, 0))
        cells.append(padded)

    # The veil, over the block as the watch centres it, the eyes' cell and the widest time, and
    # over any ink of the time's glyphs beyond their cells.
    first = cells[0].width
    row = 4 * cell + colon[2]
    block = first + row
    lo = min(0, first + min(xoffset for _, xoffset, _ in glyphs[:-1]))
    hi = max(block, first + 3 * cell + colon[2] + max(xoffset + image.width for image, xoffset, _ in glyphs[:-1]))
    wide = max(block // 2 - lo, hi - block // 2)
    return glyphs, ascent - top, cells, veil(2 * wide, max(ink, cells[0].height))


def nose(side):
    unit = side * UNIT
    cell = Cell(*[2 * math.ceil(h * unit) for h in NOSE_HALF])
    cell.fill(turned(outline(NOSE), 0, unit))
    return cell.coverage()


def eye_cell(side):
    """The size of the cell that holds the eye's box, tilted."""
    a = math.radians(abs(EYE_TILT))
    unit = side * UNIT * EYE_SIZE
    w, h = EYE_HALF
    return (2 * math.ceil(unit * (w * math.cos(a) + h * math.sin(a))),
            2 * math.ceil(unit * (h * math.cos(a) + w * math.sin(a))))


def eye_points(side, points):
    return turned(points, EYE_TILT, side * UNIT * EYE_SIZE)


def both_eyes(right):
    """The left eye, the right one's mirror, then the right."""
    return [right.transpose(Image.Transpose.FLIP_LEFT_RIGHT), right]


def lids(side, opening):
    """What the lids cover: all of the cell but the eye, open by `opening` (§5.3), with the
    black line along its edge."""
    shape = eye_points(side, [(x, y * opening) for x, y in outline(EYE)])
    cell = Cell(*eye_cell(side), fill=255)
    cell.fill(shape, 0)
    if opening > 0.1:
        cell.stroke(shape, EYE_OUTLINE * side * UNIT * EYE_SIZE)
    return cell.coverage()


def lens(w):
    """The slit pupil's outline for its width setting (§5.4)."""
    bottom, middle = 6 + w * 0.6, -8 + w * 0.3
    return (f'M-2 -38C{-2 + w:.2f} -24 {-2 + w * 1.2:.2f} {middle:.2f} -2 {bottom:.2f}'
            f'C{-2 - w * 1.2:.2f} {middle:.2f} {-2 - w:.2f} -24 -2 -38Z')


def pupil_shapes():
    """The pupils' outlines, in the order of the setting (§5.4): the lens of each width, then the round one."""
    x, y, r = PUPIL_ROUND
    return [outline(lens(w)) for w in PUPIL_WIDTHS] + [ellipse(x, y, r, r)]


def pupil(side, shape):
    cell = Cell(*eye_cell(side))
    cell.fill(eye_points(side, shape))
    return cell.coverage()


def rgb(text):
    return tuple(int(text[i:i + 2], 16) for i in (1, 3, 5))


def mix(a, b, share):
    return tuple(x + (y - x) * share for x, y in zip(a, b))


def iris(side, stops):
    """The right eye's iris: the gradient, the fibres, the lid's shadow. A little larger than the
    eye at its widest, and black beyond: the lids cover that little, and nothing shows past
    their cell if the watch puts a glyph a pixel off, as the simulator does (one down)."""
    width, height = eye_cell(side)
    unit = side * UNIT * EYE_SIZE
    a = math.radians(-EYE_TILT)
    cx, cy = IRIS_CENTRE
    inner, middle, outer = (rgb(s) for s in stops)

    widest = eye_points(side, [(x, y * max(o for _, o in OPENNESS)) for x, y in outline(EYE)])
    shown = Cell(width, height)
    shown.fill(widest)
    shown.stroke(widest, 2 * IRIS_MARGIN)
    shown = shown.coverage().load()

    fibres = []
    for parity in (0, 1):
        cell = Cell(width, height)
        for k in range(parity, FIBRES, 2):
            turn = FIBRE_TURN + 2 * math.pi * k / FIBRES
            across = (-math.sin(turn) * FIBRE_WIDTH / 2, math.cos(turn) * FIBRE_WIDTH / 2)
            ends = [(cx + r * math.cos(turn), cy + r * math.sin(turn)) for r in (FIBRE_FROM, FIBRE_TO)]
            cell.fill(eye_points(side, [
                (ends[0][0] + across[0], ends[0][1] + across[1]), (ends[1][0] + across[0], ends[1][1] + across[1]),
                (ends[1][0] - across[0], ends[1][1] - across[1]), (ends[0][0] - across[0], ends[0][1] - across[1])]))
        fibres.append(cell.coverage().load())

    image = Image.new('RGB', (width, height))
    pixels = image.load()
    for py in range(height):
        for px in range(width):
            if not shown[px, py]:
                continue
            # Back from the cell to the eye's own box.
            x, y = (px + 0.5 - width / 2) / unit, (py + 0.5 - height / 2) / unit
            x, y = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)
            far = min(1.0, math.hypot(x - cx, y - cy) / IRIS_RADIUS)
            colour = mix(inner, middle, far * 2) if far < 0.5 else mix(middle, outer, far * 2 - 1)
            for coverage, (tone, strength) in zip(fibres, (FIBRE_LIGHT, FIBRE_DARK)):
                colour = mix(colour, rgb(tone), strength * coverage[px, py] / 255)
            down = min(1.0, max(0.0, (y - SHADOW_TOP) / (SHADOW_END - SHADOW_TOP)))
            colour = mix(colour, (0, 0, 0), SHADOW * (1 - down))
            pixels[px, py] = tuple(int(c + 0.5) for c in colour)
    return image


def iris_mask(side):
    """The pixels an iris colours: the widest-open eye and IRIS_MARGIN about it (iris)."""
    width, height = eye_cell(side)
    widest = eye_points(side, [(x, y * max(o for _, o in OPENNESS)) for x, y in outline(EYE)])
    shown = Cell(width, height)
    shown.fill(widest)
    shown.stroke(widest, 2 * IRIS_MARGIN)
    return shown.coverage()


def flat_iris(side, colour):
    """A MIP iris (§5.5): one flat colour over the iris's pixels, black beyond."""
    image = Image.new('RGB', eye_cell(side))
    image.paste(Image.new('RGB', image.size, rgb(colour)), (0, 0), iris_mask(side).point(lambda v: 255 if v else 0))
    return image


def eye_grid(side, samples):
    """The cell's sample points, `samples` each way per pixel, in the eye's own box: (x, y) arrays."""
    import numpy as np
    width, height = eye_cell(side)
    unit = side * UNIT * EYE_SIZE
    a = math.radians(-EYE_TILT)
    xs = (np.arange(width * samples) + 0.5) / samples - width / 2
    ys = (np.arange(height * samples) + 0.5) / samples - height / 2
    x, y = np.meshgrid(xs / unit, ys / unit)
    return x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)


def edge_distance(x, y, points):
    """Each point's distance to a closed outline, and whether it is inside."""
    import numpy as np
    p = np.asarray(points, dtype=float)
    q = np.roll(p, -1, axis=0)
    near = np.full(x.shape, np.inf)
    inside = np.zeros(x.shape, dtype=bool)
    for (x0, y0), (x1, y1) in zip(p, q):
        dx, dy = x1 - x0, y1 - y0
        t = np.clip(((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy or 1e-12), 0, 1)
        near = np.minimum(near, np.hypot(x - x0 - t * dx, y - y0 - t * dy))
        inside ^= ((y0 > y) != (y1 > y)) & (x < dx * (y - y0) / (dy or 1e-12) + x0)
    return near, inside


def ring(side, samples, pupil):
    """How far out each sample is, from the pupil's edge, 0, to the widest-open eye's rim, 1, in
    proportion between (§5.5): so the first band is against the pupil, whatever the pupil and the
    openness. A pupil per bitmap, then: 4 a side where a one-hue iris has one."""
    import numpy as np
    x, y = eye_grid(side, samples)
    rim = [(px, py * max(o for _, o in OPENNESS)) for px, py in outline(EYE)]
    to_pupil, in_pupil = edge_distance(x, y, pupil_shapes()[pupil])
    to_rim, in_eye = edge_distance(x, y, rim)
    out = np.where(in_pupil, 0.0, to_pupil)
    inward = np.where(in_eye, to_rim, 0.0)
    return np.clip(out / np.maximum(out + inward, 1e-6), 0, 1)


def oklab(colour):
    def linear(c):
        c /= 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (linear(c) for c in rgb(colour))
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def bands(stops, t):
    """The colour along the bands at t: each band's colour pure at its middle, blended in OKLab
    between, the first band's pure at the pupil's edge."""
    import numpy as np
    labs = np.array([oklab(s) for s in stops])
    n = len(stops)
    at = np.clip(t * n - 0.5, 0, n - 1)
    i = np.minimum(at.astype(int), n - 2)
    f = (at - i)[..., None]
    lab = labs[i] * (1 - f) + labs[i + 1] * f
    big_l, a, b = lab[..., 0], lab[..., 1], lab[..., 2]
    l = (big_l + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (big_l - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (big_l - 0.0894841775 * a - 1.2914855480 * b) ** 3
    lin = np.clip(np.stack([4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
                            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
                            -0.0041960863 * l - 0.7034186147 * m + 1.7076926715 * s], -1), 0, 1)
    return 255 * np.where(lin <= 0.0031308, 12.92 * lin, 1.055 * lin ** (1 / 2.4) - 0.055)


def rainbow(side, stops, t):
    """The right eye's rainbow iris on AMOLED (§5.5): the bands along t (ring, at RAINBOW_SAMPLES),
    lighter by the pupil and darker at the rim, then iris()'s fibres and lid shadow."""
    import numpy as np
    width, height = eye_cell(side)
    n = RAINBOW_SAMPLES
    colour = bands(stops, t)
    colour = colour + (255 - colour) * np.clip(RAINBOW_LIGHT * (0.5 - t), 0, None)[..., None]
    colour = colour * (1 - np.clip(RAINBOW_DARK * (t - 0.5), 0, None)[..., None])
    colour = colour.reshape(height, n, width, n, 3).mean(axis=(1, 3))
    cx, cy = IRIS_CENTRE
    for parity, (tone, strength) in zip((0, 1), (FIBRE_LIGHT, FIBRE_DARK)):
        cell = Cell(width, height)
        for k in range(parity, FIBRES, 2):
            turn = FIBRE_TURN + 2 * math.pi * k / FIBRES
            across = (-math.sin(turn) * FIBRE_WIDTH / 2, math.cos(turn) * FIBRE_WIDTH / 2)
            ends = [(cx + r * math.cos(turn), cy + r * math.sin(turn)) for r in (FIBRE_FROM, FIBRE_TO)]
            cell.fill(eye_points(side, [
                (ends[0][0] + across[0], ends[0][1] + across[1]), (ends[1][0] + across[0], ends[1][1] + across[1]),
                (ends[1][0] - across[0], ends[1][1] - across[1]), (ends[0][0] - across[0], ends[0][1] - across[1])]))
        cover = np.array(cell.coverage(), dtype=float)[..., None] / 255 * strength
        colour = colour + (np.array(rgb(tone), dtype=float) - colour) * cover
    _, y = eye_grid(side, 1)
    down = np.clip((y - SHADOW_TOP) / (SHADOW_END - SHADOW_TOP), 0, 1)[..., None]
    colour = colour * (1 - SHADOW * (1 - down))
    colour = np.where((np.array(iris_mask(side)) > 0)[..., None], colour, 0)
    return Image.fromarray(np.uint8(np.clip(colour + 0.5, 0, 255)))


def flat_rainbow(side, stops, t):
    """The right eye's rainbow on MIP: six solid bands of flat colours along t (ring, one sample a
    pixel), crisp edges, no fibres and no shadow."""
    import numpy as np
    colour = np.array([rgb(s) for s in stops], dtype=float)[np.clip((t * len(stops)).astype(int), 0, len(stops) - 1)]
    colour = np.where((np.array(iris_mask(side)) > 0)[..., None], colour, 0)
    return Image.fromarray(np.uint8(colour))


def irises(side):
    """Every iris of a face, {id: image}, the right eye's: the watch draws the left one as its mirror
    (Eyes.mirrored), which halves the build; and the ids that stand in, on MIP, for Saturated's,
    which the face never loads there (Settings: no Intensity)."""
    flat = side <= FLAT_SIDE
    images, stand_ins = {}, []

    def right(name, image):
        images[name] = image

    for name, soft, saturated, mip in HUES:
        for intensity, stops in zip(INTENSITIES, (soft, saturated)):
            if not flat:
                right(f'Iris{name}{intensity}', iris(side, stops))
            elif intensity == 'Soft':
                right(f'Iris{name}{intensity}', flat_iris(side, mip))
            else:
                stand_ins.append(f'Iris{name}{intensity}')
    for pupil, pupil_name in enumerate(PUPILS):
        t = ring(side, 1 if flat else RAINBOW_SAMPLES, pupil)
        for name, reverse in RAINBOWS:
            for intensity in INTENSITIES:
                stops = BANDS['Flat' if flat else intensity]
                stops = stops[::-1] if reverse else stops
                if not flat:
                    right(f'Rainbow{name}{pupil_name}{intensity}', rainbow(side, stops, t))
                elif intensity == 'Soft':
                    right(f'Rainbow{name}{pupil_name}{intensity}', flat_rainbow(side, stops, t))
                else:
                    stand_ins.append(f'Rainbow{name}{pupil_name}{intensity}')
    return images, stand_ins


# ------------------------------------------------------------------ the files

def font(name, first, cells):
    """A font of equal cells, its characters counting on from `first`: {file: content}."""
    width, height = cells[0].size
    return typeset(name, [(first + i, cell, 0, width) for i, cell in enumerate(cells)], height, height, height)


def typeset(name, glyphs, size, height, base):
    """A font of glyphs (code, coverage, xoffset, xadvance), each `height` high: {file: content}.
    Equal cells go in rows of up to 1000 pixels, others in one row."""
    for code, cell, _, xadvance in glyphs:
        if max(cell.width, xadvance) > GLYPH_LIMIT:
            sys.exit(f"{name}: the glyph {code} is {cell.width} px wide, advancing {xadvance}: more than"
                     f" {GLYPH_LIMIT}, which monkeyc cannot keep")
    widths = {cell.width for _, cell, _, _ in glyphs}
    gap = 1
    columns = min(len(glyphs), max(1, 1000 // (widths.pop() + gap))) if len(widths) == 1 else len(glyphs)
    rows = math.ceil(len(glyphs) / columns)
    step = max(cell.width for _, cell, _, _ in glyphs) + gap if columns < len(glyphs) else None
    sheet_width = columns * step if step else sum(cell.width + gap for _, cell, _, _ in glyphs)
    sheet = Image.new('L', (sheet_width, rows * (height + gap)), 0)
    lines = []
    x = 0
    for i, (code, cell, xoffset, xadvance) in enumerate(glyphs):
        if step:
            x = (i % columns) * step
        y = (i // columns) * (height + gap)
        sheet.paste(cell, (x, y))
        lines.append(f'char id={code} x={x} y={y} width={cell.width} height={height} '
                     f'xoffset={xoffset} yoffset=0 xadvance={xadvance} page=0 chnl=15')
        if not step:
            x += cell.width + gap
    text = '\n'.join([
        f'info face="{name}" size={size} bold=0 italic=0 charset="" unicode=0 stretchH=100 '
        'smooth=1 aa=1 padding=0,0,0,0 spacing=1,1',
        f'common lineHeight={height} base={base} scaleW={sheet.width} scaleH={sheet.height} pages=1 packed=0',
        f'page id=0 file="{name}.png"',
        f'chars count={len(glyphs)}'] + lines) + '\n'
    # In greys, not white with an alpha: monkeyc takes a pixel's coverage from its brightness and
    # ignores the alpha, so a white sheet compiles to hard edges, antialias="true" or not.
    return {f'fonts/{name}.fnt': text, f'fonts/{name}.png': sheet}


NOTE = '    <!-- Written by tools/make-artwork.py (make artwork): do not edit. -->\n'


def artwork(side):
    """Everything one resolution has: {path under its directory: text or image}."""
    files = {}
    paws = side >= PAWS_SIDE
    if paws:
        files.update(font('Prints', FIRST_SLOT, [paw(side, 1, gait(s)) for s in range(SLOTS)]))
    files.update(font('Ticks', ord('A'), [tick(side, h) for h in range(12)]))
    glyphs, height, base = digits(side)
    files.update(typeset('Digits', [(ord(c), *g) for c, g in zip(TIME_GLYPHS, glyphs)], time_points(side), height, base))
    glyphs, height, base = date(side)
    files.update(typeset('Date', [(ord(c), *g) for c, g in zip(DATE_GLYPHS, glyphs)], date_points(side), height, base))
    numbers, base, eyes, mask = always_on(side)
    files.update(typeset('AlwaysOnDigits', [(ord(c), *g) for c, g in zip(ALWAYS_ON_GLYPHS, numbers)],
                         always_on_points(side), numbers[0][0].height, base))
    files.update(font('AlwaysOnEyes', ord('A'), eyes))
    files.update(font('Veil', ord('A'), [mask]))
    files.update(font('Nose', ord('A'), [nose(side)]))
    for name, opening in OPENNESS:
        files.update(font(f'Lids{name}', ord('A'),
                          [eye for lid in LIDS for eye in both_eyes(lids(side, opening * lid))]))
    files.update(font('Pupils', ord('A'), [eye for shape in pupil_shapes() for eye in both_eyes(pupil(side, shape))]))
    names = [os.path.basename(f)[:-4] for f in files if f.endswith('.fnt')]
    fonts = [(n, n) for n in names]
    if not paws:
        # The id the code names, on a font the screen has: the face never loads it here, since
        # SecondsPaws turns the paws off (Settings.pawsOnScreen).
        fonts.insert(0, ('Prints', 'Nose'))
    files['fonts/fonts.xml'] = ('<fonts>\n' + NOTE + ''.join(
        f'    <font id="{n}" filename="{f}.fnt" antialias="true"/>\n' for n, f in fonts) + '</fonts>\n')
    flat = side <= FLAT_SIDE
    if not paws or flat:
        files['screen/screen.xml'] = ('<resources>\n' + NOTE
                                      + ('    <jsonData id="SecondsPaws">false</jsonData>\n' if not paws else '')
                                      + ('    <jsonData id="FlatIrises">true</jsonData>\n' if flat else '')
                                      + '</resources>\n')

    images, stand_ins = irises(side)
    for i, image in images.items():
        files[f'drawables/{i}.png'] = image
    # On MIP no dithering: the flat colours are the screen's own, and the bands' edges crisp.
    dither = ' dithering="none"' if flat else ''
    lines = [f'    <bitmap id="{i}" filename="{i}.png"{dither}/>\n' for i in images]
    if stand_ins:
        files['drawables/None.png'] = Image.new('RGB', (1, 1))
        lines += [f'    <bitmap id="{i}" filename="None.png"{dither}/>\n' for i in stand_ins]
    files['drawables/irises.xml'] = '<drawables>\n' + NOTE + ''.join(lines) + '</drawables>\n'
    return files


def directory(screen):
    shape, width, height = screen
    return f'resources-{shape}-{width}x{height}'


def face_side(screen):
    """The face's side on a screen, as Layout.frame has it: the screen's on a round one; on a
    rectangular one RECTANGLE_SCALE of the largest circle that fits, rounded to an even number
    of pixels, so that it is centred on whole pixels. Monkey C's Math.round rounds halves up,
    as floor(x + 0.5) does."""
    _, width, height = screen
    side = min(width, height)
    if width == height:
        return side
    return 2 * math.floor(side * RECTANGLE_SCALE / 2 + 0.5)


def layout_scale():
    """source/utils/Layout.mc's RECTANGLE_SCALE, or None unless it states one plain number for it.

    Comments are removed first, so a commented-out declaration is not read for the active one, and
    any other assignment to the name (a second one, a parenthesised or computed value) gives None,
    which the callers refuse."""
    with open(LAYOUT, encoding='utf-8') as source:
        code = re.sub(r'/\*.*?\*/|//[^\n]*', '', source.read(), flags=re.S)
    plain = re.findall(r'^\s*const\s+RECTANGLE_SCALE\s*=\s*([0-9]+(?:\.[0-9]+)?)\s*;', code, re.M)
    every = re.findall(r'\bRECTANGLE_SCALE\s*=(?!=)', code)
    return float(plain[0]) if len(plain) == 1 and len(every) == 1 else None


def alike(image, drawn):
    """Whether two images are one drawing: to the pixel in greys, within IRIS_ROUNDING in colour."""
    if image.mode != drawn.mode or image.size != drawn.size:
        return False
    if image.mode == 'L':
        return image.tobytes() == drawn.tobytes()
    return all(high <= IRIS_ROUNDING for _, high in ImageChops.difference(image, drawn).getextrema())


def same(path, content):
    if not os.path.exists(path):
        return False
    if isinstance(content, str):
        return open(path, encoding='utf-8').read() == content
    with Image.open(path) as image:
        return alike(image, content)


def main(arguments):
    if arguments not in ([], ['--check']):
        sys.exit(__doc__)
    check = bool(arguments)
    scale = layout_scale()
    if scale != RECTANGLE_SCALE:
        sys.exit(f"RECTANGLE_SCALE is {RECTANGLE_SCALE} here and {scale} in {os.path.relpath(LAYOUT, ROOT)}:"
                 " the face would be placed at another size than its artwork is drawn at")
    # The sides source/tests/LayoutTest.mc pins for Layout.frame: the formula above must give the same,
    # or the artwork would be drawn for another side than the watch places it at.
    for screen, side in ((('rectangle', 320, 360), 308), (('rectangle', 448, 486), 430)):
        if face_side(screen) != side:
            sys.exit(f"face_side gives {face_side(screen)} for {screen[1]} x {screen[2]}, but Layout.frame"
                     f" gives {side} (LayoutTest): the two formulas differ")
    wrong = 0
    for screen in SCREENS:
        files = artwork(face_side(screen))
        home = os.path.join(ROOT, directory(screen))
        there = {os.path.relpath(os.path.join(d, f), home) for d, _, fs in os.walk(home) for f in fs}
        bad = [f for f, content in files.items() if not same(os.path.join(home, f), content)]
        stray = sorted(there - set(files) - {'.DS_Store'})
        if check:
            for f in bad + stray:
                print(f"  FAIL  {directory(screen)}/{f} must be what tools/make-artwork.py draws"
                      + (", which draws no such file" if f in stray else ""))
            wrong += len(bad) + len(stray)
            if not bad and not stray:
                print(f"  OK    {directory(screen)}: {len(files)} files")
            continue
        for f in stray:
            os.remove(os.path.join(home, f))
        for f in bad:
            path = os.path.join(home, f)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            if isinstance(files[f], str):
                with open(path, 'w', encoding='utf-8') as out:
                    out.write(files[f])
            else:
                files[f].save(path, optimize=True)
        print(f"  {directory(screen)}: {len(files)} files, {len(bad)} written, {len(stray)} removed")
    if wrong:
        sys.exit(f"\n{wrong} PROBLEM(S): run make artwork\n")


if __name__ == '__main__':
    main(sys.argv[1:])
