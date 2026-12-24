"""Agnes Thrale: veiled wide-brim hat, fitted dark dress and pale lace gloves."""
KIND = 'skirt'
HEM_Y = 43
BACK = 'plum_dark'
HEAD_Y = 15


def figure(c, back):
    # narrow dark dress, flaring slightly at the hem
    c.poly([(12, 26), (20, 26), (24, 42), (24, 45), (8, 45), (8, 42)], 'plum_dark', 'outfit')
    c.poly([(8, 42), (12, 26), (14, 26), (11, 45), (8, 45)], 'plum', 'outfit')
    c.rect(8, 44, 24, 45, 'black', 'outfit')
    c.rect(11, 21, 21, 26, 'plum_dark', 'outfit'); c.rect(11, 21, 13, 26, 'plum', 'outfit')
    if not back:
        c.rect(14, 21, 18, 26, 'white', 'outfit'); c.dot(16, 23, 'candle', 'prop'); c.dot(16, 25, 'candle', 'prop')
        c.line(12, 27, 12, 44, 'plum', 'outfit')
    # arms folded demurely, long pale lace gloves
    c.rect(8, 22, 10, 31, 'plum_dark', 'outfit'); c.rect(8, 22, 8, 30, 'plum', 'outfit')
    c.rect(22, 22, 24, 31, 'plum_dark', 'outfit'); c.rect(24, 23, 24, 31, 'black', 'outfit')
    c.rect(8, 32, 11, 34, 'white', 'body'); c.rect(21, 32, 24, 34, 'white', 'body')
    if not back:
        c.rect(9, 33, 12, 36, 'fog_light', 'prop'); c.rect(19, 32, 22, 35, 'fog_light', 'prop')
        for x, y in ((10, 34), (21, 34), (12, 35), (20, 33)): c.dot(x, y, 'fog', 'prop')  # lace dots
        c.rect(12, 33, 18, 34, 'fog_light', 'prop')
    # head with a pale pointed face
    c.ellipse(16, 12, 4.5, 6, 'parchment', 'body', 'parch_dark', 'white')
    if back:
        c.ellipse(16, 12, 4.5, 6, 'plum_dark', 'hair'); c.ellipse(16, 19, 3.5, 2.5, 'plum_dark', 'hair')
        return
    c.ellipse(16, 6, 5, 3, 'plum_dark', 'hair'); c.rect(10, 7, 11, 13, 'plum_dark', 'hair'); c.rect(21, 7, 22, 13, 'plum_dark', 'hair')
    c.dot(13, 12, 'black', 'body'); c.dot(19, 12, 'black', 'body')
    c.line(11, 11, 13, 11, 'plum_dark', 'hair'); c.line(18, 11, 20, 11, 'plum_dark', 'hair')
    c.line(15, 15, 17, 15, 'burg_dark', 'body')
    # wide-brim hat, tall crown and a dotted lace veil hanging over the face and shoulders
    c.rect(7, 7, 24, 8, 'black', 'headwear'); c.rect(9, 6, 22, 6, 'plum_dark', 'headwear')
    c.ellipse(16, 1, 6, 5, 'black', 'headwear', 'shadow', 'plum_dark')
    c.rect(10, 2, 22, 6, 'black', 'headwear'); c.rect(11, 2, 15, 2, 'plum', 'headwear')
    c.rect(7, 8, 24, 9, 'shadow', 'headwear')
    for x in range(9, 24, 2):
        c.dot(x, 10 + (x % 2), 'fog', 'prop'); c.dot(x + 1, 13 + (x % 3), 'fog', 'prop'); c.dot(x, 16 + (x % 2), 'fog_dark', 'prop')
    c.dot(10, 18, 'fog', 'prop'); c.dot(22, 18, 'fog', 'prop')

def down(c):
    figure(c, False); c.outline('shadow')


def back(c):
    figure(c, True)
    c.rect(7, 7, 24, 8, 'black', 'headwear'); c.ellipse(16, 1, 6, 5, 'black', 'headwear', 'shadow', 'plum_dark')
    c.rect(10, 2, 22, 6, 'black', 'headwear'); c.rect(7, 8, 24, 9, 'shadow', 'headwear')
    for x in range(9, 24, 3): c.dot(x, 11 + (x % 2), 'fog', 'prop'); c.dot(x + 1, 15, 'fog_dark', 'prop')
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    c.ellipse(32, 72, 26, 22, 'plum_dark', 'outfit', 'black', 'plum')
    c.poly([(14, 61), (22, 50), (32, 60), (42, 50), (50, 61)], 'plum_dark', 'outfit')
    c.rect(27, 56, 37, 64, 'white', 'outfit'); c.line(32, 57, 32, 64, 'fog', 'outfit')
    c.dot(32, 53, 'candle', 'prop'); c.dot(32, 57, 'candle', 'prop')
    face(c, 32, 28, skin='parchment', shade='parch_dark', light='white', jaw=0.9)
    c.hair_cap(32, 20, 15, 13, 'plum_dark', 'plum', lambda x: 21 - abs(x - 32) * 0.2)
    c.rect(16, 20, 19, 36, 'plum_dark', 'hair'); c.rect(45, 20, 48, 36, 'plum_dark', 'hair')
    eyes(c, 32, 28, brow='plum_dark'); nose(c, 32, 33); mouth(c, 32, 40, 'burg_dark')
    # wide hat with dotted veil falling over the face to the chin
    c.rect(6, 15, 58, 18, 'black', 'headwear'); c.rect(10, 13, 54, 15, 'plum_dark', 'headwear')
    c.ellipse(32, 7, 18, 11, 'black', 'headwear', 'shadow', 'plum_dark')
    c.rect(14, 6, 50, 14, 'black', 'headwear'); c.rect(16, 6, 27, 6, 'plum_dark', 'headwear')
    c.rect(7, 18, 57, 20, 'shadow', 'headwear')
    for x in range(11, 55, 5):
        c.dot(x, 22 + (x % 3), 'fog', 'prop'); c.dot(x + 2, 27 + (x % 2), 'fog', 'prop'); c.dot(x, 32, 'fog', 'prop'); c.dot(x + 1, 37, 'fog_dark', 'prop')
    for x in range(13, 54, 6):
        c.dot(x, 42, 'fog_dark', 'prop'); c.dot(x + 2, 45, 'fog_dark', 'prop')
    # lace gloves at her crossed hands
    c.rect(20, 63, 30, 66, 'fog_light', 'prop'); c.rect(34, 63, 44, 66, 'fog_light', 'prop')
    for x in (22, 26, 36, 40): c.dot(x, 65, 'fog', 'prop')
    c.shift(0, 3); c.outline('shadow')
