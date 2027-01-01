"""Generates all Hollow Hotel pixel art (draft source) into assets/art. Run: python3 tools/gen_art.py"""
import json, os, subprocess, sys
from functools import lru_cache
sys.path.insert(0, os.path.dirname(__file__))
from pixel import Img, rgb, rng

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'art')
MANIFEST = os.path.join(os.path.dirname(__file__), '..', 'assets', 'art_manifest.json')
os.makedirs(OUT, exist_ok=True)

# Assets drawn in Aseprite (art_src/, recorded in the manifest) are never overwritten here.
_DRAWN = {}
if os.path.exists(MANIFEST):
    _DRAWN = {k for k, v in json.load(open(MANIFEST)).items() if v.get('source') == 'aseprite'}

def save(img, name):
    if name + '.png' in _DRAWN:
        return  # drawn art: exported by tools/export_art.py, not generated
    img.save(os.path.join(OUT, name + '.png'))

# ---------------- backgrounds (640x360) ----------------
@lru_cache(maxsize=None)
def kit(x, y, w, h, recolor=(), flip=False):
    """Crop the checked-in, indexed Aseprite atlas; recolor only named palette swatches."""
    raw = kit_pixels()
    table = {rgb(old): rgb(new) for old, new in recolor}
    out = Img(w, h)
    for yy in range(h):
        for xx in range(w):
            i = ((y + yy) * 64 + x + xx) * 4
            color = tuple(raw[i:i + 4])
            out.px(w - 1 - xx if flip else xx, yy, table.get(color, color))
    return out


