"""Oswin Tate: very upright and tall; top hat, burgundy frock coat, cravat, monocle."""
KIND = 'legs'
LEG_Y = 41
BACK = 'fog_dark'
HEAD_Y = 17


def down(c):
    # legs: striped trousers, pale spats, polished shoes
    c.rect(12, 41, 15, 44, 'fog_dark', 'outfit'); c.rect(17, 41, 20, 44, 'fog_dark', 'outfit')
    c.rect(12, 41, 12, 43, 'fog', 'outfit'); c.rect(17, 41, 17, 43, 'fog', 'outfit')
    c.rect(12, 44, 15, 44, 'parch_dark', 'outfit'); c.rect(17, 44, 20, 44, 'parch_dark', 'outfit')
    c.rect(11, 45, 15, 46, 'black', 'outfit'); c.rect(17, 45, 21, 46, 'black', 'outfit')
    c.dot(12, 45, 'fog_light', 'outfit'); c.dot(17, 45, 'fog_light', 'outfit')
    # frock coat: straight shoulders, nipped waist, tails flaring to the knee
    c.poly([(11, 20), (21, 20), (23, 22), (22, 31), (27, 42), (5, 42), (10, 31), (9, 22)], 'burgundy', 'outfit')
    c.poly([(9, 22), (11, 20), (11, 31), (7, 42), (5, 42), (10, 31)], 'plum_light', 'outfit')          # lit left edge
    c.poly([(21, 20), (24, 22), (22, 31), (27, 42), (24, 42), (20, 31)], 'burg_dark', 'outfit')       # shaded right
    c.rect(5, 41, 26, 42, 'burg_dark', 'outfit')                                                     # hem
    c.line(16, 33, 16, 41, 'burg_dark', 'outfit')                                                    # tail split
    # waistcoat, shirt and cravat in the coat's open V
    c.poly([(13, 20), (19, 20), (18, 33), (14, 33)], 'plum_dark', 'outfit')
    c.rect(14, 22, 14, 31, 'plum', 'outfit')
    for y in (25, 28, 31):
        c.dot(16, y, 'candle', 'prop')
    c.line(19, 27, 17, 30, 'candle', 'prop')                                                         # watch chain
    c.poly([(11, 20), (13, 20), (15, 28), (14, 31)], 'burg_dark', 'outfit')                          # lapels
    c.poly([(21, 20), (19, 20), (17, 28), (18, 31)], 'burg_dark', 'outfit')
    c.line(11, 21, 14, 29, 'plum_light', 'outfit')
    c.rect(13, 18, 19, 18, 'white', 'outfit'); c.rect(14, 19, 18, 19, 'white', 'outfit')            # collar
    c.rect(15, 20, 17, 22, 'white', 'outfit'); c.rect(17, 20, 17, 22, 'parch_dark', 'outfit')       # cravat knot
    c.dot(16, 21, 'candle_dark', 'prop')
    # arms and white gloves, a dark seam where the sleeve meets the body
    c.rect(8, 22, 9, 33, 'burgundy', 'outfit'); c.rect(8, 34, 10, 36, 'white', 'prop'); c.dot(10, 36, 'parch_dark', 'prop')
    c.rect(22, 22, 23, 33, 'burg_dark', 'outfit'); c.rect(22, 34, 24, 36, 'parch_dark', 'prop')
    c.line(10, 24, 10, 33, 'burg_dark', 'outfit'); c.line(21, 24, 21, 33, 'black', 'outfit')
    # head: long narrow face, dark side-whiskers, monocle
    c.ellipse(16, 14, 5, 4, 'skin', 'body', 'skin_dark', 'parchment')
    c.rect(11, 11, 11, 14, 'black', 'hair'); c.rect(21, 11, 21, 14, 'black', 'hair')
    c.dot(14, 13, 'black', 'body'); c.dot(18, 13, 'black', 'body')                                  # eyes
    c.rect(13, 12, 15, 12, 'black', 'hair'); c.rect(17, 11, 18, 11, 'black', 'hair')                # brows
    c.rect(17, 12, 19, 14, 'candle_dark', 'prop'); c.dot(18, 13, 'black', 'body')                   # monocle ring
    c.line(19, 15, 20, 20, 'candle_dark', 'prop')                                                         # monocle chain
    c.rect(14, 15, 18, 15, 'black', 'prop')                                                          # moustache
    c.dot(13, 16, 'black', 'prop'); c.dot(19, 16, 'black', 'prop')
    # top hat: tall crown, narrow brim, burgundy band
    c.rect(12, 3, 20, 7, 'black', 'headwear')
    c.rect(12, 3, 13, 7, 'fog_dark', 'headwear'); c.rect(12, 3, 20, 3, 'fog', 'headwear')
    c.rect(12, 7, 20, 7, 'burgundy', 'headwear'); c.dot(12, 7, 'plum_light', 'headwear')
    c.rect(10, 8, 22, 9, 'black', 'headwear'); c.rect(10, 8, 11, 8, 'fog_dark', 'headwear')
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    # burgundy frock coat, black-burgundy lapels, white cravat with a pin
    c.ellipse(32, 68, 28, 22, 'burgundy', 'outfit', 'burg_dark', 'plum_light')
    c.poly([(18, 64), (24, 48), (32, 58), (40, 48), (46, 64)], 'burg_dark', 'outfit')
    c.poly([(26, 52), (32, 58), (38, 52), (36, 64), (28, 64)], 'candle_dark', 'outfit')
    c.rect(24, 44, 40, 52, 'white', 'outfit'); c.rect(38, 44, 40, 52, 'parch_dark', 'outfit')
    c.line(26, 46, 38, 50, 'parch_dark', 'outfit'); c.line(27, 50, 37, 46, 'parch_dark', 'outfit')
    c.dot(32, 51, 'candle', 'prop'); c.dot(32, 52, 'candle_dark', 'prop')
    # narrower, longer face
    c.rect(27, 38, 37, 46, 'skin_dark', 'body')
    c.ellipse(32, 26, 12, 17, 'skin', 'body', 'skin_dark', 'parchment')
    # whiskers under the hat
    c.rect(19, 16, 21, 28, 'black', 'hair'); c.rect(43, 16, 45, 28, 'black', 'hair')
    c.rect(19, 16, 19, 24, 'fog_dark', 'hair')
    # top hat: crown runs off the top, brim over the brow
    c.rect(18, 0, 46, 9, 'black', 'headwear'); c.rect(18, 0, 22, 9, 'fog_dark', 'headwear'); c.rect(18, 0, 19, 9, 'fog', 'headwear')
    c.rect(18, 8, 46, 11, 'burgundy', 'headwear'); c.rect(18, 8, 21, 11, 'plum_light', 'headwear'); c.rect(42, 8, 46, 11, 'burg_dark', 'headwear')
    c.rect(10, 12, 54, 14, 'black', 'headwear'); c.rect(10, 12, 16, 12, 'fog_dark', 'headwear'); c.rect(10, 12, 12, 12, 'fog', 'headwear')
    eyes(c, 32, 26, brow='black', sep=6)
    # monocle on his right eye (viewer's right), chain down to the lapel
    c.rect(32 + 6 - 4, 23, 32 + 6 + 4, 23, 'candle_dark', 'prop'); c.rect(32 + 6 - 4, 29, 32 + 6 + 4, 29, 'candle_dark', 'prop')
    c.rect(32 + 6 - 4, 23, 32 + 6 - 4, 29, 'candle_dark', 'prop'); c.rect(32 + 6 + 4, 23, 32 + 6 + 4, 29, 'candle_dark', 'prop')
    c.line(32 + 10, 30, 32 + 12, 44, 'candle', 'prop')
    nose(c, 32, 31)
    c.rect(26, 35, 38, 36, 'black', 'prop'); c.dot(25, 37, 'black', 'prop'); c.dot(39, 37, 'black', 'prop')   # moustache
    mouth(c, 32, 39, 'burg_dark')
    c.shift(0, 4)
    c.outline('shadow')
