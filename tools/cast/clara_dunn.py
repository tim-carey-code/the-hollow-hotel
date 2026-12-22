"""Clara Dunn: wide-brimmed mustard hat, slate cape, a notebook always to hand."""
KIND = 'legs'
LEG_Y = 42
BACK = 'wood_dark'
HEAD_Y = 19


def _figure(c, back):
    # boots
    c.rect(11, 42, 14, 44, 'wood_dark', 'outfit'); c.rect(18, 42, 21, 44, 'wood_dark', 'outfit')
    c.rect(10, 45, 14, 46, 'black', 'outfit'); c.rect(18, 45, 22, 46, 'black', 'outfit')
    # cape: round shoulders flaring to a wide hem
    c.poly([(11, 20), (21, 20), (24, 22), (28, 42), (4, 42), (8, 22)], 'fog', 'outfit')
    c.poly([(8, 22), (11, 20), (12, 20), (9, 42), (4, 42)], 'fog_light', 'outfit')
    c.poly([(20, 20), (21, 20), (24, 22), (28, 42), (23, 42)], 'fog_dark', 'outfit')
    c.line(10, 28, 8, 41, 'fog_light', 'outfit'); c.line(22, 28, 24, 41, 'fog_dark', 'outfit')
    c.rect(4, 41, 28, 42, 'candle_dark', 'outfit')                                  # mustard trim along the hem
    for x in range(5, 28, 3):
        c.dot(x, 41, 'candle', 'outfit')
    if back:
        c.line(16, 24, 16, 40, 'fog_dark', 'outfit')
    else:
        c.poly([(15, 24), (17, 24), (19, 41), (13, 41)], 'wood', 'outfit')           # the dress seen through the open cape
        c.rect(13, 38, 14, 40, 'wood_light', 'outfit'); c.rect(18, 36, 19, 40, 'wood_dark', 'outfit')
        c.line(14, 23, 14, 40, 'fog_dark', 'outfit'); c.line(18, 23, 18, 40, 'fog_dark', 'outfit')
    # collar and clasp
    c.rect(12, 20, 20, 21, 'fog_light', 'outfit'); c.rect(18, 20, 20, 21, 'fog', 'outfit')
    if not back:
        c.rect(15, 21, 17, 21, 'candle', 'prop'); c.dot(16, 22, 'candle_dark', 'prop')
    # head
    c.ellipse(16, 15, 5, 5, 'skin', 'body', 'skin_dark', 'parchment')
    c.rect(10, 12, 11, 19, 'wood_dark', 'hair'); c.rect(21, 12, 22, 19, 'wood_dark', 'hair')     # bob
    c.rect(10, 12, 10, 18, 'wood', 'hair'); c.rect(10, 19, 12, 19, 'wood_dark', 'hair'); c.rect(20, 19, 22, 19, 'wood_dark', 'hair')
    if back:
        c.ellipse(16, 15, 5, 5, 'wood_dark', 'hair', None, 'wood')
        c.rect(10, 12, 22, 19, 'wood_dark', 'hair'); c.rect(11, 14, 13, 16, 'wood', 'hair')
        c.rect(12, 20, 20, 20, 'wood_dark', 'hair')
    else:
        c.dot(14, 15, 'black', 'body'); c.dot(18, 15, 'black', 'body')                       # eyes
        c.line(15, 18, 17, 18, 'burg_dark', 'body')
        c.dot(13, 17, 'skin_dark', 'body'); c.dot(19, 17, 'skin_dark', 'body')
        c.line(11, 12, 21, 12, 'wood_dark', 'hair'); c.line(12, 13, 20, 13, 'wood_dark', 'hair')     # fringe under the brim
    # wide-brimmed hat with a low crown
    c.ellipse(16, 10, 15, 3, 'candle_dark', 'headwear', 'wood', 'candle')
    c.rect(11, 5, 21, 9, 'candle_dark', 'headwear'); c.rect(11, 5, 12, 8, 'candle', 'headwear'); c.rect(20, 5, 21, 9, 'wood', 'headwear')
    c.rect(11, 8, 21, 8, 'burgundy', 'headwear'); c.dot(11, 8, 'plum_light', 'headwear')       # band
    c.line(1, 10, 3, 11, 'candle_dark', 'headwear')
    c.line(2, 9, 8, 7, 'candle', 'headwear') if False else None
    # notebook clutched at the side, pencil tucked in the spine
    if not back:
        c.rect(3, 27, 9, 36, 'wood_dark', 'prop'); c.rect(4, 28, 9, 35, 'parchment', 'prop')
        c.rect(3, 27, 3, 36, 'wood', 'prop'); c.rect(9, 28, 9, 35, 'parch_dark', 'prop')
        for y in (30, 32, 34):
            c.line(5, y, 8, y, 'parch_dark', 'prop')
        c.rect(4, 27, 9, 27, 'burg_dark', 'prop')
        c.rect(9, 33, 11, 36, 'skin', 'body')                                             # hand over the cover
        c.line(6, 25, 7, 27, 'candle', 'prop')
    else:
        c.rect(3, 31, 5, 36, 'wood_dark', 'prop')
    c.outline('shadow')


