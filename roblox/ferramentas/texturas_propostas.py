#!/usr/bin/env python3
"""PROPOSTAS de texturas novas "Poeira Pintada" (NÃO aplicadas no jogo): prédios/cidade, armas e roupas.

Mesmo estilo de ferramentas/texturas.py (importa Tela/hexc de lá, sem alterar nada):
  - 16x16 ou 32x32 (8x8 no serrilhado), 4 a 6 cores por imagem, emenda lado a lado;
  - sem contorno preto, escuro só em frestas/juntas, realce de 1 px em cima, desgaste em manchas de 2-4 px;
  - sementes fixas: rodar de novo dá as mesmas imagens. Cada textura tem 3 variações de cor (mesmo desenho).

Uso: python3 ferramentas/texturas_propostas.py
  -> texturas/propostas/<grupo>_<nome>_<variacao>.png (tamanho original)
  -> texturas/propostas/predios.png, armas.png, personagens.png (folhas de amostras)
  -> texturas/propostas/CORES.md (cores em hex de cada variação + cores novas fora da paleta atual)
"""
import math
import os
import random
import re
import sys

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True  # não mexer no __pycache__ versionado do texturas.py
sys.path.insert(0, AQUI)
from texturas import Tela, hexc  # noqa: E402

SAIDA = os.path.join(AQUI, "..", "texturas", "propostas")
IDENTIDADE = os.path.join(AQUI, "..", "IDENTIDADE_VISUAL.md")


def ret(t, x0, y0, w, h, cor):
    for x in range(x0, x0 + w):
        for y in range(y0, y0 + h):
            t.p(x, y, cor)


def mascara(t, linhas, ox, oy, mapa):
    for y, lin in enumerate(linhas):
        for x, ch in enumerate(lin):
            if ch in mapa:
                t.p(ox + x, oy + y, mapa[ch])


def bolha(t, r, cx, cy, raio, cor):
    """Mancha grande e lisa de borda torta (raio muda com o ângulo); dá a volta na borda."""
    f1, f2, fase = r.randint(2, 3), r.randint(4, 5), r.uniform(0, 6.3)
    for y in range(-raio - 3, raio + 4):
        for x in range(-raio - 3, raio + 4):
            a = math.atan2(y, x)
            rr = raio + 1.4 * math.sin(f1 * a + fase) + 0.8 * math.sin(f2 * a)
            if math.hypot(x, y * 1.2) < rr:
                t.p(cx + x, cy + y, cor)


def troca(t, de, para):
    """Troca uma cor por outra na imagem toda."""
    a = hexc(de)
    for y in range(t.h):
        for x in range(t.w):
            if t.px[x, y] == a:
                t.p(x, y, para)


# =====================================================================================================
# PRÉDIOS / CIDADE (4 px por stud: 32 px = 8 studs, 16 px = 4 studs)
# =====================================================================================================

def azulejo(c):
    """[rejunte, esmalte, desenho, desenho_escuro, lascado] — azulejo de cozinha/fachada 15+1 px, losango e flor."""
    rej, esm, des, esc, las = c
    t = Tela(16, 16, esm)
    for i in range(16):
        t.p(15, i, rej)
        t.p(i, 15, rej)
    for y in range(15):
        for x in range(15):
            dx, dy = x - 7, y - 7
            d = abs(dx) + abs(dy)
            if d == 6:
                t.p(x, y, des)
            elif d == 3 and (dx == 0 or dy == 0 or abs(dx) == abs(dy) + 1 or abs(dy) == abs(dx) + 1):
                t.p(x, y, des)
            if (dx == 0 or dy == 0) and d <= 1:
                t.p(x, y, esc)
            cx, cy = min(x, 14 - x), min(y, 14 - y)
            if cx + cy <= 1:
                t.p(x, y, esc)  # cantinhos: juntam um losango escuro no cruzamento do rejunte
    t.p(7, 7, des)
    # lascado num canto (aparece o biscoito de barro) e uma trinca fina
    for x, y in ((12, 1), (13, 1), (13, 2), (12, 2), (13, 3)):
        t.p(x, y, las)
    for x, y in ((2, 10), (3, 11), (3, 12), (4, 13)):
        t.p(x, y, rej)
    return t.img


def pastilha(c):
    """[rejunte, base, claro, escuro, falta] — pastilhinha de vidro 3x3 de fachada/piscina, umas caídas."""
    rej, base, cla, esc, falta = c
    r = random.Random(203)
    t = Tela(16, 16, rej)
    for gy in range(4):
        for gx in range(4):
            cor = r.choice([base, base, base, cla, esc])
            if r.random() < 0.08:
                cor = falta
            ret(t, gx * 4, gy * 4, 3, 3, cor)
            if cor == base:
                t.p(gx * 4, gy * 4, cla)  # brilho do vidro no canto de cima
    return t.img


def cobogo(c):
    """[junta, furo, base, realce, sujeira] — elemento vazado de concreto (círculo no quadrado), 16 px = 4 studs."""
    jun, furo, base, rea, suj = c
    r = random.Random(211)
    t = Tela(32, 32, base)
    for by in (0, 16):
        for bx in (0, 16):
            for y in range(16):
                for x in range(16):
                    X, Y = bx + x, by + y
                    if x == 15 or y == 15:
                        t.p(X, Y, jun)
                        continue
                    d = math.hypot(x - 7, y - 7)
                    if d < 4.6:
                        t.p(X, Y, furo)
                        if d > 3.3 and y > 8:
                            t.p(X, Y, rea)  # parede de dentro do furo pegando luz (luz vem de cima)
                    elif x == 0 or y == 0:
                        t.p(X, Y, rea)
            # sujeira escorrida na parte de baixo de cada bloco
            for _ in range(2):
                pts = t.mancha(r, bx + r.randint(2, 12), by + r.randint(11, 13), 3, suj)
                for px_, py_ in pts:
                    if (px_ % 16) == 15 or (py_ % 16) == 15:
                        t.p(px_, py_, jun)
    return t.img


