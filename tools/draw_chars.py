"""Bootstraps Aseprite character sources (art_src/characters/<id>.aseprite) from hand-authored
pixel rows. This runs ONCE per character: it refuses to overwrite an existing source (Tim touches
these files up by hand in Aseprite), unless --force is given.

Each sprite is 32x48, INDEXED to the project palette, 16 frames in tag order down,left,right,up
(4 frames each). Palette index 0 is a reserved transparent slot; PAL colours are 1..22 in
tools/pixel.py order. Layers: body, outfit, hair, headwear, prop.

Usage: python3 tools/draw_chars.py [id ...] [--force]
Then:  python3 tools/export_art.py
"""
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(__file__))
from pixel import PAL

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..'))
ASEPRITE = os.environ.get('ASEPRITE_CLI', os.path.join(ROOT, 'third_party', 'aseprite-install', 'bin', 'aseprite'))
OUTDIR = os.path.join(ROOT, 'art_src', 'characters')
PAL_INDEX = {n: i + 1 for i, n in enumerate(PAL)}  # 0 = transparent slot
LAYERS = ['body', 'outfit', 'hair', 'headwear', 'prop']
W, H = 32, 48


def shift_rows(grid, y0, y1, dx=0, dy=0, x0=0, x1=W):
    """Move the block rows y0..y1-1 / columns x0..x1-1 by (dx, dy); vacated cells become empty."""
    out = [list(r) for r in grid]
    block = {}
    for y in range(y0, y1):
        for x in range(x0, x1):
            block[(x, y)] = grid[y][x]
            out[y][x] = '.'
    for (x, y), c in block.items():
        nx, ny = x + dx, y + dy
        if c != '.' and 0 <= nx < W and 0 <= ny < H:
            out[ny][nx] = c
    return out


def mirror(grid):
    return [list(reversed(r)) for r in grid]


def back_view(grid, repl, y1):
    out = [list(r) for r in grid]
    for y in range(min(y1, H)):
        for x in range(W):
            if out[y][x] in repl:
                out[y][x] = repl[out[y][x]]
    return out


def player_side():
    """Right-facing profile (left is its mirror): idle, stride, idle, stride with the other leg forward."""
    def grid(spans):
        g = [['.'] * W for _ in range(H)]
        for y, x, text in spans:
            for i, c in enumerate(text):
                if c != '.':
                    g[y][x + i] = c
        return g
    head = [(9, 12, 'KKKKKKK'), (10, 11, 'KHHHHHHHK'), (11, 11, 'KHHHHHHHHK'), (12, 11, 'KHHhhhHHHK'),
            (13, 11, 'KHHHHSSSHK'), (14, 11, 'KHHHHSSSSK'), (15, 11, 'KHHHsSSESK'), (16, 11, 'KHHHsSSSSSK'),
            (17, 11, 'KHHsSSSSSK'), (18, 12, 'KHsSSSSK'), (19, 13, 'KsSSSK')]

    def torso(swing):   # swing: how far the near arm has moved forward (-1, 0, 1)
        rows = ['KWWSSWWK', 'KVWWWWWWWK'] + ['KVVVVVVVWK', 'KVVVVVVVWK', 'KVVVVVVVCK', 'KVVVVVVVWK',
                'KVVVVVVVWK', 'KVVVVVVVCK', 'KVVVVVVVWK', 'KVVVVVVVWK', 'KVVVVVVVCK']
        out = [(20 + i, 12 if i == 0 else 11, r) for i, r in enumerate(rows)]
        for i, y in enumerate(range(22, 31)):   # white sleeve, then the hand
            x = 14 + (swing if y >= 26 else 0)
            out.append((y, x, 'vWWv' if y < 28 else ('vSSv' if y < 30 else 'vssv')))
        return out
    waist = [(31, 11, 'KbbbbbbbbK'), (32, 11, 'KbbbbbbbbK'), (33, 11, 'KbbbbbbCbK'),
             (34, 11, 'KTTTTTTTTK'), (35, 11, 'KTTTTTTTTK')]
    stand = [(y, 12, 'KTTTTTTK') for y in range(36, 44)] + [(y, 12, 'KooooooooK') for y in range(44, 47)]

    def stride(back, front):
        out = [(36, 12, 'K%sTT%sK' % (back * 2, front * 2)), (37, 11, 'K%sTT%sK' % (back * 3, front * 3))]
        for y, gap in ((38, 0), (39, 1), (40, 1), (41, 2), (42, 2), (43, 3)):
            out.append((y, 12 - gap - 2, 'K%sK' % (back * 3)))
            out.append((y, 15 + gap, 'K%sK' % (front * 3)))
        for y in range(44, 47):
            out.append((y, 7, 'KooooK'))
            out.append((y, 18, 'KoooooK'))
        return out
    idle = grid(head + torso(0) + waist + stand)
    return [idle, grid(head + torso(1) + waist + stride('g', 'T')),
            idle, grid(head + torso(-1) + waist + stride('T', 'g'))]


