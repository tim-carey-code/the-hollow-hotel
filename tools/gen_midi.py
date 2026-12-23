"""Writes the Hollow Hotel score as MIDI, for playing with sampled instruments in Reaper.
Run: python3 tools/gen_midi.py [--preview]   (stdlib only; --preview also needs ffmpeg)

The theme comes from MELODY in gen_audio.py, so there is one copy of the notes.
Timing is on the grid; velocities are shaped by phrase. Loops never resolve: only
waltz_complete has a full cadence. Lengths follow docs/AUDIO_PLAN.md section 7."""
import os, struct, sys

sys.path.insert(0, os.path.dirname(__file__))
from gen_audio import BASS, MELODY, hz

ROOT = os.path.join(os.path.dirname(__file__), '..')
OUT = os.path.join(ROOT, 'art_src', 'audio', 'midi')
PREVIEW = os.path.join(ROOT, 'build', 'audio_lab', 'midi_preview')
PPQ = 480
PIANO, CELLO, BOX = 0, 42, 10          # General MIDI programs

# chord -> root, fifth, third (left hand, low to high)
CH = {'Am': (45, 52, 60), 'G': (43, 50, 59), 'F': (41, 48, 57), 'Em': (40, 47, 55), 'E': (40, 47, 56),
      'C': (48, 55, 64), 'Dm': (38, 50, 53), 'A': (45, 52, 61)}


def bars_of(notes, beats):
    """Split (pitch, beats) notes into bars; the theme never ties over a bar line."""
    out, cur, t = [], [], 0.0
    for p, d in notes:
        cur.append((p, d)); t += d
        if abs(t - beats) < 1e-9: out.append(cur); cur, t = [], 0.0
        assert t < beats, 'note crosses a bar line'
    assert not cur
    return out


THEME = bars_of(MELODY, 4)


class Track:
    def __init__(self, name, program, channel, pedal=False):
        self.name, self.program, self.channel, self.pedal = name, program, channel, pedal
        self.notes, self.cc = [], []           # (start, length, pitch, velocity), (beat, value)

    def note(self, start, length, pitch, vel): self.notes.append((start, length, pitch, max(1, min(127, int(vel)))))

    def line(self, start, notes, vel, shift=0, legato=0.96):
        """A melody; long and high notes lean a little, the last note relaxes."""
        t = start
        for i, (p, d) in enumerate(notes):
            if p is not None:
                v = vel + (4 if d >= 1.5 else 0) + (p - 69) * 0.5 - (6 if i == len(notes) - 1 else 0)
                self.note(t, d * legato, p + shift, v)
            t += d
        return t

    def press(self, start, end):               # pedal down just after the beat, up at the next change
        if self.pedal: self.cc += [(start + 0.05, 127), (end - 0.02, 0)]


class Cue:
    def __init__(self, name, bpm, beats, bars, loop=True):
        self.name, self.bpm, self.beats, self.bars, self.loop = name, bpm, beats, bars, loop
        self.tracks, self.marks, self.tempi = [], [], [(0.0, bpm)]

    def track(self, *a, **k): t = Track(*a, **k); self.tracks.append(t); return t
    def at(self, bar): return (bar - 1) * self.beats          # bars count from 1
    def seconds(self, beat=None):
        end = self.bars * self.beats if beat is None else beat
        s = 0.0
        for i, (b, bpm) in enumerate(self.tempi):
            stop = min(end, self.tempi[i + 1][0] if i + 1 < len(self.tempi) else end)
            if stop > b: s += (stop - b) * 60.0 / bpm
        return s


def broken(piano, t, chord, vel, beats=4):
    """Left hand, 4/4: root, fifth, third, fifth."""
    r, f, th = CH[chord]
    piano.note(t, 1.9, r, vel); piano.note(t + 1, 0.95, f, vel - 10)
    piano.note(t + 2, 0.95, th, vel - 8); piano.note(t + 3, 0.95, f, vel - 12)
    piano.press(t, t + beats)


