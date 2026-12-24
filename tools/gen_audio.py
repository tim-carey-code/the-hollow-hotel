"""Synthesizes all Hollow Hotel audio (draft source, original) into assets/audio as ogg via ffmpeg.
Run: python3 tools/gen_audio.py   (stdlib + ffmpeg only)"""
import math, os, random, re, struct, subprocess, sys, wave, tempfile

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
os.makedirs(OUT, exist_ok=True)
TAU = 2 * math.pi

def hz(midi): return 440.0 * 2 ** ((midi - 69) / 12)

# File loudness targets in LUFS (docs/AUDIO_PLAN.md section 7). Loops are measured over their whole length,
# one-shots by their loudest 0.4 s. data/audio.json then sets how loud each one is heard in the game.
S3_LOOPS = ['rain', 'fire', 'sea_waves', 'tide_loop', 'undercroft_drone', 'rain_indoor', 'clock_tick', 'amb_town',
            'wind_outdoor', 'snow_wind', 'birds', 'town_voices', 'gulls_loop', 'large_room', 'room_air', 'kitchen_amb',
            'draught', 'storm', 'theme_reversed']
# Every music state is Tim's Reaper performance, mixed and mastered by hand, never regenerated here.
# night_unease sits under night_base as a texture layer, so it is mastered 4 LU quieter.
MUSIC = {'music_day': -18, 'music_night': -20, 'music_night_unease': -24,
         'music_waltz': -18, 'music_memory': -20, 'music_waltz_complete': -18}
# waltz_complete is a single non-looping ceremony cue; the other five loop in game.
MUSIC_LOOPS = {'music_day', 'music_night', 'music_night_unease', 'music_waltz', 'music_memory'}
LOOPS = {**{n: MUSIC[n] for n in MUSIC_LOOPS}, **{n: -23 for n in S3_LOOPS}}
FULL_LENGTH = set(LOOPS) | set(MUSIC)
STEPS = ['step_wood_%d' % i for i in range(1, 9)]
S3_STEPS = ['step_stone_%d' % i for i in range(1, 7)] + ['step_wet_stone_%d' % i for i in range(1, 7)] + \
           ['step_shingle_%d' % i for i in range(1, 7)]
QUIET = {**{n: -20 for n in STEPS + S3_STEPS}, 'click': -20, 'page_turn': -20, 'ledger_open': -20}
ONE_SHOT = -16
PEAK = 10 ** (-1.5 / 20)   # leaves room for the encoder to stay under -1 dBTP

def target(name): return MUSIC.get(name, LOOPS.get(name, QUIET.get(name, ONE_SHOT)))

def loudness(path, name):
    """(LUFS, true peak dBTP). One-shots get a second of silence so short files can be measured at all."""
    pad = '' if name in FULL_LENGTH else 'apad=pad_dur=1,'
    r = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-af', pad + 'ebur128=peak=true:framelog=info',
                        '-f', 'null', '-'], capture_output=True, text=True, check=True).stderr
    peak = float(re.findall(r'Peak:\s+(-?[\d.]+|-inf) dBFS', r)[-1])
    if name in FULL_LENGTH:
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
            lufs, peak = loudness(out, name)
            over = peak + 1.1
            if over > 0:
                gain = min(gain, PEAK / 0.5) * 10 ** (-(over + 0.1) / 20)
            elif lufs > target(name) + 0.6:      # very short, peaky sounds can gain loudness in vorbis
                gain *= 10 ** (-(lufs - target(name) + 0.2) / 20)
            else:
                break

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
    n = SR * 4; z = noise(n, 5)
    for _ in range(2):
        z = lowpass(z, 0.28, loop=True)
    z = [v * 3.0 for v in z]
    r = random.Random(9)
    for _ in range(70):                     # droplets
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

# -------- S2: one sound per meaning (docs/AUDIO_PLAN.md sections 4 and 5) --------
def resample(buf, ratio):
    """Plays `buf` `ratio` times as fast: below 1 is lower and longer."""
    out = []; x = 0.0
    while x < len(buf) - 1:
        i = int(x); u = x - i
        out.append(buf[i] * (1 - u) + buf[i + 1] * u); x += ratio
    return out

