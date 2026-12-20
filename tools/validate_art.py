"""Validates generated art against the plan: palette, transparency, frame sizes. Exit 1 on failure."""
import os, struct, sys, zlib
sys.path.insert(0, os.path.dirname(__file__))
from pixel import PAL, rgb

ART = os.path.join(os.path.dirname(__file__), '..', 'assets', 'art')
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
    return w, h, [raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)] for y in range(h)]

bad = 0
for f in sorted(os.listdir(ART)):
    if not f.endswith('.png'): continue
    w, h, rows = read_png(os.path.join(ART, f))
    off = set(); semi = 0
    for row in rows:
        for x in range(w):
            r, g, b, a = row[x * 4:x * 4 + 4]
            if a not in (0, 255): semi += 1
            elif a == 255 and (r, g, b) not in ALLOWED: off.add((r, g, b))
    if f.startswith('char_') and (w, h) != (128, 192):
        print('FAIL', f, 'sheet must be 128x192 (4x4 of 32x48), got', w, h); bad += 1
    if f.startswith('bg_') and (w, h) != (640, 360):
        print('FAIL', f, 'background must be 640x360'); bad += 1
    if off or semi:
        print('FAIL', f, 'off-palette colours:', len(off), 'semi-transparent px:', semi); bad += 1
print('art validation:', 'OK' if bad == 0 else '%d problems' % bad)
sys.exit(1 if bad else 0)