def oompah(piano, t, chord, vel, fifth=False):
    """Left hand, 3/4: bass on one, chord on two and three."""
    r, f, th = CH[chord]
    piano.note(t, 0.95, f - 12 if fifth and f - 12 >= 36 else r, vel)
    for b in (1, 2):
        piano.note(t + b, 0.5, f, vel - 14); piano.note(t + b, 0.5, th, vel - 14)
    piano.press(t, t + 2)


def theme():
    c = Cue('theme', 76, 4, 8); m = c.track('Melody', PIANO, 0); b = c.track('Bass', CELLO, 1)
    for i, bar in enumerate(THEME): m.line(c.at(i + 1), bar, 72)
    for i, p in enumerate(BASS): b.note(c.at(i + 1), 3.9, p, 56)
    c.marks = [(1, 'Theme, exactly as in the game')]
    return c


def hotel_day():
    c = Cue('hotel_day', 76, 4, 24); p = c.track('Piano', PIANO, 0, pedal=True); v = c.track('Cello', CELLO, 1)
    chords = ['Am', 'Am', 'G', 'G', 'F', 'F', 'Em', 'E']
    for i, bar in enumerate(THEME):
        p.line(c.at(i + 1), bar, 66 + (i % 2) * -3)
        if i < 7: broken(p, c.at(i + 1), chords[i], 50)
    t = c.at(8)                                                 # G# over E, then A over F: it sidesteps home
    for q, d, start in ((40, 1.9, 0), (47, 0.95, 1), (41, 1.9, 2), (48, 0.95, 3)): p.note(t + start, d, q, 46)
    p.press(t, t + 2); p.press(t + 2, t + 4)
    middle = [('C', [(72, 1.5), (76, .5), (79, 1), (77, 1)]), ('C', [(76, 1.5), (74, .5), (72, 2)]),
              ('F', [(69, 1.5), (72, .5), (77, 1), (76, 1)]), ('Dm', [(74, 1.5), (72, .5), (69, 2)]),
              ('Am', [(72, 1.5), (71, .5), (69, 1), (72, 1)]), ('G', [(74, 1.5), (72, .5), (71, 2)]),
              ('F', [(69, 1.5), (72, .5), (76, 2)]), ('E', [(74, 1), (71, 1), (68, 2)])]
    cello_b = [(48, 4), (52, 4), (53, 4), (50, 4), (52, 4), (50, 4), (48, 4), (47, 4)]
    for i, (ch, bar) in enumerate(middle):
        p.line(c.at(9 + i), bar, 72 + (4 if 2 <= i <= 5 else 0)); broken(p, c.at(9 + i), ch, 54)
    v.line(c.at(9), cello_b, 56, legato=0.98)
    for i in range(7):
        p.line(c.at(17 + i), THEME[i], 68); broken(p, c.at(17 + i), chords[i], 50)
    p.line(c.at(24), [(68, 4)], 60); broken(p, c.at(24), 'E', 44)
    answer = [(57, 3), (60, 1), (64, 2), (60, 2), (59, 3), (62, 1), (59, 2), (55, 2),
              (57, 3), (60, 1), (57, 2), (53, 2), (55, 2), (52, 2), (52, 3.5)]
    v.line(c.at(17), answer, 62, legato=0.98)
    c.marks = [(1, 'A: theme, piano alone'), (9, 'B: C major, cello enters'), (17, 'A2: theme with cello answer'), (24, 'Open ending on E, loops to bar 1')]
    return c