@lru_cache(maxsize=1)
def kit_pixels():
    atlas = os.path.join(OUT, '../../art_src/interior_kit.png')
    raw = subprocess.check_output(['ffmpeg', '-v', 'error', '-i', atlas,
                                   '-frames:v', '1', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-'])
    if len(raw) != 64 * 64 * 4:
        raise ValueError('Interior kit must be 64×64')
    return raw


def planks(im, y0, y1, seed, base='wood', dark='wood_dark', light='wood_light'):
    r = rng(seed)
    tile = kit(32, 16, 16, 16, (('wood', base), ('wood_dark', dark), ('wood_light', light)))
    row = 0
    for y in range(y0, y1, 16):
        off = r.randrange(0, 64)
        for x in range(-(off % 16), 640, 16):
            im.blit(tile, x, y)
        for x in range(-off, 640, 64 + (row % 3) * 16):
            im.rect(x, y, 1, 16, dark)
        row += 1

def window(im, x, y, w, h, sky='fog_dark'):
    im.rect(x - 3, y - 3, w + 6, h + 6, 'wood_dark')
    im.rect(x, y, w, h, sky)
    r = rng(x)
    for i in range(w // 3):
        sx = x + r.randrange(w); sy = y + r.randrange(h - 8)
        for k in range(6):
            im.px(sx - k // 3, sy + k, 'fog_light')
    im.rect(x + w // 2 - 1, y, 2, h, 'wood_dark')
    im.rect(x, y + h // 2 - 1, w, 2, 'wood_dark')
    im.rect(x - 4, y + h + 3, w + 8, 3, 'wood_light')
    im.rect(x - 4, y - 4, w + 8, 2, 'candle_dark')
    im.blit(kit(16, 32, 8, 16), x - 3, y - 2)
    im.blit(kit(16, 32, 8, 16, flip=True), x + w - 5, y - 2)

def wall(im, base, light, motif=0, timber=()):
    paper = kit(16 * motif, 0, 16, 16, (('shadow', base), ('wood_dark', base),
                                       ('wood_light', light), ('parchment', light)))
    for x in range(0, 640, 16):
        for y in range(0, 66, 16):
            im.blit(paper, x, y)
        im.blit(kit(0, 16, 16, 8, timber), x, 0)
        im.blit(kit(0, 16, 16, 8, timber), x, 66)
        im.blit(kit(16, 16, 16, 16, timber), x, 74)
    im.rect(0, 90, 640, 6, 'wood_dark')
    im.rect(0, 92, 640, 4, 'wood_dark')

def rug(im, x, y, w, h, base='burgundy', edge='candle_dark', dark='burg_dark'):
    im.rect(x, y, w, h, base)
    im.frame(x, y, w, h, edge); im.frame(x + 4, y + 4, w - 8, h - 8, edge)
    tile = kit(0, 32, 16, 16, (('wood_dark', dark), ('wood_light', dark), ('candle_dark', edge)))
    for yy in range(y + 8, y + h - 23, 24):
        for xx in range(x + 8 + (yy // 24 % 2) * 8, x + w - 23, 24):
            im.blit(tile, xx, yy)

def finish_floor(im):
    im.rect(0, 330, 640, 30, 'shadow')
    im.rect(0, 326, 640, 4, 'wood_dark')

def bg_lobby():
    im = Img(640, 360); wall(im, 'plum', 'plum_light'); planks(im, 96, 330, 1); finish_floor(im)
    rug(im, 200, 170, 240, 120)
    window(im, 284, 14, 72, 44)
    return im

def bg_room(seed=2, base='plum_dark', paper='plum', motif=0, carpet='plum', memory=False):
    im = Img(640, 360); wall(im, base, paper, motif); planks(im, 96, 330, seed); finish_floor(im)
    rug(im, 170, 150, 220, 130, carpet, 'spec_dark' if memory else 'candle_dark', base)
    window(im, 548, 14, 56, 44)
    return im

def bg_owner():
    im = Img(640, 360); wall(im, 'plum_dark', 'burg_dark', 3); planks(im, 96, 330, 3); finish_floor(im)
    rug(im, 200, 150, 200, 140, 'burg_dark', 'candle', 'burgundy')
    for sx in range(150, 400, 62):               # bookshelf on wall
        im.rect(sx, 14, 58, 54, 'wood_dark'); im.frame(sx, 14, 58, 54, 'wood')
        for ry in (28, 44, 60):
            im.rect(sx + 2, ry, 54, 2, 'wood_light')
        r = rng(sx)
        for ry in (16, 32, 48):
            bx = sx + 3
            while bx < sx + 54:
                bw = r.randrange(3, 6)
                im.rect(bx, ry, bw, 12, r.choice(['burgundy', 'fog', 'plum_light', 'candle_dark', 'spec_dark']))
                bx += bw + 1
    window(im, 530, 14, 60, 44)
    return im

# ---------------- props ----------------
def door(variant):
    im = Img(36, 62)
    base, dk = ('wood', 'wood_dark')
    if variant == 'locked': base, dk = ('fog_dark', 'black')
    if variant == 'stair': base, dk = ('shadow', 'black')
    im.rect(0, 0, 36, 62, 'wood_dark'); im.rect(3, 3, 30, 59, base)
    im.frame(6, 7, 24, 22, dk); im.frame(6, 33, 24, 26, dk)
    im.rect(7, 8, 22, 20, base); im.rect(7, 34, 22, 24, base)
    if variant == 'normal': im.px(27, 36, 'candle'); im.rect(26, 35, 3, 3, 'candle_dark'); im.px(27, 36, 'candle')
    if variant == 'locked':
        for i in range(30):
            im.px(4 + i, 12 + i, 'wood_light'); im.px(5 + i, 12 + i, 'wood')
            im.px(33 - i, 12 + i, 'wood_light'); im.px(32 - i, 12 + i, 'wood')
        im.rect(14, 4, 8, 3, 'candle_dark')
    if variant == 'stair':
        for k in range(8): im.px(10 + k * 2, 10 + (k * 7) % 46, 'spectral'); im.px(11 + k * 2, 11 + (k * 7) % 46, 'spec_dark')
        im.rect(17, 30, 2, 8, 'spectral')
    return im

def shelf():
    im = Img(44, 52); im.rect(2, 20, 40, 3, 'wood_light'); im.rect(2, 23, 40, 2, 'wood_dark')
    im.rect(2, 36, 40, 3, 'wood_light'); im.rect(2, 39, 40, 2, 'wood_dark')
    im.rect(4, 41, 3, 11, 'wood_dark'); im.rect(37, 41, 3, 11, 'wood_dark')
    for x in (6, 14, 24, 32):
        im.rect(x, 6, 5, 14, 'parchment'); im.rect(x, 6, 5, 2, 'parch_dark'); im.rect(x + 2, 2, 1, 4, 'candle'); im.px(x + 2, 1, 'candle_dark')
    for x in (10, 20, 30):
        im.rect(x, 24, 5, 12, 'parch_dark'); im.rect(x + 2, 20, 1, 4, 'candle_dark')
    return im

def kettle():
    im = Img(32, 38); im.rect(2, 22, 28, 3, 'wood_light'); im.rect(4, 25, 3, 13, 'wood_dark'); im.rect(25, 25, 3, 13, 'wood_dark')
    im.rect(8, 10, 16, 12, 'fog_light'); im.rect(8, 10, 16, 2, 'fog'); im.rect(24, 14, 5, 2, 'fog_light'); im.rect(4, 14, 4, 2, 'fog')
    im.rect(13, 7, 6, 3, 'fog'); im.px(16, 4, 'parchment'); im.px(15, 2, 'parch_dark'); im.px(17, 0, 'parch_dark')
    return im

def wallpaper(variant):
    im = Img(52, 42)
    im.rect(0, 0, 52, 42, 'plum')
    for x in range(0, 52, 8): im.rect(x, 0, 2, 42, 'plum_light')
    pts = [(6, 6), (46, 4), (48, 36), (4, 38)]
    im.rect(8, 6, 38, 32, 'parch_dark')
    for y in range(6, 38, 4): im.rect(8, y, 38, 1, 'wood_dark')    # exposed lath
    im.rect(6, 4, 4, 8, 'plum_light'); im.rect(44, 28, 6, 10, 'plum_light')   # curling edges
    if variant == 'photo':
        im.rect(18, 10, 18, 22, 'parchment'); im.frame(18, 10, 18, 22, 'parch_dark'); im.rect(21, 13, 12, 14, 'fog_light'); im.rect(25, 19, 6, 4, 'spectral')
    elif variant == 'empty':
        im.rect(18, 10, 18, 22, 'wood_dark')
    return im

def desk():
    im = Img(114, 42); im.rect(0, 14, 114, 8, 'burg_dark'); im.rect(0, 14, 114, 2, 'burgundy'); im.rect(2, 22, 110, 20, 'burgundy')
    im.rect(2, 22, 110, 2, 'burg_dark'); im.frame(8, 27, 46, 12, 'burg_dark'); im.frame(60, 27, 46, 12, 'burg_dark')
    im.rect(29, 31, 4, 2, 'candle'); im.rect(81, 31, 4, 2, 'candle')
    im.rect(20, 8, 10, 6, 'candle_dark'); im.rect(23, 5, 4, 3, 'candle'); im.px(25, 4, 'candle')   # bell
    im.rect(70, 9, 22, 5, 'parchment')                                                           # papers
    return im

def lectern():
    im = Img(26, 40); im.rect(11, 18, 4, 22, 'wood_dark'); im.rect(5, 36, 16, 4, 'wood_dark')
    im.rect(2, 10, 22, 10, 'wood'); im.rect(3, 6, 20, 8, 'parchment'); im.rect(12, 6, 1, 8, 'parch_dark')
    for y in (8, 10, 12): im.rect(5, y, 6, 1, 'plum_light'); im.rect(15, y, 6, 1, 'plum_light')
    return im

def bed(variant):
    w, h = 96, 66
    im = Img(w, h)
    brass = variant == 'brass'
    frame, hi = ('candle_dark', 'candle') if brass else ('wood_dark', 'wood')
    old = variant == 'old'
    sheet = 'fog_light' if old else 'parchment'
    blanket = {'plain': 'fog', 'quilt': 'plum', 'brass': 'burgundy', 'old': 'fog_dark', 'owner': 'plum', 'velvet': 'burg_dark'}.get(variant, 'fog')
    im.rect(0, 0, 96, 14, frame); im.rect(0, 0, 96, 2, hi)
    if brass:
        for x in range(4, 92, 8): im.rect(x, 2, 2, 12, hi)
    im.rect(2, 14, 92, 46, sheet); im.rect(2, 30, 92, 30, blanket); im.rect(2, 30, 92, 2, 'black' if old else 'plum_dark')
    im.rect(10, 16, 30, 12, sheet if variant != 'owner' else 'parchment'); im.frame(10, 16, 30, 12, 'parch_dark')
    im.rect(56, 16, 30, 12, sheet); im.frame(56, 16, 30, 12, 'parch_dark')
    if variant == 'velvet':
        for x in range(4, 92, 6): im.rect(x, 33, 2, 24, 'burgundy')
    if variant == 'quilt':
        for x in range(4, 94, 12):
            for y in range(34, 58, 8): im.rect(x, y, 6, 4, 'candle_dark'); im.rect(x + 6, y + 4, 6, 4, 'burgundy')
    im.rect(0, 60, 96, 6, frame); im.rect(0, 60, 96, 1, hi)
    return im

def bedside(photo):
    im = Img(32, 36); im.rect(1, 8, 30, 4, 'wood_light'); im.rect(2, 12, 28, 22, 'wood'); im.frame(5, 16, 22, 12, 'wood_dark')
    im.rect(14, 21, 4, 2, 'candle'); im.rect(3, 34, 4, 2, 'wood_dark'); im.rect(25, 34, 4, 2, 'wood_dark')
    if photo:
        im.rect(11, 0, 11, 9, 'candle_dark'); im.rect(12, 1, 9, 7, 'parchment'); im.rect(14, 3, 5, 4, 'fog_light'); im.px(16, 2, 'spectral')
    return im

def lamp(variant):
    im = Img(24, 44); im.rect(10, 18, 4, 22, 'wood_dark'); im.rect(5, 40, 14, 4, 'wood_dark')
    if variant == 'oil_lamp':
        im.rect(7, 10, 10, 10, 'fog_light'); im.rect(9, 6, 6, 4, 'fog'); im.rect(10, 4, 4, 3, 'candle')
    elif variant == 'antique_lamp':
        im.rect(6, 12, 12, 8, 'candle_dark'); im.rect(8, 6, 8, 6, 'spectral'); im.rect(9, 7, 6, 4, 'candle'); im.rect(11, 3, 2, 3, 'candle_dark')
    elif variant == 'candle_lamp':
        im.rect(4, 17, 16, 2, 'candle_dark')
        for x in (5, 11, 17): im.rect(x, 9, 3, 8, 'parchment'); im.rect(x + 1, 5, 1, 4, 'candle')
    else:
        im.rect(3, 6, 18, 11, 'candle_dark'); im.rect(3, 6, 18, 2, 'candle'); im.rect(5, 17, 14, 2, 'parch_dark')
    return im

def picture(variant):
    im = Img(52, 36)
    if variant == 'blank_wall':
        im.rect(8, 4, 36, 28, 'plum_light'); im.rect(10, 6, 32, 24, 'plum'); im.rect(25, 2, 2, 3, 'candle_dark')
        return im
    fr = 'candle_dark' if variant == 'gilded_mirror' else 'wood_dark'
    im.rect(4, 2, 44, 32, fr); im.frame(4, 2, 44, 32, 'candle' if variant == 'gilded_mirror' else 'wood')
    if variant == 'old_portrait':
        im.rect(7, 5, 38, 26, 'black'); im.rect(20, 9, 12, 14, 'skin_dark'); im.rect(18, 7, 16, 6, 'wood_dark'); im.rect(16, 22, 20, 8, 'plum_dark'); im.rect(22, 14, 2, 2, 'black'); im.rect(28, 14, 2, 2, 'black')
    elif variant == 'seascape':
        im.rect(7, 5, 38, 26, 'fog_light'); im.rect(7, 19, 38, 12, 'fog'); im.rect(30, 8, 8, 8, 'candle')
        for x in range(8, 44, 6): im.rect(x, 22 + (x % 4), 4, 1, 'spec_dark')
        im.rect(14, 14, 2, 8, 'wood_dark'); im.rect(12, 14, 6, 2, 'parchment')
    elif variant == 'ivy_photograph':
        im.rect(7, 5, 38, 26, 'fog_light'); im.rect(9, 7, 34, 22, 'parch_dark')
        im.rect(13, 11, 10, 12, 'plum_dark'); im.rect(16, 12, 4, 4, 'parchment'); im.rect(14, 17, 8, 6, 'plum')
        im.rect(27, 10, 12, 14, 'plum_dark'); im.rect(31, 11, 4, 4, 'parchment'); im.rect(29, 16, 9, 8, 'plum')
        im.rect(13, 23, 24, 2, 'black'); im.rect(36, 11, 2, 10, 'candle')
    elif variant == 'ferry_timetable':
        im.rect(7, 5, 38, 26, 'parchment'); im.rect(9, 7, 34, 2, 'black')
        for y in (11, 15, 19, 23, 27):
            im.rect(10, y, 32, 1, 'parch_dark')
        im.rect(14, 9, 2, 20, 'parch_dark'); im.rect(30, 9, 2, 20, 'parch_dark')
        im.rect(21, 9, 1, 20, 'parch_dark'); im.rect(18, 12, 5, 2, 'burgundy'); im.rect(33, 16, 3, 2, 'burgundy')
    else:
        im.rect(7, 5, 38, 26, 'fog_light'); im.rect(10, 8, 12, 4, 'spectral'); im.rect(30, 22, 10, 3, 'spec_dark')
    return im

def mirror():
    im = Img(32, 44); im.rect(4, 2, 24, 40, 'candle_dark'); im.rect(6, 4, 20, 36, 'fog_light')
    im.rect(8, 6, 6, 16, 'spec_dark'); im.rect(9, 6, 2, 10, 'spectral'); im.rect(12, 38, 8, 6, 'candle_dark')
    return im

def tray(stocked):
    im = Img(38, 30); im.rect(2, 18, 34, 3, 'wood_light'); im.rect(4, 21, 3, 9, 'wood_dark'); im.rect(31, 21, 3, 9, 'wood_dark')
    im.rect(4, 14, 30, 4, 'fog_light'); im.frame(4, 14, 30, 4, 'fog')
    if stocked:
        for i in range(4): im.rect(6, 6 + i * 2, 12, 2, 'parchment'); im.rect(6, 6 + i * 2, 12, 1, 'white')
        im.rect(22, 8, 8, 6, 'spectral'); im.rect(22, 8, 8, 1, 'spec_dark')
    return im

def fireplace(frame):
    im = Img(78, 58); im.rect(0, 0, 78, 10, 'wood'); im.rect(0, 0, 78, 2, 'wood_light')
    im.rect(4, 10, 70, 48, 'fog'); im.rect(14, 18, 50, 40, 'black')
    for y in range(12, 58, 8):
        for x in range(4 if (y // 8) % 2 else 10, 74, 12): im.rect(x, y, 10, 1, 'fog_dark')
    im.rect(24, 50, 30, 5, 'wood_dark')
    fh = 14 + 3 * frame
    im.rect(30, 50 - fh, 18, fh, 'burgundy'); im.rect(33, 52 - fh, 12, fh - 2, 'candle_dark'); im.rect(36, 50 - fh // 2, 6, fh // 2, 'candle')
    return im

def letter_desk():
    im = Img(32, 36); im.rect(1, 8, 30, 4, 'fog_light'); im.rect(2, 12, 28, 22, 'fog'); im.frame(5, 16, 22, 12, 'fog_dark')
    im.rect(8, 2, 16, 8, 'parchment'); im.frame(8, 2, 16, 8, 'parch_dark'); im.rect(10, 4, 8, 1, 'plum_light'); im.rect(10, 6, 12, 1, 'plum_light')
    return im

# ---------------- characters (32x48 frames, 4 anim x 4 dir) ----------------

# ---------------- Phase 4: town, shops, corridor ----------------
def bg_town():
    im = Img(640, 360)
    im.rect(0, 0, 640, 96, 'fog_dark')
    # the gap between the houses: the lane falls away to the harbour, the sound grey beyond (6c: an island)
    im.rect(160, 40, 72, 56, 'fog'); im.rect(160, 40, 72, 1, 'fog_light')
    for y in range(44, 70, 5):
        for x in range(160 + (y * 7) % 13, 232, 13): im.rect(x, y, 5, 1, 'fog_light')
    im.rect(176, 30, 30, 8, 'fog_dark'); im.rect(186, 26, 8, 4, 'fog_dark')            # the mainland, far off
    for k in range(26):                                                                   # the lane, steps going down
        y = 70 + k
        w = 30 + k
        im.rect(196 - w // 2, y, w, 1, 'fog_dark' if k % 4 else 'shadow')
    im.rect(220, 48, 3, 22, 'wood_dark'); im.rect(222, 60, 2, 10, 'wood_dark')           # a mast below the quay
    for i, (x, w, col, lit) in enumerate([(0, 120, 'plum_dark', 'candle'), (120, 40, 'fog', 'candle_dark'), (232, 18, 'fog', 'candle_dark'), (250, 150, 'wood_dark', 'candle'), (400, 110, 'fog', 'candle_dark'), (510, 130, 'plum_dark', 'candle')]):
        im.rect(x, 8, w, 88, col); im.rect(x, 8, w, 3, 'shadow')
        for wx in range(x + 12, x + w - 16, 30):
            im.rect(wx, 22, 12, 16, 'shadow'); im.rect(wx + 1, 23, 10, 14, lit if (wx // 30 + i) % 3 else 'fog_dark')
    for x in (0, 120, 250, 400, 510):                                                    # slate roofs, salt-streaked
        im.rect(x, 8, 4, 88, 'shadow')
    im.rect(0, 92, 640, 4, 'wood_dark')
    r = rng(41)
    im.rect(0, 96, 640, 234, 'fog')
    for y in range(96, 330, 12):
        off = (y // 12 % 2) * 10
        for x in range(-off, 640, 20):
            im.rect(x, y, 19, 11, 'fog' if (x + y) % 3 else 'fog_dark')
            if r.random() < .15: im.px(x + 4, y + 4, 'fog_light')
    im.rect(250, 190, 140, 60, 'fog_dark'); im.frame(250, 190, 140, 60, 'fog_light')   # square paving
    finish_floor(im)
    return im

def harbour_sign():
    im = Img(34, 36)
    im.rect(15, 8, 4, 28, 'wood_dark'); im.rect(15, 8, 1, 28, 'wood')
    im.rect(2, 4, 30, 10, 'wood'); im.rect(2, 4, 30, 1, 'wood_light'); im.rect(2, 13, 30, 1, 'wood_dark')
    im.rect(28, 6, 4, 6, 'wood'); im.px(33, 8, 'wood')
    for x in range(5, 26, 3): im.rect(x, 8, 2, 2, 'parchment')
    im.rect(4, 20, 10, 3, 'spec_dark'); im.rect(6, 19, 6, 1, 'spectral')                  # a painted wave
    return im

def bg_shop(wall_a, wall_b, floor_seed, rug_col):
    im = Img(640, 360); wall(im, wall_a, wall_b, floor_seed % 4); planks(im, 96, 330, floor_seed); finish_floor(im)
    rug(im, 200, 160, 240, 110, rug_col, 'candle_dark', 'plum_dark')
    window(im, 90, 14, 56, 44)
    return im

def bg_corridor():
    im = Img(640, 360); wall(im, 'shadow', 'fog_dark', 3)
    planks(im, 96, 330, 9, 'wood_dark', 'black', 'wood'); finish_floor(im)
    im.rect(0, 190, 640, 60, 'burg_dark'); im.rect(0, 190, 640, 2, 'candle_dark'); im.rect(0, 248, 640, 2, 'candle_dark')
    for x in range(0, 640, 16): im.px(x, 220, 'burgundy'); im.px(x + 8, 210, 'burgundy')
    return im

def lamp_post():
    im = Img(26, 82); im.rect(11, 14, 4, 64, 'fog_dark'); im.rect(7, 76, 12, 6, 'fog_dark')
    im.rect(5, 2, 16, 14, 'fog_light'); im.rect(7, 4, 12, 10, 'candle'); im.rect(5, 0, 16, 3, 'fog_dark')
    return im

def cupboard():
    im = Img(28, 54); im.rect(0, 0, 28, 54, 'wood_dark'); im.rect(2, 2, 24, 50, 'wood')
    im.rect(4, 5, 20, 20, 'wood_dark'); im.rect(5, 6, 18, 18, 'wood'); im.rect(4, 29, 20, 21, 'wood_dark'); im.rect(5, 30, 18, 19, 'wood')
    im.rect(21, 28, 3, 3, 'candle_dark'); im.rect(2, 52, 24, 2, 'shadow')
    return im

def counter():
    im = Img(110, 42); im.rect(0, 10, 110, 8, 'wood_light'); im.rect(0, 10, 110, 2, 'parchment')
    im.rect(2, 18, 106, 24, 'wood'); im.rect(2, 18, 106, 2, 'wood_dark')
    for x in range(8, 104, 24): im.frame(x, 23, 20, 14, 'wood_dark')
    im.rect(14, 3, 14, 7, 'parchment'); im.rect(14, 3, 14, 2, 'parch_dark')   # pastries
    im.rect(34, 1, 10, 9, 'fog_light'); im.rect(36, 3, 6, 5, 'spectral')       # a cup
    return im

def sketch():
    im = Img(36, 30); im.rect(0, 0, 36, 30, 'wood_dark'); im.rect(2, 2, 32, 26, 'parchment')
    for y in range(6, 24, 4): im.rect(6, y, 24, 1, 'parch_dark')
    im.rect(10, 8, 2, 14, 'wood_dark'); im.rect(10, 8, 14, 2, 'wood_dark'); im.rect(22, 8, 2, 8, 'wood_dark')
    return im

def anvil_bench():
    im = Img(90, 40); im.rect(0, 12, 90, 6, 'wood_light'); im.rect(2, 18, 86, 22, 'wood_dark')
    im.rect(8, 4, 16, 8, 'fog_light'); im.rect(10, 2, 12, 3, 'fog'); im.rect(40, 6, 22, 6, 'fog'); im.rect(44, 3, 4, 3, 'candle_dark')
    return im

# ---------------- Phase 5: hall, ballroom, library, kitchen, courtyard, west wing, undercroft ----------------
def bg_hall():
    im = Img(640, 360); wall(im, 'plum', 'plum_light'); planks(im, 96, 330, 21); finish_floor(im)
    rug(im, 170, 190, 300, 90, 'plum_dark', 'candle_dark', 'black')
    for x in (120, 480): window(im, x, 14, 40, 40)
    return im

def bg_ballroom():
    im = Img(640, 360); wall(im, 'plum_dark', 'burg_dark', 2); planks(im, 96, 330, 22, 'wood_light', 'wood', 'parchment'); finish_floor(im)
    for x in range(60, 600, 120): window(im, x, 14, 36, 44, 'fog')
    im.rect(120, 170, 400, 100, 'wood'); im.frame(120, 170, 400, 100, 'candle_dark'); im.frame(130, 180, 380, 80, 'candle_dark')
    return im

def bg_library():
    im = Img(640, 360); wall(im, 'wood_dark', 'wood', 1); planks(im, 96, 330, 23); finish_floor(im)
    for sx in range(30, 610, 64):
        im.rect(sx, 12, 58, 56, 'wood_dark'); im.frame(sx, 12, 58, 56, 'wood')
        r = rng(sx)
        for ry in (14, 32, 50):
            bx = sx + 3
            while bx < sx + 54:
                bw = r.randrange(3, 6); im.rect(bx, ry, bw, 14, r.choice(['burgundy', 'fog', 'plum_light', 'candle_dark', 'spec_dark'])); bx += bw + 1
    rug(im, 220, 170, 200, 100, 'fog_dark', 'candle_dark', 'black')
    return im

def bg_kitchen():
    im = Img(640, 360); wall(im, 'fog', 'fog_light', 2, (('wood', 'fog'), ('wood_dark', 'fog_dark'), ('wood_light', 'fog_light')))
    im.rect(0, 96, 640, 234, 'fog_dark')
    for y in range(96, 330, 16):
        for x in range(0, 640, 32): im.rect(x + ((y // 16) % 2) * 16, y, 31, 15, 'fog_dark' if (x + y) % 3 else 'fog')
    finish_floor(im); window(im, 560, 14, 50, 44)
    return im

def bg_courtyard():
    im = Img(640, 360); im.rect(0, 0, 640, 96, 'fog_dark')
    for x in range(0, 640, 70): im.rect(x, 20, 66, 76, 'plum_dark'); im.rect(x + 20, 36, 26, 30, 'shadow')
    im.rect(0, 92, 640, 4, 'wood_dark')
    r = rng(31); im.rect(0, 96, 640, 234, 'spec_dark')
    for _ in range(900):
        x, y = r.randrange(640), r.randrange(96, 330); im.px(x, y, 'spectral' if r.random() < .4 else 'fog_dark')
    for y in range(110, 320, 14):
        for x in range(150 + (y // 14 % 2) * 12, 500, 24): im.rect(x, y, 22, 12, 'parch_dark' if (x + y) % 3 else 'fog_light')
    finish_floor(im)
    return im

def bg_west():
    im = Img(640, 360); wall(im, 'fog_dark', 'fog', 1); planks(im, 96, 330, 24, 'wood_dark', 'black', 'wood'); finish_floor(im)
    im.rect(0, 190, 640, 50, 'plum_dark'); im.rect(0, 190, 640, 2, 'candle_dark'); im.rect(0, 238, 640, 2, 'candle_dark')
    return im

def bg_undercroft():
    im = Img(640, 360); im.rect(0, 0, 640, 360, 'black')
    r = rng(51)
    for _ in range(1400):
        im.px(r.randrange(640), r.randrange(0, 330), r.choice(['shadow', 'fog_dark', 'shadow', 'fog']))
    for x in range(0, 640, 16):
        im.blit(kit(16, 16, 16, 16, (('wood', 'shadow'), ('wood_dark', 'black'), ('wood_light', 'fog_dark'))), x, 80)
    im.rect(0, 96, 640, 234, 'shadow')
    for _ in range(900):
        im.px(r.randrange(640), r.randrange(96, 330), r.choice(['fog_dark', 'black', 'fog']))
    im.ellipse(320, 230, 210, 60, 'fog_dark') if hasattr(im, 'ellipse') else im.rect(120, 200, 400, 60, 'fog_dark')
    im.rect(0, 326, 640, 4, 'black')
    return im

def piano(restored):
    im = Img(88, 60); im.rect(2, 10, 84, 30, 'black'); im.rect(2, 10, 84, 3, 'wood')
    im.rect(6, 40, 76, 8, 'parchment' if restored else 'parch_dark')
    for x in range(8, 80, 6): im.rect(x, 40, 1, 8, 'black')
    if not restored:
        for x in (20, 41, 62): im.rect(x, 40, 5, 8, 'black')
        im.rect(30, 12, 18, 6, 'wood_dark')
    else:
        im.rect(14, 12, 60, 3, 'candle_dark')
    im.rect(6, 48, 4, 12, 'wood_dark'); im.rect(78, 48, 4, 12, 'wood_dark'); im.rect(40, 48, 8, 4, 'wood_dark')
    return im

def chandelier():
    im = Img(60, 50); im.rect(29, 0, 2, 16, 'wood_dark'); im.rect(6, 16, 48, 4, 'candle_dark')
    for x in (8, 22, 36, 48): im.rect(x, 8, 4, 8, 'parchment'); im.px(x + 1, 6, 'candle'); im.px(x + 1, 5, 'candle')
    im.rect(14, 20, 32, 6, 'candle_dark'); im.rect(26, 26, 8, 14, 'candle_dark')
    return im

def well():
    im = Img(56, 56); im.rect(4, 22, 48, 28, 'fog_light'); im.rect(4, 22, 48, 4, 'fog'); im.rect(10, 26, 36, 18, 'black')
    for y in range(26, 50, 6):
        for x in range(4, 52, 12): im.rect(x + (y % 12) // 3, y, 10, 5, 'fog')
    im.rect(4, 2, 4, 22, 'wood_dark'); im.rect(48, 2, 4, 22, 'wood_dark'); im.rect(2, 0, 52, 5, 'wood')
    return im

def stove():
    im = Img(80, 52); im.rect(0, 8, 80, 44, 'black'); im.rect(0, 8, 80, 4, 'fog'); im.rect(6, 22, 24, 18, 'shadow'); im.rect(10, 26, 16, 10, 'burgundy')
    im.rect(40, 18, 30, 24, 'fog_dark'); im.frame(40, 18, 30, 24, 'fog'); im.rect(16, 0, 14, 8, 'fog_light'); im.rect(18, 2, 10, 4, 'wood')
    return im

def dumbwaiter():
    im = Img(40, 52); im.rect(0, 0, 40, 52, 'wood_dark'); im.rect(3, 3, 34, 46, 'wood'); im.frame(7, 8, 26, 34, 'wood_dark')
    im.rect(9, 10, 22, 30, 'shadow'); im.rect(18, 4, 4, 5, 'candle_dark')
    return im

def desk_drafting():
    im = Img(64, 40); im.rect(0, 12, 64, 6, 'wood_light'); im.rect(2, 18, 60, 22, 'wood_dark'); im.rect(8, 4, 36, 8, 'parchment'); im.rect(10, 6, 32, 1, 'parch_dark')
    im.rect(12, 9, 28, 1, 'parch_dark'); im.rect(46, 6, 12, 6, 'fog_light')
    return im

def lamp_lit(on):
    im = Img(24, 44); im.rect(10, 18, 4, 22, 'wood_dark'); im.rect(5, 40, 14, 4, 'wood_dark'); im.rect(7, 10, 10, 10, 'fog_light' if not on else 'candle')
    im.rect(9, 6, 6, 4, 'fog'); 
    if on: im.rect(10, 4, 4, 3, 'candle'); im.px(11, 2, 'candle')
    return im

def hollow_pool():
    im = Img(120, 40)
    for y in range(40):
        for x in range(120):
            d = ((x - 60) / 60.0) ** 2 + ((y - 20) / 20.0) ** 2
            if d < 1: im.px(x, y, 'spec_dark' if d < .6 else 'fog_dark')
    return im

def cat(frame_sheet=True):
    return character('shadow', 'black', 'black', 'shadow')

def archway():
    im = Img(40, 62); im.rect(0, 0, 40, 62, 'wood_dark'); im.rect(4, 14, 32, 48, 'black'); im.rect(8, 6, 24, 10, 'black'); im.rect(12, 2, 16, 6, 'black')
    im.rect(4, 14, 32, 1, 'candle_dark')
    return im

def easel():
    im = Img(50, 52); im.rect(24, 6, 2, 46, 'wood_dark'); im.rect(10, 40, 30, 2, 'wood_dark'); im.rect(12, 8, 26, 22, 'parchment'); im.frame(12, 8, 26, 22, 'wood_dark')
    return im

def stall():
    im = Img(70, 50); im.rect(0, 20, 70, 30, 'burgundy'); im.rect(0, 14, 70, 8, 'candle_dark')
    for x in range(4, 66, 14): im.rect(x, 4, 8, 10, 'candle'); im.rect(x + 3, 0, 2, 4, 'wood_dark')
    return im


def market_stall(variant='finds'):
    """Market Day stalls in the square: striped awning, trestle table, goods on top."""
    im = Img(48, 30)
    cloth, trim = {'finds': ('spec_dark', 'white'), 'deal': ('burgundy', 'parchment'), 'hotel': ('plum_dark', 'candle')}[variant]
    im.rect(0, 0, 48, 8, cloth)
    for x in range(0, 48, 8): im.rect(x, 0, 4, 8, trim)                       # awning stripes
    im.rect(0, 8, 48, 2, 'wood_dark')                                          # awning bar
    im.rect(2, 10, 2, 8, 'wood_dark'); im.rect(44, 10, 2, 8, 'wood_dark')      # posts
    im.rect(2, 12, 44, 14, 'wood'); im.rect(2, 12, 44, 2, 'wood_light'); im.rect(2, 24, 44, 2, 'wood_dark')
    im.rect(4, 26, 3, 4, 'wood_dark'); im.rect(41, 26, 3, 4, 'wood_dark')      # legs
    for x in range(8, 44, 10): im.rect(x, 20, 1, 4, 'wood_dark')               # table slats
    if variant == 'finds':
        im.rect(6, 8, 12, 4, 'spec_dark'); im.rect(8, 7, 4, 1, 'spectral'); im.px(14, 9, 'candle'); im.px(10, 10, 'white')
        im.rect(28, 8, 12, 4, 'fog_dark'); im.rect(30, 7, 3, 1, 'fog_light'); im.px(36, 9, 'candle'); im.px(32, 10, 'white')
    elif variant == 'deal':
        im.rect(11, 15, 26, 8, 'parchment'); im.frame(11, 15, 26, 8, 'wood_dark')
        for x in range(14, 32, 5): im.rect(x, 17, 3, 4, 'burgundy')             # a bold price notice
        im.rect(34, 17, 2, 4, 'candle_dark')
    else:
        im.rect(13, 15, 22, 8, 'burgundy'); im.frame(13, 15, 22, 8, 'candle')
        im.rect(18, 16, 2, 6, 'candle'); im.rect(28, 16, 2, 6, 'candle'); im.rect(18, 18, 12, 2, 'candle')   # H
    return im


def cafe_table():
    im = Img(44, 24)
    im.rect(0, 2, 44, 8, 'wood_light'); im.rect(0, 2, 44, 1, 'wood_dark'); im.rect(0, 9, 44, 1, 'wood_dark')
    im.rect(2, 10, 40, 10, 'wood'); im.rect(2, 10, 40, 2, 'wood_dark')
    im.rect(4, 20, 4, 4, 'wood_dark'); im.rect(36, 20, 4, 4, 'wood_dark')
    im.rect(11, 0, 7, 4, 'fog_light'); im.rect(12, 1, 5, 2, 'candle')        # a cup
    im.rect(25, 2, 10, 4, 'parchment'); im.rect(26, 3, 8, 2, 'parch_dark')   # a plate
    return im

def town_table():
    im = Img(36, 22)
    im.rect(0, 2, 36, 8, 'wood_light'); im.rect(0, 2, 36, 1, 'wood_dark'); im.rect(0, 9, 36, 1, 'wood_dark')
    im.rect(2, 10, 32, 8, 'wood'); im.rect(2, 10, 32, 2, 'wood_dark')
    im.rect(3, 18, 4, 4, 'wood_dark'); im.rect(29, 18, 4, 4, 'wood_dark')
    im.rect(13, 0, 8, 4, 'parchment'); im.rect(14, 1, 6, 2, 'parch_dark')    # a folded paper
    im.rect(24, 1, 5, 4, 'spec_dark'); im.px(26, 2, 'candle')               # a jug
    return im


def character(skin, hair, coat, trim, dress=False, margin=False):
    sheet = Img(128, 192)
    dirs = ['down', 'left', 'right', 'up']
    leg_y = 35 if margin else 36
    shoe_y = 43 if margin else 44
    for di, d in enumerate(dirs):
        for f in range(4):
            fr = Img(32, 48)
            bob = 1 if f in (1, 3) else 0
            sw = [0, 2, 0, -2][f]
            # legs: both legs always get a shoe; frames 1 and 3 lift one foot so the step reads
            if dress:
                fr.rect(9, 30 - bob, 14, 14, coat)
                fr.rect(9, 42 - bob, 14, 2, trim)
            lift_a = 3 if f == 1 else 0
            lift_b = 3 if f == 3 else 0
            if d in ('down', 'up'):
                for lx, lift in ((9, lift_a), (17, lift_b)):
                    if dress:
                        fr.rect(lx + 1, 44 - lift, 5, 3, 'shadow')           # shoe peeking under the hem
                        fr.rect(lx + 1, 46 - lift, 5, 1, 'black')
                    else:
                        fr.rect(lx + 1, leg_y, 5, 8 - lift, 'fog_dark')        # leg
                        fr.rect(lx, shoe_y - lift, 7, 4, 'black')             # shoe, wider than the leg
                        fr.rect(lx + 1, shoe_y - lift, 5, 1, 'fog')           # toe highlight
            else:
                sgn = 1 if d == 'right' else -1
                for lx, lift, col in ((10 - sw, lift_b, 'shadow'), (16 + sw, lift_a, 'fog_dark')):   # back leg first
                    if dress:
                        fr.rect(lx, 43 - lift, 6, 3, col)
                    else:
                        fr.rect(lx, leg_y, 5, 8 - lift, col)
                    tx = lx if sgn > 0 else lx - 3
                    fr.rect(tx, shoe_y - lift, 8, 4, 'black')                   # shoe points the way we face
                    fr.rect(tx + (4 if sgn > 0 else 0), shoe_y - lift, 4, 1, 'fog')
            # torso
            fr.rect(8, 18 - bob, 16, 18, coat); fr.rect(8, 18 - bob, 16, 2, trim); fr.rect(8, 34 - bob, 16, 2, trim)
            # arms
            if d in ('down', 'up'):
                fr.rect(5, 20 - bob, 3, 14, coat); fr.rect(24, 20 - bob, 3, 14, coat); fr.rect(5, 33 - bob, 3, 3, skin); fr.rect(24, 33 - bob, 3, 3, skin)
            else:
                fr.rect(14 - sw, 20 - bob, 4, 14, trim); fr.rect(14 - sw, 33 - bob, 4, 3, skin)
            # head
            fr.rect(10, 4 - bob, 12, 14, skin)
            fr.rect(9, 2 - bob, 14, 7, hair)
            if d == 'down':
                fr.px(13, 11 - bob, 'shadow'); fr.px(18, 11 - bob, 'shadow'); fr.rect(14, 15 - bob, 4, 1, 'skin_dark')
                fr.rect(9, 7 - bob, 2, 6, hair); fr.rect(21, 7 - bob, 2, 6, hair)
            elif d == 'up':
                fr.rect(9, 2 - bob, 14, 15, hair)
            elif d == 'left':
                fr.px(12, 11 - bob, 'shadow'); fr.rect(17, 5 - bob, 6, 12, hair)
            else:
                fr.px(19, 11 - bob, 'shadow'); fr.rect(9, 5 - bob, 6, 12, hair)
            sheet.blit(fr, f * 32, di * 48)
    return sheet

def spritesheet_idle_preview(): pass

def rest_seating():
    bench = Img(64, 32)
    for x in (6, 53):
        bench.rect(x, 8, 5, 23, 'shadow')
        bench.rect(x + 1, 9, 2, 21, 'wood_light')
        bench.rect(x + 3, 9, 1, 21, 'wood_dark')
    for y in (3, 9):
        bench.rect(5, y, 54, 6, 'shadow')
        bench.rect(6, y + 1, 52, 3, 'wood')
        bench.rect(6, y + 1, 52, 1, 'wood_light')
        bench.rect(6, y + 4, 52, 1, 'wood_dark')
    bench.rect(4, 17, 56, 2, 'shadow')
    bench.rect(2, 19, 60, 6, 'shadow')
    bench.rect(4, 18, 56, 4, 'wood')
    bench.rect(5, 18, 54, 1, 'wood_light')
    bench.rect(3, 22, 58, 2, 'wood_dark')

    chair = Img(40, 40)
    for x in (5, 30):
        chair.rect(x, 29, 5, 9, 'shadow')
        chair.rect(x + 1, 30, 2, 7, 'wood')
    chair.rect(9, 3, 22, 25, 'shadow')
    chair.rect(7, 5, 26, 22, 'shadow')
    chair.rect(9, 6, 22, 19, 'burgundy')
    chair.rect(10, 4, 20, 3, 'plum_light')
    chair.rect(8, 6, 2, 13, 'plum_light')
    chair.rect(29, 6, 3, 15, 'burg_dark')
    for x in (14, 24):
        chair.rect(x, 11, 2, 2, 'burg_dark')
    chair.rect(4, 19, 32, 16, 'shadow')
    chair.rect(7, 23, 26, 11, 'burgundy')
    chair.rect(9, 24, 22, 2, 'plum_light')
    chair.rect(8, 31, 25, 2, 'burg_dark')
    for x in (3, 28):
        chair.rect(x + 2, 16, 7, 2, 'shadow')
        chair.rect(x, 18, 9, 14, 'shadow')
        chair.rect(x + 1, 18, 6, 10, 'burgundy')
        chair.rect(x + 2, 17, 5, 2, 'plum_light')
        chair.rect(x + 6, 19, 2, 12, 'burg_dark')
        chair.rect(x + 1, 28, 5, 3, 'burg_dark')
    save(bench, 'rest_bench'); save(chair, 'rest_chair')

def clock_icons():
    rows = (
        '.....OO...........OOO.......OOOO....',
        '..O..GO..O.......OGGGO.....OSPPPO...',
        '..GO.OO.OG......ODHHDHO...OSPPPO....',
        '...OOGGOO......ODHHHHHDO..OSPHO.....',
        '.OOOGHHGOOO....ODHHPHHDO..OSPHO.....',
        '.OGGHHHHGGO....OOOOOOOOO..OSPHO.....',
        '.OOOGHHGOOO.......OGO.....OSPHO..O..',
        '...OOGGOO.........OGO.....OSPHO.OPO.',
        '..GO.OO.OG........OGO.....OSPHOOPPO.',
        '..O..GO..O.......ODDDO.....OSPPSPPO.',
        '.....OO.........ODDDDDO.....OSPPPO..',
        '................OOOOOOO......OOOO...',
    )
    palette = {'H': 'white', 'G': 'candle', 'D': 'candle_dark', 'P': 'parchment', 'S': 'parch_dark', 'O': 'shadow'}
    for i, name in enumerate(('sun', 'lamp', 'moon')):
        im = Img(12, 12)
        for y, row in enumerate(rows):
            for x, c in enumerate(row[i * 12:(i + 1) * 12]):
                im.px(x, y, palette.get(c))
        save(im, 'clock_' + name)

# ---------------- Phase 6c: the crossing (harbour, shore, ferry, finds) ----------------
def _sky_sea(im, horizon=60, sea_to=96):
    im.rect(0, 0, 640, horizon, 'fog_dark')
    r = rng(61)
    for _ in range(14):
        x, y, w = r.randrange(640), r.randrange(4, horizon - 12), r.randrange(30, 90)
        im.rect(x, y, w, 3, 'fog'); im.rect(x + 6, y - 2, w - 12, 2, 'fog')
    im.rect(0, horizon, 640, sea_to - horizon, 'fog')
    im.rect(0, horizon, 640, 1, 'fog_light')
    for y in range(horizon + 4, sea_to, 6):
        off = (y * 7) % 23
        for x in range(off, 640, 23):
            im.rect(x, y, 6, 1, 'fog_light' if (x + y) % 3 else 'spec_dark')

def bg_harbour():
    im = Img(640, 360)
    _sky_sea(im, 46, 96)
    im.rect(40, 36, 70, 10, 'fog_dark'); im.rect(60, 30, 20, 6, 'fog_dark')            # the mainland, far off
    im.rect(600, 20, 40, 76, 'wood_dark'); im.rect(600, 20, 40, 3, 'shadow')            # cliff stair at the right
    for y in range(26, 96, 8): im.rect(604, y, 32, 2, 'wood')
    im.rect(0, 92, 640, 4, 'black')                                                     # quay edge
    r = rng(62)
    im.rect(0, 96, 640, 234, 'fog_dark')
    for y in range(96, 330, 14):
        off = (y // 14 % 2) * 14
        for x in range(-off, 640, 28):
            im.rect(x, y, 27, 13, 'fog_dark' if (x + y) % 4 else 'fog')
            im.rect(x, y + 12, 27, 1, 'shadow')
            if r.random() < .2: im.px(x + 5, y + 4, 'fog_light')
    for x in (150, 290, 420, 560):                                                      # bollards on the quay edge
        im.rect(x, 98, 10, 10, 'shadow'); im.rect(x + 1, 98, 8, 3, 'fog_light'); im.rect(x - 1, 106, 12, 3, 'black')
    for x in range(0, 640, 50): im.rect(x, 96, 2, 6, 'wood_dark')                       # mooring rings
    im.rect(0, 300, 640, 2, 'wood_dark')
    finish_floor(im)
    return im

def _shore(low):
    im = Img(640, 360)
    _sky_sea(im, 50, 96)
    # the point and its cliff at the right, the hotel's lamps on top
    im.rect(470, 10, 170, 86, 'fog_dark')
    for x in range(470, 640, 9): im.rect(x, 10 + (x * 13) % 20, 8, 3, 'fog')
    im.rect(470, 6, 170, 6, 'wood_dark')
    for x in (488, 590, 612): im.rect(x, 2, 4, 4, 'candle')
    # shingle
    r = rng(63)
    im.rect(0, 96, 640, 234, 'wood_dark')
    for _ in range(2600):
        im.px(r.randrange(640), r.randrange(96, 330), r.choice(['wood', 'fog_dark', 'wood_light', 'fog', 'shadow']))
    # wet sand nearer the water
    sea_y = 292 if low else 232
    im.rect(0, sea_y - 30, 640, 30, 'fog_dark')
    for _ in range(500):
        im.px(r.randrange(640), r.randrange(sea_y - 30, sea_y), r.choice(['fog', 'wood_dark', 'shadow']))
    for x in range(0, 640, 6): im.px(x, sea_y - 30 + (x * 5) % 4, 'parch_dark')        # the wrack line
    # the water
    im.rect(0, sea_y, 640, 330 - sea_y, 'fog')
    for y in range(sea_y + 3, 330, 5):
        off = (y * 11) % 19
        for x in range(off, 640, 19): im.rect(x, y, 7, 1, 'fog_light' if (x + y) % 3 else 'spec_dark')
    im.rect(0, sea_y, 640, 1, 'white')
    for x in range(0, 640, 9): im.px(x + (x // 9 % 3), sea_y + 1, 'parchment')
    if low:   # rocks the tide leaves behind
        for (x, y, w) in ((60, 270, 40), (180, 282, 26), (560, 276, 50)):
            im.rect(x, y, w, 10, 'shadow'); im.rect(x + 3, y, w - 6, 3, 'fog')
    finish_floor(im)
    return im

def ferry(frame):
    im = Img(140, 56)
    im.rect(4, 34, 132, 14, 'shadow'); im.rect(8, 48, 124, 4, 'black')                  # hull
    im.rect(4, 34, 132, 3, 'burgundy'); im.rect(0, 30, 10, 8, 'shadow'); im.rect(130, 30, 10, 8, 'shadow')
    im.rect(30, 20, 70, 14, 'parchment'); im.rect(30, 20, 70, 2, 'white'); im.rect(30, 32, 70, 2, 'parch_dark')
    for x in range(36, 96, 12): im.rect(x, 24, 7, 5, 'candle' if frame else 'candle_dark')
    im.rect(76, 6, 10, 14, 'burgundy'); im.rect(76, 6, 10, 3, 'black')                  # funnel
    for i, (dx, dy) in enumerate(((0, 0), (5, -3), (11, -5))):                          # smoke: two frames drift
        sx = 78 + dx + frame * 3; sy = 2 + dy + frame
        im.rect(sx, max(0, sy), 6 - i, 3, 'fog_light')
    im.rect(14, 26, 2, 8, 'wood_dark'); im.rect(118, 22, 2, 12, 'wood_dark')
    im.rect(8, 40, 3, 3, 'white'); im.rect(126, 40, 3, 3, 'white')                      # fenders
    return im

def lighthouse():
    im = Img(64, 108)
    im.rect(18, 22, 28, 80, 'white')
    for y in range(30, 100, 20): im.rect(18, y, 28, 8, 'burgundy')
    im.rect(42, 22, 4, 80, 'parch_dark')
    im.rect(14, 16, 36, 6, 'black'); im.rect(20, 4, 24, 12, 'shadow'); im.rect(22, 6, 20, 8, 'candle_dark')
    im.rect(26, 0, 12, 4, 'black')
    im.rect(10, 100, 44, 8, 'fog_dark')
    im.rect(27, 82, 10, 18, 'wood_dark'); im.rect(28, 84, 8, 16, 'burg_dark')          # rusted door
    im.px(34, 92, 'candle_dark'); im.rect(30, 86, 2, 6, 'burgundy')                     # the ribbon
    return im

def nell_stall():
    im = Img(80, 50)
    im.rect(4, 22, 72, 26, 'wood'); im.rect(4, 22, 72, 3, 'wood_light'); im.rect(4, 46, 72, 2, 'wood_dark')
    for x in range(6, 74, 10): im.rect(x, 26, 1, 20, 'wood_dark')
    im.rect(0, 6, 80, 8, 'spec_dark')
    for x in range(0, 80, 10): im.rect(x, 6, 5, 8, 'white')                               # striped awning
    im.rect(4, 14, 2, 8, 'wood_dark'); im.rect(74, 14, 2, 8, 'wood_dark')
    im.rect(10, 18, 60, 4, 'fog_light')                                                    # ice
    for x in range(12, 66, 11):
        im.rect(x, 16, 9, 3, 'fog'); im.px(x + 1, 16, 'black'); im.px(x + 9, 17, 'fog')
    im.rect(30, 30, 20, 10, 'black'); im.rect(31, 31, 18, 8, 'parchment')                # price slate
    for x in range(33, 47, 4): im.rect(x, 34, 2, 2, 'shadow')
    return im

def trolley(full):
    im = Img(40, 26)
    im.rect(2, 14, 36, 4, 'wood_dark'); im.rect(2, 14, 36, 1, 'wood_light')
    im.rect(0, 4, 3, 14, 'shadow')
    im.rect(6, 18, 6, 6, 'black'); im.rect(28, 18, 6, 6, 'black'); im.px(8, 20, 'fog'); im.px(30, 20, 'fog')
    if full:
        im.rect(8, 2, 22, 12, 'burgundy'); im.frame(8, 2, 22, 12, 'burg_dark'); im.rect(16, 0, 6, 2, 'wood_dark')
        im.rect(18, 6, 6, 3, 'parchment')                                                  # tag
        im.rect(24, 6, 12, 8, 'wood'); im.frame(24, 6, 12, 8, 'wood_dark')
    return im

def mailbag():
    im = Img(20, 20)
    im.rect(4, 6, 12, 14, 'parch_dark'); im.rect(5, 6, 10, 2, 'parchment'); im.rect(3, 18, 14, 2, 'wood_dark')
    im.rect(8, 2, 4, 4, 'wood_dark'); im.rect(6, 4, 8, 2, 'wood')
    im.rect(7, 11, 6, 3, 'burgundy')
    return im

def harbour_board():
    im = Img(34, 38)
    im.rect(15, 20, 4, 18, 'wood_dark')
    im.rect(0, 0, 34, 22, 'black'); im.rect(2, 2, 30, 18, 'fog_dark')
    for y in (5, 10, 15): im.rect(5, y, 20, 1, 'parchment'); im.rect(26, y, 4, 1, 'candle')
    return im

def board_notes():
    im = Img(44, 36)
    im.rect(0, 0, 44, 34, 'wood_dark'); im.rect(2, 2, 40, 30, 'wood')
    im.rect(2, 2, 40, 1, 'wood_light'); im.rect(2, 31, 40, 1, 'shadow')
    im.rect(6, 6, 11, 12, 'parchment'); im.rect(8, 8, 7, 1, 'parch_dark')
    im.rect(8, 11, 6, 1, 'parch_dark'); im.rect(8, 14, 7, 1, 'parch_dark')
    im.px(11, 6, 'candle'); im.px(12, 6, 'candle_dark')
    im.rect(24, 7, 13, 10, 'parchment'); im.rect(26, 9, 9, 1, 'parch_dark')
    im.rect(26, 12, 7, 1, 'parch_dark'); im.px(30, 7, 'burgundy')
    im.rect(10, 21, 14, 8, 'parchment'); im.rect(12, 23, 10, 1, 'parch_dark')
    im.rect(12, 25, 8, 1, 'parch_dark'); im.px(17, 21, 'candle')
    im.rect(28, 21, 9, 9, 'parchment'); im.rect(30, 23, 5, 1, 'parch_dark')
    im.rect(30, 26, 4, 1, 'parch_dark'); im.px(32, 21, 'burgundy')
    return im

def ned_bench():
    im = Img(40, 20)
    im.rect(2, 2, 36, 3, 'wood'); im.rect(2, 2, 36, 1, 'wood_light'); im.rect(2, 9, 36, 3, 'wood'); im.rect(2, 12, 36, 1, 'wood_dark')
    im.rect(4, 12, 3, 8, 'shadow'); im.rect(33, 12, 3, 8, 'shadow'); im.rect(4, 2, 2, 10, 'wood_dark'); im.rect(34, 2, 2, 10, 'wood_dark')
    im.rect(16, 5, 8, 3, 'candle_dark')                                                    # the plaque
    return im

def tideline_find():
    im = Img(16, 14)
    im.rect(1, 9, 14, 3, 'parch_dark'); im.rect(3, 8, 6, 1, 'wood_light')
    im.rect(6, 5, 4, 4, 'spectral'); im.px(7, 5, 'white'); im.rect(10, 7, 3, 2, 'parchment')
    return im

def bottle():
    im = Img(12, 14)
    im.rect(2, 6, 8, 6, 'spec_dark'); im.rect(3, 6, 2, 5, 'spectral'); im.rect(9, 8, 3, 2, 'spec_dark')
    im.rect(10, 8, 2, 2, 'wood'); im.rect(4, 8, 4, 2, 'parchment'); im.rect(0, 12, 12, 2, 'parch_dark')
    return im

def rock_pools():
    im = Img(72, 28)
    for (x, y, w, h) in ((2, 8, 30, 16), (36, 4, 34, 20)):
        im.rect(x, y, w, h, 'shadow'); im.rect(x + 3, y + 3, w - 6, h - 6, 'spec_dark')
        im.rect(x + 4, y + 4, w - 10, 2, 'spectral')
    im.rect(10, 14, 3, 2, 'burgundy'); im.rect(52, 12, 4, 3, 'candle_dark'); im.px(20, 16, 'white')
    return im

def cave_mouth():
    im = Img(40, 40)
    im.rect(0, 0, 40, 40, 'fog_dark')
    im.rect(8, 8, 24, 32, 'black'); im.rect(12, 4, 16, 4, 'black')
    im.rect(14, 18, 12, 22, 'spec_dark'); im.rect(17, 24, 6, 16, 'spectral')
    im.rect(0, 36, 40, 4, 'fog')
    return im

def gulls():
    im = Img(30, 12)
    for (x, y) in ((2, 6), (18, 2)):
        im.rect(x, y + 2, 8, 4, 'white'); im.rect(x + 6, y, 3, 3, 'white'); im.px(x + 9, y + 1, 'candle')
        im.rect(x + 1, y + 3, 5, 1, 'fog_light'); im.px(x + 7, y + 1, 'black'); im.rect(x + 3, y + 6, 1, 2, 'candle_dark')
    return im

FIND_ICONS = {
    'sea_glass': ((4, 4, 8, 8, 'spec_dark'), (5, 5, 5, 5, 'spectral'), (6, 5, 2, 2, 'white')),
    'cockle_shell': ((3, 5, 10, 8, 'parch_dark'), (4, 4, 8, 7, 'parchment'), (6, 5, 1, 6, 'parch_dark'), (9, 5, 1, 6, 'parch_dark'), (7, 12, 2, 2, 'wood')),
    'driftwood': ((1, 7, 14, 3, 'wood_light'), (1, 9, 14, 2, 'wood_dark'), (11, 4, 2, 4, 'wood_light'), (4, 8, 2, 1, 'wood_dark')),
    'gull_feather': ((7, 1, 2, 14, 'fog_light'), (4, 3, 3, 9, 'white'), (9, 3, 3, 9, 'parchment'), (7, 12, 2, 3, 'fog')),
    'lantern_scrap': ((4, 2, 8, 12, 'burgundy'), (5, 3, 6, 10, 'candle_dark'), (6, 5, 4, 5, 'candle'), (4, 2, 8, 1, 'black')),
    'amber': ((4, 5, 8, 7, 'candle_dark'), (5, 4, 6, 7, 'candle'), (6, 5, 2, 2, 'white'), (8, 8, 2, 2, 'wood')),
    'gull_egg': ((5, 3, 6, 10, 'parch_dark'), (4, 5, 8, 7, 'parchment'), (6, 6, 1, 1, 'wood'), (9, 9, 1, 1, 'wood'), (6, 4, 2, 2, 'white')),
    'starfish': ((7, 1, 2, 14, 'candle_dark'), (1, 6, 14, 2, 'candle_dark'), (3, 3, 2, 2, 'candle'), (11, 3, 2, 2, 'candle'), (3, 11, 2, 2, 'candle'), (11, 11, 2, 2, 'candle'), (6, 6, 4, 4, 'candle')),
    'spectacles': ((2, 7, 1, 2, 'candle_dark'), (3, 6, 4, 5, 'candle_dark'), (4, 7, 2, 3, 'fog_light'), (7, 8, 2, 1, 'candle_dark'), (9, 6, 4, 5, 'candle_dark'), (10, 7, 2, 3, 'fog_light'), (13, 7, 1, 2, 'candle_dark')),
    'thimble': ((6, 2, 4, 2, 'fog_light'), (5, 4, 6, 8, 'fog'), (5, 4, 2, 8, 'white'), (10, 5, 1, 7, 'fog_dark'), (5, 12, 6, 2, 'fog_dark'), (7, 5, 1, 1, 'fog_dark'), (9, 6, 1, 1, 'fog_dark'), (8, 8, 1, 1, 'fog_dark'), (6, 9, 1, 1, 'fog_dark')),
    'cufflink': ((4, 6, 7, 6, 'candle_dark'), (5, 5, 5, 6, 'candle'), (6, 6, 2, 2, 'white'), (9, 4, 4, 3, 'wood'), (11, 3, 2, 2, 'candle'), (4, 11, 7, 1, 'wood_dark')),
    'page_nine': ((3, 2, 10, 12, 'parchment'), (3, 2, 10, 1, 'white'), (12, 2, 1, 2, 'parch_dark'), (4, 4, 8, 1, 'parch_dark'), (4, 6, 6, 1, 'parch_dark'), (6, 8, 4, 4, 'burgundy'), (6, 8, 1, 4, 'burgundy'), (9, 9, 1, 2, 'burg_dark')),
    'notebook': ((3, 2, 10, 12, 'wood_dark'), (4, 2, 8, 12, 'wood'), (4, 2, 2, 12, 'wood_light'), (11, 2, 1, 12, 'wood_light'), (6, 5, 4, 5, 'parchment'), (6, 6, 4, 1, 'parch_dark'), (6, 8, 3, 1, 'parch_dark')),
    'tuning_fork': ((7, 3, 2, 11, 'fog'), (7, 3, 1, 10, 'white'), (5, 1, 2, 5, 'fog_light'), (9, 1, 2, 5, 'fog_light'), (5, 1, 1, 5, 'fog_dark'), (10, 1, 1, 5, 'fog_dark'), (6, 5, 4, 2, 'fog'), (7, 13, 2, 2, 'fog_dark')),
    'lace_glove': ((5, 3, 7, 5, 'white'), (5, 4, 2, 3, 'parchment'), (7, 2, 1, 4, 'white'), (9, 2, 1, 4, 'white'), (11, 3, 1, 3, 'white'), (4, 7, 8, 5, 'white'), (6, 8, 5, 4, 'parchment'), (3, 5, 1, 3, 'white'), (5, 13, 4, 2, 'white'), (6, 14, 2, 1, 'parch_dark')),
    'birds_book': ((3, 2, 10, 12, 'spec_dark'), (4, 2, 8, 12, 'spectral'), (4, 2, 2, 12, 'white'), (10, 2, 1, 12, 'spec_dark'), (6, 4, 4, 6, 'parchment'), (7, 6, 2, 1, 'black'), (8, 8, 2, 2, 'candle'), (5, 12, 6, 1, 'parch_dark')),
}

def find_icon(item):
    im = Img(16, 16)
    for (x, y, w, h, c) in FIND_ICONS[item]:
        im.rect(x, y, w, h, c)
    return im

def crossing_art():
    save(bg_harbour(), 'bg_harbour'); save(_shore(False), 'bg_shore'); save(_shore(True), 'bg_shore_low')
    for f in (0, 1): save(ferry(f), 'ferry_%d' % f)
    save(lighthouse(), 'lighthouse'); save(nell_stall(), 'nell_stall'); save(trolley(False), 'trolley'); save(trolley(True), 'trolley_full')
    save(mailbag(), 'mailbag'); save(harbour_board(), 'harbour_board'); save(board_notes(), 'board_notes'); save(ned_bench(), 'ned_bench'); save(tideline_find(), 'tideline_find')
    save(harbour_sign(), 'harbour_sign'); save(bottle(), 'bottle'); save(rock_pools(), 'rock_pools'); save(cave_mouth(), 'cave_mouth'); save(gulls(), 'gulls')
    for item in FIND_ICONS: save(find_icon(item), 'find_' + item)



# ---------------- Phase 6e: interiors, memories and keepsakes ----------------
def bg_lighthouse():
    im = Img(640, 360)
    im.rect(0, 0, 640, 360, 'black')
    wall(im, 'fog_dark', 'fog', 2)
    planks(im, 250, 330, 9, 'wood_dark', 'black', 'wood')
    finish_floor(im)
    # gallery window, the light and the sea beyond it
    im.rect(64, 38, 190, 158, 'black'); im.frame(64, 38, 190, 158, 'wood_dark')
    im.rect(72, 46, 174, 142, 'fog_dark')
    im.rect(72, 130, 174, 58, 'spec_dark')
    for y in (118, 136, 154, 172):
        im.rect(72, y, 174, 1, 'fog')
    im.rect(156, 46, 6, 142, 'wood_dark'); im.rect(72, 112, 174, 4, 'wood_dark')
    # the lamp mechanism in its glass case, and the keeper's desk
    im.rect(340, 62, 128, 150, 'fog'); im.frame(340, 62, 128, 150, 'wood_dark')
    im.rect(356, 78, 96, 118, 'black'); im.rect(374, 96, 60, 60, 'candle_dark'); im.rect(386, 108, 36, 36, 'candle')
    im.rect(400, 138, 8, 58, 'fog_light'); im.rect(370, 190, 68, 6, 'wood')
    for a in range(0, 360, 45):
        import math
        x = int(404 + math.cos(math.radians(a)) * 48); y = int(126 + math.sin(math.radians(a)) * 48)
        im.rect(x - 2, y - 2, 4, 4, 'candle_dark')
    im.rect(360, 208, 130, 34, 'wood'); im.rect(360, 208, 130, 4, 'wood_light'); im.frame(360, 208, 130, 34, 'wood_dark')
    im.rect(380, 220, 50, 18, 'parchment'); im.rect(452, 222, 22, 14, 'parchment'); im.rect(486, 216, 4, 20, 'candle_dark')
    return im

def bg_memory_lighthouse():
    im = Img(640, 360)
    im.rect(0, 0, 640, 360, 'black')
    wall(im, 'shadow', 'spec_dark', 0)
    planks(im, 250, 330, 10, 'shadow', 'black', 'spec_dark')
    finish_floor(im)
    # the glass gallery opens on the hotel, one window for each room and wing
    im.rect(70, 30, 250, 150, 'black'); im.frame(70, 30, 250, 150, 'fog_dark')
    im.rect(80, 40, 230, 130, 'fog_dark')
    for y in (74, 108, 142):
        im.rect(80, y, 230, 1, 'spec_dark')
    for i in range(6):
        im.rect(96 + i * 34, 52, 14, 20, 'candle')
        im.rect(103 + i * 34, 72, 2, 38, 'shadow')
    im.rect(185, 10, 10, 200, 'fog_dark'); im.rect(0, 182, 640, 6, 'fog_dark')
    # storm boat on the water below
    im.rect(392, 250, 96, 8, 'fog_dark'); im.rect(410, 232, 62, 18, 'black'); im.rect(438, 198, 2, 34, 'black'); im.rect(440, 202, 22, 24, 'fog_dark')
    return im

def memory_room(seed, base, light, motif, carpet):
    return bg_room(seed, base, light, motif, carpet, memory=True)

def lamp_desk():
    im = Img(70, 32); im.rect(2, 12, 66, 4, 'wood'); im.rect(2, 12, 66, 1, 'wood_light'); im.rect(6, 16, 4, 16, 'wood_dark'); im.rect(60, 16, 4, 16, 'wood_dark')
    im.rect(18, 4, 30, 8, 'parchment'); im.rect(20, 6, 16, 1, 'parch_dark'); im.rect(50, 0, 4, 12, 'candle'); im.rect(48, 12, 8, 2, 'candle_dark')
    return im

def gallery_window():
    im = Img(110, 86); im.rect(0, 0, 110, 86, 'wood_dark'); im.rect(6, 6, 98, 74, 'fog_dark'); im.rect(6, 56, 98, 24, 'spec_dark')
    im.rect(52, 6, 4, 74, 'wood_dark'); im.rect(6, 42, 98, 4, 'wood_dark')
    for i in range(5): im.rect(14 + i * 18, 22, 8, 12, 'candle')
    return im

def memory_quay():
    im = Img(100, 76); im.rect(0, 0, 100, 76, 'fog_dark'); im.rect(0, 46, 100, 30, 'spec_dark'); im.rect(8, 38, 84, 6, 'fog')
    im.rect(16, 20, 26, 18, 'shadow'); im.rect(20, 12, 18, 8, 'fog_dark'); im.rect(68, 28, 4, 18, 'fog_dark'); im.rect(64, 22, 12, 10, 'candle_dark')
    return im

def storm_boat():
    im = Img(80, 46); im.rect(0, 30, 80, 6, 'fog_dark'); im.rect(14, 18, 56, 12, 'shadow'); im.rect(38, 0, 2, 20, 'fog_dark'); im.rect(40, 4, 18, 14, 'fog_dark')
    return im

def lead_hook():
    im = Img(26, 34); im.rect(2, 2, 22, 3, 'wood'); im.rect(3, 5, 3, 26, 'wood_dark'); im.rect(6, 10, 3, 18, 'wood_dark')
    im.rect(8, 14, 10, 12, 'burgundy'); im.rect(17, 16, 5, 5, 'candle_dark'); im.rect(19, 21, 2, 8, 'burgundy')
    return im

def beatrice_book():
    im = Img(28, 34); im.rect(2, 4, 24, 28, 'burgundy'); im.rect(4, 6, 20, 24, 'burg_dark'); im.rect(7, 9, 12, 2, 'parchment'); im.rect(7, 14, 16, 1, 'parch_dark'); im.rect(7, 18, 12, 1, 'parch_dark'); im.rect(4, 4, 4, 28, 'wood_dark')
    return im

def lucien_poster():
    im = Img(46, 58); im.rect(2, 2, 42, 54, 'parchment'); im.frame(2, 2, 42, 54, 'wood_dark'); im.rect(10, 10, 26, 26, 'burgundy'); im.rect(16, 16, 14, 12, 'black'); im.rect(18, 28, 10, 4, 'candle_dark')
    im.rect(8, 42, 30, 2, 'parch_dark'); im.rect(12, 48, 22, 2, 'parch_dark')
    return im

def stage_trunk():
    im = Img(72, 42); im.rect(2, 14, 68, 26, 'wood_dark'); im.rect(4, 16, 64, 22, 'burgundy'); im.rect(4, 16, 64, 4, 'burg_dark'); im.frame(4, 10, 64, 32, 'wood_dark')
    im.rect(10, 22, 10, 6, 'candle_dark'); im.rect(52, 22, 10, 6, 'candle_dark'); im.rect(34, 20, 4, 8, 'candle_dark')
    return im

def dressing_table():
    im = Img(100, 58); im.rect(4, 24, 92, 6, 'wood'); im.rect(4, 24, 92, 2, 'wood_light'); im.rect(10, 30, 6, 26, 'wood_dark'); im.rect(84, 30, 6, 26, 'wood_dark')
    im.rect(28, 2, 44, 24, 'fog_dark'); im.frame(28, 2, 44, 24, 'candle_dark'); im.rect(34, 6, 32, 16, 'spec_dark'); im.rect(40, 10, 10, 8, 'parchment')
    im.rect(76, 16, 10, 8, 'burgundy'); im.rect(80, 10, 2, 8, 'candle')
    return im

def stage_silk():
    im = Img(44, 26); im.rect(2, 4, 40, 14, 'plum'); im.rect(6, 2, 30, 4, 'plum_light'); im.rect(10, 16, 26, 4, 'spec_dark'); im.rect(34, 18, 8, 4, 'plum_dark')
    return im

def stage_lantern():
    im = Img(26, 36); im.rect(11, 0, 4, 8, 'candle_dark'); im.rect(5, 8, 16, 4, 'wood_dark'); im.rect(3, 12, 20, 20, 'candle_dark'); im.rect(7, 16, 12, 12, 'candle'); im.rect(5, 32, 16, 4, 'wood_dark')
    return im

def dove_cage():
    im = Img(42, 54); im.rect(4, 8, 34, 4, 'wood_dark'); im.rect(4, 40, 34, 6, 'wood_dark'); im.rect(6, 12, 2, 28, 'candle_dark'); im.rect(34, 12, 2, 28, 'candle_dark')
    for x in range(12, 34, 5): im.rect(x, 12, 2, 28, 'fog_light')
    im.rect(10, 2, 22, 6, 'wood'); im.rect(20, 0, 2, 4, 'candle_dark'); im.rect(18, 26, 6, 10, 'parchment'); im.rect(20, 22, 4, 4, 'parchment'); im.px(23, 23, 'candle_dark')
    return im

def dog_sheet():
    sheet = Img(128, 192)
    for di in range(4):
        for f in range(4):
            fr = Img(32, 48); bob = 1 if f in (1, 3) else 0
            fr.rect(6, 26 - bob, 20, 10, 'spectral'); fr.rect(8, 28 - bob, 16, 6, 'spec_dark')
            fr.rect(7, 36 - bob, 4, 7, 'spectral'); fr.rect(21, 36 - bob, 4, 7, 'spectral')
            if di == 0:
                fr.rect(5, 20 - bob, 10, 10, 'parchment'); fr.rect(3, 23 - bob, 5, 7, 'parchment'); fr.px(8, 24 - bob, 'shadow'); fr.px(12, 24 - bob, 'shadow'); fr.rect(3, 27 - bob, 2, 2, 'black')
                fr.rect(22, 24 - bob, 5, 4, 'spectral'); fr.rect(25, 21 - bob, 2, 5, 'spectral')
            elif di == 1:
                fr.rect(5, 21 - bob, 11, 9, 'parchment'); fr.rect(2, 25 - bob, 5, 6, 'parchment'); fr.px(8, 25 - bob, 'shadow'); fr.rect(2, 28 - bob, 2, 2, 'black'); fr.rect(22, 24 - bob, 5, 4, 'spectral')
            elif di == 2:
                fr.rect(16, 21 - bob, 11, 9, 'parchment'); fr.rect(25, 25 - bob, 5, 6, 'parchment'); fr.px(23, 25 - bob, 'shadow'); fr.rect(28, 28 - bob, 2, 2, 'black'); fr.rect(5, 24 - bob, 5, 4, 'spectral')
            else:
                fr.rect(6, 22 - bob, 20, 10, 'parchment'); fr.rect(7, 38 - bob, 4, 5, 'parchment'); fr.rect(21, 38 - bob, 4, 5, 'parchment')
            sheet.blit(fr, f * 32, di * 48)
    return sheet

def portrait_draft(kind):
    im = Img(64, 64)
    im.rect(0, 0, 64, 64, 'fog_dark'); im.rect(4, 4, 56, 56, 'shadow')
    if kind == 'ned':
        im.rect(10, 36, 44, 26, 'wood'); im.rect(10, 36, 44, 4, 'wood_light')
        im.rect(22, 12, 20, 26, 'skin_dark'); im.rect(18, 8, 28, 10, 'parchment'); im.rect(18, 28, 28, 10, 'parchment')
        im.rect(26, 22, 4, 4, 'shadow'); im.rect(36, 22, 4, 4, 'shadow'); im.rect(30, 34, 8, 4, 'parchment')
    elif kind == 'lazenby':
        im.rect(8, 40, 48, 24, 'burgundy'); im.rect(8, 40, 48, 6, 'burg_dark'); im.rect(28, 44, 8, 8, 'parchment')
        im.rect(22, 20, 20, 22, 'skin'); im.rect(26, 26, 4, 4, 'shadow'); im.rect(36, 26, 4, 4, 'shadow'); im.rect(30, 36, 10, 3, 'wood_dark')
        im.rect(18, 6, 28, 16, 'black'); im.rect(22, 16, 20, 6, 'shadow'); im.rect(16, 16, 32, 4, 'plum')
    else:
        im.rect(12, 42, 40, 22, 'spectral'); im.rect(18, 12, 28, 28, 'spectral'); im.rect(8, 18, 12, 22, 'parchment'); im.rect(44, 18, 12, 22, 'parchment')
        im.rect(14, 8, 36, 14, 'parchment'); im.rect(22, 28, 8, 6, 'shadow'); im.rect(34, 28, 8, 6, 'shadow'); im.rect(28, 36, 8, 8, 'black'); im.rect(30, 44, 4, 6, 'burgundy')
    return im

def keepsake_lamp():
    im = Img(22, 34); im.rect(2, 28, 18, 6, 'wood_dark'); im.rect(8, 16, 6, 12, 'candle_dark'); im.rect(4, 8, 14, 10, 'spectral'); im.rect(6, 6, 10, 2, 'white'); im.rect(9, 4, 4, 2, 'candle_dark')
    return im

def keepsake_portrait():
    im = Img(50, 36); im.rect(0, 0, 50, 36, 'wood_dark'); im.rect(4, 4, 42, 28, 'fog_dark'); im.rect(16, 12, 14, 12, 'parchment'); im.rect(12, 10, 8, 8, 'parchment'); im.rect(26, 10, 8, 8, 'parchment'); im.rect(20, 22, 8, 6, 'spectral'); im.px(20, 17, 'shadow'); im.px(26, 17, 'shadow')
    return im

def keepsake_hat():
    im = Img(50, 36); im.rect(0, 0, 50, 36, 'wood_dark'); im.rect(4, 4, 42, 28, 'plum_dark'); im.rect(12, 12, 26, 16, 'black'); im.rect(8, 26, 34, 4, 'plum'); im.rect(12, 22, 26, 3, 'burgundy'); im.rect(22, 6, 8, 8, 'black')
    return im

def rain_window(frame):
    im = Img(56, 44); r = rng(600 + frame)
    for i in range(9):
        x = r.randrange(2, 54); y = r.randrange(0, 34); l = r.randrange(4, 9)
        for k in range(l):
            if y + k < 44: im.px(x, y + k, 'fog_light' if k % 2 else 'spectral')
    return im

def dust_motes(frame):
    im = Img(32, 32); r = rng(700 + frame)
    for i in range(5):
        x = (r.randrange(4, 28) + frame * 2) % 30 + 1; y = r.randrange(4, 28)
        im.px(x, y, 'parchment'); im.px(x + 1, y, 'white')
    return im

def lighthouse_beam(frame):
    import math
    im = Img(240, 140); ang = -0.6 + frame * (1.57 / 8.0)
    for r in range(8, 235):
        w = int(r * 0.12)
        cx = 20 + int(math.cos(ang) * r); cy = 70 + int(math.sin(ang) * r)
        for dy in range(-w, w + 1):
            col = 'candle' if (r + dy) % 3 else 'candle_dark'
            im.px(cx, cy + dy, col)
    return im

def main():
    save(bg_lighthouse(), 'bg_lighthouse')
    save(bg_memory_lighthouse(), 'bg_memory_lighthouse')
    save(memory_room(107, 'burg_dark', 'spec_dark', 1, 'shadow'), 'bg_memory_107')
    save(memory_room(111, 'plum_dark', 'spec_dark', 3, 'shadow'), 'bg_memory_111')
    save(lamp_desk(), 'lamp_desk'); save(gallery_window(), 'gallery_window'); save(memory_quay(), 'memory_quay')
    save(storm_boat(), 'storm_boat'); save(lead_hook(), 'lead_hook'); save(beatrice_book(), 'beatrice_book')
    save(lucien_poster(), 'lucien_poster'); save(stage_trunk(), 'stage_trunk'); save(dressing_table(), 'dressing_table')
    save(stage_silk(), 'silk'); save(stage_lantern(), 'lantern'); save(dove_cage(), 'dove_cage')
    save(character('parchment', 'fog_light', 'spectral', 'spec_dark', margin=True), 'char_ned')
    save(character('parchment', 'black', 'burgundy', 'candle_dark', margin=True), 'char_lazenby')
    save(dog_sheet(), 'char_bramble')
    for k in ('ned', 'lazenby', 'bramble'): save(portrait_draft(k), 'portrait_' + k)
    save(keepsake_lamp(), 'lamp_lens_lamp'); save(keepsake_portrait(), 'picture_spaniel_portrait'); save(keepsake_hat(), 'picture_lazenby_hat')
    for f in range(3): save(rain_window(f), 'rain_window_%d' % f)
    for f in range(4): save(dust_motes(f), 'dust_motes_%d' % f)
    for f in range(8): save(lighthouse_beam(f), 'lighthouse_beam_%d' % f)
    for f in (2, 3): save(fireplace(f), 'fireplace_%d' % f)
    save(bg_lobby(), 'bg_lobby'); save(bg_room(), 'bg_room'); save(bg_owner(), 'bg_owner')
    for n, base, motif, light, carpet in (
        (101, 'plum_dark', 0, 'plum', 'plum'), (103, 'fog_dark', 1, 'fog', 'fog'),
        (105, 'wood_dark', 2, 'wood', 'burg_dark'), (107, 'burg_dark', 1, 'burgundy', 'wood'),
        (109, 'fog_dark', 2, 'spec_dark', 'fog'), (111, 'plum_dark', 3, 'plum_light', 'burg_dark'),
    ):
        save(bg_room(n, base, light, motif, carpet), f'bg_room_{n}')
    save(bg_room(103, 'fog_dark', 'spec_dark', 1, 'shadow', memory=True), 'bg_memory_103')
    for v in ('normal', 'locked', 'stair'): save(door(v), 'door_' + v)
    save(shelf(), 'shelf'); save(kettle(), 'kettle')
    rest_seating(); clock_icons()
    for v in ('photo', 'empty', 'hole'): save(wallpaper(v), 'wallpaper_' + v)
    save(desk(), 'desk'); save(lectern(), 'lectern')
    for v in ('plain', 'quilt', 'brass', 'old', 'owner', 'velvet'): save(bed(v), 'bed_' + v)
    save(bedside(False), 'bedside'); save(bedside(True), 'bedside_photo')
    for v in ('oil_lamp', 'candle_lamp', 'reading_lamp', 'antique_lamp'): save(lamp(v), 'lamp_' + v)
    for v in ('blank_wall', 'seascape', 'gilded_mirror', 'old_portrait', 'ivy_photograph', 'ferry_timetable'): save(picture(v), 'picture_' + v)
    save(mirror(), 'mirror'); save(tray(True), 'tray_stocked'); save(tray(False), 'tray_empty')
    for f in (0, 1): save(fireplace(f), 'fireplace_%d' % f)
    save(letter_desk(), 'letter_desk')
    save(character('skin', 'wood_dark', 'fog', 'fog_light'), 'char_player')
    save(character('skin', 'plum_dark', 'wood', 'wood_dark'), 'char_harold_pike')
    save(character('skin_dark', 'fog_light', 'plum', 'plum_light', dress=True), 'char_margaret_soames')
    save(character('skin', 'black', 'burg_dark', 'candle_dark'), 'char_oswin_tate')
    save(character('skin_dark', 'wood_dark', 'spec_dark', 'fog_light', dress=True), 'char_clara_dunn')
    save(character('parchment', 'fog_light', 'spectral', 'spec_dark', dress=True), 'char_eleanor')
    save(bg_town(), 'bg_town'); save(bg_shop('wood_dark', 'wood', 11, 'burg_dark'), 'bg_cafe')
    save(bg_shop('fog_dark', 'fog', 12, 'plum_dark'), 'bg_antique'); save(bg_shop('shadow', 'fog_dark', 13, 'fog_dark'), 'bg_repair')
    save(bg_corridor(), 'bg_corridor')
    save(lamp_post(), 'lamp_post'); save(cupboard(), 'door_cupboard'); save(counter(), 'counter'); save(sketch(), 'sketch'); save(anvil_bench(), 'workbench')
    save(character('parchment', 'black', 'shadow', 'fog', dress=True), 'char_vivienne')
    save(character('skin', 'fog_light', 'fog_dark', 'candle_dark'), 'char_ambrose')
    save(character('skin_dark', 'black', 'plum_dark', 'candle'), 'char_lucien')
    save(character('skin', 'wood', 'wood_dark', 'fog_light'), 'char_rowan')
    save(character('skin_dark', 'plum_dark', 'burgundy', 'parchment', dress=True), 'char_barista')
    save(bg_hall(), 'bg_hall'); save(bg_ballroom(), 'bg_ballroom'); save(bg_library(), 'bg_library'); save(bg_kitchen(), 'bg_kitchen')
    save(bg_courtyard(), 'bg_courtyard'); save(bg_west(), 'bg_west'); save(bg_undercroft(), 'bg_undercroft')
    crossing_art()
    save(piano(False), 'piano_broken'); save(piano(True), 'piano_restored'); save(chandelier(), 'chandelier'); save(well(), 'well'); save(stove(), 'stove')
    save(dumbwaiter(), 'dumbwaiter'); save(desk_drafting(), 'drafting_table'); save(lamp_lit(True), 'lamp_ring_on'); save(lamp_lit(False), 'lamp_ring_off')
    save(hollow_pool(), 'hollow_pool'); save(archway(), 'door_arch'); save(easel(), 'easel'); save(stall(), 'lantern_stall')
    save(character('parchment', 'plum_dark', 'wood_dark', 'candle'), 'char_adrian')
    save(character('skin', 'fog_light', 'spec_dark', 'parchment', dress=True), 'char_morgan')
    save(character('parchment', 'wood', 'spectral', 'spec_dark', dress=True), 'char_isolde')
    save(character('skin_dark', 'fog_light', 'wood_dark', 'parchment', dress=True), 'char_hettie')
    save(character('skin', 'fog_light', 'plum_dark', 'candle_dark', dress=True), 'char_beatrice')
    save(cat(), 'char_pip')
    save(market_stall('finds'), 'market_stall'); save(market_stall('deal'), 'market_stall_deal'); save(market_stall('hotel'), 'market_stall_hotel')
    save(character('skin', 'wood_light', 'spec_dark', 'candle', dress=True), 'char_vendor_maud')
    save(character('skin_dark', 'fog', 'wood', 'candle_dark'), 'char_vendor_otis')
    save(cafe_table(), 'cafe_table'); save(town_table(), 'town_table')
    save(character('skin', 'wood_dark', 'plum', 'candle_dark', dress=True), 'char_patron_basket')
    save(character('skin_dark', 'black', 'fog_dark', 'parchment'), 'char_patron_paper')
    save(character('parchment', 'fog', 'plum_dark', 'parchment', dress=True), 'char_patron_knitting')
    save(character('skin_dark', 'wood_light', 'fog_dark', 'candle'), 'char_patron_seafarer')
    save(character('skin', 'candle_dark', 'wood', 'parchment'), 'char_patron_farmer')
    save(character('skin', 'wood', 'spec_dark', 'white', dress=True), 'char_mira_todd')
    save(character('skin_dark', 'fog_light', 'wood_dark', 'candle'), 'char_bram_cotter')
    save(character('skin', 'burgundy', 'plum_dark', 'spec_dark', dress=True), 'char_june_hale')
    print('art written to', os.path.abspath(OUT))

if __name__ == '__main__':
    main()
