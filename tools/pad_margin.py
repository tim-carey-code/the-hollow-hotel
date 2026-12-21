"""Gives spirit sheets a 1 px transparent border in every 32x48 cell (spectral.gdshader's outer glow and
shimmer sample the neighbouring texels, so opaque pixels on a cell edge glow wrongly or get clipped).

Usage: python3 tools/pad_margin.py <id> [<id> ...]   (ids from content.json -> spirits, e.g. ambrose)
For each direction group of 4 frames (down, left, right, up) the whole group is shifted together, by the
fewest pixels needed, so the walk cycle keeps its relative motion. If a group is too big to fit with a margin,
the remaining edge pixels are erased. Then run tools/export_art.py. validate_art.py enforces the result.
"""
import os
import subprocess
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..'))
ASEPRITE = os.environ.get('ASEPRITE_CLI', os.path.join(ROOT, 'third_party', 'aseprite-install', 'bin', 'aseprite'))

LUA = r'''
local spr = app.activeSprite
local W, H = spr.width, spr.height
local groups = {{1, 4}, {5, 8}, {9, 12}, {13, 16}}
local function opaque(img, x, y) return img:getPixel(x, y) ~= 0 end   -- indexed: 0 is transparent
for _, g in ipairs(groups) do
  local minx, maxx, miny, maxy = W, -1, H, -1
  for f = g[1], g[2] do
    for _, layer in ipairs(spr.layers) do
      local cel = layer:cel(f)
      if cel then
        local img = cel.image
        for y = 0, img.height - 1 do for x = 0, img.width - 1 do
          if opaque(img, x, y) then
            local sx, sy = x + cel.position.x, y + cel.position.y
            if sx < minx then minx = sx end; if sx > maxx then maxx = sx end
            if sy < miny then miny = sy end; if sy > maxy then maxy = sy end
          end
        end end
      end
    end
  end
  local dx, dy = 0, 0
  if minx < 1 then dx = 1 - minx elseif maxx > W - 2 then dx = (W - 2) - maxx end
  if miny < 1 then dy = 1 - miny elseif maxy > H - 2 then dy = (H - 2) - maxy end
  for f = g[1], g[2] do
    for _, layer in ipairs(spr.layers) do
      local cel = layer:cel(f)
      if cel then
        local src = cel.image
        local out = Image(W, H, spr.colorMode)
        for y = 0, src.height - 1 do for x = 0, src.width - 1 do
          local v = src:getPixel(x, y)
          if v ~= 0 then
            local nx, ny = x + cel.position.x + dx, y + cel.position.y + dy
            if nx >= 1 and nx <= W - 2 and ny >= 1 and ny <= H - 2 then out:putPixel(nx, ny, v) end
          end
        end end
        cel.image = out
        cel.position = Point(0, 0)
      end
    end
  end
  print(string.format("group %d-%d shift (%d,%d)", g[1], g[2], dx, dy))
end
spr:saveAs(spr.filename)
'''


def main() -> None:
    ids = [a for a in sys.argv[1:] if not a.startswith('--')]
    if not ids:
        sys.exit(__doc__)
    lua = os.path.join(ROOT, 'build', 'pad_margin.lua')
    os.makedirs(os.path.dirname(lua), exist_ok=True)
    open(lua, 'w').write(LUA)
    for cid in ids:
        src = os.path.join(ROOT, 'art_src', 'characters', cid + '.aseprite')
        r = subprocess.run([ASEPRITE, '-b', src, '--script', lua], capture_output=True, text=True)
        print(cid, r.stdout.strip().replace('\n', '; '), r.stderr.strip())
        if r.returncode != 0:
            sys.exit(1)


if __name__ == '__main__':
    main()
