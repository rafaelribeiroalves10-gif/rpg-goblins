#!/usr/bin/env python3
"""Texturas no estilo "cartoon" (pedido do dono do jogo, com 3 referências de base: tábuas em vetor cartoon,
machados em pixel art e o passo a passo forma -> contorno -> volume -> brilho). Desenhos NOSSOS, só inspirados:

Regras do estilo:
  - formas grandes e legíveis, pouco ruído;
  - CONTORNO colorido (o tom mais escuro da rampa, nunca preto puro) separando cada peça (tábua, tijolo, telha...);
  - VOLUME em 3 tons: luz em cima/esquerda, base, sombra embaixo/direita;
  - BRILHO forte de 1-2 px na quina de cima (metal: quase branco; lâmina: branco com fio azul-claro);
  - madeira: veio em curvas escuras, pontas lascadas, ferragem escura com rebite laranja;
  - tudo emenda lado a lado (coordenadas dão a volta).
Mesmos nomes das texturas do jogo: com Config.TEXTURA_ESTILO = "cartoon" o jogo usa estas no lugar das
"Poeira Pintada" (as que não têm versão cartoon continuam as de antes).

Uso: python3 ferramentas/texturas_cartoon.py -> texturas/cartoon/*.png, texturas/cartoon/folha.png e
     src/shared/TexturasCartoon.luau (pixels para o jogo montar na hora).
"""
import math
import os
import random
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw  # noqa: E402
from texturas import Tela, hexc  # noqa: E402

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "..", "texturas", "cartoon")

# rampas: contorno, sombra, base, luz, brilho
MAD_ESC = ["#2b1a12", "#5a3a22", "#7a5232", "#9a6c44", "#c08a5c"]
MAD_CLA = ["#3a2414", "#a8743e", "#c8935a", "#e0b27a", "#f4d6a0"]
MAD_CINZA = ["#2a2a2e", "#7c7e82", "#9c9ea2", "#b8babc", "#dcdcd8"]
ACO = ["#1a202c", "#343c4c", "#4c5668", "#6c788c", "#dfe8f2"]
LAMINA = ["#283040", "#7e8898", "#a2acba", "#c8d0dc", "#ffffff"]
FERRAGEM = ["#1c1a1a", "#2e2a28", "#433c38", "#5a524c", "#8a8078"]
REBITE = "#c8642c"


def ramp_tela(w, h, base):
    return Tela(w, h, base)


def hline(t, x0, x1, y, cor):
    for x in range(x0, x1):
        t.p(x, y, cor)


def vline(t, x, y0, y1, cor):
    for y in range(y0, y1):
        t.p(x, y, cor)


def arco(t, cx, cy, rx, ry, a0, a1, cor, passos=40):
    for i in range(passos + 1):
        a = a0 + (a1 - a0) * i / passos
        t.p(int(round(cx + math.cos(a) * rx)), int(round(cy + math.sin(a) * ry)), cor)


