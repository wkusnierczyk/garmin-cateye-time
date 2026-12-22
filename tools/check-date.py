#!/usr/bin/env python3
"""Check that the date clears the eyes, the seconds trail and the hour ticks, on every resolution
(design/DESIGN.md §4.5).

For each resources-<shape>-<W>x<H>/, every date the face can write (each weekday, day 1 to 31 and
month, from source/utils/Clock.mc's words) is laid out in the Date font there, centred on the point
source/utils/Layout.mc gives (DATE_Y), as the watch draws it: TEXT_JUSTIFY_CENTER and
TEXT_JUSTIFY_VCENTER. The box that holds the ink of all of them, a pixel larger on every side for
where the watch may put a glyph, is then measured against

  - the eyes, wide open, the widest the Eyes setting has (the LidsWide font's open glyphs: a pixel
    the lids do not cover in full shows the iris);
  - the seconds prints, all 60 of them, where the screen has paws (280 px and wider; issue #61);
  - the hour ticks;

and each must be at least MIN_GAP of the face's side away, centre to centre of the nearest pixels:
29 px on the 416 px face, where the owner's pick has 34 px to the eyes and 30 to the trail on the box
(issue #68; the first, smaller date had 8 %, issue #24). Every character of every date must be in the
font, too: the watch draws nothing for one it lacks. Pure Python, no Pillow: the fonts are read as tools/check-always-on.py reads them.

Usage:
  tools/check-date.py
"""
import importlib.util
import math
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
LAYOUT = os.path.join(ROOT, 'source', 'utils', 'Layout.mc')
CLOCK = os.path.join(ROOT, 'source', 'utils', 'Clock.mc')
SCREEN = re.compile(r'^resources-(round|rectangle)-(\d+)x(\d+)$')
# The least gap between the date and anything else, of the face's side.
MIN_GAP = 0.07
# Pixels the box of the dates' ink is widened by, for a glyph the watch puts a pixel off.
SLACK = 1
SLOTS = 60
DAYS = range(1, 32)

spec = importlib.util.spec_from_file_location('always_on', os.path.join(ROOT, 'tools', 'check-always-on.py'))
always_on = importlib.util.module_from_spec(spec)
spec.loader.exec_module(always_on)


def constants(path, names):
    with open(path, encoding='utf-8') as source:
        code = re.sub(r'//[^\n]*', '', source.read())
    found = {}
    for name in names:
        match = re.findall(rf'\bconst\s+{name}\s*=\s*([0-9.]+)\s*;', code)
        if len(match) != 1:
            sys.exit(f"{os.path.relpath(path, ROOT)} must state {name} once, as a plain number")
        found[name] = float(match[0])
    return found


def words(name):
    with open(CLOCK, encoding='utf-8') as source:
        match = re.search(rf'const\s+{name}\s*=\s*\[(.*?)\]', source.read(), re.S)
    if not match:
        sys.exit(f"{os.path.relpath(CLOCK, ROOT)} must state {name}")
    return re.findall(r'"([^"]*)"', match.group(1))


def rounded(x):
    """Monkey C's Math.round: halves up."""
    return math.floor(x + 0.5)


def face_frame(shape, width, height, scale):
    """Layout.frame: the face's side and where its square starts."""
    side = min(width, height)
    if width != height:
        side = 2 * rounded(side * scale / 2)
    return side, (width - side) // 2, (height - side) // 2


def corner(centre, side, origin, size):
    """Layout.corner: where a cell of `size` starts, for its centre to be at `centre` of the side."""
    return origin + rounded(centre * side - size / 2)


def ink(font, char, below=256, least=1):
    """The pixels of a glyph's cell whose coverage is at least `least` and under `below`, as (x, y)."""
    rows = font.chars[char][0]
    return [(x, y) for y, row in enumerate(rows) for x, v in enumerate(row) if least <= v < below]


def placed(font, char, left, top, below=256, least=1):
    return [(left + x, top + y) for x, y in ink(font, char, below, least)]


def slot_point(slot, radius):
    turn = slot * math.pi / 30
    return 0.5 + radius * math.sin(turn), 0.5 - radius * math.cos(turn)


def gap(box, pixels):
    """The least distance from the box (left, top, right, bottom, inclusive) to any of the pixels."""
    left, top, right, bottom = box
    best = math.inf
    for x, y in pixels:
        dx = max(left - x, 0, x - right)
        dy = max(top - y, 0, y - bottom)
        best = min(best, math.hypot(dx, dy))
    return best


