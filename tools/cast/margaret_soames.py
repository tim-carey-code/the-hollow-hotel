"""Margaret Soames: short and round; knitted plum shawl, white bun, carpet bag."""
KIND = 'skirt'
HEM_Y = 43
BACK = 'parchment'
HEAD_Y = 24


def down(c):
    # shoes
    c.rect(10, 46, 14, 47, 'black', 'outfit'); c.rect(18, 46, 22, 47, 'black', 'outfit')
    # full skirt, a bell that nearly touches the floor
    c.poly([(8, 34), (24, 34), (27, 46), (5, 46)], 'fog', 'outfit')
    c.poly([(8, 34), (12, 34), (10, 46), (5, 46)], 'fog_light', 'outfit')
    c.poly([(21, 34), (24, 34), (27, 46), (23, 46)], 'fog_dark', 'outfit')
    c.rect(5, 43, 26, 45, 'fog_dark', 'outfit')                # hem band
    for x in range(6, 26, 4):
        c.dot(x, 44, 'fog_light', 'outfit')
    # knitted shawl: round shoulders, a point at the front
    c.ellipse(16, 30, 11, 7, 'plum', 'outfit', 'plum_dark', 'plum_light')
    c.poly([(7, 32), (25, 32), (16, 39)], 'plum', 'outfit')
    c.poly([(7, 32), (13, 32), (14, 36)], 'plum_light', 'outfit')
    c.poly([(19, 32), (25, 32), (17, 38)], 'plum_dark', 'outfit')
    for i in range(3):                                          # knitted cable down the front
        c.dot(15, 31 + i * 3, 'plum_light', 'outfit'); c.dot(16, 32 + i * 3, 'plum_dark', 'outfit')
    for x, y in ((8, 33), (10, 35), (12, 37), (14, 39), (18, 39), (20, 37), (22, 35), (24, 33)):   # fringe along the hem
        c.dot(x, y, 'plum_light' if x < 16 else 'plum_dark', 'outfit')
    c.rect(11, 23, 21, 24, 'plum_light', 'outfit')              # high collar of the shawl
    c.rect(20, 23, 21, 24, 'plum', 'outfit')
    # arms: left tucked, right hand holds the bag
    c.rect(4, 28, 6, 34, 'plum', 'outfit'); c.rect(4, 35, 6, 36, 'skin', 'body')
    c.rect(26, 28, 28, 34, 'plum_dark', 'outfit'); c.rect(26, 35, 28, 36, 'skin', 'body')
    # carpet bag: handle, patterned body, clasp
    c.line(26, 37, 26, 39, 'wood_dark', 'prop'); c.line(30, 37, 30, 39, 'wood_dark', 'prop'); c.rect(26, 37, 30, 37, 'wood_dark', 'prop')
    c.rect(24, 39, 31, 45, 'burg_dark', 'prop')
    c.rect(24, 39, 25, 45, 'burgundy', 'prop')
    c.rect(24, 41, 31, 41, 'candle_dark', 'prop'); c.rect(24, 44, 31, 44, 'candle_dark', 'prop')
    for x in (26, 29):
        c.dot(x, 42, 'candle', 'prop'); c.dot(x, 43, 'candle', 'prop')
    c.dot(27, 39, 'candle', 'prop'); c.dot(28, 39, 'candle', 'prop')
    # head: soft round face sunk into the shawl, white hair swept up into a bun
    c.ellipse(16, 20, 6, 5, 'skin', 'body', 'skin_dark', 'parchment')
    c.ellipse(16, 12, 4, 3, 'white', 'hair', 'parchment', None)                       # the bun
    c.rect(11, 15, 21, 16, 'white', 'hair'); c.rect(12, 14, 20, 14, 'white', 'hair')
    c.rect(10, 16, 11, 20, 'white', 'hair'); c.rect(21, 16, 22, 20, 'parchment', 'hair')
    c.rect(18, 15, 21, 15, 'parchment', 'hair')
    c.dot(13, 20, 'black', 'body'); c.dot(19, 20, 'black', 'body')                    # eyes
    c.dot(12, 22, 'skin_dark', 'body'); c.dot(20, 22, 'skin_dark', 'body')            # rosy cheeks
    c.line(15, 23, 17, 23, 'burg_dark', 'body')
    c.outline('shadow')


