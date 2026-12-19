#!/usr/bin/env python3
"""Verify that nothing of the development build is in a store build.

The development build (dev.jungle; playbook, reference/editions.md, "Three builds") has a
switch between Lite and Premium and the instruments the store builds leave out. None of it may
reach the Lite or the Premium binary. Four checks. Adapted from garmin-sauna-app's, itself from
Heartrate Time's, with its fix for strings inside arrays of literals.

  1. The jungles, which need no build: each jungle excludes exactly the annotations it must,
     on its base line and on any line of a product or a family, which replaces base's list
     there (an exclusion lost or swapped compiles the wrong edition, and everything still builds:
     lite.jungle excluding lite instead of premium built Lite as Premium, garmin-sauna-app);
     lite.jungle, premium.jungle and monkey.jungle, which every build shares, name nothing
     under dev/; dev.jungle has dev/source on its sourcePath.

  2. The sources, which need no build either, since a class without a string of its own
     (DevPerf) leaves no string a search of the binaries could find. The directories are the
     jungles': what a store build compiles is every sourcePath and resourcePath of monkey.jungle,
     lite.jungle and premium.jungle, base's and every product's or family's, with monkeyc's own
     resources*/; the development build's own is what dev.jungle adds to them. Every top-level
     name declared in the development build's own starts Dev; no file a store build compiles is
     named Dev*, declares a Dev* name or names one the development build declares, comments and
     string literals aside; (:dev) declarations outside dev/ are only where DEV_ANNOTATED
     says (Edition.isPremium's switch and its test), which the store jungles exclude; and no such
     file declares or names DEV_IDS, the development build's property, setting and string ids,
     a fixed list (string literals too, but in DEV_ANNOTATED's files), which holds every id
     declared under dev/ but the shared ones it overrides.

  3. The binaries: every store .prg given (or found: CateyeTime.prg and CateyeTimePremium.prg
     in --build-dir, and the .prg inside each .iq in --export-dir, the Makefile's BUILD_DIR and
     EXPORT_DIR) is searched for the development build's strings.
     They are read from every file under dev/, so a string added there is looked for here: in
     each .mc file under dev/source but the tests, every string constant and every other string
     of six characters or more (the labels, the log lines, the storage keys), and in each .xml
     file under dev/, every string and property id. A .prg holds a string as 0x01, its length
     in two bytes, the text and a zero byte, or inside an array of literals without the 0x01
     and with the zero byte counted, and those whole records are what is searched for, so that
     a short storage key cannot match by chance, nor a label match inside a longer name.

     CateyeTimeDev.prg, when it is there, is the control: it must hold every one of the
     strings, or this check could not have found them in a store build either.

     A bundle may hold no source file (.mc, .mcgen, .jungle, .mir) and nothing whose path lies
     under the development build's directories. And every other member of a bundle (its manifest, each product's settings JSON and debug
     map), and the same files beside a .prg (<name>-settings.json, <name>.prg.debug.xml), are
     read as text for the strings, quoted or between tags, and for the ids of the development
     build's properties and strings, which a settings JSON names (devPremium, DevPremiumTitle);
     a debug map besides for a file under dev/ and a class or module declared there. The
     development build's own settings JSON and debug map are the control for those.

  4. The bundles' names against their ids, since the name is what the owner picks the file to
     upload by, and an upload publishes at once: CateyeTime-<version>.iq must carry
     manifest.xml's id and CateyeTimePremium-<version>.iq manifest-premium.xml's; any other
     name, and any other id (the development build's among them), fails. make export cannot
     produce a mismatch; a copy, a rename or a stale file can. The ids are read by
     tools/manifest_id.py and compared as the bundle writes them.

With --require, a missing Lite, Premium or development .prg fails the check (make check-store,
which builds the three first). Without it, what is there is checked and what is missing is
named (make check, which needs no SDK, and so checks the jungles alone on a bare clone).

Pure Python, no SDK. Reading an .iq needs libarchive's tar: macOS's tar, or bsdtar on Linux.
"""
import glob
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile

