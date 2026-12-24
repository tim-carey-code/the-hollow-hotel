"""Dorothea Pembrook: retired piano teacher in a lilac shawl, grey bun and a carried tuning fork."""
KIND = 'skirt'
HEM_Y = 42
BACK = 'fog'
HEAD_Y = 14


def figure(c, back):
    c.poly([(12, 26), (20, 26), (24, 41), (25, 44), (7, 44), (8, 41)], 'plum_light', 'outfit')
    c.poly([(8, 41), (12, 26), (14, 26), (10, 44), (7, 44)], 'fog', 'outfit')
    c.rect(7, 43, 25, 44, 'plum_dark', 'outfit')
    c.line(16, 31, 16, 43, 'plum_dark', 'outfit')
    if not back:
        for y in (33, 36, 39):
            c.dot(16, y, 'candle_dark', 'prop')
    # blouse under a triangular lilac shawl, with fringe at the points
    c.rect(11, 19, 21, 26, 'fog_light', 'outfit')
    c.rect(11, 19, 21, 21, 'plum', 'outfit')
    c.rect(13, 20, 19, 22, 'white', 'outfit')
    if not back:
        c.line(13, 22, 19, 22, 'fog_dark', 'outfit')
        c.dot(16, 22, 'candle', 'prop')
    c.poly([(10, 18), (13, 17), (16, 25), (19, 17), (22, 18), (21, 28), (18, 25), (16, 29), (14, 25), (11, 28)], 'plum', 'outfit')
    c.line(11, 28, 16, 29, 'plum_light', 'outfit'); c.line(16, 29, 21, 28, 'plum_dark', 'outfit')
    for x in (12, 15, 19, 21):
        c.dot(x, 29 + (x % 2), 'plum_light', 'outfit')
    # left arm at her side, right arm holding the tuning fork upright
    c.rect(8, 21, 10, 31, 'plum', 'outfit'); c.rect(8, 21, 8, 30, 'plum_light', 'outfit')
    c.rect(8, 32, 10, 34, 'parchment', 'body')
    c.rect(21, 21, 23, 27, 'plum', 'outfit'); c.rect(23, 22, 23, 27, 'plum_dark', 'outfit')
    c.rect(21, 28, 24, 30, 'parchment', 'body')
    # tuning fork: stem in hand, two tines rising beside her shoulder
    c.rect(22, 22, 22, 29, 'wood_light', 'prop'); c.rect(19, 12, 19, 22, 'candle', 'prop'); c.rect(25, 12, 25, 22, 'candle', 'prop')
    c.line(19, 21, 21, 22, 'candle_dark', 'prop'); c.line(25, 21, 23, 22, 'candle_dark', 'prop')
    c.dot(19, 11, 'white', 'prop'); c.dot(25, 11, 'white', 'prop')
    # head, soft curls and bun
    c.ellipse(16, 12, 5, 6, 'parchment', 'body', 'parch_dark', 'white')
    if back:
        c.ellipse(16, 12, 5, 6, 'fog_dark', 'hair'); c.ellipse(16, 18, 3.5, 3, 'fog_dark', 'hair')
        return
    c.ellipse(16, 7, 5.5, 3, 'fog_dark', 'hair')
    c.rect(10, 8, 11, 15, 'fog_dark', 'hair'); c.rect(20, 8, 21, 14, 'fog_dark', 'hair')
    c.dot(12, 9, 'fog', 'hair'); c.dot(19, 7, 'fog', 'hair')
    c.dot(13, 12, 'black', 'body'); c.dot(19, 12, 'black', 'body')
    c.line(11, 11, 13, 11, 'fog_dark', 'hair'); c.line(18, 11, 20, 11, 'fog_dark', 'hair')
    c.line(15, 15, 17, 15, 'parch_dark', 'body')
    c.ellipse(16, 18, 3.5, 3, 'fog_dark', 'hair')


def down(c):
    figure(c, False); c.outline('shadow')


def back(c):
    figure(c, True); c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    c.ellipse(32, 71, 27, 22, 'plum', 'outfit', 'plum_dark', 'plum_light')
    c.poly([(11, 62), (22, 49), (32, 58), (42, 49), (53, 62)], 'plum', 'outfit')
    c.line(12, 61, 32, 65, 'plum_light', 'outfit'); c.line(52, 61, 32, 65, 'plum_dark', 'outfit')
    c.rect(25, 55, 39, 64, 'fog_light', 'outfit'); c.line(32, 56, 32, 64, 'fog', 'outfit')
    face(c, 32, 28, skin='parchment', shade='parch_dark', light='white')
    c.hair_cap(32, 20, 16, 14, 'fog_dark', 'fog', lambda x: 22 - abs(x - 32) * 0.25)
    c.ellipse(19, 18, 6, 7, 'fog_dark', 'hair', 'shadow', 'fog')
    c.ellipse(45, 18, 6, 7, 'fog_dark', 'hair', 'shadow', 'fog')
    c.ellipse(32, 10, 8, 6, 'fog_dark', 'hair', None, 'fog')
    eyes(c, 32, 28, brow='fog_dark')
    nose(c, 32, 33); mouth(c, 32, 40, 'plum')
    c.dot(25, 38, 'parch_dark'); c.dot(39, 38, 'parch_dark')
    # tuning fork held upright beside her right shoulder
    c.rect(51, 38, 53, 58, 'candle', 'prop'); c.rect(47, 25, 47, 39, 'candle', 'prop'); c.rect(57, 25, 57, 39, 'candle', 'prop')
    c.line(47, 38, 51, 39, 'candle_dark', 'prop'); c.line(57, 38, 53, 39, 'candle_dark', 'prop')
    c.dot(47, 24, 'white', 'prop'); c.dot(57, 24, 'white', 'prop')
    c.rect(49, 50, 55, 55, 'parchment', 'body'); c.rect(52, 50, 55, 52, 'white', 'body')
    # shawl fringe and brooch
    for x in range(13, 53, 4): c.dot(x, 63 + (x % 3), 'plum_light', 'outfit')
    c.ellipse(32, 53, 3, 3, 'candle', 'prop', 'candle_dark', 'white'); c.dot(32, 53, 'burgundy', 'prop')
    c.shift(0, 3); c.outline('shadow')