# ===================== madeira =====================
def tabuas(w, h, n, R, semente, ferragem=False, veio=True):
    """n tábuas horizontais com contorno, luz em cima, sombra embaixo, veio em curvas, emendas e (opcional) ferragem."""
    r = random.Random(semente)
    t = Tela(w, h, R[2])
    alt = h // n
    for i in range(n):
        y0 = i * alt
        hline(t, 0, w, y0, R[0])  # contorno entre tábuas
        hline(t, 0, w, y0 + 1, R[4] if i % 2 == 0 else R[3])  # brilho da quina de cima
        hline(t, 0, w, y0 + alt - 1, R[1])  # sombra embaixo
        # tom levemente diferente por tábua
        if i % 2 == 1:
            for y in range(y0 + 2, y0 + alt - 1):
                for x in range(w):
                    if (x + y) % 9 == 0:
                        t.p(x, y, R[3])
        # emenda (fim de tábua) com ponta lascada
        xe = r.randint(0, w - 1)
        vline(t, xe, y0 + 1, y0 + alt, R[0])
        t.p(xe + 1, y0 + 1, R[4]); t.p(xe + 1, y0 + 2, R[3])
        t.p(xe - 1, y0 + alt - 2, R[1]); t.p(xe + 1, y0 + alt // 2, R[0])
        if veio:  # veio: arcos escuros e um nó
            for _ in range(2):
                cx, cy = r.randint(0, w - 1), y0 + alt // 2
                rx = r.randint(4, 8)
                arco(t, cx, cy, rx, max(1, alt // 4), math.pi * 1.05, math.pi * 1.95, R[1])
                arco(t, cx + rx + 2, cy + 1, rx, max(1, alt // 5), math.pi * 0.05, math.pi * 0.95, R[1])
            if alt >= 8:
                kx = r.randint(0, w - 1)
                arco(t, kx, y0 + alt // 2, 2, 1, 0, 2 * math.pi, R[0], 16)
    if ferragem:  # ferragem vertical escura com rebites laranja (como a placa de madeira da referência)
        xf = w // 2 - 2
        for y in range(h):
            for dx in range(4):
                t.p(xf + dx, y, FERRAGEM[2] if dx in (1, 2) else FERRAGEM[0])
            t.p(xf + 1, y, FERRAGEM[3])
        for i in range(n):
            yr = i * alt + alt // 2
            t.p(xf + 1, yr, REBITE); t.p(xf + 2, yr, REBITE); t.p(xf + 1, yr - 1, "#f0a060")
    return t.img


def compensado():
    return tabuas(32, 32, 3, MAD_ESC, 501, ferragem=True)


def madeira_cabo():
    return tabuas(32, 32, 2, MAD_CLA, 502)


def madeira_coronha():
    return tabuas(32, 32, 2, MAD_ESC, 503)


def tala_quadriculada():
    """Tala quadriculada em cartoon: losangos com contorno e luz em cima."""
    t = Tela(16, 16, MAD_ESC[1])
    for y in range(16):
        for x in range(16):
            if (x + y) % 8 == 0 or (x - y) % 8 == 0:
                t.p(x, y, MAD_ESC[0])
            elif (x + y) % 8 == 1:
                t.p(x, y, MAD_ESC[3])
    return t.img


# ===================== metal e lâmina =====================
def metal(w, h, R, semente, riscos=1, brilho_azul=False):
    """Metal cartoon suave: base lisa, quina de cima com brilho, sombra e contorno embaixo, quase sem riscos."""
    r = random.Random(semente)
    t = Tela(w, h, R[2])
    for x in range(w):
        t.p(x, 0, R[4])
        t.p(x, 1, R[3])
        t.p(x, h - 2, R[1])
        t.p(x, h - 1, R[0])
    for y in range(2, h // 3):  # reflexo largo e suave (sem pontinhos)
        for x in range(w):
            t.p(x, y, R[3] if y < h // 5 else R[2])
    if brilho_azul:  # fio da lâmina: branco com azul-claro
        for x in range(w):
            t.p(x, 0, "#ffffff"); t.p(x, 1, "#bfe6f8")
    for _ in range(riscos):
        x, y = r.randint(0, w - 1), r.randint(h // 2, h - 4)
        for k in range(3):
            t.p(x + k, y, R[3])
    return t.img


def aco_oxidado():
    return metal(32, 32, ACO, 511)


def aco_escovado():
    return metal(32, 32, LAMINA, 512, riscos=0, brilho_azul=True)


def polimero_gasto():
    return metal(32, 32, ["#121316", "#1e2024", "#2a2c32", "#3c3f46", "#6a6e78"], 513, riscos=0)


def grip_pontilhado():
    """Cabo com textura em pirâmides de 4 px: cada uma com luz, base e sombra (cartoon, contorno escuro)."""
    t = Tela(32, 32, "#2a2c32")
    for by in range(0, 32, 4):
        for bx in range(0, 32, 4):
            t.p(bx, by, "#5a5e68"); t.p(bx + 1, by, "#3c3f46"); t.p(bx, by + 1, "#3c3f46")
            t.p(bx + 2, by + 2, "#1e2024"); t.p(bx + 3, by + 3, "#121316"); t.p(bx + 3, by + 2, "#1e2024")
    return t.img


def cano_fuligem():
    """Ponta do cano: metal cartoon que escurece em faixas até a boca (direita)."""
    img = metal(32, 16, ACO, 514, riscos=0).convert("RGB")
    t = Tela(32, 16, ACO[2])
    t.img = img
    t.px = img.load()
    for y in range(16):
        for x in range(20, 32):
            if x >= 26 or (x + y) % 2 == 0:
                t.p(x, y, "#141210" if x >= 26 else ACO[1])
    vline(t, 25, 0, 16, ACO[0])
    return t.img


def oliva_granada():
    """Gomos da granada: quadrados com contorno escuro, luz em cima/esquerda e brilho de canto."""
    t = Tela(32, 32, "#5c6a30")
    for by in range(0, 32, 8):
        for bx in range(0, 32, 8):
            hline(t, bx, bx + 8, by, "#262c14"); vline(t, bx, by, by + 8, "#262c14")
            hline(t, bx + 1, bx + 7, by + 1, "#8a9a4a"); vline(t, bx + 1, by + 1, by + 7, "#7a8a40")
            hline(t, bx + 1, bx + 8, by + 7, "#3e4820"); vline(t, bx + 7, by + 1, by + 8, "#3e4820")
            t.p(bx + 2, by + 2, "#c4d07a")
    return t.img


def ferrugem_pura():
    """Ferrugem cartoon: manchas grandes laranja com contorno marrom e luz em cima, sobre marrom."""
    r = random.Random(521)
    t = Tela(32, 32, "#7a3a1e")
    for _ in range(3):
        pts = t.mancha(r, r.randint(0, 31), r.randint(0, 31), r.randint(5, 8), "#b4582a")
        for x, y in pts:
            if (x, (y - 1) % 32) not in pts:
                t.p(x, y - 1, "#e08a40")
            if (x, (y + 1) % 32) not in pts:
                t.p(x, y + 1, "#4a1e10")
    return t.img


# ===================== fitas, couro, borracha =====================
def faixa_enrolada(R, semente, w=32, h=32, passo=8):
    """Pano/fita enrolada (como o cabo do machado da referência): voltas diagonais com contorno, luz e sombra."""
    t = Tela(w, h, R[2])
    for y in range(h):
        for x in range(w):
            k = (x + y) % passo
            if k == 0:
                t.p(x, y, R[0])
            elif k == 1:
                t.p(x, y, R[4])
            elif k == 2:
                t.p(x, y, R[3])
            elif k == passo - 1:
                t.p(x, y, R[1])
    r = random.Random(semente)
    for _ in range(2):  # pontinha solta
        x, y = r.randint(0, w - 3), r.randint(0, h - 3)
        t.p(x, y, R[1]); t.p(x + 1, y + 1, R[1])
    return t.img


def fita_prata():
    return faixa_enrolada(["#4a4a4c", "#9a9a96", "#bcbcb6", "#d8d8d2", "#f8f8f4"], 531)


def fita_isolante():
    return faixa_enrolada(["#08080a", "#16161a", "#24242a", "#36363e", "#5a5a66"], 532)


def fita_oliva():
    return faixa_enrolada(["#262c14", "#46522a", "#5c6a30", "#74843e", "#a4b462"], 533)


def couro_cabo():
    return faixa_enrolada(["#2a1a10", "#5a3820", "#7a4c2a", "#96643a", "#c08a58"], 534, passo=6)


def borracha_soleira():
    t = Tela(16, 16, "#2e2a26")
    for y in range(0, 16, 4):
        hline(t, 0, 16, y, "#141210"); hline(t, 0, 16, y + 1, "#4a4440")
    return t.img


# ===================== prédios =====================
def tijolo():
    """Tijolos cartoon: cada um com contorno, luz em cima/esquerda, sombra embaixo/direita; argamassa clara."""
    r = random.Random(541)
    R = ["#3e1a10", "#7a3220", "#a2462c", "#c2603e", "#e08a60"]
    t = Tela(32, 32, "#c8b8a0")  # argamassa
    for fila in range(4):
        y0 = fila * 8
        off = 0 if fila % 2 == 0 else 8
        for b in range(2):
            x0 = off + b * 16
            for y in range(y0 + 1, y0 + 7):
                for x in range(x0 + 1, x0 + 15):
                    t.p(x, y, R[2])
            hline(t, x0 + 1, x0 + 15, y0 + 1, R[4]); vline(t, x0 + 1, y0 + 1, y0 + 7, R[3])
            hline(t, x0 + 1, x0 + 15, y0 + 6, R[1]); vline(t, x0 + 14, y0 + 2, y0 + 7, R[1])
            hline(t, x0 + 1, x0 + 15, y0 + 7, R[0])
            if r.random() < 0.5:  # lasquinha
                cx = x0 + r.randint(4, 11)
                t.p(cx, y0 + 3, R[1]); t.p(cx + 1, y0 + 3, R[1]); t.p(cx, y0 + 2, R[4])
    return t.img


def concreto_rachado():
    """Concreto cartoon: placas grandes com junta contornada, 1 rachadura com contorno e luz, poucas pintas."""
    r = random.Random(542)
    R = ["#4a4038", "#8a7c6a", "#a8987e", "#c2b49a", "#e0d4bc"]
    t = Tela(32, 32, R[2])
    hline(t, 0, 32, 0, R[0]); hline(t, 0, 32, 1, R[4]); vline(t, 0, 0, 32, R[0]); vline(t, 1, 1, 32, R[3])
    hline(t, 0, 32, 31, R[1])
    x, y = 8, 9
    for _ in range(14):
        t.p(x, y, R[0]); t.p(x, y - 1, R[4])
        x += 1
        y += r.choice([-1, 0, 1, 1])
    for _ in range(4):
        px_, py = r.randint(3, 30), r.randint(3, 30)
        t.p(px_, py, R[1]); t.p(px_ + 1, py, R[1]); t.p(px_, py - 1, R[3])
    return t.img


def reboco():
    """Reboco cartoon liso: parede pintada só com pinceladas horizontais de luz e sombra (sem tijolo aparecendo)."""
    r = random.Random(544)
    R = ["#5a4434", "#b49a80", "#cdb496", "#e0caae", "#f2e2c8"]
    t = Tela(32, 32, R[2])
    for k in range(8):  # pinceladas espalhadas: uma por faixa de 4 px, alternando luz e sombra
        y = k * 4 + r.randint(0, 1)
        x = r.randint(0, 31)
        comp = r.randint(7, 13)
        cor = R[3] if k % 2 == 0 else R[1]
        for d in range(comp):
            t.p(x + d, y, cor)
            if d > 1 and d < comp - 2:
                t.p(x + d, y + 1, cor)
        if cor == R[3]:
            for d in range(1, comp - 1):
                t.p(x + d, y - 1, R[4])
    return t.img


def reboco_quebrado():
    """Adesivo 48x32: pedaço de reboco que caiu mostrando o tijolo; borda irregular com contorno e luz (fundo
    transparente: vai por cima da parede de reboco, só em algumas paredes, sorteado)."""
    r = random.Random(545)
    w, h = 48, 32
    tij = tijolo().load()
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    pts = set()
    cx, cy = w / 2, h / 2
    for a in range(0, 360, 3):
        rr = 1 + 0.25 * math.sin(math.radians(a * 3 + 40)) + 0.12 * math.sin(math.radians(a * 7)) + r.random() * 0.08
        for k in range(100):
            f = k / 100 * rr
            x = int(round(cx + math.cos(math.radians(a)) * f * (w / 2 - 4)))
            y = int(round(cy + math.sin(math.radians(a)) * f * (h / 2 - 4)))
            if 0 <= x < w and 0 <= y < h:
                pts.add((x, y))
    for x, y in pts:
        px[x, y] = tij[x % 32, y % 32] + (255,)
    for x, y in pts:  # beirada: reboco grosso com luz em cima/esquerda e sombra (contorno) embaixo/direita
        for dx, dy in ((0, -1), (-1, 0), (0, 1), (1, 0)):
            q = (x + dx, y + dy)
            if q not in pts and 0 <= q[0] < w and 0 <= q[1] < h:
                px[q] = hexc("#f2e2c8" if dy < 0 or dx < 0 else "#5a4434") + (255,)
    return img


def telha(R, semente, w=32, h=16):
    """Telhas cartoon em escamas: arco com contorno embaixo, luz em cima."""
    t = Tela(w, h, R[2])
    for fila in range(2):
        y0 = fila * 8
        off = 0 if fila == 0 else 4
        for x0 in range(off, w + off, 8):
            arco(t, x0 + 4, y0 + 2, 4, 5, 0.05 * math.pi, 0.95 * math.pi, R[0], 30)
            arco(t, x0 + 4, y0 + 1, 3, 4, 0.1 * math.pi, 0.9 * math.pi, R[1], 24)
            t.p(x0 + 2, y0 + 1, R[4]); t.p(x0 + 3, y0 + 1, R[4]); t.p(x0 + 2, y0 + 2, R[3])
    return t.img


def telha_barro():
    return telha(["#3e1a0e", "#7a3418", "#a24a22", "#c4683a", "#e8946a"], 551)


def telha_amianto():
    """Fibrocimento ondulado: ondas verticais com luz e sombra (cartoon)."""
    R = ["#3a3a38", "#6e6c66", "#8e8c86", "#aaa8a2", "#d0cec8"]
    t = Tela(32, 16, R[2])
    for x in range(32):
        k = x % 8
        cor = [R[4], R[3], R[2], R[2], R[1], R[1], R[0], R[3]][k]
        vline(t, x, 0, 16, cor)
    hline(t, 0, 32, 15, R[0])
    return t.img


def chapa_zinco():
    R = ["#2a2e34", "#5a6068", "#7a8088", "#9aa0a8", "#dfe4ea"]
    t = Tela(32, 32, R[2])
    for x in range(32):
        k = x % 6
        vline(t, x, 0, 32, [R[3], R[3], R[2], R[2], R[2], R[1]][k])
    for y in (4, 20):
        for x in range(2, 32, 12):
            t.p(x, y, REBITE); t.p(x, y - 1, "#f0a060"); t.p(x, y + 1, "#a24a22")  # rebite, ferrugem curta
    return t.img


def calcada():
    R = ["#4a4640", "#86807a", "#a09a92", "#bab4ac", "#dcd6ce"]
    t = Tela(16, 16, R[2])
    hline(t, 0, 16, 0, R[0]); vline(t, 0, 0, 16, R[0]); hline(t, 1, 16, 1, R[4]); vline(t, 1, 1, 16, R[3])
    hline(t, 1, 16, 15, R[1]); vline(t, 15, 1, 16, R[1])
    t.p(9, 8, R[1]); t.p(10, 8, R[1]); t.p(9, 7, R[3])
    return t.img


def asfalto(faixa=False):
    r = random.Random(561)
    R = ["#1a1816", "#2e2b28", "#3c3936", "#4c4844", "#6e6862"]
    t = Tela(32, 32, R[2])
    for _ in range(9):  # pedrinhas com luz em cima
        x, y = r.randint(0, 31), r.randint(0, 31)
        t.p(x, y, R[3]); t.p(x, y - 1, R[4]); t.p(x + 1, y, R[1])
    x, y = 4, 22
    for _ in range(10):  # uma rachadura
        t.p(x, y, R[0]); t.p(x, y - 1, R[3])
        x += 1
        y += r.choice([-1, 0, 0, 1])
    if faixa:
        for xx in (13, 14, 17, 18):
            for yy in range(32):
                t.p(xx, yy, "#e0b030" if xx in (13, 17) else "#b88a20")
    return t.img


def asfalto_faixa():
    return asfalto(True)


def vidro_sujo():
    """Vidro cartoon: azul-esverdeado com 2 reflexos diagonais brancos (o clássico 'brilho de vidro')."""
    R = ["#24302e", "#3e4e4c", "#4e605e", "#6a7e7c", "#e8f4f2"]
    t = Tela(32, 32, R[2])
    for y in range(32):
        for x in range(32):
            k = (x + y) % 32
            if k in (4, 5, 6):
                t.p(x, y, R[4] if k != 6 else R[3])
            elif k in (10,):
                t.p(x, y, R[3])
            elif y > 26:
                t.p(x, y, R[1])
    return t.img


def trinca():
    """Adesivo: vidro quebrado em cartoon (linhas de impacto com contorno e brilho)."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = (16, 16)
    for a in range(0, 360, 45):
        rad = math.radians(a + 10)
        fim = (c[0] + math.cos(rad) * 15, c[1] + math.sin(rad) * 15)
        d.line([c, fim], fill=hexc("#1c2422") + (255,), width=1)
        d.line([(c[0] + 1, c[1]), (fim[0] + 1, fim[1])], fill=hexc("#ffffff") + (220,), width=1)
    d.ellipse([10, 10, 22, 22], outline=hexc("#1c2422") + (255,))
    return img


def lataria(base, luz, brilho, sombra, contorno, semente):
    """Lataria cartoon suave: pintura lisa, um reflexo diagonal largo (sem fios), 1 manchinha de ferrugem embaixo."""
    r = random.Random(semente)
    t = Tela(32, 32, base)
    for y in range(32):
        for x in range(32):
            if (x - y) % 32 in (6, 7, 8, 9, 10, 11):
                t.p(x, y, luz)
    pts = t.mancha(r, r.randint(0, 31), r.randint(26, 29), 3, "#a45428")
    for x, y in pts:
        if (x, (y - 1) % 32) not in pts:
            t.p(x, y - 1, sombra)
    return t.img


def grade_carro():
    """Grade da frente (estica na peça): moldura clara e frisos deitados."""
    t = Tela(32, 16, "#1c1c1e")
    for y in (3, 6, 9, 12):
        hline(t, 1, 31, y, "#6a6e74"); hline(t, 1, 31, y + 1, "#3a3d41")
    for x in (0, 31):
        vline(t, x, 0, 16, "#8a8d91")
    hline(t, 0, 32, 0, "#a4a8ac"); hline(t, 0, 32, 15, "#5a5d61")
    for y in range(5, 11):
        for x in range(13, 19):
            if (x - 15.5) ** 2 + (y - 7.5) ** 2 < 8:
                t.p(x, y, "#a4a8ac")
    return t.img


def calota():
    """Roda de carro (estica na peça): aro claro, cinco furos, parafusos e o miolo."""
    t = Tela(32, 32, "#232325")
    for y in range(32):
        for x in range(32):
            dx, dy = x - 15.5, y - 15.5
            q, a = math.hypot(dx, dy), math.atan2(dy, dx)
            if q > 15.5:
                continue
            c = "#8a8d91"
            if q > 13.5:
                c = "#c4c8cc" if dx + dy < 0 else "#6a6e72"
            elif q > 12.3:
                c = "#5a5d61"
            elif 6.5 < q < 11.3 and math.cos(5 * a) > 0.1:
                c = "#2a2a2c"
            elif q < 3.6:
                c = "#c4c8cc" if dx + dy < -1 else "#a4a8ac"
            elif q < 4.6:
                c = "#5a5d61"
            t.p(x, y, c)
    return t.img


def painel_moto():
    """Painel da moto (estica na peça): dois mostradores com ponteiro."""
    t = Tela(32, 16, "#232325")
    for cx, ang in ((8, -2.3), (23, -0.7)):
        for y in range(16):
            for x in range(32):
                q = math.hypot(x - cx, y - 7.5)
                if q < 6.8:
                    t.p(x, y, "#a4a8ac" if q > 5.8 else "#ecebe4")
        for k in range(5):
            t.p(round(cx + math.cos(ang) * k), round(7.5 + math.sin(ang) * k), "#c4261c")
    t.p(15, 3, "#5aa84a"); t.p(15, 12, "#e08a1e")
    return t.img


def banco_moto():
    """Banco de courvin preto: gomos com costura clara."""
    t = Tela(16, 16, "#232325")
    for x in range(16):
        t.p(x, 0, "#0c0c0e"); t.p(x, 1, "#3a3d41")
        if x % 3 != 2:
            t.p(x, 14, "#6a6e72")
    hline(t, 3, 9, 4, "#3a3d41")
    return t.img


def motor_moto():
    """Alumínio fundido do motor (neutra): placa com junta, parafusos e graxa."""
    r = random.Random(745)
    t = Tela(16, 16, "#dcdcdc")
    t.mancha(r, 10, 11, 3, "#a8a8a8")
    hline(t, 0, 16, 0, "#8c8c8c"); hline(t, 0, 16, 1, "#ffffff"); vline(t, 0, 0, 16, "#8c8c8c"); vline(t, 1, 1, 16, "#f0f0f0")
    for x, y in ((3, 3), (12, 3), (3, 12), (12, 12)):
        t.p(x, y, "#8c8c8c"); t.p(x + 1, y, "#8c8c8c"); t.p(x, y + 1, "#8c8c8c"); t.p(x + 1, y + 1, "#6a6a6a"); t.p(x, y, "#ffffff")
    return t.img


def lataria_vinho():
    return lataria("#8a2a24", "#a8443a", "#e08a7a", "#5a1814", "#2e0a08", 571)


def lataria_azul():
    return lataria("#2f5a8a", "#4a78a8", "#a8d0f0", "#1c3a5c", "#0c1a2c", 572)


def lataria_branca():
    return lataria("#c9c2b5", "#e2ddd2", "#ffffff", "#8e887c", "#4a4640", 573)


def lataria_verde():
    return lataria("#4f6a3a", "#6a8a4e", "#b4d08a", "#304422", "#142010", 574)


def lataria_preta():
    return lataria("#22252a", "#3a3e46", "#8a92a0", "#121418", "#050608", 575)


def lataria_amarela():
    return lataria("#c08a2a", "#dcaa44", "#fff0a0", "#7a5418", "#3a2808", 576)


def pneu():
    t = Tela(16, 16, "#26262a")
    for y in range(16):
        for x in range(16):
            k = (x + (y // 4) * 2) % 8
            if k == 0:
                t.p(x, y, "#0c0c0e")
            elif k == 1:
                t.p(x, y, "#4a4a52")
    return t.img


def ferrugem_borda():
    img = lataria("#8a2a24", "#8a2a24", "#8a2a24", "#8a2a24", "#8a2a24", 577).crop((0, 16, 32, 32)).convert("RGBA")
    px = img.load()
    r = random.Random(578)
    t = Tela(32, 16, "#8a2a24")
    for _ in range(4):
        pts = t.mancha(r, r.randint(0, 31), r.randint(12, 15), r.randint(3, 4), "#b4582a")
        for x, y in pts:
            if (x, (y - 1) % 16) not in pts:
                t.p(x, y - 1, "#e08a40")
    for x in range(32):
        t.p(x, 15, "#4a1e10")
    img = t.img.convert("RGBA")
    px = img.load()
    for y in range(16):
        for x in range(32):
            if y < 7 or px[x, y][:3] == hexc("#8a2a24"):  # em cima, só o pedaço da mancha que deu a volta
                px[x, y] = (0, 0, 0, 0)
    return img


# ===================== neutras (o jogo tinge com a cor da peça) =====================
# Desenho em cinza claro: a Texture multiplica pela cor da peça (Decal.Color3), então serve em qualquer cor.
CZ = ["#8c8c8c", "#b4b4b4", "#dcdcdc", "#f0f0f0", "#ffffff"]  # contorno, sombra, base, luz, brilho


def metal_tinta():
    """Chapa pintada: reflexo diagonal largo, lascas na pintura e um risco."""
    r = random.Random(701)
    t = Tela(32, 32, CZ[2])
    for y in range(32):
        for x in range(32):
            if (x - y) % 32 in (6, 7, 8, 9, 10, 11):
                t.p(x, y, CZ[3])
            elif (x - y) % 32 == 14:
                t.p(x, y, CZ[4])
    for cx, cy in ((24, 5), (5, 21), (19, 28)):
        t.mancha(r, cx, cy, 2, CZ[0], sombra=CZ[4])
    hline(t, 12, 18, 16, CZ[1]); hline(t, 13, 18, 17, CZ[4])
    return t.img


def ferrugem_tinta():
    """Metal velho: manchas grandes com borda e escorridos."""
    r = random.Random(702)
    t = Tela(32, 32, CZ[2])
    for cx, cy in ((7, 6), (22, 13), (10, 23), (27, 28)):
        t.mancha(r, cx, cy, 6, CZ[1], realce=CZ[4])
        t.mancha(r, cx, cy + 1, 2, CZ[0])
        vline(t, cx + 1, cy + 3, cy + 3 + r.randint(3, 7), CZ[1])
    return t.img


def reboco_tinta():
    """Parede pintada: pinceladas largas claras e escuras."""
    r = random.Random(703)
    t = Tela(32, 32, CZ[2])
    for k in range(9):
        x, y, c = r.randint(0, 31), (k * 7 + r.randint(0, 2)) % 32, CZ[3] if k % 2 else "#cacaca"
        hline(t, x, x + r.randint(6, 10), y, c)
        hline(t, x + 1, x + r.randint(4, 7), y + 1, c)
    return t.img


def concreto_tinta():
    """Placa de concreto 32x32: junta, quina clara, uma racha e furinhos."""
    r = random.Random(704)
    t = Tela(32, 32, CZ[2])
    hline(t, 0, 32, 0, CZ[0]); vline(t, 0, 0, 32, CZ[0]); hline(t, 1, 32, 1, CZ[4]); vline(t, 1, 1, 32, CZ[3])
    hline(t, 1, 32, 31, CZ[1]); vline(t, 31, 1, 32, CZ[1])
    t.racha(r, 7, 10, 10, CZ[0], CZ[4])
    for x, y in ((5, 26), (25, 6), (26, 22), (14, 27)):
        t.p(x, y, CZ[1]); t.p(x, y + 1, CZ[4])
    return t.img


def tijolo_tinta():
    t = Tela(32, 32, CZ[2])
    for y in range(32):
        f, dy = y // 8, y % 8
        for x in range(32):
            dx = (x + (f % 2) * 8) % 16
            t.p(x, y, CZ[0] if dy == 0 or dx == 0 else CZ[4] if dy == 1 else CZ[1] if dy == 7 or dx == 15 else CZ[2] if ((x + (f % 2) * 8) // 16 + f) % 3 else CZ[3])
    return t.img


def tabua_tinta():
    return tabuas(32, 32, 4, CZ, 706)


def telha_tinta():
    return telha(CZ, 707)


def papelao_tinta():
    """Papelão: ondas verticais finas, vinco e fita."""
    t = Tela(32, 32, CZ[2])
    for x in range(0, 32, 4):
        vline(t, x, 0, 32, "#d0d0d0"); vline(t, x + 1, 0, 32, "#e6e6e6")
    hline(t, 0, 32, 0, CZ[1]); hline(t, 0, 32, 1, CZ[4])
    for y in (15, 16):
        hline(t, 0, 32, y, CZ[3])
    hline(t, 0, 32, 17, CZ[1])
    return t.img


def tecido_tinta():
    """Pano: trama macia em xadrez e duas dobras."""
    t = Tela(16, 16, CZ[2])
    for y in range(16):
        for x in range(16):
            k = (x // 2 + y // 2) % 2
            t.p(x, y, "#e4e4e4" if k else "#d4d4d4")
            if (x + y) % 16 == 3:
                t.p(x, y, CZ[1])
            elif (x + y) % 16 == 4:
                t.p(x, y, CZ[4])
    return t.img


def plastico_tinta():
    """Plástico: liso, um brilho curto no alto e a sombra da emenda."""
    t = Tela(32, 32, CZ[2])
    hline(t, 0, 32, 0, CZ[4]); hline(t, 0, 32, 1, CZ[3]); hline(t, 0, 32, 31, CZ[1])
    for k in range(5):
        hline(t, 22 - k, 27 - k, 5 + k, CZ[3])
    hline(t, 5, 12, 22, "#cecece"); hline(t, 7, 11, 23, "#cecece")
    return t.img


def piso_tinta():
    """Piso e azulejo: quatro ladrilhos com rejunte, quina clara e um veio em dois deles."""
    r = random.Random(711)
    t = Tela(32, 32, CZ[2])
    for a in (0, 16):
        for b in (0, 16):
            hline(t, a, a + 16, b, CZ[0]); vline(t, a, b, b + 16, CZ[0])
            hline(t, a + 1, a + 15, b + 1, CZ[4]); vline(t, a + 1, b + 1, b + 15, CZ[3])
            hline(t, a + 1, a + 16, b + 15, CZ[1])
            if a == b:
                t.racha(r, a + 4, b + 5, 7, "#c6c6c6", CZ[3])
            else:
                hline(t, a + 9, a + 13, b + 4, CZ[4]); hline(t, a + 8, a + 12, b + 5, CZ[3])
    return t.img


def grama_tinta():
    """Capim: tufinhos em V, claros em cima e escuros no pé."""
    r = random.Random(712)
    t = Tela(32, 32, CZ[2])
    for k in range(14):
        x, y = (k * 9 + r.randint(0, 3)) % 32, (k * 5 + r.randint(0, 2)) % 32
        for dx, h in ((-2, 2), (0, 4), (2, 3)):
            vline(t, x + dx, y - h, y, CZ[4] if dx == 0 else CZ[3])
            t.p(x + dx, y, CZ[0])
        hline(t, x - 2, x + 3, y + 1, CZ[1])
    return t.img


def terra_tinta():
    """Chão de terra e areia: manchas macias e pedrinhas com luz em cima."""
    r = random.Random(713)
    t = Tela(32, 32, CZ[2])
    for cx, cy in ((6, 8), (22, 4), (15, 20), (28, 26)):
        t.mancha(r, cx, cy, 6, "#cccccc")
    for x, y in ((4, 18), (12, 4), (19, 12), (27, 17), (9, 28), (22, 29)):
        hline(t, x, x + 3, y, CZ[4]); hline(t, x, x + 3, y + 1, CZ[3]); hline(t, x, x + 3, y + 2, CZ[0])
    return t.img


def xadrez_tinta():
    """Chapa antiderrapante: tracinhos em relevo alternados."""
    t = Tela(16, 16, "#cccccc")
    for a in (0, 8):
        for b in (0, 8):
            for k in range(5):
                x, y = (a + 1 + k, b + 1 + k) if a == b else (a + 6 - k, b + 1 + k)
                t.p(x, y, CZ[4]); t.p(x, y + 1, CZ[0])
    return t.img


def camuflado_tinta():
    """Lona do exército: manchas largas de três tons."""
    r = random.Random(715)
    t = Tela(32, 32, CZ[2])
    for cor, n, tam in (("#b0b0b0", 5, 5), ("#f2f2f2", 4, 4), ("#8e8e8e", 4, 3)):
        for k in range(n):
            x, y = r.randint(0, 31), (k * 32 // n + r.randint(0, 5)) % 32
            for a in range(3):  # três bolas emendadas: mancha comprida
                cx, cy, q = x + a * tam, y + r.randint(-2, 2), tam - a % 2
                for dy in range(-q // 2, q // 2 + 1):
                    hline(t, cx - q, cx + q - abs(dy), cy + dy, cor)
    return t.img


def saco_tinta():
    """Saco de areia: juta trançada, com a costura da boca."""
    t = Tela(16, 16, CZ[2])
    for y in range(16):
        for x in range(16):
            a = (x // 2 + y // 2) % 2
            t.p(x, y, (CZ[3] if x % 2 == 0 else CZ[2]) if a else (CZ[1] if y % 2 else "#cacaca"))
    hline(t, 0, 16, 13, CZ[1])
    for x in range(0, 16, 4):
        vline(t, x + 1, 12, 15, CZ[4]); t.p(x + 2, 14, CZ[0])
    return t.img


def gabiao_tinta():
    """Gabião: pano grosso apertado por uma tela de arame, estufado entre os fios."""
    t = Tela(16, 16, CZ[2])
    for y in range(16):
        for x in range(16):
            dx, dy = x % 8, y % 8
            t.p(x, y, CZ[0] if dx == 0 or dy == 0 else CZ[4] if dx == 1 or dy == 1 else CZ[1] if dx == 7 or dy == 7 else CZ[3] if dx + dy < 7 else CZ[2])
    return t.img


def taco_tinta():
    """Piso de taco: quadros de tabuinhas, um deitado e um em pé."""
    r = random.Random(718)
    t = Tela(32, 32, CZ[2])
    for a in (0, 16):
        for b in (0, 16):
            pe = a != b
            for k in range(4):
                cor = (CZ[2], CZ[3], "#cacaca", CZ[2])[(k + a // 16 + r.randint(0, 1)) % 4]
                for i in range(16):
                    for j in range(4):
                        c = CZ[1] if j == 3 or i == 15 else CZ[4] if j == 0 and i > 1 else cor
                        x, y = (a + k * 4 + j, b + i) if pe else (a + i, b + k * 4 + j)
                        t.p(x, y, c)
    return t.img


def pele_zumbi_tinta():
    """Pele podre: manchas, veias que se abrem e umas feridinhas com borda clara."""
    r = random.Random(721)
    t = Tela(32, 32, CZ[2])
    for cx, cy, q in ((6, 7, 5), (23, 4, 4), (14, 19, 5), (28, 24, 4)):
        t.mancha(r, cx, cy, q, "#c2c2c2")
        t.mancha(r, cx + 1, cy + 1, max(1, q - 3), CZ[1])
    for x, y in ((20, 10), (3, 24)):  # veia: desce torta e abre em duas
        for k in range(7):
            t.p(x, y, CZ[1]); y += 1; x += r.choice((0, 0, 1, -1))
        for k in range(3):
            t.p(x - k, y + k, CZ[1]); t.p(x + k, y + k, "#c2c2c2")
    for x, y in ((11, 3), (27, 16), (9, 28)):
        hline(t, x, x + 2, y, CZ[0]); hline(t, x, x + 2, y + 1, CZ[1]); hline(t, x, x + 3, y - 1, CZ[4]); t.p(x - 1, y, CZ[3])
    for x, y in ((16, 6), (4, 15), (24, 29), (18, 26)):
        hline(t, x, x + 2, y, CZ[3])
    return t.img


def roupa_zumbi_tinta():
    """Roupa velha: trama, dobras, sujeira e rasgos com a linha solta."""
    r = random.Random(722)
    t = Tela(32, 32, CZ[2])
    for y in range(32):
        for x in range(32):
            t.p(x, y, CZ[2] if (x + y) % 2 else "#d2d2d2")
    for cx, cy, q in ((8, 25, 5), (25, 9, 4)):
        t.mancha(r, cx, cy, q, "#bcbcbc")
    for x, y, n in ((3, 4, 9), (18, 20, 10)):  # dobra em diagonal
        for k in range(n):
            t.p(x + k, y + k // 2, CZ[1]); t.p(x + k, y + k // 2 + 1, CZ[3])
    for x, y, n in ((14, 11, 5), (24, 27, 4), (4, 17, 3)):  # rasgo
        hline(t, x, x + n, y, CZ[0]); hline(t, x + 1, x + n - 1, y + 1, CZ[0]); hline(t, x, x + n, y - 1, CZ[4])
        t.p(x + n // 2, y + 2, CZ[4])
    return t.img


def cabelo_tinta():
    """Cabelo: mechas em pé de três tons."""
    r = random.Random(723)
    t = Tela(16, 16, CZ[2])
    for x in range(16):
        c = (CZ[1], CZ[2], CZ[3], CZ[2])[x % 4]
        a = r.randint(0, 15)
        for y in range(16):
            t.p(x, y, CZ[0] if x % 4 == 0 and (y + a) % 16 < 6 else CZ[4] if x % 4 == 2 and (y + a) % 16 < 3 else c)
    return t.img


def carne_tinta():
    """Carne viva: fibras deitadas, molhadas, com brilho."""
    r = random.Random(724)
    t = Tela(16, 16, CZ[2])
    for y in range(16):
        hline(t, 0, 16, y, (CZ[2], CZ[3], CZ[1])[y % 3])
        x = r.randint(0, 15)
        hline(t, x, x + 3, y, CZ[0] if y % 3 == 2 else CZ[1])
    for x, y in ((3, 4), (10, 10), (13, 1)):
        hline(t, x, x + 2, y, CZ[4])
    return t.img


def pele_tinta():
    """Pele de gente: quase lisa, só um rubor macio e uma pincelada clara (o rosto fica limpo)."""
    r = random.Random(731)
    t = Tela(32, 32, CZ[2])
    for cx, cy, q in ((8, 23, 4), (25, 10, 4)):
        t.mancha(r, cx, cy, q, "#d2d2d2")
    for x, y, n in ((5, 5, 4), (19, 27, 5), (22, 17, 2)):
        hline(t, x, x + n, y, "#e6e6e6")
    return t.img


def malha_tinta():
    """Malha de camiseta e casaco: fio fino em pé e dobras macias."""
    t = Tela(32, 32, CZ[2])
    for y in range(32):
        for x in range(0, 32, 2):
            t.p(x, y, "#d6d6d6")
    for x, y, n in ((3, 6, 8), (17, 15, 10), (6, 25, 7)):  # dobra: sombra embaixo da luz
        for k in range(n):
            t.p(x + k, y + k // 3, CZ[3]); t.p(x + k, y + k // 3 + 1, CZ[1])
    return t.img


def jeans_tinta():
    """Jeans: sarja em diagonal, desbotado no meio e fio claro solto."""
    r = random.Random(733)
    t = Tela(32, 32, CZ[2])
    for cx, cy, q in ((16, 12, 7), (4, 28, 4)):
        t.mancha(r, cx, cy, q, "#e6e6e6")
    for y in range(32):
        for x in range(32):
            if (x + y) % 4 == 0:
                t.p(x, y, "#c2c2c2")
    for x, y in ((9, 5), (24, 20), (13, 27), (28, 7)):
        hline(t, x, x + 2, y, CZ[4])
    return t.img


def couro_tinta():
    """Couro: liso, com vinco escuro, arranhão claro e brilho no alto."""
    t = Tela(32, 32, CZ[2])
    hline(t, 4, 15, 3, CZ[3]); hline(t, 6, 11, 2, CZ[4])
    for x, y, n in ((18, 10, 9), (3, 19, 8), (20, 27, 7)):
        for k in range(n):
            t.p(x + k, y - k // 3, CZ[1])
        hline(t, x + 1, x + n - 2, y + 1, CZ[3])
    for x, y in ((10, 11), (27, 19), (14, 24)):
        t.p(x, y, CZ[4]); t.p(x + 1, y - 1, CZ[4])
    return t.img


def lataria_tinta():
    """Pintura de carro e moto em qualquer cor: reflexo diagonal largo, um fio de brilho e poeira leve."""
    r = random.Random(741)
    t = Tela(32, 32, CZ[2])
    for cx, cy, q in ((22, 26, 4), (4, 14, 3)):
        t.mancha(r, cx, cy, q, "#cecece")
    for y in range(32):
        for x in range(32):
            k = (x - y) % 32
            if 6 <= k <= 11:
                t.p(x, y, CZ[3])
            elif k == 14:
                t.p(x, y, CZ[4])
            elif k == 22:
                t.p(x, y, "#d0d0d0")
    return t.img


def farol_lente():
    """Farol ou lanterna (estica na peça): aro escuro, lente em gomos e um brilho no canto."""
    t = Tela(16, 16, CZ[2])
    for y in range(16):
        for x in range(16):
            if x in (0, 15) or y in (0, 15):
                t.p(x, y, "#606060")
            elif x in (1, 14) or y in (1, 14):
                t.p(x, y, CZ[1])
            elif x % 4 == 0:
                t.p(x, y, "#c0c0c0")
    for x, y in ((3, 3), (4, 3), (5, 3), (3, 4), (4, 4), (3, 5), (11, 11), (12, 11)):
        t.p(x, y, CZ[4])
    return t.img


def madeira_movel_tinta():
    """Madeira de móvel: veio comprido e ondulado, um nó e uma lasca. Sem emenda de tábua."""
    t = Tela(32, 32, CZ[2])
    for y0, cor, fase in ((3, "#c0c0c0", 0), (4, "#e8e8e8", 0), (10, "#cacaca", 2), (17, "#b4b4b4", 4), (18, "#ececec", 4), (25, "#c6c6c6", 1), (29, "#d0d0d0", 3)):
        for x in range(32):
            t.p(x, (y0 + round(1.3 * math.sin(2 * math.pi * x / 32 + fase))) % 32, cor)
    for x, y, cor in ((21, 11, "#a8a8a8"), (22, 11, "#a8a8a8"), (23, 12, "#b4b4b4"), (20, 12, "#b4b4b4"), (21, 13, "#a8a8a8"), (22, 13, "#a8a8a8"), (21, 12, CZ[1]), (22, 12, "#9c9c9c")):
        t.p(x, y, cor)
    hline(t, 5, 10, 22, CZ[4]); hline(t, 6, 10, 23, "#a8a8a8")
    return t.img


def metal_movel_tinta():
    """Chapa pintada de armário e cama: brilho em pé, riscos e descascado pequeno."""
    t = Tela(32, 32, CZ[2])
    for x in range(5, 10):
        vline(t, x, 0, 32, "#eaeaea")
    vline(t, 12, 0, 32, "#f0f0f0"); vline(t, 26, 0, 32, "#cecece"); vline(t, 27, 0, 32, "#cecece")
    for k in range(5):
        t.p(17 + k, 9 + k // 2, CZ[4]); t.p(17 + k, 10 + k // 2, "#b4b4b4")
    for x, y in ((20, 24), (21, 24), (22, 24), (21, 25), (22, 25), (3, 15), (3, 16)):
        t.p(x, y, "#9c9c9c")
    hline(t, 20, 23, 23, CZ[4])
    return t.img


def colchao_tinta():
    """Colchão: matelassê em losangos, com o botão no cruzamento."""
    t = Tela(16, 16, "#e4e4e4")
    for y in range(16):
        for x in range(16):
            a, b = (x + y) % 16, (x - y) % 16
            if a == 0 or b == 0:
                t.p(x, y, "#b4b4b4")
            elif a == 1 or b == 15:
                t.p(x, y, "#f6f6f6")
    for x, y in ((0, 0), (8, 8)):
        t.p(x, y, "#8c8c8c")
    return t.img


def lencol_tinta():
    """Lençol e manta: dobras macias atravessadas."""
    t = Tela(32, 32, "#e4e4e4")
    for x in range(32):
        for y0, amp, fase in ((6, 2.4, 0), (17, 1.8, 2), (26, 2.2, 4)):
            y = y0 + round(amp * math.sin(2 * math.pi * x / 32 + fase))
            t.p(x, y % 32, "#c0c0c0"); t.p(x, (y + 1) % 32, "#d0d0d0"); t.p(x, (y - 1) % 32, CZ[4])
    return t.img


def papel_tinta():
    """Papel ou etiqueta (estica na peça): linhas de escrita."""
    t = Tela(16, 16, "#f0f0f0")
    hline(t, 0, 16, 15, "#c0c0c0"); vline(t, 15, 0, 16, "#d0d0d0")
    for y, n in ((3, 7), (6, 12), (8, 11), (10, 12), (12, 8)):
        for x in range(2, 2 + n):
            if (x * 5 + y) % 7:
                t.p(x, y, "#8c8c8c" if y == 3 else "#b4b4b4")
    return t.img


def lobo_laje_tinta():
    """Laje da boca de lobo: concreto com borda, escorrido de água, limo no canto e furos de içar."""
    r = random.Random(761)
    t = Tela(32, 32, CZ[2])
    t.mancha(r, 9, 22, 6, CZ[1]); t.mancha(r, 24, 9, 5, CZ[3])
    hline(t, 0, 32, 0, CZ[4]); hline(t, 0, 32, 31, CZ[0]); hline(t, 0, 32, 30, CZ[1])
    for x, n in ((4, 9), (11, 5), (18, 12), (27, 7)):
        vline(t, x, 31 - n, 31, CZ[0]); vline(t, x + 1, 33 - n, 31, CZ[1])
    for cx in (8, 24):
        for x in range(cx - 1, cx + 3):
            for y in range(6, 10):
                t.p(x, y, CZ[0])
        hline(t, cx - 1, cx + 3, 10, CZ[4])
    t.racha(r, 14, 3, 10, CZ[0], CZ[4])
    return t.img


def lobo_ferro_tinta():
    """Barra da grelha: ferro gasto, com lascas claras e pontos de ferrugem."""
    r = random.Random(762)
    t = Tela(16, 16, CZ[2])
    t.mancha(r, 4, 5, 3, CZ[1]); t.mancha(r, 12, 12, 3, CZ[1])
    for x, y, n in ((1, 2, 3), (9, 4, 4), (3, 9, 4), (11, 8, 2), (6, 14, 4)):
        hline(t, x, x + n, y, CZ[4]); hline(t, x, x + n, y + 1, CZ[0])
    return t.img


def lobo_lodo_tinta():
    """Lodo: poças moles com brilho, folha seca e bolhas."""
    r = random.Random(763)
    t = Tela(16, 16, CZ[2])
    t.mancha(r, 5, 5, 4, CZ[1]); t.mancha(r, 12, 11, 4, CZ[3])
    for x, y, n in ((3, 3, 4), (10, 9, 3), (1, 12, 2)):
        hline(t, x, x + n, y, CZ[4])
    for k in range(4):
        hline(t, 9 + k, 11 + k, 2 + k, CZ[0])
    for x, y in ((6, 9), (13, 14), (2, 7)):
        t.p(x, y, CZ[0]); t.p(x, y - 1, CZ[4])
    return t.img


def lobo_fundo_tinta():
    """Fundo da boca de lobo: tijolo molhado no escuro."""
    t = Tela(16, 16, CZ[2])
    for y in (0, 5, 10):
        hline(t, 0, 16, y, CZ[0]); hline(t, 0, 16, y + 1, CZ[3])
    for y, xs in ((1, (3, 11)), (6, (7, 15)), (11, (3, 11))):
        for x in xs:
            vline(t, x, y, y + 4, CZ[0])
    for x, y in ((5, 2), (12, 7), (8, 12)):
        vline(t, x, y, y + 3, CZ[4])
    return t.img


def rato_pelo_tinta():
    """Pelo de rato: tufos curtos em fileiras desencontradas."""
    t = Tela(16, 16, CZ[2])
    for y in range(0, 16, 4):
        for x in range(0, 16, 4):
            a = x + (2 if y % 8 else 0)
            t.p(a, y, CZ[4]); t.p(a + 1, y, CZ[3]); t.p(a, y + 1, CZ[3]); t.p(a + 1, y + 1, CZ[1]); t.p(a + 1, y + 2, CZ[0])
    return t.img


def rato_rabo_tinta():
    """Rabo e orelha: escaminhas."""
    t = Tela(8, 8, CZ[3])
    for y in range(0, 8, 4):
        for x in range(0, 8, 4):
            a = x + (2 if y % 8 else 0)
            t.p(a, y, CZ[0]); t.p(a + 1, y, CZ[1]); t.p(a, y + 1, CZ[1]); t.p(a + 1, y + 2, CZ[4])
    return t.img


def rato_cara_tinta():
    """Lado da cabeça do rato (estica na face): olho preto com brilho e pontinhos do bigode; igual dos dois lados."""
    img = rato_pelo_tinta()
    t = Tela(16, 16, CZ[2])
    t.img.paste(img)
    for x in range(5, 11):
        for y in range(3, 9):
            if (x in (5, 10)) + (y in (3, 8)) < 2:
                t.p(x, y, CZ[4] if x in (5, 10) or y in (3, 8) else "#0a0a0a")
    t.p(7, 5, "#ffffff"); t.p(8, 5, "#ffffff")
    for x, y in ((2, 11), (5, 12), (10, 12), (13, 11)):
        t.p(x, y, CZ[0]); t.p(x, y + 1, CZ[4])
    return t.img


NEUTRAS = {f.__name__: f for f in (
    metal_tinta, ferrugem_tinta, reboco_tinta, concreto_tinta, tijolo_tinta, tabua_tinta, telha_tinta, papelao_tinta,
    tecido_tinta, plastico_tinta, piso_tinta, grama_tinta, terra_tinta, xadrez_tinta,
    camuflado_tinta, saco_tinta, gabiao_tinta, taco_tinta,
    pele_zumbi_tinta, roupa_zumbi_tinta, cabelo_tinta, carne_tinta,
    pele_tinta, malha_tinta, jeans_tinta, couro_tinta, lataria_tinta, farol_lente, motor_moto,
    madeira_movel_tinta, metal_movel_tinta, colchao_tinta, lencol_tinta, papel_tinta,
    lobo_laje_tinta, lobo_ferro_tinta, lobo_lodo_tinta, lobo_fundo_tinta, rato_pelo_tinta, rato_rabo_tinta, rato_cara_tinta)}


def cinzas(img):
    """Poucos tons de cinza (a paleta do módulo tem 256 cores no máximo)."""
    img = img.convert("RGBA")
    out = Image.new("RGBA", img.size)
    out.putdata([(v, v, v, 255) for v in (min(255, round(p[0] / 6) * 6 + 3) for p in img.get_flattened_data())])
    return out


TODAS = {
    # prédios e rua
    "concreto_rachado": concreto_rachado, "reboco": reboco, "tijolo": tijolo, "telha_barro": telha_barro,
    "telha_amianto": telha_amianto, "asfalto": asfalto, "asfalto_faixa": asfalto_faixa, "calcada": calcada,
    "compensado": compensado, "chapa_zinco": chapa_zinco, "ferrugem_pura": ferrugem_pura, "vidro_sujo": vidro_sujo,
    "trinca": trinca, "reboco_quebrado": reboco_quebrado,
    # carros
    "lataria_vinho": lataria_vinho, "lataria_azul": lataria_azul, "lataria_branca": lataria_branca,
    "lataria_verde": lataria_verde, "lataria_preta": lataria_preta, "lataria_amarela": lataria_amarela,
    "pneu": pneu, "ferrugem_borda": ferrugem_borda,
    # armas
    "madeira_cabo": madeira_cabo, "madeira_coronha": madeira_coronha, "tala_quadriculada": tala_quadriculada,
    "aco_oxidado": aco_oxidado, "aco_escovado": aco_escovado, "polimero_gasto": polimero_gasto,
    "grip_pontilhado": grip_pontilhado, "cano_fuligem": cano_fuligem, "oliva_granada": oliva_granada,
    "fita_prata": fita_prata, "fita_isolante": fita_isolante, "fita_oliva": fita_oliva, "couro_cabo": couro_cabo,
    "borracha_soleira": borracha_soleira,
    # veículos
    "grade_carro": grade_carro, "calota": calota, "painel_moto": painel_moto, "banco_moto": banco_moto,
    **NEUTRAS,
}


def suavizar(img, k):
    """Diminui o contraste: cada pixel vai k em direção à cor média (mantém o desenho, fica mais macio)."""
    img = img.convert("RGBA")
    px = list(img.get_flattened_data())
    vis = [p for p in px if p[3] > 0]
    m = [sum(p[i] for p in vis) / len(vis) for i in range(3)]
    out = Image.new("RGBA", img.size)
    out.putdata([tuple(round(p[i] + (m[i] - p[i]) * k) for i in range(3)) + (p[3],) if p[3] > 0 else p for p in px])
    return out


def folha(imgs, arq, por_linha=7):
    esc, cel, marg = 4, 128, 14
    linhas = (len(imgs) + por_linha - 1) // por_linha
    W, H = marg + por_linha * (cel + marg), 50 + linhas * (cel + 30)
    s = Image.new("RGB", (W, H), (30, 26, 22))
    d = ImageDraw.Draw(s)
    d.text((marg, 14), "TEXTURAS CARTOON (contorno + volume + brilho) — repetidas lado a lado", fill=(240, 220, 180))
    for i, (n, img) in enumerate(imgs.items()):
        x0, y0 = marg + (i % por_linha) * (cel + marg), 40 + (i // por_linha) * (cel + 30)
        w, h = img.size
        k = max(1, cel // (2 * max(w, h)))
        big = img.convert("RGBA").resize((w * k, h * k), Image.NEAREST)
        for a in range(0, cel, w * k):
            for b in range(0, cel, h * k):
                s.paste(big, (x0 + a, y0 + b), big)
        d.text((x0, y0 + cel + 4), n, fill=(230, 220, 200))
    s.save(arq)


def modulo(imgs, arq):
    """src/shared/TexturasCartoon.luau: pixels (paleta própria + índices) e a cor média de cada uma."""
    paleta, indice, linhas = [], {}, []
    for nome, img in imgs.items():
        img = img.convert("RGBA")
        w, h = img.size
        cods, soma, n = [], [0, 0, 0], 0
        for y in range(h):
            for x in range(w):
                px = img.getpixel((x, y))
                if px[3] == 0:
                    px = (0, 0, 0, 0)
                else:
                    soma[0] += px[0]; soma[1] += px[1]; soma[2] += px[2]; n += 1
                if px not in indice:
                    indice[px] = len(paleta)
                    paleta.append(px)
                cods.append("%02x" % indice[px])
        cor = "#%02x%02x%02x" % tuple(round(v / max(n, 1)) for v in soma)
        linhas.append('\t%s = { largura = %d, altura = %d, cor = "%s", px = "%s" },' % (nome, w, h, cor, "".join(cods)))
    assert len(paleta) <= 256, len(paleta)
    out = [
        "--!strict",
        "-- GERADO por ferramentas/texturas_cartoon.py: não edite à mão. Texturas no estilo CARTOON (contorno colorido,",
        "-- volume em 3 tons, brilho na quina), com os mesmos nomes de Shared/Texturas.luau. Com Config.TEXTURA_ESTILO =",
        '-- "cartoon" o TexturasMundo usa estas; as que não estão aqui continuam as "Poeira Pintada".',
        "local TexturasCartoon = {}",
        'TexturasCartoon.PALETA = "' + "".join("%02x%02x%02x%02x" % c for c in paleta) + '"',
        "TexturasCartoon.TEXTURAS = {",
    ] + linhas + ["} :: { [string]: { largura: number, altura: number, cor: string, px: string } }", "return TexturasCartoon", ""]
    open(arq, "w", encoding="utf-8").write("\n".join(out))


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    imgs = {n: f() for n, f in TODAS.items()}
    for n in list(imgs):
        if n not in ("trinca", "reboco_quebrado", "ferrugem_borda"):
            imgs[n] = suavizar(imgs[n], 0.3)
        if n in NEUTRAS:
            imgs[n] = cinzas(imgs[n])
    for n, img in imgs.items():
        img.save(os.path.join(SAIDA, n + ".png"))
    folha(imgs, os.path.join(SAIDA, "folha.png"))
    modulo(imgs, os.path.join(AQUI, "..", "src", "shared", "TexturasCartoon.luau"))
    print("ok:", len(imgs), "texturas cartoon")
