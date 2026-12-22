"""Lucien Blackwood: slim jeweller in a plum waistcoat, watch chain, loupe flipped up on a headband."""
KIND = 'legs'
LEG_Y = 34
BACK = 'black'
HEAD_Y = 15


def down(c):
    # legs: narrow charcoal trousers, pointed black shoes
    c.rect(12, 34, 15, 44, 'fog_dark', 'outfit'); c.rect(17, 34, 20, 44, 'fog_dark', 'outfit')
    c.rect(12, 34, 12, 44, 'fog', 'outfit'); c.rect(17, 34, 17, 44, 'fog', 'outfit')
    c.rect(11, 45, 15, 46, 'black', 'outfit'); c.rect(17, 45, 22, 46, 'black', 'outfit')
    # waistcoat over a white shirt, hem in a point
    c.rect(11, 17, 21, 33, 'plum', 'outfit')
    c.rect(11, 18, 12, 33, 'plum_light', 'outfit')
    c.rect(20, 18, 21, 33, 'plum_dark', 'outfit')
    c.poly([(11, 33), (22, 33), (16, 36)], 'plum_dark', 'outfit')
    c.poly([(13, 17), (19, 17), (16, 23)], 'white', 'outfit')          # shirt V
    c.line(16, 23, 16, 33, 'plum_dark', 'outfit')
    for y in (25, 29):
        c.dot(16, y, 'candle', 'prop')                                  # buttons
    c.rect(14, 15, 18, 16, 'white', 'outfit')                           # collar
    c.dot(15, 17, 'burgundy', 'outfit'); c.dot(17, 17, 'burgundy', 'outfit'); c.dot(16, 17, 'burg_dark', 'outfit')
    # watch chain swag from button to pocket, fob hanging
    for (x, y) in ((13, 27), (14, 28), (15, 28), (17, 28), (18, 28), (19, 27)):
        c.dot(x, y, 'candle', 'prop')
    c.dot(13, 28, 'candle_dark', 'prop'); c.dot(13, 29, 'candle', 'prop')
    # arms: white sleeves with plum garters, hands
    c.rect(7, 18, 10, 26, 'white', 'outfit'); c.rect(22, 18, 25, 26, 'parchment', 'outfit')
    c.rect(8, 27, 10, 29, 'white', 'outfit'); c.rect(22, 27, 24, 29, 'parchment', 'outfit')
    c.rect(7, 22, 10, 22, 'plum_dark', 'outfit'); c.rect(22, 22, 25, 22, 'plum_dark', 'outfit')
    c.rect(8, 29, 10, 29, 'parch_dark', 'outfit'); c.rect(22, 29, 24, 29, 'parch_dark', 'outfit')
    c.rect(8, 30, 10, 32, 'skin', 'body'); c.rect(22, 30, 24, 32, 'skin_dark', 'body')
    # head: narrow, slicked black hair with a side parting
    c.ellipse(16, 10, 5, 6, 'skin', 'body', 'skin_dark', 'parchment')
    c.rect(11, 4, 21, 5, 'black', 'hair')
    c.rect(11, 6, 12, 9, 'black', 'hair'); c.rect(20, 6, 21, 9, 'black', 'hair')
    c.rect(13, 4, 15, 4, 'fog_dark', 'hair')
    c.dot(14, 4, 'fog', 'hair')
    # headband and the loupe flipped up on the right
    c.rect(11, 7, 21, 7, 'wood_light', 'headwear')
    c.dot(19, 7, 'wood_light', 'headwear'); c.dot(20, 7, 'wood_light', 'headwear')
    c.rect(20, 3, 24, 6, 'candle_dark', 'headwear')
    c.rect(20, 3, 21, 6, 'candle', 'headwear'); c.rect(20, 3, 24, 3, 'candle', 'headwear')
    c.rect(22, 4, 23, 5, 'white', 'prop'); c.dot(23, 5, 'spectral', 'prop')
    # face
    c.dot(14, 10, 'black', 'body'); c.dot(18, 10, 'black', 'body')
    c.dot(16, 12, 'skin_dark', 'body')
    c.line(14, 14, 18, 14, 'black', 'hair')                              # neat moustache
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    c.ellipse(32, 68, 27, 22, 'plum', 'outfit', 'plum_dark', 'plum_light')
    c.poly([(24, 64), (25, 46), (32, 52), (39, 46), (40, 64)], 'plum_dark', 'outfit')
    c.poly([(26, 47), (38, 47), (32, 62)], 'white', 'outfit')
    c.line(32, 62, 32, 64, 'plum_dark', 'outfit')
    face(c, 32, 26)
    c.rect(27, 44, 37, 49, 'white', 'outfit')
    c.rect(26, 51, 30, 54, 'burgundy', 'outfit'); c.rect(34, 51, 38, 54, 'burgundy', 'outfit'); c.rect(31, 51, 33, 54, 'burg_dark', 'outfit')
    # watch chain
    for i, x in enumerate(range(20, 45)):
        c.dot(x, 62 - int(4 * (1 - ((x - 32) / 12.0) ** 2)) if abs(x - 32) <= 12 else 62, 'candle', 'prop')
    c.hair_cap(32, 15, 17, 14, 'black', 'fog_dark', lambda x: 17)
    c.rect(15, 16, 18, 24, 'black', 'hair'); c.rect(46, 16, 49, 24, 'black', 'hair')
    c.line(22, 10, 34, 8, 'fog', 'hair')
    c.rect(18, 17, 46, 18, 'wood_light', 'headwear')
    eyes(c, 32, 26, brow='black')
    nose(c, 32, 31)
    c.line(28, 35, 36, 35, 'black', 'hair'); c.dot(27, 36, 'black', 'hair'); c.dot(37, 36, 'black', 'hair')
    mouth(c, 32, 38)
    # loupe on the forehead, flipped up
    c.ellipse(43, 11, 6, 6, 'candle', 'prop', 'candle_dark', 'white')
    c.ellipse(43, 11, 3.5, 3.5, 'white', 'prop', 'spectral', None)
    c.rect(40, 17, 46, 18, 'candle_dark', 'prop')
    c.shift(0, 4)
    c.outline('shadow')


