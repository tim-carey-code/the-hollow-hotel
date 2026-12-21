"""Harold Pike: tall and stooped, tweed, cane, spectacles. (Worked example for the other cast modules.)"""
KIND = 'legs'
LEG_Y = 34
BACK = 'parch_dark'
HEAD_Y = 14


def down(c):
    # legs: narrow tweed trousers, dark brogues
    c.rect(11, 34, 14, 44, 'wood_dark', 'outfit'); c.rect(17, 34, 20, 44, 'wood_dark', 'outfit')
    c.rect(11, 34, 12, 44, 'wood', 'outfit'); c.rect(17, 34, 18, 44, 'wood', 'outfit')
    c.rect(10, 45, 14, 46, 'black', 'outfit'); c.rect(17, 45, 21, 46, 'black', 'outfit')
    # long tweed jacket, narrow shoulders, slightly hunched (shoulders rise toward the neck)
    c.poly([(11, 17), (21, 17), (24, 22), (24, 36), (8, 36), (8, 22)], 'wood', 'outfit')
    c.rect(8, 22, 10, 35, 'wood_light', 'outfit')            # lit left side
    c.rect(22, 22, 24, 35, 'wood_dark', 'outfit')            # shaded right side
    c.rect(8, 34, 24, 36, 'wood_dark', 'outfit')             # hem
    c.line(16, 20, 16, 35, 'wood_dark', 'outfit')            # front opening
    for y in (24, 28, 32):
        c.dot(15, y, 'candle_dark', 'prop')                  # buttons
    c.rect(13, 17, 19, 19, 'white', 'outfit')                # shirt collar
    # arms: left hangs, right holds the cane
    c.rect(6, 21, 8, 32, 'wood', 'outfit'); c.rect(6, 33, 8, 35, 'skin', 'body')
    c.rect(24, 21, 26, 30, 'wood_dark', 'outfit'); c.rect(24, 31, 26, 33, 'skin', 'body')
    # cane: rooked handle at the hand, to the floor
    c.line(26, 32, 26, 46, 'wood_dark', 'prop'); c.line(26, 46, 27, 46, 'black', 'prop')
    c.dot(25, 31, 'candle_dark', 'prop'); c.dot(26, 31, 'candle', 'prop')
    # head: long face, sparse white hair, spectacles
    c.ellipse(16, 10, 6, 7, 'skin', 'body', 'skin_dark', 'parchment')
    c.rect(10, 5, 22, 6, 'parch_dark', 'hair'); c.rect(9, 7, 10, 11, 'parch_dark', 'hair'); c.rect(22, 7, 23, 11, 'parch_dark', 'hair')
    c.rect(13, 3, 19, 4, 'white', 'hair')
    for ex in (13, 18):
        c.rect(ex, 9, ex + 2, 11, 'white', 'prop')           # lenses
        c.dot(ex + 1, 10, 'black', 'body')
    c.line(15, 10, 16, 10, 'black', 'prop')
    c.line(14, 14, 18, 14, 'skin_dark', 'body')
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    c.ellipse(32, 68, 28, 22, 'wood', 'outfit', 'wood_dark', 'wood_light')
    c.poly([(20, 64), (26, 48), (32, 54), (38, 48), (44, 64)], 'wood_dark', 'outfit')
    c.rect(27, 44, 37, 50, 'white', 'outfit')
    c.line(26, 50, 32, 56, 'burg_dark', 'outfit'); c.line(38, 50, 32, 56, 'burg_dark', 'outfit')
    face(c, 32, 26)
    c.hair_cap(32, 15, 17, 14, 'parch_dark', 'white', lambda x: 22 - abs(x - 32) * 0.3)
    c.rect(15, 16, 17, 28, 'parch_dark', 'hair'); c.rect(47, 16, 49, 28, 'parch_dark', 'hair')
    eyes(c, 32, 26, brow='parch_dark')
    for sx in (-7, 7):
        c.rect(32 + sx - 4, 24, 32 + sx + 4, 24, 'wood_dark', 'prop'); c.rect(32 + sx - 4, 30, 32 + sx + 4, 30, 'wood_dark', 'prop')
        c.rect(32 + sx - 4, 24, 32 + sx - 4, 30, 'wood_dark', 'prop'); c.rect(32 + sx + 4, 24, 32 + sx + 4, 30, 'wood_dark', 'prop')
    c.line(32 - 3, 27, 32 + 3, 27, 'wood_dark', 'prop')
    nose(c, 32, 31)
    mouth(c, 32, 38)
    c.shift(0, 4)
    c.outline('shadow')
