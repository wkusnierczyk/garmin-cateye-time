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

And what users read must name them all: the store description and the README's settings table
list every setting, by the watch's names, in its order.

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

# Settings reads each setting by its place in Options.all(): each field must read the place of the
# setting it is for, so that settings reordered or swapped in the lists cannot cross over.
FIELDS = {'paws': 'secondsPaws', 'trail': 'trailLength', 'timeInEyesColour': 'timeColour', 'time': 'time',
          'trailColour': 'trailColour', 'leaderColour': 'leaderColour', 'iris': 'irisColour',
          'openness': 'eyeOpenness', 'pupil': 'pupil', 'lapBlink': 'lapBlink',
          'casualBlink': 'casualBlink', 'ticks': 'ticks', 'nose': 'nose', 'date': 'date'}
body = re.search(r'function initialize\(chosen as Array<Number>\) \{(.*?)\n    \}', code, re.S).group(1)
places = [o[0] for o in on_watch]
read = {}
# A statement may wrap over lines; a field must read exactly one place, directly.
for field, rhs in re.findall(r'\n\s*(\w+) =\s*(.*?);', body, re.S):
    used = {int(n) for n in re.findall(r'chosen\[(\d+)\]', rhs)}
    if len(used) == 1:
        place = used.pop()
        read[field] = places[place] if place < len(places) else None
wrong = [f"{f} reads {k}" for f, k in read.items() if FIELDS.get(f) != k]
wrong += [f"{f} reads no single place directly" for f in FIELDS if f not in read]
ok(not wrong, f"{SETTINGS} must read each setting at its place in {OPTIONS}: " + ', '.join(wrong))
ok(set(FIELDS.values()) == set(places), f"every setting of {OPTIONS} must be read by {SETTINGS}")
eyes = open(EYES, encoding='utf-8').read()
values = {key: names for key, _, names, _ in on_watch}


def table(name):
    """The entries of one of Settings' constant arrays."""
    body = re.search(rf'const {name} = \[(.*?)\]', code, re.S).group(1)
    return [entry.strip() for entry in body.split(',')]


# What the user reads, by string id: a value is judged by its text, not by its id's name.
text = {s.get('id'): (s.text or '').strip() for s in ET.parse(STRINGS).getroot().findall('string')}
design = open(DESIGN, encoding='utf-8').read()
artwork = open(ARTWORK, encoding='utf-8').read()


def shown(ids):
    return [text.get(i) for i in ids]


def seconds(name):
    """The seconds a value's text names, '0' for Off."""
    return '0' if text.get(name) == 'Off' else re.sub(r'\D', '', text.get(name, ''))


def section(heading):
    return re.search(rf'### {re.escape(heading)}(.*?)\n#', design, re.S).group(1)


def number(n):
    return float(n.replace('\u2212', '-'))


ok(table('TRAILS') == [seconds(n) for n in values['trailLength']], "TRAILS must be the seconds trailLength's values say")
ok(table('CASUALS') == [seconds(n) for n in values['casualBlink']], "CASUALS must be the seconds casualBlink's values say")
lids = {'Half': 'Blink.HALF', 'Full': 'Blink.SHUT', 'Off': 'Blink.OPEN'}
ok(table('LAPS') == [lids.get(t) for t in shown(values['lapBlink'])], "LAPS must be the lids lapBlink's values say")
names, codes = re.search(r'\n\|( Cream \|.*)\n\|[:|-]+\n\|(.*)\n', design).groups()
palette = dict(zip((n.strip() for n in names.split('|')), (c.strip(' `') for c in codes.split('|'))))
palette.pop('', None)
ok([c.replace('0x', '#') for c in table('PALETTE')] == [palette.get(t) for t in shown(values['trailColour'])],
   f"PALETTE must be the colours the values say, as {DESIGN} has them")

# The irises: Eyes loads one pair of bitmaps per value, which make-artwork.py draws from IRISES in
# the colours of DESIGN.md §5.5.
pairs = re.findall(r'\[Rez\.Drawables\.Iris(\w+)Left,\s*Rez\.Drawables\.Iris(\w+)Right\]', eyes)
ok([left for left, _ in pairs] == shown(values['irisColour']), f"{EYES} must load the irises irisColour's values say")
ok(all(left == right for left, right in pairs), f"{EYES} must load each iris colour for both eyes")
drawn = dict(re.findall(r"\('(\w+)', \(('#\w+', '#\w+', '#\w+')\)\)", artwork))
designed = {n: ', '.join(f"'{c}'" for c in re.findall(r'`(#\w+)`', rest))
            for n, rest in re.findall(r'\n  - (\w+)[^`]*(.*)', section('5.5 Iris'))}
ok(drawn == designed and set(drawn) >= {left for left, _ in pairs},
   f"{ARTWORK}'s IRISES must be {DESIGN} §5.5's colours")

# The time's colour: the first value is the eyes', the middle of the chosen iris's gradient, which
# IRIS_MIDDLES holds in the irises' order; the second the light grey of DESIGN.md §4.
middles = [stops.split(', ')[1].strip("'") for _, stops in
           re.findall(r"\('(\w+)', \(('#\w+', '#\w+', '#\w+')\)\)", artwork)]
grey = re.search(r'const TIME_GREY = (0x\w+);', code)
designed_grey = re.search(r'light grey `(#\w+)`', section('4.3 Colour'))
ok(shown(values['timeColour']) == ['Eyes', 'Light grey'], "timeColour's values must be Eyes, then Light grey")
ok([c.replace('0x', '#') for c in table('IRIS_MIDDLES')] == middles and len(middles) == len(pairs),
   f"IRIS_MIDDLES must be the middle colours of {ARTWORK}'s IRISES, in the irises' order")
