"""Nell Gannet, the harbour fishmonger: knitted burgundy cap, yellow oilskin smock, rubber boots,
a creel of fish on her hip. Older, sturdy, weathered."""
KIND = 'legs'
LEG_Y = 38
BACK = 'fog_light'
HEAD_Y = 19


def down(c):
    # boots: tall black rubber, folded tops
    c.rect(10, 36, 14, 44, 'black', 'outfit'); c.rect(17, 36, 21, 44, 'black', 'outfit')
    c.rect(10, 36, 14, 37, 'fog_dark', 'outfit'); c.rect(17, 36, 21, 37, 'fog_dark', 'outfit')
    c.rect(9, 45, 14, 46, 'black', 'outfit'); c.rect(17, 45, 22, 46, 'black', 'outfit')
    c.dot(11, 39, 'fog', 'outfit'); c.dot(18, 39, 'fog', 'outfit')
    # oilskin smock, flared to the knee
    c.poly([(10, 17), (22, 17), (24, 36), (8, 36)], 'candle', 'outfit')
    c.poly([(10, 17), (12, 17), (10, 36), (8, 36)], 'white', 'outfit')
    c.poly([(20, 17), (22, 17), (24, 36), (21, 36)], 'candle_dark', 'outfit')
    c.rect(8, 35, 24, 35, 'candle_dark', 'outfit')
    c.line(16, 18, 16, 34, 'candle_dark', 'outfit')                     # front seam
    c.rect(11, 26, 21, 26, 'candle_dark', 'outfit')                     # pocket flap
    # arms: left hangs, right holds the creel strap
    c.rect(6, 18, 9, 27, 'candle', 'outfit'); c.rect(6, 18, 6, 27, 'white', 'outfit')
    c.rect(6, 28, 9, 29, 'skin_dark', 'body')
    c.rect(23, 18, 26, 24, 'candle_dark', 'outfit')
    c.rect(24, 25, 26, 26, 'skin_dark', 'body')
    # creel on the right hip: wicker basket with a tail fish sticking out
    c.rect(23, 27, 31, 34, 'wood', 'prop')
    c.rect(23, 27, 31, 27, 'wood_light', 'prop'); c.rect(23, 34, 31, 34, 'wood_dark', 'prop')
    for x in (25, 28):
        c.line(x, 28, x, 33, 'wood_dark', 'prop')
    c.rect(25, 24, 30, 26, 'fog_light', 'prop'); c.dot(31, 23, 'fog_light', 'prop'); c.dot(31, 25, 'fog_light', 'prop')
    c.dot(26, 25, 'black', 'prop'); c.dot(29, 24, 'fog', 'prop')
    c.line(22, 17, 26, 27, 'wood_dark', 'prop')                         # strap
    # head: weathered face, grey hair under a knitted cap with a rolled brim
    c.ellipse(16, 11, 5, 5, 'skin', 'body', 'skin_dark', 'parchment')
    c.rect(10, 10, 11, 15, 'fog_light', 'hair'); c.rect(21, 10, 22, 15, 'fog_light', 'hair')
    c.rect(11, 3, 21, 8, 'burgundy', 'headwear'); c.rect(12, 2, 20, 2, 'burgundy', 'headwear')
    c.rect(10, 7, 22, 8, 'burg_dark', 'headwear')
    c.rect(12, 3, 13, 6, 'plum_light', 'headwear')
    c.dot(16, 1, 'burg_dark', 'headwear')
    c.dot(14, 11, 'black', 'body'); c.dot(18, 11, 'black', 'body')
    c.line(13, 10, 14, 10, 'fog_light', 'hair'); c.line(18, 10, 19, 10, 'fog_light', 'hair')
    c.dot(16, 13, 'skin_dark', 'body')
    c.line(15, 15, 17, 15, 'burg_dark', 'body'); c.dot(13, 14, 'skin_dark', 'body'); c.dot(19, 14, 'skin_dark', 'body')
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose
    c.ellipse(32, 68, 30, 23, 'candle', 'outfit', 'candle_dark', 'white')
    c.rect(29, 50, 35, 64, 'candle_dark', 'outfit')                     # collar seam
    c.poly([(22, 46), (32, 54), (42, 46), (44, 52), (32, 60), (20, 52)], 'candle', 'outfit')
    c.line(20, 52, 32, 60, 'candle_dark', 'outfit'); c.line(44, 52, 32, 60, 'candle_dark', 'outfit')
    face(c, 32, 27)
    # weathering: crow's feet and cheek lines
    c.line(19, 26, 21, 27, 'skin_dark'); c.line(43, 27, 45, 26, 'skin_dark')
    c.line(24, 34, 25, 38, 'skin_dark'); c.line(40, 34, 39, 38, 'skin_dark')
    # grey hair escaping at the sides
    c.rect(15, 18, 18, 34, 'fog_light', 'hair'); c.rect(46, 18, 49, 34, 'fog_light', 'hair')
    c.rect(15, 30, 16, 36, 'fog', 'hair'); c.rect(48, 30, 49, 36, 'fog', 'hair')
    # knitted cap with a rolled brim and ribbing
    c.hair_cap(32, 16, 18, 14, 'burgundy', 'plum_light', lambda x: 18, 'headwear')
    c.rect(14, 16, 50, 20, 'burg_dark', 'headwear')
    for x in range(16, 50, 3):
        c.line(x, 5, x, 15, 'burg_dark', 'headwear')
    c.ellipse(32, 3, 4, 2, 'burgundy', 'headwear', 'burg_dark', None)
    eyes(c, 32, 27, brow='fog_light')
    nose(c, 32, 32)
    c.line(28, 39, 36, 39, 'burg_dark'); c.dot(27, 38, 'skin_dark'); c.dot(37, 38, 'skin_dark')
    c.shift(0, 4)
    c.outline('shadow')