def down(c):
    _figure(c, False)


def back(c):
    _figure(c, True)


def portrait(c):
    from draw_portraits import eyes, nose, mouth
    # slate cape with a clasp and a notebook held up in the corner
    c.ellipse(32, 68, 30, 22, 'fog', 'outfit', 'fog_dark', 'fog_light')
    c.rect(22, 44, 42, 52, 'fog_light', 'outfit'); c.rect(40, 44, 42, 52, 'fog', 'outfit')
    c.poly([(14, 64), (22, 50), (32, 58), (42, 50), (50, 64)], 'fog_dark', 'outfit')
    c.line(29, 54, 35, 54, 'candle', 'prop'); c.dot(32, 55, 'candle_dark', 'prop'); c.dot(32, 56, 'candle_dark', 'prop')
    c.rect(4, 50, 18, 63, 'wood_dark', 'prop'); c.rect(6, 52, 18, 63, 'parchment', 'prop'); c.rect(4, 50, 5, 63, 'wood', 'prop')
    for y in (55, 58, 61):
        c.line(8, y, 16, y, 'parch_dark', 'prop')
    c.rect(18, 52, 18, 63, 'parch_dark', 'prop')
    # face and bobbed hair
    c.rect(27, 38, 37, 46, 'skin_dark', 'body')
    c.ellipse(32, 26, 14, 16, 'skin', 'body', 'skin_dark', 'parchment')
    c.rect(15, 14, 20, 40, 'wood_dark', 'hair'); c.rect(44, 14, 49, 40, 'wood_dark', 'hair')
    c.rect(15, 14, 16, 36, 'wood', 'hair')
    c.rect(20, 14, 44, 20, 'wood_dark', 'hair')
    c.rect(21, 21, 43, 21, 'wood_dark', 'hair'); c.dot(22, 22, 'wood_dark', 'hair'); c.dot(42, 22, 'wood_dark', 'hair')   # fringe
    c.rect(21, 14, 28, 15, 'wood', 'hair')
    # hat: low crown, brim sweeping to the edges, a pencil in the band
    c.rect(22, 0, 42, 8, 'candle_dark', 'headwear'); c.rect(22, 0, 25, 8, 'candle', 'headwear'); c.rect(40, 0, 42, 8, 'wood', 'headwear')
    c.rect(22, 6, 42, 9, 'burgundy', 'headwear'); c.rect(22, 6, 24, 9, 'plum_light', 'headwear')
    c.ellipse(32, 13, 30, 5, 'candle_dark', 'headwear', 'wood', 'candle')
    c.line(40, 5, 54, 0, 'candle', 'prop'); c.line(40, 6, 54, 1, 'wood_light', 'prop'); c.dot(55, 0, 'black', 'prop')
    eyes(c, 32, 27, brow='wood_dark', sep=6)
    pass
    nose(c, 32, 32)
    mouth(c, 32, 39, 'burg_dark')
    c.shift(0, 4)
    c.outline('shadow')


