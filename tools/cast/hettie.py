"""Hettie, the housekeeper: stout and round, frilled mob cap, ochre dress under a big white apron, feather duster raised."""
KIND = 'skirt'
HEM_Y = 40
BACK = 'wood_light'
HEAD_Y = 22


def down(c):
    # shoes peeking under the hem
    c.rect(8, 46, 13, 47, 'black', 'outfit'); c.rect(19, 46, 24, 47, 'black', 'outfit')
    # dress: round torso, no waist, belling out into a wide skirt
    c.poly([(10, 22), (22, 22), (27, 26), (28, 32), (30, 45), (2, 45), (4, 32), (5, 26)], 'candle_dark', 'outfit')
    c.rect(5, 26, 6, 36, 'candle', 'outfit'); c.rect(3, 36, 6, 44, 'candle', 'outfit')   # lit left
    c.rect(26, 26, 28, 36, 'wood', 'outfit'); c.rect(27, 36, 30, 44, 'wood', 'outfit')   # shaded right
    c.line(8, 37, 7, 43, 'candle', 'outfit'); c.line(24, 36, 25, 43, 'wood', 'outfit')   # skirt folds
    c.rect(2, 44, 29, 45, 'wood', 'outfit'); c.rect(2, 44, 8, 44, 'candle_dark', 'outfit')  # hem band
    # apron: bib, waist tie, long skirt with a scalloped hem and a pocket
    c.poly([(11, 23), (21, 23), (22, 31), (10, 31)], 'white', 'outfit')
    c.rect(9, 31, 23, 43, 'white', 'outfit')
    c.rect(20, 31, 23, 43, 'parch_dark', 'outfit'); c.rect(9, 31, 10, 40, 'parchment', 'outfit')
    c.rect(9, 31, 23, 31, 'parch_dark', 'outfit')                # waist tie
    c.line(7, 31, 9, 31, 'parch_dark', 'outfit'); c.line(23, 31, 25, 31, 'parch_dark', 'outfit')
    for x in range(9, 24, 2):
        c.dot(x, 44, 'parchment', 'outfit')                      # scalloped hem
    c.rect(12, 35, 17, 38, 'parchment', 'outfit'); c.rect(12, 35, 17, 35, 'parch_dark', 'outfit')  # pocket
    c.line(11, 23, 12, 30, 'parch_dark', 'outfit'); c.line(21, 23, 20, 30, 'parch_dark', 'outfit')
    # fichu at the neck
    c.rect(11, 22, 21, 23, 'parchment', 'outfit'); c.dot(16, 22, 'parch_dark', 'outfit')
    # arms: left hangs (rolled sleeve, bare forearm), right holds the duster up
    c.rect(3, 24, 6, 29, 'candle_dark', 'outfit'); c.rect(3, 24, 4, 29, 'candle', 'outfit'); c.rect(3, 29, 6, 29, 'white', 'outfit')
    c.rect(3, 30, 6, 35, 'skin', 'body'); c.rect(6, 31, 6, 35, 'skin_dark', 'body')
    c.rect(25, 22, 28, 28, 'candle_dark', 'outfit'); c.rect(28, 22, 28, 28, 'wood', 'outfit'); c.rect(25, 28, 28, 28, 'white', 'outfit')
    c.rect(26, 20, 28, 27, 'skin', 'body'); c.rect(28, 20, 28, 26, 'skin_dark', 'body')
    c.rect(27, 17, 30, 20, 'skin', 'body'); c.rect(30, 18, 30, 20, 'skin_dark', 'body')
    # feather duster
    c.line(29, 15, 29, 16, 'wood_light', 'prop'); c.rect(28, 13, 30, 14, 'candle_dark', 'prop'); c.dot(28, 13, 'candle', 'prop')
    rows = ["..WW..",
            ".WPWP.",
            "WPFWPF",
            "WPFWPF",
            "PFWPFW",
            "PF.PF.",
            ".F..F."]
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            col = {'W': 'white', 'P': 'parchment', 'F': 'fog_light'}.get(ch)
            if col:
                c.dot(26 + i, 5 + j, col, 'prop')
    c.dot(28, 12, 'parch_dark', 'prop'); c.dot(29, 12, 'parch_dark', 'prop')
    # head: round, rosy, wisps of brown hair; the mob cap puffs out around it
    c.ellipse(16, 10, 9, 5, 'white', 'headwear', 'parch_dark', None)
    c.rect(7, 11, 9, 17, 'parchment', 'headwear'); c.rect(23, 11, 25, 17, 'parch_dark', 'headwear')
    c.dot(8, 18, 'parch_dark', 'headwear'); c.dot(24, 18, 'parch_dark', 'headwear')
    c.ellipse(16, 17, 7, 6, 'skin', 'body', 'skin_dark', 'parchment')
    c.rect(11, 12, 21, 12, 'wood_light', 'hair')                         # a fringe under the frill
    c.rect(9, 13, 10, 17, 'wood_light', 'hair'); c.rect(22, 13, 23, 17, 'wood', 'hair')
    c.rect(9, 10, 23, 11, 'white', 'headwear'); c.rect(9, 11, 23, 11, 'parch_dark', 'headwear')   # frilled band
    for x in range(9, 24, 2):
        c.dot(x, 12, 'white', 'headwear')
    c.rect(11, 6, 14, 7, 'white', 'headwear'); c.line(10, 8, 13, 7, 'parchment', 'headwear')
    c.dot(13, 16, 'black', 'body'); c.dot(19, 16, 'black', 'body')
    c.dot(11, 18, 'burgundy', 'body'); c.dot(21, 18, 'burgundy', 'body')   # rosy cheeks
    c.line(14, 20, 18, 20, 'burg_dark', 'body'); c.dot(13, 19, 'skin_dark', 'body'); c.dot(19, 19, 'skin_dark', 'body')
    c.dot(16, 18, 'skin_dark', 'body')
    c.outline('shadow')