def _side(f):
    from cast_lib import new_fig
    c = new_fig()
    # far arm swings opposite
    fx = {1: -2, 3: 2}.get(f, 0)
    c.poly([(14, 19), (17, 19), (17 + fx, 29), (14 + fx, 29)], 'parch_dark', 'outfit')
    c.rect(14 + fx, 30, 16 + fx, 32, 'skin_dark', 'body')
    # legs: narrow, pointed shoes
    if f in (0, 2):
        c.rect(13, 34, 17, 44, 'fog_dark', 'outfit'); c.rect(16, 34, 16, 44, 'fog', 'outfit')
        c.rect(13, 45, 20, 46, 'black', 'outfit')
    else:
        near, far = ('fog', 'fog_dark') if f == 1 else ('fog_dark', 'fog')
        c.poly([(12, 34), (16, 34), (12, 45), (8, 45)], far, 'outfit')
        c.poly([(14, 34), (18, 34), (22, 45), (18, 45)], near, 'outfit')
        c.rect(7, 44, 11, 46, 'black', 'outfit'); c.rect(18, 45, 24, 46, 'black', 'outfit')
    # waistcoat in profile
    c.rect(13, 17, 20, 33, 'plum', 'outfit')
    c.rect(13, 18, 14, 33, 'plum_dark', 'outfit'); c.rect(20, 23, 20, 33, 'plum_light', 'outfit')
    c.poly([(13, 33), (21, 33), (19, 36)], 'plum_dark', 'outfit')
    c.line(19, 17, 19, 22, 'white', 'outfit'); c.dot(18, 17, 'white', 'outfit'); c.dot(18, 18, 'white', 'outfit')
    c.rect(15, 15, 18, 16, 'white', 'outfit'); c.dot(19, 17, 'burgundy', 'outfit')
    c.dot(19, 25, 'candle', 'prop'); c.dot(19, 29, 'candle', 'prop')
    # watch chain swag and fob
    for (x, y) in ((19, 27), (18, 28), (17, 28), (16, 27)):
        c.dot(x, y, 'candle', 'prop')
    c.dot(19, 28, 'candle_dark', 'prop')
    # near arm: white sleeve with a plum garter
    ax = 13 + {1: 2, 3: -2}.get(f, 0)
    c.poly([(13, 18), (17, 18), (ax + 4, 30), (ax, 30)], 'white', 'outfit')
    c.line(12, 20, ax - 1, 29, 'shadow', 'outfit'); c.line(17, 20, ax + 4, 29, 'parch_dark', 'outfit')
    mid = (13 + ax) // 2
    c.rect(mid, 22, mid + 3, 22, 'plum_dark', 'outfit')
    c.rect(ax, 29, ax + 3, 29, 'parch_dark', 'outfit')
    c.rect(ax + 1, 30, ax + 3, 32, 'skin', 'body')
    # head: slicked black hair, neat moustache
    c.ellipse(17, 10, 5, 6, 'skin', 'body', 'skin_dark', 'parchment')
    c.dot(22, 10, 'skin', 'body'); c.dot(22, 11, 'skin', 'body')              # nose
    c.rect(13, 4, 20, 5, 'black', 'hair'); c.rect(12, 5, 16, 8, 'black', 'hair')
    c.rect(12, 9, 14, 11, 'black', 'hair'); c.rect(13, 12, 14, 13, 'black', 'hair'); c.dot(21, 5, 'black', 'hair')
    c.rect(15, 4, 17, 4, 'fog_dark', 'hair'); c.dot(16, 4, 'fog', 'hair')
    c.dot(15, 10, 'skin_dark', 'body'); c.dot(15, 11, 'skin_dark', 'body')    # ear
    c.dot(20, 10, 'black', 'body')
    c.line(19, 13, 22, 13, 'black', 'hair')
    # headband and the loupe flipped up over the brow
    c.line(12, 7, 21, 7, 'wood_light', 'headwear')
    c.rect(20, 3, 23, 6, 'candle_dark', 'headwear')
    c.rect(20, 3, 20, 6, 'candle', 'headwear'); c.rect(20, 3, 23, 3, 'candle', 'headwear')
    c.rect(23, 4, 24, 5, 'white', 'prop'); c.dot(24, 5, 'spectral', 'prop')
    c.outline('shadow')
    return c.px


def side_frames():
    return [_side(f) for f in range(4)]
