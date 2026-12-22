"""Morgan: short asymmetric auburn hair, stocky mustard many-pocketed jacket, teal scarf, camera on a strap, big boots."""
KIND = 'legs'
LEG_Y = 38
BACK = 'burg_dark'
HEAD_Y = 18

from cast_lib import new_fig


def rows(c, x, y, rs, legend, layer):
    for dy, r in enumerate(rs):
        for dx, ch in enumerate(r):
            if ch in legend:
                c.dot(x + dx, y + dy, legend[ch], layer)


HAIR = {'h': 'burgundy', 'B': 'burg_dark', 'd': 'plum_dark'}
# x0=9, y0=5 (14 wide): left side shaved close, right side swept in a long fringe with a lock past the jaw
FRONT_ROWS = [
    "....hhhhh.....",
    "..hhhBBBBhh...",
    ".hhBBBBBBBBBh.",
    ".dBBBBBBBBBBBd",
    ".dhBBBBBBBBBBd",
    ".dd.hBBBBBBBBd",
    "....dBB.BBBBBd",
    "...........BBd",
    "...........Bd.",
    "...........Bd.",
    "............d.",
]
BACK_ROWS = [
    "....hhhhh.....",
    "..hhhBBBBhh...",
    ".hhBBBBBBBBBh.",
    ".dBBBBBBBBBBBd",
    ".dhBBBBBBBBBBd",
    ".dBBBBBBBBBBBd",
    ".ddBBBBBBBBBBd",
    "..ddBBBBBBBBd.",
    "...dBBBBBBBd..",
    "....dBBBBBd...",
]