def mix(length, *parts):
    """parts: (seconds, samples, volume)."""
    out = [0.0] * int(length * SR)
    for at, samples, vol in parts:
        add(out, int(at * SR), samples, vol)
    return out

def echo(buf, delay, gain, times=3, tail=0.5):
    out = buf + [0.0] * int((delay * times + tail) * SR)
    for k in range(1, times + 1):
        add(out, int(delay * k * SR), buf, gain ** k)
    return out

def highpass(buf, a):
    return [x - y for x, y in zip(buf, lowpass(buf, a))]

def norm(buf):
    peak = max(1e-9, max(abs(x) for x in buf)); return [x / peak for x in buf]

def reception_bell():
    # CC0 desk bell, tuned down from D to the A that Adrian names
    return norm(resample(source('desk_bell'), 3520 / 4709))

def bell_behind():
    # the same bell, heard from the top of a stair that is very far away
    return echo(lowpass(reception_bell(), 0.35), 0.31, 0.55, 4)

def strike(f, dur=2.6):
    return tone(f, dur, [(1, 1.0), (2.02, 0.7), (2.98, 0.45), (4.2, 0.25), (5.4, 0.12)], 1.7, attack=0.002)

def clock_half_strike():
    return strike(392.0)               # one long-case clock strike

def clock_one():
    return strike(659.25, 2.0)         # one o'clock: a smaller, brighter clock

def piano(midi, dur=2.4, decay=1.8):
    return tone(hz(midi), dur, PIANO, decay, attack=0.004, inharm=0.0004)

def piano_note_far():
    return echo(lowpass(piano(69, 2.6, 1.5), 0.3), 0.27, 0.45, 3)

def piano_starts():
    return echo(mix(2.8, (0.0, piano(69), 0.8), (0.55, piano(72), 0.7), (1.1, piano(76, 1.7), 0.9)), 0.18, 0.3, 2)

def cupboard_latch():
    return source('cupboard_latch')

def dumbwaiter():
    ring = tone(1318.5, 1.2, [(1, 1.0), (2.76, 0.5), (5.4, 0.2)], 4.0, attack=0.001)
    return mix(2.3, (0.0, source('rope_rattle'), 0.9), (0.9, ring, 0.35), (1.15, ring, 0.25))

def well_breath():
    return echo(source('well_breath'), 0.23, 0.35, 2)

def steps():
    """Seven single footsteps cut from one CC0 take, plus one from a second recording."""
    cuts = [0.16, 0.655, 1.18, 1.685, 2.215, 2.755, 3.26]
    out = [norm(source('wood_steps', at, at + 0.21, 0.08)) for at in cuts]
    return out + [norm(source('wood_step_extra'))]

def audible(buf, keep=0.3):
    """Takes the thump down so a small speaker still hears the scuff and knock."""
    top = highpass(highpass(buf, 0.09), 0.09)
    return [x * keep + y * (1 - keep) * 2.0 for x, y in zip(buf, top)]

def steps_below():
    s = steps()
    walk = mix(2.6, *[(0.05 + k * 0.62, resample(s[i], 0.82), 1.0 - k * 0.13) for k, i in enumerate([0, 4, 2, 6])])
    return echo(audible(highpass(walk, 0.12), 0.0), 0.19, 0.45, 3)

def steps_other():
    return echo(audible(highpass(resample(steps()[3], 0.8), 0.12), 0.0), 0.14, 0.35, 2, 0.2)

def door_opens_itself():
    return source('door_opens_itself', fade=0.4)

def cupboard_wrong():
    back = list(reversed(source('door_opens_itself', 0.0, 1.3)))
    return mix(2.6, (0.0, source('cupboard_latch'), 1.0), (0.35, resample(back, 0.7), 0.6),
               (0.35, tone(hz(46), 1.8, [(1, 1), (2.06, 0.5), (3.1, 0.3)], 1.4, attack=0.5), 0.25))

