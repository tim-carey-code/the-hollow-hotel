"""Honora Pell (spirit): the previous owner, an old stooped woman in a broad plum shawl over a long bell skirt, white
hair in a low bun, holding an oil lamp out in front of her. No feet: the hem tapers into a wisp. Cold rim outline.
Custom frames(): the lamp swings, the figure bobs, the wisp drifts."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..'))
from draw_portraits import Canvas

KIND = 'float'
WISP_Y = 42
BACK = 'white'
HEAD_Y = 17


def put(c, x0, y0, rows, legend, layer='outfit'):
    for dy, r in enumerate(rows):
        for dx, ch in enumerate(r):
            if ch in legend:
                c.dot(x0 + dx, y0 + dy, legend[ch], layer)


def fig():
    return Canvas(32, 48)


def lamp(c, hx, hy, sw, big=False):
    """An oil lamp hanging from a hand at (hx, hy); sw = pendulum shift of the bottom (-1..1)."""
    # bail ring up to the hand
    c.dot(hx, hy - 1, 'candle_dark', 'prop')
    c.rect(hx - 2, hy, hx + 2, hy, 'wood_dark', 'prop')                      # cap
    c.rect(hx - 2 + sw, hy + 1, hx + 2 + sw, hy + 6, 'candle', 'prop')       # glass, lit
    c.rect(hx - 1 + sw, hy + 2, hx + 1 + sw, hy + 5, 'white', 'prop')        # flame glow
    c.dot(hx + sw, hy + 3, 'candle', 'prop'); c.dot(hx + sw, hy + 4, 'candle_dark', 'prop')
    c.rect(hx - 2 + sw, hy + 1, hx - 2 + sw, hy + 6, 'candle_dark', 'prop')
    c.rect(hx + 2 + sw, hy + 1, hx + 2 + sw, hy + 6, 'candle_dark', 'prop')
    c.rect(hx - 2 + sw, hy + 7, hx + 2 + sw, hy + 7, 'wood_dark', 'prop')    # base


def wisp(c, x0, x1, y0=42):
    """Hem drawn to y0-1; taper to a point over six rows."""
    for i, (a, b) in enumerate(((x0 + 1, x1 - 1), (x0 + 3, x1 - 3), (x0 + 5, x1 - 5), (x0 + 7, x1 - 7), (15, 17), (16, 16))):
        y = y0 + i
        c.rect(a, y, b, y, 'fog_light', 'outfit')
        c.dot(a, y, 'white', 'outfit'); c.dot(b, y, 'fog', 'outfit')


def skirt(c, view):
    x0, x1 = 6, 26
    if view == 's':
        x0, x1 = 6, 25
    c.poly([(12, 26), (20, 26), (23, 33), (x1, 41), (x0, 41), (9, 33)], 'fog_light', 'outfit')
    c.poly([(x0, 41), (9, 33), (12, 26), (13, 26), (11, 41)], 'white', 'outfit')
    c.poly([(19, 26), (20, 26), (23, 33), (x1, 41), (19, 41)], 'fog', 'outfit')
    c.line(16, 32, 16, 41, 'fog', 'outfit'); c.line(12, 36, 11, 40, 'fog', 'outfit'); c.line(21, 35, 22, 40, 'fog_dark', 'outfit')
    c.rect(x0, 40, x1, 41, 'fog', 'outfit'); c.rect(x0, 40, 12, 40, 'fog_light', 'outfit')
    wisp(c, x0, x1)


def hair_front(c, cx=16):
    # white hair, rounded and soft, a curl out at each temple; the face shows below a parted fringe
    for (y, a, b) in ((4, 12, 20), (5, 10, 22), (6, 9, 23), (7, 9, 23), (8, 9, 23), (9, 9, 23), (10, 9, 11), (11, 9, 11), (12, 9, 11), (13, 9, 10)):
        c.rect(cx - 16 + a + 0, y, cx - 16 + b, y, 'white', 'hair')
    for y in (10, 11, 12):
        c.rect(21, y, 23, y, 'white', 'hair')
    c.rect(22, 13, 23, 13, 'white', 'hair')
    # fringe swept to one side over the brow
    c.rect(11, 9, 14, 9, 'white', 'hair'); c.rect(15, 9, 19, 9, 'white', 'hair')
    c.dot(11, 10, 'white', 'hair'); c.dot(20, 10, 'white', 'hair')
    # strands and shade (right and lower edges)
    c.rect(22, 6, 23, 12, 'parch_dark', 'hair'); c.rect(9, 12, 9, 13, 'parch_dark', 'hair'); c.dot(10, 13, 'parch_dark', 'hair')
    c.line(16, 5, 14, 8, 'parch_dark', 'hair'); c.line(19, 5, 20, 8, 'parch_dark', 'hair'); c.line(12, 6, 11, 8, 'parch_dark', 'hair')
    c.dot(13, 5, 'parch_dark', 'hair') if False else None


def front(f):
    c = fig()
    sw = {0: 0, 1: 1, 2: 0, 3: -1}[f]
    skirt(c, 'd')
    # shawl: a broad plum triangle ending in a point over the skirt
    c.poly([(11, 17), (21, 17), (25, 19), (27, 26), (22, 31), (16, 35), (10, 31), (5, 26), (7, 19)], 'plum', 'outfit')
    c.poly([(7, 19), (11, 17), (14, 18), (10, 24), (10, 32), (5, 26)], 'plum_light', 'outfit')
    c.poly([(21, 17), (25, 19), (27, 26), (22, 32), (20, 31), (22, 24)], 'plum_dark', 'outfit')
    c.line(12, 19, 16, 27, 'plum_dark', 'outfit'); c.line(20, 19, 16, 27, 'plum_dark', 'outfit')
    c.line(16, 27, 16, 36, 'plum_dark', 'outfit')
    for (x, y) in ((6, 28), (8, 30), (10, 32), (13, 34), (19, 34), (22, 32), (24, 31), (26, 28)):
        c.dot(x, y, 'plum_dark', 'outfit')
    c.dot(11, 23, 'plum_light', 'outfit'); c.dot(8, 26, 'plum_light', 'outfit')
    c.dot(16, 28, 'candle', 'prop'); c.dot(15, 28, 'candle_dark', 'prop'); c.dot(16, 29, 'candle_dark', 'prop')       # brooch
    c.rect(13, 16, 19, 17, 'white', 'outfit'); c.rect(14, 18, 18, 18, 'parch_dark', 'outfit')                        # lace collar
    # arms: the lamp arm bent out at the left, the other clutching the shawl
    c.rect(3, 21, 6, 26, 'fog_light', 'outfit'); c.rect(3, 22, 3, 26, 'white', 'outfit')
    c.rect(2, 27, 5, 29, 'parchment', 'body'); c.rect(5, 28, 5, 29, 'parch_dark', 'body')
    c.rect(24, 22, 27, 26, 'plum_dark', 'outfit')
    c.rect(21, 25, 23, 27, 'parchment', 'body'); c.dot(23, 27, 'parch_dark', 'body')
    lamp(c, 4, 30, sw)
    c.ellipse(16, 12, 5, 6, 'parchment', 'body', 'parch_dark', 'white')
    hair_front(c)
    # tiny dark eyes under heavy lids, rosy cheek, a small kind mouth
    c.dot(14, 12, 'black', 'body'); c.dot(18, 12, 'black', 'body')
    c.line(13, 11, 14, 11, 'parch_dark', 'body'); c.line(18, 11, 19, 11, 'parch_dark', 'body')
    c.dot(16, 14, 'skin_dark', 'body'); c.line(15, 16, 17, 16, 'burg_dark', 'body')
    c.dot(13, 14, 'skin_dark', 'body'); c.dot(19, 14, 'skin_dark', 'body')
    c.outline('spec_dark')
    return c.px


def back(f):
    c = fig()
    sw = {0: 0, 1: -1, 2: 0, 3: 1}[f]
    skirt(c, 'u')
    c.poly([(11, 17), (21, 17), (25, 19), (27, 26), (22, 31), (16, 36), (10, 31), (5, 26), (7, 19)], 'plum', 'outfit')
    c.poly([(7, 19), (11, 17), (14, 18), (10, 24), (10, 32), (5, 26)], 'plum_light', 'outfit')
    c.poly([(21, 17), (25, 19), (27, 26), (22, 32), (20, 31), (22, 24)], 'plum_dark', 'outfit')
    c.line(16, 18, 16, 37, 'plum_dark', 'outfit')
    for (x, y) in ((6, 28), (8, 31), (10, 33), (13, 35), (19, 35), (22, 33), (24, 31), (26, 28)):
        c.dot(x, y, 'plum_dark', 'outfit')
    c.dot(11, 23, 'plum_light', 'outfit'); c.dot(8, 26, 'plum_light', 'outfit'); c.dot(12, 28, 'plum_light', 'outfit')
    # the lamp arm on the viewer's right, a little lamp swing
    c.rect(24, 21, 27, 26, 'fog_light', 'outfit'); c.rect(27, 22, 27, 26, 'fog', 'outfit')
    c.rect(26, 27, 29, 29, 'parchment', 'body'); c.rect(29, 28, 29, 29, 'parch_dark', 'body')
    lamp(c, 28, 30, sw)
    # head from behind: white hair gathered into a low bun at the nape
    for (y, a, b) in ((4, 12, 20), (5, 10, 22), (6, 9, 23), (7, 9, 23), (8, 9, 23), (9, 9, 23), (10, 9, 23), (11, 9, 23), (12, 10, 22), (13, 10, 22), (14, 11, 21), (15, 12, 20)):
        c.rect(a, y, b, y, 'white', 'hair')
    c.rect(22, 7, 23, 11, 'parch_dark', 'hair'); c.rect(21, 12, 22, 14, 'parch_dark', 'hair'); c.rect(18, 15, 20, 15, 'parch_dark', 'hair')
    c.line(16, 5, 14, 13, 'parch_dark', 'hair'); c.line(12, 7, 11, 11, 'parch_dark', 'hair'); c.line(19, 6, 20, 10, 'parch_dark', 'hair')
    c.rect(13, 16, 19, 17, 'white', 'hair'); c.rect(14, 18, 18, 18, 'white', 'hair'); c.rect(17, 16, 19, 18, 'parch_dark', 'hair')
    c.line(12, 16, 20, 16, 'parch_dark', 'hair') if False else None
    c.dot(15, 17, 'parch_dark', 'hair')
    c.outline('spec_dark')
    return c.px


def side(f):
    c = fig()
    sw = {0: 0, 1: 1, 2: 0, 3: -1}[f]
    skirt(c, 's')
    # shawl: stooped back hump, the point hanging in front
    c.poly([(9, 18), (19, 17), (22, 20), (24, 27), (19, 33), (15, 35), (9, 32), (6, 27), (7, 21)], 'plum', 'outfit')
    c.poly([(7, 21), (9, 18), (13, 18), (9, 25), (9, 33), (6, 27)], 'plum_light', 'outfit')
    c.poly([(19, 17), (22, 20), (24, 27), (19, 33), (17, 31), (19, 24)], 'plum_dark', 'outfit')
    for (x, y) in ((6, 29), (8, 31), (11, 33), (15, 35), (18, 33), (21, 31), (23, 29)):
        c.dot(x, y, 'plum_dark', 'outfit')
    c.dot(11, 24, 'plum_light', 'outfit'); c.dot(9, 28, 'plum_light', 'outfit')
    # lamp arm out in front
    c.rect(19, 21, 22, 24, 'plum', 'outfit'); c.rect(22, 23, 25, 25, 'fog_light', 'outfit')
    c.rect(25, 25, 27, 27, 'parchment', 'body'); c.dot(27, 27, 'parch_dark', 'body')
    lamp(c, 26, 28, sw)
    # stooped head, nose, white hair swept back to a low bun
    c.ellipse(17, 12, 5, 6, 'parchment', 'body', 'parch_dark', 'white')
    c.dot(22, 13, 'parchment', 'body'); c.dot(23, 14, 'parchment', 'body'); c.dot(22, 14, 'parch_dark', 'body')
    for (y, a, b) in ((4, 12, 20), (5, 10, 21), (6, 9, 21), (7, 9, 20), (8, 9, 14), (9, 9, 13), (10, 9, 13), (11, 9, 13), (12, 9, 13), (13, 9, 14), (14, 9, 14), (15, 10, 14)):
        c.rect(a, y, b, y, 'white', 'hair')
    c.rect(14, 8, 20, 8, 'white', 'hair'); c.rect(9, 9, 9, 15, 'parch_dark', 'hair'); c.line(12, 6, 10, 10, 'parch_dark', 'hair')
    c.rect(7, 12, 11, 17, 'white', 'hair'); c.rect(7, 14, 8, 17, 'parch_dark', 'hair'); c.rect(9, 17, 11, 17, 'parch_dark', 'hair')  # bun
    c.dot(19, 12, 'black', 'body'); c.line(18, 11, 20, 11, 'parch_dark', 'body')
    c.line(20, 16, 21, 16, 'burg_dark', 'body')
    c.outline('spec_dark')
    return c.px


def bob(px, f, view):
    """Float: whole figure up a pixel on the odd frames, the wisp drifting sideways."""
    if f in (0, 2):
        return px
    out = {}
    s = 1 if f == 1 else -1
    for (x, y), v in px.items():
        nx = x + s if y >= WISP_Y else x
        ny = y - 1
        if 0 <= nx < 32 and 0 <= ny < 48:
            out[(nx, ny)] = v
    return out


def frames():
    d = [bob(front(f), f, 'd') for f in range(4)]
    r = [bob(side(f), f, 's') for f in range(4)]
    l = [{(31 - x, y): v for (x, y), v in g.items()} for g in r]
    u = [bob(back(f), f, 'u') for f in range(4)]
    return d + l + r + u


# ------------------------------------------------------------------ portrait
def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    # plum shawl over the shoulders, the lamp glowing at the lower left
    c.ellipse(32, 68, 29, 23, 'plum', 'outfit', 'plum_dark', 'plum_light')
    c.poly([(14, 64), (22, 48), (32, 58), (42, 48), (50, 64)], 'plum_dark', 'outfit')
    c.line(32, 56, 32, 64, 'plum', 'outfit')
    for x in (10, 18, 26, 38, 46, 54):
        c.dot(x, 62, 'plum_dark', 'outfit')
    # lace collar and brooch
    face(c, 32, 26, skin='parchment', shade='parch_dark', light='white')
    c.rect(23, 44, 41, 50, 'white', 'outfit'); c.rect(23, 49, 41, 50, 'parch_dark', 'outfit')
    for x in (26, 29, 32, 35, 38):
        c.dot(x, 46, 'parch_dark', 'outfit')
    c.dot(32, 53, 'candle', 'prop'); c.dot(31, 53, 'candle_dark', 'prop'); c.dot(32, 54, 'candle_dark', 'prop')
    # white hair, parted at the middle and gathered back, curls at the temples, a low bun showing at each side
    c.hair_cap(32, 15, 17, 14, 'white', 'white', lambda x: 22 + abs(x - 32) * 0.12 - (2 if x % 4 == 0 else 0))
    c.rect(15, 16, 18, 31, 'parch_dark', 'hair'); c.rect(46, 16, 49, 31, 'parch_dark', 'hair')
    c.rect(15, 16, 16, 28, 'white', 'hair')
    c.ellipse(32, 3, 9, 5, 'white', 'hair', 'parch_dark', None)
    c.line(32, 8, 32, 17, 'parch_dark', 'hair')
    c.line(22, 12, 27, 9, 'parch_dark', 'hair'); c.line(37, 9, 42, 12, 'parch_dark', 'hair')
    # eyes: gentle, heavy-lidded, with crow's feet and smile lines
    for sx in (-7, 7):
        x = 32 + sx
        c.rect(x - 2, 26, x + 2, 28, 'white')
        c.rect(x - 1, 26, x + 1, 28, 'fog_dark')
        c.dot(x - 1, 26, 'white')
        c.line(x - 3, 24, x + 3, 24 + (1 if sx > 0 else 0), 'parch_dark', 'hair')
        c.line(x - 3, 25, x + 3, 25, 'parch_dark', 'body')      # heavy lid
        c.dot(x + (3 if sx > 0 else -3), 29, 'skin_dark')
        c.dot(x + (4 if sx > 0 else -4), 28, 'skin_dark')
    nose(c, 32, 31)
    mouth(c, 32, 38, 'burg_dark')
    c.dot(25, 33, 'skin_dark'); c.dot(39, 33, 'skin_dark'); c.dot(24, 34, 'skin_dark'); c.dot(40, 34, 'skin_dark')   # smile lines
    c.line(24, 20, 29, 20, 'skin_dark'); c.line(35, 20, 40, 20, 'skin_dark')                                         # brow wrinkles
    # the lamp, held up at the lower left, bright
    c.rect(4, 42, 14, 43, 'wood_dark', 'prop'); c.rect(7, 40, 11, 41, 'wood_dark', 'prop')
    c.rect(5, 44, 13, 58, 'candle', 'prop'); c.rect(7, 46, 11, 56, 'white', 'prop')
    c.rect(8, 49, 10, 54, 'candle', 'prop'); c.dot(9, 51, 'candle_dark', 'prop')
    c.rect(5, 44, 5, 58, 'candle_dark', 'prop'); c.rect(13, 44, 13, 58, 'candle_dark', 'prop')
    c.rect(4, 59, 14, 61, 'wood_dark', 'prop')
    c.rect(2, 62, 16, 63, 'parchment', 'body'); c.rect(3, 57, 15, 63, 'parchment', 'body') if False else None
    c.shift(0, 4)
    c.outline('spec_dark')