ok(grey is not None and designed_grey is not None and grey.group(1).replace('0x', '#') == designed_grey.group(1),
   f"TIME_GREY must be {DESIGN} §4.3's light grey")


def enum(name):
    """The names of one of Eyes' enums, checked to number them 0, 1, 2, ..."""
    body = re.search(rf'enum {name} \{{(.*?)\}}', eyes, re.S).group(1)
    entries = re.findall(r'(\w+) = (\d+)', body)
    ok([int(n) for _, n in entries] == list(range(len(entries))), f"{EYES}: {name} must number its values from 0 up")
    return [n for n, _ in entries]


# The pupil setting's index is an Eyes.Pupil, which is the glyph's shape (Eyes.glyph): its names
# must follow the menu's, and the font's shapes DESIGN.md §5.4's, in the same order.
pupils = shown(values['pupil'])
ok(enum('Pupil') == ['SLIT', 'NARROW', 'MEDIUM', 'ROUND'] and pupils == ['Slit', 'Narrow', 'Medium', 'Wide'],
   f"{EYES}'s Pupil must follow the pupil setting's values: Slit, Narrow, Medium, Wide (round)")
rows = re.findall(r'\n\| (\w+)[^|]*\| (?:lens, w = ([\d.]+)|round, radius (\d+), centre \(([^,]+), ([^)]+)\))',
                  section('5.4 Pupil'))
widths = [float(w) for w in re.search(r'PUPIL_WIDTHS = \(([^)]*)\)', artwork).group(1).split(',')]
x, y, r = (number(n) for n in re.search(r'PUPIL_ROUND = \(([^)]*)\)', artwork).group(1).split(','))
ok('[outline(lens(w)) for w in PUPIL_WIDTHS] + [ellipse(' in artwork and
   [row[0] for row in rows] == pupils and
   [float(w) for _, w, *_ in rows[:-1]] == widths and
   [number(n) for n in rows[-1][3:]] + [number(rows[-1][2])] == [x, y, r],
   f"{ARTWORK}'s pupils must be {DESIGN} §5.4's, in the pupil setting's order")

# The openness: Eyes loads one font of lids per value, which make-artwork.py draws from OPENNESS at
# DESIGN.md §5.3's scales.
fonts = re.findall(r'Rez\.Fonts\.Lids(\w+)', eyes)
ok(fonts == [t.split()[0] for t in shown(values['eyeOpenness'])], f"{EYES} must load the lids eyeOpenness's values say")
scales = {n: float(s) for n, s in re.findall(r'\n\| (\w+)[^|]*\| ([\d.]+) \|', section('5.3 Openness'))}
opened = {n: float(s) for n, s in re.findall(r"\('(\w+)', ([\d.]+)\)", re.search(r'OPENNESS = (.*)', artwork).group(1))}
ok(opened == scales and set(opened) >= set(fonts), f"{ARTWORK}'s OPENNESS must be {DESIGN} §5.3's scales")
# Always-on's eyes font holds a pair per openness in OPENNESS's order, and AlwaysOnScene picks one by
# the setting's index: the two orders must be one.
ok(list(opened) == fonts, f"{ARTWORK}'s OPENNESS must be in the order of eyeOpenness's values")
# The pupils follow the fills in that font, so their first letter is the one after the last fill's, in
# AlwaysOnScene and in the burn-in check; and the check tries every openness and every pupil.
SCENE, BURN = 'source/AlwaysOnScene.mc', 'tools/check-always-on.py'
scene, burn = (open(f, encoding='utf-8').read() for f in (SCENE, BURN))
first = re.findall(r"'([A-Z])'\.toNumber\(\) \+ (openness|pupil)\)", scene)
ok(first == [('A', 'openness'), (chr(ord('A') + len(opened)), 'pupil')],
   f"{SCENE} must pick the fills from A and the pupils from the letter after the last of OPENNESS's fills")
ok(re.search(r"chr\(ord\('" + chr(ord('A') + len(opened)) + r"'\) \+ p\)", burn) is not None,
   f"{BURN} must pick the pupils from the letter after the last of OPENNESS's fills")
tuples = {n: re.findall(r"'(\w+)'", t) for n, t in re.findall(r'\n(OPENNESS|PUPILS) = \((.*?)\)', burn)}
ok(tuples.get('OPENNESS') == list(opened) and len(tuples.get('PUPILS', [])) == len(shown(values['pupil'])),
   f"{BURN} must try every openness, in OPENNESS's order, and every pupil")

# What users read of the settings: the store description lists each as a "* <name>: ..." line
# ("- " is read too), and
# the README's table has a row for each, both in the watch's order and by the watch's names (#17).
named = shown([name for _, name, _, _ in on_watch])
STORE_TEXT, README = 'store/lite/description.txt', 'README.md'
listed = re.findall(r'^[-*] ([^:\n]+):', open(STORE_TEXT, encoding='utf-8').read(), re.M)
ok(listed == named, f"{STORE_TEXT} must list every setting, as '* <name>:' (or '- '), in the watch's order: "
   + ', '.join(named))
readme = open(README, encoding='utf-8').read()
rows = [r for r in re.findall(r'^\|\s*([^|]+?)\s*\|', re.search(r'\n## Settings\n(.*?)\n## ', readme, re.S).group(1), re.M)
        if not re.fullmatch(r':?-+:?', r)]
ok(rows[1:] == named and rows[:1] == ['Setting'],
   f"{README}'s settings table must have a row for every setting, in the watch's order")

print(f"\n{'ALL CONSISTENT' if not fail else f'{len(fail)} PROBLEM(S)'}\n")
sys.exit(1 if fail else 0)