def figure(c, back):
    # trousers and tall boots
    c.rect(11, 38, 14, 41, 'fog_dark', 'outfit'); c.rect(18, 38, 21, 41, 'fog_dark', 'outfit')
    for x0 in (9, 18):
        c.rect(x0, 42, x0 + 5, 46, 'wood_dark', 'outfit')
        c.rect(x0, 42, x0 + 1, 46, 'wood', 'outfit')
        c.rect(x0, 46, x0 + 5, 46, 'black', 'outfit')
        c.dot(x0 + 3, 43, 'candle_dark', 'prop'); c.dot(x0 + 3, 45, 'candle_dark', 'prop')       # laces
    # boxy jacket, hip length, with a collar
    c.rect(8, 19, 24, 37, 'candle_dark', 'outfit')
    c.rect(8, 19, 10, 37, 'candle', 'outfit')                                                    # lit left edge
    c.rect(22, 20, 24, 37, 'wood_light', 'outfit')                                                # shaded right edge
    c.rect(8, 36, 24, 37, 'wood_light', 'outfit')                                                 # hem
    c.rect(7, 19, 25, 20, 'candle', 'outfit')                                                    # padded shoulders
    c.line(16, 22, 16, 37, 'wood_light', 'outfit')                                               # zip
    if not back:
        for x in (11, 19):                                                                       # chest pockets
            c.rect(x, 23, x + 3, 26, 'wood_light', 'outfit'); c.rect(x, 23, x + 3, 23, 'wood', 'outfit')
            c.dot(x + 1, 24, 'candle', 'prop')
        for x in (10, 20):                                                                       # hip pockets
            c.rect(x, 32, x + 3, 35, 'wood_light', 'outfit'); c.rect(x, 32, x + 3, 32, 'wood', 'outfit')
    else:
        c.rect(11, 25, 21, 27, 'wood_light', 'outfit')                                           # yoke seam
        c.dot(16, 33, 'wood', 'prop')
    # camera strap and camera at the left hip
    if not back:
        c.line(21, 19, 9, 29, 'wood_dark', 'prop')
    else:
        c.line(21, 19, 10, 30, 'wood_dark', 'prop')
    # arms
    c.rect(4, 20, 7, 31, 'candle_dark', 'outfit'); c.rect(4, 20, 5, 31, 'candle', 'outfit'); c.rect(7, 21, 7, 31, 'wood_light', 'outfit')
    c.rect(4, 29, 7, 29, 'wood_light', 'outfit')
    c.rect(25, 20, 28, 31, 'wood_light', 'outfit'); c.rect(25, 20, 26, 31, 'candle_dark', 'outfit')
    c.rect(25, 29, 28, 29, 'wood', 'outfit')
    c.rect(25, 32, 28, 34, 'skin', 'body'); c.rect(28, 32, 28, 34, 'skin_dark', 'body')
    if not back:
        c.rect(4, 29, 13, 36, 'black', 'prop'); c.rect(4, 29, 13, 29, 'white', 'prop'); c.rect(4, 30, 4, 36, 'fog', 'prop')
        c.rect(12, 30, 13, 36, 'fog_dark', 'prop'); c.rect(6, 27, 8, 28, 'black', 'prop'); c.rect(10, 27, 12, 28, 'white', 'prop')
        c.rect(6, 31, 11, 35, 'fog_light', 'prop'); c.rect(7, 32, 10, 34, 'fog_dark', 'prop'); c.rect(8, 33, 9, 33, 'spectral', 'prop')
        c.dot(8, 32, 'white', 'prop')
        c.rect(4, 34, 6, 36, 'skin', 'body')                                                     # hand under the camera
    else:
        c.rect(4, 32, 6, 34, 'skin', 'body')
        c.rect(5, 29, 8, 35, 'black', 'prop'); c.rect(5, 29, 5, 35, 'fog', 'prop')
    for p in ((7, 19), (25, 19), (4, 20), (28, 20), (8, 19), (24, 19), (4, 31), (28, 31)):
        c.px.pop(p, None)
    # head
    c.ellipse(16, 12, 6, 6.5, 'skin', 'body', 'skin_dark', 'parchment')
    # scarf: a thick teal wrap with a tail down the chest
    c.rect(8, 17, 24, 21, 'spec_dark', 'outfit')
    c.rect(8, 17, 12, 18, 'spectral', 'outfit'); c.rect(21, 20, 24, 21, 'fog_dark', 'outfit')
    c.line(8, 21, 24, 21, 'fog_dark', 'outfit')
    if not back:
        c.poly([(19, 21), (24, 21), (23, 30), (19, 30)], 'spec_dark', 'outfit')
        c.rect(19, 21, 20, 29, 'spectral', 'outfit'); c.rect(23, 22, 23, 29, 'fog_dark', 'outfit')
        c.rect(19, 28, 23, 28, 'white', 'outfit')                                                # stripe
        c.line(12, 18, 17, 19, 'spectral', 'outfit')
    # hair
    if back:
        rows(c, 9, 5, BACK_ROWS, HAIR, 'hair')
        return
    rows(c, 9, 5, FRONT_ROWS, HAIR, 'hair')
    c.dot(13, 13, 'black', 'body'); c.dot(19, 13, 'black', 'body')
    c.dot(13, 12, 'burg_dark', 'hair'); c.dot(14, 12, 'burg_dark', 'hair'); c.dot(18, 12, 'burgundy', 'hair')
    c.dot(16, 15, 'skin_dark', 'body'); c.line(15, 17, 17, 17, 'burg_dark', 'body')


def down(c):
    figure(c, False)
    c.outline('shadow')


def back(c):
    figure(c, True)
    c.outline('shadow')


# ------------------------------------------------------------------ right-facing profile
# x0=9, y0=5: the shaved side is toward us, the long fringe sweeps forward over the brow
SIDE_ROWS = [
    "...hhhhhh.....",
    ".hhhBBBBBhh...",
    "hhBBBBBBBBBBh.",
    "dBBBBBBBBBBBd.",
    "dhBBBBBBBBBBBd",
    "ddhdBBBBBBBBd.",
    "ddhdhBBSSBBBd.",
    "dddhsSSSSSBd..",
    ".ddhsSSSSsES..",
    ".ddsSsSSSSSSS.",
    "..dssSSSSSSS..",
    "...sSSSSSbb...",
    "....sSSSSSs...",
    ".....sssss....",
]
SIDE_LEGEND = dict(HAIR, S='skin', s='skin_dark', E='black', b='burg_dark')