def side(c):
    """Right-facing profile: frilled mob cap, round apron front, duster raised ahead."""
    c.rect(10, 46, 15, 47, 'black', 'outfit'); c.rect(18, 46, 23, 47, 'black', 'outfit')
    # round body belling into a wide skirt, seat behind
    c.poly([(11, 22), (19, 22), (23, 26), (24, 33), (26, 45), (5, 45), (7, 33), (8, 26)], 'candle_dark', 'outfit')
    c.poly([(8, 26), (10, 25), (9, 34), (9, 44), (5, 44), (7, 33)], 'wood', 'outfit')
    c.line(12, 37, 11, 43, 'wood', 'outfit'); c.line(15, 36, 15, 43, 'candle', 'outfit')
    c.rect(5, 44, 26, 45, 'wood', 'outfit')
    # apron down the front, bow behind
    c.poly([(18, 23), (21, 24), (24, 31), (18, 31)], 'white', 'outfit')
    c.poly([(17, 31), (24, 31), (26, 43), (17, 43)], 'white', 'outfit')
    c.line(17, 32, 17, 42, 'parch_dark', 'outfit'); c.rect(7, 31, 24, 31, 'parch_dark', 'outfit')
    for x in range(17, 27, 2):
        c.dot(x, 44, 'parchment', 'outfit')
    c.rect(19, 35, 23, 38, 'parchment', 'outfit'); c.rect(19, 35, 23, 35, 'parch_dark', 'outfit')
    c.rect(7, 30, 8, 32, 'white', 'outfit'); c.line(7, 33, 6, 35, 'parchment', 'outfit')          # apron bow
    c.rect(12, 22, 20, 23, 'parchment', 'outfit')
    # near arm raised forward with the duster
    c.poly([(12, 24), (16, 24), (20, 28), (18, 31), (13, 29)], 'candle', 'outfit')
    c.line(18, 30, 20, 28, 'white', 'outfit', 2)
    c.line(20, 28, 26, 22, 'skin', 'body', 3); c.line(22, 29, 27, 24, 'skin_dark', 'body')
    c.rect(26, 17, 29, 21, 'skin', 'body'); c.rect(29, 18, 29, 20, 'skin_dark', 'body')
    c.line(28, 15, 28, 16, 'wood_light', 'prop'); c.rect(27, 13, 29, 14, 'candle_dark', 'prop'); c.dot(27, 13, 'candle', 'prop')
    rows = ["..WW..",
            ".WPWP.",
            "WPFWPF",
            "WPFWPF",
            "PFWPFW",
            "PF.PF.",
            ".F..F."]
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            col = {'W': 'white', 'P': 'parchment', 'F': 'fog_light'}.get(ch)
            if col:
                c.dot(25 + i, 5 + j, col, 'prop')
    c.dot(27, 12, 'parch_dark', 'prop'); c.dot(28, 12, 'parch_dark', 'prop')
    # head in profile: rosy cheek, button nose
    c.ellipse(16, 17, 6, 6, 'skin', 'body', 'skin_dark', 'parchment')
    c.dot(22, 18, 'skin', 'body')
    # mob cap, puffed out behind
    c.ellipse(14, 10, 8, 5, 'white', 'headwear', 'parch_dark', None)
    c.rect(7, 11, 11, 17, 'parchment', 'headwear'); c.line(7, 12, 7, 17, 'parch_dark', 'headwear')
    c.dot(8, 18, 'parch_dark', 'headwear'); c.dot(10, 18, 'parch_dark', 'headwear')
    c.rect(14, 12, 21, 12, 'wood_light', 'hair'); c.rect(12, 13, 14, 18, 'wood_light', 'hair'); c.rect(12, 16, 12, 19, 'wood', 'hair')
    c.rect(9, 10, 22, 11, 'white', 'headwear'); c.rect(9, 11, 22, 11, 'parch_dark', 'headwear')
    for x in range(10, 24, 2):
        c.dot(x, 12, 'white', 'headwear')
    c.rect(10, 6, 14, 7, 'white', 'headwear'); c.line(9, 8, 12, 7, 'parchment', 'headwear')
    c.dot(20, 15, 'black', 'body')
    c.dot(19, 18, 'burgundy', 'body')
    c.line(20, 20, 21, 20, 'burg_dark', 'body'); c.dot(19, 19, 'skin_dark', 'body')
    c.outline('shadow')


