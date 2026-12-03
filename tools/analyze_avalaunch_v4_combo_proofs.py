#!/usr/bin/env python3
"""Read-only gameplay proof from the physical-input MAME CSVs; writes evidence JSON."""
from pathlib import Path
import csv
import json
import re

ROOT = Path(__file__).resolve().parents[1]
CANDIDATE = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v4'
RESULTS = ROOT / 'hit_reaction_analysis/v4'
manifest = json.loads((CANDIDATE / 'PATCH_MANIFEST_V4.json').read_text())
proofs = []
for folder in sorted(RESULTS.glob('final-*')):
    victim, case = folder.name.removeprefix('final-').split('-', 1)
    path = folder / (case + '.csv')
    rows = list(csv.DictReader(path.open()))
    assert len(rows) >= 100
    full = not case.endswith('off')
    initial = 0x7FFF if full else 0x90
    previous = initial
    damage_events, refills = [], []
    for row in rows:
        hp = int(row['hp'])
        event = {
            'relative_frame': int(row['relative']),
            'from_hp': hex(previous), 'to_hp': hex(hp),
            'state': int(row['state']),
            'attacker_state': int(row['p1_state']),
            'hitfreeze': int(row['hitfreeze']),
        }
        if hp < previous:
            damage_events.append(event)
        elif hp > previous:
            refills.append(event)
        previous = hp
    assert len(damage_events) == 2, (folder, damage_events)
    first, second = damage_events
    between = [r for r in rows if first['relative_frame'] < int(r['relative']) <= second['relative_frame']]
    assert between and all(int(r['state']) == 0x0E for r in between), folder
    assert len(set(r['anim_ptr'] for r in rows)) > 1
    displacement = max(int(r['x']) for r in rows) - min(int(r['x']) for r in rows)
    assert displacement > 0
    assert all(int(r['pin']) == 0 and int(r['menu']) == 0 for r in rows)
    assert max(int(r['combo']) for r in rows) >= 1
    if full:
        assert len(refills) == 1
        refill = refills[0]
        assert refill['state'] in (0, 2) and refill['attacker_state'] in (0, 2)
        assert refill['hitfreeze'] == 0 and refill['to_hp'] == '0x7fff'
        assert refill['relative_frame'] > second['relative_frame']
        assert int(rows[-1]['hp']) == 0x7FFF
    else:
        assert not refills and int(rows[-1]['hp']) < 0x90
    if case.startswith('never'):
        assert all(int(r['dizzy_flag']) == 0 and int(r['dizzy_duration']) == 0 and int(r['stun_meter']) == 0 for r in rows)
    log = (folder / (case + '.log')).read_text()
    assert '[LUA ERROR]' not in log
    assert 'REACTION_RESULT' in log
    proof = {
        'victim': victim, 'case': case, 'rom10_sha256': manifest['rom10_sha256'],
        'true_combo_hits': 2, 'no_idle_between_damage_events': True,
        'damage_events': damage_events, 'refills': refills,
        'recoil_pixels': displacement, 'hp_end': hex(int(rows[-1]['hp'])),
        'csv': str(path.relative_to(ROOT)),
        'native_result': re.search(r'^REACTION_RESULT.*$', log, re.M).group(0),
    }
    (folder / 'TRUE_COMBO_PROOF.json').write_text(json.dumps(proof, indent=2) + '\n')
    proofs.append(proof)
    print(f"PASS TRUE_COMBO victim={victim} case={case} damage_frames={first['relative_frame']},{second['relative_frame']} refill_frames={[r['relative_frame'] for r in refills]} recoil={displacement}")
assert len(proofs) == 4
(CANDIDATE / 'TRUE_COMBO_PROOFS_V4.json').write_text(json.dumps(proofs, indent=2) + '\n')
print('PASS FOUR_FINAL_COMBO_PROOFS')
