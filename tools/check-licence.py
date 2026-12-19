#!/usr/bin/env python3
"""Check that what the build carries of the font's licence is the licence, word for word.

    python3 tools/check-licence.py          (make check-licence, part of make check)

The time's bitmaps are made from Fredoka, under the SIL Open Font License 1.1, whose condition 2
asks that every copy of the font software, a modified one included, contain the copyright notice
and the licence. The face's About page (issue #51, source/About.mc) gives the notice, and the page
it opens (source/Licence.mc) the licence's full text, both as string resources. As Heartrate Time's
check (wkusnierczyk/garmin-heartrate-time#66), this holds them to fonts/OFL-Fredoka.txt:

  - AboutCopyright, in resources/strings/strings.xml, is the licence's first line;
  - resources/strings/licence.xml holds Licence01 on, in order, and nothing else, each the
    licence's block of the same place (licence_blocks());
  - Licence.ids() names every one of them, in order;
  - no heading of the licence is longer than Licence.HEADING_MAX, which Licence.kindOf relies on.

Pure Python, no SDK.
"""
import re
import sys
import xml.etree.ElementTree as ET

LICENCE = 'fonts/OFL-Fredoka.txt'
STRINGS = 'resources/strings/strings.xml'
BLOCKS = 'resources/strings/licence.xml'
CODE = 'source/Licence.mc'

fail = []


def ok(cond, msg):
    print(f"  {'OK  ' if cond else 'FAIL'}  {msg}")
    if not cond:
        fail.append(msg)


def read(path):
    with open(path, encoding='utf-8') as f:
        return f.read()


def licence_blocks(text):
    """The licence file as the licence page shows it: each paragraph (lines between blank lines)
    with its hard line breaks rejoined by single spaces, the dashed rules left out, and a
    paragraph's all-capital first line (PREAMBLE...) a block of its own."""
    blocks = []
    for para in re.split(r'\n\s*\n', text.replace('\r', '')):
        lines = [s.strip() for s in para.split('\n')]
        lines = [s for s in lines if s and not re.fullmatch(r'-+', s)]
        if not lines:
            continue
        if len(lines) > 1 and re.fullmatch(r'[A-Z &]+', lines[0]):
            blocks.append(lines.pop(0))
        blocks.append(re.sub(r'\s+', ' ', ' '.join(lines)))
    return blocks


def strings(path):
    return [(e.get('id'), e.text or '') for e in ET.parse(path).getroot().iter('string')]


licence = read(LICENCE)
ok('SIL OPEN FONT LICENSE' in licence, f"{LICENCE} must be the SIL Open Font License")

# The About page's copyright line: the licence's first line, word for word.
notice = licence.splitlines()[0].strip()
about = dict(strings(STRINGS)).get('AboutCopyright')
ok(about == notice, f"{STRINGS}'s AboutCopyright must be {LICENCE}'s first line, word for word"
   + ('' if about == notice else f" ({about!r} is not {notice!r})"))

# The licence page's blocks: Licence01 on, in order, the file's blocks word for word.
want = licence_blocks(licence)
ids = [f'Licence{i:02d}' for i in range(1, len(want) + 1)]
found = strings(BLOCKS)
ok([i for i, _ in found] == ids, f"{BLOCKS} must hold Licence01 to Licence{len(want):02d}, in order, and nothing else")
bad = [i for (i, t), w in zip(found, want) if t != w]
ok(len(found) == len(want) and not bad,
   f"the licence page's strings must be {LICENCE}'s {len(want)} blocks, word for word"
   + (f" (differ: {bad[:3]})" if bad else ""))

# Licence.ids() names them through a local for Rez.Strings (r.Licence01): every .LicenceNN in the
# code, comments left out, so that an id commented out counts as gone.
code = re.sub(r'/\*.*?\*/|//[^\n]*', '', read(CODE), flags=re.S)
ok(re.findall(r'\.(Licence\d+)\b', code) == ids, "Licence.ids() must load every licence block, in order")

# Licence.kindOf takes a text longer than HEADING_MAX for a paragraph without looking at its
# characters, so every heading must be no longer.
most = re.search(r'const HEADING_MAX = (\d+);', code)
heads = [b for b in want if re.fullmatch(r'[A-Z &]+', b)]
ok(most is not None and heads and all(len(b) <= int(most.group(1)) for b in heads),
   "every heading of the licence must be no longer than Licence.HEADING_MAX")

print(f"\n{'ALL CONSISTENT' if not fail else f'{len(fail)} PROBLEM(S)'}\n")
sys.exit(1 if fail else 0)