from manifest_id import application_id, normal

STORE = {'lite.jungle': 'CateyeTime.prg', 'premium.jungle': 'CateyeTimePremium.prg'}
DEV_PRG = 'CateyeTimeDev.prg'
# Where the builds and the bundles are: the Makefile's BUILD_DIR and EXPORT_DIR, which it passes.
BUILD_DIR = '.'
EXPORT_DIR = 'export'
# A string that is not a named constant is looked for from this length on: shorter ones
# (" h", "/h") are fragments a store build may well hold for reasons of its own.
MIN_LENGTH = 6
# The fewest strings the sources must yield, or the parsing is taken to be broken. Raise it as
# the development build grows.
MIN_MARKERS = 20

# Strings of the development build that a store build may hold too, each with its reason.
ALLOWED = {
    'Edition': 'the name of the module source/Edition.mc, which every build has; DevMenu\'s row is named after it',
}

fail = []


def check(ok, message):
    print(('  OK    ' if ok else '  FAIL  ') + message)
    if not ok:
        fail.append(message)


def setting(text, key):
    """The right-hand sides of every assignment to `key` in a jungle, comments dropped."""
    lines = [line.split('#', 1)[0] for line in text.splitlines()]
    return [line.split('=', 1)[1].strip() for line in lines if re.match(r'\s*' + re.escape(key) + r'\s*=', line)]


def exclusions(text):
    """[(qualifier, the annotations named)] for every <qualifier>.excludeAnnotations line of a
    jungle, base and per product or family alike, comments and $(...) references dropped."""
    out = []
    for line in text.splitlines():
        line = line.split('#', 1)[0]
        found = re.match(r'\s*([\w.-]+)\.excludeAnnotations\s*=(.*)', line)
        if found:
            named = {a.strip() for a in found.group(2).split(';')}
            out.append((found.group(1), {a for a in named if a and not a.startswith('$(')}))
    return out


# What each build leaves out, exactly, on every line of its jungle. graphics.jungle is the
# capture build of make graphics (#17), layered before Lite's: it excludes the face's live clock,
# for capture/'s frozen one, and is never shipped.
EXCLUSIONS = {'lite.jungle': {'premium', 'dev'}, 'premium.jungle': {'lite', 'dev'},
              'dev.jungle': {'lite', 'premium', 'store'}, 'monkey.jungle': set(),
              'graphics.jungle': {'live'}}
# The folders of the builds that are never released, which no store build may name.
PRIVATE = ('dev',)


def check_jungles():
    print('The jungles:')
    found = sorted(glob.glob('*.jungle'))
    check(found == sorted(EXCLUSIONS), f'the jungles must be {", ".join(sorted(EXCLUSIONS))}'
          + ('' if found == sorted(EXCLUSIONS) else f', not {", ".join(found)}: add the new one here'))
    for name, want in EXCLUSIONS.items():
        if not os.path.isfile(name):
            continue
        lines = exclusions(open(name).read())
        if want:
            check('base' in [q for q, _ in lines], f'{name} must set base.excludeAnnotations')
        # Every line, a product's or a family's too: one of those replaces base's list for its
        # products, so fr965.excludeAnnotations = lite;dev in lite.jungle would build Premium's
        # declarations into Lite on the fr965 alone, and the base line would still be right.
        for qualifier, got in lines:
            check(got == want, f'{name}: {qualifier}.excludeAnnotations must exclude exactly {sorted(want)}'
                  + ('' if got == want else f', not {sorted(got)}'))
    for name in ('monkey.jungle', 'graphics.jungle', *STORE):
        code = '\n'.join(line.split('#', 1)[0] for line in open(name).read().splitlines())
        values = [p for line in code.splitlines() if re.match(r'\s*[\w.-]+\.(source|resource)Path\s*=', line)
                  for p in line.split('=', 1)[1].split(';')]
        named = sorted({p.strip().split('/')[0] for p in values} & set(PRIVATE))
        check(not named and 'dev.jungle' not in code and 'manifest-dev' not in code,
              f'{name} must name nothing under {", ".join(PRIVATE)}/' + (f': {named}' if named else ''))
    dev = open('dev.jungle').read()
    check(any('dev/source' in value.split(';') for value in setting(dev, 'base.sourcePath')),
          'dev.jungle must have dev/source on its sourcePath')


