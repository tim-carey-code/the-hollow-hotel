"""Bootstrap Aseprite sources for the Phase 6b cast from tools/cast/<id>.py (see tools/cast_lib.py).

Usage: python3 tools/draw_cast.py <id> [<id> ...] [--force] [--preview-only]
Writes art_src/characters/<id>.aseprite and art_src/portraits/<id>.aseprite (INDEXED, project palette),
exports them (tools/export_art.py), and writes /tmp/cast_<id>.png: 16 frames at 3x, the portrait, and the
black down-idle silhouette. Existing sources are never overwritten without --force (Tim edits them by hand).
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(__file__)))
import cast_lib as L


def main():
    force = '--force' in sys.argv
    pv_only = '--preview-only' in sys.argv
    ids = [a for a in sys.argv[1:] if not a.startswith('--')]
    for cid in ids:
        mod = L.load(cid)
        frames = L.derive_frames(mod)
        pc = L.Canvas(64, 64)
        if hasattr(mod, 'portrait'):
            mod.portrait(pc)
        L.preview(frames, pc, '/tmp/cast_%s.png' % cid, mod)
        if pv_only:
            print('preview', cid)
            continue
        cpath = os.path.join(L.ROOT, 'art_src', 'characters', cid + '.aseprite')
        ppath = os.path.join(L.ROOT, 'art_src', 'portraits', cid + '.aseprite')
        os.makedirs(os.path.dirname(cpath), exist_ok=True)
        os.makedirs(os.path.dirname(ppath), exist_ok=True)
        todo = [(cpath, lambda: L.write_character(frames, cpath))]
        if hasattr(mod, 'portrait'):
            todo.append((ppath, lambda: L.write_portrait(pc, ppath)))
        for path, fn in todo:
            if os.path.exists(path) and not force:
                print('skip', os.path.relpath(path, L.ROOT), '(exists; --force to redraw)')
            else:
                fn()
                print('drew', os.path.relpath(path, L.ROOT))
        subprocess.run([sys.executable, os.path.join(L.ROOT, 'tools', 'export_art.py')], check=True, capture_output=True)


if __name__ == '__main__':
    main()
