#!/usr/bin/env python3
"""Verify the three manifests agree on everything they are meant to share.

manifest.xml is Lite's, manifest-premium.xml Premium's and manifest-dev.xml the development
build's. Each jungle names one, because monkeyc will not set project.manifest twice in one build,
so the product list -- and the permissions, languages, API level, entry point and launcher icon
with it -- exists three times. This is the check that the copies have not drifted. Adapted from
Matrix Time's (wkusnierczyk/garmin-matrix-time#135).

  - the application id must be the edition's own, pinned in IDS: it is what makes each a
    separate app in the store and on the watch. Two ids that merely differ could still be
    swapped, and an upload of Premium's bundle under Lite's id publishes the paid edition free
    (wkusnierczyk/garmin-heartrate-time#127);
  - the version may differ: the owner gives each edition a new one on its own terms;
  - nothing else may, but the development build's entry point, DevApp (dev/source/DevApp.mc),
    which extends the store builds' App. The name is @Strings.AppName in all three, and
    Premium's own comes from premium/resources-base/strings/strings.xml, the development
    build's from dev/resources-base/strings/strings.xml;
  - each asks for Positioning, and for nothing else: the face reads the clock, its own settings,
    and for Adaptive's sunrise and sunset the watch's last known position (issue #71), accepted at
    install; with no position yet, Adaptive takes 06:00 and 18:00. The weather's location gives none
    without it (simulator, 25 December 2026).

manifest.xml is the one to edit first; copy the change across. Pure Python, no SDK.
"""
import difflib
import glob
import re
import sys

from manifest_id import application_id

LITE = 'manifest.xml'
PREMIUM = 'manifest-premium.xml'
DEV = 'manifest-dev.xml'

# Each edition's application id, for good: never edit one, and never swap them.
IDS = {
    LITE: '99bbd88b-bfb6-4ebf-b9af-438470cf600f',
    PREMIUM: '691315d0-a5c3-490d-ad1b-a3aea1a9020b',
    DEV: 'f8691d88-e3bb-44de-830d-2ca959f1e216',
}

# Each manifest's entry point: the development build's application extends the store builds'.
ENTRIES = {LITE: 'App', PREMIUM: 'App', DEV: 'DevApp'}

# The permissions every manifest asks for: Positioning, for Adaptive's sunrise and sunset (Daylight).
PERMISSIONS = ['Positioning']

# The attributes of <iq:application> that are allowed to differ (the entry as ENTRIES pins it),
# replaced by a placeholder before the files are compared as text.
PER_EDITION = ('id', 'version', 'entry')

APPLICATION_RE = re.compile(r'<iq:application\b[^>]*>')
ENTRY_RE = re.compile(r'''\sentry\s*=\s*(?:"([^"]*)"|'([^']*)')''')

fail = []


def ok(cond, msg):
    print(f"  {'OK  ' if cond else 'FAIL'}  {msg}")
    if not cond:
        fail.append(msg)


def shared(text, path):
    """The manifest with the per-edition attributes blanked out."""
    tags = APPLICATION_RE.findall(text)
    if len(tags) != 1:
        sys.exit(f"{path}: expected one <iq:application> element, found {len(tags)}")
    blanked = tags[0]
    for name in PER_EDITION:
        blanked = re.sub(rf'''(\s{name}\s*=\s*)(?:"[^"]*"|'[^']*')''', r'\g<1>"<per-edition>"', blanked)
    return text.replace(tags[0], blanked)


texts = {path: open(path, encoding='utf-8').read() for path in IDS}

print("\nMANIFESTS")
for path, expected in IDS.items():
    found = application_id(texts[path])
    ok(found == expected, f"{path} must carry its own application id, {expected}"
       + ("" if found == expected else f", not {found}"))
    asked = re.findall(r'<iq:uses-permission\s+id="(\w+)"\s*/>', texts[path])
    ok(asked == PERMISSIONS and texts[path].count('uses-permission') == len(PERMISSIONS),
       f"{path} must ask for {', '.join(PERMISSIONS)} alone" + ("" if asked == PERMISSIONS else f", not {asked}"))
    entry = [a or b for a, b in ENTRY_RE.findall(APPLICATION_RE.search(texts[path]).group(0))]
    ok(entry == [ENTRIES[path]], f"{path} must enter at {ENTRIES[path]}" + ("" if entry == [ENTRIES[path]] else f", not {entry}"))

lite = shared(texts[LITE], LITE)
for other in (PREMIUM, DEV):
    copy = shared(texts[other], other)
    ok(lite == copy, f"{other} must match {LITE} in everything but {', '.join(PER_EDITION)}")
    if lite != copy:
        sys.stdout.writelines(difflib.unified_diff(
            lite.splitlines(keepends=True), copy.splitlines(keepends=True),
            fromfile=LITE, tofile=other))

print("\nJUNGLES")
JUNGLES = {'lite.jungle': LITE, 'premium.jungle': PREMIUM, 'dev.jungle': DEV}
for jungle, manifest in JUNGLES.items():
    named = re.findall(r'^\s*project\.manifest\s*=\s*(\S+)', open(jungle, encoding='utf-8').read(), re.M)
    ok(named == [manifest], f"{jungle} must name {manifest}, and no other manifest")
for jungle in sorted(set(glob.glob('*.jungle')) - set(JUNGLES)):
    ok('project.manifest' not in re.sub(r'#.*', '', open(jungle, encoding='utf-8').read()),
       f"{jungle} must name no manifest")

print(f"\n{'ALL CONSISTENT' if not fail else f'{len(fail)} PROBLEM(S)'}\n")
sys.exit(1 if fail else 0)