# The jungles the store builds read, whose source and resource paths are what they compile.
STORE_JUNGLES = ('monkey.jungle', 'lite.jungle', 'premium.jungle')
# Files outside dev/ that may carry (:dev) declarations, which lite.jungle and premium.jungle
# exclude: Edition.isPremium's switch and its test. Each must still have one.
DEV_ANNOTATED = {'source/Edition.mc', 'source/tests/EditionTest.mc'}
# The prefix every top-level name under dev/ has, and no name outside it.
PREFIX = 'Dev'
# The ids of the development build's properties, settings and strings, written down here rather
# than only read from dev/, so that one moved into a shared resource is still looked for, and
# found. Every id declared under dev/ must be here, or override one declared outside it (AppName).
DEV_IDS = ('devPremium', 'DevPremiumTitle')


def code_of(path):
    """A Monkey C file's code, its comments and string literals blanked."""
    text = open(path, encoding='utf-8').read()
    text = re.sub(r'"(?:[^"\\\n]|\\.)*"', '""', text)
    text = re.sub(r"'(?:[^'\\\n]|\\.)'", "''", text)
    text = re.sub(r'/\*.*?\*/', ' ', text, flags=re.S)
    return re.sub(r'//[^\n]*', '', text)


DECLARATION_RE = re.compile(
    r'\b(class|module|function|const|var|enum)\s+(\w+)|[{}]')


def top_level(code):
    """The names a file declares at its top level, outside every class and module: its classes,
    modules, functions, constants and variables, which are global names."""
    names, depth = [], 0
    for found in DECLARATION_RE.finditer(code):
        token = found.group(0)
        if token == '{':
            depth += 1
        elif token == '}':
            depth -= 1
        elif depth == 0 and found.group(1) != 'enum':
            names.append(found.group(2))
    return names


def jungle_paths(names):
    """Every directory the jungles `names` put on a sourcePath or a resourcePath, base's and every
    product's or family's, $(...) references dropped; with no base.sourcePath, the project's root,
    which monkeyc then compiles whole."""
    paths, based = set(), False
    for name in names:
        for line in open(name, encoding='utf-8').read().splitlines():
            found = re.match(r'\s*([\w.-]+)\.(sourcePath|resourcePath)\s*=(.*)', line.split('#', 1)[0])
            if found:
                based |= found.group(1) == 'base' and found.group(2) == 'sourcePath'
                paths |= {os.path.normpath(p.strip()) for p in found.group(3).split(';')
                          if p.strip() and not p.strip().startswith('$(')}
    return paths if based else paths | {'.'}


def store_dirs():
    """What a store build compiles, read from the store jungles; and monkeyc's own resource
    directories, resources/ and every resources-<qualifier>/, which it reads with no jungle line."""
    return sorted(jungle_paths(STORE_JUNGLES) | {'resources'} | set(glob.glob('resources-*')))


def dev_dirs():
    """The directories dev.jungle adds that no store jungle has: the development build's alone.
    Not its build stamp, dev/resources-stamp (issue #51), which make writes before a development
    build: its version and commit are every edition's, and a store build carries its own."""
    shared = set(store_dirs())
    return sorted(p for p in jungle_paths(('dev.jungle',)) - shared
                  if not any(p == s or p.startswith(s.rstrip('/') + '/') for s in shared if s != '.')
                  and not p.endswith('/resources-stamp'))


def files_under(dirs, extensions=('.mc', '.xml', '.json')):
    out = set()
    for top in dirs:
        out |= {os.path.normpath(p) for p in glob.glob(os.path.join(glob.escape(top), '**', '*'), recursive=True)
                if os.path.isfile(p) and p.endswith(extensions) and not p.startswith(('.dev/', '.git/'))}
    return sorted(out)