def _leg(c, hip, foot, far):
    """Trouser leg from x = hip and a tall boot whose heel is at x = foot."""
    boot, lit = ('wood_dark', 'wood') if not far else ('black', 'wood_dark')
    c.poly([(hip, 37), (hip + 4, 37), (foot + 5, 42), (foot + 1, 42)], 'fog_dark', 'outfit')
    c.rect(foot, 42, foot + 4, 46, boot, 'outfit')
    c.rect(foot, 42, foot + 1, 46, lit, 'outfit')
    c.rect(foot + 5, 44, foot + 6, 46, boot, 'outfit')                                           # toe
    c.rect(foot, 46, foot + 6, 46, 'black', 'outfit')
    c.dot(foot + 3, 43, 'candle_dark', 'prop')


def _side_frame(f):
    c = new_fig()
    if f in (0, 2):
        _leg(c, 13, 12, False)
    else:
        _leg(c, 12, 6, f == 1)
        _leg(c, 16, 19, f == 3)
    # boxy jacket, seen side on: stocky, padded shoulders
    c.rect(10, 19, 22, 37, 'candle_dark', 'outfit')
    c.rect(10, 19, 11, 37, 'candle', 'outfit')
    c.rect(21, 20, 22, 37, 'wood_light', 'outfit')
    c.rect(10, 36, 22, 37, 'wood_light', 'outfit')
    c.rect(18, 24, 21, 26, 'wood_light', 'outfit'); c.rect(18, 24, 21, 24, 'wood', 'outfit')       # chest pocket
    c.rect(11, 33, 14, 35, 'wood_light', 'outfit'); c.rect(11, 33, 14, 33, 'wood', 'outfit')       # hip pocket
    c.px.pop((10, 19), None); c.px.pop((22, 19), None)
    # scarf wrap and the tail down the front
    c.rect(10, 17, 22, 21, 'spec_dark', 'outfit')
    c.rect(10, 17, 13, 18, 'spectral', 'outfit'); c.line(10, 21, 22, 21, 'fog_dark', 'outfit')
    c.rect(20, 22, 22, 28, 'spec_dark', 'outfit'); c.line(20, 22, 20, 28, 'spectral', 'outfit')
    c.line(20, 27, 22, 27, 'white', 'outfit')
    # camera at the hip, then the near arm over the jacket holding it (one dark edge all round the sleeve)
    dx = {0: 0, 1: -1, 2: 0, 3: 1}[f]
    c.line(19, 21, 19 + dx, 29, 'wood_dark', 'prop')
    x = 17 + dx
    c.rect(x, 29, x + 6, 35, 'black', 'prop'); c.rect(x, 29, x + 6, 29, 'white', 'prop')
    c.rect(x + 1, 27, x + 3, 28, 'black', 'prop')
    c.rect(x + 2, 31, x + 5, 34, 'fog_light', 'prop'); c.rect(x + 3, 32, x + 4, 33, 'fog_dark', 'prop')
    c.rect(x + 7, 31, x + 8, 34, 'fog_dark', 'prop'); c.rect(x + 8, 32, x + 8, 33, 'spectral', 'prop')   # lens
    sleeve = {(i, j) for i in range(13, 18) for j in range(22, 31)} | {(i, j) for i in range(18, 20) for j in range(28, 31)}
    sleeve = {(i + dx, j) for i, j in sleeve} - {(13 + dx, 22), (17 + dx, 22), (13 + dx, 30)}
    for i, j in sleeve:
        for p in ((i - 1, j), (i + 1, j), (i, j + 1), (i, j - 1)):
            if p not in sleeve:
                c.dot(p[0], p[1], 'wood_dark', 'outfit')
    for i, j in sleeve:
        c.dot(i, j, 'candle' if i <= 14 + dx else 'candle_dark', 'outfit')
    c.rect(20 + dx, 29, 21 + dx, 31, 'skin', 'body'); c.line(20 + dx, 31, 21 + dx, 31, 'skin_dark', 'body')   # hand
    rows(c, 9, 5, SIDE_ROWS, {k: v for k, v in SIDE_LEGEND.items() if k in 'hBd'}, 'hair')
    rows(c, 9, 5, SIDE_ROWS, {k: v for k, v in SIDE_LEGEND.items() if k in 'sSEb'}, 'body')
    c.outline('shadow')
    return c.px


