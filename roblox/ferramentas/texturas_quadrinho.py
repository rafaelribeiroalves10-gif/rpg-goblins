#!/usr/bin/env python3
"""IDENTIDADE VISUAL em estilo QUADRINHO para ARMAS e PRÉDIOS (propostas, NÃO aplicadas no jogo).

Texturas novas (diferentes das 30 propostas e das que já existem em texturas/*.png), todas desenhadas com
a mesma "caneta": nanquim único (#1c1714) com espessura variando, hachura/contra-hachura, retícula de
quadrinho (pontinhos ben-day), aguada por baixo e contorno levemente torto. Todas usam só as 12 cores da
PALETA ÚNICA abaixo (as variações são combinações dela), para prédio e arma conversarem na mesma cena.

Reaproveita o motor de desenho de ferramentas/texturas_desenho.py (classe Des), sem alterar nada lá.
  - 128x128 por textura, desenhada em 512 e reduzida com LANCZOS sobre o ladrilho 3x3 (emenda sem costura);
  - sementes fixas por textura (as variações usam o mesmo desenho).

Uso: python3 ferramentas/texturas_quadrinho.py [nome ...]
  -> texturas/quadrinho/<grupo>_<nome>_<variacao>.png
  -> texturas/quadrinho/predios.png, armas.png (folhas 2x2), identidade.png (paleta + amostras), CORES.md
"""
import math
import os
import sys

sys.dont_write_bytecode = True  # não mexer no __pycache__ versionado
import numpy as np  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import texturas_desenho as TD  # noqa: E402
from texturas_desenho import XX, YY, U, S, PI2, liso, rolar, borrar, ret, girar  # noqa: E402

SAIDA = os.path.join(AQUI, "..", "texturas", "quadrinho")

# ------------------------------------------------------------------------------------- PALETA ÚNICA
PALETA = [
    ("nanquim", "#1c1714", "o traço: contorno, hachura e retícula de TUDO (nunca preto puro)"),
    ("fuligem", "#3b3531", "sombra profunda, fuligem, borracha, metal escuro"),
    ("aco", "#5b6876", "metal frio, vidro, aço de lâmina e cano"),
    ("concreto", "#857e72", "concreto, reboco cinza, asfalto gasto"),
    ("oliva", "#5c6339", "pintura militar, lona, camuflagem"),
    ("madeira", "#7c5636", "tapume, coronha, cabo"),
    ("ferrugem_escura", "#6a2f1d", "ferrugem funda, couro escuro, tijolo na sombra"),
    ("ferrugem", "#b4502c", "ferrugem viva, tijolo, couro"),
    ("vermelho_hq", "#a1302a", "acento de quadrinho: pichação, cartaz, alerta"),
    ("alerta", "#d8a23c", "amarelo de perigo, latão, munição, faixa de rua"),
    ("poeira", "#c4b394", "poeira, areia, madeira clara, reboco claro"),
    ("papel", "#e8dfc8", "papel velho: luz, brilho e balão de fala"),
]
P = {n: h for n, h, _u in PALETA}
NANQUIM = P["nanquim"]


def cs(*nomes):
    return [P[n] for n in nomes]


# =====================================================================================================
# PRÉDIOS
# =====================================================================================================

def concreto_hachura(d):
    base, cla, esc, man = d.c
    d.fundo(base, var=0.1, cor2=cla, quant2=0.3)
    tom = d.fbm(2, 3)
    d.reticula(liso(0.45, 0.8, tom) * 0.7, 36, cor=esc, alfa=0.55)
    d.hachura(tom, (1, 1), 30, 0.6, alfa=0.75, limiar=0.55)
    d.hachura(tom, (1, -1), 30, 0.55, alfa=0.7, limiar=0.7)
    ln, fu, es = [], [], []
    for y0 in (0, 64):
        d.traco([(-6, y0), (134, y0)], 0.9, afina=None, amp=0.5, lote=ln)
        for x0 in ((0, 64) if y0 == 0 else (32, 96)):
            d.traco([(x0, y0), (x0, y0 + 64)], 0.9, afina=None, amp=0.5, lote=ln)
            for fx in (x0 + 12, x0 + 52):
                for fy in (y0 + 14, y0 + 50):
                    fu.append(d.bolha(fx, fy, 1.8, 0.1, 10))
                    d.traco([(fx, fy + 2), (fx + d.r.uniform(-0.5, 0.5), fy + d.r.uniform(8, 16))], 1.8,
                            afina="ponta", lote=es)
    d.pinta_lote(es, man, 0.55)
    d.pinta_lote(fu, None, 0.95)
    d.pinta_lote(ln, None, 0.85)
    d.traco([(20, 70), (26, 78), (24, 86), (31, 95), (30, 104)], 0.9)
    d.traco([(26, 78), (34, 80)], 0.5)
    d.sujeira(4, 2, 5, man, 0.3)


def tijolo_nanquim(d):
    tij, cla, arg, esc = d.c
    d.fundo(arg, var=0.1)
    bs, bc, buracos, ln = [], [], [], []
    for row in range(8):
        y = row * 16
        off = 0 if row % 2 == 0 else 16
        for col in range(4):
            x = col * 32 + off
            p = ret(x + 1.6, y + 1.6, 28.8, 12.8)
            k = d.r.random()
            (buracos if k < 0.06 else bc if k < 0.3 else bs).append(p)
            d.traco(p, 1.1, fechado=True, amp=0.45, lote=ln)
    mb = d.formas(bs, 0.45)
    mc = d.formas(bc, 0.45)
    d.aguada(mb, tij, 0.97, borda=0.4)
    d.aguada(mc, cla, 0.97, borda=0.4)
    m = np.maximum(mb, mc)
    ly = (YY * U % 16) / 16
    d.hachura(m * liso(0.6, 0.95, ly), (1, 1), 48, 0.5, alfa=0.7, limiar=0.1)
    d.hachura(np.clip(rolar(m, 1.2, 1.8) - m, 0, 1), (1, -1), 56, 0.45, alfa=0.8, limiar=0.05)
    d.reticula(mc * liso(0.4, 0.8, d.ruido(4)) * 0.6, 40, cor=esc, alfa=0.6)
    if buracos:
        mh = d.formas(buracos, 0.6)
        d.aguada(mh, esc, 1, borda=0.2)
        d.hachura(mh, (1, 1), 40, 0.7, alfa=0.8, limiar=0.1)
        d.hachura(mh, (1, -1), 40, 0.6, alfa=0.7, limiar=0.1)
    d.pinta_lote(ln, None, 0.9)
    d.sujeira(4, 2, 4, esc, 0.3)


def _estrela(cx, cy, r1, r2, n, r):
    pts = []
    for i in range(2 * n):
        a = math.pi * i / n + r.uniform(-0.12, 0.12)
        rr = (r2 if i % 2 == 0 else r1) * r.uniform(0.85, 1.15)
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return pts


def parede_pichada(d):
    par, t1, t2, esc = d.c
    d.fundo(par, var=0.1)
    d.hachura(liso(0.4, 0.8, d.fbm(2, 2)), (1, -1), 30, 0.5, alfa=0.45)
    est = _estrela(64, 58, 20, 34, 12, d.r)
    m = d.forma(est, 0.6)
    d.aguada(m, t1, 0.97, borda=0.35)
    d.reticula(m * 0.55, 30, cor=t2, alfa=0.9)
    mi = d.forma(_estrela(64, 58, 9, 16, 9, d.r), 0.4)
    d.aguada(mi, t2, 0.97, borda=0.3)
    d.traco(est, 1.8, fechado=True, amp=0.3)
    es = []
    for x, y in sorted(est, key=lambda q: -q[1])[:3]:
        d.traco([(x, y - 1), (x + 0.4, y + d.r.uniform(8, 18))], 1.8, afina="base", lote=es)
    d.pinta_lote(es, t1, 0.95)
    for cx, cy, cor in ((14, 108, t2), (100, 112, t1), (110, 14, t2)):  # tags inventadas, contornadas
        pts = [(cx, cy)]
        for k in range(7):
            pts.append((cx + 4 * k + d.r.uniform(-2, 2), cy + 7 * math.sin(k * 1.9) + d.r.uniform(-1, 1)))
        d.traco(pts, 4.6, None, 1, amp=0.4, afina="ambos")
        d.traco(pts, 2.8, cor, 1, amp=0.2, afina="ambos")
        d.traco([(a, b - 0.8) for a, b in pts], 0.6, TD.rgb(P["papel"]), 0.7, amp=0.2)
    d.sujeira(4, 2, 4, esc, 0.3)


