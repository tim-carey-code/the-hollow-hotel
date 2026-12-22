"""Nell Gannet, the harbour fishmonger: knitted burgundy cap, yellow oilskin smock, rubber boots,
a creel of fish on her hip. Older, sturdy, weathered."""
KIND = 'legs'
LEG_Y = 38
BACK = 'fog_light'
HEAD_Y = 19

from cast_lib import new_fig


def down(c):
    # boots: tall black rubber, folded tops
    c.rect(10, 36, 14, 44, 'black', 'outfit'); c.rect(17, 36, 21, 44, 'black', 'outfit')
    c.rect(10, 36, 14, 37, 'fog_dark', 'outfit'); c.rect(17, 36, 21, 37, 'fog_dark', 'outfit')
    c.rect(9, 45, 14, 46, 'black', 'outfit'); c.rect(17, 45, 22, 46, 'black', 'outfit')
    c.dot(11, 39, 'fog', 'outfit'); c.dot(18, 39, 'fog', 'outfit')
    # oilskin smock, flared to the knee
    c.poly([(10, 17), (22, 17), (24, 36), (8, 36)], 'candle', 'outfit')
    c.poly([(10, 17), (12, 17), (10, 36), (8, 36)], 'white', 'outfit')
    c.poly([(20, 17), (22, 17), (24, 36), (21, 36)], 'candle_dark', 'outfit')
    c.rect(8, 35, 24, 35, 'candle_dark', 'outfit')
    c.line(16, 18, 16, 34, 'candle_dark', 'outfit')                     # front seam
    c.rect(11, 26, 21, 26, 'candle_dark', 'outfit')                     # pocket flap
    # arms: left hangs, right holds the creel strap
    c.rect(6, 18, 9, 27, 'candle', 'outfit'); c.rect(6, 18, 6, 27, 'white', 'outfit')
    c.rect(6, 28, 9, 29, 'skin_dark', 'body')
    c.rect(23, 18, 26, 24, 'candle_dark', 'outfit')
    c.rect(24, 25, 26, 26, 'skin_dark', 'body')
    # creel on the right hip: wicker basket with a tail fish sticking out
    c.rect(23, 27, 31, 34, 'wood', 'prop')
    c.rect(23, 27, 31, 27, 'wood_light', 'prop'); c.rect(23, 34, 31, 34, 'wood_dark', 'prop')
    for x in (25, 28):
        c.line(x, 28, x, 33, 'wood_dark', 'prop')
    c.rect(25, 24, 30, 26, 'fog_light', 'prop'); c.dot(31, 23, 'fog_light', 'prop'); c.dot(31, 25, 'fog_light', 'prop')
    c.dot(26, 25, 'black', 'prop'); c.dot(29, 24, 'fog', 'prop')
    c.line(22, 17, 26, 27, 'wood_dark', 'prop')                         # strap
    # head: weathered face, grey hair under a knitted cap with a rolled brim
    c.ellipse(16, 11, 5, 5, 'skin', 'body', 'skin_dark', 'parchment')
    c.rect(10, 10, 11, 15, 'fog_light', 'hair'); c.rect(21, 10, 22, 15, 'fog_light', 'hair')
    c.rect(11, 3, 21, 8, 'burgundy', 'headwear'); c.rect(12, 2, 20, 2, 'burgundy', 'headwear')
    c.rect(10, 7, 22, 8, 'burg_dark', 'headwear')
    c.rect(12, 3, 13, 6, 'plum_light', 'headwear')
    c.dot(16, 1, 'burg_dark', 'headwear')
    c.dot(14, 11, 'black', 'body'); c.dot(18, 11, 'black', 'body')
    c.line(13, 10, 14, 10, 'fog_light', 'hair'); c.line(18, 10, 19, 10, 'fog_light', 'hair')
    c.dot(16, 13, 'skin_dark', 'body')
    c.line(15, 15, 17, 15, 'burg_dark', 'body'); c.dot(13, 14, 'skin_dark', 'body'); c.dot(19, 14, 'skin_dark', 'body')
    c.outline('shadow')


# ------------------------------------------------------------------ right-facing profile
_SIDE_HEAD = {'S': ('skin', 'body'), 's': ('skin_dark', 'body'), 'E': ('black', 'body'), 'm': ('burg_dark', 'body'),
              'G': ('fog_light', 'hair'), 'g': ('fog', 'hair'), 'R': ('burgundy', 'headwear'),
              'r': ('burg_dark', 'headwear'), 'P': ('plum_light', 'headwear')}
# x0=10, y0=1
_SIDE_HEAD_ROWS = [
    "....rr.......",
    "..RRRRRRR....",
    ".RPPRRRRRRR..",
    ".PPRRRRRRRRR.",
    ".PPRRRRRRRRR.",
    ".PRRRRRRRRRR.",
    "rrrrrrrrrrrrr",
    "rrrrrrrrrrrr.",
    ".gGGGSSSSSSS.",
    ".gGGGSSSSGGS.",
    ".gGGsSSSSSES.",
    ".gGGsSSSSSSSS",
    ".gGGGSSSSSSS.",
    "..gGGsSSSSmm.",
    "...gGsSSSSSs.",
    ".....sssSSs..",
]


