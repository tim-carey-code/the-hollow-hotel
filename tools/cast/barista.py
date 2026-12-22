"""Tilly Penn, the cafe barista: mustard polka-dot headscarf, blue dress, white apron, tea tray."""
KIND = 'skirt'
HEM_Y = 40
BACK = 'black'
HEAD_Y = 21


def _cut(c, r0, n):
    """Remove n rows starting at r0 and drop everything above them down (shortens the figure)."""
    new = {}
    for (x, y), v in c.px.items():
        if y < r0:
            new[(x, y + n)] = v
        elif y >= r0 + n:
            new[(x, y)] = v
    c.px = new


def down(c):
    # long flared skirt, boots peeking out
    c.poly([(11, 28), (21, 28), (25, 44), (7, 44)], 'fog', 'outfit')
    c.poly([(11, 28), (13, 28), (11, 44), (7, 44)], 'fog_light', 'outfit')
    c.poly([(20, 28), (21, 28), (25, 44), (22, 44)], 'fog_dark', 'outfit')
    c.rect(7, 43, 25, 44, 'fog_dark', 'outfit')
    c.rect(11, 45, 14, 46, 'black', 'outfit'); c.rect(18, 45, 21, 46, 'black', 'outfit')
    # bodice
    c.rect(11, 18, 21, 28, 'fog', 'outfit')
    c.rect(11, 19, 12, 28, 'fog_light', 'outfit'); c.rect(20, 19, 21, 28, 'fog_dark', 'outfit')
    # white apron: bib, waist tie, skirt panel
    c.rect(13, 20, 19, 27, 'white', 'outfit')
    c.poly([(12, 27), (20, 27), (22, 43), (10, 43)], 'white', 'outfit')
    c.rect(12, 27, 20, 27, 'parch_dark', 'outfit')
    c.poly([(19, 27), (20, 27), (22, 43), (20, 43)], 'parchment', 'outfit')
    c.rect(10, 43, 22, 43, 'parch_dark', 'outfit')
    c.dot(11, 28, 'parch_dark', 'outfit'); c.dot(21, 28, 'parch_dark', 'outfit')
    c.line(13, 20, 12, 18, 'parch_dark', 'outfit'); c.line(19, 20, 20, 18, 'parch_dark', 'outfit')
    c.rect(14, 31, 18, 33, 'parchment', 'outfit'); c.rect(14, 31, 18, 31, 'parch_dark', 'outfit')   # pocket
    c.dot(16, 23, 'candle', 'prop')
    # arms: left hangs, right (viewer's) bent to hold the tray
    c.rect(8, 19, 10, 25, 'fog_light', 'outfit'); c.rect(8, 26, 10, 29, 'skin_dark', 'body')
    c.rect(22, 19, 24, 24, 'fog_dark', 'outfit'); c.rect(22, 25, 26, 26, 'fog_dark', 'outfit')
    c.rect(25, 27, 27, 28, 'skin_dark', 'body')
    # tray with a teacup and a pot
    c.rect(22, 29, 31, 29, 'wood_light', 'prop'); c.rect(22, 30, 31, 30, 'wood_dark', 'prop')
    c.rect(24, 25, 26, 28, 'white', 'prop'); c.dot(27, 26, 'white', 'prop'); c.dot(24, 25, 'parch_dark', 'prop')
    c.rect(28, 26, 30, 28, 'burgundy', 'prop'); c.dot(28, 26, 'plum_light', 'prop'); c.dot(31, 27, 'burgundy', 'prop'); c.dot(29, 25, 'burg_dark', 'prop')
    # head: warm brown skin, mustard polka-dot scarf knotted at the top, curls at the nape
    c.ellipse(16, 13, 5, 5, 'skin_dark', 'body', 'wood_light', 'skin')
    c.rect(10, 11, 11, 15, 'black', 'hair'); c.rect(21, 11, 22, 15, 'black', 'hair')
    c.rect(11, 6, 21, 10, 'candle', 'headwear'); c.rect(10, 8, 22, 10, 'candle', 'headwear'); c.rect(12, 5, 20, 5, 'candle', 'headwear')
    c.rect(19, 6, 22, 10, 'candle_dark', 'headwear')
    c.rect(11, 10, 21, 10, 'candle_dark', 'headwear')
    for (x, y) in ((13, 7), (17, 7), (15, 9), (19, 9), (11, 9)):
        c.dot(x, y, 'burgundy', 'headwear')
    c.rect(8, 4, 11, 6, 'candle', 'headwear'); c.rect(7, 5, 8, 7, 'candle_dark', 'headwear')   # knot and tail
    c.dot(11, 5, 'candle_dark', 'headwear')
    c.dot(14, 12, 'black', 'body'); c.dot(18, 12, 'black', 'body')
    c.dot(16, 14, 'wood_light', 'body')
    c.line(15, 16, 17, 16, 'burg_dark', 'body'); c.dot(14, 15, 'wood_light', 'body'); c.dot(18, 15, 'wood_light', 'body')
    _cut(c, 21, 3)
    c.outline('shadow')


def back(c):
    down(c)
    for (x, y), (col, layer) in list(c.px.items()):
        if y <= HEAD_Y and layer in ('body', 'prop') and col in ('skin', 'skin_dark', 'wood_light', 'burgundy', 'burg_dark', 'black', 'parchment', 'white'):
            c.px[(x, y)] = ('black', 'hair')