def zinco_riscado(d):
    met, cla, esc, fer = d.c
    d.fundo(met, var=0.08, dir_=math.pi / 2)
    ph = (XX * 8) % 1
    luz = 0.5 + 0.5 * np.cos(PI2 * (ph - 0.3))
    d.aguada(liso(0.75, 0.95, luz), cla, 0.75, borda=0.1, macio=0.4)
    d.reticula(liso(0.25, 0.0, luz) * 0.8 + 0.0, 44, cor=esc, alfa=0.8)
    d.hachura(liso(0.3, 0.05, luz), (0, 1), 64, 0.4, alfa=0.5, limiar=0.1)
    d.hachura(np.ones((S, S)), (1, 0), 8, 0.7, None, 0.8, limiar=-1, quebra=0.25, tremor=0.05, fase=0.12)
    ris, rb = [], []
    for _ in range(14):
        x, y = d.r.uniform(0, 128), d.r.uniform(0, 128)
        dx, dy = d.r.uniform(6, 16), d.r.uniform(-6, 6)
        d.traco([(x, y), (x + dx, y + dy)], 0.6, lote=ris)
        d.traco([(x, y + 0.6), (x + dx, y + dy + 0.6)], 0.35, lote=rb)
    d.pinta_lote(ris, cla, 0.85)
    d.pinta_lote(rb, None, 0.6)
    reb, es = [], []
    for x in range(0, 128, 16):
        reb.append(d.bolha(x + 2.4, 8, 1.6, 0.1, 10))
        if d.r.random() < 0.7:
            d.traco([(x + 2.4, 9), (x + 2.4 + d.r.uniform(-0.5, 0.5), 9 + d.r.uniform(8, 22))], 2.0, afina="ponta",
                    lote=es)
    d.pinta_lote(es, fer, 0.8)
    d.pinta_lote(reb, None, 0.95)
    mf = d.formas([d.bolha(d.r.uniform(0, 128), d.r.uniform(100, 128), d.r.uniform(6, 10), 0.5, alon=1.6)
                   for _ in range(4)], 0.6)
    d.aguada(mf, fer, 0.85, borda=0.5)
    d.reticula(mf * 0.6, 44, cor=TD.rgb(P["ferrugem_escura"]), alfa=0.8)


def vidro_impacto(d):
    vid, cla, esc = d.c
    d.fundo(vid, var=0.12)
    d.reticula(liso(0.4, 0.9, d.fbm(2, 2)) * 0.5, 40, cor=esc, alfa=0.6)
    ref = []
    for x0 in (10, 74):
        for k in range(5):
            x = x0 + k * 4 + d.r.uniform(-1, 1)
            ln_ = d.r.uniform(18, 40)
            d.traco([(x, 0 + k * 3), (x + ln_ * 0.7, ln_ * 0.7 + k * 3)], 1.4 - k * 0.2, lote=ref)
    d.pinta_lote(ref, cla, 0.8)
    ln, br = [], []
    for cx, cy, R, nr in ((64, 64, 58, 14), (12, 18, 20, 8)):
        ang = [PI2 * i / nr + d.r.uniform(-0.15, 0.15) for i in range(nr)]
        raios = []
        for a in ang:
            pts = []
            rr = 0
            while rr < R * d.r.uniform(0.7, 1.0):
                rr += d.r.uniform(4, 8)
                aa = a + d.r.uniform(-0.06, 0.06)
                pts.append((cx + rr * math.cos(aa), cy + rr * math.sin(aa)))
            raios.append([(cx, cy)] + pts)
            d.traco(raios[-1], 1.0, afina="ponta", amp=0.3, lote=ln)
            d.traco([(x + 0.8, y - 0.8) for x, y in raios[-1]], 0.5, afina="ponta", amp=0.3, lote=br)
        for k in (1, 2, 4):
            for i in range(nr):
                a, b = raios[i], raios[(i + 1) % nr]
                if len(a) > k and len(b) > k and d.r.random() < 0.8:
                    mx, my = (a[k][0] + b[k][0]) / 2, (a[k][1] + b[k][1]) / 2
                    mx, my = cx + (mx - cx) * 0.9, cy + (my - cy) * 0.9
                    d.traco([a[k], (mx, my), b[k]], 0.7, amp=0.2, lote=ln)
        mc = d.forma(d.bolha(cx, cy, R / 16 + 1.5, 0.4, 12, serr=0.3), 0.2)
        d.pinta(mc, d.tinta)
    d.pinta_lote(br, cla, 0.85)
    d.pinta_lote(ln, None, 0.95)


def tapume_madeira(d):
    mad, cla, esc, preg = d.c
    d.fundo(mad, var=0.08, dir_=math.pi / 2)
    tab = np.floor(XX * 4).astype(int)
    fases = np.array([d.r.uniform(0, PI2) for _ in range(4)])
    tons = np.array([d.r.uniform(-0.08, 0.08) for _ in range(4)])
    d.img = np.clip(d.img * (1 + tons[tab])[..., None], 0, 1)
    g = 24 * XX + 0.8 * np.sin(PI2 * 2 * YY + fases[tab]) + 0.3 * (d.ruido(3) - 0.5)
    d.aguada(liso(0.4, 0.5, g % 1) * (1 - liso(0.7, 0.8, g % 1)), cla, 0.6, borda=0.2, macio=0.4)
    d.isolinha(g, 0, 0.9, None, 0.85, periodo=1, quebra=0.3)
    lx = (XX * 4) % 1
    d.hachura(liso(0.72, 0.98, lx), (1, 3), 30, 0.5, alfa=0.7, limiar=0.1)
    fr = []
    for x in (0, 32, 64, 96):
        d.traco([(x, -6), (x, 134)], 2.2, afina=None, amp=0.5, lote=fr)
    d.pinta_lote(fr, d.tinta, 0.95)
    pg, br, es = [], [], []
    for x in (0, 32, 64, 96):
        for y in (14, 98):
            px_, py_ = x + 16 + d.r.uniform(-3, 3), y + d.r.uniform(-2, 2)
            pg.append(d.bolha(px_, py_, 1.7, 0.1, 10))
            br.append(d.bolha(px_ - 0.5, py_ - 0.5, 0.6, 0.1, 6))
            d.traco([(px_, py_ + 1.5), (px_ + 0.3, py_ + d.r.uniform(6, 14))], 1.6, afina="ponta", lote=es)
    d.pinta_lote(es, esc, 0.45)
    mp = d.pinta_lote(pg, preg, 1)
    d.pinta_lote(br, TD.rgb(P["papel"]), 0.9)
    d.pinta(np.clip(mp - rolar(mp, -0.6, -0.6), 0, 1), d.tinta)
    d.sujeira(4, 2, 5, esc, 0.3)