def span_grid(spans):
    """Grid from (y, x, text) spans; '.' leaves a cell untouched, later spans paint over earlier ones."""
    g = [['.'] * W for _ in range(H)]
    for y, x, text in spans:
        for i, c in enumerate(text):
            if c != '.':
                g[y][x + i] = c
    return g


def vivienne_side():
    """Right-facing profile: pinned bun at the back, long gown, the ledger held out in front."""
    head = [(y, 8, r) for y, r in enumerate([
        '....KKKKKKK',
        '...KBBBBBBBK',
        '...KBbbbbBBBK',
        '.KKKBBBBBBBSK',
        'KBBKBBBBBSSSK',
        'KBPPBBBBSSSSK',
        'KBBBKBBSSSESK',
        'KBBBKBBSSSSSSK',
        '.KKKBBBsSSSSK',
        '...KBBSsSSSSK',
        '....KKSSSsSK',
        '.....KsSSSK'], 5)]
    collar = [(17, 11, 'KDWWSSWWK'), (18, 11, 'KDDWWSSWWK')]
    torso = [(19, 11, 'KDDDDDDDCK'), (20, 11, 'KDDDDDDDCK')] + [(y, 11, 'KDDDDDDDDK') for y in range(21, 32)]
    arm = [(19, 14, 'dDD'), (20, 13, 'dDDDd'), (21, 13, 'dDDDd'), (22, 13, 'dDDDd'), (23, 13, 'dDDDd'),
           (24, 13, 'dDDDd'), (25, 13, 'dDDDd'), (26, 13, 'dDDDDd'), (27, 14, 'dDDDdd'), (28, 15, 'dddd')]
    ledger = [(23, 18, 'KKKKKK'), (24, 18, 'KMMMMK'), (25, 18, 'KMmmmK'), (26, 18, 'KSSMMK'), (27, 18, 'KSSmMK'),
              (28, 18, 'KsMMMK'), (29, 18, 'KMMMMK'), (30, 18, 'KKKKKK')]
    skirt = [(y, 10, 'KdDDDDDDDDDK') for y in range(32, 38)] + [(y, 9, 'KddDDDDDDDDDDK') for y in range(38, 44)]
    upper = head + collar + torso + arm + ledger
    idle = span_grid(upper + skirt + [(y, 10, 'KddddddddddK') for y in range(44, 47)])
    # strides: the hem swings open and a shoe leads
    open_wide = skirt[:6] + [(38, 9, 'KddDDDDDDDDDDK'), (39, 9, 'KddDDDDDDDDDDK'), (40, 8, 'KdddDDDDDDDDDDDK'),
                             (41, 8, 'KdddDDDDDDDDDDDK'), (42, 7, 'KdddDDDDDDDDDDDDDK'),
                             (43, 7, 'KddddddddddddddddK'), (44, 8, 'KddddK.....KdddK'),
                             (45, 7, 'KBBBK.......KBBBK'), (46, 7, 'KBBBBK......KBBBBBK')]
    open_small = skirt[:6] + [(38, 9, 'KddDDDDDDDDDDK'), (39, 9, 'KddDDDDDDDDDDK'), (40, 9, 'KddDDDDDDDDDDK'),
                              (41, 9, 'KddDDDDDDDDDDK'), (42, 9, 'KddDDDDDDDDDDDK'),
                              (43, 9, 'KdddddddddddddK'), (44, 10, 'KddddddKKddddK'),
                              (45, 11, 'KBBBK..KBBBK'), (46, 11, 'KBBBBK.KBBBBK')]
    return [idle, span_grid(upper + open_wide), idle, span_grid(upper + open_small)]