def store_files():
    return files_under(store_dirs())


def check_sources():
    """What a store build compiles, read as source: no binary search can show that a class of the
    development build without a string of its own (DevPerf) is absent, so its name is looked for
    instead. Every top-level name declared under dev/ starts with PREFIX; no file a store build
    compiles is named PREFIX*, declares a PREFIX* name, or names one declared under dev/; and
    (:dev) declarations outside dev/ are in DEV_ANNOTATED alone."""
    print('The sources:')
    dev_paths = dev_dirs()
    check('dev/source' in dev_paths and 'dev/resources-base' in dev_paths,
          f'dev.jungle must add dev/source and dev/resources-base, which no store jungle has (its own: {dev_paths})')
    dev_names, misnamed = set(), []
    for path in files_under(dev_paths, ('.mc',)):
        for name in top_level(code_of(path)):
            dev_names.add(name)
            if not name.startswith(PREFIX):
                misnamed.append(f'{path}: {name}')
    check(not misnamed, f'every top-level name under dev/ must start {PREFIX}' + (f', not {misnamed}' if misnamed else ''))
    check(len(dev_names) >= 5, f'dev/ must declare the development build\'s classes and modules ({len(dev_names)} found)')
    files = store_files()
    check(len([p for p in files if p.endswith('.mc')]) >= 5, 'the store builds\' sources must be found')
    named_dev, declares, names, annotated = [], [], [], set()
    for path in files:
        if os.path.basename(path).startswith(PREFIX):
            named_dev.append(path)
        if path.endswith('.mc'):
            code = code_of(path)
            declares += [f'{path}: {n}' for n in top_level(code) if n.startswith(PREFIX)]
            if re.search(r'\(:[^)]*\bdev\b[^)]*\)', code):
                annotated.add(path)
        else:
            code = re.sub(r'<!--.*?-->', '', open(path, encoding='utf-8').read(), flags=re.S)
        names += [f'{path}: {n}' for n in sorted(dev_names) if re.search(r'\b' + re.escape(n) + r'\b', code)]
    print(f'  --    {len(dev_names)} names of the development build ({", ".join(sorted(dev_names))}), '
          f'looked for in the {len(files)} files of {", ".join(store_dirs())}')
    check(not named_dev, f'no file a store build compiles may be named {PREFIX}*' + (f': {named_dev}' if named_dev else ''))
    check(not declares, f'no file a store build compiles may declare a {PREFIX}* name' + (f': {declares}' if declares else ''))
    check(not names, 'no file a store build compiles may name what dev/ declares' + (f': {names}' if names else ''))
    stray = sorted(annotated - DEV_ANNOTATED)
    check(not stray, 'only ' + ', '.join(sorted(DEV_ANNOTATED)) + ' may hold (:dev) declarations outside dev/'
          + (f', not {stray}' if stray else ''))
    declared, ids_named = set(), []
    for path in files_under(dev_paths, ('.xml',)):
        text = re.sub(r'<!--.*?-->', '', open(path, encoding='utf-8').read(), flags=re.S)
        declared.update(re.findall(r'<(?:property|string)\s+id="([^"]+)"', text))
        declared.update(re.findall(r'propertyKey="@Properties\.([^"]+)"', text))
    shared = shared_ids()
    unlisted = sorted(declared - set(DEV_IDS) - shared)
    check(not unlisted, 'every id declared under dev/ must be in DEV_IDS or override a shared one'
          + (f': add {unlisted}' if unlisted else ''))
    for path in files:
        raw = open(path, encoding='utf-8').read()
        if path.endswith('.mc'):
            text = code_of(path) if path in DEV_ANNOTATED else re.sub(r'//[^\n]*', '', raw)
        else:
            text = re.sub(r'<!--.*?-->', '', raw, flags=re.S)
        ids_named += [f'{path}: {i}' for i in DEV_IDS if re.search(r'\b' + re.escape(i) + r'\b', text)]
    check(not ids_named, f'no file a store build compiles may declare or name the development build\'s ids '
          f'{list(DEV_IDS)}' + (f': {ids_named}' if ids_named else ''))
    gone = sorted(DEV_ANNOTATED - annotated)
    check(not gone, 'DEV_ANNOTATED must name only files with (:dev) declarations' + (f': stale {gone}' if gone else ''))