def asfalto_reticula(d):
    asf, cla, esc, fai = d.c
    d.fundo(asf, var=0.12)
    tom = d.fbm(2, 3)
    d.reticula(tom * 0.8, 40, cor=esc, alfa=0.75)
    d.reticula(liso(0.5, 0.9, 1 - tom) * 0.5, 40, cor=cla, alfa=0.5, ang=0.9)
    d.pontilhado(None, 700, (0.3, 0.8), cla, 0.6)
    xx = XX * U + 1.5 * (d.ruido(5) - 0.5)
    faixa = liso(54, 55, xx) * (1 - liso(71, 72, xx)) * np.clip((d.fbm(4, 2) - 0.32) / 0.1, 0, 1)
    d.aguada(faixa, fai, 0.92, borda=0.3, grao=0.45, macio=0.2)
    d.traco([(55, -6), (55, 134)], 0.6, afina=None, amp=0.4, alfa=0.5)
    d.traco([(71, -6), (71, 134)], 0.6, afina=None, amp=0.4, alfa=0.5)
    rem = d.bolha(98, 84, 16, 0.4, 30, alon=1.3)
    mr = d.forma(rem, 0.6)
    d.aguada(mr, esc, 0.9, borda=0.3)
    d.traco(rem, 0.9, fechado=True, amp=0.5)
    br = []
    for _ in range(5):
        x, y = 92 + d.r.uniform(-8, 8), 80 + d.r.uniform(-6, 6)
        d.traco([(x, y), (x + d.r.uniform(3, 7), y - d.r.uniform(1, 3))], 0.8, lote=br)
    d.pinta_lote(br, cla, 0.7)
    d.traco([(10, 6), (16, 14), (14, 22), (22, 30), (24, 42), (34, 50)], 1.1)
    d.traco([(16, 14), (26, 16), (30, 22)], 0.6)


def ferrugem_aguada(d):
    tin, fer, fes, cla = d.c
    d.fundo(tin, var=0.08)
    campo = d.fbm(2, 3)
    m = liso(0.55, 0.58, campo)
    d.aguada(m, fer, 0.95, borda=0.7, grao=0.4, macio=0.3)
    d.aguada(liso(0.68, 0.71, campo), fes, 0.9, borda=0.5, grao=0.4, macio=0.3)
    d.reticula(m * liso(0.55, 0.75, campo) * 0.7, 40, cor=fes, alfa=0.85)
    d.isolinha(campo, 0.565, 1.0, None, 0.9, quebra=0.12)
    d.isolinha(campo, 0.695, 0.6, None, 0.7, quebra=0.3)
    d.isolinha(campo, 0.5, 0.5, cla, 0.7, quebra=0.4)
    es = []
    for _ in range(6):
        x, y = d.r.uniform(0, 128), d.r.uniform(0, 128)
        if m[int(y * TD.K) % S, int(x * TD.K) % S] > 0.5:
            d.traco([(x, y), (x + 0.4, y + d.r.uniform(10, 22))], 2.0, afina="ponta", lote=es)
    d.pinta_lote(es, fer, 0.8)
    d.sombreado(0.3, (1, 1), 30, 0.62)


def cartaz_hq(d):
    par, pap, c1, c2 = d.c
    d.fundo(par, var=0.1)
    d.hachura(liso(0.4, 0.8, d.fbm(2, 2)), (1, 1), 30, 0.5, alfa=0.4)
    for x, y, w, h, ang, ca, cb in ((6, 6, 60, 76, 0.03, c1, c2), (70, 30, 52, 70, -0.05, c2, c1),
                                    (30, 90, 56, 44, 0.04, c1, c2)):
        cx, cy = x + w / 2, y + h / 2
        R = lambda pts: girar(pts, ang, cx, cy)  # noqa: E731
        pts = R(ret(x, y, w, h))
        d.pinta(d.forma([(a + 1.5, b + 2) for a, b in pts], 0.5) * 0.4, d.tinta)
        d.aguada(d.forma(pts, 0.6), pap, 0.97, borda=0.35)
        q1 = R(ret(x + 3, y + 3, w - 6, h * 0.45 - 3))
        q2 = R(ret(x + 3, y + h * 0.45 + 2, w * 0.5 - 4, h * 0.55 - 5))
        q3 = R(ret(x + w * 0.5 + 1, y + h * 0.45 + 2, w * 0.5 - 4, h * 0.55 - 5))
        m1 = d.forma(q1, 0.3)
        d.aguada(m1, ca, 0.95, borda=0.3)
        d.reticula(m1 * liso(0, 1, (YY * U - y) / (h * 0.45)) * 0.8, 36, alfa=0.85)
        bx, by = girar([(x + w * 0.62, y + h * 0.22)], ang, cx, cy)[0]
        bal = d.bolha(bx, by, w * 0.16, 0.08, 24, alon=1.5)
        rab = [(bx - 2, by + w * 0.1), (bx - 8, by + w * 0.28), (bx + 3, by + w * 0.12)]
        mb = np.maximum(d.forma(bal, 0.3), d.forma(rab, 0.2))
        d.pinta(mb, TD.rgb(P["papel"]))
        d.traco(bal, 0.8, fechado=True, amp=0.3)
        m3 = d.forma(q3, 0.3)
        d.aguada(m3, cb, 0.9, borda=0.3)
        qx, qy = girar([(x + w * 0.75, y + h * 0.72)], ang, cx, cy)[0]
        est = _estrela(qx, qy, w * 0.07, w * 0.16, 8, d.r)
        d.aguada(d.forma(est, 0.3), TD.rgb(P["alerta"]), 0.95, borda=0.3)
        d.traco(est, 0.7, fechado=True, amp=0.2)
        d.hachura(d.forma(q2, 0.3), (1, 1), 50, 0.5, alfa=0.7, limiar=0.1)
        for q in (q1, q2, q3):
            d.traco(q, 0.9, fechado=True, amp=0.3)
        d.traco(pts, 0.9, fechado=True, amp=0.5)
        ras = d.bolha(x + d.r.uniform(6, w - 6), y + h - 4, d.r.uniform(5, 8), 0.5, serr=0.3)
        d.aguada(d.forma(ras, 0.2), par, 1, borda=0.3, macio=0.2)
        d.traco(ras, 0.7, fechado=True, amp=0.2)
    d.sujeira(3, 2, 4, None, 0.25)


def porta_aco_rebites(d):
    aco, cla, esc, fer = d.c
    d.fundo(aco, var=0.07)
    lx, ly = (XX * U % 64) / 64, (YY * U % 64) / 64
    tom = liso(0.9, 1.7, lx + ly)
    d.reticula(tom * 0.75, 36, cor=esc, alfa=0.8)
    d.hachura(tom, (1, -1), 34, 0.45, alfa=0.5, limiar=0.6)
    d.aguada(liso(0.5, 0.1, lx + ly), cla, 0.45, borda=0.0, macio=0.3)
    ln, rb, rl, es = [], [], [], []
    for v in (0, 64):
        for k in (-1.5, 1.5):
            d.traco([(-6, v + k), (134, v + k)], 0.8, afina=None, amp=0.3, lote=ln)
            d.traco([(v + k, -6), (v + k, 134)], 0.8, afina=None, amp=0.3, lote=ln)
    for v in (0, 64):
        for t in range(4, 128, 8):
            for x, y in ((t, v + 5), (v + 5, t)):
                if (x % 64 < 4) or (y % 64 < 4):
                    continue
                rb.append(d.bolha(x, y, 1.7, 0.08, 12))
                rl.append(d.bolha(x - 0.5, y - 0.6, 0.7, 0.1, 6))
                if d.r.random() < 0.12:
                    d.traco([(x, y + 1.5), (x + 0.2, y + d.r.uniform(6, 14))], 1.6, afina="ponta", lote=es)
    d.pinta_lote(es, fer, 0.85)
    mr = d._mascara(rb)
    d.hachura(np.clip(rolar(mr, 1.0, 1.2) - mr, 0, 1), (1, 1), 80, 0.5, alfa=0.9, limiar=0.05)
    d.pinta(mr, aco)
    d.pinta(np.clip(mr - rolar(mr, -0.7, -0.7), 0, 1), d.tinta)
    d.pinta_lote(rl, cla, 0.95)
    d.pinta_lote(ln, None, 0.9)
    d.sujeira(3, 2, 5, fer, 0.4)


