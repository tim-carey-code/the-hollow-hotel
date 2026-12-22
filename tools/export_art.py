"""Exports Aseprite sources in art_src/ into assets/art, recorded in assets/art_manifest.json.

Usage:
  python3 tools/export_art.py          # export every source older than its output too
  python3 tools/export_art.py --check  # report sources newer than their export, exit 1 if any

Layout (docs/PHASE6_PLAN.md section 2.2):
  art_src/hollow.gpl               the project palette, generated from tools/pixel.py PAL
  art_src/characters/<id>.aseprite  indexed 32x48, 16 frames in tag order down,left,right,up
  art_src/portraits/<id>.aseprite   64x64 busts
  art_src/ui/<id>.aseprite          single-frame UI textures (9-slice frames, plates)
  art_src/scenes/bg_<id>.aseprite   640x360 exterior backgrounds (section 3.8), all layers flattened. A scene with a
                                   "tide" layer also exports bg_<id>_low.png without it (low water)
  art_src/icons/<id>.aseprite       16x16 icons
  art_src/props/<id>.aseprite       props; one frame exports as <id>.png, N frames as <id>_0 .. <id>_(N-1)
Outputs:
  assets/art/char_<id>.png         128x192 rows sheet (4 columns x 4 rows of 32x48)
  assets/art/portrait_<id>.png     64x64
  assets/art/ui_<id>.png           UI texture
  assets/art/bg_<id>.png           640x360 opaque background
  assets/art_manifest.json         per asset: source kind, source path, hash (of the .aseprite source) and export_hash (of the PNG)
"""
import hashlib
import json
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import PAL

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..'))
SRC = os.path.join(ROOT, 'art_src')
OUT = os.path.join(ROOT, 'assets', 'art')
MANIFEST = os.path.join(ROOT, 'assets', 'art_manifest.json')
ASEPRITE = os.environ.get('ASEPRITE_CLI', os.path.join(ROOT, 'third_party', 'aseprite-install', 'bin', 'aseprite'))
GPL = os.path.join(SRC, 'hollow.gpl')


def palette_gpl() -> str:
    """The .gpl text for the project palette, in pixel.py declaration order."""
    lines = ['GIMP Palette', 'Name: Hollow Hotel', 'Columns: 8', '# Generated from tools/pixel.py PAL.']
    names = [n for n in PAL]
    for i in range(0, len(names), 8):
        for n in names[i:i + 8]:
            h = PAL[n].lstrip('#')
            r, g, b = int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)
            lines.append('%3d %3d %3d\t%s' % (r, g, b, n))
    return '\n'.join(lines) + '\n'


def write_palette() -> None:
    os.makedirs(SRC, exist_ok=True)
    text = palette_gpl()
    if os.path.exists(GPL) and open(GPL).read() == text:
        return
    open(GPL, 'w').write(text)
    print('wrote', os.path.relpath(GPL, ROOT))


def sha256(path: str) -> str:
    return hashlib.sha256(open(path, 'rb').read()).hexdigest()


def run_aseprite(args: list) -> None:
    r = subprocess.run([ASEPRITE] + args, capture_output=True, text=True)
    if r.returncode != 0:
        print('FAIL aseprite', ' '.join(args))
        print(r.stdout, r.stderr)
        sys.exit(1)


def export_character(path: str, name: str) -> str:
    out = os.path.join(OUT, name + '.png')
    run_aseprite(['-b', path, '--color-mode', 'rgb', '--sheet', out, '--sheet-type', 'rows', '--sheet-width', '128'])
    return out


def export_portrait(path: str, name: str) -> str:
    out = os.path.join(OUT, name + '.png')
    run_aseprite(['-b', path, '--color-mode', 'rgb', '--save-as', out])
    return out


def export_scene(path: str, name: str) -> str:
    out = export_portrait(path, name)
    if has_tide(path):
        run_aseprite(['-b', '--ignore-layer', 'tide', path, '--color-mode', 'rgb', '--save-as', os.path.join(OUT, name + '_low.png')])
    return out


