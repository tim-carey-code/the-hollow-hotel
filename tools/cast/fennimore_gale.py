"""Fennimore Gale: lean birdwatcher in a checked deerstalker and long cape, binoculars at his chest."""
KIND = 'legs'
LEG_Y = 34
BACK = 'wood_dark'
HEAD_Y = 14


def figure(c, back):
    # very long, thin legs
    c.rect(12, 34, 14, 45, 'fog_dark', 'outfit'); c.rect(18, 34, 20, 45, 'fog_dark', 'outfit')
    c.rect(12, 34, 12, 44, 'fog', 'outfit'); c.rect(18, 34, 18, 44, 'fog', 'outfit')
    c.rect(11, 45, 14, 46, 'wood_dark', 'outfit'); c.rect(18, 45, 21, 46, 'wood_dark', 'outfit')
    # narrow waterproof cape, ending below the knees in a straight hem
    c.poly([(11, 18), (21, 18), (24, 35), (8, 35)], 'wood', 'outfit')
    c.poly([(8, 35), (11, 18), (14, 18), (12, 35)], 'wood_light', 'outfit')
    c.poly([(20, 18), (21, 18), (24, 35), (21, 35)], 'wood_dark', 'outfit')
    c.rect(8, 34, 24, 36, 'wood_dark', 'outfit'); c.rect(9, 34, 13, 34, 'wood_light', 'outfit')
    c.line(16, 20, 16, 35, 'wood_dark', 'outfit')
    for y in (23, 27, 31):
        c.dot(15, y, 'candle_dark', 'prop')
    # high collar and a checked neckerchief
    c.rect(11, 17, 21, 20, 'wood_dark', 'outfit')
    c.rect(14, 18, 18, 19, 'spectral', 'outfit')
    # arms bent up to the binoculars
    c.rect(8, 20, 11, 27, 'wood', 'outfit'); c.rect(21, 20, 24, 27, 'wood_dark', 'outfit')
    c.rect(10, 27, 13, 29, 'skin', 'body'); c.rect(19, 27, 22, 29, 'skin', 'body')
    # binoculars: two dark barrels joined by a bridge
    if not back:
        c.rect(10, 20, 13, 25, 'black', 'prop'); c.rect(19, 20, 22, 25, 'black', 'prop')
        c.rect(10, 20, 13, 20, 'fog', 'prop'); c.rect(19, 20, 22, 20, 'fog', 'prop')
        c.line(13, 22, 19, 22, 'wood_dark', 'prop')
        c.rect(11, 23, 12, 24, 'spectral', 'prop'); c.rect(20, 23, 21, 24, 'spectral', 'prop')
        c.line(6, 18, 12, 22, 'wood_dark', 'prop')
    else:
        c.rect(13, 21, 18, 24, 'black', 'prop'); c.line(6, 18, 12, 22, 'wood_dark', 'prop')
    # lean face
    c.ellipse(16, 12, 5, 6, 'parchment', 'body', 'parch_dark', 'white')
    c.rect(10, 11, 22, 14, 'wood_dark', 'hair')
    if back:
        c.rect(11, 8, 21, 13, 'wood_dark', 'hair')
    else:
        c.dot(13, 12, 'black', 'body'); c.dot(19, 12, 'black', 'body')
        c.dot(14, 11, 'wood_dark', 'hair'); c.dot(18, 11, 'wood_dark', 'hair')
        c.line(15, 14, 17, 14, 'wood_dark', 'body')
    # deerstalker: two brims and tied ear flaps
    c.rect(7, 6, 24, 7, 'wood_dark', 'headwear'); c.rect(10, 8, 21, 8, 'wood_dark', 'headwear')
    c.ellipse(16, 3, 7, 4, 'wood_dark', 'headwear', 'black', 'wood')
    c.rect(10, 2, 21, 6, 'wood_dark', 'headwear')
    c.line(12, 4, 19, 4, 'wood_light', 'headwear'); c.line(14, 2, 14, 6, 'wood_light', 'headwear')
    c.line(18, 2, 18, 6, 'wood_light', 'headwear')
    c.poly([(10, 7), (12, 7), (12, 13), (9, 11)], 'wood_dark', 'headwear')
    c.poly([(20, 7), (22, 7), (23, 11), (20, 13)], 'wood_dark', 'headwear')
    c.dot(11, 9, 'wood_light', 'headwear'); c.dot(21, 9, 'wood_light', 'headwear')


def down(c):
    figure(c, False)
    c.outline('shadow')


def back(c):
    figure(c, True)
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    c.ellipse(32, 71, 23, 21, 'wood', 'outfit', 'wood_dark', 'wood_light')
    c.poly([(13, 61), (25, 48), (32, 55), (39, 48), (51, 61)], 'wood', 'outfit')
    c.line(17, 57, 25, 60, 'wood_dark', 'outfit'); c.line(47, 57, 39, 60, 'wood_dark', 'outfit')
    c.rect(22, 55, 42, 70, 'wood', 'outfit')
    c.line(22, 56, 42, 56, 'wood_dark', 'prop')
    face(c, 32, 27, skin='parchment', shade='parch_dark', light='white')
    eyes(c, 32, 27, brow='wood_dark', sep=7)
    nose(c, 32, 32); mouth(c, 32, 39, 'wood_dark')
    # deerstalker cap and ear flaps
    c.rect(8, 15, 55, 19, 'wood_dark', 'headwear'); c.rect(14, 20, 50, 22, 'wood_dark', 'headwear')
    c.ellipse(32, 8, 23, 11, 'wood_dark', 'headwear', 'black', 'wood')
    c.rect(12, 6, 52, 16, 'wood_dark', 'headwear')
    c.line(20, 10, 44, 10, 'wood_light', 'headwear'); c.line(24, 4, 24, 17, 'wood_light', 'headwear')
    c.line(40, 4, 40, 17, 'wood_light', 'headwear')
    c.poly([(12, 17), (18, 17), (17, 30), (10, 25)], 'wood_dark', 'headwear')
    c.poly([(46, 17), (52, 17), (54, 25), (47, 30)], 'wood_dark', 'headwear')
    c.dot(15, 21, 'wood_light', 'headwear'); c.dot(49, 21, 'wood_light', 'headwear')
    # binoculars hanging at his neck
    c.rect(23, 52, 30, 61, 'black', 'prop'); c.rect(34, 52, 41, 61, 'black', 'prop')
    c.rect(23, 52, 30, 54, 'fog', 'prop'); c.rect(34, 52, 41, 54, 'fog', 'prop')
    c.line(30, 55, 34, 55, 'wood_dark', 'prop'); c.rect(25, 58, 28, 60, 'spectral', 'prop'); c.rect(36, 58, 39, 60, 'spectral', 'prop')
    c.shift(0, -1)
    c.outline('shadow')