def markers():
    found = set()
    sources = [p for p in files_under(dev_dirs(), ('.mc',)) if '/tests/' not in p]
    for path in sources:
        code = '\n'.join(re.sub(r'//.*', '', line) for line in open(path, encoding='utf-8').read().splitlines())
        found.update(re.findall(r'^\s*(?:static\s+)?const\s+\w+\s*=\s*"([^"\\]+)"\s*;', code, re.M))
        found.update(s for s in re.findall(r'"([^"\\]*)"', code) if len(s) >= MIN_LENGTH)
    resources = files_under(dev_dirs(), ('.xml',))
    for path in resources:
        text = re.sub(r'<!--.*?-->', '', open(path, encoding='utf-8').read(), flags=re.S)
        found.update(re.findall(r'<string\s+id="[^"]*"\s*>([^<]+)</string>', text))
        found.update(re.findall(r'<property\s+id="([^"]+)"', text))
    check(len(sources) >= 1 and len(resources) >= 2, 'dev/ must hold the development build\'s code and resources')
    return sorted(found - set(ALLOWED))


def id_markers():
    """The ids the development build's resources declare and a store build's settings JSON or
    manifest would name: its properties, and its strings but those it overrides (AppName)."""
    ids = set()
    for path in files_under(dev_dirs(), ('.xml',)):
        text = re.sub(r'<!--.*?-->', '', open(path, encoding='utf-8').read(), flags=re.S)
        ids.update(re.findall(r'<property\s+id="([^"]+)"', text))
        ids.update(re.findall(r'<string\s+id="([^"]+)"', text))
    return sorted((ids - shared_ids()) | set(DEV_IDS))


def shared_ids():
    """Every id the store builds' resources declare."""
    shared = set()
    for path in store_files():
        if path.endswith('.xml'):
            shared.update(re.findall(r'\bid="([^"]+)"', open(path, encoding='utf-8').read()))
    return shared


def in_text(text, strings, names):
    """What of the development build a text member or file holds: a string or an id quoted or
    between tags, a file under dev/ or a name declared there in a debug map."""
    hits = [s for s in strings if f'"{s}"' in text or f'>{s}<' in text]
    hits += sorted({f'file {m}' for m in re.findall(r'[\\/]dev[\\/](?:source|resources[^\\/"]*)[\\/][^"<>]*', text)})
    hits += [f'globals/{n}' for n in names if re.search(r'globals/' + re.escape(n) + r'(?![\w])', text)]
    return hits


def dev_names():
    return sorted({n for p in files_under(dev_dirs(), ('.mc',)) for n in top_level(code_of(p))})


def built(prg):
    """Where the build of `prg` is."""
    return os.path.normpath(os.path.join(BUILD_DIR, prg))


def beside(prg):
    """The files monkeyc writes beside a .prg: its settings JSON and its debug map."""
    stem = prg[:-len('.prg')]
    return [p for p in (stem + '-settings.json', prg + '.debug.xml') if os.path.isfile(p)]


def records(text):
    """The ways a .prg holds a string: in the string table, and inside an array of literals, where
    the length counts the zero byte (read from SDK 9.3.0's output, garmin-sauna-app)."""
    data = text.encode('utf-8')
    return (b'\x01' + struct.pack('>H', len(data)) + data + b'\x00',
            struct.pack('>H', len(data) + 1) + data + b'\x00')


def present(binary, strings):
    return [s for s in strings if any(r in binary for r in records(s))]


