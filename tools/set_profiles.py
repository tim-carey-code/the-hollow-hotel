"""Writes ONLY the left/right walk frames (sheet frames 5-12) of existing character sources.

Unlike `draw_cast.py --force`, the down/up frames, portraits and any hand edits to them are left alone.
The profiles come from tools/cast/<id>.py (side(), side_frames() or frames()) or, for the style-board
trio, tools/draw_chars.py SIDE. Left is the mirror of right.

Usage: python3 tools/set_profiles.py <id> [...]            write the frames, then run tools/export_art.py
       python3 tools/set_profiles.py --preview <id> [...]  only write .sandbox_data/cast/prof_<id>.png
                                                           (rows down, left, right, up; 4x; nothing else touched)
"""
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cast_lib as L
import draw_chars as D
from pixel import PAL, Img

OUT = os.path.join(L.ROOT, '.sandbox_data', 'cast')


def frames_of(cid):
    """16 frames as {(x, y): (palette name, layer)}."""
    if cid in D.CAST:
        _, down, legend, layer_of, walk, back = D.CAST[cid]()
        grids = D.build_frames(down, walk, back, D.SIDE.get(cid))
        return [{(x, y): (legend[c], layer_of[c]) for y, r in enumerate(g) for x, c in enumerate(r) if c != '.'}
                for g in grids]
    return L.derive_frames(L.load(cid))


def preview(cid, frames):
    S, cw, ch = 4, 34, 50
    img = Img(4 * cw * S, 4 * ch * S)
    img.rect(0, 0, img.w, img.h, 'fog_dark') if hasattr(img, 'w') else img.rect(0, 0, 4 * cw * S, 4 * ch * S, 'fog_dark')
    for i, px in enumerate(frames):
        ox, oy = (i % 4) * cw * S + S, (i // 4) * ch * S + S
        for (x, y), (col, _) in px.items():
            if 0 <= x < L.W and 0 <= y < L.H:
                img.rect(ox + x * S, oy + y * S, S, S, col)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, 'prof_%s.png' % cid)
    img.save(path)
    return path


def apply(cid, frames):
    path = os.path.join(L.ROOT, 'art_src', 'characters', cid + '.aseprite')
    lines = ['local spr = app.open("%s")' % path,
             'assert(spr.colorMode == ColorMode.INDEXED and #spr.frames == 16)',
             'local layers = {}',
             'for _, l in ipairs(spr.layers) do layers[l.name] = l end',
             'for f = 5, 12 do for _, l in ipairs(spr.layers) do if l:cel(f) then spr:deleteCel(l, f) end end end',
             'local function put(layer, frame, pts)',
             '  local img = Image(%d, %d, ColorMode.INDEXED)' % (L.W, L.H),
             '  for _, p in ipairs(pts) do img:putPixel(p[1], p[2], p[3]) end',
             '  spr:newCel(layers[layer], frame, img, Point(0, 0))',
             'end']
    for fi in range(5, 13):
        px = {k: v for k, v in frames[fi - 1].items() if 0 <= k[0] < L.W and 0 <= k[1] < L.H}
        lines += L._put_lines(px, fi)
    lines.append('spr:saveAs(spr.filename); print("saved")')
    with tempfile.NamedTemporaryFile('w', suffix='.lua', delete=False) as f:
        f.write('\n'.join(lines) + '\n')
    r = subprocess.run([D.ASEPRITE, '-b', '--script', f.name], capture_output=True, text=True)
    os.unlink(f.name)
    if 'saved' not in r.stdout:
        raise SystemExit('aseprite failed for %s: %s %s' % (cid, r.stdout, r.stderr))


def main():
    pv = '--preview' in sys.argv
    for cid in [a for a in sys.argv[1:] if not a.startswith('--')]:
        frames = frames_of(cid)
        if pv:
            print(preview(cid, frames))
        else:
            apply(cid, frames)
            print('set profiles', cid)


if __name__ == '__main__':
    main()
