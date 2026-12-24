"""Basil Crump: a broad, cheerful diner with a napkin tucked into his collar and a fork in his waistcoat pocket."""
KIND = 'legs'
LEG_Y = 34
BACK = 'candle_dark'
HEAD_Y = 16


def figure(c, back):
    # short legs and worn shoes under a generous belly
    c.rect(11, 35, 14, 45, 'wood_dark', 'outfit'); c.rect(18, 35, 21, 45, 'wood_dark', 'outfit')
    c.rect(11, 35, 12, 44, 'wood', 'outfit'); c.rect(18, 35, 19, 44, 'wood', 'outfit')
    c.rect(10, 45, 14, 46, 'black', 'outfit'); c.rect(18, 45, 22, 46, 'black', 'outfit')
    c.dot(12, 46, 'white', 'outfit'); c.dot(20, 46, 'white', 'outfit')
    # broad waistcoat, full at the belly
    c.ellipse(16, 27, 10, 10, 'fog', 'outfit', 'fog_dark', 'fog_light')
    c.poly([(7, 24), (25, 24), (26, 34), (6, 34)], 'fog', 'outfit')
    c.rect(6, 33, 26, 35, 'fog_dark', 'outfit'); c.rect(7, 33, 12, 33, 'fog_light', 'outfit')
    c.rect(8, 23, 24, 29, 'fog_light', 'outfit')
    c.line(16, 20, 16, 35, 'fog_dark', 'outfit')
    for y in (23, 26, 29, 32):
        c.dot(17, y, 'candle', 'prop')
    if not back:
        c.rect(9, 21, 16, 31, 'white', 'outfit')                  # shirt front
        c.rect(10, 22, 15, 22, 'parch_dark', 'outfit')
    # arms held a little out from the belly, hands at the apron strings
    c.rect(4, 23, 7, 31, 'fog_dark', 'outfit'); c.rect(4, 23, 5, 31, 'fog', 'outfit')
    c.rect(25, 23, 28, 31, 'fog_dark', 'outfit'); c.rect(27, 23, 28, 31, 'fog_light', 'outfit')
    c.rect(3, 31, 6, 34, 'skin', 'body'); c.rect(4, 33, 6, 34, 'skin_dark', 'body')
    c.rect(26, 31, 29, 34, 'skin', 'body'); c.rect(26, 33, 29, 34, 'skin_dark', 'body')
    # collar and the enormous tucked napkin
    c.rect(9, 18, 23, 20, 'white', 'outfit'); c.rect(9, 20, 12, 20, 'parch_dark', 'outfit')
    if not back:
        c.poly([(12, 19), (20, 19), (19, 29), (13, 29)], 'white', 'outfit')
        c.poly([(12, 19), (15, 19), (15, 28), (13, 29)], 'parchment', 'outfit')
        c.line(13, 20, 18, 20, 'parch_dark', 'outfit')
        c.dot(16, 25, 'burgundy', 'outfit'); c.dot(17, 27, 'burgundy', 'outfit')
    else:
        c.rect(12, 20, 20, 21, 'white', 'outfit')
    # head, balding crown, mutton chops and moustache
    c.ellipse(16, 12, 6, 6.5, 'skin', 'body', 'skin_dark', 'parchment')
    c.rect(9, 13, 10, 17, 'parch_dark', 'hair'); c.rect(22, 13, 23, 17, 'parch_dark', 'hair')
    if back:
        c.rect(10, 9, 13, 15, 'parch_dark', 'hair'); c.rect(19, 9, 22, 15, 'parch_dark', 'hair')
        c.line(12, 8, 14, 6, 'parchment', 'hair')
        return
    c.rect(11, 9, 14, 11, 'parch_dark', 'hair'); c.rect(18, 9, 21, 11, 'parch_dark', 'hair')
    c.dot(13, 12, 'black', 'body'); c.dot(19, 12, 'black', 'body')
    c.dot(14, 11, 'parch_dark', 'hair'); c.dot(18, 11, 'parch_dark', 'hair')
    c.rect(14, 15, 18, 16, 'parch_dark', 'hair'); c.dot(13, 15, 'parch_dark', 'hair'); c.dot(19, 15, 'parch_dark', 'hair')
    c.line(15, 17, 17, 17, 'skin_dark', 'body')
    # fork tucked into the waistcoat pocket
    c.line(23, 27, 25, 32, 'wood_light', 'prop')
    for dx in (0, 2):
        c.line(23 + dx, 25, 24 + dx, 27, 'wood_light', 'prop')


def down(c):
    figure(c, False)
    c.outline('shadow')


def back(c):
    figure(c, True)
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    c.ellipse(32, 70, 30, 23, 'fog', 'outfit', 'fog_dark', 'fog_light')
    c.poly([(12, 62), (20, 48), (32, 56), (44, 48), (52, 62)], 'fog', 'outfit')
    c.rect(25, 56, 39, 72, 'white', 'outfit')
    c.poly([(27, 56), (39, 56), (36, 76), (26, 76)], 'white', 'outfit')
    c.line(28, 57, 38, 57, 'parch_dark', 'outfit')
    c.dot(33, 66, 'burgundy', 'outfit'); c.dot(31, 72, 'burgundy', 'outfit')
    face(c, 32, 27, skin='skin', shade='skin_dark', light='parchment')
    c.rect(18, 18, 22, 31, 'parch_dark', 'hair'); c.rect(42, 18, 46, 31, 'parch_dark', 'hair')
    c.rect(24, 16, 31, 22, 'parch_dark', 'hair'); c.rect(34, 16, 41, 22, 'parch_dark', 'hair')
    eyes(c, 32, 27, brow='parch_dark')
    nose(c, 32, 32)
    c.rect(25, 38, 39, 40, 'parch_dark', 'hair'); c.dot(24, 37, 'parch_dark', 'hair'); c.dot(40, 37, 'parch_dark', 'hair')
    c.line(29, 43, 35, 43, 'burg_dark', 'body')
    # fork tucked at the collar
    c.line(49, 50, 55, 59, 'wood_light', 'prop')
    for dx in (0, 2):
        c.line(46 + dx, 50, 49 + dx, 52, 'wood_light', 'prop')
    c.shift(0, -1)
    c.outline('shadow')
