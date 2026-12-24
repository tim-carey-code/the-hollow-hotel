"""Validates generated art against the plan: palette, transparency, frame sizes, the
Aseprite manifest, portraits and the look-alike guard. Exit 1 on failure."""
import hashlib
import json
import os
import struct
import sys
import zlib
sys.path.insert(0, os.path.dirname(__file__))
from pixel import PAL, rgb

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..'))
ART = os.path.join(ROOT, 'assets', 'art')
MANIFEST = os.path.join(ROOT, 'assets', 'art_manifest.json')
CONTENT = os.path.join(ROOT, 'data', 'content.json')
ALLOWED = {rgb(n)[:3] for n in PAL}


def read_png(path):
    d = open(path, 'rb').read()
    assert d[:8] == b'\x89PNG\r\n\x1a\n'
    pos, idat, w, h = 8, b'', 0, 0
    while pos < len(d):
        ln, = struct.unpack('>I', d[pos:pos + 4]); t = d[pos + 4:pos + 8]; body = d[pos + 8:pos + 8 + ln]
        if t == b'IHDR': w, h = struct.unpack('>II', body[:8])
        if t == b'IDAT': idat += body
        pos += 12 + ln
    raw = zlib.decompress(idat); stride = w * 4
    # Aseprite (and other encoders) use PNG scanline filters; undo them
    rows, prev = [], bytearray(stride)
    for y in range(h):
        ft = raw[y * (stride + 1)]
        cur = bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        for i in range(stride):
            a = cur[i - 4] if i >= 4 else 0
            b = prev[i]
            c = prev[i - 4] if i >= 4 else 0
            if ft == 1: cur[i] = (cur[i] + a) & 255
            elif ft == 2: cur[i] = (cur[i] + b) & 255
            elif ft == 3: cur[i] = (cur[i] + ((a + b) >> 1)) & 255
            elif ft == 4:
                p = a + b - c; pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                cur[i] = (cur[i] + pr) & 255
        rows.append(bytes(cur)); prev = cur
    return w, h, rows

bad = 0
for f in sorted(os.listdir(ART)):
    if not f.endswith('.png'): continue
    w, h, rows = read_png(os.path.join(ART, f))
    off = set(); semi = 0; clear = 0
    for row in rows:
        for x in range(w):
            r, g, b, a = row[x * 4:x * 4 + 4]
            if a == 0: clear += 1
            if a not in (0, 255): semi += 1
            elif a == 255 and (r, g, b) not in ALLOWED: off.add((r, g, b))
    if f.startswith('char_') and (w, h) != (128, 192):
        print('FAIL', f, 'sheet must be 128x192 (4x4 of 32x48), got', w, h); bad += 1
    if f.startswith('bg_') and (w, h) != (640, 360):
        print('FAIL', f, 'background must be 640x360'); bad += 1
    if f.startswith('bg_') and clear:
        print('FAIL', f, 'background must be fully opaque,', clear, 'transparent px'); bad += 1   # PHASE6_PLAN 3.8
    if f.startswith('portrait_') and (w, h) != (64, 64):
        print('FAIL', f, 'portrait must be 64x64, got', w, h); bad += 1
    if off or semi:
        print('FAIL', f, 'off-palette colours:', len(off), 'semi-transparent px:', semi); bad += 1

# ---- the Aseprite manifest (docs/PHASE6_PLAN.md section 2.2) ----
if os.path.exists(MANIFEST):
    m = json.load(open(MANIFEST))
    for k, v in sorted(m.items()):
        if v.get('source') != 'aseprite': continue
        src = os.path.join(ROOT, v.get('path', ''))
        out = os.path.join(ART, k)
        if not os.path.exists(src):
            print('FAIL manifest', k, 'missing source', v.get('path')); bad += 1
        elif not os.path.exists(out):
            print('FAIL manifest', k, 'export missing, run tools/export_art.py'); bad += 1
        elif hashlib.sha256(open(src, 'rb').read()).hexdigest() != v.get('hash'):
            print('FAIL manifest', k, 'source edited since the last export, run tools/export_art.py'); bad += 1
        elif hashlib.sha256(open(out, 'rb').read()).hexdigest() != v.get('export_hash'):
            print('FAIL manifest', k, 'PNG differs from its export (hand-edited?), run tools/export_art.py'); bad += 1

# ---- checked-in indexed atlas and downstream compositions ----
with open(os.path.join(ROOT, 'assets', 'interior_manifest.json')) as f:
    interior = json.load(f)
