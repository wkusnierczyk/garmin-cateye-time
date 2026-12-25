#!/usr/bin/env python3
"""Check that each rainbow iris shows its name against the pupil (design/DESIGN.md §5.5, issue #71).

A rainbow is named by the band against the pupil: Red pupil rainbow red, Violet pupil rainbow violet.
For every resources-<shape>-<W>x<H>/, every rainbow bitmap there (Soft and Saturated on AMOLED, the
flat one on MIP), every pupil and every openness, the eye is laid out as the watch draws it
(source/Eyes.mc): the right eye's iris, its pupil glyph over it, the open lids' glyph over both. The
iris pixels that show and touch the pupil (one of their eight neighbours at least half covered by it)
are each given the band whose hue is nearest, of the six of that intensity; the band the name says
must be the most of them, and at least SHARE of them. A rainbow drawn the other way round, or with
its bands from anywhere but the pupil's edge, fails.

Pixels too grey or too dark to have a hue (the lid's shadow at the top, a dark fibre) are left out.
The bands are tools/make-artwork.py's BANDS; their order red to violet is held here too, so that the
name and the pixels are compared with no help from the generator's own order (RAINBOWS).

Pure Python, no Pillow: the PNGs are read with the small reader below, which takes the 8-bit grey
and RGB images tools/make-artwork.py writes.

Usage:
  tools/check-irises.py
"""
import colorsys
import os
import re
import struct
import sys
import zlib

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
ARTWORK = os.path.join(ROOT, 'tools', 'make-artwork.py')
SCREEN = re.compile(r'^resources-(round|rectangle)-(\d+)x(\d+)$')
OPENNESS = ('Sleepy', 'Relaxed', 'Alert', 'Wide')
PUPILS = ('Slit', 'Narrow', 'Medium', 'Wide')
# Each name, and the band it says is against the pupil, in BANDS' order red to violet.
NAMES = {'Red': 0, 'Violet': 5}
# Of the iris pixels touching the pupil, how many must be the named band (most often all of them; a
# few at the top of the wide pupil, near the rim, blend into the next band).
SHARE = 0.7
# A pixel with less than this between its brightest and darkest channel has no hue to judge by.
CHROMA = 40


