"""Shared machinery for the cast modules in tools/cast/<id>.py (Phase 6b, docs/PHASE6_PLAN.md 2.4).

A cast module paints ONE standing front-facing figure (32x48, bottom-centre feet at x=16,y=47) and ONE
64x64 bust on draw_portraits.Canvas objects; this library derives the 16 sheet frames (down/left/right/up,
4 frames each), writes INDEXED Aseprite sources and a preview PNG. Sources are bootstrapped once and then
belong to Tim: draw_cast.py refuses to overwrite an existing source unless --force.

Module contract (module-level names):
  KIND      'legs'  : two legs; walk swaps lifted foot            (LEG_Y = first leg row)
            'skirt' : long hem; walk bobs and sways the hem        (HEM_Y = first hem row)
            'float' : spirit, no feet; float bob, hem/wisp drifts  (WISP_Y = first wisp row)
  BACK      palette colour used for the back of the head in the 'up' view
  HEAD_Y    last row of the head (rows <= HEAD_Y get the face replaced by BACK in the 'up' view)
  def down(c)      paint the figure onto Canvas c (32x48)
  def portrait(c)  paint the bust onto Canvas c (64x64)
  optional  def side(c)  paint a RIGHT-facing profile; default is the mirrored down view for left/right
  optional  def side_frames()  4 RIGHT-facing pixel dicts (use when side()'s automatic walk looks wrong)
  optional  def back(c)  paint the back view; default derives it from down()
  optional  def frames()  return all 16 pixel dicts yourself ({(x, y): (colour, layer)}); then KIND/BACK/HEAD_Y are unused
  portrait is optional (Pip has none)
Layers per pixel: body, outfit, hair, headwear, prop (draw_portraits.Canvas calls take layer=...).
"""
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(__file__))
from pixel import PAL, Img
from draw_portraits import Canvas, ASEPRITE, ROOT, PAL_INDEX

LAYERS = ['body', 'outfit', 'hair', 'headwear', 'prop']
W, H = 32, 48
FACE_COLS = {'skin', 'skin_dark', 'parchment', 'parch_dark', 'white', 'black', 'burg_dark', 'burgundy', 'candle_dark'}


def new_fig():
    return Canvas(W, H)


def _mirror(px):
    return {(W - 1 - x, y): v for (x, y), v in px.items()}


def _default_back(px, mod):
    out = {}
    for (x, y), (col, layer) in px.items():
        if y <= mod.HEAD_Y and layer in ('body', 'prop') and col in FACE_COLS:
            out[(x, y)] = (mod.BACK, 'hair')
        else:
            out[(x, y)] = (col, layer)
    return out


def _walk(px, mod, f):
    """Frame f (0..3) of the walk cycle from the idle pixels."""
    if f in (0, 2):
        return dict(px)
    out = {}
    kind = mod.KIND
    if kind == 'legs':
        ly = mod.LEG_Y
        lift = 'L' if f == 1 else 'R'
        for (x, y), v in px.items():
            ny, nx = y, x
            if y < ly:
                ny = y + 1 if False else y            # torso stays; the bob is the lifted foot
            else:
                left = x < 16
                if (lift == 'L') == left and y >= H - 4:
                    ny = y - 2                          # the lifted foot
                    if ny < ly:
                        ny = ly
            out[(nx, ny)] = v
        return out
    if kind == 'skirt':
        hy = mod.HEM_Y
        for (x, y), v in px.items():
            nx = x + (1 if f == 1 else -1) if y >= hy + 2 else x
            ny = y - 1 if y < hy else y
            if 0 <= nx < W:
                out[(nx, ny)] = v
                if y == hy - 1:
                    out[(nx, y)] = v            # keep the skirt closed under the bobbed torso
        return out
    # float: whole figure rises a pixel, the wisp drifts sideways
    wy = mod.WISP_Y
    for (x, y), v in px.items():
        nx = x + (1 if f == 1 else -1) if y >= wy else x
        ny = y - 1
        if 0 <= nx < W and ny >= 0:
            out[(nx, ny)] = v
    return out


def derive_frames(mod):
    if hasattr(mod, 'frames'):
        return mod.frames()      # custom 16 frames (Pip the cat, the Hollow)
    c = new_fig()
    mod.down(c)
    down = c.px
    side = down
    mirror_side = True
    if hasattr(mod, 'side'):
        s = new_fig()
        mod.side(s)
        side = s.px
        mirror_side = False
    if hasattr(mod, 'back'):
        b = new_fig()
        mod.back(b)
        back = b.px
    else:
        back = _default_back(down, mod)
    walks = lambda base: [_walk(base, mod, f) for f in range(4)]
    d = walks(down)
    if hasattr(mod, 'side_frames'):   # 4 hand-drawn right-facing frames: idle, stride, idle, other stride
        side, mirror_side = None, False
        right = mod.side_frames()
    else:
        right = walks(side)
    left = [_mirror(g) for g in right] if not mirror_side else [_mirror(g) for g in d]
    if mirror_side:
        right = d
    u = walks(back)
    return d + left + right + u


