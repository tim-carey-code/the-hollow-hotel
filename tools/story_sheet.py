"""Check the 6d guest data and write its review sheet, docs/PHASE6D_DIALOGUE.md.

python3 tools/story_sheet.py           check, then rewrite the sheet
python3 tools/story_sheet.py --check   check only; also fails if the sheet is out of date

Lines live in data/guests.json and data/dialogue_f_stories.json. Edit those, never the sheet.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEET = os.path.join(ROOT, 'docs', 'PHASE6D_DIALOGUE.md')
KINDS = ('fetch', 'find', 'wake', 'post', 'recommend', 'meet')
ASK_AT = ('checkin', '16:00', '19:00')
HOTEL_MAPS = ('lobby', 'hall', 'ballroom', 'library', 'kitchen', 'courtyard', 'west')
MAX_LINE, MAX_NODE = 240, 450   # what the dialogue box holds without scrolling
REGULARS = ('harold_pike', 'margaret_soames', 'oswin_tate', 'clara_dunn')


def load(name):
    with open(os.path.join(ROOT, 'data', name), encoding='utf-8') as f:
        return json.load(f)


D, NODES, BASE = load('guests.json'), load('dialogue_f_stories.json'), load('content.json')
G, R, STORIES = D['guests'], D['requests'], D['stories']
ITEMS = {**BASE['items'], **D['items'], **{k: v['name'] for k, v in BASE['finds'].items()}}


def flat(entries):
    for e in entries:
        yield from (e if isinstance(e, list) else [e])


def sets_of(gid):
    """Every request set a guest can arrive with."""
    out = list(G.get(gid, D['candidates'].get(gid, {})).get('stays', []))
    for v in STORIES.get(gid, {}).get('visits', []):
        out.append(v['requests'])
        if 'not_ready_requests' in v:
            out.append(v['not_ready_requests'])
    return out


def indoors(rid, own_wings):
    """Can this be done on the Long Night (no boat, town and stall shut, nothing restored but the guest's own wing)?"""
    r = R[rid]
    wing = r.get('when', {}).get('wing')
    if (wing and wing not in own_wings) or r['kind'] == 'post' or r.get('needs_boat'):
        return False
    if r['kind'] in ('find', 'meet') and r['map'] not in HOTEL_MAPS and not r['map'].startswith('room_'):
        return False
    if r.get('item') in ('pastry', 'packed_lunch'):
        return 'kitchen' in own_wings
    return r.get('item') not in ('sheet_music', 'fish') and r.get('item') not in BASE['finds']


# ---------- checks ----------

def check():
    bad = []

    def need(ok, msg):
        if not ok:
            bad.append(msg)

    used = set()
    for gid in list(G) + list(D['candidates']):
        for st in sets_of(gid):
            need(1 <= len(st) <= 3, f'{gid}: a set needs 1-3 requests')
            for rid in flat(st):
                used.add(rid)
                need(rid in R, f'{gid}: unknown request {rid}')
                need(R.get(rid, {}).get('guest') == gid, f'{gid}: {rid} belongs to someone else')
    for rid, r in R.items():
        k = r['kind']
        need(rid in used, f'{rid}: never asked')
        need(k in KINDS, f'{rid}: unknown kind {k}')
        need(r['at'] in ASK_AT, f'{rid}: asked at {r["at"]}')
        need('thanks' in r or 'scene' in r or k == 'recommend', f'{rid}: no thank-you')
        need('missed' in r or k in ('fetch', 'find'), f'{rid}: no line for a miss')
        need('item' not in r or r['item'] in ITEMS, f'{rid}: unknown item')
        if k == 'fetch':
            need(r['item'] in D['sources'], f'{rid}: nowhere to get {r["item"]}')
        if k == 'find':
            need('item' in r or r.get('look'), f'{rid}: nothing to pick up or look at')
            need('look_text' in r or not r.get('look'), f'{rid}: no text for looking')
        if k in ('find', 'meet'):
            need('what' in r and 'where' in r and 'map' in r and ('pos' in r or 'prop' in r), f'{rid}: no authored spot')
        if k in ('meet', 'recommend'):
            need('to' in r, f'{rid}: never closes')
        if k == 'recommend':
            need(len(r['options']) == 4 and sum(o.get('right', False) for o in r['options']) == 1, f'{rid}: needs 4 answers, 1 right')
    for gid, g in G.items():
        need(g['greetings'] or gid in STORIES, f'{gid}: no greeting')
        wings = [x['when']['wing'] for x in D['rumours'] if gid in x['unlocks'] and 'wing' in x['when']]
        if g['stays']:
            need(any(any(indoors(x, wings) for x in flat([e])) for st in g['stays'] for e in st), f'{gid}: nothing to ask for on the Long Night')
        need(sum(gid in x['unlocks'] for x in D['rumours']) == (g['from'] == 'rumour'), f'{gid}: must come from exactly one rumour')
    linked = {n['next'] for n in NODES.values() if n.get('next')}
    for sid, st in STORIES.items():
        need(len(st['visits']) == 3, f'{sid}: three visits')
        for v in st['visits']:
            need(v['key'] in v['requests'], f'{sid}: key {v["key"]} is not asked')
            linked |= {v[k] for k in ('leave', 'again', 'room_ready', 'room_not_ready') if k in v}
        linked |= {x['scene'] for x in st.get('extra', [])} | set(st.get('afterwards', {}).get('talk', []))
    linked |= {r['scene'] for r in R.values() if 'scene' in r}
    for nid in linked:
        need(nid in NODES, f'missing scene {nid}')
    names = {g['name'] for g in G.values()} | set(BASE['portraits']) | {''}
    for nid, n in NODES.items():
        need(nid in linked or '_gift_' in nid, f'{nid}: nothing leads here')
        need(n['speaker'] in names, f'{nid}: unknown speaker {n["speaker"]}')
        need(len(n['text']) <= MAX_NODE, f'{nid}: too long')
    for item in D['giftable']:
        need(item in ITEMS, f'giftable: unknown item {item}')
    for where, text in all_lines():
        need(not re.search('[\u2013\u2014]', text), f'{where}: dash')
        need(where in NODES or len(text) <= MAX_LINE, f'{where}: {len(text)} characters')
    return bad


def all_lines():
    for gid, g in G.items():
        for i, t in enumerate(g['greetings']):
            yield f'{gid} greeting {i + 1}', t
        for k in ('luggage_line', 'room_line', 'farewell'):
            yield f'{gid} {k}', g[k]
    for rid, r in R.items():
        for k in ('ask', 'thanks', 'missed', 'look_text'):
            if k in r:
                yield f'{rid} {k}', r[k]
        for o in r.get('options', []):
            yield f'{rid} answer', o['text']
            yield f'{rid} reply', o['reply']
    for x in D['rumours']:
        for t in [x['line']] if 'line' in x else x['by_choice'].values():
            yield f'rumour {x["id"]}', t
    for sid, st in STORIES.items():
        for i, v in enumerate(st['visits'], 1):
            for k in ('greeting', 'greeting_again'):
                yield f'{sid} visit {i} {k}', v[k]
    for nid, n in NODES.items():
        yield nid, n['text']


# ---------- the sheet ----------

def cap(t):
    return t[:1].upper() + t[1:]


def label(r):
    k = r['kind']
    if k == 'wake':
        return 'Wake-up call'
    if k == 'post':
        return 'A letter to post'
    if k == 'fetch':
        return cap(ITEMS[r['item']])
    return {'find': 'Find: ', 'recommend': 'Advice: ', 'meet': 'Join them: '}[k] + r['what'][:1].lower() + r['what'][1:]


def quote(t):
    return f'"{t}"' if t else '-'


def table(rids):
    out = ['| Request | They ask | When it\'s done | If it\'s missed |', '|---|---|---|---|']
    for rid in rids:
        r = R[rid]
        done = quote(r['thanks']) if 'thanks' in r else ('The bench scene, below' if 'scene' in r else 'See the answers below')
        if 'look_text' in r:
            done = f'*{r["look_text"]}*<br>Then: {done}'
        out.append(f'| **{label(r)}**<br>`{rid}` | {quote(r["ask"])} | {done} | {quote(r.get("missed"))} |')
    out.append('')
    for rid in rids:
        if R[rid]['kind'] == 'recommend':
            out += [f'Answers to `{rid}`:', '']
            out += [f'- {"**Right.** " if o.get("right") else ""}{o["text"]} → "{o["reply"]}"' for o in R[rid]['options']] + ['']
    return out


def scene(nid):
    out = []
    while nid:
        n = NODES[nid]
        out.append(f'> **{n["speaker"]}:** "{n["text"]}"' if n['speaker'] else f'> *{n["text"]}*')
        out.append('>')
        nid = n.get('next', '')
    return out[:-1] + ['']


def guest(gid):
    g = G[gid]
    out = [f'### {g["name"]}', '', f'{g["who"]} Likes {"an" if g["pref"][0] in "aeiou" else "a"} **{g["pref"]}** room.', '']
    if g['greetings']:
        out += ['Arriving (the first line once, then the others in turn):' if len(g['greetings']) > 1 else 'Arriving:', '']
        out += [f'{i}. "{t}"' for i, t in enumerate(g['greetings'], 1)] + ['']
    out += [f'- **You carried the suitcase:** "{g["luggage_line"]}"', f'- **In the room:** "{g["room_line"]}"', f'- **Leaving:** "{g["farewell"]}"', '']
    rids = list(dict.fromkeys(rid for st in g['stays'] for rid in flat(st)))
    return out + (table(rids) if rids else [])


def story(sid):
    st = STORIES[sid]
    out = [f'### {G[sid]["name"]}: "{st["title"]}"', '']
    for i, v in enumerate(st['visits'], 1):
        out += [f'#### Visit {i}', '', f'- **Arrives:** "{v["greeting"]}"', f'- **If this visit is a second try:** "{v["greeting_again"]}"', '']
        if 'room_ready' in v:
            out += ['Shown to Room 101 with the candle lamp and the seascape:', ''] + scene(v['room_ready'])
            out += ['Any other room, or Room 101 not set up:', ''] + scene(v['room_not_ready'])
        out += table(v['requests'])
        for rid in v['requests']:
            if 'scene' in R[rid]:
                out += [f'The scene for `{rid}`:', ''] + scene(R[rid]['scene'])
        out += [f'Leaving, with `{v["key"]}` done:', ''] + scene(v['leave']) + ['Leaving without it (they come back to try again):', ''] + scene(v['again'])
    for x in st.get('extra', []):
        out += ['#### Extra: once you have read the bottle letter to "Mother"', ''] + scene(x['scene'])
    if 'afterwards' in st:
        out += ['#### Afterwards, at the fish stall', '']
        for nid in st['afterwards']['talk']:
            out += scene(nid)
    return out


def rumours():
    why = {'eleanor': "Eleanor's memory", 'porter': "Ambrose's story", 'ivy': "Ivy's story", 'theo': "Theo's story", 'piano': 'The piano haunting',
           'harold': "Harold's story", 'kitchen': 'The kitchen restored', 'dumbwaiter': 'The dumbwaiter', 'well': 'The well', 'landing': 'The landing',
           'undercroft': 'The ending', 'keeper': 'The lighthouse (6e)'}
    out = ['| After | What people say | Brings |', '|---|---|---|']
    for x in D['rumours']:
        text = quote(x['line']) if 'line' in x else '<br>'.join(f'*{c}:* "{t}"' for c, t in x['by_choice'].items())
        out.append(f'| **{why[x["id"]]}** | {text} | {", ".join(G[u]["name"] for u in x["unlocks"]) or "-"} |')
    out += ['', 'Nell passes them on in one of three ways:', '']
    out += [f'- {w % "..."}' for w in D['rumour_wrap']['nell']]
    return out + ['', f'The harbour board shows one at a time: {D["rumour_wrap"]["board"] % "..."}', '']


def render():
    lines = list(all_lines())
    words = sum(len(t.split()) for _, t in lines)
    new = [g for g in G if g not in REGULARS and g not in STORIES]
    out = ['# Phase 6d dialogue, for review', '',
           '**Status:** draft, waiting for Tim. None of this is in the game yet.', '',
           f'{len(lines)} lines, about {round(words, -2)} words. How it all works is in `PHASE6D_PLAN.md`.', '',
           '**To review:** reply with the code in `grey` and your wording, for example "`mar_tea` thanks: ...". For lines without a code, the guest and the line are enough. If nothing needs changing, "all fine" is enough.', '',
           'This page is written by `tools/story_sheet.py`. Changes go into `data/guests.json` and `data/dialogue_f_stories.json`, not here.', '',
           '**Contents:** 1. Returning-guest stories. 2. New guests. 3. The regulars. 4. Candidates. 5. Rumours.', '',
           '---', '', '## 1. Returning-guest stories', '']
    for sid in STORIES:
        out += story(sid)
    out += ['---', '', '## 2. New guests', '', "Ivy and Theo's everyday lines are here too. Ivy still visits after her story ends. Theo doesn't, because he works at the fish stall.", '']
    for gid in [g for g in STORIES if g not in REGULARS] + new:
        out += guest(gid)
    out += ['---', '', '## 3. The regulars', '', 'Their first request, first greeting and suitcase line are already in the game, unchanged. Everything else is new.', '']
    for gid in REGULARS:
        out += guest(gid)
    out += ['---', '', '## 4. Candidates', '', 'Vivienne, Adrian and Morgan keep the one request they each have today, and gain a thank-you line for it. Isolde has none.', '']
    out += table([rid for c in D['candidates'] for rid in flat(D['candidates'][c]['stays'][0])])
    out += ['Two finds from the shore, and Harold\'s signed book, become presents:', '']
    for nid in NODES:
        if '_gift_' in nid:
            out += [f'`{nid}`', ''] + scene(nid)
    out += ['---', '', '## 5. Rumours', '', 'Every finished story turns into something people say, and six of them bring a new guest.', ''] + rumours()
    return '\n'.join(out).rstrip() + '\n'


if __name__ == '__main__':
    errors = check()
    text = render()
    if '--check' in sys.argv:
        if not os.path.exists(SHEET) or open(SHEET, encoding='utf-8').read() != text:
            errors.append('docs/PHASE6D_DIALOGUE.md is out of date: run python3 tools/story_sheet.py')
    elif not errors:
        with open(SHEET, 'w', encoding='utf-8') as f:
            f.write(text)
    for e in errors:
        print('FAIL', e)
    print(f'{len(R)} requests, {len(G)} guests, {len(D["rumours"])} rumours, {len(NODES)} scene nodes, {len(list(all_lines()))} lines:', 'FAILED' if errors else 'ok')
    sys.exit(1 if errors else 0)
