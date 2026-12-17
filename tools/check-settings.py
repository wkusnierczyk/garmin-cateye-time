#!/usr/bin/env python3
"""Verify that the settings agree wherever they are written down.

source/Options.mc lists the settings for the watch's menu, resources/settings/settings.xml for
the phone's screen, and resources/properties/properties.xml declares their properties. A value
offered in one place and not another, or in another order, would be a setting that does
something else on the phone than on the watch, and nothing else would notice. For each setting
the three must have the same key, name, values and default, in one order, and the phone's list
must number its values 0, 1, 2, ... as the watch does. Every string they name must exist.

And a value must do what its name says: the tables of source/Settings.mc and source/Eyes.mc
that turn an index into seconds, a colour, a lid or a shape must follow the names' order. The
colours are those of the palette in design/DESIGN.md §11.

Pure Python, no SDK.
"""
import re
import sys
import xml.etree.ElementTree as ET

OPTIONS = 'source/Options.mc'
PHONE = 'resources/settings/settings.xml'
PROPERTIES = 'resources/properties/properties.xml'
STRINGS = 'resources/strings/strings.xml'
SETTINGS = 'source/Settings.mc'
EYES = 'source/Eyes.mc'
DESIGN = 'design/DESIGN.md'
ARTWORK = 'tools/make-artwork.py'
# Storage with no setting: it keeps the property table there.
MARKER = 'settingsSchema'

fail = []


def ok(cond, msg):
    print(f"  {'OK  ' if cond else 'FAIL'}  {msg}")
    if not cond:
        fail.append(msg)


def strings(text):
    return re.findall(r'Rez\.Strings\.(\w+)', text)


def watch():
    """[(key, name, values or None for an on/off setting, default)] from Options.mc."""
    code = open(OPTIONS, encoding='utf-8').read()
    colours = strings(re.search(r'function colours\(\).*?\n    }', code, re.S).group(0))
    found = []
    for entry in re.split(r'\bnew Option\(', code[code.index('function all()'):])[1:]:
        key, name, rest = re.match(r'"(\w+)", Rez\.Strings\.(\w+),(.*)', entry, re.S).groups()
        # The default is the last argument: the last number before the call's closing bracket.
        values, default = re.match(r'(.*),\s*(\d+)\)', rest, re.S).groups()
        found.append((key, name, None if values.strip() == 'null'
                      else strings(values) + (colours if 'colours()' in values else []), int(default)))
    return found


def reference(text, kind):
    return text.removeprefix(f'@{kind}.')


def phone():
    found = []
    for setting in ET.parse(PHONE).getroot().findall('setting'):
        config = setting.find('settingConfig')
        values = None
        if config.get('type') == 'list':
            entries = config.findall('listEntry')
            values = [reference(e.text.strip(), 'Strings') for e in entries]
            numbers = [e.get('value') for e in entries]
            ok(numbers == [str(i) for i in range(len(entries))],
               f"{PHONE}: {setting.get('propertyKey')} must number its values from 0 up")
        found.append((reference(setting.get('propertyKey'), 'Properties'),
                      reference(setting.get('title'), 'Strings'), values))
    return found


print("\nSETTINGS")
on_watch, on_phone = watch(), phone()
ok(len(on_watch) > 0, f"{OPTIONS} must list the settings")
ok([o[0] for o in on_watch] == [s[0] for s in on_phone],
   f"{PHONE} must have the settings of {OPTIONS}, in its order")
by_key = {s[0]: s for s in on_phone}
declared = {p.get('id'): (p.get('type'), (p.text or '').strip()) for p in ET.parse(PROPERTIES).getroot().findall('property')}
ok(MARKER in declared, f"{PROPERTIES} must declare {MARKER}")
ok([k for k in declared if k != MARKER] == [o[0] for o in on_watch],
   f"{PROPERTIES} must declare the settings of {OPTIONS}, in its order")
known = {s.get('id') for s in ET.parse(STRINGS).getroot().findall('string')}
for key, name, values, default in on_watch:
    _, title, entries = by_key.get(key, (None, None, None))
    ok((title, entries) == (name, values), f"{key} must have the same name and values on the phone and on the watch")
    expected = ('boolean', 'true' if default else 'false') if values is None else ('number', str(default))
    ok(declared.get(key) == expected, f"{key} must be declared as a {expected[0]}, {expected[1]} by default")
    ok(default < len(values or [0, 1]), f"{key}'s default must be one of its values")
    missing = [s for s in [name] + (values or []) if s not in known]
    ok(not missing, f"{key}'s texts must be in {STRINGS}" + (f": {', '.join(missing)} missing" if missing else ""))

