"""Bootstraps Aseprite portrait sources (art_src/portraits/<id>.aseprite): 64x64 busts, INDEXED to the
project palette (index 0 = reserved transparent slot), one neutral expression, front-facing, lit from
the top left, 3 tones per material, 1 px outline.

Like tools/draw_chars.py this runs ONCE per portrait and refuses to overwrite a source that Tim may have
touched up by hand, unless --force is given.

Usage: python3 tools/draw_portraits.py [id ...] [--force]
Then:  python3 tools/export_art.py
"""
import math
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(__file__))
from pixel import PAL

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..'))
ASEPRITE = os.environ.get('ASEPRITE_CLI', os.path.join(ROOT, 'third_party', 'aseprite-install', 'bin', 'aseprite'))
OUTDIR = os.path.join(ROOT, 'art_src', 'portraits')
PAL_INDEX = {n: i + 1 for i, n in enumerate(PAL)}
LAYERS = ['body', 'outfit', 'hair', 'prop']
S = 64


class Canvas:
    def __init__(self, w=S, h=S):
        self.w, self.h = w, h
        self.px = {}  # (x, y) -> (palette name, layer)

    def dot(self, x, y, col, layer='body'):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[(x, y)] = (col, layer)

    def rect(self, x0, y0, x1, y1, col, layer='body'):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.dot(x, y, col, layer)

    def ellipse(self, cx, cy, rx, ry, col, layer='body', shade=None, light=None, dark=None):
        """Filled ellipse. shade=(tone) paints the lower-right crescent, light the upper-left highlight."""
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                nx, ny = (x - cx + 0.5) / rx, (y - cy + 0.5) / ry
                if nx * nx + ny * ny <= 1.0:
                    c = col
                    t = nx * 0.55 + ny * 0.85  # light from the top left
                    if shade and t > 0.78:
                        c = shade
                    elif light and t < -0.7:
                        c = light
                    self.dot(x, y, c, layer)

    def line(self, x0, y0, x1, y1, col, layer='body', w=1):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1):
            x = round(x0 + (x1 - x0) * i / n)
            y = round(y0 + (y1 - y0) * i / n)
            for dx in range(w):
                for dy in range(w):
                    self.dot(x + dx, y + dy, col, layer)

    def poly(self, pts, col, layer='body'):
        ys = [p[1] for p in pts]
        for y in range(min(ys), max(ys) + 1):
            xs = []
            for i in range(len(pts)):
                (xa, ya), (xb, yb) = pts[i], pts[(i + 1) % len(pts)]
                if (ya <= y < yb) or (yb <= y < ya):
                    xs.append(xa + (y - ya) * (xb - xa) / (yb - ya))
            xs.sort()
            for a, b in zip(xs[::2], xs[1::2]):
                for x in range(int(math.floor(a + 0.5)), int(math.floor(b + 0.5))):
                    self.dot(x, y, col, layer)

    def shift(self, dx, dy):
        self.px = {(x + dx, y + dy): v for (x, y), v in self.px.items() if 0 <= x + dx < self.w and 0 <= y + dy < self.h}

    def hair_cap(self, cx, cy, rx, ry, base, light, hairline, layer='hair'):
        """Hair over the top of the head: inside the ellipse, above hairline(x) (a y per column)."""
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                nx, ny = (x - cx + 0.5) / rx, (y - cy + 0.5) / ry
                if nx * nx + ny * ny <= 1.0 and y < hairline(x):
                    t = nx * 0.55 + ny * 0.85
                    self.dot(x, y, light if t < -0.45 and light else base, layer)

    def outline(self, col):
        edge = []
        for (x, y) in self.px:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                p = (x + dx, y + dy)
                if p not in self.px and 0 <= p[0] < self.w and 0 <= p[1] < self.h:
                    edge.append(p)
        for p in edge:
            self.px[p] = (col, 'body')


def face(c, cx, cy, skin='skin', shade='skin_dark', light='parchment', jaw=1.0):
    """Head: a slightly tall ellipse with a neck. Returns nothing; features are drawn after."""
    c.rect(cx - 5, cy + 12, cx + 5, cy + 22, shade)            # neck
    c.rect(cx - 5, cy + 12, cx + 3, cy + 19, skin)
    c.ellipse(cx, cy, 14, 17, skin, 'body', shade, light)       # head