def main():
    layout = constants(LAYOUT, ('DATE_Y', 'EYE_X', 'EYE_Y', 'TRACK', 'GAIT', 'TICKS', 'TICK_TOP',
                                'RECTANGLE_SCALE'))
    weekdays, months = words('WEEKDAYS'), words('MONTHS')
    if len(weekdays) != 7 or len(months) != 12:
        sys.exit(f"{os.path.relpath(CLOCK, ROOT)} must have 7 weekdays and 12 months")
    dates = [f'{w} {d} {m}' for w in weekdays for d in DAYS for m in months]
    problems = 0
    screens = sorted((m.group(1), int(m.group(2)), int(m.group(3))) for m in map(SCREEN.match, os.listdir(ROOT)) if m)
    for shape, width, height in screens:
        name = f'resources-{shape}-{width}x{height}'
        fonts = os.path.join(ROOT, name, 'fonts')
        side, ox, oy = face_frame(shape, width, height, layout['RECTANGLE_SCALE'])
        date = always_on.Font(fonts, 'Date')
        missing = sorted({c for c in ''.join(dates) if c not in date.chars})
        if missing:
            print(f"  FAIL  {name}: the Date font lacks {''.join(missing)!r}")
            problems += 1
            continue

        # Every date's ink, laid out as the watch draws it, centred on the point.
        cx, cy = ox + side // 2, oy + rounded(layout['DATE_Y'] * side)
        top = cy - date.height // 2
        spans = {c: (min(x for x, _ in ink(date, c)), max(x for x, _ in ink(date, c)),
                     min(y for _, y in ink(date, c)), max(y for _, y in ink(date, c)))
                 for c in date.chars if ink(date, c)}
        left = right = None
        widest = (0, '')
        for text in dates:
            pen = cx - date.width(text) // 2
            for c in text:
                if c in spans:
                    x = pen + date.chars[c][1]
                    left = x + spans[c][0] if left is None else min(left, x + spans[c][0])
                    right = x + spans[c][1] if right is None else max(right, x + spans[c][1])
                pen += date.chars[c][3]
            widest = max(widest, (date.width(text), text))
        used = set(''.join(dates)) & set(spans)
        box = (left - SLACK, top + min(spans[c][2] for c in used) - SLACK,
               right + SLACK, top + max(spans[c][3] for c in used) + SLACK)

        # The eyes, wide open: what the lids leave uncovered.
        lids = always_on.Font(fonts, 'LidsWide')
        lw, lh = lids.chars['A'][3], lids.height
        eye_top = corner(layout['EYE_Y'], side, oy, lh)
        eyes = []
        for glyph, across in (('A', 0.5 - layout['EYE_X']), ('B', 0.5 + layout['EYE_X'])):
            # Every pixel the lids leave less than fully covered, the clear ones (coverage 0, the iris in
            # full) included, not only the antialiased edge.
            eyes += placed(lids, glyph, corner(across, side, ox, lw), eye_top, below=255, least=0)
        gaps = {'eyes': gap(box, eyes)}

        with open(os.path.join(fonts, 'fonts.xml'), encoding='utf-8') as source:
            paws = 'filename="Prints.fnt"' in source.read()
        if paws:
            prints = always_on.Font(fonts, 'Prints')
            pw, ph = prints.chars['0'][3], prints.height
            pixels = []
            for slot in range(SLOTS):
                radius = layout['TRACK'] + (layout['GAIT'] if slot % 2 == 0 else -layout['GAIT'])
                x, y = slot_point(slot, radius)
                pixels += placed(prints, chr(ord('0') + slot), corner(x, side, ox, pw), corner(y, side, oy, ph))
            gaps['trail'] = gap(box, pixels)

        ticks = always_on.Font(fonts, 'Ticks')
        tw, th = ticks.chars['A'][3], ticks.height
        pixels = []
        for hour in range(12):
            x, y = slot_point(hour * 5, layout['TICK_TOP'] if hour == 0 else layout['TICKS'])
            pixels += placed(ticks, chr(ord('A') + hour), corner(x, side, ox, tw), corner(y, side, oy, th))
        gaps['ticks'] = gap(box, pixels)

        least = MIN_GAP * side
        short = {k: v for k, v in gaps.items() if v < least}
        report = ', '.join(f'{k} {v:.1f} px' for k, v in gaps.items())
        if short:
            problems += len(short)
            print(f"  FAIL  {name}: the date must be {least:.1f} px clear of everything; it is clear of the {report}"
                  f" (widest {widest[1]!r}, {widest[0]} px)")
        else:
            print(f"  OK    {name}: {box[2] - box[0] + 1 - 2 * SLACK} px wide at most ({widest[1]!r}),"
                  f" clear of the {report}")
    if not screens:
        sys.exit("No resources-<shape>-<W>x<H> directories found")
    if problems:
        sys.exit(f"\n{problems} PROBLEM(S)\n")


if __name__ == '__main__':
    main()
