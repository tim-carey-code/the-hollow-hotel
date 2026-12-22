"""Adrian: tousled blond hair, loosened cravat, long plum coat, rolled sheet music held out at his side."""
KIND = 'legs'
LEG_Y = 41
BACK = 'candle_dark'
HEAD_Y = 16




def rows(c, x, y, rs, legend, layer):
    for dy, r in enumerate(rs):
        for dx, ch in enumerate(r):
            if ch in legend:
                c.dot(x + dx, y + dy, legend[ch], layer)


HAIR = {'H': 'candle_dark', 'h': 'candle', 'd': 'wood'}
HAIR_ROWS = [
    ".....h...h....h...",
    "...hhhh.hhHh.hhH..",
    "..hhhHHhHhHHHhHHh.",
    "..hhHHHHHHHHHHHHHd",
    ".hhHHHHHHHHHHHHHHd",
    "hhHHHHHHHHHHHHHHHd",
    ".hHHHHHHHHHHHHHHdd",
    "..HHH.HH......HHd.",
    "..HH..........Hd..",
    "..H............d..",
]
BACK_ROWS = [
    ".....h...h....h...",
    "...hhhh.hhHh.hhH..",
    "..hhhHHhHhHHHhHHh.",
    "..hhHHHHHHHHHHHHHd",
    ".hhHHHHHHHHHHHHHHd",
    "hhHHHHHHHHHHHHHHHd",
    ".hHHHHHHHHHHHHHHdd",
    "..HHHHHHHHHHHHHHd.",
    "..HHHHHHHHHHHHHdd.",
    "..HHHHHHHHHHHHdd..",
    "...HHHHHHHHHHdd...",
    "....HHHHHHHHdd....",
]


def figure(c, back):
    # trousers and boots
    c.rect(12, 41, 15, 44, 'fog', 'outfit'); c.rect(17, 41, 20, 44, 'fog', 'outfit')
    c.rect(15, 41, 15, 44, 'fog_dark', 'outfit'); c.rect(20, 41, 20, 44, 'fog_dark', 'outfit')
    c.rect(11, 45, 15, 46, 'black', 'outfit'); c.rect(17, 45, 21, 46, 'black', 'outfit')
    # long coat: narrow shoulders, a flare to the knee
    c.poly([(12, 17), (20, 17), (22, 19), (21, 28), (27, 40), (5, 40), (11, 28), (10, 19)], 'plum', 'outfit')
    c.poly([(10, 19), (12, 17), (13, 28), (11, 28), (5, 40), (13, 40)], 'plum_light', 'outfit')    # lit left side
    c.poly([(19, 24), (22, 19), (21, 28), (27, 40), (19, 40)], 'plum_dark', 'outfit')              # shaded right side
    c.rect(5, 39, 27, 40, 'plum_dark', 'outfit')                                                   # hem
    c.line(16, 29, 16, 40, 'plum_dark', 'outfit')                                                  # centre
    if not back:
        c.poly([(13, 17), (19, 17), (16, 29)], 'white', 'outfit')                                  # shirt
        c.poly([(14, 29), (18, 29), (16, 33), (16, 29)], 'plum_dark', 'outfit')
        c.line(13, 17, 15, 27, 'plum_light', 'outfit'); c.line(19, 17, 17, 27, 'plum_dark', 'outfit')   # lapels
        c.line(16, 18, 15, 25, 'parchment', 'outfit'); c.dot(16, 19, 'burg_dark', 'prop')              # loosened cravat
        c.dot(16, 20, 'burg_dark', 'prop')
        c.dot(15, 30, 'candle', 'prop'); c.dot(15, 34, 'candle', 'prop')                           # buttons
    else:
        c.rect(14, 17, 18, 18, 'white', 'outfit')
        c.line(16, 20, 16, 40, 'plum_dark', 'outfit')
        c.dot(13, 30, 'candle', 'prop'); c.dot(19, 30, 'candle', 'prop')                           # waist buttons
    # arms: sleeves hang outside the coat, cuffs and hands
    c.rect(8, 19, 11, 31, 'plum', 'outfit'); c.rect(8, 19, 8, 31, 'plum_light', 'outfit'); c.rect(11, 20, 11, 31, 'plum_dark', 'outfit')
    c.rect(8, 31, 11, 31, 'parchment', 'outfit'); c.rect(9, 32, 10, 34, 'skin', 'body')
    c.rect(21, 19, 24, 31, 'plum_dark', 'outfit'); c.rect(21, 20, 22, 30, 'plum', 'outfit')
    c.rect(21, 31, 24, 31, 'parch_dark', 'outfit'); c.rect(22, 32, 24, 34, 'skin', 'body')
    # rolled sheet music in the right fist, pointing out and up
    c.line(25, 34, 30, 21, 'parchment', 'prop', 2)
    c.line(26, 34, 31, 21, 'parch_dark', 'prop')
    c.dot(30, 20, 'parch_dark', 'prop'); c.dot(31, 20, 'parch_dark', 'prop')
    c.dot(27, 29, 'candle_dark', 'prop'); c.dot(28, 28, 'candle_dark', 'prop')                     # the ribbon
    c.dot(24, 33, 'skin', 'body'); c.dot(25, 33, 'skin_dark', 'body')
    # head
    c.ellipse(16, 11, 6, 6.5, 'skin', 'body', 'skin_dark', 'parchment')
    if back:
        rows(c, 7, 2, BACK_ROWS, HAIR, 'hair')
        return
    rows(c, 7, 2, HAIR_ROWS, HAIR, 'hair')
    c.dot(13, 12, 'black', 'body'); c.dot(19, 12, 'black', 'body')
    c.dot(13, 11, 'candle_dark', 'hair'); c.dot(14, 11, 'candle_dark', 'hair'); c.dot(18, 11, 'candle_dark', 'hair'); c.dot(19, 11, 'candle_dark', 'hair')
    c.dot(16, 14, 'skin_dark', 'body'); c.line(15, 16, 17, 16, 'burg_dark', 'body')