def grade_ferro(c):
    """[sombra, base, realce, ferrugem] — grade de janela/portão (RGBA: o vão é transparente), 32 px = 8 studs."""
    som, base, rea, fer = c
    r = random.Random(223)
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()

    def p(x, y, cor):
        px[x % 32, y % 32] = hexc(cor) + (255,)
    for x0 in (3, 11, 19, 27):
        for y in range(32):
            p(x0, y, rea)
            p(x0 + 1, y, base)
    for y0 in (0, 16):
        for x in range(32):
            p(x, y0, rea)
            p(x, y0 + 1, som)
    # losango de enfeite no meio de cada vão de cima
    for cx in (7, 23):
        for y in range(6, 11):
            dx = 2 - abs(y - 8)
            p(cx - dx, y, rea if y < 8 else base)
            p(cx + dx + 1, y, base if y < 8 else som)
    # ferrugem escorrendo dos cruzamentos e tinta descascada
    for x0 in (3, 11, 19, 27):
        for y0 in (0, 16):
            if r.random() < 0.6:
                for k in range(2, 2 + r.randint(2, 5)):
                    p(x0 + 1, y0 + k, fer)
    for _ in range(4):
        x0 = r.choice((3, 11, 19, 27))
        y = r.randint(3, 13) + r.choice((0, 16))
        p(x0, y, fer)
        p(x0, y + 1, fer)
    return img


def portao_garagem(c):
    """[fresta, base, realce, ferrugem, ferrugem_escura] — portão de enrolar: gomos de 4 px, ferrugem subindo."""
    fre, base, rea, fer, fesc = c
    r = random.Random(229)
    t = Tela(32, 32, base)
    for y in range(32):
        k = y % 4
        for x in range(32):
            if k == 0:
                t.p(x, y, rea)
            elif k == 3:
                t.p(x, y, fre)
    for _ in range(6):
        t.mancha(r, r.randint(0, 31), r.randint(26, 31), r.randint(3, 6), fer, sombra=fesc)
    for _ in range(4):  # escorrido de ferrugem saindo das frestas
        x, y = r.randint(0, 31), r.choice((3, 7, 11, 15, 19))
        for k in range(1, r.randint(3, 6)):
            t.p(x, y + k, fer if k < 3 else fesc)
    for _ in range(2):  # amassado: gomo com o realce faltando
        x, y = r.randint(0, 31), r.choice((4, 12, 20))
        for k in range(3):
            t.p(x + k, y, base)
            t.p(x + k, y + 1, fre)
    return t.img


def piso_caquinho(c):
    """[rejunte, base, base_clara, acento1, acento2] — piso de caquinho (cacos de cerâmica), Voronoi que emenda."""
    rej, base, cla, ac1, ac2 = c
    r = random.Random(233)
    W = 32
    sem = [(r.uniform(0, W), r.uniform(0, W)) for _ in range(26)]
    cores = [base] * len(sem)
    for k, cor in zip(r.sample(range(len(sem)), 6), (ac1, ac1, ac1, ac2, ac2, ac2)):
        cores[k] = cor  # poucos cacos de outra cor, como no piso de verdade
    t = Tela(W, W, base)
    dono = {}
    for y in range(W):
        for x in range(W):
            ds = []
            for i, (sx, sy) in enumerate(sem):
                dx = min(abs(x - sx), W - abs(x - sx))
                dy = min(abs(y - sy), W - abs(y - sy))
                ds.append((max(dx, dy) * 0.5 + (dx + dy) * 0.5, i))  # métrica "quadradona": cacos com quina
            ds.sort()
            if ds[1][0] - ds[0][0] < 0.75:
                t.p(x, y, rej)
            else:
                dono[(x, y)] = ds[0][1]
                t.p(x, y, cores[ds[0][1]])
    for (x, y), i in dono.items():  # realce de 1 px na beira de cima de cada caco da cor base
        if (x, (y - 1) % W) not in dono and cores[i] == base:
            t.p(x, y, cla)
    return t.img


