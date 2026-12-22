"""Isolde (spirit): upright high-collared storm-night gown with a white sash, hair up with a pencil through the
bun, a brass-capped drafting tube carried at her side. Hem tapers into a wisp; cold rim outline."""
KIND = 'float'
WISP_Y = 41
BACK = 'fog_dark'
HEAD_Y = 17


def rows(c, x, y, rs, legend, layer):
    for dy, r in enumerate(rs):
        for dx, ch in enumerate(r):
            if ch in legend:
                c.dot(x + dx, y + dy, legend[ch], layer)


HAIR = {'H': 'fog_dark', 'h': 'fog', 'k': 'black'}
# x0=10, y0=5 (12 wide): hair drawn back off the face into a bun, no fringe
FRONT_ROWS = [
    "...hhhhh....",
    "..hHhHHHhh..",
    ".hHHHHHHHHk.",
    ".HHHHHHHHHk.",
    ".HHHk..kHHk.",
    ".HHk....kHk.",
    ".HH......Hk.",
    ".Hk......kk.",
]
BACK_ROWS = [
    "...hhhhh....",
    "..hHhHHHhh..",
    ".hHHHHHHHHk.",
    ".HHHHHHHHHk.",
    ".HHHHHHHHHk.",
    ".HHHHHHHHkk.",
    ".HHHHHHHHkk.",
    ".HHHHHHHHkk.",
    "..HHHHHHkk..",
    "...HHHHkk...",
]


def figure(c, back):
    # the drafting tube, slung behind the left shoulder and poking out above it (drawn first)
    c.line(5, 11, 9, 33, 'wood_light', 'prop', 3)
    c.line(7, 12, 11, 33, 'wood', 'prop')
    c.rect(3, 9, 6, 11, 'candle_dark', 'prop'); c.rect(3, 9, 4, 10, 'candle', 'prop')
    c.rect(8, 33, 11, 35, 'candle_dark', 'prop'); c.rect(8, 33, 9, 34, 'candle', 'prop')
    # skirt: a narrow waist, a long straight column to the hem, then a pointed wisp
    c.poly([(13, 27), (19, 27), (21, 34), (23, 41), (9, 41), (11, 34)], 'fog_light', 'outfit')
    c.poly([(9, 41), (11, 34), (13, 27), (14, 27), (12, 41)], 'white', 'outfit')                   # lit left fold
    c.poly([(18, 27), (19, 27), (21, 34), (23, 41), (18, 41)], 'fog', 'outfit')                    # shaded right
    c.line(16, 31, 16, 41, 'fog', 'outfit')
    c.line(13, 36, 13, 40, 'fog', 'outfit')
    c.rect(9, 40, 23, 41, 'fog', 'outfit')                                                         # hem band
    c.rect(9, 40, 12, 40, 'fog_light', 'outfit')
    # wisp
    for (y, a, b) in ((42, 11, 21), (43, 12, 20), (44, 13, 19), (45, 14, 18), (46, 15, 17)):
        c.rect(a, y, b, y, 'fog_light', 'outfit'); c.dot(b, y, 'fog', 'outfit'); c.dot(a, y, 'white', 'outfit') if y < 45 else None
    c.dot(16, 47, 'fog', 'outfit')
    # bodice and high collar
    c.poly([(12, 18), (20, 18), (21, 20), (20, 27), (12, 27), (11, 20)], 'fog_light', 'outfit')
    c.rect(11, 20, 11, 26, 'white', 'outfit'); c.rect(20, 21, 20, 26, 'fog', 'outfit')
    c.rect(13, 17, 19, 19, 'white', 'outfit'); c.rect(13, 19, 19, 19, 'parch_dark', 'outfit')      # lace collar
    if not back:
        c.line(16, 20, 16, 26, 'fog', 'outfit')
        for y in (21, 23, 25):
            c.dot(15, y, 'candle', 'prop')
    # tube strap across the chest
    if not back:
        c.line(12, 19, 20, 27, 'wood_dark', 'prop')
    else:
        c.line(12, 19, 20, 27, 'wood_dark', 'prop')
    # white sash with a bow and two tails at the right hip
    c.rect(12, 27, 20, 28, 'white', 'outfit'); c.rect(12, 28, 20, 28, 'parch_dark', 'outfit')
    c.rect(19, 28, 21, 30, 'white', 'outfit'); c.dot(20, 30, 'parch_dark', 'outfit')
    c.poly([(19, 30), (22, 30), (23, 36), (20, 36)], 'white', 'outfit'); c.line(19, 31, 19, 35, 'parch_dark', 'outfit')
    # arms: long fitted sleeves, white cuffs, small pale hands
    c.rect(9, 19, 11, 28, 'fog_light', 'outfit'); c.rect(9, 21, 9, 28, 'white', 'outfit'); c.rect(11, 21, 11, 28, 'fog', 'outfit')
    c.rect(9, 29, 11, 29, 'white', 'outfit'); c.rect(9, 30, 11, 32, 'parchment', 'body'); c.rect(11, 31, 11, 32, 'parch_dark', 'body')
    c.rect(21, 19, 23, 28, 'fog', 'outfit'); c.rect(21, 20, 21, 27, 'fog_light', 'outfit')
    c.rect(21, 29, 23, 29, 'parch_dark', 'outfit'); c.rect(21, 30, 23, 32, 'parchment', 'body'); c.rect(23, 31, 23, 32, 'parch_dark', 'body')
    # head
    c.ellipse(16, 12, 5.5, 6.5, 'parchment', 'body', 'parch_dark', 'white')
    # bun with a pencil through it
    c.ellipse(16, 5, 4, 3, 'fog_dark', 'hair', None, 'fog')
    c.line(17, 6, 22, 3, 'candle', 'prop'); c.dot(23, 3, 'black', 'prop'); c.dot(20, 5, 'candle_dark', 'prop')
    if back:
        rows(c, 10, 5, BACK_ROWS, HAIR, 'hair')
        return
    rows(c, 10, 5, FRONT_ROWS, HAIR, 'hair')
    c.dot(13, 13, 'black', 'body'); c.dot(19, 13, 'black', 'body')
    c.dot(13, 12, 'fog_dark', 'hair'); c.dot(14, 12, 'fog_dark', 'hair'); c.dot(18, 12, 'fog_dark', 'hair'); c.dot(19, 12, 'fog_dark', 'hair')
    c.dot(16, 15, 'parch_dark', 'body'); c.line(15, 17, 16, 17, 'plum_light', 'body')


