"""Rosalind Kemp: an artist in a paint-spattered smock, a tilted beret and a canvas easel slung on her back."""
KIND = 'skirt'
HEM_Y = 40
BACK = 'burg_dark'
HEAD_Y = 15


def _paint_dab(c, x, y, col):
    c.dot(x, y, col, 'prop'); c.dot(x + 1, y, col, 'prop'); c.dot(x, y + 1, col, 'prop')


def figure(c, back):
    # easel and canvas behind the left shoulder (visible as a clean silhouette on both sides)
    c.line(4, 22, 2, 46, 'wood_dark', 'prop', 2)
    c.line(6, 20, 8, 45, 'wood', 'prop')
    c.poly([(1, 21), (8, 18), (10, 32), (3, 35)], 'wood_light', 'prop')
    c.line(2, 22, 9, 19, 'wood_dark', 'prop')
    c.line(3, 30, 8, 28, 'fog', 'prop'); c.line(4, 25, 7, 29, 'spectral', 'prop')
    # full smock skirt, mid-calf, with paint dabs
    c.poly([(11, 27), (21, 27), (25, 38), (24, 42), (7, 42), (7, 37)], 'plum_light', 'outfit')
    c.poly([(7, 38), (11, 27), (14, 27), (10, 42), (7, 42)], 'plum', 'outfit')
    c.rect(7, 40, 24, 42, 'plum_dark', 'outfit')
    c.line(17, 32, 17, 40, 'plum', 'outfit')
    # white apron panel with pockets and bright paint
    c.poly([(13, 26), (21, 26), (22, 38), (11, 38)], 'parchment', 'outfit')
    c.rect(12, 33, 15, 36, 'parch_dark', 'outfit'); c.rect(17, 34, 21, 36, 'parch_dark', 'outfit')
    if not back:
        _paint_dab(c, 13, 29, 'spectral'); _paint_dab(c, 18, 30, 'plum'); _paint_dab(c, 19, 36, 'candle')
    # smocked bodice and sleeves
    c.poly([(10, 19), (22, 19), (23, 27), (9, 27)], 'plum_light', 'outfit')
    c.rect(10, 19, 12, 26, 'plum', 'outfit'); c.rect(21, 20, 23, 26, 'plum_dark', 'outfit')
    c.rect(10, 18, 22, 20, 'plum_dark', 'outfit')
    c.rect(6, 21, 10, 29, 'plum', 'outfit'); c.rect(22, 21, 26, 28, 'plum', 'outfit')
    c.rect(22, 22, 26, 22, 'plum_light', 'outfit')
    c.rect(5, 29, 9, 32, 'skin', 'body'); c.rect(25, 28, 29, 31, 'skin', 'body')
    # paintbrush raised in the right hand
    c.line(27, 29, 30, 19, 'wood', 'prop'); c.line(30, 19, 31, 15, 'wood_dark', 'prop')
    c.dot(31, 14, 'spectral', 'prop'); c.dot(31, 13, 'plum', 'prop')
    # long auburn hair, loosely pinned
    c.rect(9, 13, 11, 22, 'burgundy', 'hair'); c.rect(21, 13, 23, 22, 'burgundy', 'hair')
    # head
    c.ellipse(16, 12, 5, 6, 'skin', 'body', 'skin_dark', 'parchment')
    if back:
        c.ellipse(16, 12, 5, 6, 'burg_dark', 'hair')
        c.line(11, 16, 10, 23, 'burgundy', 'hair'); c.line(21, 16, 22, 23, 'burgundy', 'hair')
        return
    c.rect(11, 8, 21, 12, 'burgundy', 'hair'); c.dot(10, 12, 'burg_dark', 'hair'); c.dot(22, 12, 'burg_dark', 'hair')
    c.dot(13, 12, 'black', 'body'); c.dot(19, 12, 'black', 'body')
    c.dot(18, 11, 'burg_dark', 'hair'); c.dot(12, 11, 'burg_dark', 'hair')
    c.line(15, 15, 17, 15, 'burg_dark', 'body')
    # tilted beret sitting low over the brow, with a tiny stem
    c.ellipse(14, 6, 9, 4, 'plum_dark', 'headwear', 'black', 'plum')
    c.rect(8, 7, 22, 8, 'plum_dark', 'headwear')
    c.dot(15, 2, 'plum_dark', 'headwear')


def down(c):
    figure(c, False)
    c.outline('shadow')


def back(c):
    figure(c, True)
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    c.ellipse(32, 72, 27, 22, 'plum_light', 'outfit', 'plum_dark', 'plum')
    c.poly([(15, 62), (24, 49), (32, 56), (40, 49), (49, 62)], 'plum_light', 'outfit')
    c.rect(24, 58, 40, 74, 'parchment', 'outfit')
    c.line(26, 58, 38, 58, 'parch_dark', 'outfit')
    _paint_dab(c, 27, 65, 'spectral'); _paint_dab(c, 37, 68, 'plum'); _paint_dab(c, 33, 72, 'candle')
    face(c, 32, 27, skin='skin', shade='skin_dark', light='parchment')
    c.rect(16, 17, 21, 43, 'burgundy', 'hair'); c.rect(43, 17, 48, 43, 'burgundy', 'hair')
    c.rect(20, 17, 44, 22, 'burgundy', 'hair')
    eyes(c, 32, 27, brow='burg_dark')
    nose(c, 32, 32); mouth(c, 32, 39, 'burg_dark')
    # beret
    c.ellipse(29, 9, 24, 11, 'plum_dark', 'headwear', 'black', 'plum')
    c.rect(10, 13, 47, 16, 'plum_dark', 'headwear')
    c.rect(34, 3, 38, 6, 'plum_dark', 'headwear')
    c.line(38 + 2, 23, 45 + 2, 18, 'wood_dark', 'prop')
    c.dot(48, 17, 'spectral', 'prop'); c.dot(49, 17, 'plum', 'prop')
    c.shift(0, -1)
    c.outline('shadow')
