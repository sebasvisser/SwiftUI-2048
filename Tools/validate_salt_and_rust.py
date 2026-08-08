#!/usr/bin/env python3
"""Static integrity + reachability check for the Salt and Rust content bundle.

Mirrors the Swift rules exactly so a content bug is caught here, before Xcode.
"""
import json, sys, os, itertools
from collections import deque

# Run from the repo root:  python3 Tools/validate_salt_and_rust.py
P = os.path.join(os.path.dirname(__file__), '..',
                 'SwiftUI2048', 'Resources', 'salt_and_rust_content.json')
d = json.load(open(P))

errors, warnings = [], []

nodes = {n['id']: n for n in d['nodes']}
npcs = {n['id']: n for n in d['npcs']}
dlgs = {x['id']: x for x in d['dialogues']}
items = {i['id']: i for i in d.get('items', [])}
enemies = {e['id']: e for e in d.get('enemies', [])}
encs = {e['id']: e for e in d.get('encounters', [])}
endings = {e['id']: e for e in d.get('endings', [])}
quests = {q['id']: q for q in d.get('quests', [])}

SKILLS = {'nerve', 'tongue', 'craft', 'lore'}
FACTIONS = {'harbour', 'grove', 'divers'}
COND_KINDS = {'flag','notFlag','skill','item','notItem','coin','reputation','repBelow','cisternBelow'}
EFF_KINDS = {'setFlag','clearFlag','giveItem','takeItem','skillUp','heal','damage',
             'advanceDay','travel','coin','reputation','combat','ending'}

# ---------- referential integrity ----------
for nid, n in nodes.items():
    for e in n.get('exits') or []:
        if e['to'] not in nodes: errors.append(f"node {nid}: exit to unknown node {e['to']}")
    for p in n.get('npcs') or []:
        if p not in npcs: errors.append(f"node {nid}: unknown npc {p}")
    for a in n.get('actions') or []:
        if a.get('dialogue') and a['dialogue'] not in dlgs:
            errors.append(f"node {nid}/{a['id']}: unknown dialogue {a['dialogue']}")

for pid, p in npcs.items():
    if p['dialogue'] not in dlgs: errors.append(f"npc {pid}: unknown dialogue {p['dialogue']}")
    for s in p.get('shop') or []:
        if s not in items: errors.append(f"npc {pid}: shop item {s} undefined")

for did, dl in dlgs.items():
    ids = {l['id'] for l in dl['lines']}
    if dl['entry'] not in ids: errors.append(f"dialogue {did}: entry {dl['entry']} missing")
    for l in dl['lines']:
        for o in l['options']:
            if o.get('next') and o['next'] not in ids:
                errors.append(f"{did}.{l['id']}.{o['id']}: next {o['next']} missing")

for eid, e in encs.items():
    for sp in e['spawns']:
        if sp['enemy'] not in enemies: errors.append(f"encounter {eid}: unknown enemy {sp['enemy']}")
        if not (0 <= sp['col'] < 6 and 0 <= sp['row'] < 5):
            errors.append(f"encounter {eid}: spawn off-board {sp}")

# ---------- conditions & effects ----------
def check_conds(conds, where):
    for c in conds or []:
        if c['kind'] not in COND_KINDS: errors.append(f"{where}: bad condition kind {c['kind']}")
        if c['kind'] == 'skill':
            if c['key'] not in SKILLS: errors.append(f"{where}: unknown skill {c['key']}")
            if c.get('value') is None: errors.append(f"{where}: skill check without threshold")
        if c['kind'] in ('item','notItem') and c['key'] not in items:
            errors.append(f"{where}: condition on unknown item {c['key']}")
        if c['kind'] in ('reputation','repBelow') and c['key'] not in FACTIONS:
            errors.append(f"{where}: unknown faction {c['key']}")

def check_effs(effs, where):
    for e in effs or []:
        if e['kind'] not in EFF_KINDS: errors.append(f"{where}: bad effect kind {e['kind']}")
        if e['kind'] in ('giveItem','takeItem') and e['key'] not in items:
            errors.append(f"{where}: effect on unknown item {e['key']}")
        if e['kind'] == 'skillUp' and e['key'] not in SKILLS:
            errors.append(f"{where}: skillUp on unknown skill {e['key']}")
        if e['kind'] == 'travel' and e['key'] not in nodes:
            errors.append(f"{where}: travel to unknown node {e['key']}")
        if e['kind'] == 'combat' and e['key'] not in encs:
            errors.append(f"{where}: combat with unknown encounter {e['key']}")
        if e['kind'] == 'ending' and e['key'] and e['key'] not in endings:
            errors.append(f"{where}: unknown ending {e['key']}")
        if e['kind'] == 'reputation' and e['key'] not in FACTIONS:
            errors.append(f"{where}: reputation for unknown faction {e['key']}")

for did, dl in dlgs.items():
    for l in dl['lines']:
        for o in l['options']:
            check_conds(o.get('requires'), f"{did}.{l['id']}.{o['id']}")
            check_effs(o.get('effects'), f"{did}.{l['id']}.{o['id']}")
