"""Rowan: broad handyman. Flat cap, rolled sleeves, leather tool apron, a plank over the shoulder."""
KIND = 'legs'
LEG_Y = 40
BACK = 'fog'
HEAD_Y = 20


def _cut(c, r0, n):
    """Remove n rows starting at r0 and drop everything above them down (shortens the figure)."""
    new = {}
    for (x, y), v in c.px.items():
        if y < r0:
            new[(x, y + n)] = v
        elif y >= r0 + n:
            new[(x, y)] = v
    c.px = new


def _plank(c, x0, x1):
    # diagonal board from (31,10) down to (0,29); only columns x0..x1
    for x in range(x0, x1 + 1):
        y = int(round(4 + (31 - x) * 24 / 31.0))
        c.dot(x, y, 'wood_light', 'prop'); c.dot(x, y + 1, 'wood_light', 'prop')
        c.dot(x, y + 2, 'wood', 'prop'); c.dot(x, y + 3, 'wood_dark', 'prop')


def down(c):
    _plank(c, 0, 31)                                         # behind the body
    c.dot(28, 7, 'wood_dark', 'prop'); c.dot(3, 26, 'wood_dark', 'prop')
    # legs: heavy dark trousers, big boots
    c.rect(9, 37, 14, 44, 'fog_dark', 'outfit'); c.rect(17, 37, 22, 44, 'fog_dark', 'outfit')
    c.rect(9, 37, 10, 44, 'fog', 'outfit'); c.rect(17, 37, 18, 44, 'fog', 'outfit')
    c.rect(8, 45, 14, 46, 'black', 'outfit'); c.rect(17, 45, 23, 46, 'black', 'outfit')
    # torso: wide parchment work shirt
    c.rect(6, 18, 25, 37, 'parchment', 'outfit')
    c.rect(6, 18, 8, 37, 'white', 'outfit')
    c.rect(23, 18, 25, 37, 'parch_dark', 'outfit')
    # arms: sleeves rolled to the elbow, thick forearms
    c.rect(3, 19, 6, 26, 'parchment', 'outfit'); c.rect(3, 19, 3, 26, 'white', 'outfit')
    c.rect(25, 19, 28, 26, 'parch_dark', 'outfit')
    c.rect(3, 27, 6, 34, 'skin', 'body'); c.rect(25, 27, 28, 34, 'skin_dark', 'body')
    c.rect(3, 27, 3, 34, 'parchment', 'body')
    c.rect(3, 26, 6, 26, 'parch_dark', 'outfit'); c.rect(25, 26, 28, 26, 'wood', 'outfit')
    c.rect(3, 35, 6, 36, 'skin', 'body'); c.rect(25, 35, 28, 36, 'skin_dark', 'body')
    # leather apron with bib, straps, pockets, tools
    c.rect(10, 21, 21, 42, 'wood', 'outfit')
    c.rect(10, 21, 11, 42, 'wood_light', 'outfit'); c.rect(20, 21, 21, 42, 'wood_dark', 'outfit')
    c.rect(10, 42, 21, 42, 'wood_dark', 'outfit')
    c.line(10, 18, 12, 21, 'wood_dark', 'outfit'); c.line(21, 18, 19, 21, 'wood_dark', 'outfit')
    c.rect(11, 18, 11, 20, 'wood_dark', 'outfit'); c.rect(20, 18, 20, 20, 'wood_dark', 'outfit')
    c.rect(12, 31, 19, 36, 'wood_dark', 'outfit'); c.rect(12, 31, 12, 36, 'wood', 'outfit')
    c.line(16, 31, 16, 36, 'wood', 'outfit')
    c.rect(13, 29, 14, 32, 'wood_light', 'prop'); c.rect(13, 28, 15, 28, 'black', 'prop')   # hammer
    c.dot(18, 29, 'candle', 'prop'); c.dot(18, 30, 'candle', 'prop'); c.dot(18, 31, 'candle_dark', 'prop')   # ruler
    c.dot(15, 24, 'candle_dark', 'prop'); c.dot(16, 24, 'candle', 'prop')
    # head: broad, stubbled jaw, flat cap with a short peak
    c.ellipse(16, 12, 6, 6, 'skin', 'body', 'skin_dark', 'parchment')
    c.rect(11, 15, 21, 17, 'skin_dark', 'body')               # stubble
    c.rect(11, 4, 21, 4, 'fog', 'headwear'); c.rect(10, 5, 22, 7, 'fog', 'headwear')
    c.rect(9, 7, 23, 7, 'fog', 'headwear')
    c.rect(10, 5, 12, 7, 'fog_light', 'headwear'); c.rect(11, 4, 15, 4, 'fog_light', 'headwear')
    c.rect(9, 8, 23, 8, 'fog_dark', 'headwear')               # peak
    c.rect(11, 9, 21, 9, 'fog_dark', 'headwear')
    c.dot(14, 12, 'black', 'body'); c.dot(18, 12, 'black', 'body')
    c.line(13, 11, 15, 11, 'wood_dark', 'hair'); c.line(17, 11, 19, 11, 'wood_dark', 'hair')
    c.dot(16, 14, 'skin_dark', 'body')
    c.line(15, 16, 17, 16, 'burg_dark', 'body')
    # front of the plank over the right shoulder (on top of the body)
    _plank(c, 23, 31)
    _cut(c, 38, 3)
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    c.ellipse(32, 68, 31, 24, 'parchment', 'outfit', 'parch_dark', 'white')
    c.rect(22, 54, 42, 64, 'wood', 'outfit'); c.rect(22, 54, 24, 64, 'wood_light', 'outfit'); c.rect(40, 54, 42, 64, 'wood_dark', 'outfit')
    c.line(22, 54, 42, 54, 'wood_dark', 'outfit')
    face(c, 32, 26)
    c.rect(22, 46, 24, 54, 'wood_dark', 'outfit'); c.rect(40, 46, 42, 54, 'wood_dark', 'outfit')
    c.rect(22, 44, 23, 46, 'wood_dark', 'outfit'); c.rect(41, 44, 42, 46, 'wood_dark', 'outfit')
    # stubble
    for (x, y) in [(x, y) for y in range(36, 43) for x in range(20, 45) if (x + y) % 2 == 0 and ((x - 32) / 14.0) ** 2 + ((y - 26) / 17.0) ** 2 < 0.93 and not (27 <= x <= 37 and 36 <= y <= 39)]:
        c.dot(x, y, 'skin_dark', 'body')
    # flat cap: low wide dome with a short peak
    c.poly([(14, 19), (15, 12), (22, 7), (36, 5), (46, 7), (50, 13), (51, 19)], 'fog', 'headwear')
    c.poly([(15, 14), (22, 8), (32, 6), (24, 12), (20, 18)], 'fog_light', 'headwear')
    c.rect(14, 19, 51, 21, 'fog_dark', 'headwear')
    c.rect(18, 22, 46, 22, 'fog_dark', 'headwear')
    c.line(44, 8, 50, 14, 'fog_dark', 'headwear')
    c.rect(16, 22, 18, 28, 'wood_dark', 'hair'); c.rect(46, 22, 48, 28, 'wood_dark', 'hair')
    eyes(c, 32, 26, brow='wood_dark')
    nose(c, 32, 31)
    mouth(c, 32, 38)
    c.shift(0, 4)
    c.outline('shadow')