def down(c):
    figure(c, False)
    c.outline('shadow')


def back(c):
    figure(c, True)
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    # shoulders in a plum coat, white shirt open at the throat
    c.ellipse(32, 68, 28, 22, 'plum', 'outfit', 'plum_dark', 'plum_light')
    c.poly([(24, 46), (40, 46), (37, 64), (27, 64)], 'white', 'outfit')
    c.poly([(14, 64), (17, 52), (24, 46), (27, 49), (26, 64)], 'plum_light', 'outfit')       # lapels
    c.poly([(50, 64), (47, 52), (40, 46), (37, 49), (38, 64)], 'plum_dark', 'outfit')
    c.line(27, 49, 26, 64, 'plum', 'outfit'); c.line(37, 49, 38, 64, 'plum', 'outfit')
    face(c, 32, 26)
    c.rect(27, 46, 37, 48, 'white', 'outfit')                                                # shirt collar
    c.poly([(26, 44), (30, 48), (26, 50)], 'white', 'outfit'); c.poly([(38, 44), (34, 48), (38, 50)], 'parchment', 'outfit')
    # loosened cravat: a slack knot and one tail hanging off-centre
    c.rect(30, 48, 33, 50, 'parchment', 'outfit'); c.rect(33, 48, 33, 50, 'parch_dark', 'outfit')
    c.poly([(30, 50), (35, 50), (36, 64), (31, 64)], 'parchment', 'outfit')
    c.line(35, 51, 36, 63, 'parch_dark', 'outfit'); c.line(30, 50, 31, 63, 'white', 'outfit')
    c.dot(32, 49, 'burg_dark', 'prop')
    # tousled hair
    c.hair_cap(32, 15, 18, 15, 'candle_dark', 'candle', lambda x: 18 + (x - 32) * 0.15 if x > 28 else 21 - (28 - x) * 0.3)
    c.rect(14, 16, 18, 27, 'candle_dark', 'hair'); c.rect(46, 16, 50, 27, 'candle_dark', 'hair')
    c.rect(14, 16, 15, 24, 'candle', 'hair'); c.rect(49, 20, 50, 27, 'wood', 'hair')
    for pts, col in (([(17, 10), (19, 1), (26, 8)], 'candle'), ([(25, 6), (29, 0), (35, 5)], 'candle_dark'),
                     ([(33, 5), (40, 0), (43, 8)], 'candle'), ([(41, 8), (50, 3), (49, 15)], 'candle_dark'),
                     ([(18, 22), (10, 14), (17, 10)], 'candle_dark'), ([(48, 18), (54, 12), (49, 10)], 'candle_dark'),
                     ([(21, 18), (27, 17), (24, 24)], 'candle_dark'), ([(33, 16), (39, 17), (35, 22)], 'candle_dark'),
                     ([(39, 17), (44, 18), (43, 22)], 'candle')):
        c.poly(pts, col, 'hair')
    for (a, b, d, e) in ((28, 4, 27, 16), (37, 4, 38, 15), (44, 9, 46, 18), (21, 9, 20, 16)):
        c.line(a, b, d, e, 'wood', 'hair')
    eyes(c, 32, 26, brow='wood')
    nose(c, 32, 31)
    mouth(c, 32, 38, 'burg_dark')
    # rolled sheet music at the shoulder
    c.line(53, 62, 58, 50, 'parchment', 'prop', 3)
    c.line(55, 62, 60, 50, 'parch_dark', 'prop')
    c.dot(55, 56, 'candle_dark', 'prop'); c.dot(56, 55, 'candle_dark', 'prop')
    c.shift(0, 4)
    c.outline('shadow')