def _boot(c, hip, foot, col, fold):
    """One leg from the hem (x = hip..hip+4) to a sole whose heel is at x = foot."""
    c.poly([(hip, 36), (hip + 5, 36), (foot + 5, 45), (foot, 45)], col, 'outfit')
    c.line(hip, 37, hip + 4, 37, fold, 'outfit')
    c.rect(foot, 45, foot + 6, 46, col, 'outfit')
    c.dot(foot + 3, 42, 'fog', 'outfit')


def _side_frame(f):
    c = new_fig()
    if f in (0, 2):
        _boot(c, 13, 13, 'black', 'fog_dark')
    else:
        back, front = ('shadow', 'black') if f == 1 else ('black', 'shadow')
        _boot(c, 12, 6, back, 'fog_dark')
        _boot(c, 16, 20, front, 'fog_dark')
    # oilskin smock, flared to the knee, lit along her back
    c.poly([(12, 17), (20, 17), (23, 36), (10, 36)], 'candle', 'outfit')
    c.poly([(12, 17), (14, 17), (12, 36), (10, 36)], 'white', 'outfit')
    c.poly([(19, 17), (20, 17), (23, 36), (20, 36)], 'candle_dark', 'outfit')
    c.rect(10, 35, 22, 35, 'candle_dark', 'outfit')
    c.rect(18, 27, 21, 27, 'candle_dark', 'outfit')                     # pocket flap
    # creel on her far hip, showing behind her back
    c.rect(4, 27, 10, 34, 'wood', 'prop')
    c.rect(4, 27, 10, 27, 'wood_light', 'prop'); c.rect(4, 34, 10, 34, 'wood_dark', 'prop')
    for x in (6, 9):
        c.line(x, 28, x, 33, 'wood_dark', 'prop')
    c.rect(5, 24, 9, 26, 'fog_light', 'prop'); c.dot(4, 23, 'fog_light', 'prop'); c.dot(4, 25, 'fog_light', 'prop')
    c.dot(8, 25, 'black', 'prop'); c.dot(6, 24, 'fog', 'prop')
    c.line(17, 17, 10, 27, 'wood_dark', 'prop')                         # strap
    # near arm, swinging against the stride
    dx = {0: 0, 1: -2, 2: 0, 3: 2}[f]
    c.poly([(14, 19), (18, 19), (18 + dx, 28), (14 + dx, 28)], 'candle', 'outfit')
    c.line(13, 20, 13 + dx, 27, 'wood_light', 'outfit'); c.line(18, 20, 18 + dx, 27, 'wood_light', 'outfit')
    c.rect(14 + dx, 27, 17 + dx, 27, 'wood_light', 'outfit')
    c.rect(14 + dx, 28, 16 + dx, 30, 'skin_dark', 'body')
    for y, row in enumerate(_SIDE_HEAD_ROWS, 1):
        for x, ch in enumerate(row, 10):
            if ch in _SIDE_HEAD:
                c.dot(x, y, *_SIDE_HEAD[ch])
    c.outline('shadow')
    return c.px


def side_frames():
    return [_side_frame(f) for f in range(4)]


def portrait(c):
    from draw_portraits import face, eyes, nose
    c.ellipse(32, 68, 30, 23, 'candle', 'outfit', 'candle_dark', 'white')
    c.rect(29, 50, 35, 64, 'candle_dark', 'outfit')                     # collar seam
    c.poly([(22, 46), (32, 54), (42, 46), (44, 52), (32, 60), (20, 52)], 'candle', 'outfit')
    c.line(20, 52, 32, 60, 'candle_dark', 'outfit'); c.line(44, 52, 32, 60, 'candle_dark', 'outfit')
    face(c, 32, 27)
    # weathering: crow's feet and cheek lines
    c.line(19, 26, 21, 27, 'skin_dark'); c.line(43, 27, 45, 26, 'skin_dark')
    c.line(24, 34, 25, 38, 'skin_dark'); c.line(40, 34, 39, 38, 'skin_dark')
    # grey hair escaping at the sides
    c.rect(15, 18, 18, 34, 'fog_light', 'hair'); c.rect(46, 18, 49, 34, 'fog_light', 'hair')
    c.rect(15, 30, 16, 36, 'fog', 'hair'); c.rect(48, 30, 49, 36, 'fog', 'hair')
    # knitted cap with a rolled brim and ribbing
    c.hair_cap(32, 16, 18, 14, 'burgundy', 'plum_light', lambda x: 18, 'headwear')
    c.rect(14, 16, 50, 20, 'burg_dark', 'headwear')
    for x in range(16, 50, 3):
        c.line(x, 5, x, 15, 'burg_dark', 'headwear')
    c.ellipse(32, 3, 4, 2, 'burgundy', 'headwear', 'burg_dark', None)
    eyes(c, 32, 27, brow='fog_light')
    nose(c, 32, 32)
    c.line(28, 39, 36, 39, 'burg_dark'); c.dot(27, 38, 'skin_dark'); c.dot(37, 38, 'skin_dark')
    c.shift(0, 4)
    c.outline('shadow')
