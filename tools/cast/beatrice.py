"""Beatrice, the concierge: tiny and very old, immaculate plum jacket with brass piping, white bun, half-moon glasses, reservation book."""
KIND = 'skirt'
HEM_Y = 40
BACK = 'white'
HEAD_Y = 21


def down(c):
    # shoes and a straight, narrow skirt
    c.rect(10, 46, 14, 47, 'black', 'outfit'); c.rect(18, 46, 22, 47, 'black', 'outfit')
    c.poly([(11, 35), (21, 35), (23, 46), (9, 46)], 'fog', 'outfit')
    c.rect(9, 40, 11, 45, 'fog_light', 'outfit'); c.rect(20, 38, 23, 45, 'fog_dark', 'outfit'); c.line(16, 38, 16, 44, 'fog_dark', 'outfit')
    c.rect(9, 44, 23, 45, 'fog_dark', 'outfit')
    from draw_portraits import Canvas
    u = Canvas(32, 48)
    # the jacket: fitted, short, narrow shoulders, brass piping and buttons
    u.poly([(11, 22), (21, 22), (24, 25), (24, 37), (8, 37), (8, 25)], 'plum', 'outfit')
    u.rect(8, 25, 10, 36, 'plum_light', 'outfit')
    u.rect(22, 25, 24, 36, 'plum_dark', 'outfit')
    u.rect(8, 36, 24, 37, 'plum_dark', 'outfit'); u.rect(8, 37, 24, 37, 'candle_dark', 'outfit')   # brass hem piping
    u.poly([(13, 22), (19, 22), (16, 27)], 'white', 'outfit')                                  # shirt front
    u.line(12, 22, 16, 28, 'candle', 'outfit'); u.line(20, 22, 16, 28, 'candle_dark', 'outfit') # piped lapels
    u.dot(16, 23, 'burgundy', 'outfit')                                                        # tiny bow
    u.dot(21, 30, 'white', 'prop'); u.dot(22, 30, 'candle_dark', 'prop')                       # name badge
    # reservation book clutched to the chest
    u.rect(11, 29, 19, 35, 'wood', 'prop'); u.rect(11, 29, 12, 35, 'wood_dark', 'prop')
    u.rect(19, 30, 20, 35, 'white', 'prop'); u.rect(12, 36, 20, 36, 'white', 'prop'); u.dot(20, 36, 'parch_dark', 'prop')
    u.rect(14, 31, 17, 32, 'candle', 'prop'); u.dot(15, 33, 'candle_dark', 'prop')
    u.rect(11, 29, 19, 29, 'wood_light', 'prop')
    # arms: sleeves with brass cuffs, small hands
    u.rect(6, 24, 9, 33, 'plum_light', 'outfit'); u.rect(6, 33, 9, 33, 'candle', 'outfit'); u.rect(7, 34, 10, 35, 'skin', 'body')
    u.rect(23, 24, 26, 33, 'plum_dark', 'outfit'); u.rect(23, 33, 26, 33, 'candle_dark', 'outfit'); u.rect(21, 34, 24, 35, 'skin_dark', 'body')
    # head: old, kind face, white hair in a neat bun, half-moon glasses
    u.ellipse(16, 9, 3, 2, 'white', 'hair', 'parch_dark', None)                               # the bun
    u.ellipse(16, 16, 5, 5, 'skin', 'body', 'skin_dark', 'parchment')
    u.rect(11, 12, 21, 13, 'white', 'hair'); u.rect(12, 11, 20, 11, 'white', 'hair'); u.rect(11, 14, 11, 15, 'white', 'hair'); u.rect(21, 14, 21, 15, 'parch_dark', 'hair')
    u.rect(18, 11, 20, 12, 'parchment', 'hair')
    u.dot(13, 15, 'black', 'body'); u.dot(19, 15, 'black', 'body')
    u.line(12, 16, 14, 16, 'candle_dark', 'prop'); u.line(18, 16, 20, 16, 'candle_dark', 'prop'); u.dot(16, 16, 'candle_dark', 'prop')
    u.dot(13, 17, 'white', 'prop'); u.dot(19, 17, 'white', 'prop')
    u.dot(16, 17, 'skin_dark', 'body')
    u.line(15, 19, 17, 19, 'burg_dark', 'body')
    u.dot(12, 14, 'skin_dark', 'body'); u.dot(20, 14, 'skin_dark', 'body')
    u.rect(14, 22, 18, 22, 'white', 'outfit')                                                  # collar
    u.shift(0, 2)                                                                              # tiny: the upper body sits low
    c.px.update(u.px)
    c.outline('shadow')