for nid, n in nodes.items():
    for e in n.get('exits') or []: check_conds(e.get('requires'), f"{nid}.exit->{e['to']}")
    for a in n.get('actions') or []:
        check_conds(a.get('requires'), f"{nid}.{a['id']}")
        check_effs(a.get('effects'), f"{nid}.{a['id']}")
    for nt in n.get('notes') or []: check_conds(nt.get('requires'), f"{nid}.note.{nt['id']}")
for eid, e in encs.items():
    check_effs(e.get('onVictory'), f"encounter {eid}.victory")
    check_effs(e.get('onDefeat'), f"encounter {eid}.defeat")
for eid, e in endings.items():
    check_conds(e.get('requires'), f"ending {eid}")
    for ep in e.get('epilogues') or []: check_conds(ep.get('requires'), f"ending {eid}.{ep['id']}")

# ---------- flag economy: every required flag must be settable ----------
produced = set()
for did, dl in dlgs.items():
    for l in dl['lines']:
        for o in l['options']:
            for e in o.get('effects') or []:
                if e['kind'] == 'setFlag': produced.add(e['key'])
for n in nodes.values():
    for a in n.get('actions') or []:
        for e in a.get('effects') or []:
            if e['kind'] == 'setFlag': produced.add(e['key'])
for e in encs.values():
    for eff in (e.get('onVictory') or []) + (e.get('onDefeat') or []):
        if eff['kind'] == 'setFlag': produced.add(eff['key'])
produced.add('died')

consumed = set()
def collect(conds):
    for c in conds or []:
        if c['kind'] in ('flag','notFlag'): consumed.add(c['key'])
for dl in dlgs.values():
    for l in dl['lines']:
        for o in l['options']: collect(o.get('requires'))
for n in nodes.values():
    for e in n.get('exits') or []: collect(e.get('requires'))
    for a in n.get('actions') or []: collect(a.get('requires'))
    for nt in n.get('notes') or []: collect(nt.get('requires'))
    for a in n.get('actions') or []:
        if a.get('hiddenWhenFlag'): consumed.add(a['hiddenWhenFlag'])
for e in endings.values():
    collect(e.get('requires'))
    for ep in e.get('epilogues') or []: collect(ep.get('requires'))
for q in quests.values():
    for st in q['stages']: consumed.add(st['flag'])

unsettable = sorted(consumed - produced)
for f in unsettable:
    errors.append(f"flag '{f}' is required somewhere but never set by anything")

orphan = sorted(produced - consumed)
for f in orphan:
    warnings.append(f"flag '{f}' is set but never read")

# ---------- reachability: fixpoint over what a maximal build can obtain ----------
def sat(conds, flags, inv, skills, coin, rep):
    for c in conds or []:
        k = c['kind']
        if k == 'flag' and c['key'] not in flags: return False
        if k == 'notFlag' and c['key'] in flags: return False
        if k == 'skill' and skills.get(c['key'], 1) < (c.get('value') or 0): return False
        if k == 'item' and c['key'] not in inv: return False
        if k == 'notItem' and c['key'] in inv: return False
        if k == 'coin' and coin < (c.get('value') or 0): return False
        if k == 'reputation' and rep.get(c['key'], 0) < (c.get('value') or 0): return False
        if k == 'repBelow' and rep.get(c['key'], 0) >= (c.get('value') or 0): return False
        # cisternBelow: assume time can always pass
    return True

def explore(skills, coin=9999):
    """Fixpoint: everything obtainable with these skills, ignoring notFlag gates
    (a player can always choose the order that keeps a gate open)."""
    flags, inv, rep = set(), set(), {f: 99 for f in FACTIONS}
    reach = {d['startNode']}
    changed = True
    while changed:
        changed = False
        # travel
        for nid in list(reach):
            for e in nodes[nid].get('exits') or []:
                if e['to'] not in reach and sat(e.get('requires'), flags, inv, skills, coin, rep):
                    reach.add(e['to']); changed = True
        # actions
        for nid in list(reach):
            for a in nodes[nid].get('actions') or []:
                if not sat(a.get('requires'), flags, inv, skills, coin, rep): continue
                for eff in a.get('effects') or []:
                    if eff['kind'] == 'setFlag' and eff['key'] not in flags:
                        flags.add(eff['key']); changed = True
                    if eff['kind'] == 'giveItem' and eff['key'] not in inv:
                        inv.add(eff['key']); changed = True
                    if eff['kind'] == 'combat':
                        for veff in encs[eff['key']].get('onVictory') or []:
                            if veff['kind'] == 'setFlag' and veff['key'] not in flags:
                                flags.add(veff['key']); changed = True
                            if veff['kind'] == 'giveItem' and veff['key'] not in inv:
                                inv.add(veff['key']); changed = True
                if a.get('dialogue'):
                    if walk_dialogue(a['dialogue'], flags, inv, skills, coin, rep): changed = True
        # conversations
        for nid in list(reach):
            for pid in nodes[nid].get('npcs') or []:
                p = npcs[pid]
                if not sat(p.get('requires'), flags, inv, skills, coin, rep): continue
                for s in p.get('shop') or []:
                    if s not in inv: inv.add(s); changed = True
                if walk_dialogue(p['dialogue'], flags, inv, skills, coin, rep): changed = True
    return reach, flags, inv