def has_tide(path: str) -> bool:
    r = subprocess.run([ASEPRITE, '-b', '--list-layers', path], capture_output=True, text=True)
    return 'tide' in r.stdout.split()


def frame_count(path: str) -> int:
    r = subprocess.run([ASEPRITE, '-b', path, '--list-tags', '--data', '/dev/stdout', '--format', 'json-array'],
                       capture_output=True, text=True)
    import re
    return max(1, len(re.findall(r'"filename"', r.stdout)))


def prop_outputs(path: str, aid: str) -> list:
    n = frame_count(path)
    return [aid] if n == 1 else ['%s_%d' % (aid, i) for i in range(n)]


def export_prop(path: str, aid: str) -> list:
    names = prop_outputs(path, aid)
    for i, name in enumerate(names):
        run_aseprite(['-b', '--frame-range', '%d,%d' % (i, i), path, '--color-mode', 'rgb',
                      '--save-as', os.path.join(OUT, name + '.png')])
    return names


def load_manifest() -> dict:
    if os.path.exists(MANIFEST):
        return json.load(open(MANIFEST))
    return {}


def save_manifest(m: dict) -> None:
    with open(MANIFEST, 'w') as f:
        json.dump(m, f, indent=1, sort_keys=True)
        f.write('\n')


def main() -> None:
    check_only = '--check' in sys.argv
    write_palette()
    os.makedirs(OUT, exist_ok=True)
    m = load_manifest()
    stale = []
    for sub, kind, namefmt, fn in (
        ('characters', 'character', 'char_%s', export_character),
        ('portraits', 'portrait', 'portrait_%s', export_portrait),
        ('ui', 'ui', 'ui_%s', export_portrait),
        ('scenes', 'scene', '%s', export_scene),
        ('icons', 'icon', '%s', export_portrait),
    ):
        d = os.path.join(SRC, sub)
        if not os.path.isdir(d):
            continue
        for f in sorted(os.listdir(d)):
            if not f.endswith('.aseprite'):
                continue
            aid = f[:-len('.aseprite')]
            src = os.path.join(d, f)
            name = namefmt % aid
            names = [name, name + '_low'] if kind == 'scene' and has_tide(src) else [name]
            if not check_only:
                fn(src, name)
            for name in names:
                out = os.path.join(OUT, name + '.png')
                if check_only:
                    if not os.path.exists(out) or os.path.getmtime(src) > os.path.getmtime(out):
                        stale.append(name)
                    continue
                m[name + '.png'] = {'source': 'aseprite', 'kind': kind,
                                    'path': os.path.relpath(src, ROOT),
                                    'hash': sha256(src), 'export_hash': sha256(out)}
                print('exported', name)
    d = os.path.join(SRC, 'props')
    for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        if not f.endswith('.aseprite'):
            continue
        src = os.path.join(d, f)
        aid = f[:-len('.aseprite')]
        if check_only:
            for name in prop_outputs(src, aid):
                out = os.path.join(OUT, name + '.png')
                if not os.path.exists(out) or os.path.getmtime(src) > os.path.getmtime(out):
                    stale.append(name)
            continue
        for name in export_prop(src, aid):
            out = os.path.join(OUT, name + '.png')
            m[name + '.png'] = {'source': 'aseprite', 'kind': 'prop', 'path': os.path.relpath(src, ROOT),
                                'hash': sha256(src), 'export_hash': sha256(out)}
            print('exported', name)
    if check_only:
        if stale:
            print('stale exports (run tools/export_art.py):', ', '.join(stale))
            sys.exit(1)
        print('exports up to date')
        return
    # Drop manifest entries whose source is gone.
    for k in [k for k, v in m.items() if v.get('source') == 'aseprite']:
        src = os.path.join(ROOT, m[k]['path'])
        if not os.path.exists(src):
            del m[k]
            if os.path.exists(os.path.join(OUT, k)):
                os.remove(os.path.join(OUT, k))
            print('removed stale entry', k)
    save_manifest(m)


if __name__ == '__main__':
    main()