def corridor_shift():
    # something heavy dragged and set down, far along the boards
    n = int(1.2 * SR)
    drag = [v * math.sin(math.pi * i / n) ** 2 for i, v in enumerate(highpass(lowpass(noise(n, 43), 0.12), 0.05))]
    return mix(2.0, (0.0, drag, 2.2), (1.05, tone(92, 0.7, [(1, 1), (2.7, 0.5), (4.3, 0.3)], 6, attack=0.004), 0.8),
               (1.05, source('wood_tap', 0.0, 0.3, 0.1), 0.5))

def lamp_out():
    # a gas mantle popping: a thump, a puff of air and a tick of cooling glass
    n = int(0.25 * SR)
    puff = [v * math.exp(-i / SR * 28) for i, v in enumerate(highpass(noise(n, 41), 0.25))]
    return mix(0.6, (0.0, tone(240, 0.2, [(1, 1), (2.3, 0.4)], 30, attack=0.001), 0.6), (0.0, puff, 0.9),
               (0.11, tone(2900, 0.15, [(1, 1), (1.51, 0.5)], 40, attack=0.001), 0.2))

def shimmer(rising):
    notes = [69, 76, 81, 83, 88] if rising else [88, 83, 81, 76, 69]
    parts = [(k * 0.16, tone(hz(m), 1.4, [(1, 1), (2.003, 0.25)], 2.6, attack=0.12), 0.35) for k, m in enumerate(notes)]
    return echo(mix(2.2, *parts), 0.21, 0.4, 2)

def clue_noted():
    return source('pen_note', 0.22, fade=0.08)

def guest_arrives():
    s = steps()
    return audible(mix(2.2, (0.0, source('door_close'), 0.7), (0.8, s[1], 0.35), (1.25, s[5], 0.55), (1.7, s[2], 0.75)), 0.15)

def guest_leaves():
    s = steps()
    return audible(mix(2.6, (0.0, s[2], 0.75), (0.45, s[5], 0.55), (0.9, s[1], 0.35), (1.45, lowpass(source('door_close'), 0.45), 0.6)), 0.15)

def repair_done():
    tap = source('wood_tap', 0.0, 0.3, 0.1)
    return mix(0.95, (0.0, tap, 0.9), (0.24, tap, 0.7), (0.52, resample(tap, 0.85), 1.0))

def seamless(buf, secs=1.0):
    """Turns a longer take into a loop: the tail crossfades into the head."""
    n = int(secs * SR); body = buf[:-n]; tail = buf[-n:]
    for i in range(n):
        u = i / n
        body[i] = body[i] * math.sin(u * math.pi / 2) + tail[i] * math.cos(u * math.pi / 2)
    return body

def sea_waves():
    return seamless(source('sea_waves', 0.0, 5.6), 0.8)

def tide_loop():
    return seamless(source('tide_loop', 0.0, 5.0), 0.8)

def undercroft_drone():
    # whole cycles in the loop length, so it joins without a seam
    n = SR * 4; out = [0.0] * n
    for f, a, beat, ph in [(55.0, 0.5, 0.25, 0.0), (110.0, 0.55, 0.5, 0.7), (164.75, 0.3, 0.75, 1.3),
                           (330.0, 0.35, 0.25, 2.1), (440.25, 0.12, 0.5, 0.4)]:
        for i in range(n):
            t = i / SR
            out[i] += a * math.sin(TAU * f * t + ph) * (0.7 + 0.3 * math.sin(TAU * beat * t + ph))
    return out


# -------- S3: places and music (docs/AUDIO_PLAN.md sections 3 and 5) --------
def gull_cry(r, f0=None, dur=None):
    dur = dur or r.uniform(0.28, 0.42); n = int(dur * SR); ph = 0.0; cry = []
    f0 = f0 or r.uniform(1500, 1800)
    for i in range(n):
        u = i / n
        f = f0 * (1 - 0.35 * u) + 120 * math.sin(TAU * 9 * u)
        ph += TAU * f / SR
        env = math.sin(math.pi * u) ** 0.6
        cry.append((math.sin(ph) + 0.35 * math.sin(2 * ph) + 0.15 * math.sin(3 * ph)) * env * 0.35)
    return cry

