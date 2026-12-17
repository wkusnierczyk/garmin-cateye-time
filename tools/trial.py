#!/usr/bin/env python3
"""Write the files a trial build needs: the development build, for a product no manifest lists.

A trial build tries the face on a watch before it is decided whether the face ships there: the
fenix 7X Solar, for the MIP screens (issue #22). The manifests stay as they are, so nothing of
the trial can reach a store build, and make check-manifests still holds the three to one product
list. This writes, from the development build's own files,

  manifest-trial.xml    manifest-dev.xml with the product added: the same application, its id,
                        its name and its log
  trial/trial.jungle    dev.jungle naming that manifest instead, with the product's launcher icon

and make build, test, run and sideload take them when TRIAL names the product (the Makefile).
Both are build output: git ignores them, make clean removes them, and they are written again at
every build, so a change to manifest-dev.xml or dev.jungle reaches the trial at once.

The manifest is beside the others because monkeyc takes a project's default resource paths, the
resources/ directory and the resources-<shape>-<W>x<H>/ of the product's device family, from the
manifest's directory; the jungle is in a directory of its own because make check-manifests and
make check-dev-leak read every *.jungle here, and its paths, relative to it, are rewritten to
reach the same directories.

The product's artwork must be there (tools/make-artwork.py's SCREENS), and a launcher icon of the
size its device asks for (resources-icon-<size>/); both are looked for, and the build refused
without them, rather than left to fail as undefined symbols.

Usage:
  tools/trial.py <product>

Needs nothing but Python, and the product's device definition: under $CIQ_HOME/Devices, else
where tools/check-icon-sizes.py looks.
"""
import json
import os
import re
import sys

MANIFEST = 'manifest-dev.xml'
JUNGLE = 'dev.jungle'
TRIAL_MANIFEST = 'manifest-trial.xml'
TRIAL_DIR = 'trial'
TRIAL_JUNGLE = os.path.join(TRIAL_DIR, 'trial.jungle')
# From trial/ back to here.
UP = '..'
DEVICE_DIRS = [
    '~/Library/Application Support/Garmin/ConnectIQ/Devices',
    '~/.Garmin/ConnectIQ/Devices',
]
NOTE = '# Written by tools/trial.py from {} for the trial build of {} (make TRIAL={}): do not edit.\n'


def refuse(*lines):
    sys.exit('\n'.join(lines))


def definition(product):
    home = os.environ.get('CIQ_HOME')
    dirs = [os.path.join(home, 'Devices')] if home else []
    dirs += [os.path.expanduser(d) for d in DEVICE_DIRS]
    for d in dirs:
        path = os.path.join(d, product, 'compiler.json')
        if os.path.isfile(path):
            with open(path, encoding='utf-8') as f:
                return json.load(f)
    refuse(f'No device definition for {product}; looked in:', *(f'  {d}' for d in dirs),
           'Download the device in the SDK manager, or check the product id.')


def manifest(text, product):
    """manifest-dev.xml with the product added at the end of the list, as the others are indented."""
    if f'<iq:product id="{product}"/>' in text:
        refuse(f'{MANIFEST} lists {product} already: build it without TRIAL.')
    last = re.findall(r'^([ \t]*)<iq:product id="[^"]*"/>\n', text, re.M)
    if not last or len(re.findall(r'^[ \t]*</iq:products>', text, re.M)) != 1:
        refuse(f'{MANIFEST}: expected one <iq:products> list, one product to a line.')
    return re.sub(r'^([ \t]*)</iq:products>',
                  lambda m: f'{last[-1]}<iq:product id="{product}"/>\n{m.group(1)}</iq:products>',
                  text, flags=re.M)


# What dev.jungle may set. The keys whose values are paths, which monkeyc resolves from the
# jungle's own directory, are rewritten to reach the same place from trial/: a key ending in one
# of PATH_KEYS, whatever its qualifier (base., a product, a device family), and a language's
# resources (<qualifier>.lang.<code>). PLAIN_KEYS and project.* hold no path and are copied. Any
# other key is refused rather than copied with a path that would point elsewhere.
PATH_KEYS = ('sourcePath', 'resourcePath', 'barrelPath', 'personality')
PLAIN_KEYS = ('excludeAnnotations', 'annotations')
ASSIGNMENT_RE = re.compile(r'^\s*([\w.-]+)\s*=\s*(.*?)\s*$')


