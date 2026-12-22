"""Synthesizes all Hollow Hotel audio (draft source, original) into assets/audio as ogg via ffmpeg.
Run: python3 tools/gen_audio.py   (stdlib + ffmpeg only)"""
import math, os, random, re, struct, subprocess, wave, tempfile

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
os.makedirs(OUT, exist_ok=True)
TAU = 2 * math.pi

def hz(midi): return 440.0 * 2 ** ((midi - 69) / 12)

# File loudness targets in LUFS (docs/AUDIO_PLAN.md section 7). Loops are measured over their whole length,
# one-shots by their loudest 0.4 s. data/audio.json then sets how loud each one is heard in the game.
LOOPS = {'music_day': -18, 'music_night': -20, 'music_waltz': -18, 'music_memory': -20, 'rain': -23, 'fire': -23}
QUIET = {'step': -20, 'shingle_step': -20, 'click': -20}
ONE_SHOT = -16
PEAK = 10 ** (-1.5 / 20)   # leaves room for the encoder to stay under -1 dBTP

def target(name): return LOOPS.get(name, QUIET.get(name, ONE_SHOT))

def loudness(path, name):
    """(LUFS, true peak dBTP). One-shots get a second of silence so short files can be measured at all."""
    pad = '' if name in LOOPS else 'apad=pad_dur=1,'
    r = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-af', pad + 'ebur128=peak=true:framelog=info',
                        '-f', 'null', '-'], capture_output=True, text=True, check=True).stderr
    peak = float(re.findall(r'Peak:\s+(-?[\d.]+|-inf) dBFS', r)[-1])
    if name in LOOPS:
        return float(re.findall(r'I:\s+(-?[\d.]+) LUFS', r)[-1]), peak
    return max(float(m) for m in re.findall(r' M:\s*(-?[\d.]+)', r)), peak

def write_wav(path, buf):
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, x)) * 32767)) for x in buf))

def write_ogg(name, buf):
    if name not in LOOPS:                    # clean ending: fade the last 15% to true silence
        n = len(buf); f = max(int(0.005 * SR), int(n * 0.15))
        buf = [v * (0.5 - 0.5 * math.cos(math.pi * min(1.0, (n - 1 - i) / f))) for i, v in enumerate(buf)] + [0.0] * int(0.01 * SR)
    peak = max(1e-9, max(abs(x) for x in buf))
    buf = [x * 0.5 / peak for x in buf]
    out = os.path.join(OUT, name + '.ogg')
    with tempfile.TemporaryDirectory() as td:
        wp = os.path.join(td, name + '.wav')
        write_wav(wp, buf)
        gain = 10 ** ((target(name) - loudness(wp, name)[0]) / 20)
        for _ in range(4):                   # the encoder can overshoot, so check the file that ships
            write_wav(wp, [x * min(gain, PEAK / 0.5) for x in buf])
            subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wp, '-c:a', 'libvorbis', '-q:a', '3',
                            '-fflags', '+bitexact', '-flags:a', '+bitexact', out], check=True)
            over = loudness(out, name)[1] + 1.1
            if over <= 0: break
            gain = min(gain, PEAK / 0.5) * 10 ** (-(over + 0.1) / 20)

def add(buf, start, samples, vol=1.0, wrap=False):
    n = len(buf)
    for i, v in enumerate(samples):
        j = start + i
        if j >= n:
            if not wrap: break
            j %= n
        buf[j] += v * vol

def tone(f, dur, partials, decay, attack=0.005, inharm=0.0):
    n = int(dur * SR); out = []
    for i in range(n):
        t = i / SR
        env = (min(1.0, t / attack)) * math.exp(-t * decay)
        s = 0.0
        for k, a in partials:
            s += a * math.sin(TAU * f * k * (1 + inharm * k * k) * t)
        out.append(s * env)
    return out

PIANO = [(1, 1.0), (2, 0.5), (3, 0.28), (4, 0.15), (5, 0.08)]
BOX = [(1, 1.0), (3, 0.3), (5, 0.12)]
CELLO = [(1, 1.0), (2, 0.7), (3, 0.45), (4, 0.3), (5, 0.2), (6, 0.12)]

def lowpass(buf, a, loop=False):
    y = 0.0; out = []
    if loop:                                 # start where the end leaves off, so the seam is silent
        for x in buf[-SR:]: y += a * (x - y)
    for x in buf:
        y += a * (x - y); out.append(y)
    return out

def noise(n, seed): 
    r = random.Random(seed); return [r.uniform(-1, 1) for _ in range(n)]

# -------- music: A minor theme, three moods (same notes, different state) --------
MELODY = [(69, 1.5), (72, 0.5), (76, 1), (74, 1), (72, 1.5), (71, 0.5), (69, 2),
          (67, 1.5), (71, 0.5), (74, 1), (72, 1), (71, 1.5), (69, 0.5), (67, 2),
          (65, 1.5), (69, 0.5), (72, 1), (71, 1), (69, 1.5), (67, 0.5), (65, 2),
          (64, 1), (67, 1), (71, 1), (69, 1), (68, 2), (69, 2)]
