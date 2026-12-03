#!/usr/bin/env python3
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'prototypes/ssf2xjr1/training_candidate_avalaunch_v3'
for name,marker in [('input','local port='),('gameplay','local ports='),('tabs','local ports=')]:
    original=(ROOT/f'tools/mame_training_{name}_validate.lua').read_text()
    body=original.split(marker,1)[1]
    header="""-- Avalaunch adaptation: ROM loader only, followed by input/readback/snapshot proof.
local source=debug.getinfo(1,'S').source
local root=source:sub(2):gsub('\\\\','/'):match('^(.*[/])') or './'
local out=root..'screenshots/'
dofile(root..'mame_avalaunch_loader.lua')
local cpu=manager.machine.devices[':maincpu']
local program=cpu.spaces['program']
local p=program
"""
    (OUT/f'mame_avalaunch_{name}_validate.lua').write_text(header+marker+body)
    print('GENERATED',OUT/f'mame_avalaunch_{name}_validate.lua')
