import io, sys
p = 'tools/build_training_avalaunch_v11_catalog.py'
s = io.open(p, encoding='utf-8').read()
subs = [
    ("'version': 'V18_GHOST_DO_DUMMY',", "'version': 'V18F_GHOST_DO_DUMMY',"),
    ("    'emulator_tests_run': False,",
     "    'emulator_tests_run': 'MAME 0.264 headless + sondas Lua (rec/loop/cross do ghost, "
     "menu 10/10, thrf ok/ff/fa, blk2, def, kick, cycle2, steps, nobox e 6 cenarios de reversal). "
     "Ver reversal_impl/qa/v18f/bateria_final.log',"),
    ("Medido nesta revisao (chip ROM10 CRC 08E4D277)", "Medido na V11 (chip ROM10 CRC 08E4D277)"),
    ("Matriz medida nesta versao (MAME 0.264, 2 jogadores, chip ROM10 CRC 08E4D277, ROM3 98F068E7)",
     "Matriz medida na V11 (MAME 0.264, 2 jogadores, chip ROM10 CRC 08E4D277, ROM3 98F068E7)"),
]
for a, b in subs:
    if s.count(a) < 1:
        sys.exit('ancora nao achada: ' + a[:60])
    s = s.replace(a, b)
io.open(p, 'w', encoding='utf-8').write(s)
print('docs do builder atualizados')