def side_frames():
    return [_side_frame(f) for f in range(4)]


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    # mustard jacket with a popped collar, camera strap across the chest, teal scarf
    c.ellipse(32, 68, 29, 22, 'candle_dark', 'outfit', 'wood_light', 'candle')
    c.poly([(8, 64), (12, 54), (20, 50), (24, 64)], 'candle', 'outfit')
    c.line(48, 50, 22, 64, 'wood_dark', 'prop', 3)                                               # strap
    c.line(48, 50, 22, 64, 'wood', 'prop')
    c.rect(8, 56, 20, 64, 'black', 'prop'); c.rect(8, 56, 20, 57, 'fog_light', 'prop')           # camera top
    c.rect(11, 58, 17, 63, 'fog_dark', 'prop'); c.rect(12, 59, 16, 62, 'spectral', 'prop'); c.dot(12, 59, 'white', 'prop')
    c.rect(41, 56, 48, 64, 'wood_light', 'outfit'); c.rect(41, 56, 48, 57, 'wood', 'outfit')       # chest pocket
    c.dot(44, 58, 'candle', 'prop')
    face(c, 32, 26)
    # scarf wrapped to the chin
    c.ellipse(32, 51, 18, 8, 'spec_dark', 'outfit', 'fog_dark', 'spectral')
    c.rect(14, 46, 50, 48, 'spec_dark', 'outfit'); c.rect(14, 46, 24, 47, 'spectral', 'outfit')
    c.line(16, 50, 48, 52, 'fog_dark', 'outfit')
    c.line(22, 44, 42, 46, 'spectral', 'outfit')
    c.poly([(36, 54), (46, 54), (46, 64), (38, 64)], 'spec_dark', 'outfit')
    c.line(40, 59, 46, 59, 'white', 'outfit'); c.rect(36, 54, 37, 63, 'spectral', 'outfit')
    c.rect(24, 41, 40, 43, 'skin_dark')                                                          # shade under the chin
    # asymmetric hair: short on the left, long swept fringe on the right
    c.hair_cap(32, 15, 17, 14, 'burg_dark', 'burgundy', lambda x: 12 + (46 - x) * 0.3 if x < 36 else 20 + (x - 36) * 0.5)
    c.rect(15, 16, 18, 22, 'burg_dark', 'hair'); c.rect(15, 16, 16, 20, 'burgundy', 'hair')     # shaved side
    c.rect(15, 22, 16, 23, 'plum_dark', 'hair')
    c.poly([(20, 14), (46, 14), (51, 22), (49, 38), (45, 38), (46, 28), (38, 21), (32, 25), (24, 17)], 'burg_dark', 'hair')   # the long fringe
    c.poly([(46, 28), (50, 24), (49, 38), (45, 38)], 'plum_dark', 'hair')
    c.line(24, 10, 36, 12, 'burgundy', 'hair'); c.line(30, 13, 41, 17, 'burgundy', 'hair')
    c.line(36, 18, 45, 25, 'plum_dark', 'hair')
    eyes(c, 32, 26, brow='burg_dark')
    # the fringe sweeps over the right brow
    c.line(36, 21, 40, 26, 'burg_dark', 'hair')
    nose(c, 32, 31)
    mouth(c, 32, 38, 'burg_dark')
    for (x, y) in ((24, 33), (26, 34), (28, 33), (36, 34), (38, 33)):
        c.dot(x, y, 'skin_dark')                                                                 # freckles
    c.shift(0, 4)
    c.outline('shadow')