def gull_call(k):
    r = random.Random(60 + k)
    f0 = [1500, 1700, 1900, 1600, 1800][k % 5]
    return gull_cry(r, f0, r.uniform(0.45, 0.62))

def rain_indoor():
    n = SR * 4; z = noise(n, 51)
    for _ in range(3):
        z = lowpass(z, 0.18, loop=True)
    z = [v * 2.2 for v in z]
    r = random.Random(52)
    for _ in range(45):
        s = r.randrange(n); d = tone(r.uniform(900, 2200), 0.03, [(1, 1)], 120, attack=0.001)
        add(z, s, d, 0.10, wrap=True)
    return z

def clock_tick():
    out = [0.0] * (SR * 2)
    for at, f, seed in [(0.0, 2400, 61), (1.0, 1900, 62)]:
        n = int(0.06 * SR); w = noise(n, seed)
        body = [x * math.exp(-i / SR * 90) for i, x in enumerate(w)]
        add(out, int(at * SR), body, 0.8)
        add(out, int(at * SR), tone(f, 0.04, [(1, 1), (2.3, 0.3)], 80, attack=0.001), 0.5)
    return out

def _air(length, seed, a0, mod_cycles=2, depth=0.35):
    n = SR * length; z = lowpass(noise(n, seed), a0, loop=True)
    return [v * (1 - depth + depth * math.sin(TAU * mod_cycles * i / n)) * 2.2 for i, v in enumerate(z)]

def amb_town():
    z = _air(3, 71, 0.05, 2, 0.3); r = random.Random(72)
    for _ in range(4):
        s = r.randrange(len(z)); L = int(r.uniform(0.18, 0.32) * SR)
        w = lowpass(noise(L, 700 + r.randrange(999)), 0.15)
        w = [x * math.sin(math.pi * i / L) ** 2 for i, x in enumerate(w)]
        add(z, s, w, 0.6, wrap=True)
    return z

def wind_outdoor():
    return _air(3, 81, 0.04, 2, 0.45)

def snow_wind():
    n = SR * 3; z = lowpass(noise(n, 83), 0.16, loop=True); z = highpass(z, 0.02)
    return [v * (0.6 + 0.4 * math.sin(TAU * 2 * i / n)) * 2.6 for i, v in enumerate(z)]

def birds():
    out = [0.0] * (SR * 3); r = random.Random(84)
    for _ in range(5):
        start = r.uniform(0.1, 2.6); dur = r.uniform(0.05, 0.11); n = int(dur * SR)
        f0 = r.uniform(2200, 3600); ph = 0.0; cry = []
        for i in range(n):
            u = i / n; f = f0 * (1 + 0.25 * math.sin(math.pi * u)); ph += TAU * f / SR
            cry.append(math.sin(ph) * math.sin(math.pi * u))
        add(out, int(start * SR), cry, r.uniform(0.15, 0.3))
    return out

def town_voices():
    z = _air(3, 86, 0.07, 3, 0.25); r = random.Random(87)
    for _ in range(8):
        s = r.randrange(len(z)); L = int(r.uniform(0.2, 0.4) * SR)
        w = lowpass(noise(L, 900 + r.randrange(999)), 0.10)
        w = [x * math.sin(math.pi * i / L) ** 2 for i, x in enumerate(w)]
        add(z, s, w, 0.9, wrap=True)
    return z

def gulls_loop():
    out = lowpass(noise(SR * 3, 88), 0.04, loop=True); out = [v * 0.7 for v in out]
    r = random.Random(89)
    for at in (0.25, 1.55):
        add(out, int(at * SR), gull_cry(r), 0.9, wrap=True)
    return out

def large_room():
    n = SR * 3; z = lowpass(noise(n, 91), 0.035, loop=True); z = [v * 2.4 for v in z]
    return [a + 0.15 * math.sin(TAU * 55 * i / SR) * 0.2 for i, a in enumerate(z)]

def room_air():
    n = SR * 3; z = lowpass(noise(n, 93), 0.08, loop=True)
    return [v * 2.0 for v in z]