def down(c):
    figure(c, False)
    c.outline('spec_dark')


def back(c):
    figure(c, True)
    c.outline('spec_dark')


def side(c):
    """Right-facing profile: drafting tube slung on her back, bun and pencil at the back of the head."""
    c.line(7, 11, 13, 33, 'wood_light', 'prop', 3)
    c.line(9, 12, 15, 33, 'wood', 'prop')
    c.rect(5, 9, 8, 11, 'candle_dark', 'prop'); c.rect(5, 9, 6, 10, 'candle', 'prop')
    c.rect(12, 33, 15, 35, 'candle_dark', 'prop'); c.rect(12, 33, 13, 34, 'candle', 'prop')
    # skirt and trailing wisp
    c.poly([(14, 27), (18, 27), (20, 34), (21, 41), (11, 41), (13, 34)], 'fog_light', 'outfit')
    c.poly([(14, 27), (15, 27), (13, 41), (11, 41), (13, 34)], 'fog', 'outfit')
    c.line(19, 30, 20, 39, 'white', 'outfit')
    c.line(16, 31, 15, 40, 'fog', 'outfit')
    c.rect(11, 40, 21, 41, 'fog', 'outfit')
    for (y, a, b) in ((42, 10, 19), (43, 9, 17), (44, 9, 15), (45, 8, 12)):
        c.rect(a, y, b, y, 'fog_light', 'outfit'); c.dot(a, y, 'fog', 'outfit'); c.dot(b, y, 'white', 'outfit')
    # bodice and high lace collar
    c.poly([(13, 18), (18, 18), (20, 21), (18, 27), (13, 27), (13, 21)], 'fog_light', 'outfit')
    c.line(13, 20, 13, 26, 'fog', 'outfit')
    c.rect(14, 17, 18, 19, 'white', 'outfit'); c.rect(14, 19, 18, 19, 'parch_dark', 'outfit')
    c.line(13, 19, 19, 25, 'wood_dark', 'prop')                  # tube strap
    for y in (21, 23):
        c.dot(19, y, 'candle', 'prop')
    # white sash, bow and tails behind
    c.rect(13, 27, 18, 28, 'white', 'outfit'); c.rect(13, 28, 18, 28, 'parch_dark', 'outfit')
    c.rect(11, 27, 13, 29, 'white', 'outfit')
    c.poly([(10, 30), (13, 30), (11, 36), (8, 36)], 'white', 'outfit'); c.line(11, 31, 10, 35, 'parch_dark', 'outfit')
    # near arm: long fitted sleeve, white cuff, small pale hand
    c.poly([(14, 19), (17, 19), (18, 28), (15, 28)], 'fog', 'outfit')
    c.line(15, 20, 16, 27, 'fog_light', 'outfit')
    c.rect(15, 29, 18, 29, 'white', 'outfit'); c.rect(16, 30, 18, 32, 'parchment', 'body'); c.rect(18, 31, 18, 32, 'parch_dark', 'body')
    # head in profile
    c.ellipse(16, 12, 5, 6, 'parchment', 'body', 'parch_dark', 'white')
    c.dot(21, 12, 'parchment', 'body'); c.dot(21, 13, 'parch_dark', 'body')
    # hair drawn back off the face into the bun
    for (y, a, b) in ((6, 12, 19), (7, 11, 20), (8, 10, 20), (9, 10, 18), (10, 10, 17), (11, 10, 15),
                      (12, 10, 15), (13, 10, 14), (14, 10, 14), (15, 11, 14), (16, 12, 13)):
        c.rect(a, y, b, y, 'fog_dark', 'hair')
    c.line(13, 7, 17, 6, 'fog', 'hair'); c.line(11, 11, 15, 8, 'fog', 'hair'); c.line(10, 13, 10, 15, 'black', 'hair')
    c.ellipse(12, 6, 4, 3, 'fog_dark', 'hair', None, 'fog')
    c.line(13, 7, 7, 4, 'candle', 'prop'); c.dot(6, 3, 'black', 'prop'); c.dot(9, 4, 'candle_dark', 'prop')
    c.dot(14, 8, 'candle', 'prop'); c.dot(15, 8, 'candle_dark', 'prop')
    c.dot(19, 12, 'black', 'body'); c.line(18, 11, 20, 11, 'fog_dark', 'hair')
    c.dot(18, 14, 'parch_dark', 'body'); c.line(19, 16, 20, 16, 'plum_light', 'body')
    c.outline('spec_dark')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    # fitted storm-night bodice; a brass-capped tube slung over one shoulder, its strap across the chest
    c.ellipse(32, 68, 26, 22, 'fog_light', 'outfit', 'fog', None)
    c.line(47, 52, 52, 34, 'wood_light', 'prop', 4)
    c.line(50, 52, 55, 34, 'wood', 'prop')
    c.rect(51, 30, 55, 34, 'candle_dark', 'prop'); c.rect(51, 30, 52, 31, 'candle', 'prop')
    c.line(44, 46, 18, 64, 'wood_dark', 'prop', 3)
    c.line(44, 46, 18, 64, 'wood', 'prop')
    c.line(32, 52, 32, 64, 'fog', 'outfit')
    for y in (55, 59, 63):
        c.dot(31, y, 'candle', 'prop')
    face(c, 32, 26, skin='parchment', shade='parch_dark', light='white')
    c.rect(24, 44, 40, 51, 'white', 'outfit'); c.rect(24, 50, 40, 51, 'parch_dark', 'outfit')    # high lace collar
    c.rect(24, 44, 25, 50, 'parchment', 'outfit')
    for x in (27, 30, 33, 36):
        c.dot(x, 46, 'parch_dark', 'outfit')
    # hair drawn back tight, centre-parted, into a high bun with a pencil through it
    c.hair_cap(32, 15, 17, 14, 'fog_dark', 'fog', lambda x: 17 + abs(x - 32) * 0.25)
    c.ellipse(32, 5, 8, 5.5, 'fog_dark', 'hair', None, 'fog')
    c.rect(15, 16, 18, 30, 'fog_dark', 'hair'); c.rect(46, 16, 49, 30, 'fog_dark', 'hair')
    c.rect(15, 16, 16, 24, 'fog', 'hair')
    c.line(32, 9, 32, 17, 'black', 'hair')
    c.line(22, 14, 28, 9, 'fog', 'hair'); c.line(36, 9, 44, 13, 'fog', 'hair'); c.line(40, 12, 47, 18, 'fog', 'hair')
    c.line(33, 10, 48, 1, 'candle', 'prop', 2)                                                      # the pencil
    c.dot(49, 0, 'black', 'prop'); c.dot(47, 2, 'candle_dark', 'prop'); c.dot(40, 6, 'candle_dark', 'prop'); c.dot(41, 5, 'candle_dark', 'prop')
    eyes(c, 32, 26, brow='black')
    nose(c, 32, 31)
    mouth(c, 32, 38, 'burg_dark')
    c.shift(0, 4)
    c.outline('spec_dark')