def side(c):
    """Right-facing profile: bun high at the back, round shawl, carpet bag carried in front."""
    c.rect(12, 46, 16, 47, 'black', 'outfit'); c.rect(18, 46, 22, 47, 'black', 'outfit')
    # full skirt
    c.poly([(10, 34), (21, 34), (24, 46), (7, 46)], 'fog', 'outfit')
    c.poly([(10, 34), (13, 34), (11, 46), (7, 46)], 'fog_dark', 'outfit')
    c.poly([(19, 34), (21, 34), (24, 46), (20, 46)], 'fog_light', 'outfit')
    c.rect(7, 43, 23, 45, 'fog_dark', 'outfit')
    for x in range(8, 23, 4):
        c.dot(x, 44, 'fog_light', 'outfit')
    # shawl: a round back, the point hanging in front
    c.ellipse(15, 30, 8, 7, 'plum', 'outfit', 'plum_dark', 'plum_light')
    c.poly([(9, 32), (22, 32), (20, 38), (17, 35)], 'plum', 'outfit')
    c.poly([(19, 32), (22, 31), (20, 37)], 'plum_light', 'outfit')
    for x, y in ((9, 33), (11, 35), (14, 36), (17, 36), (19, 38), (21, 36)):
        c.dot(x, y, 'plum_dark', 'outfit')
    c.rect(12, 23, 20, 24, 'plum_light', 'outfit'); c.rect(12, 23, 13, 24, 'plum', 'outfit')
    # near arm down and a little forward, holding the carpet bag
    c.poly([(13, 27), (17, 27), (20, 34), (17, 35)], 'plum_dark', 'outfit')
    c.line(14, 27, 17, 33, 'plum', 'outfit', 2)
    c.rect(19, 35, 21, 36, 'skin', 'body')
    c.line(18, 37, 18, 39, 'wood_dark', 'prop'); c.line(23, 37, 23, 39, 'wood_dark', 'prop'); c.rect(18, 37, 23, 37, 'wood_dark', 'prop')
    c.rect(17, 39, 25, 45, 'burg_dark', 'prop'); c.rect(17, 39, 18, 45, 'burgundy', 'prop')
    c.rect(17, 41, 25, 41, 'candle_dark', 'prop'); c.rect(17, 44, 25, 44, 'candle_dark', 'prop')
    for x in (20, 23):
        c.dot(x, 42, 'candle', 'prop'); c.dot(x, 43, 'candle', 'prop')
    c.dot(20, 39, 'candle', 'prop'); c.dot(21, 39, 'candle', 'prop')
    # head in profile, white hair swept back and up into the bun
    c.ellipse(17, 20, 5, 5, 'skin', 'body', 'skin_dark', 'parchment')
    c.dot(22, 21, 'skin', 'body')
    c.ellipse(13, 12, 4, 3, 'white', 'hair', 'parchment', None)
    c.rect(13, 15, 20, 16, 'white', 'hair'); c.rect(14, 14, 18, 14, 'white', 'hair')
    c.rect(11, 16, 15, 22, 'white', 'hair'); c.rect(12, 23, 14, 23, 'parchment', 'hair')
    c.line(11, 17, 11, 22, 'parchment', 'hair'); c.line(14, 18, 16, 16, 'parchment', 'hair')
    c.dot(20, 19, 'black', 'body')
    c.dot(19, 22, 'skin_dark', 'body')
    c.line(20, 23, 21, 23, 'burg_dark', 'body')
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    c.ellipse(32, 68, 30, 22, 'plum', 'outfit', 'plum_dark', 'plum_light')
    c.poly([(18, 64), (24, 50), (32, 58), (40, 50), (46, 64)], 'plum_dark', 'outfit')
    c.rect(22, 44, 42, 50, 'plum_light', 'outfit'); c.rect(40, 44, 42, 50, 'plum', 'outfit')
    for x in range(23, 42, 4):
        c.dot(x, 47, 'plum', 'outfit')                           # knit stitches
    for i in range(5):
        c.dot(30 + i * 2, 56 + (i % 2), 'plum_light', 'outfit')
    # round face
    c.rect(26, 38, 38, 46, 'skin_dark', 'body')
    c.ellipse(32, 26, 15, 16, 'skin', 'body', 'skin_dark', 'parchment')
    # white hair, centre part, bun on top
    c.ellipse(32, 5, 10, 8, 'white', 'hair', 'parchment', None)
    c.hair_cap(32, 15, 18, 14, 'white', None, lambda x: 19 + abs(x - 32) * 0.15)
    c.rect(14, 17, 16, 22, 'white', 'hair'); c.rect(48, 17, 50, 22, 'parchment', 'hair')
    c.rect(15, 23, 15, 25, 'white', 'hair'); c.rect(49, 23, 49, 25, 'parchment', 'hair')
    c.rect(22, 11, 28, 12, 'white', 'hair')
    c.ellipse(32, 6, 8, 6, 'white', 'hair', 'parchment', None)                  # the bun
    c.line(24, 11, 40, 11, 'parchment', 'hair')
    for x in range(20, 46, 3):
        c.dot(x, 18 + int(abs(x - 32) * 0.05), 'parchment', 'hair')
    eyes(c, 32, 26, brow='parch_dark', sep=7)
    for sx in (-7, 7):                                           # round gold spectacles
        c.rect(32 + sx - 4, 24, 32 + sx + 4, 24, 'candle_dark', 'prop'); c.rect(32 + sx - 4, 30, 32 + sx + 4, 30, 'candle_dark', 'prop')
        c.rect(32 + sx - 4, 24, 32 + sx - 4, 30, 'candle_dark', 'prop'); c.rect(32 + sx + 4, 24, 32 + sx + 4, 30, 'candle_dark', 'prop')
    c.line(32 - 3, 27, 32 + 3, 27, 'candle_dark', 'prop')
    nose(c, 32, 31)
    c.rect(21, 34, 23, 35, 'skin_dark', 'body'); c.rect(41, 34, 43, 35, 'skin_dark', 'body')
    mouth(c, 32, 38, 'burgundy')
    c.shift(0, 4)
    c.outline('shadow')