def path_valued(key):
    parts = key.split('.')
    if parts[0] == 'project':
        return False
    if parts[-1] in PATH_KEYS or 'lang' in parts[:-1]:
        return True
    if parts[-1] in PLAIN_KEYS:
        return False
    refuse(f'{JUNGLE}: tools/trial.py does not know whether {key} holds paths;'
           ' teach it (PATH_KEYS, PLAIN_KEYS) before a trial build.')


def moved(value):
    """A list of paths, each relative to here, made relative to trial/."""
    # Quoted paths and grouped barrels ([a;b]) are not parsed: refused rather than rebased wrong.
    if any(c in value for c in '"\'[]'):
        refuse(f'{JUNGLE}: a quoted path or a barrel group ({value}); tools/trial.py rebases plain'
               ' paths only: teach it before a trial build.')
    # A reference to another key, $(...), is that key's, already resolved where it was set.
    parts = [p.strip() for p in value.split(';') if p.strip()]
    return ';'.join(p if p.startswith('$(') or os.path.isabs(p) else f'{UP}/{p}' for p in parts)


def jungle(text, product, icon):
    """dev.jungle naming the trial's manifest, its paths reached from trial/."""
    out = []
    named = []
    for number, line in enumerate(text.splitlines(), 1):
        if not line.strip() or line.lstrip().startswith('#'):
            out.append(line + '\n')
            continue
        if line.rstrip().endswith('\\'):
            refuse(f'{JUNGLE}:{number}: a value continued on the next line; tools/trial.py takes one to a line.')
        body, hash_, comment = line.partition('#')
        match = ASSIGNMENT_RE.match(body)
        if not match:
            refuse(f'{JUNGLE}:{number}: not a "key = value" line: {line}')
        key, value = match.groups()
        if key == 'project.manifest':
            named.append(value)
            value = f'{UP}/{TRIAL_MANIFEST}'
        elif path_valued(key):
            value = moved(value)
        out.append(f'{key} = {value}' + (f' {hash_}{comment}' if hash_ else '') + '\n')
    if named != [MANIFEST]:
        refuse(f'{JUNGLE}: expected one line "project.manifest = {MANIFEST}", found {named}.')
    out.append(f'\n# The launcher icon of the size {product} asks for, as monkey.jungle maps the '
               'manifests\' products.\n')
    out.append(f'{product}.resourcePath = $({product}.resourcePath);{UP}/resources-icon-{icon}\n')
    return NOTE.format(JUNGLE, product, product) + ''.join(out)


def write(path, text):
    """Write only what changed, so that monkeyc sees no new file without a change."""
    if os.path.exists(path):
        with open(path, encoding='utf-8') as f:
            if f.read() == text:
                return
    os.makedirs(os.path.dirname(path) or '.', exist_ok=True)
    with open(path, 'w', encoding='utf-8') as f:
        f.write(text)


def main(arguments):
    if len(arguments) != 1 or not re.fullmatch(r'\w+', arguments[0]):
        sys.exit(__doc__)
    product = arguments[0]
    device = definition(product)
    family = device.get('deviceFamily', '')
    if not os.path.isdir(f'resources-{family}'):
        refuse(f'No artwork for {product}\'s screen, resources-{family}/:',
               'add the screen to SCREENS in tools/make-artwork.py, then make artwork.')
    icon = device.get('launcherIcon') or {}
    size = icon.get('width')
    if not size or icon.get('height') != size:
        refuse(f'{product}\'s device definition asks for no square launcher icon: {icon}.')
    if not os.path.isfile(os.path.join(f'resources-icon-{size}', 'drawables', 'launcher_icon.png')):
        refuse(f'No launcher icon of {size} x {size} for {product}, resources-icon-{size}/.')
    with open(MANIFEST, encoding='utf-8') as f:
        trial_manifest = manifest(f.read(), product)
    with open(JUNGLE, encoding='utf-8') as f:
        trial_jungle = jungle(f.read(), product, size)
    write(TRIAL_MANIFEST, trial_manifest)
    write(TRIAL_JUNGLE, trial_jungle)
    print(f'Trial build of {product} ({family}, a {size} px icon): {TRIAL_MANIFEST}, {TRIAL_JUNGLE}')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