# The store bundles' names, as make export writes them, and the manifest whose id each must carry.
STORE_BUNDLES = {'CateyeTime': 'manifest.xml', 'CateyeTimePremium': 'manifest-premium.xml'}
STORE_NAME_RE = re.compile(r'^(' + '|'.join(STORE_BUNDLES) + r')-\d+\.\d+\.\d+\.iq$')


def store_ids():
    """{app: its tracked manifest's id} for the store editions."""
    out = {}
    for app, manifest in STORE_BUNDLES.items():
        with open(manifest, encoding='utf-8') as handle:
            out[app] = application_id(handle.read())
    return out


def name_problem(path, bundle_id, ids):
    """Why the bundle `path`, whose manifest carries `bundle_id`, is misnamed, or None."""
    name = os.path.basename(path)
    if not bundle_id:
        return f'{path} must carry an application id'
    store = STORE_NAME_RE.match(name)
    if not store:
        return f'{path} must be named as make export names a bundle: ' + ', '.join(f'{app}-<version>.iq' for app in STORE_BUNDLES)
    app = store.group(1)
    if normal(bundle_id) != normal(ids.get(app)):
        return f'{path} is named as {app} but carries id {bundle_id}, not {STORE_BUNDLES[app]}\'s {ids.get(app)}'
    return None


# Files a bundle never needs, which would carry source into the store.
SOURCE_SUFFIXES = ('.mc', '.mcgen', '.jungle', '.mir')


def bundle_members(path):
    """(application id, [(label, bytes) for each .prg], [(label, text) for every other member but
    the signature and the key], [every member's path]) of the bundle `path`, or None when the
    bundle cannot be read.

    An .iq is a 7-zip archive, not a zip, and Python has no reader for one. libarchive's tar
    does: macOS's tar is it, and on Linux it is bsdtar (apt-get install libarchive-tools), where
    GNU tar cannot."""
    tar = shutil.which('bsdtar') or shutil.which('tar')
    if not tar:
        return None
    with tempfile.TemporaryDirectory() as directory:
        done = subprocess.run([tar, '-xf', path, '-C', directory], capture_output=True, check=False)
        if done.returncode != 0:
            return None
        manifest = os.path.join(directory, 'manifest.xml')
        if not os.path.isfile(manifest):
            return None
        with open(manifest, encoding='utf-8') as handle:
            found = application_id(handle.read())
        out, texts, members = [], [], []
        for folder, _, names in sorted(os.walk(directory)):
            for name in sorted(names):
                member = os.path.relpath(os.path.join(folder, name), directory)
                members.append(member)
                with open(os.path.join(folder, name), 'rb') as handle:
                    data = handle.read()
                if name.endswith('.prg'):
                    out.append((f'{path}:{member}', data))
                elif name not in ('manifest.sig2', 'dev_key.pub'):
                    texts.append((f'{path}:{member}', data.decode('utf-8', 'replace')))
        return found, out, texts, members


def store_binaries(arguments):
    """([(label, bytes)] for each store binary to search, [(label, text)] for each text member
    of a bundle and each file beside a store .prg)."""
    out, texts = [], []
    ids = store_ids()
    paths = arguments or ([p for p in (built(prg) for prg in STORE.values()) if os.path.isfile(p)]
                          + sorted(glob.glob(os.path.join(glob.escape(EXPORT_DIR), '*.iq'))))
    for path in paths:
        if path.endswith('.iq'):
            read = bundle_members(path)
            inside = read[1] if read else None
            check(bool(inside), f'{path} must be readable and hold its .prg files (an .iq is a 7-zip '
                  'archive: this needs libarchive\'s tar, which is macOS\'s tar, and bsdtar on Linux)')
            if read:
                problem = name_problem(path, read[0], ids)
                check(not problem, problem or f'{path} is named for the app whose id it carries, {read[0]}')
            out += inside or []
            texts += read[2] if read else []
            if read:
                dev = dev_dirs()
                odd = [m for m in read[3] if m.endswith(SOURCE_SUFFIXES)
                       or any(m == d or m.startswith(d + '/') or ('/' + d + '/') in m for d in dev + ['dev'])]
                check(not odd, f'{path} must hold no source file (' + ', '.join(SOURCE_SUFFIXES)
                      + ') and nothing under the development build\'s directories' + (f': {odd}' if odd else ''))
        else:
            with open(path, 'rb') as handle:
                out.append((path, handle.read()))
            for side in beside(path):
                with open(side, encoding='utf-8', errors='replace') as handle:
                    texts.append((side, handle.read()))
    return out, texts