def portrait(c):
    from draw_portraits import face, eyes, nose, mouth
    # dress, apron bib with straps over the shoulders
    c.ellipse(32, 68, 30, 22, 'candle_dark', 'outfit', 'wood', 'candle')
    c.poly([(22, 64), (24, 50), (40, 50), (42, 64)], 'white', 'outfit')
    c.rect(22, 52, 25, 64, 'parchment', 'outfit'); c.rect(39, 52, 42, 64, 'parch_dark', 'outfit')
    c.line(23, 48, 25, 52, 'white', 'outfit', 2); c.line(41, 48, 39, 52, 'parch_dark', 'outfit', 2)
    c.rect(24, 46, 40, 49, 'parchment', 'outfit'); c.rect(24, 49, 40, 49, 'parch_dark', 'outfit')   # fichu
    c.rect(28, 56, 36, 62, 'parchment', 'outfit'); c.rect(28, 56, 36, 56, 'parch_dark', 'outfit')
    face(c, 32, 26)
    c.rect(24, 46, 40, 49, 'parchment', 'outfit'); c.rect(24, 49, 40, 49, 'parch_dark', 'outfit')
    # hair at the sides, big frilled mob cap with a ribbon and lappets hanging beside the face
    c.rect(15, 16, 19, 36, 'wood_light', 'hair'); c.rect(45, 16, 49, 36, 'wood', 'hair')
    c.rect(15, 16, 16, 32, 'wood_light', 'hair')
    c.ellipse(32, 11, 21, 12, 'white', 'headwear', 'parch_dark', 'white')
    c.ellipse(32, 8, 12, 6, 'white', 'headwear', None, 'white')
    c.rect(14, 16, 50, 18, 'burgundy', 'headwear'); c.rect(14, 16, 50, 16, 'plum_light', 'headwear')
    c.rect(11, 17, 17, 27, 'white', 'headwear'); c.rect(47, 17, 53, 27, 'parch_dark', 'headwear')
    c.rect(11, 17, 12, 26, 'parchment', 'headwear')
    c.line(13, 20, 51, 20, 'parch_dark', 'headwear')
    for x in range(13, 52, 3):
        c.rect(x, 21, x + 1, 22, 'white', 'headwear'); c.dot(x + 1, 22, 'parchment', 'headwear')
    for x in range(11, 18, 2):
        c.dot(x, 28, 'white', 'headwear')
    for x in range(47, 54, 2):
        c.dot(x, 28, 'parch_dark', 'headwear')
    c.line(18, 12, 26, 7, 'parchment', 'headwear'); c.line(38, 7, 46, 12, 'parch_dark', 'headwear')
    eyes(c, 32, 28, brow='wood')
    nose(c, 32, 33)
    mouth(c, 32, 39, 'burg_dark')
    c.rect(20, 33, 24, 35, 'burgundy', 'body'); c.rect(40, 33, 44, 35, 'burgundy', 'body')   # rosy cheeks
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
    for k, v in d.items():
        if v[1] == 'prop' and k[0] >= 25:
            back[k] = v                                   # the duster stays feathery from behind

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