def _side(f):
    from cast_lib import new_fig
    c = new_fig()
    # boots
    if f in (0, 2):
        c.rect(13, 41, 17, 44, 'wood_dark', 'outfit'); c.rect(13, 45, 20, 46, 'black', 'outfit')
    else:
        near, far = ('wood', 'wood_dark') if f == 1 else ('wood_dark', 'wood')
        c.poly([(12, 41), (16, 41), (11, 45), (7, 45)], far, 'outfit')
        c.poly([(16, 41), (20, 41), (24, 45), (20, 45)], near, 'outfit')
        c.rect(6, 44, 10, 46, 'black', 'outfit'); c.rect(20, 45, 25, 46, 'black', 'outfit')
    # cape in profile: close at the front, sweeping out behind
    sway = 1 if f in (1, 3) else 0
    c.poly([(13, 20), (19, 20), (21, 23), (23, 43), (7 - sway, 43), (10, 27), (11, 22)], 'fog', 'outfit')
    c.poly([(11, 22), (13, 20), (12, 30), (10 - sway, 41), (7 - sway, 41), (10, 27)], 'fog_dark', 'outfit')
    c.line(13, 27, 11 - sway, 40, 'fog_dark', 'outfit')
    c.poly([(19, 26), (20, 26), (22, 41), (19, 41)], 'wood', 'outfit')       # dress at the open front
    c.line(18, 25, 18, 40, 'fog_light', 'outfit')
    c.rect(7 - sway, 41, 22, 42, 'candle_dark', 'outfit')
    for x in range(8 - sway, 23, 3):
        c.dot(x, 41, 'candle', 'outfit')
    c.rect(13, 20, 19, 21, 'fog_light', 'outfit')
    c.dot(20, 21, 'candle', 'prop'); c.dot(20, 22, 'candle_dark', 'prop')
    # notebook held up in the near hand, pencil in the spine
    c.line(19, 25, 20, 27, 'candle', 'prop')
    c.rect(18, 27, 25, 35, 'wood_dark', 'prop'); c.rect(19, 28, 24, 34, 'parchment', 'prop')
    c.rect(18, 27, 25, 27, 'burg_dark', 'prop')
    for y in (30, 32):
        c.line(20, y, 23, y, 'parch_dark', 'prop')
    # near arm under the cape edge, reaching to the book
    c.poly([(13, 23), (17, 23), (18, 30), (20, 32), (20, 35), (15, 34), (13, 28)], 'fog_light', 'outfit')
    c.line(13, 24, 14, 33, 'fog_dark', 'outfit')
    c.rect(19, 33, 21, 35, 'skin', 'body')
    # head: profile with the bob behind
    c.ellipse(17, 15, 5, 5, 'skin', 'body', 'skin_dark', 'parchment')
    c.dot(22, 15, 'skin', 'body'); c.dot(22, 16, 'skin', 'body')              # nose
    c.rect(11, 12, 15, 19, 'wood_dark', 'hair'); c.rect(11, 12, 12, 17, 'wood', 'hair')
    c.rect(16, 12, 17, 16, 'wood_dark', 'hair'); c.rect(12, 20, 15, 20, 'wood_dark', 'hair')
    c.line(17, 13, 21, 13, 'wood_dark', 'hair')                               # fringe
    c.dot(20, 15, 'black', 'body')
    c.dot(19, 18, 'burg_dark', 'body'); c.dot(20, 18, 'burg_dark', 'body')
    # wide-brimmed hat, seen side on
    c.ellipse(16, 10, 13, 3, 'candle_dark', 'headwear', 'wood', 'candle')
    c.rect(12, 5, 20, 9, 'candle_dark', 'headwear'); c.rect(12, 5, 13, 8, 'candle', 'headwear'); c.rect(19, 5, 20, 9, 'wood', 'headwear')
    c.rect(12, 8, 20, 8, 'burgundy', 'headwear'); c.dot(12, 8, 'plum_light', 'headwear')
    c.outline('shadow')
    return c.px


def side_frames():
    return [_side(f) for f in range(4)]