def side(c):
    """Right-facing profile: scarf knot at the back of the crown, tray held out in front."""
    # skirt, fuller behind, boots peeking out
    c.poly([(13, 28), (19, 28), (22, 44), (9, 44)], 'fog', 'outfit')
    c.poly([(13, 28), (14, 28), (12, 44), (9, 44)], 'fog_dark', 'outfit')
    c.rect(9, 43, 22, 44, 'fog_dark', 'outfit')
    c.rect(12, 45, 15, 46, 'black', 'outfit'); c.rect(17, 45, 21, 46, 'black', 'outfit')
    # bodice
    c.rect(13, 18, 19, 28, 'fog', 'outfit'); c.rect(13, 19, 13, 28, 'fog_dark', 'outfit')
    # apron seen edge-on down the front, tied behind
    c.rect(18, 20, 19, 27, 'white', 'outfit')
    c.poly([(17, 27), (20, 27), (23, 43), (17, 43)], 'white', 'outfit')
    c.line(17, 29, 17, 42, 'parch_dark', 'outfit'); c.rect(17, 43, 23, 43, 'parch_dark', 'outfit')
    c.rect(13, 27, 20, 27, 'parch_dark', 'outfit')
    c.rect(11, 27, 12, 28, 'white', 'outfit'); c.line(11, 29, 10, 33, 'parchment', 'outfit')   # bow at the back
    # near arm bent forward to the tray
    c.rect(14, 19, 17, 24, 'fog_light', 'outfit'); c.rect(15, 25, 21, 26, 'fog_light', 'outfit')
    c.rect(22, 25, 23, 28, 'skin_dark', 'body')
    c.rect(20, 29, 30, 29, 'wood_light', 'prop'); c.rect(20, 30, 30, 30, 'wood_dark', 'prop')
    c.rect(24, 25, 25, 28, 'white', 'prop'); c.dot(26, 26, 'white', 'prop'); c.dot(24, 25, 'parch_dark', 'prop')
    c.rect(27, 26, 29, 28, 'burgundy', 'prop'); c.dot(27, 26, 'plum_light', 'prop'); c.dot(30, 27, 'burgundy', 'prop'); c.dot(28, 25, 'burg_dark', 'prop')
    # head: face to the right, curls at the nape, one eye, nose
    c.ellipse(16, 13, 5, 5, 'skin_dark', 'body', 'wood_light', 'skin')
    c.dot(21, 13, 'skin_dark', 'body')
    c.rect(11, 10, 14, 15, 'black', 'hair'); c.rect(12, 16, 13, 16, 'black', 'hair'); c.rect(15, 11, 15, 12, 'black', 'hair')
    c.dot(19, 12, 'black', 'body')
    c.line(19, 16, 20, 16, 'burg_dark', 'body'); c.dot(18, 15, 'wood_light', 'body')
    # mustard polka-dot scarf, knot and tail at the back
    c.rect(11, 6, 20, 10, 'candle', 'headwear'); c.rect(10, 8, 21, 10, 'candle', 'headwear'); c.rect(12, 5, 19, 5, 'candle', 'headwear')
    c.rect(10, 10, 16, 11, 'candle_dark', 'headwear'); c.rect(17, 10, 21, 10, 'candle_dark', 'headwear')
    for (x, y) in ((13, 7), (17, 7), (15, 9), (19, 9), (11, 9)):
        c.dot(x, y, 'burgundy', 'headwear')
    c.rect(8, 4, 11, 6, 'candle', 'headwear'); c.rect(7, 5, 8, 8, 'candle_dark', 'headwear')
    c.dot(11, 5, 'candle_dark', 'headwear')
    _cut(c, 21, 3)
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    c.ellipse(32, 68, 28, 22, 'fog', 'outfit', 'fog_dark', 'fog_light')
    c.poly([(18, 64), (24, 52), (32, 56), (40, 52), (46, 64)], 'white', 'outfit')
    c.rect(22, 54, 24, 64, 'parch_dark', 'outfit'); c.rect(40, 54, 42, 64, 'parch_dark', 'outfit')
    c.rect(24, 44, 40, 52, 'fog', 'outfit')
    face(c, 32, 26, skin='skin_dark', shade='wood_light', light='skin')
    c.rect(26, 44, 38, 52, 'fog_light', 'outfit'); c.rect(26, 44, 28, 52, 'fog_light', 'outfit')
    c.rect(36, 44, 38, 52, 'fog', 'outfit')
    c.poly([(29, 44), (35, 44), (32, 50)], 'skin_dark', 'body')
    # curls at the temples, scarf over the crown, knot on top
    c.rect(15, 20, 18, 33, 'black', 'hair'); c.rect(46, 20, 49, 33, 'black', 'hair')
    c.hair_cap(32, 15, 18, 15, 'candle', 'candle', lambda x: 19)
    c.rect(14, 18, 50, 21, 'candle_dark', 'headwear')
    c.rect(14, 18, 20, 20, 'candle', 'headwear')
    for (x, y) in ((22, 9), (30, 6), (38, 9), (26, 14), (34, 13), (44, 14), (18, 14), (28, 19), (40, 19)):
        c.rect(x, y, x + 1, y + 1, 'burgundy', 'headwear')
    c.ellipse(21, 5, 5, 4, 'candle', 'headwear', 'candle_dark', None)       # the knot
    c.poly([(16, 6), (20, 8), (13, 15), (9, 14)], 'candle', 'headwear')       # tail
    c.line(11, 14, 14, 13, 'candle_dark', 'headwear')
    c.dot(21, 5, 'burgundy', 'headwear')
    eyes(c, 32, 26, brow='black')
    nose(c, 32, 31)
    c.line(29, 38, 35, 38, 'burg_dark'); c.dot(28, 37, 'burgundy'); c.dot(36, 37, 'burgundy'); c.line(30, 39, 34, 39, 'wood_light')
    c.shift(0, 4)
    c.outline('shadow')
