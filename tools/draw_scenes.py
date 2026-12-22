"""Bootstraps the exterior art sources in Aseprite (docs/PHASE6_PLAN.md section 3.8).

  python3 tools/draw_scenes.py tileset          art_src/tiles/exterior.aseprite: an empty 128x96 RGB sheet (project palette loaded),
                                                8x6 cells of 16x16 on layer "sheet", named in TILES below.
                                                The tiles are then drawn by hand (Aseprite MCP or the editor).
  python3 tools/draw_scenes.py scene <id>       art_src/scenes/bg_<id>.aseprite: 640x360 RGB (project palette loaded), layers
                                                sky, far (painted), ground, structures (tilemap layers over a
                                                tileset copied from the sheet) and detail (painted). A tidal
                                                scene also gets low (painted, what the sea uncovers) and tide
                                                (tilemap, high water) between structures and detail.
                                                The tilemap layers get a first layout from LAYOUTS, which
                                                follows the map code in scripts/world/maps_p5.gd (walkable
                                                ground, doors and props stay where the gameplay put them).
  python3 tools/draw_scenes.py prop <id> WxH [frames]   art_src/props/<id>.aseprite, an empty RGB sprite.
  python3 tools/draw_scenes.py icon <id>        art_src/icons/<id>.aseprite, an empty 16x16 RGB sprite.

Every command refuses to overwrite an existing source unless --force is given, because the sources are
finished and touched up by hand. tools/export_art.py exports them.
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import PAL

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..'))
SRC = os.path.join(ROOT, 'art_src')
ASEPRITE = os.environ.get('ASEPRITE_CLI', os.path.join(ROOT, 'third_party', 'aseprite-install', 'bin', 'aseprite'))
TILE = 16
SHEET_COLS, SHEET_ROWS = 8, 6

# Cell order on the sheet (index = row * 8 + col). Tile id in a scene tileset = index + 1 (0 is empty).
TILES = [
    'quay_a', 'quay_b', 'quay_edge', 'planks', 'cobble_a', 'cobble_b', 'kerb', 'steps',
    'sea_a', 'sea_b', 'sea_foot', 'surf', 'wet_sand', 'sand', 'shingle_a', 'shingle_b',
    'wall_top', 'wall_face', 'wall_foot', 'rail', 'cliff_top', 'cliff_a', 'cliff_b', 'rock',
    'plaster', 'stone', 'roof', 'ridge', 'win_lit', 'win_dark', 'door', 'sea_deep',
    'surf_up', 'shingle_low', 'wrack', 'flag_a', 'flag_b', 'boards', 'shop_l', 'shop_r',
    'awning_burg', 'awning_spec', 'fascia', 'plaster_plum', 'cornice', 'boulder', 'sand_b', 'grass',
]
T = {n: i + 1 for i, n in enumerate(TILES)}
COLS, ROWS = 40, 23   # 640x368 in tiles; the last row is cropped by the 360 canvas


def _alt(a, b):
    """A checker of two variants, so a floor never shows a straight repeat."""
    return lambda x, y: T[b] if _hash(x, y) % 5 == 0 else T[a]


def _hash(x, y):
    """A small integer hash, so variant tiles scatter without the diagonals a linear formula draws."""
    h = (x * 374761393 + y * 668265263) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return h ^ (h >> 16)


def harbour():
    # Gameplay (scripts/world/maps_p5.gd): doors in the wall band y60-96 at x24 (the square) and x592 (the
    # stair to the shore); board x100, stall x190-270, trolley x316, ferry x430-570 on the water; the quay
    # is walked from y~110 down. Rows 0-2 are painted sky, rows 3-5 water, row 6 the quay edge.
    g, st = {}, {}
    for y in range(ROWS):
        for x in range(COLS):
            if 3 <= y <= 5:
                g[x, y] = T['sea_a'] if (x * 5 + y * 3) % 4 else T['sea_b']
            elif y == 6:
                g[x, y] = T['quay_edge']
            elif 7 <= y <= 19:
                near_town = x < 5 - 2 * (y - 7)      # cobbles from the square spill a little onto the quay
                g[x, y] = _alt('cobble_a', 'cobble_b')(x, y) if near_town else _alt('quay_a', 'quay_b')(x, y)
            elif y == 20:
                g[x, y] = T['kerb']
            elif y >= 21:
                g[x, y] = T['sea_deep']
    for x in range(10, 25):          # the breakwater, short of the ferry berth
        st[x, 3] = T['wall_top']
        st[x, 4] = T['wall_face']
        st[x, 5] = T['wall_foot']
    st[25, 4], st[25, 5] = T['rock'], T['rock']
    for x in range(0, 6):            # the last house of the square, behind the door at x24
        st[x, 0] = T['ridge']
        st[x, 1] = T['roof']
        for y in (2, 3, 4, 5):
            st[x, y] = T['stone'] if y == 5 else T['plaster']
        if x in (0, 4):
            st[x, 3] = T['win_lit'] if x == 4 else T['win_dark']
    for x in range(36, 40):          # the cliff stair down to the shore, right
        for y in range(1, 6):
            st[x, y] = T['cliff_a'] if (x + y) % 2 else T['cliff_b']
        st[x, 0] = T['cliff_top']
    for y in range(2, 6):
        st[37, y], st[38, y] = T['steps'], T['steps']
    for x in (13, 14, 22, 23):       # landing stages down to the water
        st[x, 20] = T['planks']
        st[x, 21] = T['planks']
    return {'ground': g, 'structures': st}


def shore():
    # Gameplay: the stair up to the harbour in the wall band at x24, bench x96, tripod x200, finds on the
    # tideline at y206-222, rock pools x430-502 y262-290 (low tide), lighthouse x500-564 standing on y128,
    # the cave mouth x586-626 y70-110. The water's edge is at y~232 at high tide and y~292 at low tide, and at
    # high tide the player is stopped at y270. Row 5 is the sound behind the point, washing the back of the beach.
    g, st, tide = {}, {}, {}
    for y in range(ROWS):
        for x in range(COLS):
            h = _hash(x, y)
            if 3 <= y <= 4:
                g[x, y] = T['sea_a'] if h % 4 else T['sea_b']
            elif y == 5:
                g[x, y] = T['surf']
            elif y == 6:
                g[x, y] = T['shingle_low']
            elif 7 <= y <= 12:
                # shingle banked against the cliffs at both ends, sand between; the edge wanders
                bank = 6 + _hash(0, y) % 3
                far = COLS - 9 - _hash(1, y) % 3
                stony = x < bank or x > far
                g[x, y] = _alt('shingle_a', 'shingle_b')(x, y) if stony else (T['sand_b'] if h % 9 == 0 else T['sand'])
            elif y == 13:
                g[x, y] = T['wrack']
            elif 14 <= y <= 17:
                g[x, y] = T['shingle_low'] if h % 6 == 0 else T['wet_sand']
            elif y == 18:
                g[x, y] = T['surf_up']
            elif 19 <= y <= 20:
                g[x, y] = T['sea_a'] if h % 4 else T['sea_b']
            elif y >= 21:
                g[x, y] = T['sea_deep']
            if y == 14:
                tide[x, y] = T['surf_up']
            elif 15 <= y <= 20:
                tide[x, y] = T['sea_a'] if h % 4 else T['sea_b']
    for x, y in ((3, 16), (4, 16), (12, 17), (20, 15), (35, 16), (36, 16), (37, 15)):   # rocks the tide leaves
        st[x, y] = T['boulder']
    for x in range(0, 5):            # the harbour cliff, left, with the stair
        st[x, 0] = T['grass']
        for y in range(1, 6):
            st[x, y] = T['cliff_a'] if _hash(x, y) % 2 else T['cliff_b']
    for x in range(30, 40):          # the point, right: a low shelf, then the headland over the cave
        top = 3 if x < 35 else 0
        st[x, top] = T['grass']
        for y in range(top + 1, 6):
            st[x, y] = T['cliff_a'] if _hash(x, y) % 2 else T['cliff_b']
    st[29, 5], st[5, 5] = T['rock'], T['rock']
    return {'ground': g, 'structures': st, 'tide': tide}


def town():
    # Gameplay (scripts/world/maps.gd): doors in the wall band at x60 (cafe), x300 (antiques), x440 (repairs) and
    # x560 (the hotel); the lane to the harbour is the gap at x160-240 with its sign at x180; lamp post at x120-146.
    g, st = {}, {}
    for y in range(6, ROWS):
        for x in range(COLS):
            if y == 6:
                g[x, y] = _alt('flag_a', 'flag_b')(x, y)
            elif y == 7:
                g[x, y] = T['kerb']
            elif y <= 19:
                paved = 15 <= x <= 24 and 11 <= y <= 15
                path = (x in (11, 12) and y <= 13) or (x in (13, 14) and y in (12, 13))   # the way to the harbour lane
                g[x, y] = _alt('flag_a', 'flag_b')(x, y) if paved or path else _alt('cobble_a', 'cobble_b')(x, y)
            elif y == 20:
                g[x, y] = T['kerb']
            else:
                g[x, y] = T['wall_top'] if y == 21 else T['wall_face']

    def front(x0, x1, wall, sign, awning, base, lit, dark, shops):
        for x in range(x0, x1 + 1):
            st[x, 0] = T['roof']
            st[x, 1] = T['win_lit'] if x in lit else (T['win_dark'] if x in dark else T[wall])
            st[x, 2] = T[sign]
            st[x, 3] = T[awning]
            st[x, 4] = T[wall]
            st[x, 5] = T[base]
        for x in shops:
            st[x, 4], st[x + 1, 4] = T['shop_l'], T['shop_r']

    front(0, 9, 'plaster_plum', 'fascia', 'awning_burg', 'stone', (1, 7), (4,), (0, 6, 8))
    front(15, 24, 'boards', 'fascia', 'awning_spec', 'boards', (19, 23), (16, 21), (15, 21, 23))
    front(25, 32, 'wall_face', 'cornice', 'cornice', 'wall_face', (30,), (26, 28), (25, 30))
    for x in range(33, 40):          # the hotel's own corner, taller than its neighbours
        st[x, 0] = T['win_lit'] if x in (34, 38) else T['plaster']
        st[x, 1] = T['cornice']
        st[x, 2] = T['win_lit'] if x in (34, 38) else (T['win_dark'] if x == 36 else T['plaster'])
        st[x, 3] = T['cornice']
        st[x, 4] = T['win_lit'] if x in (33, 39) else T['plaster']
        st[x, 5] = T['stone']
    for x in range(10, 15):          # the lane falls away to the harbour, the sound beyond
        st[x, 2] = T['sea_a']
        st[x, 3] = T['sea_b'] if x % 2 else T['sea_a']
        st[x, 4], st[x, 5] = T['steps'], T['steps']
    return {'ground': g, 'structures': st}


LAYOUTS = {'harbour': harbour, 'shore': shore, 'town': town}


def _palette_lua():
    lines = ['local pal = Palette(%d)' % (len(PAL) + 1), 'pal:setColor(0, Color{r=0,g=0,b=0,a=0})']
    for i, name in enumerate(PAL):
        hx = PAL[name].lstrip('#')
        lines.append('pal:setColor(%d, Color{r=%d,g=%d,b=%d,a=255})' % (i + 1, int(hx[0:2], 16), int(hx[2:4], 16), int(hx[4:6], 16)))
    lines += ['spr:setPalette(pal)']
    return lines


def _run(lines):
    os.makedirs(os.path.join(ROOT, '.sandbox_data'), exist_ok=True)
    path = os.path.join(ROOT, '.sandbox_data', 'draw_scenes.lua')
    open(path, 'w').write('\n'.join(lines) + '\n')
    r = subprocess.run([ASEPRITE, '-b', '--script', path], capture_output=True, text=True)
    if r.returncode != 0 or 'error' in (r.stdout + r.stderr).lower():
        print(r.stdout, r.stderr)
        sys.exit(1)


def _guard(out, force):
    if os.path.exists(out) and not force:
        print('exists, not overwriting (use --force):', os.path.relpath(out, ROOT))
        sys.exit(1)
    os.makedirs(os.path.dirname(out), exist_ok=True)


def blank(out, w, h, layers, frames=1, force=False):
    # Drawn in RGB (the MCP's pixel tools write RGB values), with the project palette loaded for the editor;
    # `index` converts the finished source to INDEXED with an exact palette match.
    _guard(out, force)
    lines = ['local spr = Sprite(%d, %d, ColorMode.RGB)' % (w, h)] + _palette_lua()
    lines.append('spr.layers[1].name = "%s"' % layers[0])
    for ln in layers[1:]:
        lines.append('do local l = spr:newLayer(); l.name = "%s" end' % ln)
    if frames > 1:
        lines.append('for i = 2, %d do spr:newEmptyFrame() end' % frames)
    lines.append('spr.gridBounds = Rectangle(0, 0, %d, %d)' % (TILE, TILE))
    lines.append('spr:saveAs("%s")' % out)
    _run(lines)
    print('wrote', os.path.relpath(out, ROOT))


def scene(sid, force=False):
    out = os.path.join(SRC, 'scenes', 'bg_%s.aseprite' % sid)
    sheet = os.path.join(SRC, 'tiles', 'exterior.aseprite')
    if not os.path.exists(sheet):
        sys.exit('draw the tileset first: python3 tools/draw_scenes.py tileset')
    _guard(out, force)
    layout = LAYOUTS[sid]()
    tile_layers = ['ground', 'structures'] + (['tide'] if 'tide' in layout else [])
    lines = ['local sheet = app.open("%s")' % sheet,
             'local src = Image(sheet.width, sheet.height, ColorMode.RGB)',
             'src:drawSprite(sheet, 1)',
             'local spr = Sprite(640, 360, ColorMode.RGB)'] + _palette_lua()
    lines.append('spr.layers[1].name = "sky"')
    lines.append('do local l = spr:newLayer(); l.name = "far" end')
    lines.append('local ts = nil')
    lines.append('local maps = {}')
    for ln in tile_layers:
        if ln == 'tide':
            lines.append('do local l = spr:newLayer(); l.name = "low"; app.layer = l end')
        lines.append('app.command.NewLayer{ name="%s", tilemap=true, gridBounds=Rectangle(0,0,%d,%d) }' % (ln, TILE, TILE))
        lines.append('maps["%s"] = app.layer' % ln)
        # Every tilemap layer shares the first layer's tileset (the sheet, copied in order).
        lines.append('if ts == nil then ts = app.layer.tileset')
        lines.append('  for i = 0, %d do' % (len(TILES) - 1))
        lines.append('    local t = spr:newTile(ts)')
        lines.append('    local img = Image(%d, %d, ColorMode.RGB)' % (TILE, TILE))
        lines.append('    img:drawImage(src, Point(-(i %% %d) * %d, -(i // %d) * %d))' % (SHEET_COLS, TILE, SHEET_COLS, TILE))
        lines.append('    t.image = img')
        lines.append('  end')
        lines.append('else app.layer.tileset = ts end')
    lines.append('do local l = spr:newLayer(); l.name = "detail" end')
    for ln in tile_layers:
        cells = layout.get(ln, {})
        # A new TILEMAP image is not zeroed in this Aseprite build: clear it, or unset cells show garbage tiles.
        lines.append('do local m = Image(%d, %d, ColorMode.TILEMAP); m:clear(0)' % (COLS, ROWS))
        for (x, y), t in sorted(cells.items()):
            lines.append(' m:putPixel(%d, %d, %d)' % (x, y, t))
        lines.append(' spr:newCel(maps["%s"], 1, m, Point(0, 0)) end' % ln)
    lines.append('sheet:close()')
    lines.append('spr:saveAs("%s")' % out)
    _run(lines)
    print('wrote', os.path.relpath(out, ROOT))


def main():
    a = [x for x in sys.argv[1:] if x != '--force']
    force = '--force' in sys.argv
    if not a:
        sys.exit(__doc__)
    if a[0] == 'tileset':
        blank(os.path.join(SRC, 'tiles', 'exterior.aseprite'), SHEET_COLS * TILE, SHEET_ROWS * TILE, ['sheet'], force=force)
    elif a[0] == 'scene':
        scene(a[1], force)
    elif a[0] == 'prop':
        w, h = (int(v) for v in a[2].split('x'))
        blank(os.path.join(SRC, 'props', a[1] + '.aseprite'), w, h, ['art'], int(a[3]) if len(a) > 3 else 1, force)
    elif a[0] == 'icon':
        blank(os.path.join(SRC, 'icons', a[1] + '.aseprite'), 16, 16, ['art'], 1, force)
    else:
        sys.exit(__doc__)


if __name__ == '__main__':
    main()
