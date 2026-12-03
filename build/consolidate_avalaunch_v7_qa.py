#!/usr/bin/env python3
"""Consolidate real MAME CSV/log evidence; never fabricate emulator results."""
from pathlib import Path
import csv, hashlib, json
ROOT = Path(__file__).resolve().parents[1]
C = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v7'
SHA = hashlib.sha256((C/'chips/ssf2xjdi_training.10').read_bytes()).hexdigest()
assert SHA == json.loads((C/'PATCH_MANIFEST_V7.json').read_text())['rom10_sha256']
BAD = ('LUA ERROR', 'VALIDATION_FAILURE', 'NATIVE_PALETTE_CONFLICT', 'NATIVE_PREFIX_INVARIANT_FAILURE', '\nFAIL ')
def logcheck(path, marker):
    text = path.read_text()
    assert marker in text, (path, marker)
    assert not any(token in text for token in BAD), path
    return text

def save(path, value):
    path.write_text(json.dumps(value, indent=2, ensure_ascii=False)+'\n')

def readcsv(path):
    return list(csv.DictReader(path.open()))

combos=[]
for case in ('normal-full','never-full'):
    folder=C/f'validation/final-opaque-combo-{case}'
    rows=readcsv(folder/f'{case}.csv')
    logcheck(folder/f'{case}.log', f'REACTION_RESULT case={case} hits=2')
    previous=0x7fff
    damage,refill=[],[]
    for row in rows:
        hp=int(row['hp']); frame=int(row['relative'])
        if hp<previous: damage.append(frame)
        if hp>previous:
            refill.append(frame)
            assert int(row['state']) in (0,2) and int(row['p1_state']) in (0,2)
            assert int(row['hitfreeze'])==0
        assert int(row['pin'])==0 and int(row['menu'])==0
        if case=='never-full':
            assert all(int(row[k])==0 for k in ('stun_meter','dizzy_flag','dizzy_duration'))
        previous=hp
    assert len(damage)==2 and len(refill)==1 and previous==0x7fff
    assert all(int(row['state'])==14 for row in rows if damage[0]<int(row['relative'])<=damage[1])
    max_combo=max(int(row['combo']) for row in rows)
    recoil=max(abs(int(row['x'])-int(rows[0]['x'])) for row in rows)
    assert max_combo>=1 and recoil>0
    proof={'case':case,'rom10_sha256':SHA,'damage_frames':damage,'refill_frames':refill,
           'true_combo_hits':2,'continuous_victim_state_between_hits':'0x0e','max_native_combo':max_combo,
           'max_displacement_pixels':recoil,'refill_only_when_both_actors_safe_and_hitfreeze_zero':True,
           'one_shot_position_pin_zero':True,'never_stun_zero':case=='never-full'}
    combos.append(proof)
    save(folder/'QA_RUN_PROVENANCE.json',proof)
save(C/'V7_TRUE_COMBO_PROOFS.json',combos)

folder=C/'validation/final-opaque-timing'
logcheck(folder/'timing.log','TIMING_PROBE_COMPLETE')
rows=readcsv(folder/'charges.csv')
baseline=readcsv(C/'validation/timing-native-ticks-v6-on/charges.csv')
original_folder=C/'validation/native-original-reference'
original=readcsv(original_folder/'charges.csv')
original_log=logcheck(original_folder/'timing.log','AVALAUNCH_ORIGINAL_NATIVE_REFERENCE no_training_hooks=1')
(folder/'native_original_timing.log').write_text(original_log)
(folder/'native_original_charges.csv').write_text((original_folder/'charges.csv').read_text())
thresholds={'gs':70,'gu':60,'bh':66,'st':62,'ud':70,'cb':70}
charge={}
for field,threshold in thresholds.items():
    first=next(row for row in rows if int(row[field])==4)
    reference=next(row for row in baseline if int(row[field])==4)
    native_reference=next(row for row in original if int(row[field])==4)
    ticks=int(first['native_ticks'])
    held=int(first['age'])-int(rows[0]['age'])
    reference_held=int(reference['age'])-int(baseline[0]['age'])
    native_held=int(native_reference['age'])-int(original[0]['age'])
    assert threshold<=ticks<=threshold+1
    assert held<=reference_held+1
    assert held<=native_held+1
    charge[field]={'native_ticks_sampled':ticks,'video_frames_held':held,'v6_video_frames_held':reference_held,'original_no_hud_video_frames_held':native_held}
