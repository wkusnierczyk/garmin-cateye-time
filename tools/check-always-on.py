#!/usr/bin/env python3
"""Check that always-on keeps to the AMOLED burn-in limits, on every resolution (design/DESIGN.md §10).

For each resources-<shape>-<W>x<H>/, a day of always-on scenes is laid out from the fonts there
(AlwaysOnDigits, AlwaysOnEyes, Veil), as source/AlwaysOnScene.mc lays them out and draws them, on
24 hours and on 12, and through the veil as source/utils/AlwaysOn.mc places it each minute; for
every pair of the Eyes and Pupils settings, the 16 eyes always-on can draw. Then, for each:

  - in every minute, the pixels lit are under LIMIT of the screen's (the round screen's disc, or
    the whole rectangle), Garmin's guideline for always-on;
  - no pixel is lit two minutes running, 23:59 to 0:00 included, so none stays lit longer than a
    minute;
  - every pixel the block can light is under the veil, wherever the minute puts it.

A pixel counts as lit if anything of it shows: any coverage of a digit; any of an eye that its
pupil does not cover in full. Colour plays no part: the Time colour setting and the iris change
what colour a lit pixel is, never whether it is lit, so one check covers every colour. Pure
Python, no Pillow: the font sheets are read with the small PNG reader below, which takes the 8-bit
greys tools/make-artwork.py writes.

The eyes lie left of the time, apart from every digit (checked), so a frame's lit pixels are the
time's and the eyes', counted apart: the day is laid out once for the time, and each pair of eyes
added to it, lit by the veil's phase of the minute.

Usage:
  tools/check-always-on.py
"""
import os
import re
import struct
import sys
import zlib

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
LIMIT = 0.10
# AlwaysOnEyes' glyphs, as source/AlwaysOnScene.mc picks them: the pair filled for each value of
# Eyes (Eyes.Openness) from A, and the pair's pupils for each value of Pupils (Eyes.Pupil) from E.
OPENNESS = ('Sleepy', 'Relaxed', 'Alert', 'Wide')
PUPILS = ('Slit', 'Narrow', 'Medium', 'Wide')
# The veil as source/AlwaysOnScene.mc draws it (VEIL): its one glyph twice, side by side. main
# refuses to run if the source's VEIL says otherwise.
VEIL = 'AA'
SCREEN = re.compile(r'^resources-(round|rectangle)-(\d+)x(\d+)$')


def png(path):
    """An 8-bit grey, non-interlaced PNG's rows, as bytes."""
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
    if (depth, colour, interlace) != (8, 0, 0):
        sys.exit(f"{path}: 8-bit grey, not interlaced, is what this reads; it has depth {depth},"
                 f" colour type {colour}, interlace {interlace}")
    raw = zlib.decompress(packed)
    rows, above = [], bytearray(width)
    for y in range(height):
        start = y * (width + 1)
        kind, line = raw[start], bytearray(raw[start + 1:start + 1 + width])
        for x in range(width):
            left = line[x - 1] if x else 0
            up = above[x]
            corner = above[x - 1] if x else 0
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
        rows.append(bytes(line))
        above = line
    return rows


class Font:
    """A bitmap font as the watch reads it: its line height, and per character its coverage rows,
    xoffset and xadvance."""

    def __init__(self, fonts, name):
        with open(os.path.join(fonts, name + '.fnt'), encoding='utf-8') as source:
            text = source.read()
        self.height = int(re.search(r'lineHeight=(\d+)', text).group(1))
        sheet = png(os.path.join(fonts, name + '.png'))
        self.chars = {}
        for line in text.splitlines():
            if line.startswith('char '):
                f = {k: int(v) for k, v in re.findall(r'(\w+)=(-?\d+)', line)}
                rows = [sheet[f['y'] + r][f['x']:f['x'] + f['width']] for r in range(f['height'])]
                self.chars[chr(f['id'])] = (rows, f['xoffset'], f['yoffset'], f['xadvance'])

    def width(self, text):
        return sum(self.chars[c][3] for c in text)


