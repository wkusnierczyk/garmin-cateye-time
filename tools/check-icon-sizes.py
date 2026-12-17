#!/usr/bin/env python3
"""Check every product's launcher icon against the size its device asks for.

make check-icons holds the icons, the mapping in monkey.jungle and docs/graphics.md's table to
each other, but it compares the mapping with the SDK's device definitions only when it finds
them, and passes without a word when it does not -- as on CI's checks job, which has no SDK. A
product mapped to the wrong size then passes, and the watch scales the icon. This check needs the
definitions, and fails without them: CI runs it in the tester image, which has them.

For each product in the manifests, the size its resourcePath in monkey.jungle names
(resources-icon-<size>) must be the launcherIcon of its Devices/<product>/compiler.json, and that
directory must hold the icon. The definitions are looked for where tools/ci-devices.py looks, or
in DEVICES_DIR when it is set.

Usage:
  tools/check-icon-sizes.py

Needs nothing but Python, and the device definitions the SDK manager downloads.
"""
import json
import os
import re
import sys
import xml.etree.ElementTree as ET

# Every edition's: make check-manifests keeps their product lists the same, and this does not lean on it.
MANIFESTS = ['manifest.xml', 'manifest-premium.xml', 'manifest-dev.xml']
IQ = '{http://www.garmin.com/xml/connectiq}'
JUNGLE = 'monkey.jungle'
# As tools/ci-devices.py: macOS, then Linux (the tester image keeps them in root's home).
DEVICE_DIRS = [
    '~/Library/Application Support/Garmin/ConnectIQ/Devices',
    '~/.Garmin/ConnectIQ/Devices',
]
MAPPING_RE = re.compile(r'^(\w+)\.resourcePath\s*=.*;resources-icon-(\d+)\s*$', re.M)


def devices_dir():
    named = os.environ.get('DEVICES_DIR')
    candidates = [named] if named else [os.path.expanduser(d) for d in DEVICE_DIRS]
    for d in candidates:
        if os.path.isdir(d):
            return d
    sys.exit('FAIL  no device definitions; looked in:\n  ' + '\n  '.join(candidates)
             + '\nThe check needs them and does not skip: run it where the SDK is, as CI\'s build job does.')


def main():
    root = devices_dir()
    # Parsed as XML, so no layout of an element (an attribute on its own line) hides a product.
    products = []
    for manifest in MANIFESTS:
        found = [e.get('id') for e in ET.parse(manifest).getroot().iter(f'{IQ}product')]
        if not found:
            sys.exit(f'FAIL  {manifest} lists no products: nothing would be checked')
        products += [p for p in found if p not in products]
    mapped = {p: int(s) for p, s in MAPPING_RE.findall(open(JUNGLE, encoding='utf-8').read())}
    wrong = []
    for product in products:
        definition = os.path.join(root, product, 'compiler.json')
        if not os.path.isfile(definition):
            wrong.append(f'{product}: no device definition at {definition}')
            continue
        icon = json.load(open(definition, encoding='utf-8')).get('launcherIcon') or {}
        width, height = icon.get('width'), icon.get('height')
        size = mapped.get(product)
        if size is None:
            wrong.append(f'{product}: no resources-icon-<size> in {JUNGLE}')
        elif (width, height) != (size, size):
            wrong.append(f'{product}: mapped to {size} x {size}, its device asks for {width} x {height}')
        elif not os.path.isfile(os.path.join(f'resources-icon-{size}', 'drawables', 'launcher_icon.png')):
            wrong.append(f'{product}: resources-icon-{size}/drawables/launcher_icon.png is missing')
    for line in wrong:
        print(f'  FAIL  {line}')
    if wrong:
        sys.exit(f'\n{len(wrong)} PROBLEM(S): run make icons\n')
    print(f'  OK    every product\'s icon is the size its device asks for ({len(products)}, from {root})')
    return 0


if __name__ == '__main__':
    sys.exit(main())