# right-facing profile head: tousled fringe to the front, long at the nape, one eye and a nose
SIDE_HAIR_ROWS = [
    "....h...h...h...",
    "..hhhh.hhHhhHh..",
    ".hhHHHhHhHHHHhh.",
    ".hHHHHHHHHHHHHHh",
    "hhHHHHHHHHHHHHHd",
    "hHHHHHHHHHHHH...",
    ".HHHHHHHHH.HH...",
    "dHHHHHHH........",
    ".dHHHHH.........",
    ".d.HHH..........",
]


def _side(f):
    from cast_lib import new_fig
    c = new_fig()
    # far arm with the rolled sheet music, held out ahead
    swing = {1: -1, 3: 1}.get(f, 0)
    c.line(21 + swing, 34, 26 + swing, 22, 'parchment', 'prop', 2)
    c.line(23 + swing, 34, 28 + swing, 22, 'parch_dark', 'prop')
    c.dot(23 + swing, 29, 'candle_dark', 'prop'); c.dot(24 + swing, 28, 'candle_dark', 'prop')
    c.rect(19 + swing, 32, 22 + swing, 33, 'skin_dark', 'body')
    # legs
    if f in (0, 2):
        c.rect(13, 40, 18, 44, 'fog', 'outfit'); c.rect(13, 40, 14, 44, 'fog_dark', 'outfit')
        c.rect(13, 45, 20, 46, 'black', 'outfit')
    else:
        near, far = ('fog', 'fog_dark') if f == 1 else ('fog_dark', 'fog')
        c.poly([(12, 40), (16, 40), (12, 45), (8, 45)], far, 'outfit')      # trailing leg
        c.poly([(15, 40), (19, 40), (23, 45), (19, 45)], near, 'outfit')    # leading leg
        c.rect(7, 44, 11, 46, 'black', 'outfit'); c.rect(19, 45, 24, 46, 'black', 'outfit')
    # long coat: narrow in profile, tail flaring behind
    flare = 1 if f in (1, 3) else 0
    c.poly([(13, 17), (18, 17), (20, 20), (19, 28), (22 + flare, 41), (8 - flare, 41), (12, 28), (12, 20)], 'plum', 'outfit')
    c.poly([(12, 20), (13, 17), (13, 28), (10 - flare, 41), (8 - flare, 41), (12, 28)], 'plum_dark', 'outfit')
    c.rect(9 - flare, 39, 21 + flare, 40, 'plum_dark', 'outfit')
    c.line(18, 29, 20, 39, 'plum_light', 'outfit')
    # shirt front and loosened cravat
    c.line(18, 17, 18, 26, 'white', 'outfit'); c.line(19, 19, 19, 23, 'white', 'outfit')
    c.dot(19, 19, 'burg_dark', 'prop'); c.dot(19, 20, 'burg_dark', 'prop'); c.dot(19, 24, 'parchment', 'outfit')
    c.dot(19, 30, 'candle', 'prop'); c.dot(19, 34, 'candle', 'prop')
    # near arm, swinging
    ax = 13 + {1: 1, 3: -1}.get(f, 0)
    c.poly([(13, 19), (17, 19), (ax + 4, 31), (ax, 31)], 'plum_light', 'outfit')
    c.line(17, 21, ax + 4, 31, 'plum_dark', 'outfit'); c.line(12, 21, ax - 1, 31, 'plum_dark', 'outfit')
    c.rect(ax, 31, ax + 3, 31, 'parchment', 'outfit'); c.rect(ax + 1, 32, ax + 3, 34, 'skin', 'body')
    # head
    c.ellipse(16, 11, 6, 6.5, 'skin', 'body', 'skin_dark', 'parchment')
    c.dot(22, 12, 'skin', 'body'); c.dot(22, 13, 'skin', 'body')            # nose
    rows(c, 8, 2, SIDE_HAIR_ROWS, HAIR, 'hair')
    c.dot(19, 11, 'candle_dark', 'hair'); c.dot(20, 11, 'candle_dark', 'hair')
    c.dot(20, 12, 'black', 'body')
    c.dot(14, 12, 'skin_dark', 'body'); c.dot(14, 13, 'skin_dark', 'body')  # ear
    c.dot(19, 15, 'burg_dark', 'body'); c.dot(20, 15, 'burg_dark', 'body')
    c.outline('shadow')
    return c.px


def side_frames():
    return [_side(f) for f in range(4)]
