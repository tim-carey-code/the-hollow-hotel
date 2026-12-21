"""Pip: a REAL cat. A black-and-white tuxedo kitten-cat drawn LOW in the 32x48 frame (feet at y=47): front view for
down, a right-facing side profile with a four-leg walk and a swaying tail, and a rear view with the tail up.
Custom frames() (no person body to derive from); left is the mirror of right."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..'))
from draw_portraits import Canvas

KIND = 'legs'
LEG_Y = 40
BACK = 'fog_dark'
HEAD_Y = 40

FUR, SHADE, LIGHT = 'fog_dark', 'black', 'fog'
LEG = {'K': FUR, 'k': SHADE, 'f': LIGHT, 'W': 'white', 'w': 'parch_dark', 'E': 'candle', 'e': 'black', 'N': 'plum_light',
       'M': 'skin_dark'}


def put(c, x0, y0, rows, legend=LEG, layer='body'):
    for dy, r in enumerate(rows):
        for dx, ch in enumerate(r):
            if ch in legend:
                c.dot(x0 + dx, y0 + dy, legend[ch], layer)


def path(c, pts, col=FUR, w=2):
    for (a, b) in zip(pts, pts[1:]):
        c.line(a[0], a[1], b[0], b[1], col, 'body', w)


def fig():
    return Canvas(32, 48)


# ---------------------------------------------------------------- front (down)
def front(f):
    c = fig()
    bob = 1 if f in (1, 3) else 0
    # tail curls up beside the hip, tip swaying
    sway = {0: 0, 1: 1, 2: 0, 3: -1}[f]
    path(c, [(21, 46), (24, 45), (25, 42), (24 + sway, 39)])
    path(c, [(25, 42), (24 + sway, 39)], SHADE)
    c.dot(24 + sway, 38, SHADE, 'body'); c.dot(25 + sway, 38, SHADE, 'body')
    # haunches and chest, white bib
    put(c, 10, 41, [
        "..KKKWWKKK..",
        ".KKKKWWKKKK.",
        ".KfKKWWKKKk.",
        ".KfKKWWKKKk.",
        ".KKKKWWKKKk.",
        ".KKKKKKKKKk.",
    ])
    # forelegs: white socks; on walk frames one lifts
    liftL = f == 1
    liftR = f == 3
    put(c, 11, 44, ["KKKK", "KKKK"])
    put(c, 17, 44, ["KKKK", "KKKK"])
    c.rect(12, 46 - (1 if liftL else 0), 14, 47 - (1 if liftL else 0), 'white', 'body')
    c.rect(17, 46 - (1 if liftR else 0), 19, 47 - (1 if liftR else 0), 'white', 'body')
    c.rect(11, 46 - (1 if liftL else 0), 11, 46 - (1 if liftL else 0), FUR, 'body') if False else None
    if liftL:
        c.rect(11, 47, 14, 47, 'shadow', 'body')
    if liftR:
        c.rect(17, 47, 20, 47, 'shadow', 'body')
    # head
    hy = 31 + bob
    put(c, 10, hy, [
        ".KK......KK.",
        ".KfK....KKK.",
        ".KKKKKKKKKK.",
        "KKKKKKKKKKKk",
        "KfEEKKKKEEKk",
        "KfEeKKKKeEKk",
        "KKKKKNNKKKKk",
        "KKKKWNNWKKKk",
        ".KKKWWWWKKk.",
        "..KKKWWKKk..",
    ])
    c.dot(11, hy + 1, 'plum_light', 'body'); c.dot(20, hy + 1, 'plum_light', 'body')   # inner ears
    c.outline('shadow')
    return c.px


# ---------------------------------------------------------------- side (right-facing)
def side(f):
    c = fig()
    b = -1 if f in (1, 3) else 0          # trunk rises as the legs pass under it
    sway = {0: 0, 1: 1, 2: 0, 3: -1}[f]
    offs = {0: (2, -2, -2, 2), 1: (0, 0, 0, 0), 2: (-2, 2, 2, -2), 3: (0, 0, 0, 0)}[f]
    lift = {0: (0, 0, 0, 0), 1: (1, 0, 1, 0), 2: (0, 0, 0, 0), 3: (0, 1, 0, 1)}[f]   # near fore, far fore, near hind, far hind
    hipF, hipH = 20, 8
    legs = [  # (hip x, offset, lifted, colour, far?)
        (hipF - 1, offs[1], lift[1], SHADE, True),
        (hipH - 1, offs[3], lift[3], SHADE, True),
        (hipF, offs[0], lift[0], FUR, False),
        (hipH, offs[2], lift[2], FUR, False),
    ]
    # tail behind (drawn first): rises from the rump in a hook, tip swaying
    path(c, [(7, 37 + b), (4, 36 + b), (3, 33), (3 + sway, 30), (5 + sway * 2, 28)])
    path(c, [(3 + sway, 30), (5 + sway * 2, 28)], SHADE)
    # far legs
    for (hx, off, lf, col, far) in legs:
        if far:
            leg(c, hx, off, lf, col, 41 + b)
    # trunk
    c.ellipse(13.5, 38 + b, 8, 4.6, FUR, 'body', SHADE, LIGHT)
    c.rect(18, 39 + b, 21, 41 + b, 'white', 'body'); c.rect(17, 41 + b, 20, 42 + b, 'white', 'body')
    for (hx, off, lf, col, far) in legs:
        if not far:
            leg(c, hx, off, lf, col, 41 + b)
    # head (looking right): round skull, ears, white muzzle, amber eye
    hy = 29 + b
    c.ellipse(23, 34 + b, 5, 4.4, FUR, 'body', SHADE, LIGHT)
    put(c, 19, hy - 1, [
        "..K...K.",
        ".KfK.KKK",
        ".KKKKKKK",
    ])
    c.dot(21, hy, 'plum_light', 'body')
    c.rect(26, 36 + b, 28, 37 + b, 'white', 'body'); c.dot(27, 38 + b, 'white', 'body'); c.dot(28, 35 + b, 'plum_light', 'body')
    c.rect(25, 33 + b, 26, 34 + b, 'candle', 'body'); c.dot(26, 34 + b, 'black', 'body')
    c.outline('shadow')
    return c.px


def leg(c, hx, off, lifted, col, y0):
    """A 2px wide leg from the belly line y0 to the ground; foot reaches `off` px forward/back."""
    fy = 47 - lifted
    fx = hx + off + (1 if lifted else 0)
    n = fy - y0
    for i in range(n + 1):
        x = round(hx + (fx - hx) * i / max(n, 1))
        c.rect(x, y0 + i, x + 1, y0 + i, col, 'body')
    # white paw
    c.rect(fx, fy, fx + 2, fy, 'white', 'body')
    c.dot(fx + 1, fy - 1, 'white', 'body') if col == FUR else None


# ---------------------------------------------------------------- rear (up)
def rear(f):
    c = fig()
    bob = 1 if f in (1, 3) else 0
    sway = {0: 0, 1: 1, 2: 0, 3: -1}[f]
    # tail up in an S, tip hooking over; swaying
    path(c, [(17, 44), (21, 43), (22, 40), (22, 36), (21 + sway, 32), (22 + sway * 2, 29)])
    path(c, [(21 + sway, 32), (22 + sway * 2, 29)], SHADE)
    # haunches: broad rump, tapering up to the shoulders
    put(c, 10, 38, [
        "...KKKKKK...",
        "..KKKKKKKK..",
        ".KfKKKKKKKk.",
        ".KfKKKKKKKk.",
        "KKfKKKKKKKkk",
        "KKKKKKKKKKkk",
        "KKKKKKKKKKkk",
        ".KKKKKKKKKk.",
    ])
    # hind feet: alternate lift
    liftL = f == 1
    liftR = f == 3
    c.rect(11, 46 - (1 if liftL else 0), 14, 47 - (1 if liftL else 0), 'white', 'body')
    c.rect(17, 46 - (1 if liftR else 0), 20, 47 - (1 if liftR else 0), 'white', 'body')
    if liftL:
        c.rect(11, 47, 14, 47, SHADE, 'body') if False else None
    # head from behind: ears, round skull, a pale nape patch is not drawn (back of the head is black)
    hy = 31 + bob
    put(c, 10, hy, [
        ".KK......KK.",
        ".KkK....KkK.",
        ".KKKKKKKKKK.",
        "KKKKKKKKKKKk",
        "KfKKKKKKKKKk",
        "KfKKKKKKKKKk",
        "KKKKKKKKKKKk",
        ".KKKKKKKKKk.",
    ])
    c.dot(11, hy + 1, 'plum_light', 'body') if False else None
    c.outline('shadow')
    return c.px


def frames():
    d = [front(f) for f in range(4)]
    r = [side(f) for f in range(4)]
    l = [{(31 - x, y): v for (x, y), v in g.items()} for g in r]
    u = [rear(f) for f in range(4)]
    return d + l + r + u
