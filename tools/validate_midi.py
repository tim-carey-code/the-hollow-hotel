"""Validate the MIDI score drafts before they go to Reaper.
Run: python3 tools/validate_midi.py

Stdlib only. Checks the waltz drafts are true 3/4 (both unfinished and completed),
the other drafted cues are 4/4, and every draft parses and contains notes.
night_unease.mid is not drafted yet; once added it is checked as 4/4."""
import glob
import os
import struct
import sys

ROOT = os.path.join(os.path.dirname(__file__), '..')
MIDI_DIR = os.path.join(ROOT, 'art_src', 'audio', 'midi')
WALTZ = {'waltz', 'waltz_complete'}
FOUR_FOUR = {'theme', 'hotel_day', 'night_base', 'memory', 'night_unease'}
PPQ = 480


def read_varint(data, offset):
    value = 0
    for _ in range(4):
        if offset >= len(data):
            raise ValueError('truncated variable-length quantity')
        byte = data[offset]
        offset += 1
        value = (value << 7) | (byte & 0x7F)
        if not byte & 0x80:
            return value, offset
    raise ValueError('variable-length quantity too long')


def parse(path):
    data = open(path, 'rb').read()
    if data[:4] != b'MThd' or len(data) < 14:
        raise ValueError('missing MThd header')
    header_len = struct.unpack('>I', data[4:8])[0]
    if header_len < 6 or 8 + header_len > len(data):
        raise ValueError('bad MThd length')
    fmt, tracks, division = struct.unpack('>HHH', data[8:14])
    if fmt not in (0, 1) or tracks == 0:
        raise ValueError('unsupported MIDI format')
    if division & 0x8000 or division != PPQ:
        raise ValueError('expected %d ticks per quarter note' % PPQ)
    offset = 8 + header_len
    time_sigs = []
    note_ons = 0
    ticks = 0
    for _ in range(tracks):
        if data[offset:offset + 4] != b'MTrk':
            raise ValueError('missing MTrk chunk')
        length = struct.unpack('>I', data[offset + 4:offset + 8])[0]
        end = offset + 8 + length
        if end > len(data):
            raise ValueError('truncated MTrk chunk')
        pos = offset + 8
        status = None
        while pos < end:
            delta, pos = read_varint(data, pos)
            ticks += delta
            if pos >= end:
                raise ValueError('truncated event')
            byte = data[pos]
            if byte == 0xFF:
                pos += 1
                if pos >= end:
                    raise ValueError('truncated meta event')
                kind = data[pos]
                length, pos = read_varint(data, pos + 1)
                payload = data[pos:pos + length]
                pos += length
                if len(payload) != length:
                    raise ValueError('truncated meta payload')
                if kind == 0x58:
                    if length != 4:
                        raise ValueError('bad time-signature event')
                    numerator, denominator = payload[0], 1 << payload[1]
                    time_sigs.append((numerator, denominator))
                if kind == 0x2F:
                    break
                status = None
            elif byte in (0xF0, 0xF7):
                pos += 1
                length, pos = read_varint(data, pos)
                pos += length
                if pos > end:
                    raise ValueError('truncated sysex event')
                status = None
            else:
                if byte & 0x80:
                    status = byte
                    pos += 1
                if status is None or not (0x80 <= status <= 0xEF):
                    raise ValueError('missing running status')
                high = status >> 4
                size = 1 if high in (0xC, 0xD) else 2
                if pos + size > end:
                    raise ValueError('truncated channel event')
                if high == 0x9 and data[pos + 1] != 0:
                    note_ons += 1
                pos += size
        offset = end
    if note_ons == 0:
        raise ValueError('no notes')
    return time_sigs, note_ons


def main():
    problems = []
    paths = sorted(glob.glob(os.path.join(MIDI_DIR, '*.mid')))
    names = {os.path.basename(p)[:-4] for p in paths}
    for missing in sorted(WALTZ - names):
        problems.append('missing waltz draft: %s.mid' % missing)
    for path in paths:
        name = os.path.basename(path)[:-4]
        try:
            time_sigs, notes = parse(path)
        except Exception as err:
            problems.append('%s.mid: %s' % (name, err))
            continue
        if name in WALTZ:
            if not time_sigs or any(sig != (3, 4) for sig in time_sigs):
                problems.append('%s.mid is not 3/4: %s' % (name, time_sigs))
        elif name in FOUR_FOUR:
            if not time_sigs or any(sig != (4, 4) for sig in time_sigs):
                problems.append('%s.mid is not 4/4: %s' % (name, time_sigs))
        else:
            problems.append('unexpected MIDI draft: %s.mid' % name)
    if problems:
        for problem in problems:
            print('FAIL: ' + problem)
        return 1
    note = ' (night_unease.mid not drafted yet)' if 'night_unease' not in names else ''
    print('MIDI drafts: OK, %d files, waltz and waltz_complete in 3/4%s' % (len(paths), note))
    return 0


if __name__ == '__main__':
    sys.exit(main())