def eleanor_side():
    """Right-facing profile of the float: flower in her hair, bare shoulders, the gown trailing to a wisp."""
    head = [(y, 9, r) for y, r in enumerate([
        '...KKKKKKK',
        '..KHHHKFFHK',
        '.KHHHHFfFHHK',
        '.KHHhhHFHHHHK',
        'KHHhHHHHHSSK',
        'KHHHHHHSSSSK',
        'KHHHHHSSSESK',
        'KHHHHHsSSSSSK',
        '.KHHHsSSSSSK',
        '.KHHKsSSSSK',
        '..KK.KsSSK'], 4)]
    body = [(15, 12, 'KSSSSSK'), (16, 11, 'KSSSSSSSK'), (17, 11, 'KSSSGGGGSK'), (18, 11, 'KSSGGGGGGwK'),
            (19, 11, 'KgGGGGGGGwK'), (20, 11, 'KgGGGGGGGK'), (21, 12, 'KgggggggK')]
    arm = [(17, 14, 'SS'), (18, 13, 'sSS'), (19, 13, 'sSS'), (20, 14, 'sSS'), (21, 14, 'sSs'),
           (22, 15, 'sSs'), (23, 15, 'sSs'), (24, 16, 'SS')]

    def gown(rows):
        out = []
        for y, (a, b) in enumerate(rows, 22):
            n = b - a + 1
            lit, dark = min(3, n // 3), min(3, n // 3)
            out.append((y, a - 1, 'K' + 'w' * lit + 'G' * (n - lit - dark) + 'g' * dark + 'K'))
        return out
    top = [(13, 18), (12, 19), (11, 19), (11, 20), (10, 20), (10, 21), (9, 21), (9, 21), (8, 21), (8, 21),
           (8, 21), (8, 21), (8, 20), (8, 20)]
    tail_idle = top + [(8, 19), (8, 18), (8, 17), (8, 16), (8, 15), (8, 14), (8, 13), (8, 12), (8, 11),
                       (8, 10), (8, 9)]
    tail_a = top + [(7, 19), (7, 18), (7, 17), (6, 16), (6, 14), (5, 13), (5, 11), (4, 10), (4, 9),
                    (3, 7), (3, 5)]
    tail_b = top + [(8, 19), (8, 18), (9, 17), (9, 16), (9, 15), (8, 14), (7, 13), (6, 11), (6, 9),
                    (5, 8), (5, 6)]

    def frame(tail, rise):
        g = span_grid(head + body + gown(tail) + arm)
        return shift_rows(g, 0, 48, dy=-1) if rise else g
    idle = frame(tail_idle, False)
    return [idle, frame(tail_a, True), idle, frame(tail_b, True)]


SIDE = {'player': player_side, 'vivienne': vivienne_side, 'eleanor': eleanor_side}


def build_frames(down, walk, back, side=None):
    """down: 48 strings. walk(grid, step) -> grid for step 1 (frames 2) and 3 (frame 4).
    back: (repl map, last head row). Returns 16 grids."""
    d0 = [list(r) for r in down]
    d = [d0, walk(d0, 1), d0, walk(d0, 3)]
    frames = list(d)
    right = side() if side else [list(map(list, g)) for g in d]
    frames += [mirror(g) for g in (right if side else d)]   # left
    frames += right
    frames += [back_view(g, back[0], back[1]) for g in d]  # up
    return frames


def lua_for(cid, frames, legend, layer_of, out):
    lines = ['local spr = Sprite(%d, %d, ColorMode.INDEXED)' % (W, H)]
    lines.append('local pal = Palette(%d)' % (len(PAL) + 1))
    lines.append('pal:setColor(0, Color{r=0,g=0,b=0,a=0})')
    for name, i in PAL_INDEX.items():
        h = PAL[name].lstrip('#')
        lines.append('pal:setColor(%d, Color{r=%d,g=%d,b=%d,a=255})' % (i, int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)))
    lines.append('spr:setPalette(pal)')
    lines.append('spr.transparentColor = 0')
    lines.append('for i = 2, 16 do spr:newEmptyFrame() end')
    lines.append('local layers = {}')
    for i, ln in enumerate(LAYERS):
        if i == 0:
            lines.append('layers["body"] = spr.layers[1]; spr.layers[1].name = "body"')
        else:
            lines.append('layers["%s"] = spr:newLayer(); layers["%s"].name = "%s"' % (ln, ln, ln))
    lines.append('local function put(layer, frame, rows)')
    lines.append('  local img = Image(%d, %d, ColorMode.INDEXED)' % (W, H))
    lines.append('  for _, p in ipairs(rows) do img:putPixel(p[1], p[2], p[3]) end')
    lines.append('  spr:newCel(layers[layer], frame, img, Point(0, 0))')
    lines.append('end')
    for fi, g in enumerate(frames):
        per = {ln: [] for ln in LAYERS}
        for y in range(H):
            for x in range(W):
                c = g[y][x]
                if c == '.':
                    continue
                per[layer_of[c]].append('{%d,%d,%d}' % (x, y, PAL_INDEX[legend[c]]))
        for ln in LAYERS:
            if per[ln]:
                lines.append('put("%s", %d, {%s})' % (ln, fi + 1, ','.join(per[ln])))
    for name, a, b in (('down', 1, 4), ('left', 5, 8), ('right', 9, 12), ('up', 13, 16)):
        lines.append('do local t = spr:newTag(%d, %d); t.name = "%s" end' % (a, b, name))
    lines.append('spr:saveAs("%s")' % out)
    return '\n'.join(lines) + '\n'


