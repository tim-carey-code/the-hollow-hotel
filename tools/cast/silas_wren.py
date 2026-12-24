"""Silas Wren: long historian's coat, untidy hair, satchel with papers poking out."""
KIND = 'legs'
LEG_Y = 35
BACK = 'fog_dark'
HEAD_Y = 14


def figure(c, back):
    # long serge trousers and scuffed boots
    c.rect(12, 35, 14, 45, 'wood_dark', 'outfit'); c.rect(18, 35, 20, 45, 'wood_dark', 'outfit')
    c.rect(12, 36, 12, 44, 'wood', 'outfit'); c.rect(18, 36, 18, 44, 'wood', 'outfit')
    c.rect(10, 45, 14, 47, 'black', 'outfit'); c.rect(18, 45, 22, 47, 'black', 'outfit')
    # long olive/brown coat to below the knee
    c.poly([(10, 18), (22, 18), (25, 25), (25, 39), (7, 39), (7, 25)], 'wood', 'outfit')
    c.poly([(7, 25), (10, 18), (12, 19), (10, 39), (7, 39)], 'wood_light', 'outfit')
    c.rect(22, 19, 25, 39, 'wood_dark', 'outfit')
    c.line(16, 20, 16, 38, 'wood_dark', 'outfit')
    c.rect(7, 38, 25, 39, 'wood_dark', 'outfit')
    c.rect(13, 17, 19, 21, 'white', 'outfit')
    if not back:
        c.poly([(14, 18), (16, 24), (18, 18)], 'burgundy', 'outfit')
        for y in (26, 30, 34): c.dot(15, y, 'candle_dark', 'prop')
        c.rect(18, 25, 21, 27, 'wood_dark', 'outfit')
    # arms: left arm at side, right holding a rolled paper
    c.rect(5, 21, 7, 36, 'wood', 'outfit'); c.rect(5, 21, 5, 35, 'wood_light', 'outfit'); c.rect(5, 37, 7, 39, 'skin', 'body')
    c.rect(25, 21, 27, 34, 'wood_dark', 'outfit'); c.rect(25, 35, 27, 37, 'skin', 'body')
    c.rect(28, 28, 30, 39, 'parchment', 'prop'); c.rect(28, 28, 30, 29, 'white', 'prop'); c.rect(29, 30, 29, 37, 'parch_dark', 'prop')
    # satchel slung at the left hip with papers sticking up
    if not back:
        c.line(21, 18, 8, 31, 'wood_dark', 'prop')
        c.rect(1, 33, 11, 43, 'burg_dark', 'prop'); c.rect(1, 33, 11, 35, 'burgundy', 'prop'); c.rect(1, 34, 1, 43, 'black', 'prop')
        c.rect(5, 37, 7, 39, 'candle', 'prop')
        c.rect(3, 28, 4, 33, 'white', 'prop'); c.rect(7, 26, 8, 33, 'parchment', 'prop'); c.rect(9, 29, 10, 33, 'fog_light', 'prop')
        c.dot(4, 29, 'fog', 'prop'); c.dot(8, 28, 'parch_dark', 'prop')
    else:
        c.rect(1, 33, 11, 43, 'burg_dark', 'prop'); c.rect(2, 35, 10, 36, 'burgundy', 'prop')
    # head: long, untidy sideburns, reading face
    c.ellipse(16, 12, 5, 6.5, 'parchment', 'body', 'parch_dark', 'white')
    if back:
        c.ellipse(16, 12, 5, 6.5, 'fog_dark', 'hair').__class__ if False else None
        c.rect(11, 6, 21, 15, 'fog_dark', 'hair'); c.ellipse(16, 7, 6, 4, 'fog_dark', 'hair')
        c.dot(10, 9, 'fog', 'hair'); c.dot(22, 9, 'fog', 'hair')
        return
    c.ellipse(16, 6, 6, 4, 'fog_dark', 'hair')
    c.rect(10, 7, 11, 16, 'fog_dark', 'hair'); c.rect(21, 7, 22, 16, 'fog_dark', 'hair')
    c.dot(9, 9, 'fog', 'hair'); c.dot(23, 8, 'fog', 'hair'); c.dot(12, 5, 'fog', 'hair')
    c.dot(13, 12, 'black', 'body'); c.dot(19, 12, 'black', 'body')
    c.line(11, 11, 13, 11, 'fog_dark', 'hair'); c.line(18, 11, 20, 11, 'fog_dark', 'hair')
    c.line(15, 15, 17, 15, 'parch_dark', 'body')


def down(c):
    figure(c, False); c.line(22, 7, 27, 8, 'candle', 'prop'); c.dot(28, 8, 'white', 'prop'); c.outline('shadow')


def back(c):
    figure(c, True); c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    c.ellipse(32, 71, 27, 22, 'wood', 'outfit', 'wood_dark', 'wood_light')
    c.poly([(17, 61), (25, 49), (32, 57), (39, 49), (47, 61)], 'wood_light', 'outfit')
    c.line(26, 52, 32, 62, 'wood_dark', 'outfit'); c.line(38, 52, 32, 62, 'wood_dark', 'outfit')
    c.rect(27, 56, 37, 64, 'white', 'outfit')
    c.poly([(30, 58), (32, 62), (34, 58)], 'burgundy', 'outfit'); c.dot(32, 65, 'candle', 'prop')
    face(c, 32, 28, skin='parchment', shade='parch_dark', light='white')
    c.hair_cap(32, 19, 16, 14, 'fog_dark', 'fog', lambda x: 23 - abs(x - 32) * 0.15)
    c.ellipse(18, 21, 6, 9, 'fog_dark', 'hair', 'shadow', 'fog'); c.ellipse(46, 21, 6, 9, 'fog_dark', 'hair', 'shadow', 'fog')
    c.rect(17, 25, 22, 42, 'fog_dark', 'hair'); c.rect(42, 25, 47, 42, 'fog_dark', 'hair')
    c.line(24, 19, 26, 30, 'fog', 'hair'); c.line(42, 19, 39, 29, 'fog', 'hair')
    eyes(c, 32, 28, brow='fog_dark')
    nose(c, 32, 33); mouth(c, 32, 40, 'burg_dark')
    # spectacles pushed up? no: a pencil behind the ear
    c.line(47, 26, 54, 18, 'candle', 'prop'); c.dot(55, 17, 'black', 'prop')
    c.ellipse(32, 52, 4, 4, 'wood_dark', 'prop'); c.dot(32, 52, 'wood_light', 'prop')
    c.shift(0, 3); c.outline('shadow')