class Screen:
    """Pixels as the bits of one integer, (x, y) at y * width + x."""

    def __init__(self, shape, width, height):
        self.width, self.height = width, height
        r = width / 2
        self.area = 0
        for y in range(height):
            for x in range(width):
                if shape == 'rectangle' or (x + 0.5 - r) ** 2 + (y + 0.5 - height / 2) ** 2 <= r * r:
                    self.area |= 1 << (y * width + x)
        self.pixels = count(self.area)

    def bits(self, x, y, rows, test):
        """The pixels of rows of coverage placed at (x, y) for which test(coverage) holds."""
        out = 0
        for r, row in enumerate(rows):
            line = 0
            for c, value in enumerate(row):
                if test(value):
                    line |= 1 << c
            if line:
                if not (0 <= x and x + len(row) <= self.width and 0 <= y + r < self.height):
                    sys.exit(f"a glyph at ({x}, {y}) leaves the {self.width} x {self.height} screen")
                out |= line << ((y + r) * self.width + x)
        return out

    def text(self, font, x, y, text, test=lambda v: v > 0):
        out = 0
        for c in text:
            rows, xoffset, yoffset, advance = font.chars[c]
            out |= self.bits(x + xoffset, y + yoffset, rows, test)
            x += advance
        return out

    def box(self, x, y, width, height):
        line = (1 << width) - 1
        return sum(line << ((y + r) * self.width + x) for r in range(height))


def count(bits):
    return bits.bit_count() if hasattr(bits, 'bit_count') else bin(bits).count('1')


def start(x, y, minute):
    """source/utils/AlwaysOn.mc's start."""
    return x + ((x + y + minute) & 1)


def shown_hour(hour, is24):
    """source/utils/Clock.mc's shownHour."""
    if not is24:
        hour = hour % 12 or 12
    return hour