def _lua_header(w, h, nframes):
    lines = ['local spr = Sprite(%d, %d, ColorMode.INDEXED)' % (w, h)]
    lines.append('local pal = Palette(%d)' % (len(PAL) + 1))
    lines.append('pal:setColor(0, Color{r=0,g=0,b=0,a=0})')
    for name, i in PAL_INDEX.items():
        hx = PAL[name].lstrip('#')
        lines.append('pal:setColor(%d, Color{r=%d,g=%d,b=%d,a=255})' % (i, int(hx[0:2], 16), int(hx[2:4], 16), int(hx[4:6], 16)))
    lines.append('spr:setPalette(pal)')
    lines.append('spr.transparentColor = 0')
    if nframes > 1:
        lines.append('for i = 2, %d do spr:newEmptyFrame() end' % nframes)
    lines.append('local layers = {}')
    for i, ln in enumerate(LAYERS):
        if i == 0:
            lines.append('layers["body"] = spr.layers[1]; spr.layers[1].name = "body"')
        else:
            lines.append('layers["%s"] = spr:newLayer(); layers["%s"].name = "%s"' % (ln, ln, ln))
    lines.append('local function put(layer, frame, pts)')
    lines.append('  local img = Image(%d, %d, ColorMode.INDEXED)' % (w, h))
    lines.append('  for _, p in ipairs(pts) do img:putPixel(p[1], p[2], p[3]) end')
    lines.append('  spr:newCel(layers[layer], frame, img, Point(0, 0))')
    lines.append('end')
    return lines


def _put_lines(px, fi):
    out = []
    for ln in LAYERS:
        pts = ['{%d,%d,%d}' % (x, y, PAL_INDEX[col]) for (x, y), (col, layer) in sorted(px.items())
               if layer == ln and 0 <= x < 10000]
        if pts:
            out.append('put("%s", %d, {%s})' % (ln, fi, ','.join(pts)))
    return out


def _run_lua(lines, out):
    lines.append('spr:saveAs("%s")' % out)
    with tempfile.NamedTemporaryFile('w', suffix='.lua', delete=False) as f:
        f.write('\n'.join(lines) + '\n')
        path = f.name
    r = subprocess.run([ASEPRITE, '-b', '--script', path], capture_output=True, text=True)
    os.unlink(path)
    if r.returncode != 0 or not os.path.exists(out):
        raise SystemExit('aseprite failed for %s: %s %s' % (out, r.stdout, r.stderr))


def write_character(frames, out):
    lines = _lua_header(W, H, 16)
    for fi, px in enumerate(frames, 1):
        px = {k: v for k, v in px.items() if 0 <= k[0] < W and 0 <= k[1] < H}
        lines += _put_lines(px, fi)
    for name, a, b in (('down', 1, 4), ('left', 5, 8), ('right', 9, 12), ('up', 13, 16)):
        lines.append('do local t = spr:newTag(%d, %d); t.name = "%s" end' % (a, b, name))
    _run_lua(lines, out)


def write_portrait(canvas, out):
    lines = _lua_header(64, 64, 1)
    lines += _put_lines(canvas.px, 1)
    _run_lua(lines, out)


def preview(frames, portrait, path, mod):
    """4x contact sheet: 16 frames (4 rows of 4) on the lobby floor tone, the black silhouette of down-idle, the portrait."""
    S = 3
    pad = 4
    cw, ch = W + pad, H + pad
    width = 4 * cw * S + 8 + 64 * S + 8 + 40 * S
    height = max(4 * ch * S, 64 * S + 8)
    img = Img(width, height)
    img.rect(0, 0, width, height, 'fog_dark')
    def blit(px, ox, oy, flat=None):
        for (x, y), (col, layer) in px.items():
            if 0 <= x < W and 0 <= y < H or flat == 'p':
                r, g, b = int(PAL[col][1:3], 16), int(PAL[col][3:5], 16), int(PAL[col][5:7], 16)
                for dy in range(S):
                    for dx in range(S):
                        img.px(ox + x * S + dx, oy + y * S + dy, (r, g, b, 255))
    for i, fr in enumerate(frames):
        blit(fr, (i % 4) * cw * S + pad, (i // 4) * ch * S + pad)
    blit(portrait.px, 4 * cw * S + 8, 4, 'p')
    sil = {k: ('black', 'body') for k in frames[0]}
    blit(sil, 4 * cw * S + 8 + 64 * S + 8, 4)
    img.save(path)


def load(cid):
    import importlib
    return importlib.import_module('cast.' + cid)