def laje_infiltracao(c):
    """[base, claro, mancha, borda_escura, salitre] — teto/laje com infiltração (mancha com anel) e salitre."""
    base, cla, man, bor, sal = c
    r = random.Random(239)
    t = Tela(32, 32, base)
    for _ in range(5):
        t.mancha(r, r.randint(0, 31), r.randint(0, 31), r.randint(6, 9), cla)
    pts = set()
    for y in range(32):  # mancha grande e torta (raio varia com o ângulo), no meio do ladrilho
        for x in range(32):
            a = math.atan2(y - 13, x - 15)
            raio = 8.5 + 2.0 * math.sin(3 * a + 1) + 1.2 * math.sin(5 * a)
            if math.hypot(x - 15, (y - 13) * 1.25) < raio:
                pts.add((x, y))
    for x, y in pts:
        t.p(x, y, man)
    for x, y in pts:  # anel mais escuro na beira da mancha (a "marca d'água")
        viz = [((x + a) % 32, (y + b) % 32) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        if any(v not in pts for v in viz):
            t.p(x, y, bor)
    for _ in range(3):  # escorrido para baixo
        x, y = r.choice(sorted(pts))
        for k in range(1, r.randint(4, 8)):
            t.p(x, y + k, man if k % 3 else bor)
    for _ in range(4):  # salitre (crosta branca) perto da mancha
        x, y = r.choice(sorted(pts))
        t.p(x + 2, y, sal)
        t.p(x + 3, y, sal)
        t.p(x + 2, y + 1, sal)
    return t.img


def muro_chapiscado(c):
    """[sombra, base, realce, pico] — chapisco/reboco grosso: grumos de 2 px com luz em cima e sombra embaixo."""
    som, base, rea, pic = c
    r = random.Random(241)
    t = Tela(16, 16, base)
    for _ in range(22):
        x, y = r.randint(0, 15), r.randint(0, 15)
        t.p(x, y, rea)
        t.p(x + 1, y, pic)
        t.p(x, y + 1, pic)
        t.p(x + 1, y + 1, som)
    for _ in range(4):
        x, y = r.randint(0, 15), r.randint(0, 15)
        t.p(x, y, som)
        t.p(x + 1, y, som)
    return t.img


def lambe_lambe(c):
    """[parede, papel1, texto1, papel2, texto2, fundo_papel] — cartazes colados e rasgados (texto falso em barras)."""
    par, p1, t1, p2, t2, fun = c
    r = random.Random(251)
    t = Tela(32, 32, par)

    def cartaz(x0, y0, w, h, papel, tinta):
        ret(t, x0, y0, w, h, papel)
        ret(t, x0 + 2, y0 + 2, w - 4, 3, tinta)  # manchete grossa
        y = y0 + 7
        while y < y0 + h - 2:
            n = r.randint(w // 2, w - 4)
            ret(t, x0 + 2, y, n, 1, tinta)
            y += 2
        # rasgo: pedaço arrancado mostra o papel de baixo ou a parede
        cx, cy = x0 + r.randint(0, w - 1), y0 + h - r.randint(1, 4)
        t.mancha(r, cx, cy, r.randint(3, 5), r.choice([fun, par]))
    cartaz(1, 1, 14, 18, p1, t1)
    cartaz(17, 5, 13, 20, p2, t2)
    cartaz(8, 21, 13, 12, p1, t1)
    cartaz(24, 26, 10, 10, p2, t2)
    for _ in range(3):  # pontas descoladas
        t.mancha(r, r.randint(0, 31), r.randint(0, 31), 2, fun)
    return t.img


def mato_rachado(c):
    """[concreto, concreto_claro, fresta, mato, mato_claro, limo] — calçada/laje com mato saindo das juntas e limo."""
    con, cla, fre, mat, mcl, lim = c
    r = random.Random(257)
    t = Tela(32, 32, con)
    for _ in range(5):
        t.mancha(r, r.randint(0, 31), r.randint(0, 31), r.randint(5, 8), cla)
    junta = []
    for x in range(32):
        t.p(x, 16, fre)
        junta.append((x, 16))
    for y in range(32):
        t.p(0, y, fre)
        junta.append((0, y))
    x, y = 6, 2
    for _ in range(14):  # rachadura que anda
        t.p(x, y, fre)
        junta.append((x, y))
        x += r.choice([1, 1, 0])
        y += r.choice([1, 1, 0])
    for _ in range(5):  # limo nas juntas
        jx, jy = r.choice(junta)
        t.mancha(r, jx, jy, 3, lim)
    for _ in range(9):  # tufos de mato: 3 a 5 folhinhas subindo da fresta
        jx, jy = r.choice(junta)
        for k in range(r.randint(3, 5)):
            fx = jx + k - 2
            alt = r.randint(1, 3)
            for a in range(alt):
                t.p(fx + (a if k > 2 and a == 2 else 0), jy - a, mat)
            t.p(fx, jy - alt, mcl)
    return t.img


# =====================================================================================================
# ARMAS (8 px por stud: 16 px = 2 studs)
# =====================================================================================================

def camuflagem_gasta(c):
    """[base, mancha1, mancha2, metal, metal_escuro] — camuflado pintado na arma, com lascas mostrando o metal."""
    base, m1, m2, met, mes = c
    r = random.Random(301)
    t = Tela(16, 16, base)
    for _ in range(3):
        t.mancha(r, r.randint(0, 15), r.randint(0, 15), r.randint(4, 6), m1)
    for _ in range(3):
        t.mancha(r, r.randint(0, 15), r.randint(0, 15), r.randint(3, 4), m2)
    for _ in range(2):  # lasca: metal com sombra embaixo
        x, y = r.randint(0, 15), r.randint(0, 15)
        t.p(x, y, met)
        t.p(x + 1, y, met)
        t.p(x, y + 1, mes)
        t.p(x + 1, y + 1, mes)
    return t.img


def cerakote_descascado(c):
    """[tinta, tinta_clara, tinta_escura, aco, aco_escuro] — pintura cerâmica lisa com quinas descascadas."""
    tin, cla, esc, aco, aes = c
    r = random.Random(307)
    t = Tela(16, 16, tin)
    for _ in range(3):
        t.mancha(r, r.randint(0, 15), r.randint(0, 6), r.randint(4, 6), cla)
    for _ in range(2):
        t.mancha(r, r.randint(0, 15), r.randint(9, 15), r.randint(3, 5), esc)
    for _ in range(3):
        t.mancha(r, r.randint(0, 15), r.randint(0, 15), 2, aco, sombra=aes)
    for x in range(3, 9):  # risco de uso
        t.p(x, 12 - x // 3, aco)
    return t.img


def aco_damasco(c):
    """[escuro, medio, claro, realce] — aço damasco simples: camadas onduladas (seno que emenda em 16 px)."""
    esc, med, cla, rea = c
    t = Tela(16, 16, med)
    for y in range(16):
        for x in range(16):
            a = 2 * math.pi
            v = math.sin(a * (2 * x / 16 + 0.35 * math.sin(a * y / 16) + 0.12 * math.sin(a * (x + 2 * y) / 16)))
            t.p(x, y, esc if v < -0.55 else med if v < 0.1 else cla if v < 0.75 else rea)
    return t.img


def madeira_clara(c):
    """[veio, base, clara, realce, no] — coronha/cabo de madeira clara (pau-marfim), veio ondulado e um nó."""
    vei, base, cla, rea, no_ = c
    t = Tela(16, 16, base)
    for y in range(16):
        for x in range(16):
            o = round(1.2 * math.sin(2 * math.pi * x / 16) + 0.6 * math.sin(2 * math.pi * 2 * x / 16 + 1))
            k = (y + o) % 8
            if k == 0:
                t.p(x, y, vei)
            elif k == 1:
                t.p(x, y, rea)
            elif k in (4, 5):
                t.p(x, y, cla)
    for x, y in ((10, 5), (11, 5), (9, 6), (12, 6), (10, 7), (11, 7)):
        t.p(x, y, vei)
    t.p(10, 6, no_)
    t.p(11, 6, no_)
    return t.img


def paracord(c):
    """[sombra, base, realce, fio] — cabo enrolado com paracord: voltas de 4 px com trama em diagonal."""
    som, base, rea, fio = c
    t = Tela(16, 16, base)
    for y in range(16):
        k, banda = y % 4, y // 4
        for x in range(16):
            if k == 0:
                t.p(x, y, rea)
            elif k == 3:
                t.p(x, y, som)
            else:
                d = (x + k) if banda % 2 == 0 else (x - k)
                if d % 4 == 0:
                    t.p(x, y, fio)
    return t.img


GRAVURA = [
    "................",
    "..####..........",
    ".#....#.........",
    ".#.##..#........",
    ".#.#.#.#........",
    "..#..#.#....##..",
    "......#....#..#.",
    ".......#..#.....",
    "........##......",
    "........#..##...",
    ".....##.#....#..",
    "....#..##.#..#..",
    "....#.#.#..##...",
    ".....#..#.......",
    "........#.......",
    "................",
]


def metal_gravado(c):
    """[sulco, base, claro, realce] — metal com gravação de arabesco (sulco escuro, luz na beira de baixo)."""
    sul, base, cla, rea = c
    t = Tela(16, 16, base)
    for y in range(0, 16, 3):  # escovado leve: riscos horizontais de 3-4 px
        for k in range(2):
            x0 = (y * 7 + k * 8) % 16
            for x in range(x0, x0 + 3 + (y % 2)):
                t.p(x, y, cla)
    for y, lin in enumerate(GRAVURA):
        for x, ch in enumerate(lin):
            if ch == "#":
                t.p(x, y, sul)
                if GRAVURA[(y + 1) % 16][x] != "#":
                    t.p(x, y + 1, rea)
    return t.img


def spray_improvisado(c):
    """[metal, spray, spray_claro, escorrido, metal_claro] — pintura de spray caseira, falhada e escorrendo."""
    met, spr, scl, esc, mcl = c
    r = random.Random(331)
    t = Tela(16, 16, spr)
    for _ in range(3):
        t.mancha(r, r.randint(0, 15), r.randint(0, 5), r.randint(3, 5), scl)
    # faixa onde o spray não cobriu (mostra o metal), com borda de grãos de 2 px
    for x in range(16):
        topo = 11 + round(1.5 * math.sin(2 * math.pi * x / 16 * 2))
        for y in range(topo, 16):
            t.p(x, y, met)
        if x % 3 == 0:
            t.p(x, topo, mcl)
    for _ in range(5):  # grãos de overspray (2 px) caindo no metal
        x, y = r.randint(0, 15), r.randint(13, 15)
        t.p(x, y, spr)
        t.p(x + 1, y, spr)
    for x0 in (3, 9, 14):  # escorridos com gotinha na ponta
        n = r.randint(3, 5)
        for k in range(n):
            t.p(x0, 9 + k, esc)
        t.p(x0, 9 + n, esc)
        t.p(x0 + 1, 9 + n, esc)
    return t.img


def ferrugem_tinta(c):
    """[tinta, tinta_clara, bolha, ferrugem, ferrugem_escura, ferrugem_clara] — ferrugem estufando por baixo da tinta."""
    tin, tcl, bol, fer, fes, fcl = c
    r = random.Random(337)
    t = Tela(16, 16, tin)
    for _ in range(3):
        t.mancha(r, r.randint(0, 15), r.randint(0, 15), r.randint(4, 6), tcl)
    for cx, cy in ((4, 4), (12, 10), (7, 13)):
        pts = t.mancha(r, cx, cy, 3, fer, realce=fcl, sombra=fes)
        for x, y in pts:  # tinta estufada em volta (bolha clara)
            if (x - 1, y) not in pts and r.random() < 0.6:
                t.p(x - 1, y, bol)
        x, y = max(pts, key=lambda q: q[1])
        for k in range(1, 4):  # escorrido de ferrugem para baixo
            t.p(x, y + k, fes)
    return t.img


def carbono_trama(c):
    """[escuro, base, claro, realce, desgaste] — fibra de carbono / tecido de kevlar (trama 2x2 de 4 px), arranhada."""
    esc, base, cla, rea, des = c
    r = random.Random(347)
    t = Tela(16, 16, base)
    for y in range(16):
        for x in range(16):
            cx, cy = x // 4, y // 4
            u, v = x % 4, y % 4
            horiz = (cx + cy) % 2 == 0
            k = v if horiz else u
            t.p(x, y, cla if k == 0 else esc if k == 3 else base)
            if (cx - cy) % 4 == 0 and u == 1 and v == 1:
                t.p(x, y, rea)
    t.mancha(r, 10, 4, 3, des)
    return t.img


def serrilhado(c):
    """[sulco, base, claro, ponta] — serrilhado (knurling) de empunhadura de metal, pirâmides de 4 px."""
    sul, base, cla, pon = c
    t = Tela(8, 8, base)
    for y in range(8):
        for x in range(8):
            u, v = (x + y) % 4, (x - y) % 4
            if u == 0 or v == 0:
                t.p(x, y, sul)
            elif u == 2 and v == 2:
                t.p(x, y, pon)
            elif u == 1:
                t.p(x, y, cla)
    return t.img


# =====================================================================================================
# PERSONAGENS — roupas e equipamento (16 px = 2 studs; camuflado e remendo 32 px)
# =====================================================================================================

def jeans_gasto(c):
    """[escuro, base, trama, desbotado, trama_desbotada] — sarja diagonal com joelho/coxa desbotados."""
    esc, base, tra, des, tde = c
    r = random.Random(401)
    t = Tela(16, 16, base)
    pts = set()
    for _ in range(2):
        pts |= t.mancha(r, r.randint(0, 15), r.randint(0, 15), r.randint(5, 7), des)
    for y in range(16):
        for x in range(16):
            if (x - y) % 4 == 0:
                t.p(x, y, tde if (x, y) in pts else tra)
            elif (x - y) % 4 == 2 and (x, y) not in pts and y % 2 == 0:
                t.p(x, y, esc)
    return t.img


def flanela_xadrez(c):
    """[fundo, faixa, cruzamento, linha_fina, trama] — camisa de flanela xadrez."""
    fun, fai, cru, fin, tra = c
    t = Tela(16, 16, fun)
    for y in range(16):
        for x in range(16):
            bx, by = x < 4, y < 4
            if bx and by:
                cor = cru
            elif bx or by:
                cor = fai
            elif x == 10 or y == 10:
                cor = fin
            else:
                cor = tra if (x + y) % 4 == 0 else fun
            if (x == 10 or y == 10) and (bx or by):
                cor = fai if not (bx and by) else cru
            t.p(x, y, cor)
    return t.img


def moletom(c):
    """[escuro, base, claro, bolinha] — moletom felpudo mescla com bolinhas (pilling) e costura."""
    esc, base, cla, bol = c
    r = random.Random(421)
    t = Tela(16, 16, base)
    for _ in range(5):
        t.mancha(r, r.randint(0, 15), r.randint(0, 15), 3, cla)
    for _ in range(3):
        t.mancha(r, r.randint(0, 15), r.randint(0, 15), 2, esc)
    for x in range(16):  # punho/barra canelada
        if x % 2 == 0:
            for y in (12, 13, 14):
                t.p(x, y, esc)
        t.p(x, 11, cla)
    for _ in range(4):
        x, y = r.randint(0, 15), r.randint(0, 9)
        t.p(x, y, bol)
        t.p(x + 1, y, bol)
    return t.img


def camuflado_br(c):
    """[base, mancha1, mancha2, mancha3] — camuflado de manchas grandes (inspirado no de selva), 32 px."""
    base, m1, m2, m3 = c
    r = random.Random(431)
    t = Tela(32, 32, base)
    for _ in range(5):
        bolha(t, r, r.randint(0, 31), r.randint(0, 31), r.randint(5, 7), m1)
    for _ in range(5):
        bolha(t, r, r.randint(0, 31), r.randint(0, 31), r.randint(3, 4), m2)
    for _ in range(4):
        bolha(t, r, r.randint(0, 31), r.randint(0, 31), 3, m3)
    return t.img


def couro_rachado(c):
    """[racha, base, claro, realce, escuro] — jaqueta/coldre de couro velho com rachaduras."""
    rac, base, cla, rea, esc = c
    r = random.Random(441)
    t = Tela(16, 16, base)
    for _ in range(3):
        t.mancha(r, r.randint(0, 15), r.randint(0, 8), r.randint(4, 6), cla)
    for _ in range(2):
        t.mancha(r, r.randint(0, 15), r.randint(9, 15), r.randint(3, 5), esc)
    for x, y, n in ((1, 4, 7), (8, 11, 6), (11, 1, 4)):
        t.racha(r, x, y, n, rac, rea)
    return t.img


def remendo_costura(c):
    """[tecido, tecido_escuro, remendo, remendo_escuro, linha] — tecido com remendo costurado e rasgo cerzido."""
    tec, tes, rem, res, lin = c
    r = random.Random(451)
    t = Tela(32, 32, tec)
    for y in range(32):
        for x in range(32):
            if (x + y) % 4 == 0 and y % 2 == 0:
                t.p(x, y, tes)
    x0, y0, w, h = 15, 5, 13, 11
    ret(t, x0, y0, w, h, rem)
    for x in range(x0, x0 + w):
        t.p(x, y0 + h, tes)  # sombra embaixo do remendo
        if (x - y0) % 4 == 0:
            t.p(x, y0 + h - 2, res)
    for x in range(x0 + 1, x0 + w - 1):  # costura tracejada
        if x % 2:
            t.p(x, y0 + 1, lin)
            t.p(x, y0 + h - 1, lin)
    for y in range(y0 + 1, y0 + h - 1):
        if y % 2:
            t.p(x0 + 1, y, lin)
            t.p(x0 + w - 2, y, lin)
    for k in range(8):  # rasgo cerzido em X
        x, y = 4 + k * 2, 22 + (k % 2)
        t.p(x, y, tes)
        t.p(x, y - 1, lin)
        t.p(x + 1, y + 1, lin)
    t.mancha(r, 6, 29, 3, tes)
    return t.img


def camiseta_manchada(c):
    """[base, claro, mancha_suor, mancha_sujeira, dobra] — camiseta de algodão encardida."""
    base, cla, suo, suj, dob = c
    r = random.Random(461)
    t = Tela(16, 16, base)
    for _ in range(4):
        t.mancha(r, r.randint(0, 15), r.randint(0, 15), 3, cla)
    t.mancha(r, 5, 4, 6, suo)
    t.mancha(r, 12, 12, 3, suj)
    t.mancha(r, 2, 13, 2, suj)
    x, y = 8, 7
    for _ in range(7):  # dobra
        t.p(x, y, dob)
        t.p(x, y - 1, cla)
        x += 1
        y += r.choice([0, 1])
    return t.img


SOLA = [
    "........",
    "#......#",
    "##....##",
    ".##..##.",
    "..####..",
    "...##...",
    "........",
    "........",
]


def borracha_bota(c):
    """[sulco, base, realce, lama] — sola de bota/galocha com cravos em V e lama nos sulcos."""
    sul, base, rea, lam = c
    r = random.Random(471)
    t = Tela(16, 16, sul)
    for oy in (0, 8):
        for ox in (0, 8):
            for y in range(8):
                for x in range(8):
                    if SOLA[y][x] == "#":
                        t.p(ox + x, oy + y, rea if SOLA[(y - 1) % 8][x] != "#" else base)
    for _ in range(4):
        cx, cy = r.randint(0, 15), r.randint(0, 15)
        for x in range(cx, cx + 3):
            for y in range(cy, cy + 2):
                if t.get(x, y) == hexc(sul):
                    t.p(x, y, lam)
    return t.img


def lona_encerada(c):
    """[escuro, base, claro, brilho, vinco] — lona encerada (capa, bolsa) com brilho de cera e vincos."""
    esc, base, cla, bri, vin = c
    r = random.Random(481)
    t = Tela(16, 16, base)
    for _ in range(3):
        t.mancha(r, r.randint(0, 15), r.randint(0, 15), r.randint(4, 6), cla)
    for _ in range(2):
        t.mancha(r, r.randint(0, 15), r.randint(0, 15), 3, esc)
    for x0, y0, n in ((1, 3, 7), (9, 9, 6)):
        x, y = x0, y0
        for _ in range(n):
            t.p(x, y, vin)
            t.p(x, y - 1, bri)
            x += 1
            y += r.choice([0, 1, 1])
    return t.img


def trico_gorro(c):
    """[escuro, base, claro, listra, listra_clara] — tricô (gorro, cachecol): pontos em V e uma listra."""
    esc, base, cla, lis, lcl = c
    t = Tela(16, 16, base)
    for y in range(16):
        listra = 10 <= y <= 13
        b, cl = (lis, lcl) if listra else (base, cla)
        for x in range(16):
            u, v = x % 4, y % 4
            if u < 2:
                cor = cl if u == v // 2 else b
            else:
                cor = b if (3 - u) == v // 2 else esc
            t.p(x, y, cor)
    return t.img


# =====================================================================================================
# catálogo: grupo -> [(nome, função, uso, [(variação, [cores]) x3])]
# =====================================================================================================
GRUPOS = {
    "predios": [
        ("azulejo", azulejo, "cozinha, banheiro e fachada de bar/padaria (16 px = 4 studs)", [
            ("azul", ["#8a8478", "#e4dccb", "#2f5a8a", "#1f3a60", "#b4583a"]),
            ("verde", ["#8a8478", "#e0d8c0", "#3f7a5a", "#2a5040", "#b4583a"]),
            ("amarelo", ["#8a8478", "#e4dccb", "#d0a030", "#8a6018", "#b4583a"]),
        ]),
        ("pastilha", pastilha, "fachada de prédio anos 70, piscina vazia, pilar de posto", [
            ("piscina", ["#7a7468", "#4a8aa0", "#7ab0c0", "#2f6478", "#3c3936"]),
            ("rosa", ["#7a7468", "#c08080", "#d8a8a0", "#905a5a", "#3c3936"]),
            ("verde", ["#7a7468", "#5a8a60", "#88b080", "#3a6040", "#3c3936"]),
        ]),
        ("cobogo", cobogo, "muro vazado de área de serviço, escada de prédio, varanda", [
            ("cimento", ["#6a645a", "#2a2622", "#a8a294", "#c8c2b4", "#8a8274"]),
            ("caiado", ["#8a8478", "#3a3632", "#d8d0c0", "#ece6da", "#b0a48e"]),
            ("barro", ["#6e3a26", "#2a1810", "#b4583a", "#d07a58", "#8a4a32"]),
        ]),
        ("grade_ferro", grade_ferro, "grade de janela e portão por cima do vidro/parede (PNG com vão transparente)", [
            ("preta", ["#141210", "#2e2c2a", "#5a5550", "#882808"]),
            ("verde", ["#203020", "#2f4a30", "#5a7a50", "#c04020"]),
            ("branca", ["#8a8478", "#c9c2b5", "#e8e2d6", "#c04020"]),
        ]),
        ("portao_garagem", portao_garagem, "portão de enrolar de loja e garagem, baú de caminhão", [
            ("cinza", ["#3a4250", "#7a8090", "#a0a6b4", "#c04020", "#6e4a32"]),
            ("azul", ["#1f3a5a", "#3f6a9a", "#6a8ab0", "#c04020", "#6e4a32"]),
            ("vermelho", ["#5a1e18", "#9a3a2e", "#b85a48", "#d08030", "#6e4a32"]),
        ]),
        ("piso_caquinho", piso_caquinho, "quintal, varanda e calçada de casa antiga", [
            ("vermelho", ["#6a6258", "#9a3a2e", "#b85a48", "#2a2622", "#d8d0c0"]),
            ("amarelo", ["#6a6258", "#c09030", "#d8b050", "#9a3a2e", "#2a2622"]),
            ("preto_branco", ["#6a6258", "#2a2622", "#4a4642", "#d8d0c0", "#9a3a2e"]),
        ]),
        ("laje_infiltracao", laje_infiltracao, "teto de laje, parede de banheiro e garagem subterrânea", [
            ("cinza", ["#a8a294", "#b8b2a4", "#8a8070", "#6a5e4e", "#d8d4c8"]),
            ("ocre", ["#c9b49a", "#d8c8ae", "#a8885a", "#7e6040", "#ece4d0"]),
            ("bolor", ["#b0aa98", "#c0baa8", "#7a8a60", "#4f5a3a", "#d0d4c0"]),
        ]),
        ("muro_chapiscado", muro_chapiscado, "muro de lote, fundo de casa, viaduto (variação do reboco)", [
            ("cimento", ["#5a5550", "#8a8478", "#a8a294", "#6e6a62"]),
            ("cal", ["#a8a094", "#d0c8b8", "#e8e2d6", "#bab2a2"]),
            ("rosa", ["#9a6a62", "#c09088", "#d8b0a6", "#a87a70"]),
        ]),
        ("lambe_lambe", lambe_lambe, "poste, tapume e muro de centro de cidade (cartaz falso, sem marca)", [
            ("amarelo_rosa", ["#9a8a76", "#e0c040", "#2a2622", "#d07890", "#2a2622", "#ece6da"]),
            ("azul_branco", ["#9a8a76", "#3f6a9a", "#ece6da", "#ece6da", "#9a3a2e", "#c9c2b5"]),
            ("verde_laranja", ["#7e6e5c", "#5a8a40", "#ece6da", "#d07030", "#2a2622", "#d8d0c0"]),
        ]),
        ("mato_rachado", mato_rachado, "calçada e laje com mato nas juntas (cidade tomada pela natureza)", [
            ("verde", ["#a8a294", "#bab4a6", "#4a4642", "#4f6a30", "#7a9a40", "#5a6a48"]),
            ("seco", ["#a8a294", "#bab4a6", "#4a4642", "#8a7a3a", "#c0a858", "#6a6a48"]),
            ("chuva", ["#7a766c", "#8a8478", "#2e2c28", "#2f4a28", "#4f7038", "#3a5030"]),
        ]),
    ],
    "armas": [
        ("camuflagem_gasta", camuflagem_gasta, "corpo de fuzil/espingarda pintado, com lascas", [
            ("mata", ["#5a6a40", "#3a4a2a", "#7a6a48", "#9090a8", "#3a4250"]),
            ("deserto", ["#b8a07a", "#8a7050", "#d0c098", "#9090a8", "#3a4250"]),
            ("urbano", ["#6a6a70", "#3e3e46", "#9a9aa2", "#c0c0c8", "#2a2a30"]),
        ]),
        ("cerakote_descascado", cerakote_descascado, "ferrolho, guarda-mão e pistola com pintura cerâmica", [
            ("areia", ["#b09a72", "#c4b08a", "#94805e", "#9090a8", "#3a4250"]),
            ("oliva", ["#5e6440", "#727a52", "#4a5032", "#9090a8", "#3a4250"]),
            ("grafite", ["#5a6068", "#6e747c", "#464a52", "#a8a8b8", "#2a2e36"]),
        ]),
        ("aco_damasco", aco_damasco, "lâmina de faca, facão e machadinha", [
            ("aco", ["#3a4250", "#6a7488", "#9a9eb0", "#c8ccd8"]),
            ("azulado", ["#1a2238", "#2f3e60", "#4f6488", "#8090b0"]),
            ("bronze", ["#4a3020", "#7a5a38", "#a8885a", "#d0b888"]),
        ]),
        ("madeira_clara", madeira_clara, "coronha e cabo de madeira clara (contraste com a madeira_coronha escura)", [
            ("marfim", ["#8a6a48", "#c8a878", "#d8bc90", "#e8d4ac", "#6a5040"]),
            ("mel", ["#7a4a28", "#b07a40", "#c89050", "#dcaa68", "#5a3820"]),
            ("cinzenta", ["#6e6a60", "#a09a88", "#b8b2a0", "#ccc6b4", "#5a5448"]),
        ]),
        ("paracord", paracord, "cabo de faca, empunhadura e bandoleira enrolados", [
            ("oliva", ["#2e3424", "#4f5a3a", "#6e7a52", "#2a2622"]),
            ("laranja", ["#8a3a10", "#d06020", "#e88a40", "#2a2622"]),
            ("preto_vermelho", ["#0c0a08", "#2a2622", "#4a4642", "#a03020"]),
        ]),
        ("metal_gravado", metal_gravado, "revólver antigo, placa de culatra, guarda de facão", [
            ("prata", ["#3a4250", "#9090a8", "#a8a8bc", "#d0d4e0"]),
            ("latao", ["#5a4018", "#b08a40", "#c8a458", "#e8cc80"]),
            ("escuro", ["#14161c", "#3e4450", "#545a68", "#7a8296"]),
        ]),
        ("spray_improvisado", spray_improvisado, "arma caseira/de gangue pintada de spray, cano de escopeta serrada", [
            ("rosa", ["#3a3a40", "#c05a78", "#d880a0", "#8a3a54", "#5a5a62"]),
            ("laranja", ["#3a3a40", "#d07030", "#e89850", "#9a4a20", "#5a5a62"]),
            ("limao", ["#3a3a40", "#8ab030", "#b0d050", "#5a7820", "#5a5a62"]),
        ]),
        ("ferrugem_tinta", ferrugem_tinta, "arma achada largada na chuva: tinta estufada de ferrugem", [
            ("preta", ["#2a2a2e", "#3a3a40", "#54545c", "#c04020", "#6e4a32", "#d8703a"]),
            ("oliva", ["#4f5a3a", "#5e6a46", "#7a8660", "#c04020", "#6e4a32", "#d8703a"]),
            ("azul", ["#2f4a6a", "#3e5e82", "#5a7898", "#c04020", "#6e4a32", "#d8703a"]),
        ]),
        ("carbono_trama", carbono_trama, "arco composto, besta, coronha moderna e placa de colete", [
            ("preto", ["#0c0a08", "#24242a", "#3a3a42", "#5a5a66", "#6a6a70"]),
            ("cinza", ["#3a3a40", "#5a5a62", "#7a7a84", "#a0a0aa", "#8a8478"]),
            ("azul", ["#0c1420", "#1a2a40", "#2a4060", "#4a6488", "#6a6a70"]),
        ]),
        ("serrilhado", serrilhado, "empunhadura de metal, manopla, cabo de pé-de-cabra (8x8)", [
            ("aco", ["#3a4250", "#6a7488", "#9a9eb0", "#c8ccd8"]),
            ("oxidado", ["#0c0a08", "#2a2622", "#3e3a36", "#5a5550"]),
            ("latao", ["#5a4018", "#906a30", "#b08a40", "#e0c070"]),
        ]),
    ],
    "personagens": [
        ("jeans_gasto", jeans_gasto, "calça e jaqueta jeans com joelho desbotado", [
            ("azul", ["#1e2e4a", "#2f4a70", "#4a6a94", "#5a7aa0", "#8aa4c0"]),
            ("preto", ["#141418", "#26262c", "#3a3a42", "#4a4a52", "#6a6a74"]),
            ("desbotado", ["#4a6488", "#7a94b4", "#9ab0c8", "#a8bcd0", "#c8d4e0"]),
        ]),
        ("flanela_xadrez", flanela_xadrez, "camisa xadrez de sobrevivente, amarrada na cintura", [
            ("vermelho", ["#a8322a", "#2a2622", "#160e0c", "#d8c8a8", "#b8443a"]),
            ("verde", ["#3e6a40", "#1e2a20", "#101810", "#e0c040", "#4a7a4a"]),
            ("azul", ["#2f4a7a", "#1a2030", "#0e1218", "#c8c2b5", "#3a5a8a"]),
        ]),
        ("moletom", moletom, "moletom de capuz com barra canelada", [
            ("mescla", ["#5a5a5e", "#7a7a80", "#929298", "#a8a8ae"]),
            ("vinho", ["#4a1a1e", "#6a2a2e", "#803a3e", "#985054"]),
            ("preto", ["#16161a", "#26262c", "#34343a", "#4a4a52"]),
        ]),
        ("camuflado_br", camuflado_br, "farda, boné e mochila militar (manchas inventadas, sem copiar padrão oficial)", [
            ("selva", ["#6a7a40", "#3e5a2a", "#6a4a2e", "#1e2018"]),
            ("caatinga", ["#b8a070", "#8a7048", "#6a5a38", "#3a3022"]),
            ("urbano", ["#8a8a8a", "#5a5a5e", "#3a3a3e", "#b0aea8"]),
        ]),
        ("couro_rachado", couro_rachado, "jaqueta de motoqueiro, coldre, luva, cinto", [
            ("marrom", ["#2a1810", "#6a4028", "#7e5034", "#9a6a48", "#563220"]),
            ("preto", ["#0c0a08", "#2a2422", "#3a3230", "#5a504a", "#1e1a18"]),
            ("caramelo", ["#4a2a14", "#a06830", "#b87c40", "#d0a060", "#864f24"]),
        ]),
        ("remendo_costura", remendo_costura, "roupa remendada de quem vive na estrada (32 px)", [
            ("caqui_azul", ["#a8986a", "#8a7a52", "#3f5a7a", "#2f4460", "#e0d8c0"]),
            ("oliva_laranja", ["#5a6440", "#464e32", "#c06a30", "#8a4a20", "#d8c8a8"]),
            ("jeans_vermelho", ["#3f5a80", "#2f4466", "#9a3a2e", "#702a22", "#e0c040"]),
        ]),
        ("camiseta_manchada", camiseta_manchada, "camiseta e regata encardidas, com suor e sangue seco", [
            ("branca", ["#d0c8b8", "#e0dacc", "#c0aa78", "#882808", "#b0a898"]),
            ("amarela", ["#c8b060", "#d8c47a", "#a89040", "#6e4a32", "#a89850"]),
            ("cinza", ["#8a8a8a", "#9c9c9c", "#6a6658", "#882808", "#767676"]),
        ]),
        ("borracha_bota", borracha_bota, "sola de bota, coturno e galocha (cravos em V com lama)", [
            ("preta", ["#0c0a08", "#2a2622", "#4a4642", "#6a5a40"]),
            ("caramelo", ["#6a4018", "#a8743a", "#c8945a", "#5a4a30"]),
            ("galocha", ["#1e2a1a", "#3e5a30", "#5a7a48", "#6a5a40"]),
        ]),
        ("lona_encerada", lona_encerada, "capa de chuva, bornal, bolsa de ferramenta", [
            ("caqui", ["#6a5a38", "#8a7a50", "#9a8a60", "#b4a67c", "#5a4c30"]),
            ("oliva", ["#3a4228", "#525c38", "#5e6a44", "#7a8660", "#30381e"]),
            ("marrom", ["#4a3020", "#6a4630", "#7a5640", "#9a7660", "#3a2418"]),
        ]),
        ("trico_gorro", trico_gorro, "gorro, cachecol e luva de lã com listra", [
            ("vermelho", ["#5a1a16", "#8a2a24", "#a8443a", "#d8d0c0", "#ece6da"]),
            ("mostarda", ["#6a5018", "#b08a30", "#c8a448", "#6a4028", "#8a5a38"]),
            ("cinza", ["#3a3a3e", "#5a5a5e", "#74747a", "#c06a30", "#d8884a"]),
        ]),
    ],
}

TITULOS = {"predios": "PRÉDIOS / CIDADE", "armas": "ARMAS", "personagens": "PERSONAGENS (roupas)"}


def cores_da(img):
    """Cores usadas de verdade na imagem (sem o transparente), da mais escura para a mais clara."""
    cs = {px[:3] for _n, px in img.convert("RGBA").getcolors(4096) if px[3] > 0}
    cs = sorted(cs, key=lambda c: 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2])
    return ["#%02x%02x%02x" % c for c in cs]


def fonte(tam, negrito=False):
    nome = "DejaVuSans-Bold.ttf" if negrito else "DejaVuSans.ttf"
    try:
        return ImageFont.truetype(os.path.join("/usr/share/fonts/truetype/dejavu", nome), tam)
    except OSError:
        return ImageFont.load_default()


def folha(grupo, linhas, arq):
    """Uma linha por textura: as 3 variações repetidas 3x3 e ampliadas, nome embaixo e as cores em quadradinhos."""
    cel, marg, txt = 288, 18, 74
    W = marg + 3 * (cel + marg)
    topo = 56
    H = topo + len(linhas) * (cel + txt + marg) + marg
    sheet = Image.new("RGB", (W, H), (32, 28, 24))
    d = ImageDraw.Draw(sheet)
    f1, f2, ft = fonte(15, True), fonte(12), fonte(26, True)
    d.text((marg, 14), "PROPOSTAS — " + TITULOS[grupo] + " (não aplicadas)", fill=(230, 210, 170), font=ft)
    for i, (nome, uso, vars_) in enumerate(linhas):
        y0 = topo + i * (cel + txt + marg)
        for j, (var, img) in enumerate(vars_):
            x0 = marg + j * (cel + marg)
            w, h = img.size
            esc = cel // (3 * w)
            big = img.convert("RGBA").resize((w * esc, h * esc), Image.NEAREST)
            if img.mode == "RGBA":  # grade: mostra por cima de vidro sujo escuro para ver o vão
                d.rectangle([x0, y0, x0 + cel - 1, y0 + cel - 1], fill=(74, 86, 84))
            for a in range(3):
                for b in range(3):
                    sheet.paste(big, (x0 + a * w * esc, y0 + b * h * esc), big)
            d.text((x0, y0 + cel + 5), f"{nome}_{var}", fill=(235, 225, 205), font=f1)
            d.text((x0, y0 + cel + 24), f"{w}x{h}", fill=(160, 150, 130), font=f2)
            cx = x0
            for cor in cores_da(img):
                d.rectangle([cx, y0 + cel + 42, cx + 24, y0 + cel + 66], fill=hexc(cor), outline=(70, 62, 54))
                cx += 28
    sheet.save(arq)


def paleta_atual():
    txt = open(IDENTIDADE, encoding="utf-8").read()
    return {h.lower() for h in re.findall(r"#[0-9a-fA-F]{6}", txt)}


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    pal = paleta_atual()
    md = ["# Propostas de texturas — cores", "",
          "Gerado por `ferramentas/texturas_propostas.py`. **Só propostas: nada disto está aplicado no jogo.**",
          "Cada linha de variação lista as cores usadas na imagem (da mais escura para a mais clara);",
          "as cores em **negrito** não existem na paleta atual do `IDENTIDADE_VISUAL.md`.", ""]
    novas, total, avisos = {}, 0, []
    for grupo, texs in GRUPOS.items():
        md += ["## " + TITULOS[grupo], ""]
        linhas = []
        for nome, f, uso, vars_ in texs:
            imgs = []
            md += [f"### {nome}", f"Uso sugerido: {uso}.", ""]
            for var, cs in vars_:
                img = f(cs)
                img.save(os.path.join(SAIDA, f"{grupo}_{nome}_{var}.png"))
                total += 1
                imgs.append((var, img))
                usadas = cores_da(img)
                if not 4 <= len(usadas) <= 6:
                    avisos.append(f"{grupo}_{nome}_{var}: {len(usadas)} cores")
                txt = []
                for c in usadas:
                    if c in pal:
                        txt.append(f"`{c}`")
                    else:
                        txt.append(f"**`{c}`**")
                        novas.setdefault(c, []).append(f"{nome}_{var}")
                w, h = img.size
                md.append(f"- **{var}** ({w}x{h}, {len(usadas)} cores): " + " ".join(txt))
            md.append("")
            linhas.append((nome, uso, imgs))
        folha(grupo, linhas, os.path.join(SAIDA, grupo + ".png"))
    md += ["## Todas as cores novas (fora da paleta atual)", "",
           f"{len(novas)} cores diferentes, da mais escura para a mais clara (e onde aparecem):", ""]
    ordem = sorted(novas, key=lambda h: sum(a * b for a, b in zip(hexc(h), (0.299, 0.587, 0.114))))
    for c in ordem:
        onde = novas[c]
        md.append(f"- `{c}` — " + ", ".join(onde[:4]) + (f" (+{len(onde) - 4})" if len(onde) > 4 else ""))
    md.append("")
    open(os.path.join(SAIDA, "CORES.md"), "w", encoding="utf-8").write("\n".join(md))
    print("ok:", total, "imagens,", len(novas), "cores novas")
    for a in avisos:
        print("aviso:", a)
