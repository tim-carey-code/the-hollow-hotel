"""Bootstraps Aseprite UI textures (art_src/ui/<id>.aseprite): the 9-slice dialogue frame and name plate.
Indexed to the project palette (index 0 = transparent). Runs once per texture; --force redraws.

Usage: python3 tools/draw_ui.py [id ...] [--force]   then   python3 tools/export_art.py
"""
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(__file__))
import draw_portraits as dp

ROOT = dp.ROOT
OUTDIR = os.path.join(ROOT, 'art_src', 'ui')


def ring(c, r, col_tl, col_br=None, layer='body'):
    """One pixel-wide rectangular ring r px in from the edge; top/left colour and bottom/right colour."""
    col_br = col_br or col_tl
    x0, y0, x1, y1 = r, r, c.w - 1 - r, c.h - 1 - r
    for x in range(x0, x1 + 1):
        c.dot(x, y0, col_tl, layer); c.dot(x, y1, col_br, layer)
    for y in range(y0, y1 + 1):
        c.dot(x0, y, col_tl, layer); c.dot(x1, y, col_br, layer)
    c.dot(x1, y0, col_br, layer); c.dot(x0, y1, col_br, layer)


def clip_corners(c, n):
    for (cx, cy, sx, sy) in ((0, 0, 1, 1), (c.w - 1, 0, -1, 1), (0, c.h - 1, 1, -1), (c.w - 1, c.h - 1, -1, -1)):
        for i in range(n):
            for j in range(n - i):
                c.px.pop((cx + sx * i, cy + sy * j), None)


def frame():
    """24x24: a dark-wood frame with a parchment inlay line; 9-slice margin 8, interior 8x8."""
    c = dp.Canvas(24, 24)
    c.rect(0, 0, 23, 23, 'shadow')
    ring(c, 1, 'wood_light', 'wood_dark')
    ring(c, 2, 'wood')
    ring(c, 3, 'wood')
    ring(c, 4, 'wood_dark', 'black')
    ring(c, 5, 'parch_dark')
    ring(c, 6, 'candle_dark')
    c.rect(7, 7, 16, 16, 'shadow')                 # interior: dark so the light text reads
    for (x, y) in ((3, 3), (20, 3), (3, 20), (20, 20)):
        c.dot(x, y, 'candle'); c.dot(x + (-1 if x > 12 else 1), y, 'candle_dark')  # corner studs
        c.dot(x, y + (-1 if y > 12 else 1), 'candle_dark')
    clip_corners(c, 2)
    return c


def nameplate():
    """32x14: a small wooden plaque for the speaker name; 9-slice margins left/right 6, top/bottom 5."""
    c = dp.Canvas(32, 14)
    c.rect(0, 0, 31, 13, 'shadow')
    ring(c, 1, 'wood_light', 'wood_dark')
    ring(c, 2, 'wood')
    ring(c, 3, 'candle_dark')
    c.rect(4, 4, 27, 9, 'wood_dark')
    clip_corners(c, 1)
    return c


CAST = {'frame': frame, 'nameplate': nameplate}


def main():
    force = '--force' in sys.argv
    ids = [a for a in sys.argv[1:] if not a.startswith('--')] or list(CAST)
    os.makedirs(OUTDIR, exist_ok=True)
    for uid in ids:
        out = os.path.join(OUTDIR, uid + '.aseprite')
        if os.path.exists(out) and not force:
            print('skip', uid, '(exists; --force to redraw)')
            continue
        lua = dp.lua_for(CAST[uid](), out)
        with tempfile.NamedTemporaryFile('w', suffix='.lua', delete=False) as f:
            f.write(lua)
            path = f.name
        r = subprocess.run([dp.ASEPRITE, '-b', '--script', path], capture_output=True, text=True)
        os.unlink(path)
        if r.returncode != 0 or not os.path.exists(out):
            print('FAIL', uid, r.stdout, r.stderr)
            sys.exit(1)
        print('drew', uid)


if __name__ == '__main__':
    main()