def side(c):
    """Right-facing profile: bun at the back, half-moon glasses on the nose, book clutched in front."""
    c.rect(12, 46, 16, 47, 'black', 'outfit'); c.rect(17, 46, 21, 47, 'black', 'outfit')
    c.poly([(13, 35), (19, 35), (20, 46), (11, 46)], 'fog', 'outfit')
    c.rect(11, 40, 12, 45, 'fog_dark', 'outfit'); c.line(18, 39, 19, 43, 'fog_light', 'outfit')
    c.rect(11, 44, 20, 45, 'fog_dark', 'outfit')
    from draw_portraits import Canvas
    u = Canvas(32, 48)
    # jacket: fitted, a little bent at the upper back
    u.poly([(13, 22), (18, 22), (20, 26), (21, 37), (10, 37), (10, 27), (11, 24)], 'plum', 'outfit')
    u.line(10, 27, 10, 36, 'plum_dark', 'outfit', 2)
    u.rect(10, 36, 21, 36, 'plum_dark', 'outfit'); u.rect(10, 37, 21, 37, 'candle_dark', 'outfit')
    u.line(18, 22, 20, 27, 'candle', 'outfit'); u.dot(19, 23, 'white', 'outfit'); u.dot(19, 24, 'burgundy', 'outfit')
    # reservation book held to the chest
    u.rect(19, 26, 23, 35, 'wood', 'prop'); u.rect(19, 26, 19, 35, 'wood_dark', 'prop')
    u.rect(22, 27, 22, 34, 'white', 'prop'); u.rect(20, 26, 23, 26, 'wood_light', 'prop'); u.dot(23, 30, 'candle', 'prop')
    # near arm wrapped round it
    u.poly([(13, 24), (17, 24), (17, 30), (14, 33), (12, 31)], 'plum_light', 'outfit')
    u.line(14, 31, 20, 32, 'plum_light', 'outfit', 3)
    u.rect(20, 31, 20, 33, 'candle', 'outfit'); u.rect(21, 31, 23, 33, 'skin', 'body')
    # head: old, kind face in profile, neat bun, half-moon glasses
    u.ellipse(12, 10, 3, 3, 'white', 'hair', 'parch_dark', None)
    u.ellipse(16, 16, 5, 5, 'skin', 'body', 'skin_dark', 'parchment')
    u.dot(21, 17, 'skin', 'body')
    u.rect(12, 11, 19, 12, 'white', 'hair'); u.rect(11, 12, 20, 13, 'white', 'hair'); u.rect(11, 14, 14, 17, 'white', 'hair')
    u.rect(12, 18, 13, 19, 'white', 'hair'); u.line(11, 13, 11, 17, 'parch_dark', 'hair'); u.line(13, 15, 16, 12, 'parchment', 'hair')
    u.dot(19, 15, 'black', 'body')
    u.line(18, 16, 20, 16, 'candle_dark', 'prop'); u.dot(19, 17, 'white', 'prop'); u.line(15, 15, 17, 16, 'candle_dark', 'prop')
    u.line(19, 19, 20, 19, 'burg_dark', 'body'); u.dot(18, 18, 'skin_dark', 'body')
    u.rect(14, 22, 19, 22, 'white', 'outfit')
    u.shift(0, 2)
    c.px.update(u.px)
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    # plum jacket, narrow shoulders, white shirt, brass piping
    c.ellipse(32, 66, 25, 20, 'plum', 'outfit', 'plum_dark', 'plum_light')
    c.poly([(22, 46), (42, 46), (46, 64), (18, 64)], 'plum', 'outfit')
    c.poly([(26, 46), (38, 46), (32, 60)], 'white', 'outfit')
    c.line(25, 46, 32, 60, 'candle', 'outfit'); c.line(39, 46, 32, 60, 'candle_dark', 'outfit')
    c.rect(18, 50, 24, 64, 'plum_light', 'outfit'); c.rect(40, 50, 46, 64, 'plum_dark', 'outfit')
    c.dot(32, 62, 'candle', 'prop')
    c.poly([(30, 47), (34, 47), (32, 51)], 'burgundy', 'prop')                                 # little bow
    face(c, 32, 26, skin='skin', shade='skin_dark', light='parchment')
    c.rect(26, 44, 38, 46, 'white', 'outfit')
    # white hair, swept back, with a neat bun
    c.hair_cap(32, 15, 17, 14, 'parchment', 'white', lambda x: 19 + abs(x - 32) * 0.2)
    c.rect(15, 16, 17, 30, 'parch_dark', 'hair'); c.rect(47, 16, 49, 30, 'parch_dark', 'hair')
    c.rect(15, 16, 16, 28, 'parchment', 'hair')
    c.ellipse(32, 6, 8, 6, 'white', 'hair', 'parch_dark', None)
    c.line(24, 11, 40, 11, 'parch_dark', 'hair')
    c.line(26, 5, 32, 8, 'parchment', 'hair'); c.line(32, 3, 38, 6, 'parch_dark', 'hair')
    eyes(c, 32, 26, brow='parch_dark')
    nose(c, 32, 31)
    # half-moon glasses
    for sx in (-7, 7):
        x = 32 + sx
        c.line(x - 4, 29, x + 4, 29, 'candle_dark', 'prop')
        c.line(x - 4, 29, x - 3, 31, 'candle_dark', 'prop'); c.line(x + 4, 29, x + 3, 31, 'candle_dark', 'prop')
        c.line(x - 3, 32, x + 3, 32, 'candle_dark', 'prop'); c.dot(x - 3, 31, 'candle_dark', 'prop'); c.dot(x + 3, 31, 'candle_dark', 'prop')
    c.line(30, 29, 34, 29, 'candle_dark', 'prop')
    c.line(15, 26, 18, 26, 'candle_dark', 'prop'); c.line(46, 26, 49, 26, 'candle_dark', 'prop')
    # age lines
    c.line(19, 28, 21, 29, 'skin_dark', 'body'); c.line(45, 28, 43, 29, 'skin_dark', 'body')
    c.line(28, 21, 36, 21, 'skin_dark', 'body')
    mouth(c, 32, 39, 'burg_dark')
    c.shift(0, 4)
    c.outline('shadow')


def frames():
    """Same 16 frames cast_lib derives, but the walk bob must not open a see-through row at the hem."""
    import sys
    import cast_lib as L
    mod = sys.modules[__name__]
    c = L.new_fig()
    down(c)
    d = c.px
    back = L._default_back(d, mod)

    def walks(base):
        out = []
        for f in range(4):
            px = L._walk(base, mod, f)
            if f in (1, 3):
                for (x, y) in list(px):
                    if y == HEM_Y and (x, y - 1) not in px:
                        px[(x, y - 1)] = px[(x, y)]
            out.append(px)
        return out
    s = L.new_fig()
    side(s)
    r = walks(s.px)
    return walks(d) + [L._mirror(g) for g in r] + r + walks(back)