def walk_dialogue(did, flags, inv, skills, coin, rep):
    dl = dlgs[did]; changed = False
    for l in dl['lines']:            # any line is reachable if some path leads there;
        for o in l['options']:       # over-approximate, then verify criticals precisely
            if not sat(o.get('requires'), flags, inv, skills, coin, rep): continue
            for eff in o.get('effects') or []:
                if eff['kind'] == 'setFlag' and eff['key'] not in flags:
                    flags.add(eff['key']); changed = True
                if eff['kind'] == 'giveItem' and eff['key'] not in inv:
                    inv.add(eff['key']); changed = True
                if eff['kind'] == 'combat':
                    for veff in encs[eff['key']].get('onVictory') or []:
                        if veff['kind'] == 'setFlag' and veff['key'] not in flags:
                            flags.add(veff['key']); changed = True
                        if veff['kind'] == 'giveItem' and veff['key'] not in inv:
                            inv.add(veff['key']); changed = True
    return changed

MAX = {s: 6 for s in SKILLS}
reach, flags, inv = explore(MAX)

for nid in nodes:
    if nid not in reach: errors.append(f"node {nid} is unreachable")
for qid, q in quests.items():
    final = [st for st in q['stages'] if st.get('completes')]
    for st in final:
        if st['flag'] not in flags: errors.append(f"quest {qid} cannot be completed ({st['flag']})")
for eid in endings:
    if eid == 'ending_dead': continue
    req = [c['key'] for c in endings[eid].get('requires') or [] if c['kind'] == 'flag']
    if any(r not in flags for r in req): errors.append(f"ending {eid} unreachable {req}")

# ---------- minimum-build check: can a 2-point build finish the critical path? ----------
CRITICAL = 'q_vote_done'
viable = []
for a, b in itertools.combinations_with_replacement(sorted(SKILLS), 2):
    build = {s: 1 for s in SKILLS}
    build[a] += 1
    build[b] += 1
    _, f2, _ = explore(build)
    if CRITICAL in f2:
        viable.append('+'.join(sorted({a, b})) if a != b else a + '+2')
if not viable:
    errors.append("NO starting build can finish the game")

# ---------- art ----------
# The art ships as a folder reference, so a misspelt or missing name produces no
# build error at all — the view just quietly falls back to its SF Symbol forever.
# This is the only thing that catches it.
import os
ART_ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                        'SwiftUI2048', 'Resources', 'Art')
ART_CATEGORIES = {
    'nodes': ('locations', ('.jpg', '.png')),
    'npcs': ('portraits', ('.jpg', '.png')),
    'items': ('items', ('.png', '.jpg')),
    'enemies': ('enemies', ('.png', '.jpg')),
}

art_found = art_missing = art_untagged = 0
for collection, (folder, exts) in ART_CATEGORIES.items():
    for entry in d.get(collection, []):
        name = entry.get('art')
        if not name:
            art_untagged += 1
            continue
        if any(os.path.isfile(os.path.join(ART_ROOT, folder, name + e)) for e in exts):
            art_found += 1
        else:
            art_missing += 1
            warnings.append(f"{collection}/{entry['id']}: art '{name}' has no file in Art/{folder}")

# Art nobody references is dead weight in the bundle.
referenced = {
    folder: {e['art'] for e in d.get(coll, []) if e.get('art')}
    for coll, (folder, _) in ART_CATEGORIES.items()
}
for folder, names in referenced.items():
    directory = os.path.join(ART_ROOT, folder)
    if not os.path.isdir(directory):
        continue
    for filename in sorted(os.listdir(directory)):
        stem, ext = os.path.splitext(filename)
        if ext.lower() in ('.jpg', '.png') and stem not in names:
            warnings.append(f"Art/{folder}/{filename} is not referenced by any content entry")

# ---------- report ----------
print(f"content v{d['version']}: {len(nodes)} nodes, {len(npcs)} NPCs, {len(dlgs)} dialogues, "
      f"{len(quests)} quests, {len(items)} items, {len(enemies)} enemies, "
      f"{len(encs)} encounters, {len(endings)} endings")
lines = sum(len(x['lines']) for x in dlgs.values())
opts = sum(len(l['options']) for x in dlgs.values() for l in x['lines'])
print(f"writing: {lines} lines, {opts} options")
print(f"reachable nodes: {len(reach)}/{len(nodes)}")
print(f"viable 2-point starting builds: {len(viable)} -> {viable[:6]}")
print(f"art: {art_found} present, {art_missing} missing, {art_untagged} untagged")

if warnings:
    print("\nWARNINGS")
    for w in warnings: print("  ~", w)
if errors:
    print("\nERRORS")
    for e in errors: print("  !", e)
    sys.exit(1)
print("\nALL CHECKS PASSED")