def kitchen_amb():
    out = [0.0] * (SR * 3); r = random.Random(94)
    for i in range(SR * 3):
        out[i] = 0.25 * math.sin(TAU * 100 * i / SR) + 0.15 * math.sin(TAU * 200 * i / SR + 0.3)
    for at in (0.4, 1.7, 2.4):
        add(out, int(at * SR), tone(r.uniform(1200, 1900), 0.25, [(1, 1), (2.7, 0.4)], 20, attack=0.001), 0.25)
    return out

def draught():
    n = SR * 3; z = lowpass(noise(n, 95), 0.10, loop=True); z = highpass(z, 0.02)
    return [v * (0.55 + 0.45 * math.sin(TAU * 3 * i / n)) * 2.2 for i, v in enumerate(z)]

def storm():
    z = rain_indoor()
    n = len(z); r = random.Random(96)
    rum = lowpass(noise(n, 97), 0.015, loop=True)
    z = [a + b * 3.0 for a, b in zip(z, rum)]
    add(z, int(1.6 * SR), tone(48, 1.2, [(1, 1), (1.5, 0.4)], 3, attack=0.2), 0.9, wrap=True)
    return z

def theme_phrase():
    beat = 1.0
    n = int(4.2 * SR); buf = [0.0] * n; t = 0.0
    for m, d in [(69, 1.0), (72, 0.5), (76, 0.5), (74, 1.0), (72, 1.0)]:
        add(buf, int(t * SR), tone(hz(m), d * beat * 2.2 + 1.0, PIANO, 2.2, inharm=0.0004), 0.5)
        t += d * beat
    return buf

def theme_reversed():
    fwd = theme_phrase(); rev = list(reversed(fwd))
    return seamless(rev + [0.0] * int(0.3 * SR), 0.6)

def lamp_light(i):
    scale = [0, 2, 3, 5, 7, 8, 10, 12, 14, 15, 17]
    base = 57 + scale[(i - 1) % len(scale)]
    out = [0.0] * int(0.9 * SR)
    add(out, 0, tone(hz(base), 0.85, [(1, 1), (2, 0.4), (3, 0.25), (4, 0.12)], 2.8, attack=0.02), 0.7)
    add(out, int(0.16 * SR), tone(hz(base + 7), 0.7, [(1, 1), (2, 0.35)], 3.5, attack=0.03), 0.45)
    return out

def voice_tones(k):
    base = [220.0, 233.1, 246.9][k % 3]; n = int(1.3 * SR); out = []
    for i in range(n):
        t = i / SR
        f = base * (1 + 0.03 * math.sin(TAU * 5 * t) + 0.01 * math.sin(TAU * 0.7 * t))
        s = sum(a * math.sin(TAU * f * h * t) for h, a in [(1, 1.0), (2, 0.6), (3, 0.4), (4, 0.3), (5, 0.2)])
        out.append(s * math.sin(math.pi * min(1.0, t / 1.3)) ** 0.7)
    return out

def memory_sweep(up):
    notes = [76, 81, 84, 88] if up else [88, 84, 81, 76]
    parts = [(k * 0.12, tone(hz(m), 1.0, [(1, 1), (2.01, 0.3)], 2.6, attack=0.2), 0.35) for k, m in enumerate(notes)]
    return echo(mix(1.6, *parts), 0.15, 0.3, 2, 0.2)

def breath(length, seed, echo_gain):
    n = int(length * SR); w = noise(n, seed); w = highpass(lowpass(w, 0.25), 0.04)
    out = []
    for i, v in enumerate(w):
        u = i / n
        env = math.sin(math.pi * u) ** 2 * (0.7 + 0.3 * math.sin(TAU * 1.3 * u))
        out.append(v * env)
    return echo(out, 0.19, echo_gain, 2, 0.2) if echo_gain > 0 else out

def floor_note():
    return echo(mix(2.5, (0.0, tone(hz(52), 2.3, [(1, 1), (2, 0.7), (3, 0.5), (4, 0.35), (5, 0.2), (6, 0.1)], 1.6, attack=0.004, inharm=0.0008), 1.0)), 0.21, 0.35, 2, 0.2)

