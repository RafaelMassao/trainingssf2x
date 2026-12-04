#!/usr/bin/env python3
"""Monta a tabela comparativa STOCK x V44 x V47 a partir dos logs de reversal_impl/qa/v37.

Duas medidas independentes, ambas no MESMO roteiro de input e medidas uma de cada vez
(sem dois MAME disputando nucleo):
  * us/quadro  = microsegundos de CPU por quadro emulado (mediana da fase)
  * MED        = duracao do pulo do P1 em quadros emulados (a metrica que o Massao usa
                 para sentir slow down; sano = igual ao stock)
  * velocidade = 'Average speed' do MAME em -nothrottle (100% = 60 quadros/s reais)
"""
import re, pathlib, statistics

L = pathlib.Path('/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37')
FASI = re.compile(r'\s*(nada|hud|hit|juntos|menu)\s+us/q med=(\d+) registros=(\d+) calls=(\d+) tiles=(\d+) PREV=(\d+) PLOW=(\d+)')
RES = re.compile(r'RES\s+(\S+)\s+luta=(\d+)/(\d+)\s+quadros_host=\d+\s+saltos=\[([^\]]*)\]\s+MED=(-?\d+)\s+DEC=(\d+)/(\d+)')
SPD = re.compile(r'Average speed:\s+([\d.]+)%')


def custo(tag):
    p = L / ('cost-%s.log' % tag)
    if not p.exists():
        return {}
    out = {}
    for line in p.read_text().splitlines():
        m = FASI.search(line)
        if m:
            out[m.group(1)] = dict(us=int(m.group(2)), reg=int(m.group(3)), prev=int(m.group(6)), plow=int(m.group(7)))
    return out


def jump(tag):
    p = L / ('%s.log' % tag)
    if not p.exists():
        return []
    rows = []
    for line in p.read_text().splitlines():
        m = RES.search(line)
        if m:
            med = int(m.group(6))
            if med > 0:
                rows.append(dict(med=med, dec=int(m.group(7)), nf=int(m.group(8))))
    return rows


def speed(tag):
    p = L / ('%s.mame.log' % tag)
    v = [float(x) for x in SPD.findall(p.read_text())] if p.exists() else []
    return max(v) if v else None


c_stk, c_47, c_44 = custo('stk_cost'), custo('v47_cost'), custo('v44_cost')
us_stk = statistics.mean([v['us'] for v in c_stk.values()]) if c_stk else 0
reg_stk = statistics.mean([v['reg'] for v in c_stk.values()]) if c_stk else 0
spread = max([v['us'] for v in c_stk.values()]) - min([v['us'] for v in c_stk.values()]) if len(c_stk) > 1 else 0

linhas = []
for rot, dados, tag in [('STOCK (sem modo de treino)', c_stk, 'stk_cost'),
                        ('V47 (azulejos assados)', c_47, 'v47_cost'),
                        ('V44 (antes de assar)', c_44, 'v44_cost')]:
    spd = speed(tag)
    for f in ['nada', 'hud', 'hit', 'juntos', 'menu']:
        if f not in dados:
            continue
        d = dados[f]
        du = d['us'] - us_stk
        pct = 100.0 * d['us'] / us_stk if us_stk else 0
        linhas.append((rot, f, d['us'], du, pct, d['reg'], d['prev'], d['plow'], spd))

print('=== custo por quadro (mediana de 150 quadros por momento, corridas SEQUENCIAIS)')
print('stock: us/quadro medio=%.0f  registros/quadro=%.0f  espalhamento entre os 5 momentos do stock=%d us (ruido da medida)'
      % (us_stk, reg_stk, spread))
print('%-30s %-8s %8s %9s %7s %10s %6s %6s %8s' % ('config', 'momento', 'us/quadro', 'Δ stock', '% stock', 'registros', 'PREV', 'PLOW', 'vel.%'))
for r in linhas:
    print('%-30s %-8s %8d %+9d %6.1f%% %10d %6d %6d %7.1f%%' % r)

print()
print('=== duracao do pulo do P1 em quadros (MED) -- o que voce sente como "peso"')
for tag, rot in [('stk_jump', 'STOCK'), ('v47_jump00', 'V47 tudo desligado'),
                 ('v47_jump11', 'V47 HUD+HITBOX'), ('v44_jump11', 'V44 HUD+HITBOX')]:
    rows = jump(tag)
    if not rows:
        print('%-22s (sem dados)' % rot); continue
    meds = [r['med'] for r in rows]
    decs = ['%d/%d' % (r['dec'], r['nf']) for r in rows]
    print('%-22s MED=%s  DEC=%s  vel=%.1f%%' % (rot, ','.join(str(m) for m in meds), ','.join(decs), speed(tag) or 0))