# ------------------------------------------------------------------ the cast
def player():
    L = {'K': 'shadow', 'H': 'wood_dark', 'h': 'wood', 'S': 'skin', 's': 'skin_dark', 'E': 'black',
         'W': 'white', 'V': 'fog', 'v': 'fog_dark', 'b': 'wood_dark', 'L': 'wood', 'T': 'wood_dark',
         'g': 'black', 'C': 'candle', 'o': 'black'}
    LAYER = {'K': 'body', 'S': 'body', 's': 'body', 'E': 'body', 'H': 'hair', 'h': 'hair', 'W': 'outfit',
             'V': 'outfit', 'v': 'outfit', 'b': 'outfit', 'L': 'outfit', 'T': 'outfit', 'g': 'outfit',
             'C': 'prop', 'o': 'outfit'}
    down = ["................................"] * 9 + [
        "............KKKKKKKK............",
        "...........KHHHHHHHHK...........",
        "...........KHHHHHHHHK...........",
        "...........KHHhhhhHHK...........",
        "...........KHSSSSSSHK...........",
        "...........KHSSSSSSHK...........",
        "...........KHSESSESHK...........",
        "...........KHSSSSSSHK...........",
        "...........KHSSSSSSHK...........",
        "...........KsSSSSSSsK...........",
        "........KWWWWSSSSWWWWWWK........",
        "........KWWWWSSSSWWWWWWK........",
        "........KWWVVVVWWVVVVWWK........",
        "........KWWVVVVWWVVVVWWK........",
        "........KWWVVVVCWVVVVWWK........",
        "........KWWVVVVWWVVVVWWK........",
        "........KSSVVVVWWVVVVSSK........",
        "........KSSVVVVCWVVVVSSK........",
        "........KSSvVVVWWVVVvSSK........",
        "........KSSvVVVCWVVVvSSK........",
        "........KssvVVVWWVVVvssK........",
        "........KbbbbbbbbbbbbbbK........",
        "........KbbbbbbbbbbbbbbK........",
        "........KbbbbbbbbbbbbCbK........",
        "........KTTTTTTTTTTTTTTK........",
        "........KTTTTTTTTTTTTTTK........",
        "........KTTTTTggTTTTTTK.........",
        "........KTTTTTggTTTTTTK.........",
        "........KTTTTTggTTTTTTK.........",
        "........KTTTTTggTTTTTTK.........",
        "........KTTTTTggTTTTTTK.........",
        "........KTTTTTggTTTTTTK.........",
        "........KTTTTTggTTTTTTK.........",
        "........KTTTTTggTTTTTTK.........",
        "........KTTTTTggTTTTTTK.........",
        "........KoooooggooooooK.........",
        "........KoooooggooooooK.........",
        "........KoooooggooooooK.........",
        "................................"]
    assert len(down) == 48, len(down)

    def walk(g, step):
        # lift one leg 2 rows from the knee down; the other stays planted
        if step == 1:
            return shift_rows(g, 38, 48, dy=-2, x0=16, x1=W)
        return shift_rows(g, 38, 48, dy=-2, x0=0, x1=16)
    return 'player', down, L, LAYER, walk, ({'S': 'H', 's': 'H', 'E': 'H'}, 19)