def story_done():
    return mix(1.0, (0.0, tone(hz(72), 0.5, BOX, 4.5), 0.6), (0.22, tone(hz(67), 0.6, BOX, 3.5), 0.5))

def adrian_performance():
    out = mix(2.2, (0.0, piano(69, 1.6), 0.7), (0.45, piano(72, 1.4), 0.6), (0.9, piano(76, 1.6), 0.8))
    return echo(out, 0.19, 0.35, 2, 0.2)

def piano_detuned():
    return mix(2.2, (0.0, tone(hz(64) * 1.018, 2.0, PIANO, 1.5, inharm=0.002), 0.6),
               (0.02, tone(hz(67) * 0.988, 2.0, PIANO, 1.5, inharm=0.002), 0.5))

def stone_step(k, wet=False):
    r = random.Random(200 + k)
    n = int((0.34 if wet else 0.30) * SR); out = [0.0] * n
    add(out, 0, tone(r.uniform(70, 110), 0.16, [(1, 1), (2.1, 0.4), (3.4, 0.2)], 26, attack=0.002), 0.7)
    L = int(0.12 * SR); w = noise(L, 300 + k)
    w = [x * math.exp(-i / SR * 38) for i, x in enumerate(w)]
    w = highpass(lowpass(w, 0.5), 0.35)
    add(out, 0, w, 0.5)
    add(out, int(0.01 * SR), tone(r.uniform(1500, 2400), 0.04, [(1, 1)], 80, attack=0.001), 0.25)
    if wet:
        L = int(0.16 * SR); s = highpass(noise(L, 400 + k), 0.3)
        s = [x * math.sin(math.pi * i / L) ** 2 for i, x in enumerate(s)]
        add(out, int(0.03 * SR), s, 0.35)
    return out

def step_shingle(k):
    r = random.Random(500 + k); n = int(0.3 * SR); out = [0.0] * n
    z = noise(n, 550 + k); z = highpass(lowpass(z, 0.4), 0.25)
    z = [x * math.exp(-i / SR * 38) for i, x in enumerate(z)]
    for _ in range(8):
        s = r.randrange(int(0.15 * SR))
        add(out, s, tone(r.uniform(1800, 3400), 0.03, [(1, 1)], 120, attack=0.001), r.uniform(0.15, 0.3))
    return [a + z[i] * 0.35 for i, a in enumerate(out)]

def door_front():
    out = [0.0] * int(0.8 * SR)
    add(out, 0, source('door_latch', 0.05, 0.35, 0.05), 0.9)
    add(out, int(0.18 * SR), source('door_close')[:int(0.45 * SR)], 0.8)
    return out

def door_shop_bell():
    return mix(1.0, (0.0, tone(hz(88), 0.8, BOX, 6), 0.6), (0.11, tone(hz(93), 0.8, BOX, 7), 0.45))

def door_cellar():
    creak = resample(source('door_opens_itself', 0.0, 0.8), 0.75)
    return mix(0.9, (0.0, creak, 0.7), (0.5, tone(85, 0.35, [(1, 1), (2.2, 0.4)], 12, attack=0.002), 0.8))

def ledger_open():
    out = [0.0] * int(0.6 * SR)
    creak = lowpass(noise(int(0.4 * SR), 121), 0.08)
    creak = [x * math.sin(math.pi * i / len(creak)) ** 2 for i, x in enumerate(creak)]
    add(out, 0, creak, 0.8)
    paper = highpass(noise(int(0.2 * SR), 122), 0.4)
    add(out, int(0.28 * SR), paper, 0.4)
    return out

def page_turn():
    n = int(0.4 * SR); z = highpass(noise(n, 123), 0.35)
    return [v * math.sin(math.pi * i / n) ** 2 for i, v in enumerate(z)]

def sting():
    out = [0.0] * int(3.0 * SR)
    for m in (57, 58, 63, 64):
        add(out, 0, tone(hz(m), 3.0, [(1, 1), (2, 0.3)], 1.2, attack=0.5), 0.3)
    rb = reversed_bell(); add(out, 0, rb, 0.5)
    return lowpass(out, 0.5)

