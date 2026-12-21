"""Bootstraps the exterior art sources in Aseprite (docs/PHASE6_PLAN.md section 3.8).

  python3 tools/draw_scenes.py tileset          art_src/tiles/exterior.aseprite: an empty 128x64 RGB sheet (project palette loaded),
                                                8x4 cells of 16x16 on layer "sheet", named in TILES below.
                                                The tiles are then drawn by hand (Aseprite MCP or the editor).
  python3 tools/draw_scenes.py scene <id>       art_src/scenes/bg_<id>.aseprite: 640x360 RGB (project palette loaded), layers
                                                sky, far (painted), ground, structures, tide (tilemap layers
                                                over a tileset copied from the sheet) and detail (painted).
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
SHEET_COLS, SHEET_ROWS = 8, 4

# Cell order on the sheet (index = row * 8 + col). Tile id in a scene tileset = index + 1 (0 is empty).
TILES = [
    'quay_a', 'quay_b', 'quay_edge', 'planks', 'cobble_a', 'cobble_b', 'kerb', 'steps',
    'sea_a', 'sea_b', 'sea_foot', 'surf', 'wet_sand', 'sand', 'shingle_a', 'shingle_b',
    'wall_top', 'wall_face', 'wall_foot', 'rail', 'cliff_top', 'cliff_a', 'cliff_b', 'rock',
    'plaster', 'stone', 'roof', 'ridge', 'win_lit', 'win_dark', 'door', 'sea_deep',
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


LAYOUTS = {'harbour': harbour}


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