def check(directory, shape, width, height):
    """The problems of one resolution, and what it lights at most: (problems, share, when)."""
    fonts = os.path.join(ROOT, directory, 'fonts')
    digits, eyes, veil = (Font(fonts, n) for n in ('AlwaysOnDigits', 'AlwaysOnEyes', 'Veil'))
    screen = Screen(shape, width, height)
    # AlwaysOnScene.initialize; every number here is positive, so // is Monkey C's /.
    middle, centre = width // 2, height // 2
    cell, colon, pair = digits.width('0'), digits.width(':'), eyes.width('A')
    eyes_x = middle - (pair + 4 * cell + colon) // 2
    eyes_y = centre - eyes.height // 2
    time_x = eyes_x + pair
    time_y = centre - digits.height // 2
    veil_x = middle - veil.width(VEIL) // 2
    veil_y = centre - veil.height // 2

    # The veil's black pixels, as it stands in an even and an odd minute.
    black = [screen.text(veil, start(veil_x, veil_y, m), veil_y, VEIL, lambda v: v == 255) for m in (0, 1)]
    under = screen.box(veil_x + 1, veil_y, veil.width(VEIL) - 1, veil.height)
    # The two phases between them black out every pixel under the veil, so that no pixel there is
    # lit two minutes running whatever is drawn: also when the hours, the openness or the pupil
    # change during sleep, which the days below do not walk through, and at the seam between the
    # veil's two pieces.
    problems = []
    clear = ~black[0] & ~black[1] & under
    if clear:
        problems.append(f"{count(clear)} pixels under the veil are clear in both minutes")

    # The time through a day, as AlwaysOnScene.draw draws it: the hour from time_x, the colon and
    # the minutes after one digit's cell or two (colonX). What each minute lights of it, and the
    # veil's phase then. No pixel of it is lit two minutes running, and a pair of eyes, apart from
    # it, cannot change that.
    hours, rows, after = {}, [], {}
    for wide in (1, 2):
        x = time_x + wide * cell
        after[wide] = [screen.text(digits, x, time_y, ':') | screen.text(digits, x + colon, time_y, f'{m:02d}')
                       for m in range(60)]
    everything = 0
    for is24 in (True, False):
        previous = None
        # A day and the minute after it, so that 23:59 to 0:00 is checked too.
        for k in range(1441):
            hour, minute = (k // 60) % 24, k % 60
            shown = shown_hour(hour, is24)
            if shown not in hours:
                hours[shown] = screen.text(digits, time_x, time_y, f'{shown}')
            frame = hours[shown] | after[1 if shown < 10 else 2][minute]
            everything |= frame
            lit = frame & ~black[minute & 1]
            name = f"{shown}:{minute:02d} on {'24' if is24 else '12'} hours"
            rows.append((name, minute & 1, count(lit & screen.area)))
            if previous is not None and previous & lit:
                problems.append(f"{count(previous & lit)} pixels are lit at {name} and the minute before")
            previous = lit

    # Each pair of eyes in its colour, less what its pupils cover in full.
    pairs = {}
    for o, openness in enumerate(OPENNESS):
        filled = screen.text(eyes, eyes_x, eyes_y, chr(ord('A') + o))
        for p, pupil in enumerate(PUPILS):
            covered = screen.text(eyes, eyes_x, eyes_y, chr(ord('E') + p), lambda v: v == 255)
            pairs[f'{openness} and {pupil}'] = filled & ~covered
    every_pair = 0
    for pair in pairs.values():
        every_pair |= pair
    if every_pair & everything:
        return [f"{count(every_pair & everything)} pixels of the eyes are the time's too"], 0, None
    everything |= every_pair

    # Each pair through the day, lit through the veil as the minute has it: one minute's pixels of
    # it are never the next's, its two phases sharing none.
    most, when = 0, None
    for which, pair in pairs.items():
        lit = [pair & ~black[phase] for phase in (0, 1)]
        if lit[0] & lit[1]:
            problems.append(f"{which}: {count(lit[0] & lit[1])} pixels of the eyes are lit two minutes running")
        shown = [count(lit[phase] & screen.area) for phase in (0, 1)]
        for name, phase, time_shown in rows:
            total = time_shown + shown[phase]
            if total > most:
                most, when = total, f"{which}, {name}"
            if total >= LIMIT * screen.pixels:
                problems.append(f"{which}, {name} lights {total / screen.pixels:.2%} of the screen,"
                                f" {LIMIT:.0%} or more")
    outside = everything & ~under
    if outside:
        problems.append(f"{count(outside)} pixels of the block are not under the veil")
    return problems, most / screen.pixels, when


def main(arguments):
    if arguments:
        sys.exit(__doc__)
    with open(os.path.join(ROOT, 'source', 'AlwaysOnScene.mc')) as source:
        drawn = re.search(r'static const VEIL = "([^"]*)";', source.read())
    if not drawn or drawn.group(1) != VEIL:
        sys.exit(f"source/AlwaysOnScene.mc draws the veil as {drawn and drawn.group(1)!r}, this check as {VEIL!r}")
    screens = sorted((d, *SCREEN.match(d).groups()) for d in os.listdir(ROOT) if SCREEN.match(d))
    if not screens:
        sys.exit("no resources-<shape>-<W>x<H>/ directories found")
    wrong = 0
    for directory, shape, width, height in screens:
        problems, share, when = check(directory, shape, int(width), int(height))
        for problem in problems[:10]:
            print(f"  FAIL  {directory}: {problem}")
        if len(problems) > 10:
            print(f"  FAIL  {directory}: and {len(problems) - 10} more")
        if not problems:
            print(f"  OK    {directory}: at most {share:.2%} lit ({when}), no pixel lit two minutes running")
        wrong += len(problems)
    if wrong:
        sys.exit(f"\n{wrong} PROBLEM(S): always-on breaks the burn-in limits (design/DESIGN.md §10)\n")


if __name__ == '__main__':
    main(sys.argv[1:])