BASS = [45, 45, 43, 43, 41, 41, 40, 45]   # one per 2 bars-ish

def music(mood):
    bpm = {'day': 76, 'night': 52, 'memory': 60, 'waltz': 108}[mood]
    beat = 60.0 / bpm
    total_beats = sum(d for _, d in MELODY)
    n = int(total_beats * beat * SR)
    buf = [0.0] * n
    t = 0.0
    for m, d in MELODY:
        note = m + (-12 if mood == 'night' else 0)
        part = BOX if mood == 'memory' else PIANO
        samples = tone(hz(note), d * beat * 2.2 + 1.0, part, 2.2 if mood != 'memory' else 1.6, inharm=0.0004 if mood == 'night' else 0.0)
        add(buf, int(t * SR), samples, 0.5, wrap=True)
        if mood == 'night' and int(t / beat) % 7 == 3:              # sparse dissonant notes
            add(buf, int((t + beat * 0.5) * SR), tone(hz(note + 1), 2.5, BOX, 1.4), 0.22, wrap=True)
        if mood == 'memory':                                          # echo
            add(buf, int((t + beat * 0.75) * SR), samples, 0.18, wrap=True)
        t += d * beat
    bar = total_beats * beat / len(BASS)
    for i, b in enumerate(BASS):
        dur = bar * 1.15
        pad = tone(hz(b + (0 if mood == 'day' else -0)), dur, CELLO, 0.5 if mood == 'day' else 0.35, attack=0.35)
        add(buf, int(i * bar * SR), pad, 0.32 if mood != 'memory' else 0.18, wrap=True)
        if mood == 'night':
            add(buf, int(i * bar * SR), tone(hz(b + 6), dur, [(1, 1.0), (2, 0.3)], 0.3, attack=0.6), 0.14, wrap=True)  # tritone drone
    if mood == 'night':
        buf = lowpass(buf, 0.45, loop=True)
    if mood == 'memory':
        buf = lowpass(buf, 0.6, loop=True)
    return buf

def rain():
    n = SR * 8; z = noise(n, 5)
    for _ in range(2):
        z = lowpass(z, 0.28, loop=True)
    z = [v * 3.0 for v in z]
    r = random.Random(9)
    for _ in range(140):                    # droplets
        s = r.randrange(n); f = r.uniform(1400, 3200); d = tone(f, 0.04, [(1, 1)], 90, attack=0.001)
        add(z, s, d, 0.18, wrap=True)
    return z

def bell():
    f = 880.0
    parts = [(1, 1.0), (2.76, 0.6), (5.4, 0.35), (8.93, 0.2)]
    out = [0.0] * int(3.2 * SR)
    for k, a in parts:
        add(out, 0, tone(f * k, 3.2, [(1, a)], 1.6 + k * 0.35, attack=0.001), 1.0)
    return out

def reversed_bell():
    b = bell()[: int(2.2 * SR)]; b.reverse(); return b

def step():
    n = int(0.09 * SR); return [random.Random(3).uniform(-1, 1) * 0 + math.sin(TAU * 90 * i / SR) * math.exp(-i / SR * 40) * 0.8 + noise(n, 4)[i] * math.exp(-i / SR * 70) * 0.3 for i in range(n)]

def creak():
    n = int(0.7 * SR); out = []; ph = 0.0
    for i in range(n):
        t = i / SR
        f = 90 + 70 * math.sin(TAU * 3 * t) + 40 * t
        ph += TAU * f / SR
        saw = ((ph / TAU) % 1.0) * 2 - 1
        out.append(saw * 0.5 * math.sin(math.pi * t / 0.7) + random.Random(i).uniform(-0.1, 0.1))
    return lowpass(out, 0.25)

def click():
    return tone(1200, 0.05, [(1, 1)], 70, attack=0.001)

def pickup():
    a = tone(hz(76), 0.12, BOX, 18); b = tone(hz(83), 0.2, BOX, 14)
    out = [0.0] * int(0.35 * SR); add(out, 0, a); add(out, int(0.09 * SR), b); return out

def coin():
    out = [0.0] * int(0.5 * SR)
    add(out, 0, tone(hz(88), 0.4, [(1, 1), (2.01, 0.4)], 9, attack=0.001))
    add(out, int(0.07 * SR), tone(hz(95), 0.4, [(1, 1), (2.01, 0.4)], 8, attack=0.001)); return out