def muro_baleado(d):
    reb, cla, esc, tij = d.c
    d.fundo(reb, var=0.1, cor2=cla, quant2=0.3)
    d.hachura(liso(0.5, 0.85, d.fbm(2, 2)), (1, 1), 30, 0.5, alfa=0.5)
    ln, ra = [], []
    for _ in range(8):
        cx, cy, R = d.r.uniform(0, 128), d.r.uniform(0, 128), d.r.uniform(3, 6.5)
        lasca = d.bolha(cx, cy, R, 0.5, 20, serr=0.3)
        ml = d.forma(lasca, 0.2)
        d.aguada(ml, tij if R > 4.5 else cla, 0.95, borda=0.4, macio=0.2)
        d.reticula(ml * 0.6, 48, cor=esc, alfa=0.8)
        d.traco(lasca, 0.7, fechado=True, amp=0.2, lote=ln)
        fu = d.bolha(cx, cy, R * 0.3, 0.2, 10)
        mf = d.forma(fu, 0.1)
        d.pinta(mf, d.tinta)
        for _ in range(d.r.randint(4, 7)):
            a = d.r.uniform(0, PI2)
            r1, r2 = R * 0.9, R * d.r.uniform(1.6, 2.6)
            d.traco([(cx + r1 * math.cos(a), cy + r1 * math.sin(a)),
                     (cx + r2 * math.cos(a + 0.1), cy + r2 * math.sin(a + 0.1))], 0.6, afina="ponta", lote=ra)
    d.pinta_lote(ln, None, 0.9)
    d.pinta_lote(ra, None, 0.85)
    d.sujeira(3, 2, 4, esc, 0.25)


def fuligem_incendio(d):
    par, ful, esc, bra = d.c
    d.fundo(par, var=0.1)
    chamas = []
    for _ in range(8):
        x, y = d.r.uniform(0, 128), d.r.uniform(0, 128)
        w, h = d.r.uniform(6, 11), d.r.uniform(40, 62)
        pts = [(x - w, y)]
        for k in range(1, 6):
            t = k / 6
            pts.append((x - w * (1 - t) ** 0.7 + 4 * math.sin(k * 1.7) , y - h * t))
        pts.append((x + d.r.uniform(-3, 3), y - h))
        for k in range(5, 0, -1):
            t = k / 6
            pts.append((x + w * (1 - t) ** 0.7 + 4 * math.sin(k * 1.7 + 1), y - h * t))
        pts += [(x + w, y), (x + w * 0.6, y + 8), (x - w * 0.6, y + 8)]
        chamas.append(pts)
    m = d.formas(chamas, 1.0)
    m = np.clip(borrar(m, 2.5 * TD.K), 0, 1)
    d.aguada(m, ful, 0.9, borda=0.5, grao=0.4, macio=0.3)
    d.hachura(liso(0.3, 0.9, m), (1, 1), 40, 0.6, alfa=0.85, limiar=0.2)
    d.hachura(liso(0.5, 1.0, m), (1, -1), 40, 0.55, alfa=0.8, limiar=0.3)
    d.reticula(liso(0.05, 0.45, m) * (1 - liso(0.45, 0.7, m)) * 0.7, 40, cor=esc, alfa=0.8)
    ln = []
    for p in chamas:
        d.traco(p, 0.6, cor=TD.rgb(P["ferrugem_escura"]), fechado=True, amp=0.8, lote=ln)
    d.pinta_lote(ln, bra, 0.55)
    d.pontilhado(liso(0.2, 0.6, m), 300, (0.3, 0.8), bra, 0.85)
    d.traco([(90, 20), (96, 28), (95, 36), (102, 44)], 0.9)
    d.sujeira(4, 2, 5, esc, 0.4)


# =====================================================================================================
# ARMAS
# =====================================================================================================

def metal_brilho_hachura(d):
    met, cla, esc, bri = d.c
    d.fundo(met, var=0.06, dir_=0.0)
    tom = d.fbm(2, 3)
    d.hachura(tom, (1, 1), 34, 0.55, alfa=0.75, limiar=0.5)
    d.hachura(tom, (1, -1), 34, 0.5, alfa=0.7, limiar=0.65)
    d.reticula(liso(0.35, 0.6, tom) * 0.5, 44, cor=esc, alfa=0.7)
    fr = (XX - YY) % 1
    banda = liso(0.08, 0.11, fr) * (1 - liso(0.17, 0.2, fr))
    d.aguada(banda, cla, 0.6, borda=0.0, macio=0.3)
    d.hachura(banda, (2, 1), 70, 0.6, bri, 0.95, limiar=0.1, quebra=0.15)
    d.isolinha(fr, 0.16, 0.8, bri, 0.9, periodo=1, quebra=0.3)
    fino = liso(0.55, 0.57, fr) * (1 - liso(0.6, 0.62, fr))
    d.hachura(fino, (2, 1), 70, 0.45, bri, 0.8, limiar=0.1, quebra=0.3)


def madeira_veio_nanquim(d):
    mad, cla, esc, no_ = d.c
    nos = [(0.3, 0.3), (0.78, 0.72)]
    g = 11 * YY + 0.9 * np.sin(PI2 * XX) + 0.4 * np.sin(2 * PI2 * XX + 2)
    for kx, ky in nos:
        dx = (XX - kx + 0.5) % 1 - 0.5
        dy = (YY - ky + 0.5) % 1 - 0.5
        g = g + 0.9 * np.exp(-((dx * 1.2) ** 2 + (dy * 3) ** 2) / 0.004)
    g = g + 0.2 * (d.ruido(3) - 0.5)
    fr = g % 1
    d.fundo(mad, var=0.07, dir_=0.0)
    d.aguada(liso(0.35, 0.45, fr) * (1 - liso(0.65, 0.75, fr)), cla, 0.7, borda=0.25, macio=0.4)
    d.hachura(liso(0.75, 0.98, fr), (1, 4), 40, 0.5, alfa=0.65, limiar=0.1)
    d.isolinha(g, 0, 1.5, None, 0.95, periodo=1, quebra=0.12)
    d.isolinha(g, 0.5, 0.55, esc, 0.7, periodo=1, quebra=0.45)
    for kx, ky in nos:
        cx, cy = kx * 128, ky * 128
        d.aguada(d.forma(d.bolha(cx, cy, 3.5, 0.15, 20, alon=1.8), 0.3), no_, 1, borda=0.4, macio=0.3)
        d.traco(d.bolha(cx, cy, 3.5, 0.3, 20, alon=1.8, serr=0.1), 0.9, fechado=True, amp=0.3)
        d.hachura(d.forma(d.bolha(cx, cy, 3.5, 0.3, 20, alon=1.8), 0.3), (1, 1), 90, 0.5, alfa=0.8, limiar=0.05)
    d.reticula(liso(0.5, 0.85, d.fbm(2, 2)) * 0.4, 44, alfa=0.5)


def polimero_reticula(d):
    pol, cla, esc = d.c
    d.fundo(pol, var=0.05)
    tom = 0.5 + 0.5 * np.sin(PI2 * (2 * YY + 0.1))
    d.reticula(tom * 0.85, 40, cor=esc, alfa=0.85)
    d.aguada(liso(0.85, 1.0, 1 - tom), cla, 0.5, borda=0.0, macio=0.5)
    pan = [ret(14, 72, 100, 40)]
    mp = d.formas(pan, 0.4)
    d.pinta(mp * 0.5, TD.rgb(P["fuligem"]))
    d.pontilhado(mp, 2600, (0.4, 0.8), None, 0.9)
    d.pontilhado(mp, 900, (0.3, 0.5), cla, 0.7)
    d.traco(pan[0], 1.1, fechado=True, amp=0.4)
    d.traco([(15, 113.5), (114.5, 113.5), (114.5, 73)], 1.0, cla, 0.85, afina=None)
    br = []
    for y in (4, 36):
        d.traco([(-6, y), (134, y)], 1.0, afina=None, amp=0.3, lote=br)
    d.pinta_lote(br, cla, 0.7)
    d.traco([(-6, 52), (134, 52)], 0.6, afina=None, amp=0.3, alfa=0.7)
    d.sujeira(3, 2, 4, None, 0.3)