for entry in ('inputs', 'outputs'):
    for name, expected in interior[entry].items():
        path = os.path.join(ROOT, name)
        if not os.path.isfile(path) or hashlib.sha256(open(path, 'rb').read()).hexdigest() != expected:
            print('FAIL interior manifest:', name, 'missing or changed; re-export or regenerate the kit and refresh its hashes'); bad += 1

# ---- every named speaker has a portrait (section 2.6); the speaker -> portrait map is content.json "portraits" ----
if os.path.exists(CONTENT):
    c = json.load(open(CONTENT))
    speakers = dict(c.get('portraits', {}))
    for sec in ('staff', 'candidates', 'guests'):
        for aid, v in c.get(sec, {}).items():
            name = v.get('name') if isinstance(v, dict) else v
            if name and name not in speakers:
                print('FAIL portrait: speaker', repr(name), 'is not in content.json portraits'); bad += 1
    for name, pid in sorted(speakers.items()):
        if not os.path.exists(os.path.join(ART, 'portrait_' + pid + '.png')):
            print('FAIL portrait: speaker', repr(name), 'has no portrait_' + pid + '.png'); bad += 1

    # ---- every story/rumour guest has both an overworld sheet and a portrait ----
    guests_path = os.path.join(ROOT, 'data', 'guests.json')
    if os.path.exists(guests_path):
        for gid in sorted(json.load(open(guests_path)).get('guests', {})):
            for prefix in ('char_', 'portrait_'):
                if not os.path.exists(os.path.join(ART, prefix + gid + '.png')):
                    print('FAIL guest art:', gid, 'is missing', prefix + gid + '.png'); bad += 1

    # ---- spirit sheets need a 1 px transparent border in every cell (glow and shimmer sample neighbours) ----
    for tex in c.get('spirits', []):
        path = os.path.join(ART, tex + '.png')
        if not os.path.exists(path):
            print('FAIL spirit', tex, 'has no sheet'); bad += 1; continue
        w, h, rows = read_png(path)
        edge = sum(1 for y in range(h) for x in range(w)
                   if rows[y][x * 4 + 3] and (x % 32 in (0, 31) or y % 48 in (0, 47)))
        if edge:
            print('FAIL spirit', tex, '%d opaque pixels on cell edges; run tools/pad_margin.py' % edge); bad += 1

# ---- the look-alike guard (section 2.2): down-idle silhouettes must differ ----
# While Phase 6b is in flight, pairs of two still-generated draft sheets are skipped:
# every character in section 2.4 gets its own Aseprite silhouette this phase, and once
# no generated char_* sheet remains this guard covers every pair.
def drawn_sheets():
    if not os.path.exists(MANIFEST): return set()
    return {k for k, v in json.load(open(MANIFEST)).items()
            if v.get('source') == 'aseprite' and k.startswith('char_')}

DRAWN = drawn_sheets()
def silhouette(name):
    w, h, rows = read_png(os.path.join(ART, name))
    return [[rows[y][x * 4 + 3] != 0 for x in range(32)] for y in range(48)]

sheets = sorted(f for f in os.listdir(ART) if f.startswith('char_') and f.endswith('.png'))
masks = {}
for s in sheets:
    masks[s] = silhouette(s)
skipped_draft_pairs = 0
for i in range(len(sheets)):
    for j in range(i + 1, len(sheets)):
        if sheets[i] not in DRAWN and sheets[j] not in DRAWN:
            skipped_draft_pairs += 1
            continue
        a, b = masks[sheets[i]], masks[sheets[j]]
        inter = na = nb = 0
        for y in range(48):
            for x in range(32):
                na += a[y][x]; nb += b[y][x]
                inter += a[y][x] and b[y][x]
        union = na + nb - inter  # overlap = intersection over union of the two black shapes
        if union and inter > 0.9 * union:
            print('FAIL look-alike guard:', sheets[i], 'and', sheets[j],
                  'silhouettes overlap %.0f%%' % (100.0 * inter / union)); bad += 1
draft_left = [s for s in sheets if s not in DRAWN]
if draft_left:
    print('note: look-alike guard skips %d draft sheet pairs while %d generated sheets remain: %s'
          % (skipped_draft_pairs, len(draft_left), ', '.join(draft_left)))

print('art validation:', 'OK' if bad == 0 else '%d problems' % bad)
sys.exit(1 if bad else 0)