def vivienne():
    L = {'K': 'shadow', 'B': 'black', 'b': 'fog', 'S': 'skin', 's': 'skin_dark', 'D': 'fog_dark',
         'd': 'black', 'W': 'white', 'M': 'parchment', 'm': 'parch_dark', 'P': 'wood', 'C': 'candle',
         'E': 'black'}
    LAYER = {'K': 'body', 'S': 'body', 's': 'body', 'E': 'body', 'B': 'hair', 'b': 'hair', 'P': 'headwear',
             'D': 'outfit', 'd': 'outfit', 'W': 'outfit', 'C': 'outfit', 'M': 'prop', 'm': 'prop'}
    down = ["................................"] * 5 + [
        "............KKKKKKKK............",
        "...........KBBBBBBBPK...........",
        "...........KBbbbbPPBK...........",
        "...........KBBBBBBBBK...........",
        "...........KBSSSSSSBK...........",
        "...........KBSSSSSSBK...........",
        "...........KBSESSESBK...........",
        "...........KBSSSSSSBK...........",
        "...........KBSSSSSSBK...........",
        "...........KBSsSSsSBK...........",
        "...........KsSSSSSSsK...........",
        "........KDDDWWSSSSWWDDDK........",
        "........KDDDWWSSSSWWDDDK........",
        "........KDDDDDDDDDDDDDDK........",
        "........KDDDDDDCCDDDDDDK........",
        "........KDDDDDDDDDDDDddK........",
        "........KDDDDDDDDDDDDddK........",
        "........KDDDDDDDDDDDDddK........",
        "........KDDDDDDDDDDDDddK........",
        "........KDDDDMMMMMMDDddK........",
        "........KDDDDMmmmmMDDddK........",
        "........KDDDDMMMMMMDDddK........",
        "........KDDDDMmmmMMDDddK........",
        "........KDDDDMMMMMMDDddK........",
        "........KDDDDMMMMMMDDddK........",
        "........KDDDDDDDDDDDDddK........",
        ".......KDDDDDDDDDDDDDDDDK.......",
        ".......KDDDDDDDDDDDDDDDDK.......",
        ".......KDDDDDDDDDDDDDDDDK.......",
        ".......KDDDDDDDDDDDDDDDDK.......",
        ".......KDDDDDDDDDDDDDDDDK.......",
        ".......KDDDDDDDDDDDDDDDDK.......",
        ".......KDDDDDDDDDDDDDDDDK.......",
        ".......KDDDDDDDDDDDDDDDDK.......",
        ".......KDDDDDDDDDDDDDDDDK.......",
        ".......KDDDDDDDDDDDDDDDDK.......",
        ".......KDDDDDDDDDDDDDDDDK.......",
        ".......KddddddddddddddddK.......",
        "........KddddddddddddddK........",
        "........KBBBBBBBBBBBBBBK........",
        "........KBBBBBBBBBBBBBBK........",
        "........KBBBBBBBBBBBBBBK........",
        "................................"]
    assert len(down) == 48, len(down)
    L['B'] = 'black'

    def walk(g, step):
        return shift_rows(g, 33, 48, dx=1 if step == 1 else -1)
    return 'vivienne', down, L, LAYER, walk, ({'S': 'B', 's': 'B', 'E': 'B'}, 19)