def fire():
    n = SR * 3; z = [0.0] * n; r = random.Random(11)
    for _ in range(110):
        s = r.randrange(n); d = [r.uniform(-1, 1) * math.exp(-i / SR * r.uniform(60, 200)) for i in range(int(0.05 * SR))]
        add(z, s, d, r.uniform(0.2, 0.9), wrap=True)
    base = lowpass(noise(n, 12), 0.05, loop=True)
    return [a + b * 2 for a, b in zip(z, base)]

def ferry_horn():
    n = int(2.4 * SR); out = []; ph1 = ph2 = 0.0
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.15) * min(1.0, (2.4 - t) / 0.5)
        ph1 += TAU * 110 / SR; ph2 += TAU * 138.6 / SR
        s1 = ((ph1 / TAU) % 1.0) * 2 - 1; s2 = ((ph2 / TAU) % 1.0) * 2 - 1
        brass = math.sin(3 * ph1) + math.sin(3 * ph2) + 0.7 * math.sin(4 * ph1) + 0.5 * math.sin(5 * ph2)
        out.append(((s1 + 0.7 * s2) * 0.3 + 0.3 * brass) * env)
    return lowpass(out, 0.55)

def harbour_bell(strikes=2):
    # a ship's bell: two strikes at low water, three at high water
    f = 523.25; parts = [(1, 1.0), (2.4, 0.5), (4.1, 0.3), (6.7, 0.15)]
    one = [0.0] * int(2.4 * SR)
    for k, a in parts:
        add(one, 0, tone(f * k, 2.4, [(1, a)], 1.9 + k * 0.4, attack=0.001), 1.0)
    out = [0.0] * int((2.55 + 0.45 * (strikes - 1)) * SR)
    for k in range(strikes):
        add(out, int(0.45 * k * SR), one, 0.8 - 0.1 * k)
    return out


# -------- 6d: request sounds --------
def knock():
    out = [0.0] * int(0.8 * SR)
    for i in range(3):
        t0 = i * 0.16
        add(out, int(t0 * SR), tone(196, 0.12, [(1, 0.8), (3.1, 0.7), (7.2, 0.45)], 55, attack=0.001), 0.9 - 0.1 * i)
        add(out, int(t0 * SR), highpass(noise(int(0.03 * SR), 301 + i), 0.6), 0.5)
    return out

def thank_you():
    out = [0.0] * int(0.7 * SR)
    add(out, 0, tone(hz(76), 0.35, [(1, 1.0), (2.0, 0.25)], 10, attack=0.004), 0.8)
    add(out, int(0.11 * SR), tone(hz(81), 0.45, [(1, 1.0), (2.0, 0.25)], 9, attack=0.004), 0.8)
    return out

def board_pin():
    out = [0.0] * int(0.25 * SR)
    add(out, 0, tone(hz(90), 0.12, [(1, 1.0), (3.0, 0.3)], 60, attack=0.001), 0.8)
    add(out, 0, highpass(noise(int(0.02 * SR), 310), 0.5), 0.6)
    return out

# -------- 6e: memory sounds --------
def lighthouse_turn():
    out = [0.0] * int(2.2 * SR)
    for k in range(3):
        t0 = k * 0.7
        add(out, int(t0 * SR), lowpass(tone(92, 0.6, [(1, 0.9), (2.7, 0.25)], 18, attack=0.05), 0.12), 0.55)
        add(out, int((t0 + 0.05) * SR), highpass(noise(int(0.18 * SR), 401 + k), 0.25), 0.18)
    return out

def dog_scratch():
    out = [0.0] * int(0.75 * SR)
    for k in range(4):
        t0 = 0.05 + k * 0.15
        add(out, int(t0 * SR), highpass(noise(int(0.07 * SR), 420 + k), 0.65), 0.5)
        add(out, int(t0 * SR), tone(130 - k * 8, 0.05, [(1, 0.5), (2.2, 0.2)], 40, attack=0.002), 0.3)
    return out

