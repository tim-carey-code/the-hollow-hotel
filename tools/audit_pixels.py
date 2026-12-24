#!/usr/bin/env python3
"""Pixel-level layout analysis for the UI/UX audit screenshots (no PIL: manual PNG decode).

For each audit_<w>x<h>_<state>.png it computes, in viewport pixels:
  - content rect (letterbox detection vs the page background sampled at the corners)
  - implied integer scale factor (content_w/640) and margins
  - near-black coverage inside the content rect (blank-render detector)
  - for specific states, targeted probes (title center button, dialogue panel band,
    request-board rect, HUD overlap zones)

Outputs JSON to stdout. Run from the repo root of the audit copy.
"""
import json, struct, sys, zlib
from pathlib import Path
import numpy as np

def decode_png(path):
    data = Path(path).read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n', path
    pos, w, h, bitd, ctype = 8, 0, 0, 0, 0
    idat = bytearray()
    while pos < len(data):
        ln = struct.unpack('>I', data[pos:pos+4])[0]
        typ = data[pos+4:pos+8]
        chunk = data[pos+8:pos+8+ln]
        if typ == b'IHDR':
            w, h, bitd, ctype = struct.unpack('>IIBB', chunk[:10])
        elif typ == b'IDAT':
            idat.extend(chunk)
        pos += 12 + ln
    assert bitd == 8 and ctype in (2, 6), f'{path}: bitd={bitd} ctype={ctype}'
    raw = zlib.decompress(bytes(idat))
    nch = 3 if ctype == 2 else 4
    stride = w * nch
    out = np.empty((h, stride), dtype=np.uint8)
    prev = np.zeros(stride, dtype=np.uint8)
    p = 0
    for y in range(h):
        f = raw[p]; p += 1
        line = np.frombuffer(raw, dtype=np.uint8, count=stride, offset=p).copy(); p += stride
        if f == 0:
            pass
        elif f == 1:
            for i in range(nch, stride):
                line[i] = (int(line[i]) + int(line[i-nch])) & 0xFF
        elif f == 2:
            line = (line.astype(np.int32) + prev.astype(np.int32)).astype(np.uint8)
        elif f == 3:
            for i in range(stride):
                a = int(line[i-nch]) if i >= nch else 0
                line[i] = (int(line[i]) + (a + int(prev[i])) // 2) & 0xFF
        elif f == 4:
            for i in range(stride):
                a = int(line[i-nch]) if i >= nch else 0
                b = int(prev[i])
                c = int(prev[i-nch]) if i >= nch else 0
                pp = a + b - c
                pa, pb, pc = abs(pp-a), abs(pp-b), abs(pp-c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                line[i] = (int(line[i]) + pr) & 0xFF
        else:
            raise ValueError(f'filter {f}')
        out[y] = line
        prev = line
    img = out.reshape(h, w, nch)
    return img[:, :, :3]  # drop alpha; page bg is opaque where it matters

def content_rect(img):
    """Bounding box of the game content: letterbox bars are the page's pure black."""
    nonblack = img.astype(np.int16).sum(axis=2) > 12
    ys, xs = np.where(nonblack)
    if len(xs) == 0:
        return None
    return int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())

def near_black_frac(img, rect, thresh=18):
    x0, y0, x1, y1 = rect
    sub = img[y0:y1+1, x0:x1+1].astype(np.int16)
    return float((sub.sum(axis=2) < thresh * 3).mean())

def title_center_button(img, rect):
    """Which button band holds the exact viewport center? Buttons: bg #394452/#624052, focus ring #F4C77D.
    Standard title buttons are 320 design px wide; the demoted Import button is 190 design px wide."""
    x0, y0, x1, y1 = rect
    scale = (y1 - y0 + 1) / 360.0
    cx, cy = (img.shape[1] // 2, img.shape[0] // 2)
    btn = ((np.abs(img[:, :, 0].astype(np.int16) - 57) < 14) & (np.abs(img[:, :, 1].astype(np.int16) - 68) < 14) &
           (np.abs(img[:, :, 2].astype(np.int16) - 82) < 14))
    btn |= ((np.abs(img[:, :, 0].astype(np.int16) - 98) < 14) & (np.abs(img[:, :, 1].astype(np.int16) - 64) < 14) &
            (np.abs(img[:, :, 2].astype(np.int16) - 82) < 14))
    sub = btn[y0:y1+1, x0:x1+1]
    rows = sub.sum(axis=1) >= max(8, int(60 * scale))
    bands = []
    inb, start = False, 0
    for i, v in enumerate(rows):
        if v and not inb: inb, start = True, i
        elif not v and inb: inb = False; bands.append((start, i - 1))
    if inb: bands.append((start, len(rows) - 1))
    bands = [(a, b) for a, b in bands if b - a >= 4]
    info = []
    for a, b in bands:
        cols = np.where(sub[a:b+1].any(axis=0))[0]
        wpx = int(cols.max() - cols.min() + 1) if len(cols) else 0
        info.append((y0 + a, y0 + b, wpx))
    hit = next(((a, b, w) for a, b, w in info if a <= cy <= b), None)
    hit_wd = round(hit[2] / scale, 1) if hit else None
    # focus ring: bright #F4C77D pixels in a thin frame near a band
    ring = ((np.abs(img[:, :, 0].astype(np.int16) - 244) < 26) & (np.abs(img[:, :, 1].astype(np.int16) - 199) < 26) &
            (np.abs(img[:, :, 2].astype(np.int16) - 125) < 26))
    ring_col = ring[:, cx]
    ring_band = next(((a, b) for a, b, _w in info if ring_col[a:b+1].any()), None)
    return {'center_y': cy, 'button_bands': info, 'center_hits_button': hit is not None,
            'center_on_import': bool(hit and hit_wd is not None and hit_wd < 240.0),
            'center_band_width_design': hit_wd, 'focused_button_band': ring_band}

def panel_band(img, rect, design_h_frac_top=0.45):
    """Detect a wide dark-wood/frame panel occupying the lower part of the content rect (dialogue box)."""
    x0, y0, x1, y1 = rect
    cw, ch = x1 - x0 + 1, y1 - y0 + 1
    top = y0 + int(ch * design_h_frac_top)
    sub = img[top:y1+1, x0:x1+1].astype(np.int16)
    # frame/panel = dark, brownish or desaturated dark pixels, not near-black and not cream text
    dark = (sub.sum(axis=2) < 200 * 3) & (sub.sum(axis=2) > 25 * 3)
    return float(dark.mean())

def right_panel(img, rect):
    """Request board: frame panel in the top-right of the content rect."""
    x0, y0, x1, y1 = rect
    cw, ch = x1 - x0 + 1, y1 - y0 + 1
    sub = img[y0 + int(ch * 0.15):y0 + int(ch * 0.9), x1 - int(cw * 0.4):x1+1].astype(np.int16)
    dark = (sub.sum(axis=2) < 200 * 3) & (sub.sum(axis=2) > 25 * 3)
    return float(dark.mean())

def hud_overlap(img, rect):
    """Prompt (left, y~320/360) vs carry (right, x>456/640, y~322/360) text collision in design space."""
    x0, y0, x1, y1 = rect
    sx = (x1 - x0 + 1) / 640.0
    ytop = y0 + int(318 * (y1 - y0 + 1) / 360.0)
    ybot = y0 + int(340 * (y1 - y0 + 1) / 360.0)
    xl, xr = x0 + int(8 * sx), x0 + int(452 * sx)
    xm = x0 + int(456 * sx)
    cream = lambda a, b: ((img[ytop:ybot, a:b, 0].astype(np.int16) > 150) & (img[ytop:ybot, a:b, 1].astype(np.int16) > 130)).any(axis=0)
    left_has = cream(xl, xr).mean() if xr > xl else 0.0
    right_has = cream(xm, x1).mean() if x1 > xm else 0.0
    return {'prompt_zone_text_cols': float(left_has), 'carry_zone_text_cols': float(right_has)}

def expected_content_rect(w, h):
    """Fractional scaling with aspect keep: the 640x360 canvas fits inside the window, centred."""
    s = min(w / 640.0, h / 360.0)
    cw, ch = 640.0 * s, 360.0 * s
    left, top = (w - cw) / 2.0, (h - ch) / 2.0
    return (left, top, left + cw - 1.0, top + ch - 1.0), s

def layout_check(img, rect):
    (ex0, ey0, ex1, ey1), s = expected_content_rect(img.shape[1], img.shape[0])
    tol = 2.5
    errs = []
    for name, actual, expected in [('left', rect[0], ex0), ('top', rect[1], ey0),
                                   ('right', rect[2], ex1), ('bottom', rect[3], ey1)]:
        if abs(actual - expected) > tol:
            errs.append(f'{name} {actual:.1f} != {expected:.1f}')
    result = {'expected_content_rect': [round(ex0, 1), round(ey0, 1), round(ex1, 1), round(ey1, 1)],
              'expected_scale': round(s, 3), 'layout_ok': not errs, 'layout_errors': errs}
    return result

def analyze(path):
    img = decode_png(path)
    rect = content_rect(img)
    if rect is None:
        return {'blank': True, 'layout_ok': False, 'layout_errors': ['blank image']}
    x0, y0, x1, y1 = rect
    r = {'size': [img.shape[1], img.shape[0]], 'content_rect': rect,
         'scale': round((x1 - x0 + 1) / 640.0, 3), 'scale_y': round((y1 - y0 + 1) / 360.0, 3),
         'margins': [x0, y0, img.shape[1] - 1 - x1, img.shape[0] - 1 - y1],
         'near_black': round(near_black_frac(img, rect), 4)}
    r.update(layout_check(img, rect))
    if r['near_black'] > 0.07:
        r['layout_ok'] = False
        r['layout_errors'].append(f"near-black {r['near_black']:.3f} > 0.07")
    name = Path(path).stem  # audit_<w>x<h>_<state>
    state = name.rsplit('_', 1)[1]
    if state == 'title':
        r['title'] = title_center_button(img, rect)
        if r['title']['center_hits_button']:
            r['layout_ok'] = False
            r['layout_errors'].append('title centre lands on a button')
        if r['title'].get('center_on_import'):
            r['layout_ok'] = False
            r['layout_errors'].append('Import button sits at the viewport centre')
    elif state in ('dialog', 'ledger'):
        r['lower_panel_frac'] = round(panel_band(img, rect), 3)
    elif state == 'board':
        r['right_panel_frac'] = round(right_panel(img, rect), 3)
    elif state == 'hud':
        r['hud'] = hud_overlap(img, rect)
    return r

def check_report(failures):
    """The pixel pass is only evidence for the current audit if its run report is complete and clean."""
    report_path = Path('build/shots/audit_report.json')
    if not report_path.exists():
        failures.append('missing build/shots/audit_report.json: no current-run ui_audit evidence')
        return
    try:
        report = json.loads(report_path.read_text())
    except Exception as e:
        failures.append(f'unreadable audit_report.json: {str(e)[:120]}')
        return
    if not isinstance(report, dict):
        failures.append('audit_report.json is not an object')
        return
    if report.get('errors'):
        failures.append('audit report recorded errors: ' + str(report['errors'])[:160])
    entries = report.get('sizes')
    by_size = {}
    if isinstance(entries, list):
        for e in entries:
            if isinstance(e, dict) and isinstance(e.get('size'), str):
                by_size[e['size']] = e
    for size in ('800x600', '1024x600', '1280x720', '1920x1080', '844x390'):
        e = by_size.get(size)
        if e is None:
            failures.append(f'audit report is missing viewport {size}')
            continue
        if e.get('error'):
            failures.append(f'audit report failed {size}: {str(e["error"])[:160]}')
        if e.get('console_errors'):
            failures.append(f'audit report recorded console errors for {size}: ' + '; '.join(map(str, e['console_errors']))[:160])
        states = e.get('states') if isinstance(e.get('states'), dict) else {}
        wanted = ('title', 'dialog', 'hud', 'scroll', 'ledger', 'board', 'menu', 'settings')
        absent = [s for s in wanted if s not in states]
        if absent:
            failures.append(f'audit report {size} is incomplete: missing states ' + ', '.join(absent))

def main():
    shots = sorted(Path('build/shots').glob('audit_*_*.png'))
    out = {}
    failures = []
    expected = {f'audit_{size}_{state}.png'
                for size in ('800x600', '1024x600', '1280x720', '1920x1080', '844x390')
                for state in ('title', 'dialog', 'hud', 'scroll', 'ledger', 'board', 'menu', 'settings')}
    check_report(failures)
    present = {p.name for p in shots}
    missing = sorted(expected - present)
    if missing:
        failures.append(f'missing {len(missing)} expected screenshot(s): ' + ', '.join(missing[:8]) +
                        (' ...' if len(missing) > 8 else ''))
    for p in shots:
        if p.stem.endswith('FAIL'):
            continue
        try:
            out[p.name] = analyze(p)
        except Exception as e:
            out[p.name] = {'error': str(e)[:200], 'layout_ok': False, 'layout_errors': [str(e)[:200]]}
        entry = out[p.name]
        if entry.get('error') or not entry.get('layout_ok', False):
            failures.append(p.name + ': ' + ('; '.join(entry.get('layout_errors', [])) or str(entry.get('error', 'not ok'))))
    Path('build/shots/pixels.json').write_text(json.dumps(out, indent=1))
    print(json.dumps(out, indent=1))
    if failures:
        print('pixel layout check FAILED:\n  ' + '\n  '.join(failures), file=sys.stderr)
        sys.exit(1)
    print(f'pixel layout check: {len(out)} screenshots, fractional fill OK', file=sys.stderr)

if __name__ == '__main__':
    main()