def eyes(c, cx, cy, iris='black', brow='wood_dark', sep=7):
    for sx in (-sep, sep):
        x = cx + sx
        c.rect(x - 2, cy, x + 2, cy + 2, 'white')
        c.rect(x - 1, cy, x + 1, cy + 2, iris)
        c.dot(x - 1, cy, 'white')
        c.line(x - 3, cy - 3, x + 3, cy - 3 + (1 if sx > 0 else 0), brow, 'hair')


def mouth(c, cx, cy, col='burg_dark'):
    c.line(cx - 3, cy, cx + 3, cy, col)
    c.dot(cx - 4, cy - 1, 'skin_dark')
    c.dot(cx + 4, cy - 1, 'skin_dark')


def nose(c, cx, cy):
    c.line(cx, cy - 3, cx, cy + 2, 'skin_dark')
    c.dot(cx + 1, cy + 3, 'skin_dark')
    c.dot(cx - 1, cy + 3, 'skin_dark')


def player():
    c = Canvas()
    # shoulders: rolled-sleeve shirt under a waistcoat
    c.ellipse(32, 66, 29, 22, 'white', 'outfit', 'parch_dark', None)
    c.poly([(16, 64), (22, 46), (32, 52), (42, 46), (48, 64)], 'fog', 'outfit')
    c.poly([(16, 64), (22, 46), (27, 49), (24, 64)], 'fog', 'outfit')
    c.line(32, 52, 32, 64, 'fog_dark', 'outfit')                    # waistcoat opening
    c.poly([(26, 48), (32, 58), (38, 48), (32, 46)], 'white', 'outfit')  # shirt front
    for y in (56, 60):
        c.dot(32, y, 'candle', 'prop')                              # buttons
    c.line(36, 48, 40, 56, 'fog_dark', 'outfit')
    face(c, 32, 26)
    # hair: short, swept to the right, lit from the top left
    c.hair_cap(32, 15, 17, 14, 'wood_dark', 'wood', lambda x: 19 + (x - 32) * 0.18 if x > 30 else 21 - (30 - x) * 0.25)
    c.rect(15, 16, 18, 29, 'wood_dark', 'hair')
    c.rect(46, 16, 49, 29, 'wood_dark', 'hair')
    c.line(22, 12, 34, 9, 'wood', 'hair', 1)
    eyes(c, 32, 26)
    nose(c, 32, 31)
    mouth(c, 32, 38)
    c.shift(0, 4)
    c.outline('shadow')
    return c


def vivienne():
    c = Canvas()
    # black high-collared dress
    c.ellipse(32, 68, 28, 24, 'fog_dark', 'outfit', 'black', 'fog')
    c.rect(24, 40, 40, 50, 'fog_dark', 'outfit')                    # high collar column
    c.rect(24, 40, 27, 50, 'fog', 'outfit')
    c.rect(37, 40, 40, 50, 'black', 'outfit')
    c.line(24, 50, 40, 50, 'white', 'outfit')                       # collar edge
    c.dot(32, 52, 'candle', 'prop'); c.dot(31, 52, 'candle_dark', 'prop')
    c.poly([(6, 64), (14, 52), (20, 56), (12, 64)], 'fog_dark', 'outfit')
    face(c, 32, 26)
    c.rect(24, 40, 40, 46, 'fog_dark', 'outfit')                    # collar hides the neck
    c.rect(24, 40, 27, 46, 'fog', 'outfit')
    c.rect(37, 40, 40, 46, 'black', 'outfit')
    # hair: black, centre-parted, pulled into an updo
    c.hair_cap(32, 15, 17, 14, 'black', 'fog_dark', lambda x: 18 + abs(x - 32) * 0.1)
    c.ellipse(32, 5, 9, 7, 'black', 'hair', None, 'fog_dark')       # the bun
    c.rect(15, 16, 18, 36, 'black', 'hair')
    c.rect(46, 16, 49, 36, 'black', 'hair')
    c.line(32, 9, 32, 17, 'fog_dark', 'hair')
    c.line(34, 14, 46, 2, 'wood', 'prop', 2)                        # pencil through the bun
    c.dot(47, 1, 'candle', 'prop'); c.dot(46, 2, 'candle', 'prop')
    eyes(c, 32, 26, brow='black')
    nose(c, 32, 31)
    mouth(c, 32, 38, 'burgundy')
    c.shift(0, 4)
    c.outline('shadow')
    return c