def lamina_reflexo(d):
    aco, cla, esc, bri = d.c
    d.fundo(aco, var=0.06, dir_=0.0)
    fr = (XX + 2 * YY) % 1
    escuro = liso(0.3, 0.36, fr) * (1 - liso(0.58, 0.64, fr))
    d.aguada(escuro, esc, 0.8, borda=0.3, macio=0.5)
    d.hachura(escuro, (1, 2), 60, 0.5, alfa=0.6, limiar=0.1)
    ref = []
    for k in range(9):
        y0 = d.r.uniform(0, 128)
        x0 = d.r.uniform(0, 128)
        for j in range(d.r.randint(2, 4)):
            L = d.r.uniform(14, 34)
            d.traco([(x0 + j * 2.4, y0 + j * 1.2), (x0 + j * 2.4 + L, y0 + j * 1.2 - L * 0.5)], 1.6 - j * 0.35, lote=ref)
    d.pinta_lote(ref, bri, 0.9)
    d.isolinha(fr, 0.8, 0.7, cla, 0.8, periodo=1, quebra=0.3)
    d.traco([(-6, 100), (134, 100)], 1.0, afina=None, amp=0.3)
    d.traco([(-6, 101.6), (134, 101.6)], 0.8, cla, 0.9, afina=None, amp=0.3)
    d.reticula(liso(100, 104, YY * U) * 0.5, 48, cor=esc, alfa=0.7)
    d.sujeira(2, 2, 4, esc, 0.25)


def fita_adesiva(d):
    fit, cla, esc, fun = d.c
    d.fundo(fun, var=0.08)
    d.hachura(np.ones((S, S)), (1, 1), 40, 0.4, alfa=0.35, limiar=-1)
    # tiras com inclinação 0.25 a cada 32: a tira deslocada 128 para baixo cai sobre a vizinha -> emenda
    tiras = [[(x0, y0), (x0 + 20, y0), (x0 + 20 + 96, y0 + 384), (x0 + 96, y0 + 384)] for x0 in (-48, -16, 16, 48)
             for y0 in (-128,)]
    m = d.formas(tiras, 0.6)
    d.pinta(np.clip(rolar(borrar(m, 2), 1.5, 1.5) - m, 0, 1) * 0.8, d.tinta)
    d.aguada(m, fit, 0.96, borda=0.35, grao=0.3)
    d.reticula(m * liso(0.4, 0.8, d.ruido(4)) * 0.5, 44, cor=esc, alfa=0.7)
    ln, rg, br = [], [], []
    for p in tiras:
        d.traco([p[0], p[3]], 1.0, afina=None, amp=0.5, lote=ln)
        d.traco([p[1], p[2]], 1.0, afina=None, amp=0.5, lote=ln)
        d.traco([(p[1][0] - 1.2, p[1][1]), (p[2][0] - 1.2, p[2][1])], 0.8, afina=None, amp=0.4, lote=br)
    for _ in range(26):
        y = d.r.uniform(0, 128)
        x0 = d.r.choice((-48, -16, 16, 48)) + (y + 128) * 0.25
        xa = x0 + d.r.uniform(3, 10)
        d.traco([(xa, y), (xa + d.r.uniform(4, 8), y + d.r.uniform(-2, 2))], 0.55, lote=rg)
        d.traco([(xa, y - 0.8), (xa + 5, y - 0.8)], 0.5, lote=br)
    d.pinta_lote(br, cla, 0.75)
    d.pinta_lote(rg, None, 0.7)
    d.pinta_lote(ln, None, 0.9)


def corrosao_pontilhada(d):
    met, fer, fes, cla = d.c
    d.fundo(met, var=0.08)
    campo = d.fbm(2, 3)
    m = liso(0.45, 0.6, campo)
    d.aguada(m, fer, 0.8, borda=0.5, grao=0.45, macio=0.6)
    d.reticula(m * 0.8, 48, cor=fes, alfa=0.85)
    furos, aros = [], []
    for _ in range(90):
        x, y = d.r.uniform(0, 128), d.r.uniform(0, 128)
        if m[int(y * TD.K) % S, int(x * TD.K) % S] < d.r.random():
            continue
        r_ = d.r.uniform(0.5, 1.8)
        aros.append(d.bolha(x, y, r_ * 1.8, 0.3, 10))
        furos.append(d.bolha(x, y, r_, 0.3, 10))
    d.pinta_lote(aros, fer, 0.8)
    d.pinta_lote(furos, None, 0.95)
    d.isolinha(campo, 0.5, 0.8, None, 0.8, quebra=0.25)
    br = []
    for _ in range(8):
        x, y = d.r.uniform(0, 128), d.r.uniform(0, 128)
        d.traco([(x, y), (x + d.r.uniform(6, 14), y + d.r.uniform(-1, 1))], 0.7, lote=br)
    d.pinta_lote(br, cla, 0.6)


def camuflagem_traco(d):
    base, m1, m2, esc = d.c
    d.fundo(base, var=0.08)
    for cor, n, rr, dr in ((m1, 5, (14, 22), (1, 1)), (m2, 6, (8, 13), (1, -1))):
        bs = [d.bolha(d.r.uniform(0, 128), d.r.uniform(0, 128), d.r.uniform(*rr), 0.55, 36, alon=1.6,
                      ang=d.r.uniform(-0.7, -0.2)) for _ in range(n)]
        m = d.formas(bs, 1.0)
        d.aguada(m, cor, 0.5, borda=0.2, macio=0.6)
        d.hachura(m, dr, 36, 1.6, cor, 0.95, limiar=0.1, quebra=0.18, tremor=0.3)
        ln = []
        for p in bs:
            a = d.r.randint(0, 35)
            d.traco([p[(a + i) % 36] for i in range(d.r.randint(10, 24))], 0.7, amp=0.4, lote=ln)
        d.pinta_lote(ln, None, 0.8)
    d.reticula(liso(0.5, 0.85, d.fbm(2, 2)) * 0.5, 40, cor=esc, alfa=0.6)


def cano_fuligem(d):
    met, cla, esc, ful = d.c
    d.fundo(met, var=0.06, dir_=0.0)
    luz = 0.5 + 0.5 * np.cos(PI2 * (YY - 0.3))
    d.reticula(liso(0.5, 0.0, luz) * 0.9, 40, cor=esc, alfa=0.85)
    d.hachura(liso(0.35, 0.0, luz), (0, 1), 64, 0.5, alfa=0.6, limiar=0.1)
    d.aguada(liso(0.85, 0.98, luz), cla, 0.8, borda=0.0, macio=0.4)
    d.hachura(liso(0.9, 1.0, luz), (1, 0), 64, 0.5, TD.rgb(P["papel"]), 0.8, limiar=0.1, quebra=0.3)
    nuv = [d.bolha(d.r.uniform(0, 128), d.r.uniform(0, 128), d.r.uniform(10, 18), 0.5, 30, alon=2.4)
           for _ in range(4)]
    m = np.clip(borrar(d.formas(nuv, 0.8), 3 * TD.K), 0, 1)
    d.aguada(m, ful, 0.85, borda=0.3, grao=0.45, macio=0.2)
    d.hachura(liso(0.2, 0.8, m), (2, 1), 48, 0.5, alfa=0.8, limiar=0.2)
    d.hachura(liso(0.4, 1.0, m), (2, -1), 48, 0.45, alfa=0.7, limiar=0.3)
    an = []
    for x in (40, 104):
        d.traco([(x, -6), (x, 134)], 1.0, afina=None, amp=0.4, lote=an)
        d.traco([(x + 2, -6), (x + 2, 134)], 0.7, cor=cla, afina=None, amp=0.4)
    d.pinta_lote(an, None, 0.9)