def source(name, start=0.0, end=None, fade=0.0):
    """A picked Stable Audio take from tools/audio_sources (16-bit mono, 44.1 kHz), at SR."""
    with wave.open(os.path.join(os.path.dirname(__file__), 'audio_sources', name + '.wav')) as w:
        assert (w.getnchannels(), w.getsampwidth(), w.getframerate()) == (1, 2, SR * 2), name
        raw = w.readframes(w.getnframes())
    pcm = struct.unpack('<%dh' % (len(raw) // 2), raw)
    mono = [(pcm[i] + pcm[i + 1]) / 65536 for i in range(0, len(pcm) - 1, 2)]   # 44.1 kHz down to SR
    out = mono[int(start * SR):None if end is None else int(end * SR)]
    n = int(fade * SR)
    for i in range(n):
        out[-1 - i] *= i / n
    return out

def door():
    # the latch clicks open, then the door shuts behind you
    out = [0.0] * int(1.25 * SR)
    add(out, 0, source('door_latch', 0.08, 0.65, 0.2))
    add(out, int(0.38 * SR), source('door_close'))
    return out

def sting():
    out = [0.0] * int(3.0 * SR)
    for m in (57, 58, 63, 64):
        add(out, 0, tone(hz(m), 3.0, [(1, 1), (2, 0.3)], 1.2, attack=0.5), 0.3)
    rb = reversed_bell(); add(out, 0, rb, 0.5)
    return lowpass(out, 0.5)

def fire():
    n = SR * 6; z = [0.0] * n; r = random.Random(11)
    for _ in range(220):
        s = r.randrange(n); d = [r.uniform(-1, 1) * math.exp(-i / SR * r.uniform(60, 200)) for i in range(int(0.05 * SR))]
        add(z, s, d, r.uniform(0.2, 0.9), wrap=True)
    base = lowpass(noise(n, 12), 0.05, loop=True)
    return [a + b * 2 for a, b in zip(z, base)]

def gulls():
    # three or four falling cries, a little apart, over a breath of surf
    out = lowpass(noise(int(2.6 * SR), 21), 0.04); out = [v * 0.6 for v in out]
    r = random.Random(17)
    for k in range(4):
        start = int((0.15 + k * 0.55 + r.uniform(0, 0.12)) * SR); dur = r.uniform(0.28, 0.42); n = int(dur * SR); ph = 0.0; cry = []
        f0 = r.uniform(1500, 1800)
        for i in range(n):
            u = i / n
            f = f0 * (1 - 0.35 * u) + 120 * math.sin(TAU * 9 * u)
            ph += TAU * f / SR
            env = math.sin(math.pi * u) ** 0.6
            cry.append((math.sin(ph) + 0.35 * math.sin(2 * ph) + 0.15 * math.sin(3 * ph)) * env * 0.35)
        add(out, start, cry)
    return out

def ferry_horn():
    n = int(2.4 * SR); out = []; ph1 = ph2 = 0.0
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.15) * min(1.0, (2.4 - t) / 0.5)
        ph1 += TAU * 110 / SR; ph2 += TAU * 138.6 / SR
        s1 = ((ph1 / TAU) % 1.0) * 2 - 1; s2 = ((ph2 / TAU) % 1.0) * 2 - 1
        out.append((s1 + 0.7 * s2) * 0.45 * env)
    return lowpass(lowpass(out, 0.12), 0.2)

def shingle_step():
    n = int(0.14 * SR); z = noise(n, 31); r = random.Random(32); out = [0.0] * n
    for _ in range(9):                      # pebbles knocking
        s = r.randrange(int(0.08 * SR)); add(out, s, tone(r.uniform(1800, 3400), 0.03, [(1, 1)], 120, attack=0.001), r.uniform(0.15, 0.3))
    return [a + z[i] * math.exp(-i / SR * 35) * 0.35 for i, a in enumerate(out)]

def harbour_bell():
    # a ship's bell: lower, brighter, two strikes
    f = 523.25; parts = [(1, 1.0), (2.4, 0.5), (4.1, 0.3), (6.7, 0.15)]
    one = [0.0] * int(2.4 * SR)
    for k, a in parts:
        add(one, 0, tone(f * k, 2.4, [(1, a)], 1.9 + k * 0.4, attack=0.001), 1.0)
    out = [0.0] * int(3.0 * SR); add(out, 0, one, 0.8); add(out, int(0.45 * SR), one, 0.6)
    return out

def main():
    jobs = {'rain': rain, 'bell': bell, 'step': step, 'creak': creak, 'click': click, 'pickup': pickup, 'coin': coin,
            'door': door, 'sting': sting, 'fire': fire,
            'gulls': gulls, 'ferry_horn': ferry_horn, 'shingle_step': shingle_step, 'harbour_bell': harbour_bell,
            'music_day': lambda: music('day'), 'music_night': lambda: music('night'), 'music_memory': lambda: music('memory'), 'music_waltz': lambda: music('waltz')}
    for name, fn in jobs.items():
        write_ogg(name, fn())
        print('wrote', name)

if __name__ == '__main__':
    main()