def eleanor():
    c = Canvas()
    # evening gown: bare shoulders, fog-grey bodice with a sweetheart neckline
    c.ellipse(32, 72, 27, 25, 'parchment', 'body', 'parch_dark', 'white')
    c.poly([(8, 64), (10, 58), (20, 54), (26, 58), (32, 61), (38, 58), (44, 54), (54, 58), (56, 64)], 'fog', 'outfit')
    c.line(26, 58, 32, 61, 'fog_light', 'outfit'); c.line(32, 61, 38, 58, 'fog_dark', 'outfit')
    face(c, 32, 26, skin='parchment', shade='parch_dark', light='white')
    # loose hair falling past the shoulders, a flower pinned over the right ear
    c.hair_cap(32, 15, 17, 14, 'plum_dark', 'plum', lambda x: 18 + (x - 32) * 0.12 if x > 32 else 18 - (32 - x) * 0.12)
    c.rect(15, 16, 20, 52, 'plum_dark', 'hair')
    c.rect(44, 16, 49, 52, 'plum_dark', 'hair')
    c.rect(15, 16, 16, 48, 'plum', 'hair')
    c.line(30, 10, 26, 18, 'plum', 'hair')
    for (x, y) in ((41, 14), (46, 12), (46, 17), (50, 14)):
        c.ellipse(x, y, 3, 3, 'candle', 'prop', 'candle_dark', 'white')
    c.dot(46, 14, 'candle_dark', 'prop'); c.dot(47, 14, 'candle_dark', 'prop')
    eyes(c, 32, 26, brow='plum_dark')
    nose(c, 32, 31)
    mouth(c, 32, 38, 'plum')
    c.shift(0, 4)
    c.outline('spec_dark')                                         # spirits: a cold rim, not a black one
    return c


CAST = {'player': player, 'vivienne': vivienne, 'eleanor': eleanor}


def lua_for(c, out):
    lines = ['local spr = Sprite(%d, %d, ColorMode.INDEXED)' % (c.w, c.h)]
    lines.append('local pal = Palette(%d)' % (len(PAL) + 1))
    lines.append('pal:setColor(0, Color{r=0,g=0,b=0,a=0})')
    for name, i in PAL_INDEX.items():
        h = PAL[name].lstrip('#')
        lines.append('pal:setColor(%d, Color{r=%d,g=%d,b=%d,a=255})' % (i, int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)))
    lines.append('spr:setPalette(pal)')
    lines.append('spr.transparentColor = 0')
    lines.append('local layers = {}')
    for i, ln in enumerate(LAYERS):
        if i == 0:
            lines.append('layers["body"] = spr.layers[1]; spr.layers[1].name = "body"')
        else:
            lines.append('layers["%s"] = spr:newLayer(); layers["%s"].name = "%s"' % (ln, ln, ln))
    for ln in LAYERS:
        pts = ['{%d,%d,%d}' % (x, y, PAL_INDEX[col]) for (x, y), (col, layer) in sorted(c.px.items()) if layer == ln]
        if not pts:
            continue
        lines.append('do local img = Image(%d, %d, ColorMode.INDEXED)' % (c.w, c.h))
        lines.append('  for _, p in ipairs({%s}) do img:putPixel(p[1], p[2], p[3]) end' % ','.join(pts))
        lines.append('  spr:newCel(layers["%s"], 1, img, Point(0, 0)) end' % ln)
    lines.append('spr:saveAs("%s")' % out)
    return '\n'.join(lines) + '\n'


def main():
    force = '--force' in sys.argv
    ids = [a for a in sys.argv[1:] if not a.startswith('--')] or list(CAST)
    os.makedirs(OUTDIR, exist_ok=True)
    for pid in ids:
        out = os.path.join(OUTDIR, pid + '.aseprite')
        if os.path.exists(out) and not force:
            print('skip', pid, '(exists; --force to redraw from the bootstrap)')
            continue
        lua = lua_for(CAST[pid](), out)
        with tempfile.NamedTemporaryFile('w', suffix='.lua', delete=False) as f:
            f.write(lua)
            path = f.name
        r = subprocess.run([ASEPRITE, '-b', '--script', path], capture_output=True, text=True)
        os.unlink(path)
        if r.returncode != 0 or not os.path.exists(out):
            print('FAIL', pid, r.stdout, r.stderr)
            sys.exit(1)
        print('drew', pid)


if __name__ == '__main__':
    main()
