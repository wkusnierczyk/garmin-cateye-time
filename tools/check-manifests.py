#!/usr/bin/env python3
"""Verify the two edition manifests agree on everything they are meant to share.

manifest.xml is Lite's and manifest-premium.xml is Premium's. Each jungle names one, because
monkeyc will not set project.manifest twice in one build, so the product list -- and the
permissions, languages, API level, entry point and launcher icon with it -- exists twice. This
is the check that the copies have not drifted. Adapted from Matrix Time's
(wkusnierczyk/garmin-matrix-time#135).

  - the application id must be the edition's own, pinned in IDS: it is what makes each a
    separate app in the store and on the watch. Two ids that merely differ could still be
    swapped, and an upload of Premium's bundle under Lite's id publishes the paid edition free
    (wkusnierczyk/garmin-heartrate-time#127);
  - the version may differ: the owner gives each edition a new one on its own terms;
  - nothing else may. The name is @Strings.AppName in both, and Premium's own comes from
    premium/resources-base/strings/strings.xml;
  - neither may ask for a permission: the face reads the clock and its own settings alone.

manifest.xml is the one to edit first; copy the change across. Pure Python, no SDK.
"""
import difflib
import glob
import re
import sys

from manifest_id import application_id

LITE = 'manifest.xml'
PREMIUM = 'manifest-premium.xml'

# Each edition's application id, for good: never edit one, and never swap them.
IDS = {
    LITE: '99bbd88b-bfb6-4ebf-b9af-438470cf600f',
    PREMIUM: '691315d0-a5c3-490d-ad1b-a3aea1a9020b',
}

# The attributes of <iq:application> that are allowed to differ, replaced by a
# placeholder before the two files are compared as text.
PER_EDITION = ('id', 'version')

APPLICATION_RE = re.compile(r'<iq:application\b[^>]*>')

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
    ok('uses-permission' not in texts[path], f"{path} must ask for no permission")

lite, premium = (shared(texts[path], path) for path in (LITE, PREMIUM))
ok(lite == premium, f"{PREMIUM} must match {LITE} in everything but {' and '.join(PER_EDITION)}")
if lite != premium:
    sys.stdout.writelines(difflib.unified_diff(
        lite.splitlines(keepends=True), premium.splitlines(keepends=True),
        fromfile=LITE, tofile=PREMIUM))

print("\nJUNGLES")
for jungle, manifest in (('lite.jungle', LITE), ('premium.jungle', PREMIUM)):
    named = re.findall(r'^\s*project\.manifest\s*=\s*(\S+)', open(jungle, encoding='utf-8').read(), re.M)
    ok(named == [manifest], f"{jungle} must name {manifest}, and no other manifest")
for jungle in sorted(set(glob.glob('*.jungle')) - {'lite.jungle', 'premium.jungle'}):
    ok('project.manifest' not in re.sub(r'#.*', '', open(jungle, encoding='utf-8').read()),
       f"{jungle} must name no manifest")

print(f"\n{'ALL CONSISTENT' if not fail else f'{len(fail)} PROBLEM(S)'}\n")
sys.exit(1 if fail else 0)