def tinta_descascada_arma(d):
    tin, met, esc, cla = d.c
    d.fundo(tin, var=0.08)
    d.reticula(liso(0.45, 0.8, d.fbm(2, 2)) * 0.5, 44, cor=esc, alfa=0.6)
    las = [d.bolha(d.r.uniform(0, 128), d.r.uniform(0, 128), d.r.uniform(5, 10), 0.6, 24, alon=1.5, serr=0.25)
           for _ in range(6)]
    ml = d.formas(las, 0.2)
    d.aguada(ml, met, 1, borda=0.2, macio=0.2)
    d.hachura(ml, (2, 1), 60, 0.4, esc, 0.6, limiar=0.1)
    d.hachura(np.clip(rolar(ml, 0, 1.6) - ml, 0, 1) + ml * (1 - rolar(ml, 0, 1.6)), (1, 1), 80, 0.5, alfa=0.85,
              limiar=0.05)
    cu, ln = [], []
    for p in las:
        topo = sorted(p, key=lambda q: q[1])[:6]
        topo.sort()
        enrolo = [(x, y - 0.5) for x, y in topo] + [(x, y - 3.2) for x, y in reversed(topo)]
        cu.append(enrolo)
        d.traco(p, 0.8, fechado=True, amp=0.15, lote=ln)
        d.traco(enrolo, 0.6, fechado=True, amp=0.15, lote=ln)
    d.aguada(d.formas(cu, 0.2), cla, 0.95, borda=0.3, macio=0.2)
    d.pinta_lote(ln, None, 0.9)
    d.traco([(10, 60), (18, 62), (24, 58), (34, 61)], 0.5, alfa=0.7)
    d.traco([(80, 110), (88, 106), (96, 109)], 0.5, alfa=0.7)


def couro_costura(d):
    cou, cla, esc, lin = d.c
    d.fundo(cou, var=0.1, cor2=cla, quant2=0.25)
    d.pontilhado(None, 900, (0.3, 0.6), None, 0.4)
    ln, pt, rg = [], [], []
    for y0 in (36, 100):
        d.traco([(-6, y0), (134, y0)], 1.2, afina=None, amp=0.5, lote=ln)
        for x in range(0, 128, 6):
            d.traco([(x, y0 - 4), (x + 4, y0 + 4)], 1.2, amp=0.1, lote=pt)
            d.traco([(x + 4, y0 - 4), (x, y0 + 4)], 1.2, amp=0.1, lote=pt)
        for k in range(10):
            x = d.r.uniform(0, 128)
            d.traco([(x, y0 + 6), (x + d.r.uniform(-2, 2), y0 + d.r.uniform(12, 20))], 0.6, lote=rg)
            d.traco([(x + 3, y0 - 6), (x + 3 + d.r.uniform(-2, 2), y0 - d.r.uniform(10, 16))], 0.5, lote=rg)
    d.hachura(liso(5, 0, np.minimum(np.abs(YY * U - 36), np.abs(YY * U - 100))), (1, 1), 48, 0.5, alfa=0.6,
              limiar=0.1)
    d.pinta_lote(ln, None, 0.9)
    d.pinta_lote(pt, lin, 1)
    d.pinta_lote(rg, None, 0.55)
    d.reticula(liso(0.5, 0.85, d.fbm(2, 2)) * 0.5, 44, cor=esc, alfa=0.6)


def latao_municao(d):
    lat, cla, esc, pon = d.c
    d.fundo(TD.rgb(P["fuligem"]), var=0.08)
    d.hachura(np.ones((S, S)), (1, 1), 40, 0.45, alfa=0.5, limiar=-1)
    corpos, pontas, ln, br = [], [], [], []
    for row in (0, 64):
        for col in range(8):
            x = col * 16
            corpo = ret(x + 3, row + 18, 10, 42)
            ponta = [(x + 4, row + 18), (x + 4.5, row + 10), (x + 8, row + 3), (x + 11.5, row + 10), (x + 12, row + 18)]
            corpos.append(corpo)
            pontas.append(ponta)
            d.traco(corpo, 0.9, fechado=True, amp=0.3, lote=ln)
            d.traco(ponta, 0.9, fechado=True, amp=0.3, lote=ln)
            d.traco([(x + 3, row + 54), (x + 13, row + 54)], 0.6, afina=None, lote=ln)
            d.traco([(x + 5.5, row + 21), (x + 5.5, row + 52)], 1.4, lote=br)
            d.traco([(x + 7, row + 24), (x + 7, row + 40)], 0.6, lote=br)
            d.traco([(x + 6, row + 9), (x + 7.5, row + 5)], 0.8, lote=br)
    mc = d.formas(corpos, 0.3)
    mp = d.formas(pontas, 0.3)
    d.aguada(mc, lat, 1, borda=0.35, macio=0.2)
    d.aguada(mp, pon, 1, borda=0.35, macio=0.2)
    lx = (XX * 8) % 1
    d.reticula(np.maximum(mc, mp) * liso(0.55, 0.85, lx) * 0.8, 64, cor=esc, alfa=0.85)
    d.hachura(np.maximum(mc, mp) * liso(0.7, 0.85, lx), (0, 1), 90, 0.45, alfa=0.7, limiar=0.1)
    d.pinta_lote(br, cla, 0.95)
    d.pinta_lote(ln, None, 0.95)