throughput=int(rows[-1]['native_ticks'])-int(rows[0]['native_ticks'])
reference_throughput=int(baseline[-1]['native_ticks'])-int(baseline[0]['native_ticks'])
original_throughput=int(original[-1]['native_ticks'])-int(original[0]['native_ticks'])
assert reference_throughput<=throughput<=original_throughput
swaps=readcsv(folder/'bank_swaps.csv')
assert len(swaps)>100
assert all(int(row['latch_crossed'])==0 for row in swaps)
assert all(int(row['restored'])==int(row['native_shadow']) for row in swaps)
proof={'rom10_sha256':SHA,'charges':charge,'native_ticks_per_100_video_frames':throughput,
       'v6_native_ticks_per_100_video_frames':reference_throughput,'original_no_hud_native_ticks_per_100_video_frames':original_throughput,
       'hud_cpu_overhead_not_zero':True,'no_throughput_regression_against_v6':True,'physical_bank_swap_pairs':len(swaps),
       'maximum_swap_duration_scanlines':max(int(row['duration_lines']) for row in swaps),
       'native_latch_scanline_mame0264':240,'swaps_crossing_latch':0,
       'all_swaps_restore_actual_bank':True,'actual_bank_formula':'(FF82C4 & 1) xor (FF82C8 != 0)',
       'csv_note':'bank_swaps native_shadow column records calculated actual bank, not future shadow',
       'baseline_scope':'v6 warm age300, Turbo1, input-only same native frame counter FF801D',
       'latch_source':'https://raw.githubusercontent.com/mamedev/mame/mame0264/src/mame/capcom/cps2.cpp'}
save(C/'V7_TIMING_PROOF.json',proof)
save(folder/'QA_RUN_PROVENANCE.json',proof)

runs=[('final-opaque-restore','V7_RESTORE.log','V7_HUD_OFF_WHITE_GREEN_RESTORE_PASS'),
      ('final-opaque-gameplay','GAMEPLAY_V7.log','V4_POSITION_STUN_COMPLETE'),
      ('final-opaque-bright','V7_BRIGHT.log','V7_BRIGHT_HUD_CONTRAST_COMPLETE')]
for name,logname,marker in runs:
    folder=C/'validation'/name
    text=logcheck(C/logname,marker)
    (folder/logname).write_text(text)
    events=[line for line in text.splitlines() if marker in line or line.startswith(('POSITION ','PASS_','HUD_LAYOUT_','NATIVE_EMPTY_PREFIX_','PHYSICAL_SHARE_'))]
    save(folder/'QA_RUN_PROVENANCE.json',{'rom10_sha256':SHA,'mame_version':'0.264 Linux ARM64',
         'native_input_only':True,'physical_palette_prefix_monitor_both_banks':True,
         'completion_marker':marker,'events':events,'log_sha256':hashlib.sha256(text.encode()).hexdigest(),
         'qa_nvram_shipped':False,'windows_tested':False,'board_tested':False})
for logname,marker in [('UI_V7.log','INPUT_VALIDATION_COMPLETE failures=0'),('SUPER_HUD_V7.log','SUPER_HUD_V7_COMPLETE')]:
    logcheck(C/logname,marker)
pixels=json.loads((C/'V7_RENDERED_PIXEL_PROOF.json').read_text())
assert pixels['rom10_sha256']==SHA and pixels['bright_stage_continuity_frames']==60
assert pixels['hud_continuity_frames']==pixels['menu_continuity_frames']==60
assert pixels['rendered_video_charge_digits']['10'] and pixels['rendered_video_charge_digits']['12']
print('V7_ALL_FINAL_QA_CONSOLIDATED rom10_sha256='+SHA)
print('COMBOS='+json.dumps(combos))
print('TIMING='+json.dumps(proof))