def png(path):
    """An 8-bit grey or RGB, non-interlaced PNG: its width, height and rows of pixels, each a tuple
    of channels."""
    with open(path, 'rb') as source:
        data = source.read()
    if data[:8] != b'\x89PNG\r\n\x1a\n':
        sys.exit(f"{path} is not a PNG")
    at, packed, header = 8, b'', None
    while at < len(data):
        length, kind = struct.unpack('>I4s', data[at:at + 8])
        body = data[at + 8:at + 8 + length]
        at += 12 + length
        if kind == b'IHDR':
            header = struct.unpack('>IIBBBBB', body)
        elif kind == b'IDAT':
            packed += body
        elif kind == b'IEND':
            break
    width, height, depth, colour, _, _, interlace = header
    channels = {0: 1, 2: 3}.get(colour)
    if depth != 8 or channels is None or interlace:
        sys.exit(f"{path}: 8-bit grey or RGB, not interlaced, is what this reads")
    raw = zlib.decompress(packed)
    stride = width * channels
    rows, above = [], bytearray(stride)
    for y in range(height):
        start = y * (stride + 1)
        kind, line = raw[start], bytearray(raw[start + 1:start + 1 + stride])
        for x in range(stride):
            left = line[x - channels] if x >= channels else 0
            up = above[x]
            corner = above[x - channels] if x >= channels else 0
            if kind == 1:
                line[x] = (line[x] + left) & 255
            elif kind == 2:
                line[x] = (line[x] + up) & 255
            elif kind == 3:
                line[x] = (line[x] + (left + up) // 2) & 255
            elif kind == 4:
                p = left + up - corner
                pa, pb, pc = abs(p - left), abs(p - up), abs(p - corner)
                line[x] = (line[x] + (left if pa <= pb and pa <= pc else up if pb <= pc else corner)) & 255
        rows.append([tuple(line[x:x + channels]) for x in range(0, stride, channels)])
        above = line
    return width, height, rows


def glyph(fonts, name, char):
    """A glyph's coverage rows, from the font's sheet."""
    with open(os.path.join(fonts, name + '.fnt'), encoding='utf-8') as source:
        text = source.read()
    _, _, sheet = png(os.path.join(fonts, name + '.png'))
    for line in text.splitlines():
        f = {k: int(v) for k, v in re.findall(r'(\w+)=(-?\d+)', line)}
        if line.startswith('char ') and f['id'] == ord(char):
            return [[sheet[f['y'] + r][f['x'] + c][0] for c in range(f['width'])] for r in range(f['height'])]
    sys.exit(f"{fonts}/{name}: no glyph {char}")


def hue(colour):
    r, g, b = (c / 255 for c in colour)
    return colorsys.rgb_to_hsv(r, g, b)[0] * 360


def band_of(colour, hues):
    """The band whose hue is nearest the pixel's, or None for a pixel with no hue to judge by."""
    if max(colour) - min(colour) < CHROMA:
        return None
    h = hue(colour)
    return min(range(len(hues)), key=lambda i: min(abs(h - hues[i]), 360 - abs(h - hues[i])))


def bands():
    """tools/make-artwork.py's BANDS: {intensity: six hues, red to violet}, checked to run so."""
    text = open(ARTWORK, encoding='utf-8').read()
    found = {}
    for name, body in re.findall(r"'(\w+)': \(((?:'#\w{6}',?\s*){6})\)", re.search(r'\nBANDS = \{(.*?)\}', text, re.S).group(1)):
        colours = [tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in re.findall(r'#(\w{6})', body) for c in ['#' + c]]
        hues = [hue(c) for c in colours]
        # Red first and violet last, whatever else: the names are compared with these two.
        if not (hues[0] < 20 or hues[0] > 340) or not 250 <= hues[5] <= 300:
            sys.exit(f"{ARTWORK}: BANDS {name} must run red to violet")
        found[name] = hues
    return found


def irises(directory):
    """{bitmap id: file} from the drawables' irises.xml."""
    text = open(os.path.join(directory, 'drawables', 'irises.xml'), encoding='utf-8').read()
    return dict(re.findall(r'<bitmap id="(\w+)" filename="([\w.]+)"', text))


def check(directory, hues_of):
    flat = 'FlatIrises">true' in (open(os.path.join(directory, 'screen', 'screen.xml'), encoding='utf-8').read()
                                  if os.path.exists(os.path.join(directory, 'screen', 'screen.xml')) else '')
    files = irises(directory)
    fonts = os.path.join(directory, 'fonts')
    lids = {o: glyph(fonts, f'Lids{o}', 'B') for o in OPENNESS}
    pupils = {p: glyph(fonts, 'Pupils', chr(ord('A') + 2 * i + 1)) for i, p in enumerate(PUPILS)}
    problems, worst = [], 1.0
    for name, named in NAMES.items():
        for intensity in ('Soft', 'Saturated'):
            for p in PUPILS:
                key = f'Rainbow{name}{p}{intensity}'
                if key not in files:
                    problems.append(f"{directory}: no {key}")
                    continue
                if flat and intensity == 'Saturated':
                    # MIP has no Intensity: Saturated's id is a stand-in the face never loads.
                    if files[key] != 'None.png':
                        problems.append(f"{directory}: {key} must be the stand-in None.png on MIP")
                    continue
                hues = hues_of['Flat' if flat else intensity]
                width, height, image = png(os.path.join(directory, 'drawables', files[key]))
                pupil = pupils[p]
                for o in OPENNESS:
                    lid = lids[o]
                    if (len(lid), len(lid[0]), len(pupil), len(pupil[0])) != (height, width, height, width):
                        sys.exit(f"{directory}: the iris, the pupils and the lids must share one cell")
                    counts = [0] * len(hues)
                    for y in range(height):
                        for x in range(width):
                            if lid[y][x] or pupil[y][x]:
                                continue
                            near = any(pupil[y + dy][x + dx] >= 128
                                       for dy in (-1, 0, 1) for dx in (-1, 0, 1)
                                       if 0 <= y + dy < height and 0 <= x + dx < width)
                            band = band_of(image[y][x], hues) if near else None
                            if band is not None:
                                counts[band] += 1
                    total = sum(counts)
                    share = counts[named] / total if total else 0.0
                    worst = min(worst, share)
                    if not total or share < SHARE or counts[named] < max(counts):
                        problems.append(f"{directory}: {key}, {o}: {share:.0%} of the {total} pixels against the"
                                        f" pupil are the named band (bands red to violet: {counts})")
    return problems, worst


def main(arguments):
    if arguments:
        sys.exit(__doc__)
    hues_of = bands()
    wrong = 0
    for directory in sorted(d for d in os.listdir(ROOT) if SCREEN.match(d)):
        problems, worst = check(os.path.join(ROOT, directory), hues_of)
        for problem in problems:
            print(f"  FAIL  {os.path.relpath(problem, ROOT) if problem.startswith(ROOT) else problem}")
        if not problems:
            print(f"  OK    {directory}: each rainbow's named band against the pupil, at least {worst:.0%} of the"
                  " pixels touching it, every pupil and openness")
        wrong += len(problems)
    if wrong:
        sys.exit(f"\n{wrong} PROBLEM(S): a rainbow's band against the pupil is not the one its name says"
                 " (design/DESIGN.md §5.5)\n")


if __name__ == '__main__':
    main(sys.argv[1:])
