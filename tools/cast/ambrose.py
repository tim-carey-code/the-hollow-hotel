"""Ambrose, the night porter (spirit): peaked porter cap, long fog-blue coat with brass buttons that tapers into a wisp, a lantern."""
KIND = 'float'
WISP_Y = 41
BACK = 'parch_dark'
HEAD_Y = 17


def down(c):
    # coat: wide flared skirt of the coat, then it tapers into a wisp (no feet)
    c.poly([(10, 18), (22, 18), (25, 21), (25, 30), (27, 37), (3, 37), (6, 30), (7, 21)], 'fog', 'outfit')
    rows = {37: (3, 27), 38: (4, 26), 39: (6, 24), 40: (8, 22), 41: (10, 21), 42: (12, 20), 43: (13, 19),
            44: (14, 19), 45: (16, 20)}
    for y, (a, b) in rows.items():
        c.rect(a, y, b, y, 'fog', 'outfit')
    c.rect(7, 21, 10, 36, 'fog_light', 'outfit')                 # lit left side
    c.rect(6, 30, 8, 37, 'fog_light', 'outfit')
    c.rect(22, 21, 25, 36, 'fog_dark', 'outfit')                 # shaded right side
    c.rect(26, 36, 27, 37, 'fog_dark', 'outfit')
    for y, a, b in ((37, 3, 6), (38, 4, 7), (39, 6, 9), (40, 8, 11), (41, 10, 12), (42, 12, 13)):
        c.rect(a, y, b, y, 'fog_light', 'outfit')
    for y, a, b in ((37, 24, 27), (38, 23, 26), (39, 21, 24), (40, 19, 22), (41, 18, 21), (42, 17, 20), (43, 17, 19), (44, 17, 19), (45, 18, 20)):
        c.rect(a, y, b, y, 'fog_dark', 'outfit')
    c.line(16, 20, 16, 40, 'fog_dark', 'outfit')                 # the double-breasted front
    c.rect(8, 36, 25, 36, 'fog_dark', 'outfit')                  # hem band
    c.rect(9, 36, 12, 36, 'fog', 'outfit')
    for y in (22, 26, 30, 34):
        c.dot(13, y, 'candle', 'prop'); c.dot(19, y, 'candle', 'prop')   # brass buttons
    c.poly([(13, 18), (19, 18), (16, 22)], 'white', 'outfit')    # shirt front
    c.line(11, 18, 15, 23, 'fog_light', 'outfit'); c.line(21, 18, 17, 23, 'fog_dark', 'outfit')  # lapels
    # arms: left hangs, white glove; right holds the lantern
    c.rect(4, 20, 7, 31, 'fog_light', 'outfit'); c.rect(4, 32, 7, 34, 'white', 'body'); c.rect(4, 31, 7, 31, 'candle', 'prop')
    c.rect(25, 20, 28, 27, 'fog', 'outfit'); c.rect(28, 20, 28, 27, 'fog_dark', 'outfit'); c.rect(25, 27, 28, 27, 'candle', 'prop')
    c.rect(28, 28, 30, 29, 'white', 'body')
    # lantern: ring, brass cap, glowing glass, base
    c.line(29, 30, 29, 31, 'candle_dark', 'prop')
    c.rect(27, 32, 31, 32, 'candle_dark', 'prop')
    c.rect(27, 33, 31, 38, 'candle', 'prop'); c.rect(28, 34, 30, 37, 'white', 'prop')
    c.line(27, 33, 27, 38, 'wood_dark', 'prop'); c.line(31, 33, 31, 38, 'wood_dark', 'prop')
    c.rect(27, 39, 31, 39, 'wood_dark', 'prop')
    # head: old face, white mutton chops, drooping moustache
    c.ellipse(16, 13, 5, 5, 'parchment', 'body', 'parch_dark', 'white')
    c.rect(11, 12, 12, 16, 'white', 'hair'); c.rect(20, 12, 21, 16, 'white', 'hair')
    c.rect(13, 15, 19, 15, 'white', 'hair'); c.dot(13, 16, 'white', 'hair'); c.dot(19, 16, 'white', 'hair')
    c.dot(14, 12, 'black', 'body'); c.dot(18, 12, 'black', 'body')
    c.line(13, 11, 15, 11, 'parch_dark', 'hair'); c.line(17, 11, 19, 11, 'parch_dark', 'hair')
    c.dot(16, 14, 'parch_dark', 'body')
    c.rect(14, 18, 18, 18, 'white', 'outfit')                    # collar
    # peaked porter cap
    c.rect(11, 3, 21, 6, 'fog_dark', 'headwear'); c.rect(12, 2, 20, 2, 'fog_dark', 'headwear')
    c.rect(12, 3, 15, 4, 'fog', 'headwear')
    c.rect(11, 7, 21, 7, 'candle', 'headwear'); c.dot(16, 7, 'white', 'headwear')   # brass band + badge
    c.rect(9, 8, 23, 8, 'black', 'headwear')                    # visor
    c.outline('spec_dark')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    # tall-collared coat, brass buttons
    c.ellipse(32, 68, 28, 22, 'fog', 'outfit', 'fog_dark', 'fog_light')
    c.poly([(18, 64), (22, 48), (32, 54), (42, 48), (46, 64)], 'fog_dark', 'outfit')
    c.line(32, 54, 32, 64, 'black', 'outfit')
    for y in (56, 60):
        c.dot(27, y, 'candle', 'prop'); c.dot(37, y, 'candle', 'prop')
    c.poly([(26, 44), (38, 44), (32, 54)], 'white', 'outfit')
    c.line(24, 44, 31, 54, 'fog_light', 'outfit'); c.line(40, 44, 33, 54, 'fog', 'outfit')
    c.rect(22, 44, 26, 50, 'fog_light', 'outfit'); c.rect(38, 44, 42, 50, 'fog', 'outfit')
    face(c, 32, 26, skin='parchment', shade='parch_dark', light='white')
    c.rect(26, 44, 38, 47, 'white', 'outfit')
    # white mutton chops and moustache
    c.rect(17, 22, 21, 36, 'white', 'hair'); c.rect(43, 22, 47, 36, 'white', 'hair')
    c.rect(17, 22, 18, 34, 'parchment', 'hair')
    c.rect(24, 36, 40, 38, 'white', 'hair'); c.rect(26, 39, 38, 39, 'parch_dark', 'hair')
    eyes(c, 32, 26, brow='parch_dark')
    nose(c, 32, 31)
    c.line(29, 41, 35, 41, 'burg_dark', 'body')
    # porter cap
    c.rect(19, 3, 45, 11, 'fog_dark', 'headwear'); c.rect(21, 1, 43, 2, 'fog_dark', 'headwear')
    c.rect(20, 2, 30, 5, 'fog', 'headwear'); c.rect(21, 2, 26, 3, 'fog_light', 'headwear')
    c.rect(17, 12, 47, 15, 'candle', 'headwear'); c.rect(17, 12, 47, 12, 'candle_dark', 'headwear')
    c.rect(30, 12, 34, 15, 'white', 'prop'); c.dot(32, 13, 'candle_dark', 'prop')
    c.rect(19, 16, 45, 18, 'black', 'headwear')
    c.shift(0, 4)
    c.outline('spec_dark')
