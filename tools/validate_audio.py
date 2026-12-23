#!/usr/bin/env python3
"""Checks every shipped sound: format, loudness, true peak, clean endings, loop seams, midrange, budgets, manifest.
Run: python3 tools/validate_audio.py   (needs ffmpeg and numpy). Targets: docs/AUDIO_PLAN.md section 7."""
import json, os, subprocess, sys
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from gen_audio import LOOPS, MUSIC, OUT, loudness, target

ROOT = os.path.join(os.path.dirname(__file__), '..')
TOTAL_BYTES = 3_000_000
DECODED_BYTES = 96_000_000           # the web player keeps two float channels at 48 kHz
BACKGROUND_SECONDS = 20
MIDRANGE = 0.30                      # share of energy above 300 Hz a captioned sound needs on small speakers
def decode(path):
    info = json.loads(subprocess.run(['ffprobe', '-v', 'error', '-show_streams', '-of', 'json', path],
                                     capture_output=True, check=True).stdout)['streams'][0]
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return info, np.frombuffer(raw, dtype=np.float32).astype(float)


def main():
    bad = []
    data = json.load(open(os.path.join(ROOT, 'data/audio.json'), encoding='utf-8'))
    manifest = open(os.path.join(ROOT, 'assets/ASSETS.md'), encoding='utf-8').read()
    music = {m['file'] for m in data['music'].values() if not m.get('pending')}
    ambience = {m['file'] for m in data['ambience'].values()}
    effects = {f for s in data['sounds'].values() for f in s['files']}
    if missing_music := MUSIC.keys() - music:
        bad.append('missing or pending S3 music: ' + ', '.join(sorted(missing_music)))
    captioned = {f for s in data['sounds'].values() if s.get('caption') for f in s['files']}
    listed = music | ambience | effects
    decoded = {}
    encoded = {}
    size = 0
    for fn in sorted(os.listdir(OUT)):
        if not fn.endswith('.ogg'):
            continue
        name, path = fn[:-4], os.path.join(OUT, fn)
        fail = lambda why, n=name: bad.append(f'{n}: {why}')
        encoded[name] = os.path.getsize(path)
        size += encoded[name]
        info, x = decode(path)
        sr = int(info['sample_rate'])
        if info['codec_name'] != 'vorbis' or info['channels'] != 1:
            fail(f"must be mono Ogg Vorbis, is {info['codec_name']} with {info['channels']} channels")
            continue
        seconds = len(x) / sr
        decoded[name] = seconds * 48000 * 2 * 4
        if name in ambience and seconds > BACKGROUND_SECONDS:
            fail(f'{seconds:.2f} s background exceeds {BACKGROUND_SECONDS} s')
        if name not in listed:
            fail('not used in data/audio.json')
        if f'`{name}`' not in manifest and f'{name}.ogg' not in manifest:
            fail('no row in assets/ASSETS.md')
        lufs, peak = loudness(path, name)
        if peak > -1.0:
            fail(f'true peak {peak} dBTP is over -1')
        if lufs > target(name) + 1.0 or (lufs < target(name) - 1.5 and peak < -2.5):
            fail(f'{lufs} LUFS, target {target(name)}')   # quieter is fine when the peak leaves no room
        if name in LOOPS:
            step, inner = abs(x[0] - x[-1]), np.abs(np.diff(x))
            if step > max(inner.max(), 0.01):
                fail(f'loop seam jumps {step:.3f}, more than any step inside ({inner.max():.3f})')
        elif np.abs(x[-int(0.002 * sr):]).max() > 0.02 * np.abs(x).max():
            fail('cut off: it does not end in silence')
        power = np.abs(np.fft.rfft(x)) ** 2
        mid = power[np.fft.rfftfreq(len(x), 1 / sr) > 300].sum() / power.sum()
        if name in captioned and mid < MIDRANGE:
            fail(f'only {mid:.0%} of its energy is above 300 Hz')
    missing = listed - decoded.keys()
    if missing:
        bad.append('missing files: ' + ', '.join(sorted(missing)))
    # Worst case: two music streams (crossfade or night bed plus unease), every cached background, and eight
    # effect voices (Voices.COUNT); finished effects are released back to the browser.
    held = sum(sorted((v for k, v in decoded.items() if k in music), reverse=True)[:2]) \
        + sum(v for k, v in decoded.items() if k in ambience) \
        + sum(sorted((v for k, v in decoded.items() if k in effects), reverse=True)[:8])
    if size > TOTAL_BYTES:
        bad.append(f'{size:,} bytes of audio is over the {TOTAL_BYTES:,} budget')
    if held > DECODED_BYTES:
        bad.append(f'{held / 1e6:.0f} MB decoded at once is over the {DECODED_BYTES / 1e6:.0f} MB budget')
    for b in bad:
        print('audio validation:', b)
    print(f"audio validation: {'FAIL' if bad else 'OK'}, {len(decoded)} files, {size / 1e6:.2f} MB, {held / 1e6:.0f} MB decoded at worst")
    print('audio allocation: ' + ', '.join(f'{label} {sum(encoded.get(f, 0) for f in files):,} bytes'
          for label, files in [('music', music), ('ambience', ambience), ('effects', effects)]))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
