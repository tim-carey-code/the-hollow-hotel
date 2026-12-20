"""Tiny stdlib-only pixel canvas + PNG writer, and the Hollow Hotel palette."""
import struct, zlib, random

PAL = {  # plan section 6 base palette
    'shadow': '#171820', 'fog': '#394452', 'plum': '#624052', 'burgundy': '#793943',
    'wood': '#70513D', 'candle': '#F4C77D', 'parchment': '#E6D6B6', 'spectral': '#83C0BA',
    # derived shades (fixed ramps of the base colours, documented in assets/ASSETS.md)
    'black': '#0E0F14', 'wood_dark': '#4E3828', 'wood_light': '#8A6850', 'plum_dark': '#46303C',
    'plum_light': '#7A5668', 'burg_dark': '#5A2A32', 'fog_dark': '#2A323E', 'fog_light': '#50607A',
    'candle_dark': '#C89A55', 'parch_dark': '#BFAE90', 'spec_dark': '#5A8A86', 'skin': '#D9A98A',
    'skin_dark': '#B88868', 'white': '#F7F0E0',
}

def rgb(name):
    h = PAL[name].lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

class Img:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.d = bytearray(w * h * 4)

    def px(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h and c is not None:
            col = rgb(c) if isinstance(c, str) else c
            i = (y * self.w + x) * 4
            self.d[i:i + 4] = bytes(col)

    def rect(self, x, y, w, h, c):
        for yy in range(int(y), int(y + h)):
            for xx in range(int(x), int(x + w)):
                self.px(xx, yy, c)

    def frame(self, x, y, w, h, c):
        self.rect(x, y, w, 1, c); self.rect(x, y + h - 1, w, 1, c)
        self.rect(x, y, 1, h, c); self.rect(x + w - 1, y, 1, h, c)

    def blit(self, o, x, y):
        for yy in range(o.h):
            for xx in range(o.w):
                i = (yy * o.w + xx) * 4
                if o.d[i + 3]:
                    self.px(x + xx, y + yy, tuple(o.d[i:i + 4]))

    def flip_h(self):
        n = Img(self.w, self.h)
        for y in range(self.h):
            for x in range(self.w):
                i = (y * self.w + x) * 4
                j = (y * self.w + (self.w - 1 - x)) * 4
                n.d[j:j + 4] = self.d[i:i + 4]
        return n

    def save(self, path):
        raw = b''.join(b'\x00' + bytes(self.d[y * self.w * 4:(y + 1) * self.w * 4]) for y in range(self.h))
        def chunk(t, data):
            c = struct.pack('>I', len(data)) + t + data
            return c + struct.pack('>I', zlib.crc32(t + data) & 0xffffffff)
        png = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', self.w, self.h, 8, 6, 0, 0, 0)) \
            + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b'')
        open(path, 'wb').write(png)

def rng(seed):
    return random.Random(seed)