def night_base():
    c = Cue('night_base', 52, 4, 16); p = c.track('Piano', PIANO, 0, pedal=True); v = c.track('Cello', CELLO, 1)
    for bar, first, ch, high in ((1, 0, 'Am', 76), (5, 2, 'G', 74), (9, 4, 'F', 72)):
        t = c.at(bar); r, f, _ = CH[ch]
        p.note(t, 3.8, r, 42); p.note(t, 3.8, f, 36)
        p.line(t, THEME[first], 50, shift=-12); p.line(t + 4, THEME[first + 1], 46, shift=-12)
        p.press(t, t + 4); p.press(t + 4, t + 11)
        p.note(t + 10, 3, high, 32)                             # one high note answers, alone
    t = c.at(13)
    p.note(t, 3.8, 40, 40); p.note(t, 3.8, 47, 34); p.line(t, THEME[6], 46, shift=-12); p.press(t, t + 4)
    p.note(t + 4, 5, 56, 38); p.press(t + 4, t + 10)
    v.line(c.at(9), [(41, 8), (45, 8), (40, 8)], 34, legato=0.98)
    c.marks = [(1, 'Fragment 1'), (5, 'Fragment 2'), (9, 'Fragment 3, cello very soft'), (13, 'Question, left open'), (15, 'Written silence')]
    return c


def night_unease():
    """Eight bars at night_base's tempo: half its loop, so the layers meet every second pass.
    Four quiet tritones under a whole-step descent, with no theme to resolve."""
    c = Cue('night_unease', 52, 4, 8); p = c.track('Piano', PIANO, 0, pedal=True); v = c.track('Cello', CELLO, 1)
    roots = [45, 43, 41, 40]; tritones = [51, 49, 47, 46]
    root_vels = [(34, 27), (35, 28), (38, 31), (36, 27)]
    cello_vels = [(28, 32), (30, 36), (34, 44), (38, 31)]
    pings = [[(2.5, 68, 30), (6.0, 74, 26)], [(2.5, 69, 29), (5.5, 62, 26)],
             [(2.25, 67, 31), (6.25, 72, 28)], [(1.75, 65, 30), (5.5, 71, 26)]]
    for j, (r, tr) in enumerate(zip(roots, tritones)):
        t = c.at(1 + 2 * j)
        for b, vel in enumerate(root_vels[j]): p.note(t + 4 * b, 3.8, r, vel)
        p.press(t, t + 8)
        for b, vel in enumerate(cello_vels[j]): v.note(t + 4 * b, 3.8, tr, vel)
        for beat, q, vel in pings[j]: p.note(t + beat, 1.6, q, vel)
    c.marks = [(1, 'Tritone over A'), (3, 'Over G'), (5, 'Over F, growing'), (7, 'Over E, left hanging')]
    return c


W1 = [[(69, 2), (72, 1)], [(76, 2), (74, 1)], [(72, 2), (71, 1)], [(69, 3)], [(67, 2), (71, 1)], [(74, 2), (72, 1)], [(71, 2), (69, 1)], [(67, 3)],
      [(65, 2), (69, 1)], [(72, 2), (71, 1)], [(69, 2), (67, 1)], [(65, 3)], [(64, 2), (68, 1)], [(71, 2), (69, 1)], [(68, 3)], [(64, 3)]]
W1_CH = ['Am'] * 4 + ['G'] * 4 + ['F'] * 4 + ['E'] * 4


def waltz():
    c = Cue('waltz', 108, 3, 34); p = c.track('Piano', PIANO, 0, pedal=True); v = c.track('Cello', CELLO, 1)
    for i in range(32):
        k = i % 16; second = i >= 16
        p.line(c.at(i + 1), W1[k], (74 if second else 68) + (3 if k % 4 == 1 else 0))
        if second and i < 30: p.line(c.at(i + 1), W1[k], 60, shift=12)
        if i < 30: oompah(p, c.at(i + 1), W1_CH[k], 56 if second else 52, fifth=k % 2 == 1)
    p.note(c.at(31), 2.9, 40, 46)                               # the hands stop one after the other
    v.line(c.at(17), [(57, 6), (52, 6), (55, 6), (50, 6), (53, 6), (48, 6), (52, 5)], 54, legato=0.98)
    c.marks = [(1, 'Waltz, piano'), (17, 'Octaves, cello enters'), (31, 'Stops, unfinished'), (33, 'Written silence')]
    return c


