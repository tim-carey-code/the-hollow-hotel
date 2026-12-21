"""The Hollow: not a person. A tall column of dark, rippling water-light: a thin wavering spire at the top that
spreads into a pool-wide base, bands of cold light rising through it, a few glints. No face, no limbs.
Custom frames(): 4 ripple frames, shared by down/left/right/up. Float kind: the shader remaps brightness."""
import math

import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..'))
from draw_portraits import Canvas

KIND = 'float'
WISP_Y = 40
BACK = 'shadow'
HEAD_Y = 0

TOP, BOT = 5, 47


def water(x, y, ph, s=1.0):
    """Rippling bands of water-light: gentle horizontal arcs drifting upward; value 0..7 along the band (0 = crest)."""
    wave = 1.25 * math.sin(0.23 * x * s - ph) + 0.7 * math.sin(0.11 * x * s + 2.0)
    return int(math.floor(y * 1.0 + wave + 2 * (ph / (math.pi / 2)))) % 8


def shade(k, x, y, lit, dark, t):
    if k == 0:
        col = 'spectral'
        if t < 0.22 or math.sin(0.95 * x + 2.7 * y) > 0.75:        # crests fade toward the tip and break up
            col = 'spec_dark'
    elif k == 1:
        col = 'spec_dark'
    elif k in (2, 3):
        col = 'fog_dark'
    else:
        col = 'shadow'
    if lit:                        # lit from the top left: left rim a step brighter
        col = {'shadow': 'fog_dark', 'fog_dark': 'spec_dark', 'spec_dark': 'spectral'}.get(col, col)
    if dark:                       # shaded right rim a step darker
        col = {'spectral': 'spec_dark', 'spec_dark': 'fog_dark', 'fog_dark': 'shadow'}.get(col, col)
    return col


def profile(y, ph):
    """Half-width and centre column of the pillar at row y: a wavering spire, a wobbly shaft, a spreading pool at the foot."""
    t = (y - TOP) / (BOT - TOP)
    wob = (0.8 * math.sin(0.55 * y + ph) + 0.4 * math.sin(0.9 * y - 2 * ph)) * min(1.0, t * 2.5)
    cx = 16 + 1.6 * math.sin(0.3 * y + ph) * (1 - t) ** 1.2
    hw = 0.5 + 6.3 * (t ** 0.55) + wob
    foot = y - (BOT - 9)
    if foot > 0:                                      # the pool at the base
        hw += (foot ** 1.5) * 0.27 + 0.6 * math.sin(1.3 * y + ph)
    return max(0.0, hw), cx


def column(f):
    c = Canvas(32, 48)
    ph = f * math.pi / 2
    for y in range(TOP, BOT + 1):
        t = (y - TOP) / (BOT - TOP)
        hw, cx = profile(y, ph)
        x0 = int(round(cx - hw))
        x1 = int(round(cx + hw))
        for x in range(x0, x1 + 1):
            k = water(x, y, ph)
            c.dot(x, y, shade(k, x, y, x - x0 <= 1, x1 - x <= 1, t), 'body')
    c.outline('spec_dark')
    return c.px


def frames():
    cols = [column(f) for f in range(4)]
    return cols + cols + cols + cols


def portrait(c):
    """Abstract: a rising mass of dark water-light that fills the lower frame, two faint pale glints."""
    top, bot = 5, 63
    for y in range(top, bot + 1):
        t = (y - top) / (bot - top)
        u = (y - top) / 20
        crown = math.sqrt(max(0.0, 1 - (1 - min(u, 1.0)) ** 2))
        hw = 3 + 15 * crown + 11 * max(0.0, t - 0.45) ** 1.3 * 2.2 + 1.6 * math.sin(0.5 * y) * min(1, t * 3)
        cx = 32 + 2.2 * math.sin(0.2 * y) * (1 - t) ** 1.2
        x0 = int(round(cx - hw))
        x1 = int(round(cx + hw))
        for x in range(x0, x1 + 1):
            k = water(x, y // 1, 0, 0.55)
            c.dot(x, y, shade(k, x, y, x - x0 <= 2, x1 - x <= 2, t), 'body')
    # a pair of pale glints, low and wide apart, one a little brighter (not a face: no outline, no mouth)
    for (x, y, col) in ((24, 33, 'spec_dark'), (40, 32, 'spectral')):
        c.rect(x - 3, y - 2, x + 3, y + 3, 'shadow', 'body')
        c.rect(x - 1, y - 1, x + 1, y + 1, 'fog_dark', 'body')
        c.rect(x, y, x + 1, y + 1, col, 'body')
    c.dot(40, 32, 'white', 'body'); c.dot(24, 33, 'spectral', 'body')
    for (x, y) in ((21, 46), (44, 41), (31, 52), (47, 56), (17, 57), (35, 18), (28, 42)):
        if c.px.get((x, y)):
            c.dot(x, y, 'white', 'body')
    c.outline('spec_dark')