def applause_faint():
    out = [0.0] * int(2.0 * SR)
    rng = 77
    for k in range(22):
        rng = (rng * 1103515245 + 12345) & 0x7fffffff
        t0 = (rng / 0x7fffffff) * 1.55
        f = 700 + (rng % 900)
        add(out, int(t0 * SR), highpass(noise(int(0.035 * SR), 450 + k), 0.55), 0.16 + (k % 3) * 0.04)
        add(out, int(t0 * SR), tone(f, 0.03, [(1, 0.6)], 60, attack=0.001), 0.10)
    return out

def jobs():
    j = {'rain': rain, 'click': click, 'pickup': pickup, 'coin': coin, 'door': door, 'sting': sting, 'fire': fire,
         'ferry_horn': ferry_horn,
         'harbour_bell': harbour_bell, 'harbour_bell_high': lambda: harbour_bell(3),
         'reception_bell': reception_bell, 'bell_behind': bell_behind, 'clock_half_strike': clock_half_strike,
         'clock_one': clock_one, 'piano_note_far': piano_note_far, 'piano_starts': piano_starts,
         'cupboard_latch': cupboard_latch, 'dumbwaiter': dumbwaiter, 'well_breath': well_breath,
         'steps_below': steps_below, 'steps_other': steps_other, 'door_opens_itself': door_opens_itself,
         'cupboard_wrong': cupboard_wrong, 'corridor_shift': corridor_shift, 'lamp_out': lamp_out, 'ghost_appear': lambda: shimmer(True),
         'ghost_dissolve': lambda: shimmer(False), 'clue_noted': clue_noted, 'guest_arrives': guest_arrives,
         'guest_leaves': guest_leaves, 'repair_done': repair_done, 'sea_waves': sea_waves, 'tide_loop': tide_loop,
         'undercroft_drone': undercroft_drone,
         'rain_indoor': rain_indoor, 'clock_tick': clock_tick, 'amb_town': amb_town, 'wind_outdoor': wind_outdoor,
         'snow_wind': snow_wind, 'birds': birds, 'town_voices': town_voices, 'gulls_loop': gulls_loop,
         'large_room': large_room, 'room_air': room_air, 'kitchen_amb': kitchen_amb, 'draught': draught,
         'storm': storm, 'theme_reversed': theme_reversed, 'floor_note': floor_note, 'story_done': story_done,
         'adrian_performance': adrian_performance, 'piano_detuned': piano_detuned,
         'door_front': door_front, 'door_shop_bell': door_shop_bell, 'door_cellar': door_cellar,
         'ledger_open': ledger_open, 'page_turn': page_turn,
         'memory_enter': lambda: memory_sweep(True), 'memory_exit': lambda: memory_sweep(False),
         'knock': knock, 'thank_you': thank_you, 'board_pin': board_pin,
         'lighthouse_turn': lighthouse_turn, 'dog_scratch': dog_scratch, 'applause_faint': applause_faint,
         'long_breath': lambda: breath(2.2, 111, 0.0), 'cave_breath': lambda: breath(2.2, 112, 0.35)}
    for i, name in enumerate(STEPS):
        j[name] = lambda i=i: steps()[i]
    for i in range(11):
        j['lamp_light_%d' % (i + 1)] = lambda i=i: lamp_light(i + 1)
    for i in range(3):
        j['voice_tones_%d' % (i + 1)] = lambda i=i: voice_tones(i)
    for i in range(5):
        j['gull_call_%d' % (i + 1)] = lambda i=i: gull_call(i)
    for i in range(6):
        j['step_stone_%d' % (i + 1)] = lambda i=i: stone_step(i)
        j['step_wet_stone_%d' % (i + 1)] = lambda i=i: stone_step(i, True)
        j['step_shingle_%d' % (i + 1)] = lambda i=i: step_shingle(i)
    return j

def main():
    # python3 tools/gen_audio.py [name ...] writes only the named files
    for name, fn in jobs().items():
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            write_ogg(name, fn())
            print('wrote', name)

if __name__ == '__main__':
    main()