def waltz_complete():
    c = Cue('waltz_complete', 108, 3, 36, loop=False); p = c.track('Piano', PIANO, 0, pedal=True); v = c.track('Cello', CELLO, 1)
    for i in range(16):
        p.line(c.at(i + 1), W1[i], 68); oompah(p, c.at(i + 1), W1_CH[i], 52, fifth=i % 2 == 1)
    adrian = [('C', [(72, 2), (76, 1)]), ('C', [(79, 2), (77, 1)]), ('G', [(76, 2), (74, 1)]), ('G', [(74, 3)]),
              ('F', [(69, 2), (72, 1)]), ('F', [(77, 2), (76, 1)]), ('E', [(74, 2), (71, 1)]), ('E', [(68, 3)]),
              ('Am', W1[0]), ('Am', W1[1]), ('Am', W1[2]), ('Am', W1[3]),
              ('Dm', [(65, 2), (69, 1)]), ('Dm', [(74, 2), (72, 1)]), ('E', [(71, 2), (68, 1)]), ('Am', [(69, 3)]),
              ('A', [(69, 2), (73, 1)]), ('A', [(76, 3)])]
    for i, (ch, bar) in enumerate(adrian):
        p.line(c.at(17 + i), bar, 76 if i < 14 else 70); oompah(p, c.at(17 + i), ch, 56 if i < 14 else 50, fifth=i % 2 == 1 and ch != 'Dm')
    t = c.at(35)
    for i, q in enumerate((45, 52, 61, 69, 73, 81)): p.note(t + i * 0.12, 5.8 - i * 0.12, q, 58 - i)    # rolled A major
    p.press(t, t + 6)
    v.line(c.at(17), [(48, 6), (55, 6), (53, 6), (52, 6), (57, 6), (52, 6), (50, 6), (52, 3), (57, 3), (57, 3), (61, 3), (57, 6)], 60, legato=0.98)
    c.tempi += [(c.at(31), 100), (c.at(33), 92), (c.at(34), 84)]
    c.marks = [(1, "Eleanor's page"), (17, "Adrian's ending"), (25, 'Theme returns'), (31, 'Full cadence, slowing'), (33, 'A major')]
    return c


def memory():
    c = Cue('memory', 60, 4, 12); b = c.track('Music box', BOX, 0)
    chords = ['Am', 'Am', 'G', 'G', 'F', 'F', 'Em', 'E']
    for bar in (1, 2):
        for i, q in enumerate((69, 76, 72, 76)): b.note(c.at(bar) + i, 0.95, q, 44 - i * 2)
    for i, bar in enumerate(THEME):
        t = c.at(3 + i)
        b.line(t, bar if i < 7 else [(68, 2), (71, 2)], 64, shift=12)
        r, f, th = CH[chords[i]]
        for beat, q in ((0, r + 12), (1, f + 12), (3, th + 12)): b.note(t + beat, 0.9, q, 40)
    b.line(c.at(11), [(69, 1.5), (72, .5), (76, 2)], 46, shift=12)                    # winds down on the head of the theme
    c.marks = [(1, 'Winding up'), (3, 'Theme'), (11, 'Runs down, unfinished')]
    return c


# ---- writing ----
def vlq(n):
    out = [n & 0x7F]; n >>= 7
    while n: out.append((n & 0x7F) | 0x80); n >>= 7
    return bytes(reversed(out))


def chunk(events, end):
    """events: (tick, order, bytes)"""
    data, last = b'', 0
    for tick, _, raw in sorted(events, key=lambda e: (e[0], e[1])):
        data += vlq(tick - last) + raw; last = tick
    data += vlq(max(0, end - last)) + b'\xff\x2f\x00'
    return b'MTrk' + struct.pack('>I', len(data)) + data


def meta(kind, payload): return bytes([0xFF, kind]) + vlq(len(payload)) + payload


