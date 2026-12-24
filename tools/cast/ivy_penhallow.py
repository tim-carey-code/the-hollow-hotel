"""Ivy Penhallow: widow in a plum dress, broad feathered hat, spectacles and a cane."""
KIND = 'skirt'
HEM_Y = 42
BACK = 'plum_dark'
HEAD_Y = 15


def _brim(c, y):
    c.rect(6, y, 25, y + 1, 'plum_dark', 'headwear')
    c.rect(7, y, 14, y, 'plum', 'headwear')
    c.rect(20, y + 1, 25, y + 1, 'black', 'headwear')


def figure(c, back):
    # long widow's dress with a modest bustle
    c.poly([(12, 25), (20, 25), (25, 41), (26, 44), (6, 44), (7, 41)], 'plum_dark', 'outfit')
    c.poly([(7, 41), (12, 25), (14, 25), (10, 44), (6, 44)], 'plum', 'outfit')
    c.line(16, 30, 16, 43, 'black', 'outfit')
    c.rect(6, 43, 26, 44, 'black', 'outfit')
    c.rect(7, 43, 12, 43, 'plum', 'outfit')
    # high collar and buttons
    c.rect(11, 21, 21, 26, 'plum_dark', 'outfit')
    c.rect(11, 21, 14, 22, 'plum', 'outfit')
    if not back:
        c.rect(12, 22, 15, 23, 'white', 'outfit')
        for y in (27, 30, 33):
            c.dot(15, y, 'candle_dark', 'prop')
        c.rect(18, 24, 21, 25, 'black', 'outfit')       # mourning brooch
        c.dot(19, 24, 'candle', 'prop')
    # arms; right hand resting on the cane
    c.rect(8, 23, 10, 31, 'plum_dark', 'outfit'); c.rect(8, 23, 8, 31, 'plum', 'outfit')
    c.rect(8, 32, 10, 33, 'parchment', 'body')
    c.rect(22, 23, 24, 29, 'plum_dark', 'outfit'); c.rect(24, 25, 24, 29, 'black', 'outfit')
    c.rect(23, 30, 25, 32, 'parchment', 'body')
    c.line(24, 31, 24, 46, 'wood_dark', 'prop')
    c.dot(24, 47, 'black', 'prop'); c.dot(25, 47, 'black', 'prop')
    c.line(22, 30, 24, 30, 'candle_dark', 'prop')
    # head, grey hair in a low bun, spectacles
    c.ellipse(16, 12, 5, 6, 'parchment', 'body', 'parch_dark', 'white')
    if back:
        c.ellipse(16, 12, 5, 6, 'parch_dark', 'hair')
        c.line(13, 10, 18, 15, 'plum_dark', 'hair')
        c.ellipse(16, 18, 4, 3, 'parch_dark', 'hair')
        return
    c.rect(10, 8, 12, 14, 'parch_dark', 'hair'); c.rect(20, 8, 22, 14, 'parch_dark', 'hair')
    c.dot(13, 12, 'black', 'body'); c.dot(19, 12, 'black', 'body')
    for ex in (11, 16):
        c.rect(ex, 11, ex + 3, 13, 'candle_dark', 'prop'); c.dot(ex + 1, 12, 'black', 'body')
    c.line(14, 12, 16, 12, 'candle_dark', 'prop'); c.line(15, 15, 17, 15, 'parch_dark', 'body')
    c.ellipse(16, 18, 4, 3, 'parch_dark', 'hair')
    # broad hat brim and domed crown, with a tall feather on the right
    c.rect(11, 10, 10, 10, 'shadow', 'headwear')
    _brim(c, 7)
    c.ellipse(16, 2, 6, 5, 'plum_dark', 'headwear', 'black', 'plum')
    c.rect(11, 2, 21, 6, 'plum_dark', 'headwear')
    c.rect(12, 3, 16, 3, 'plum', 'headwear')
    c.rect(9, 6, 23, 7, 'black', 'headwear')
    c.dot(16, 4, 'candle', 'headwear')
    c.line(23, 7, 28, 1, 'parch_dark', 'prop', 2); c.line(25, 6, 30, 3, 'white', 'prop')
    c.line(26, 3, 27, 0, 'fog', 'prop')


def down(c):
    figure(c, False)
    c.outline('shadow')


def back(c):
    figure(c, True)
    c.rect(7, 7, 24, 8, 'black', 'headwear')
    c.ellipse(16, 2, 6, 5, 'plum_dark', 'headwear', 'black', 'plum')
    c.line(23, 7, 28, 1, 'parch_dark', 'prop', 2); c.line(25, 6, 30, 3, 'white', 'prop')
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    c.ellipse(32, 70, 28, 22, 'plum_dark', 'outfit', 'black', 'plum')
    c.poly([(16, 62), (25, 48), (32, 55), (39, 48), (48, 62)], 'plum_dark', 'outfit')
    c.line(26, 56, 32, 62, 'plum', 'outfit'); c.line(38, 56, 32, 62, 'black', 'outfit')
    face(c, 32, 27, skin='parchment', shade='parch_dark', light='white')
    c.rect(20, 20, 23, 35, 'parch_dark', 'hair'); c.rect(41, 20, 44, 35, 'parch_dark', 'hair')
    eyes(c, 32, 27, brow='parch_dark')
    nose(c, 32, 32); mouth(c, 32, 39, 'burg_dark')
    # spectacles
    for sx in (-7, 7):
        c.rect(32 + sx - 5, 25, 32 + sx + 5, 25, 'candle_dark', 'prop')
        c.rect(32 + sx - 5, 31, 32 + sx + 5, 31, 'candle_dark', 'prop')
        c.rect(32 + sx - 5, 25, 32 + sx - 5, 31, 'candle_dark', 'prop')
        c.rect(32 + sx + 5, 25, 32 + sx + 5, 31, 'candle_dark', 'prop')
    c.line(27, 28, 37, 28, 'candle_dark', 'prop')
    # hat: wide brim, domed crown, veil dots
    c.rect(11, 14, 53, 16, 'black', 'headwear'); c.rect(13, 13, 50, 14, 'plum_dark', 'headwear')
    c.ellipse(32, 7, 15, 11, 'plum_dark', 'headwear', 'black', 'plum')
    c.rect(18, 7, 46, 15, 'plum_dark', 'headwear')
    c.rect(19, 6, 29, 6, 'plum', 'headwear'); c.rect(17, 15, 47, 16, 'black', 'headwear')
    for x in range(15, 51, 4):
        c.dot(x, 18 + (x % 3), 'fog', 'prop'); c.dot(x + 1, 22 + (x % 2), 'fog', 'prop')
    # tall feather sweeping upper-right
    c.line(44, 13, 56, 2, 'parch_dark', 'prop', 2); c.line(47, 11, 59, 5, 'white', 'prop')
    c.line(49, 4, 57, 1, 'fog', 'prop')
    # mourning brooch at the throat
    c.rect(28, 55, 36, 61, 'black', 'prop'); c.dot(32, 58, 'candle', 'prop')
    c.shift(0, 3)
    c.outline('shadow')