print("\nWHAT THE VALUES DO")
code = open(SETTINGS, encoding='utf-8').read()
eyes = open(EYES, encoding='utf-8').read()
values = {key: names for key, _, names, _ in on_watch}


def table(name):
    """The entries of one of Settings' constant arrays."""
    body = re.search(rf'const {name} = \[(.*?)\]', code, re.S).group(1)
    return [entry.strip() for entry in body.split(',')]


def seconds(name):
    return '0' if name == 'BlinkOff' else re.sub(r'\D', '', name)


ok(table('TRAILS') == [seconds(n) for n in values['trailLength']], "TRAILS must be the seconds trailLength's values name")
ok(table('CASUALS') == [seconds(n) for n in values['casualBlink']], "CASUALS must be the seconds casualBlink's values name")
lids = {'BlinkHalf': 'Blink.HALF', 'BlinkFull': 'Blink.SHUT', 'BlinkOff': 'Blink.OPEN'}
ok(table('LAPS') == [lids[n] for n in values['lapBlink']], "LAPS must be the lids lapBlink's values name")
names, codes = re.search(r'\n\|( Cream \|.*)\n\|[:|-]+\n\|(.*)\n', open(DESIGN, encoding='utf-8').read()).groups()
palette = dict(zip((n.strip() for n in names.split('|')), (c.strip(' `') for c in codes.split('|'))))
palette.pop('', None)
ok([c.replace('0x', '#') for c in table('PALETTE')] == [palette.get(n.removeprefix('Colour')) for n in values['hourColour']],
   f"PALETTE must be the colours the values name, as {DESIGN} has them")
pairs = re.findall(r'\[Rez\.Drawables\.(Iris\w+)Left,\s*Rez\.Drawables\.(Iris\w+)Right\]', eyes)
ok([left for left, _ in pairs] == values['irisColour'], f"{EYES} must load the irises irisColour's values name")
ok(all(left == right for left, right in pairs), f"{EYES} must load each iris colour for both eyes")


def enum(name):
    """The names of one of Eyes' enums, checked to number them 0, 1, 2, ..."""
    body = re.search(rf'enum {name} \{{(.*?)\}}', eyes, re.S).group(1)
    entries = re.findall(r'(\w+) = (\d+)', body)
    ok([int(n) for _, n in entries] == list(range(len(entries))), f"{EYES}: {name} must number its values from 0 up")
    return [n for n, _ in entries]


# The pupil setting's index is an Eyes.Pupil, which is the glyph's shape (Eyes.glyph): its names
# must follow the menu's, and the font's shapes design/DESIGN.md §5.4's, in the same order.
ok(enum('Pupil') == ['SLIT', 'NARROW', 'MEDIUM', 'ROUND'] and
   values['pupil'] == ['PupilSlit', 'PupilNarrow', 'PupilMedium', 'PupilWide'],
   f"{EYES}'s Pupil must follow the pupil setting's values: Slit, Narrow, Medium, Wide (round)")
section = re.search(r'### 5\.4 Pupil(.*?)\n###? ', open(DESIGN, encoding='utf-8').read(), re.S).group(1)
designed = re.findall(r'\n\| (\w+)[^|]*\| (?:lens, w = ([\d.]+)|(round))', section)
artwork = open(ARTWORK, encoding='utf-8').read()
widths = re.search(r'PUPIL_WIDTHS = \(([^)]*)\)', artwork).group(1).replace(' ', '').split(',')
ok('[outline(lens(w)) for w in PUPIL_WIDTHS] + [ellipse(' in artwork and
   [name for name, _, _ in designed] == [n.removeprefix('Pupil') for n in values['pupil']] and
   [w or r for _, w, r in designed] == widths + ['round'],
   f"{ARTWORK}'s pupils must be {DESIGN} §5.4's, in the pupil setting's order")
ok(re.findall(r'Rez\.Fonts\.Lids(\w+)', eyes) == [n.removeprefix('Eyes') for n in values['eyeOpenness']],
   f"{EYES} must load the lids eyeOpenness's values name")

print(f"\n{'ALL CONSISTENT' if not fail else f'{len(fail)} PROBLEM(S)'}\n")
sys.exit(1 if fail else 0)