def eleanor():
    L = {'K': 'shadow', 'H': 'plum_dark', 'h': 'plum', 'S': 'parchment', 's': 'parch_dark', 'E': 'black',
         'F': 'candle', 'f': 'candle_dark', 'G': 'fog', 'g': 'fog_dark', 'w': 'fog_light'}
    LAYER = {'K': 'body', 'S': 'body', 's': 'body', 'E': 'body', 'H': 'hair', 'h': 'hair',
             'F': 'headwear', 'f': 'headwear', 'G': 'outfit', 'g': 'outfit', 'w': 'outfit'}
    down = [
        "................................", "................................",
        "................................", "................................",
        "............KKKKKKKK............",
        "...........KHHHHKFFHK...........",
        "..........KHHHHHhFfFHK..........",
        "..........KHhhHHHHFHHK..........",
        "..........KHHSSSSSSHHK..........",
        "..........KHSSSSSSSSHK..........",
        "..........KHSSESSESSHK..........",
        "..........KHSSSSSSSSHK..........",
        "..........KHsSSSSSSsHK..........",
        "...........KHssssssHK...........",
        "............KSSSSSSK............",
        ".........KSSSSSSSSSSSSK.........",
        ".........KSSSGGGGGGSSSK.........",
        ".........KSgGGGGGGGGwSK.........",
        ".........KSgGGGGGGGGGSK.........",
        ".........KSgGGGGGGGGGSK.........",
        ".........KSGggggggggGSK.........",
        "...........KggggggggK...........",
        "..........KwwwGGGGgggK..........",
        ".........KwwwGGGGGGgggK.........",
        "........KwwwGGGGGGGGgggK........",
        "........KwwwGGGGGGGGgggK........",
        ".......KwwwGGGGGGGGGGgggK.......",
        ".......KwwwGGGGGGGGGGgggK.......",
        "......KwwwGGGGGGGGGGGGgggK......",
        "......KwwwGGGGGGGGGGGGgggK......",
        ".....KwwwGGGGGGGGGGGGGGgggK.....",
        ".....KwwwGGGGGGGGGGGGGGgggK.....",
        ".....KwwwGGGGGGGGGGGGGGgggK.....",
        ".....KwwwGGGGGGGGGGGGGGgggK.....",
        "......KwwwGGGGGGGGGGGGgggK......",
        "......KwwwGGGGGGGGGGGGgggK......",
        ".......KwwwGGGGGGGGGGgggK.......",
        ".......KwwwGGGGGGGGGGgggK.......",
        "........KGGGGGGGGGGGGGGK........",
        ".........KGGGGGGGGGGGGK.........",
        "...........KGGGGGGGGK...........",
        "............KGGGGGGK............",
        ".............KGGGGK.............",
        "..............KGGK..............",
        "..............KGGK..............",
        "...............KK...............",
        "...............KK...............",
        "...............KK..............."]
    assert len(down) == 48, len(down)

    def walk(g, step):
        # a float, not a stride: the whole figure rises a pixel and the hem drifts
        g = shift_rows(g, 0, 48, dy=-1)
        return shift_rows(g, 36, 48, dx=1 if step == 1 else -1)
    return 'eleanor', down, L, LAYER, walk, ({'S': 'H', 's': 'H', 'E': 'H'}, 13)


CAST = {'player': player, 'vivienne': vivienne, 'eleanor': eleanor}


def main():
    force = '--force' in sys.argv
    ids = [a for a in sys.argv[1:] if not a.startswith('--')] or list(CAST)
    os.makedirs(OUTDIR, exist_ok=True)
    for cid in ids:
        _, down, legend, layer_of, walk, back = CAST[cid]()
        out = os.path.join(OUTDIR, cid + '.aseprite')
        if os.path.exists(out) and not force:
            print('skip', cid, '(exists; --force to redraw from the bootstrap rows)')
            continue
        for r in down:
            assert len(r) == W, (cid, r)
        frames = build_frames(down, walk, back, SIDE.get(cid))
        with tempfile.NamedTemporaryFile('w', suffix='.lua', delete=False) as f:
            f.write(lua_for(cid, frames, legend, layer_of, out))
            lua = f.name
        r = subprocess.run([ASEPRITE, '-b', '--script', lua], capture_output=True, text=True)
        os.unlink(lua)
        if r.returncode != 0 or not os.path.exists(out):
            print('FAIL', cid, r.stdout, r.stderr)
            sys.exit(1)
        print('drew', cid)


if __name__ == '__main__':
    main()