def arranhoes_desgaste(d):
    tin, met, esc, cla = d.c
    d.fundo(tin, var=0.08)
    d.reticula(liso(0.45, 0.8, d.fbm(2, 2)) * 0.55, 44, cor=esc, alfa=0.6)
    borda = liso(0.62, 0.7, d.fbm(3, 2)) * np.clip((d.ruido(9) - 0.3) / 0.15, 0, 1)
    d.aguada(borda, met, 0.95, borda=0.2, grao=0.4, macio=0.2)
    d.isolinha(borda, 0.5, 0.5, None, 0.6, quebra=0.3)
    ri, sb = [], []
    for _ in range(7):
        cx, cy = d.r.uniform(0, 128), d.r.uniform(0, 128)
        ang = d.r.uniform(-0.6, 0.6)
        for _ in range(d.r.randint(5, 10)):
            ox, oy = d.r.uniform(-5, 5), d.r.uniform(-5, 5)
            L = d.r.uniform(6, 18)
            a = ang + d.r.uniform(-0.08, 0.08)
            p0 = (cx + ox, cy + oy)
            p1 = (cx + ox + L * math.cos(a), cy + oy + L * math.sin(a))
            w = d.r.uniform(0.4, 0.9)
            d.traco([p0, p1], w, lote=ri)
            d.traco([(p0[0], p0[1] + 0.6), (p1[0], p1[1] + 0.6)], w * 0.6, lote=sb)
    d.pinta_lote(sb, None, 0.7)
    d.pinta_lote(ri, met, 0.95)
    d.pinta_lote(ri[: len(ri) // 3], cla, 0.6)
    d.sujeira(3, 2, 4, esc, 0.3)


# =====================================================================================================
# catálogo: grupo -> [(nome, função, uso, [(variação, [cores da PALETA])])]
# =====================================================================================================

GRUPOS = {
    "predios": [
        ("concreto_hachura", concreto_hachura, "parede de concreto aparente (fôrma e furos de tirante), viaduto", [
            ("cinza", cs("concreto", "poeira", "fuligem", "ferrugem_escura")),
            ("areia", cs("poeira", "papel", "concreto", "ferrugem")),
            ("escuro", cs("fuligem", "concreto", "nanquim", "ferrugem")),
        ]),
        ("tijolo_nanquim", tijolo_nanquim, "muro e casa de tijolo baiano/maciço, desenhado a nanquim", [
            ("barro", cs("ferrugem", "vermelho_hq", "poeira", "ferrugem_escura")),
            ("queimado", cs("ferrugem_escura", "ferrugem", "concreto", "fuligem")),
            ("caiado", cs("papel", "poeira", "concreto", "concreto")),
        ]),
        ("parede_pichada", parede_pichada, "muro de rua com explosão estilo HQ e tags inventadas (sem texto real)", [
            ("vermelho", cs("concreto", "vermelho_hq", "alerta", "fuligem")),
            ("alerta", cs("poeira", "alerta", "vermelho_hq", "ferrugem_escura")),
            ("noturno", cs("fuligem", "alerta", "aco", "nanquim")),
        ]),
        ("zinco_riscado", zinco_riscado, "telhado e barraco de zinco ondulado, riscado e enferrujado", [
            ("aco", cs("aco", "papel", "fuligem", "ferrugem")),
            ("velho", cs("concreto", "poeira", "fuligem", "ferrugem")),
            ("pintado", cs("oliva", "poeira", "fuligem", "ferrugem")),
        ]),
        ("vidro_impacto", vidro_impacto, "vitrine e janela estilhaçada (linhas de impacto e reflexo em traços)", [
            ("frio", cs("aco", "papel", "fuligem")),
            ("sujo", cs("concreto", "poeira", "fuligem")),
            ("noite", cs("fuligem", "aco", "nanquim")),
        ]),
        ("tapume_madeira", tapume_madeira, "tapume de tábuas pregadas em porta/janela de casa abandonada", [
            ("madeira", cs("madeira", "poeira", "ferrugem_escura", "aco")),
            ("clara", cs("poeira", "papel", "madeira", "aco")),
            ("pintada", cs("oliva", "poeira", "fuligem", "ferrugem")),
        ]),
        ("asfalto_reticula", asfalto_reticula, "rua e estacionamento: retícula de asfalto, faixa e remendo", [
            ("cinza", cs("concreto", "poeira", "fuligem", "alerta")),
            ("escuro", cs("fuligem", "concreto", "nanquim", "papel")),
            ("terra", cs("madeira", "poeira", "ferrugem_escura", "alerta")),
        ]),
        ("ferrugem_aguada", ferrugem_aguada, "chapa, contêiner e caixa d'água: ferrugem em aguada com contorno", [
            ("aco", cs("aco", "ferrugem", "ferrugem_escura", "papel")),
            ("oliva", cs("oliva", "ferrugem", "ferrugem_escura", "poeira")),
            ("alerta", cs("alerta", "ferrugem", "ferrugem_escura", "papel")),
        ]),
        ("cartaz_hq", cartaz_hq, "tapume e poste com páginas de quadrinho coladas e rasgadas (balão vazio)", [
            ("vermelho", cs("concreto", "papel", "vermelho_hq", "aco")),
            ("oliva", cs("poeira", "papel", "oliva", "ferrugem")),
            ("noite", cs("fuligem", "poeira", "aco", "vermelho_hq")),
        ]),
        ("porta_aco_rebites", porta_aco_rebites, "porta de abrigo/bunker, contêiner e caminhão blindado", [
            ("aco", cs("aco", "papel", "fuligem", "ferrugem")),
            ("oliva", cs("oliva", "poeira", "fuligem", "ferrugem")),
            ("vermelha", cs("vermelho_hq", "poeira", "ferrugem_escura", "ferrugem")),
        ]),
        ("muro_baleado", muro_baleado, "muro de reboco com marcas de bala mostrando o tijolo", [
            ("reboco", cs("poeira", "papel", "fuligem", "ferrugem")),
            ("cinza", cs("concreto", "poeira", "fuligem", "ferrugem")),
            ("pintado", cs("alerta", "papel", "ferrugem_escura", "ferrugem")),
        ]),
        ("fuligem_incendio", fuligem_incendio, "parede depois de incêndio: línguas de fuligem e brasa", [
            ("reboco", cs("poeira", "fuligem", "nanquim", "alerta")),
            ("tijolo", cs("ferrugem", "fuligem", "nanquim", "alerta")),
            ("concreto", cs("concreto", "fuligem", "nanquim", "vermelho_hq")),
        ]),
    ],
    "armas": [
        ("metal_brilho_hachura", metal_brilho_hachura, "ferrolho, cano e corpo de metal escuro com brilho de HQ", [
            ("aco", cs("aco", "concreto", "fuligem", "papel")),
            ("oxidado", cs("fuligem", "aco", "nanquim", "poeira")),
            ("latao", cs("madeira", "alerta", "ferrugem_escura", "papel")),
        ]),
        ("madeira_veio_nanquim", madeira_veio_nanquim, "coronha, guarda-mão e cabo de machado com veio a nanquim", [
            ("nogueira", cs("madeira", "poeira", "ferrugem_escura", "fuligem")),
            ("clara", cs("poeira", "papel", "madeira", "ferrugem_escura")),
            ("avermelhada", cs("ferrugem", "alerta", "ferrugem_escura", "fuligem")),
        ]),
        ("polimero_reticula", polimero_reticula, "pistola, carregador e coronha de polímero com área de pegada", [
            ("preto", cs("fuligem", "concreto", "nanquim")),
            ("oliva", cs("oliva", "poeira", "fuligem")),
            ("areia", cs("poeira", "papel", "madeira")),
        ]),
        ("lamina_reflexo", lamina_reflexo, "faca, facão e machadinha: aço com reflexo em traços e fio", [
            ("aco", cs("aco", "papel", "fuligem", "papel")),
            ("escuro", cs("fuligem", "aco", "nanquim", "poeira")),
            ("bronze", cs("madeira", "alerta", "ferrugem_escura", "papel")),
        ]),
        ("fita_adesiva", fita_adesiva, "cabo enrolado com fita (arma improvisada, taco, cano)", [
            ("prata", cs("concreto", "papel", "fuligem", "madeira")),
            ("preta", cs("fuligem", "concreto", "nanquim", "aco")),
            ("alerta", cs("alerta", "papel", "ferrugem_escura", "fuligem")),
        ]),
        ("corrosao_pontilhada", corrosao_pontilhada, "arma achada no lixo: corrosão em pontos com retícula", [
            ("aco", cs("aco", "ferrugem", "ferrugem_escura", "papel")),
            ("escuro", cs("fuligem", "ferrugem", "ferrugem_escura", "poeira")),
            ("oliva", cs("oliva", "ferrugem", "ferrugem_escura", "poeira")),
        ]),
        ("camuflagem_traco", camuflagem_traco, "corpo de fuzil pintado à mão: camuflagem em traço solto", [
            ("mata", cs("oliva", "madeira", "fuligem", "nanquim")),
            ("deserto", cs("poeira", "madeira", "concreto", "ferrugem_escura")),
            ("cidade", cs("concreto", "aco", "fuligem", "nanquim")),
        ]),
        ("cano_fuligem", cano_fuligem, "cano e escapamento com fuligem em hachura e anel de reforço", [
            ("aco", cs("aco", "papel", "fuligem", "nanquim")),
            ("queimado", cs("ferrugem_escura", "alerta", "fuligem", "nanquim")),
            ("oliva", cs("oliva", "poeira", "fuligem", "nanquim")),
        ]),
        ("tinta_descascada_arma", tinta_descascada_arma, "arma pintada com a tinta lascando e enrolando", [
            ("oliva", cs("oliva", "aco", "fuligem", "poeira")),
            ("vermelha", cs("vermelho_hq", "aco", "ferrugem_escura", "papel")),
            ("alerta", cs("alerta", "aco", "fuligem", "papel")),
        ]),
        ("couro_costura", couro_costura, "cabo de faca, empunhadura, bainha e coldre com costura desenhada", [
            ("marrom", cs("madeira", "poeira", "ferrugem_escura", "papel")),
            ("vermelho", cs("ferrugem", "alerta", "ferrugem_escura", "papel")),
            ("preto", cs("fuligem", "concreto", "nanquim", "alerta")),
        ]),
        ("latao_municao", latao_municao, "cinto de munição, caixa de balas e detalhe de latão", [
            ("latao", cs("alerta", "papel", "madeira", "aco")),
            ("cobre", cs("ferrugem", "alerta", "ferrugem_escura", "concreto")),
            ("aco", cs("aco", "papel", "fuligem", "alerta")),
        ]),
        ("arranhoes_desgaste", arranhoes_desgaste, "qualquer arma muito usada: arranhões em traço e beira gasta", [
            ("oliva", cs("oliva", "aco", "fuligem", "papel")),
            ("preta", cs("fuligem", "aco", "nanquim", "papel")),
            ("areia", cs("poeira", "aco", "madeira", "papel")),
        ]),
    ],
}

TITULOS = {"predios": "PRÉDIOS", "armas": "ARMAS"}
FUNCOES = {n: f for g in GRUPOS.values() for n, f, *_ in g}
NOME_HEX = {h: n for n, h, _ in PALETA}


def amostra(pred, arma, w=300, h=210, semente=0):
    """Cena: parede (prédio) ao fundo e uma silhueta de fuzil com a textura de arma, contornada a nanquim."""
    img = Image.new("RGB", (w, h))
    for x in range(0, w, U):
        for y in range(0, h, U):
            img.paste(pred.convert("RGB"), (x, y))
    tex = Image.new("RGB", (w, h))
    for x in range(0, w, U):
        for y in range(0, h, U):
            tex.paste(arma.convert("RGB"), (x, y))
    pecas = [
        [(40, 92), (200, 92), (200, 112), (40, 112)],                       # corpo
        [(200, 97), (285, 97), (285, 106), (200, 106)],                     # cano
        [(40, 92), (8, 100), (8, 140), (28, 140), (58, 112)],               # coronha
        [(120, 112), (146, 112), (152, 160), (128, 164)],                   # carregador
        [(78, 112), (96, 112), (90, 146), (72, 146)],                       # empunhadura
        [(150, 86), (185, 86), (185, 92), (150, 92)],                       # alça
    ]
    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    for p in pecas:
        md.polygon(p, fill=255)
    sombra = Image.new("L", (w, h), 0)
    sd = ImageDraw.Draw(sombra)
    for p in pecas:
        sd.polygon([(x + 6, y + 7) for x, y in p], fill=120)
    img.paste(Image.new("RGB", (w, h), TD._hexrgb(NANQUIM)), (0, 0), sombra)
    img.paste(tex, (0, 0), mask)
    d = ImageDraw.Draw(img)
    for p in pecas:
        d.line(p + [p[0]], fill=TD._hexrgb(NANQUIM), width=3, joint="curve")
    d.line([(60, 99), (190, 99)], fill=TD._hexrgb(P["papel"]), width=1)
    return img


def identidade(imgs, arq):
    marg = 20
    W = 1000
    sheet = Image.new("RGB", (W, 1110), (32, 28, 24))
    d = ImageDraw.Draw(sheet)
    ft, f1, f2 = TD.TP.fonte(24, True), TD.TP.fonte(15, True), TD.TP.fonte(12)
    d.text((marg, 14), "IDENTIDADE VISUAL — QUADRINHO PÓS-APOCALÍPTICO (proposta)", fill=(230, 210, 170), font=ft)
    d.text((marg, 50), "Uma paleta só (12 cores) para prédios e armas. Traço, hachura e retícula sempre no nanquim #1c1714.",
           fill=(170, 160, 140), font=f2)
    cw, ch = 150, 100
    for i, (nome, hx, uso) in enumerate(PALETA):
        x0 = marg + (i % 6) * (cw + 12)
        y0 = 80 + (i // 6) * (ch + 100)
        d.rectangle([x0, y0, x0 + cw, y0 + ch], fill=TD._hexrgb(hx), outline=(10, 8, 6), width=2)
        d.text((x0, y0 + ch + 6), nome, fill=(235, 225, 205), font=f1)
        d.text((x0, y0 + ch + 26), hx, fill=(190, 180, 160), font=f2)
        palavras, linha, ly = uso.split(), "", y0 + ch + 42
        for p in palavras:
            if len(linha + " " + p) > 24:
                d.text((x0, ly), linha.strip(), fill=(140, 132, 116), font=TD.TP.fonte(10))
                ly += 12
                linha = ""
            linha += " " + p
        d.text((x0, ly), linha.strip(), fill=(140, 132, 116), font=TD.TP.fonte(10))
    pares = [(("predios", "tijolo_nanquim", "barro"), ("armas", "madeira_veio_nanquim", "nogueira")),
             (("predios", "concreto_hachura", "cinza"), ("armas", "metal_brilho_hachura", "aco")),
             (("predios", "parede_pichada", "vermelho"), ("armas", "fita_adesiva", "alerta")),
             (("predios", "zinco_riscado", "velho"), ("armas", "camuflagem_traco", "mata")),
             (("predios", "porta_aco_rebites", "oliva"), ("armas", "tinta_descascada_arma", "vermelha")),
             (("predios", "fuligem_incendio", "reboco"), ("armas", "latao_municao", "latao"))]
    y0 = 530
    d.text((marg, y0 - 30), "AMOSTRAS: prédio ao fundo + arma na frente, mesma caneta e mesma paleta", fill=(230, 210, 170),
           font=f1)
    for i, (p, a) in enumerate(pares):
        x = marg + (i % 3) * (310 + 12)
        y = y0 + (i // 3) * (210 + 50)
        sheet.paste(amostra(imgs[p], imgs[a]), (x, y))
        d.rectangle([x, y, x + 299, y + 209], outline=(10, 8, 6), width=3)
        d.text((x, y + 214), f"{p[1]}_{p[2]}", fill=(235, 225, 205), font=TD.TP.fonte(12, True))
        d.text((x, y + 230), f"+ {a[1]}_{a[2]}", fill=(190, 180, 160), font=f2)
    sheet.save(arq)


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    so = set(sys.argv[1:])
    md = ["# Identidade visual QUADRINHO — texturas e cores", "",
          "Gerado por `ferramentas/texturas_quadrinho.py`. **Só proposta: nada disto está aplicado no jogo.**", "",
          "## Paleta única de identidade (12 cores)", "",
          "Prédios e armas usam só estas cores (as variações são combinações delas); o traço, a hachura e a",
          "retícula são sempre no **nanquim**. A aguada e o grão do papel criam tons intermediários na imagem final.",
          "", "| cor | hex | uso |", "|---|---|---|"]
    md += [f"| {n} | `{h}` | {u} |" for n, h, u in PALETA]
    md.append("")
    imgs = {}
    for grupo, texs in GRUPOS.items():
        md += ["## " + TITULOS[grupo], ""]
        linhas = []
        for nome, _f, uso, vars_ in texs:
            if so and nome not in so:
                continue
            md += [f"### {nome}", f"Uso sugerido: {uso}.", ""]
            vs = []
            for var, cores in vars_:
                img = TD.render(nome, cores, FUNCOES, tinta=NANQUIM)
                img.save(os.path.join(SAIDA, f"{grupo}_{nome}_{var}.png"))
                imgs[(grupo, nome, var)] = img
                principais, frac = TD.cores_principais(img)
                vs.append((var, img, principais))
                nomes = " + ".join(dict.fromkeys(["nanquim"] + [NOME_HEX[h] for h in cores]))
                md.append(f"- **{var}** — paleta: {nomes}. Cores principais na imagem: "
                          + " ".join(f"`{c}` ({p * 100:.0f}%)" for c, p in zip(principais, frac)))
                print("ok", grupo, nome, var, flush=True)
            md.append("")
            linhas.append((nome, vs))
        if linhas and not so:
            TD.folha("QUADRINHO — " + TITULOS[grupo] + " (identidade visual, proposta)", linhas,
                     os.path.join(SAIDA, grupo + ".png"))
    if not so:
        identidade(imgs, os.path.join(SAIDA, "identidade.png"))
        open(os.path.join(SAIDA, "CORES.md"), "w", encoding="utf-8").write("\n".join(md))
    print("ok:", len(imgs), "imagens")
