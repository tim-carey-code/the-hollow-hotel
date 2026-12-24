"""Theo Lark: young clerk in a too-large bowler, narrow suit, big suitcase with travel labels."""
KIND = 'legs'
LEG_Y = 32
BACK = 'fog_dark'
HEAD_Y = 14


def figure(c, back):
    # thin trousers, neat shoes, a little knock-kneed
    c.rect(12, 32, 14, 45, 'fog_dark', 'outfit'); c.rect(18, 32, 20, 45, 'fog_dark', 'outfit')
    c.rect(12, 32, 13, 44, 'fog', 'outfit'); c.rect(18, 32, 18, 44, 'fog', 'outfit')
    c.rect(11, 45, 14, 46, 'black', 'outfit'); c.rect(18, 45, 21, 46, 'black', 'outfit')
    c.dot(13, 46, 'wood_light', 'outfit'); c.dot(20, 46, 'wood_light', 'outfit')
    # short suit jacket, oversized in the shoulders
    c.poly([(10, 18), (22, 18), (25, 23), (24, 32), (8, 32), (7, 23)], 'fog', 'outfit')
    c.rect(8, 22, 10, 32, 'fog_light', 'outfit'); c.rect(22, 22, 24, 31, 'fog_dark', 'outfit')
    c.rect(8, 31, 24, 32, 'fog_dark', 'outfit')
    c.rect(13, 17, 19, 21, 'white', 'outfit'); c.rect(15, 18, 17, 22, 'burgundy', 'outfit')
    c.line(16, 21, 16, 31, 'fog_dark', 'outfit')
    for y in (24, 27, 30):
        c.dot(15, y, 'candle', 'prop')
    # arms; left carries a large suitcase
    c.rect(6, 21, 8, 29, 'fog', 'outfit'); c.rect(24, 21, 26, 29, 'fog_dark', 'outfit')
    c.rect(5, 30, 8, 32, 'skin', 'body'); c.rect(24, 30, 27, 32, 'skin_dark', 'body')
    # suitcase sits low at the left, wider than his legs
    if not back:
        c.rect(2, 34, 12, 45, 'wood', 'prop'); c.rect(2, 34, 12, 35, 'wood_light', 'prop')
        c.rect(2, 34, 2, 45, 'wood_dark', 'prop'); c.rect(12, 34, 12, 45, 'wood_dark', 'prop')
        c.rect(4, 37, 10, 43, 'wood_dark', 'prop'); c.rect(5, 38, 9, 42, 'candle_dark', 'prop')
        c.rect(6, 39, 8, 41, 'white', 'prop'); c.dot(7, 40, 'burgundy', 'prop')
        c.rect(4, 31, 5, 34, 'wood_dark', 'prop'); c.rect(9, 31, 11, 34, 'wood_dark', 'prop'); c.rect(5, 30, 10, 31, 'wood', 'prop')
        c.rect(3, 44, 4, 46, 'black', 'prop'); c.rect(10, 44, 11, 46, 'black', 'prop')
    else:
        c.rect(2, 34, 12, 44, 'wood_dark', 'prop'); c.rect(3, 35, 11, 36, 'wood', 'prop')
    # head with prominent ears and nervous smile
    c.ellipse(16, 11, 5, 6, 'skin', 'body', 'skin_dark', 'parchment')
    c.dot(10, 12, 'skin', 'body'); c.dot(22, 12, 'skin', 'body')
    if back:
        c.rect(11, 8, 21, 13, 'burg_dark', 'hair')
        return
    c.rect(11, 8, 14, 10, 'burg_dark', 'hair'); c.rect(19, 8, 21, 10, 'burg_dark', 'hair')
    c.dot(13, 11, 'black', 'body'); c.dot(19, 11, 'black', 'body')
    c.dot(11, 11, 'black', 'body'); c.dot(10, 11, 'black', 'body'); c.dot(21, 11, 'black', 'body'); c.dot(22, 11, 'black', 'body')
    c.line(14, 14, 18, 14, 'burg_dark', 'body')
    # enormous bowler: wide brim, taller dome than his head
    c.rect(7, 7, 24, 7, 'fog_dark', 'headwear'); c.rect(8, 6, 23, 6, 'fog', 'headwear')
    c.ellipse(16, 1, 7, 6, 'fog_dark', 'headwear', 'black', 'fog')
    c.rect(9, 1, 23, 6, 'fog_dark', 'headwear')
    c.rect(10, 2, 15, 2, 'fog', 'headwear'); c.rect(8, 6, 24, 7, 'black', 'headwear')


def down(c):
    figure(c, False)
    c.outline('shadow')


def back(c):
    figure(c, True)
    c.rect(7, 7, 24, 7, 'fog_dark', 'headwear'); c.rect(8, 6, 23, 6, 'fog', 'headwear')
    c.ellipse(16, 1, 7, 6, 'fog_dark', 'headwear', 'black', 'fog')
    c.rect(9, 1, 23, 6, 'fog_dark', 'headwear')
    c.rect(10, 2, 15, 2, 'fog', 'headwear'); c.rect(8, 6, 24, 7, 'black', 'headwear')
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    # narrow suit shoulders and big collar
    c.ellipse(32, 72, 21, 20, 'fog', 'outfit', 'fog_dark', 'fog_light')
    c.poly([(19, 60), (27, 48), (32, 55), (37, 48), (45, 60)], 'fog', 'outfit')
    c.line(27, 51, 32, 62, 'fog_dark', 'outfit'); c.line(37, 51, 32, 62, 'fog_dark', 'outfit')
    c.rect(27, 56, 37, 64, 'white', 'outfit'); c.line(32, 58, 32, 64, 'fog_dark', 'outfit')
    c.dot(32, 61, 'candle', 'prop')
    face(c, 32, 29, skin='skin', shade='skin_dark', light='parchment')
    c.dot(16, 29, 'skin', 'body'); c.dot(17, 30, 'skin_dark', 'body')
    c.dot(47, 29, 'skin', 'body'); c.dot(46, 30, 'skin_dark', 'body')
    eyes(c, 32, 29, brow='burg_dark')
    nose(c, 32, 34); mouth(c, 32, 41, 'burg_dark')
    c.dot(26, 39, 'skin_dark'); c.dot(38, 39, 'skin_dark')
    # huge bowler
    c.rect(7, 15, 57, 19, 'black', 'headwear'); c.rect(11, 14, 53, 15, 'fog', 'headwear')
    c.ellipse(32, 8, 19, 14, 'fog_dark', 'headwear', 'black', 'fog')
    c.rect(13, 7, 51, 15, 'fog_dark', 'headwear')
    c.rect(15, 6, 27, 6, 'fog', 'headwear'); c.rect(12, 14, 52, 15, 'black', 'headwear')
    # travel sticker on the bowl
    c.rect(43, 9, 49, 12, 'white', 'prop'); c.dot(46, 10, 'burgundy', 'prop'); c.dot(47, 11, 'burgundy', 'prop')
    # suitcase handle peeking at the shoulder
    c.rect(2, 55, 14, 62, 'wood', 'prop'); c.rect(2, 55, 14, 56, 'wood_light', 'prop')
    c.rect(5, 52, 7, 55, 'wood_dark', 'prop'); c.rect(10, 52, 12, 55, 'wood_dark', 'prop'); c.rect(6, 51, 11, 52, 'wood_dark', 'prop')
    c.shift(0, 3)
    c.outline('shadow')