def check_binaries(arguments, require):
    strings = markers()
    print(f'The binaries, for {len(strings)} strings of the development build:')
    check(len(strings) >= MIN_MARKERS, f'the sources must yield the development build\'s strings (labels, log lines, '
          f'storage keys; {MIN_MARKERS} at least)')

    if os.path.isfile(built(DEV_PRG)):
        with open(built(DEV_PRG), 'rb') as handle:
            held = present(handle.read(), strings)
        missing = sorted(set(strings) - set(held))
        check(not missing, f'{built(DEV_PRG)}, the control, must hold every one of them'
              + (f' (not found: {", ".join(missing)})' if missing else ''))
    else:
        check(not require, f'{built(DEV_PRG)} must be there as the control (make build EDITION=dev)')

    ids, names = id_markers(), dev_names()
    check(len(ids) >= 2, f'dev/ must declare the development build\'s property and string ids ({ids})')
    dev_texts = ''
    dev_prg = built(DEV_PRG)
    for side in beside(dev_prg) if os.path.isfile(dev_prg) else []:
        with open(side, encoding='utf-8', errors='replace') as handle:
            dev_texts += handle.read()
    if dev_texts:
        held = in_text(dev_texts, ids, names)
        missing = [i for i in ids if i not in held]
        check(not missing and any(h.startswith('file ') for h in held) and any(h.startswith('globals/') for h in held),
              f'the files beside {dev_prg}, the control, must name its ids {ids}, files under dev/ and its classes'
              + (f' (not found: {missing})' if missing else ''))
    else:
        check(not require, f'the files beside {dev_prg} must be there as the control (make build EDITION=dev)')

    binaries, texts = store_binaries(arguments)
    if not arguments:
        for name, prg in STORE.items():
            if not os.path.isfile(built(prg)):
                check(not require, f'{built(prg)} must be there to be checked (make build EDITION={name.split(".")[0]})')
    for label, binary in binaries:
        held = present(binary, strings)
        check(not held, f'{label} must hold none of them' + (f' (found: {", ".join(held)})' if held else ''))
    stained = []
    for label, text in texts:
        held = in_text(text, strings + ids, names)
        if held:
            stained.append(f'{label}: {", ".join(held[:5])}')
    check(not stained, f'the {len(texts)} other files of the store builds and their bundles (manifests, settings, '
          'debug maps) must name nothing of the development build' + (f': {stained}' if stained else ''))
    if not binaries:
        print('  --    no store binary here: only the jungles were checked.')


def main():
    global BUILD_DIR, EXPORT_DIR
    arguments, require = [], False
    rest = sys.argv[1:]
    while rest:
        argument = rest.pop(0)
        if argument == '--require':
            require = True
        elif argument in ('--build-dir', '--export-dir') and rest:
            if argument == '--build-dir':
                BUILD_DIR = rest.pop(0)
            else:
                EXPORT_DIR = rest.pop(0)
        elif argument.startswith('--'):
            print(f'usage: {sys.argv[0]} [--require] [--build-dir DIR] [--export-dir DIR] [store .prg or .iq ...]')
            return 2
        else:
            arguments.append(argument)
    check_jungles()
    check_sources()
    check_binaries(arguments, require)
    if fail:
        print(f'\n{len(fail)} check(s) failed: something of the development build is, or could be, in a store build.')
        return 1
    print('\nNothing of the development build is in a store build.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