def write_midi(c):
    end = c.bars * c.beats * PPQ
    tick = lambda beat: int(round(beat * PPQ))
    head = [(0, 0, meta(3, c.name.encode())), (0, 1, meta(0x58, bytes([c.beats, 2, 24, 8])))]
    head += [(tick(b), 2, meta(0x51, struct.pack('>I', round(60e6 / bpm))[1:])) for b, bpm in c.tempi]
    head += [(tick(c.at(bar)), 3, meta(6, text.encode())) for bar, text in c.marks]
    chunks = [chunk(head, end)]
    for t in c.tracks:
        ev = [(0, 0, meta(3, t.name.encode())), (0, 1, bytes([0xC0 | t.channel, t.program]))]
        ev += [(tick(b), 2, bytes([0xB0 | t.channel, 64, v])) for b, v in t.cc]
        for s, l, p, v in t.notes:
            ev += [(tick(s), 4, bytes([0x90 | t.channel, p, v])), (tick(s + l), 3, bytes([0x80 | t.channel, p, 0]))]
        chunks.append(chunk(ev, end))
    path = os.path.join(OUT, c.name + '.mid')
    with open(path, 'wb') as f: f.write(b'MThd' + struct.pack('>IHHH', 6, 1, len(chunks), PPQ) + b''.join(chunks))
    return path


def check(c):
    end = c.bars * c.beats
    for t in c.tracks:
        assert t.notes, t.name
        by_pitch = {}
        for s, l, p, _ in sorted(t.notes):
            assert l > 0 and s >= 0 and s + l <= end + 1e-6, (c.name, t.name, s, l, p)
            assert s >= by_pitch.get(p, -1) - 1e-6, f'{c.name}/{t.name}: pitch {p} restarts while held, beat {s}'
            by_pitch[p] = s + l
        lo, hi = min(n[2] for n in t.notes), max(n[2] for n in t.notes)
        if t.program == CELLO: assert 36 <= lo and hi <= 76, (c.name, 'cello range', lo, hi)


def preview(c):
    """A plain sine sketch, only to check notes by ear before choosing instruments."""
    import math, subprocess, wave
    from array import array
    sr = 22050; n = int((c.seconds() + 2) * sr); buf = array('d', bytes(8 * n))
    for t in c.tracks:
        for s, l, p, v in t.notes:
            a, b = c.seconds(s), c.seconds(s + l); f = hz(p); amp = (v / 127) ** 1.5
            ring = (b - a) if t.program == CELLO else (b - a) + 0.8
            i0 = int(a * sr)
            for i in range(min(int(ring * sr), n - i0)):
                x = i / sr
                env = min(1, x / 0.12) * min(1, (ring - x) / 0.12) * 0.6 if t.program == CELLO else min(1, x / 0.004) * math.exp(-x * 2) * min(1, (ring - x) / 0.05)
                w = 2 * math.pi * f * x
                buf[i0 + i] += amp * env * (math.sin(w) + 0.4 * math.sin(2 * w) + 0.15 * math.sin(3 * w))
    peak = max(abs(x) for x in buf); os.makedirs(PREVIEW, exist_ok=True); tmp = os.path.join(PREVIEW, c.name + '.wav')
    with wave.open(tmp, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes(array('h', (int(x / peak * 23000) for x in buf)).tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp, '-c:a', 'libvorbis', '-q:a', '4', tmp[:-4] + '.ogg'], check=True)
    os.remove(tmp)


def main():
    os.makedirs(OUT, exist_ok=True)
    for make in (theme, hotel_day, night_base, night_unease, waltz, waltz_complete, memory):
        c = make(); check(c); write_midi(c)
        if '--preview' in sys.argv: preview(c)
        print(f"{c.name:15} {c.bars:3} bars {c.beats}/4 {c.bpm:4} bpm {c.seconds():6.2f} s  " + ', '.join(f'{t.name} {len(t.notes)}' for t in c.tracks))


if __name__ == '__main__':
    main()
