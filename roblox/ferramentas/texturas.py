#!/usr/bin/env python3
"""Gerador das texturas "Poeira Pintada" (pixel art com cara de pintado à mão) do Fim do Mundo.

Regras do estilo (ver README, seção Identidade visual):
  - 4 a 5 tons por material, na mesma rampa (sombra, base, base+1, realce) + 1 tom de desgaste de outra família;
  - sem contorno preto: o escuro só nas frestas, juntas e cantos de baixo; luz de cima/esquerda (realce de 1 px em cima);
  - sujeira e ferrugem em manchas de 2-4 px com borda irregular (nada de ruído de 1 px espalhado);
  - rachadura: linha de 1 px em zigue-zague com 1 px de realce do lado de cima;
  - tudo emenda lado a lado (as coordenadas dão a volta na borda).

Uso: python3 ferramentas/texturas.py   -> grava em texturas/ (tamanho original, para subir no Roblox) e
     texturas/previa.png (cada textura repetida 3x3, ampliada, com a paleta embaixo).
"""
import os
import random
from PIL import Image, ImageDraw

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "..", "texturas")


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


# ===== paleta "Poeira Pintada" (24 cores) =====
PALETA = {
    "concreto": ["#907060", "#b8a07a", "#c9b49a", "#d8d0c0"],
    "tijolo": ["#5e2a1e", "#8a3e2a", "#b4583a"],
    "asfalto": ["#2a2622", "#3c3936", "#5a5550", "#d09040"],
    "metal": ["#3a4250", "#607898", "#9090a8"],
    "ferrugem": ["#882808", "#6e4a32", "#c04020"],
    "madeira": ["#4a3828", "#6a5040", "#a07a50"],
    "vidro": ["#4a5654", "#7a8a88"],
    "acentos": ["#4f5a3a", "#5a7830", "#e0c040", "#0c0a08"],
}


class Tela:
    """Imagem pequena que dá a volta nas bordas (para emendar sem costura)."""

    def __init__(self, w, h, base):
        self.w, self.h = w, h
        self.img = Image.new("RGB", (w, h), hexc(base))
        self.px = self.img.load()

    def p(self, x, y, cor):
        self.px[x % self.w, y % self.h] = hexc(cor) if isinstance(cor, str) else cor

    def get(self, x, y):
        return self.px[x % self.w, y % self.h]

    def mancha(self, r, cx, cy, tam, cor, realce=None, sombra=None):
        """Mancha "a pincel": blocos de 2-3 px com borda irregular; realce de 1 px no topo, sombra embaixo."""
        pts = set()
        for _ in range(tam):
            bx, by = cx + r.randint(-tam // 2, tam // 2), cy + r.randint(-tam // 3, tam // 3)
            for dx in range(r.choice([2, 2, 3])):
                for dy in range(r.choice([1, 2, 2])):
                    pts.add(((bx + dx) % self.w, (by + dy) % self.h))
        for x, y in pts:
            self.p(x, y, cor)
        if realce or sombra:
            for x, y in pts:
                if realce and ((x, (y - 1) % self.h) not in pts):
                    self.p(x, y - 1, realce)
                if sombra and ((x, (y + 1) % self.h) not in pts):
                    self.p(x, y + 1, sombra)
        return pts

    def racha(self, r, x, y, passos, cor, realce):
        """Rachadura de 1 px em zigue-zague (anda para os lados e para baixo), realce em cima."""
        for _ in range(passos):
            self.p(x, y, cor)
            self.p(x, y - 1, realce)
            x += r.choice([1, 1, 1, 0])
            y += r.choice([-1, 0, 1, 1])


def concreto_rachado():
    r = random.Random(11)
    c = PALETA["concreto"]
    t = Tela(32, 32, c[1])
    # placas de tom pintadas, de perto do tom base (base+1 com realce discreto em cima)
    for _ in range(5):
        t.mancha(r, r.randint(0, 31), r.randint(0, 31), r.randint(6, 9), "#c0a888", realce=c[2])
    for _ in range(3):
        t.mancha(r, r.randint(0, 31), r.randint(0, 31), r.randint(4, 6), "#a8906c")
    # umidade embaixo
    for _ in range(4):
        t.mancha(r, r.randint(0, 31), r.randint(27, 31), r.randint(4, 7), "#a08868")
    # uma rachadura só (o ladrilho repete: menos é mais)
    t.racha(r, 5, 12, 12, "#7d6152", c[2])
    return t.img


def lataria_vinho():
    r = random.Random(23)
    base, desbotado, realce, escuro = "#8a2a24", "#9a3e34", "#a8564a", "#7a2420"
    t = Tela(32, 32, base)
    # sol queimou a tinta: manchas desbotadas largas e suaves, mais em cima
    for _ in range(6):
        t.mancha(r, r.randint(0, 31), r.randint(0, 18), r.randint(6, 9), desbotado)
    for _ in range(3):
        t.mancha(r, r.randint(0, 31), r.randint(0, 12), r.randint(3, 5), realce)
    for _ in range(3):
        t.mancha(r, r.randint(0, 31), r.randint(16, 31), r.randint(4, 6), escuro)
    # dois arranhões claros finos
    for x0, y0, n in ((3, 20, 9), (19, 9, 6)):
        x, y = x0, y0
        for _ in range(n):
            t.p(x, y, "#c07868")
            x += 1
            y -= r.choice([0, 0, 1])
    return t.img


def ferrugem_borda():
    """Faixa de 32x16 para a beira de baixo da lataria (pára-lama, soleira): a ferrugem sobe da borda."""
    r = random.Random(31)
    f = PALETA["ferrugem"]
    t = Tela(32, 16, "#8a2a24")
    for _ in range(9):
        t.mancha(r, r.randint(0, 31), r.randint(10, 15), r.randint(4, 7), f[0], realce=f[2], sombra=f[1])
    for _ in range(4):
        t.mancha(r, r.randint(0, 31), r.randint(6, 10), r.randint(2, 4), f[2])
    for y in range(13, 16):
        for x in range(32):
            if r.random() < 0.6:
                t.p(x, y, f[1])
    # fundo transparente: só a ferrugem fica (vai por cima da lataria de qualquer cor)
    img = t.img.convert("RGBA")
    px = img.load()
    for y in range(16):
        for x in range(32):
            if px[x, y][:3] == hexc("#8a2a24"):
                px[x, y] = (0, 0, 0, 0)
    return img


def vidro_sujo():
    r = random.Random(37)
    escuro, base, reflexo, poeira = "#4a5654", "#5e6c6a", "#7a8a88", "#7e7c6c"
    t = Tela(32, 32, escuro)
    # reflexo do céu: duas faixas diagonais pintadas (emendam porque dão a volta)
    for k in range(32):
        for d in range(4):
            t.p(k + d, 31 - k, base)
        t.p(k + 2, 31 - k, reflexo)
        t.p(k + 16, 31 - k, base)
    # poeira assentada na metade de baixo
    for _ in range(8):
        t.mancha(r, r.randint(0, 31), r.randint(20, 31), r.randint(4, 7), poeira)
    return t.img


def trinca():
    """Adesivo de 32x32 (não repete): a teia do vidro quebrado; fundo transparente."""
    import math
    r = random.Random(41)
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()
    def p(x, y, c):
        if 0 <= x < 32 and 0 <= y < 32:
            px[x, y] = hexc(c) + (255,)
    cx, cy = 15, 14
    for i in range(7):
        a = i * 2 * math.pi / 7 + r.uniform(-0.3, 0.3)
        comp = r.randint(10, 17)
        for s in range(comp):
            p(round(cx + math.cos(a) * s), round(cy + math.sin(a) * s), "#d8e0dc")
    for raio in (4, 8):
        for i in range(0, 360, 10):
            if r.random() < 0.65:
                a = math.radians(i)
                p(round(cx + math.cos(a) * raio), round(cy + math.sin(a) * raio), "#b8c4c0")
    p(cx, cy, "#f4f8f4")
    return img


# ======================= lote completo =======================
def superficie(semente, w, h, base, claro, escuro, realce=None, n_claro=6, n_escuro=3, tam=(5, 8)):
    """Fundo pintado genérico: base + manchas largas de um tom claro e um escuro (perto do base)."""
    r = random.Random(semente)
    t = Tela(w, h, base)
    for _ in range(n_claro):
        t.mancha(r, r.randint(0, w - 1), r.randint(0, h - 1), r.randint(*tam), claro, realce=realce)
    for _ in range(n_escuro):
        t.mancha(r, r.randint(0, w - 1), r.randint(0, h - 1), r.randint(tam[0] - 1, tam[1] - 2), escuro)
    return t, r


def lataria(semente, base, desbotado, realce, escuro, risco):
    """Lataria desbotada pelo sol (mais em cima), um pouco mais escura embaixo, dois arranhões claros."""
    r = random.Random(semente)
    t = Tela(32, 32, base)
    for _ in range(6):
        t.mancha(r, r.randint(0, 31), r.randint(0, 18), r.randint(6, 9), desbotado)
    for _ in range(3):
        t.mancha(r, r.randint(0, 31), r.randint(0, 12), r.randint(3, 5), realce)
    for _ in range(3):
        t.mancha(r, r.randint(0, 31), r.randint(16, 31), r.randint(4, 6), escuro)
    for x0, y0, n in ((3, 20, 9), (19, 9, 6)):
        x, y = x0, y0
        for _ in range(n):
            t.p(x, y, risco)
            x += 1
            y -= r.choice([0, 0, 1])
    return t.img


def lataria_vinho():
    return lataria(23, "#8a2a24", "#9a3e34", "#a8564a", "#7a2420", "#c07868")


def lataria_azul():
    return lataria(24, "#2f5a8a", "#3e6a94", "#5a7898", "#284e78", "#8aa4c0")


def lataria_branca():
    return lataria(25, "#c9c2b5", "#d4cec2", "#e0dbd0", "#b4ac9e", "#f0ece4")


def lataria_verde():
    return lataria(26, "#4f6a3a", "#5c7646", "#6e8456", "#445c32", "#9aae80")


def lataria_preta():
    return lataria(27, "#1e2024", "#2a2c30", "#3a3d42", "#16181b", "#6a6e74")


def lataria_amarela():
    return lataria(28, "#b8862a", "#c49638", "#d0a84c", "#a07424", "#e8cc80")


def ferrugem_pura():
    f = PALETA["ferrugem"]
    t, r = superficie(51, 32, 32, f[1], f[2], f[0], n_claro=7, n_escuro=5, tam=(4, 7))
    for _ in range(3):  # escorridos verticais de 1 px, afinando para baixo
        x, y = r.randint(0, 31), r.randint(0, 18)
        for k in range(r.randint(6, 10)):
            t.p(x, y + k, f[0] if k < 5 else "#7a3418")
    return t.img


def reboco():
    """Reboco bege descascando: um buraco grande e irregular mostra o tijolo por baixo (borda clara em cima)."""
    c = PALETA["concreto"]
    t, r = superficie(61, 32, 32, c[2], "#d2c0a6", "#bca684", realce=c[3], n_claro=5, n_escuro=3)
    cx, cy = 21, 19
    pts = set()
    for _ in range(14):  # buraco: blocos de 2-3 px em volta de um centro, borda bem irregular
        x, y = cx + r.randint(-5, 5), cy + r.randint(-3, 3)
        for dx in range(r.choice([2, 3])):
            for dy in range(2):
                pts.add(((x + dx) % 32, (y + dy) % 32))
    for (x, y) in pts:
        fiada = (y // 3) % 2
        junta = y % 3 == 2 or (x + fiada * 3) % 6 == 0
        t.p(x, y, PALETA["tijolo"][2] if junta else PALETA["tijolo"][1])
    for (x, y) in pts:
        if (x, (y - 1) % 32) not in pts:
            t.p(x, y - 1, c[3])  # borda do reboco iluminada
        if (x, (y + 1) % 32) not in pts:
            t.p(x, y + 1, c[0])  # sombra embaixo
    for _ in range(2):  # sujeira escorrida de cima
        x = r.randint(0, 31)
        for k in range(r.randint(4, 8)):
            t.p(x, k, "#bca684")
    return t.img


def tijolo():
    """Tijolo à vista da favela: fiadas tortas de 8x4 com argamassa irregular, uns mais escuros, um faltando."""
    r = random.Random(71)
    tj = PALETA["tijolo"]
    arg, arg2 = "#9a8a76", "#7e6e5c"
    t = Tela(32, 32, arg)
    for linha in range(8):
        y0 = linha * 4
        desl = 4 if linha % 2 else 0
        for col in range(4):
            x0 = col * 8 + desl
            cor = r.choice([tj[1], tj[1], tj[2], "#9a4a30"])
            if r.random() < 0.06:
                cor = "#3a1e16"  # tijolo faltando (buraco)
            for dx in range(7):
                for dy in range(3):
                    t.p(x0 + dx, y0 + dy, cor)
            if cor != "#3a1e16":
                for dx in range(1, 6):
                    t.p(x0 + dx, y0, tj[2] if cor != tj[2] else "#c0684a")  # realce em cima
                t.p(x0 + r.randint(1, 5), y0 + 2, tj[0])
            # argamassa escorrida
            if r.random() < 0.3:
                t.p(x0 + 3, y0 + 3, arg2)
    for _ in range(3):
        t.mancha(r, r.randint(0, 31), r.randint(0, 31), 3, "#8a3a28")
    return t.img


def telha_barro():
    """Telha de barro em ondas de 4 px, limo verde nas pontas (32x16)."""
    r = random.Random(81)
    t = Tela(32, 16, "#9a4a2e")
    for y in range(16):
        for x in range(32):
            onda = x % 8
            cor = "#b45c3a" if onda in (1, 2, 3) else ("#9a4a2e" if onda in (0, 4) else "#7a3a24")
            if y % 8 == 7:
                cor = "#5e2a1e"  # sombra da fileira de cima
            if onda == 2 and y % 8 in (1, 2):
                cor = "#c8704a"
            t.p(x, y, cor)
    for _ in range(4):
        t.mancha(r, r.randint(0, 31), r.choice([6, 14]), 2, "#5a6a3a")
    return t.img


def telha_amianto():
    """Telha ondulada de amianto/fibrocimento cinza, manchada de chuva (32x16)."""
    r = random.Random(82)
    t = Tela(32, 16, "#9a968c")
    for y in range(16):
        for x in range(32):
            onda = x % 6
            cor = "#b4b0a6" if onda in (1, 2) else ("#9a968c" if onda in (0, 3) else "#7a766e")
            t.p(x, y, cor)
    for _ in range(4):
        t.mancha(r, r.randint(0, 31), r.randint(0, 15), r.randint(3, 5), "#858176")  # mancha de chuva
    for _ in range(2):
        t.mancha(r, r.randint(0, 31), r.randint(12, 15), 2, "#6e7a58")  # um pouco de limo na beira
    return t.img


def asfalto():
    a = PALETA["asfalto"]
    r = random.Random(91)
    t = Tela(32, 32, a[1])
    for _ in range(40):  # grão esparso em blocos de 1-2 px
        x, y = r.randint(0, 31), r.randint(0, 31)
        t.p(x, y, a[2] if r.random() < 0.5 else "#46423e")
    for _ in range(3):
        t.mancha(r, r.randint(0, 31), r.randint(0, 31), r.randint(5, 8), "#34312e")
    t.mancha(r, 22, 8, 6, a[0])  # remendo escuro
    t.racha(r, 2, 24, 10, a[0], "#4a4642")
    return t.img


def asfalto_faixa():
    """Asfalto com a faixa amarela dupla gasta no meio (repete ao longo da rua)."""
    img = asfalto()
    t = Tela(32, 32, "#000000")
    t.img = img
    t.px = img.load()
    r = random.Random(92)
    for y in range(32):
        for x in (13, 14, 17, 18):
            if r.random() < 0.85:
                t.p(x, y, PALETA["asfalto"][3] if r.random() < 0.8 else "#a07838")
    return img


def calcada():
    """Calçada de ladrilho 16x16 (4 placas), mato verde-oliva na junta."""
    r = random.Random(101)
    t = Tela(16, 16, "#9a948a")
    for y in range(16):
        for x in range(16):
            if x % 8 == 7 or y % 8 == 7:
                t.p(x, y, "#7d776e")
            elif x % 8 == 0 or y % 8 == 0:
                t.p(x, y, "#aaa498")
    for _ in range(3):
        t.mancha(r, r.randint(0, 15), r.randint(0, 15), 3, "#8e887e")
    for _ in range(2):
        x, y = r.choice([7, 15]), r.randint(0, 15)
        t.p(x, y, "#5a7830"); t.p(x, y - 1, "#4f5a3a")
    return t.img


def compensado():
    """Compensado/tábuas: veio em 2 tons na horizontal, tábuas de 8 px, prego enferrujado."""
    m = PALETA["madeira"]
    r = random.Random(111)
    t = Tela(32, 32, m[1])
    for tab in range(4):
        y0 = tab * 8
        for y in range(8):
            for x in range(32):
                if y == 7:
                    t.p(x, y0 + y, m[0])
                elif y == 0:
                    t.p(x, y0 + y, "#8a6a48")
        for _ in range(3):  # veios
            x, y = r.randint(0, 31), y0 + r.randint(2, 5)
            for k in range(r.randint(6, 14)):
                t.p(x + k, y + (1 if k % 7 == 3 else 0), m[2] if k % 4 else "#7a5a40")
        t.p(r.randint(2, 29), y0 + 3, PALETA["ferrugem"][1])  # prego
    return t.img


def chapa_zinco():
    """Chapa de zinco ondulada, parafusos com ferrugem escorrida."""
    me = PALETA["metal"]
    r = random.Random(121)
    t = Tela(32, 32, "#7a8088")
    for y in range(32):
        for x in range(32):
            onda = x % 4
            t.p(x, y, "#9a9fa6" if onda == 1 else ("#7a8088" if onda in (0, 2) else "#5c6168"))
    for bx in (6, 22):
        t.p(bx, 4, me[0]); t.p(bx, 20, me[0])
        for k in range(r.randint(4, 8)):
            t.p(bx, 5 + k, PALETA["ferrugem"][2] if k < 2 else PALETA["ferrugem"][1])
    for _ in range(3):
        t.mancha(r, r.randint(0, 31), r.randint(24, 31), r.randint(3, 5), PALETA["ferrugem"][1])
    return t.img


def pneu():
    """Banda do pneu 16x16: ranhuras em zigue-zague gastas."""
    t = Tela(16, 16, "#232325")
    for y in range(16):
        for x in range(16):
            if (x + (y // 2) % 2 * 2) % 6 == 0:
                t.p(x, y, "#141416")
            elif y % 4 == 1:
                t.p(x, y, "#2e2e31")
    return t.img


def tecido_tatico():
    """Colete/cinto: nylon cordura verde-oliva com trama de 2 px e costura."""
    r = random.Random(131)
    t = Tela(32, 32, "#4f5a3a")
    for y in range(32):
        for x in range(32):
            if (x + y) % 4 == 0:
                t.p(x, y, "#5a6644")
            elif (x - y) % 4 == 0:
                t.p(x, y, "#46503a")
    for x in range(32):  # costura
        if x % 3 != 2:
            t.p(x, 15, "#2e3424")
    for _ in range(3):
        t.mancha(r, r.randint(0, 31), r.randint(0, 31), 4, "#5e5a44")  # poeira
    return t.img


def lona_mochila():
    """Lona grossa de mochila (marrom-oliva), dobras pintadas."""
    t, r = superficie(141, 32, 32, "#6a6040", "#7a7050", "#56503a", realce="#8a8060")
    for y in (10, 22):
        for x in range(32):
            t.p(x, y, "#4a4430")
            t.p(x, y - 1, "#80785a")
    return t.img


def capacete_fosco():
    """Pintura fosca de capacete: verde-oliva com respingos de lama e um risco."""
    t, r = superficie(151, 32, 32, "#4f5a3a", "#5a6644", "#434d31", n_claro=5, n_escuro=4, tam=(4, 7))
    for _ in range(4):
        t.mancha(r, r.randint(0, 31), r.randint(20, 31), 3, "#6a5a40")
    x, y = 6, 12
    for _ in range(10):
        t.p(x, y, "#7a8460")
        x += 1
        y += r.choice([0, 0, 1])
    return t.img


def fita_isolante():
    """Cabo enrolado com fita isolante preta gasta (para empunhaduras), 16x16."""
    t = Tela(16, 16, "#1c1c1e")
    for y in range(16):
        for x in range(16):
            if (x + y * 2) % 6 == 0:
                t.p(x, y, "#2e2e32")  # borda das voltas
            if (x + y * 2) % 6 == 1 and y % 5 == 2:
                t.p(x, y, "#4a4a50")  # brilho gasto
    return t.img


def madeira_cabo():
    """Madeira de cabo (machado, coronha) gasta na pegada: veio comprido, mancha escura de mão, 16x16."""
    m = PALETA["madeira"]
    r = random.Random(161)
    t = Tela(16, 16, m[2])
    for _ in range(4):
        x, y = r.randint(0, 15), r.randint(0, 15)
        for k in range(r.randint(5, 10)):
            t.p(x, y + k, m[1])
    t.mancha(r, 8, 8, 4, "#8a6440")
    return t.img


# ----- armas (pesquisa do agente: aço oxidado azulado, polímero gasto, madeira escura, fitas; 16 px) -----
def aco_oxidado():
    """Aço oxidado de ferrolho/receptor: manchas escuras e azuladas, gasto de coldre na quina de cima, 1 brilho."""
    r = random.Random(301)
    t = Tela(16, 16, "#2c2e33")
    for _ in range(4):
        t.mancha(r, r.randint(0, 15), r.randint(2, 15), r.randint(3, 5), "#1c1d20")
    for _ in range(3):
        t.mancha(r, r.randint(0, 15), r.randint(1, 12), r.randint(2, 4), "#3a4250")
    x0 = r.randint(0, 9)
    for x in range(x0, x0 + 7):
        t.p(x, 0, "#5a5550")
    t.p(3, 0, "#607898")
    return t.img


def aco_escovado():
    """Lâmina de faca/machado: riscos horizontais claros, 2 riscos de brilho, mancha embaixo."""
    r = random.Random(302)
    t = Tela(16, 16, "#8d9198")
    for y in range(0, 16, 2):
        x = r.randint(0, 15)
        for k in range(r.randint(3, 6)):
            t.p(x + k, y, "#aeb3ba")
    for y in (3, 9):
        x = r.randint(0, 15)
        t.p(x, y, "#e4e8ec"); t.p(x + 1, y, "#e4e8ec")
    t.mancha(r, r.randint(0, 15), 14, 3, "#4a4d52")
    return t.img


def polimero_gasto():
    """Polímero preto granulado, cantos de baixo gastos e riscos diagonais."""
    r = random.Random(303)
    t = Tela(16, 16, "#26272b")
    for y in range(16):
        for x in range(16):
            if (x + y * 3) % 7 == 0:
                t.p(x, y, "#1b1c1f")
    t.mancha(r, 1, 14, 3, "#3c3936"); t.mancha(r, 13, 14, 3, "#3c3936")
    for x0, y0 in ((4, 5), (10, 9)):
        t.p(x0, y0, "#5a5550"); t.p(x0 + 1, y0 + 1, "#5a5550")
    return t.img


def grip_pontilhado():
    """Pontilhado de empunhadura: pirâmides de 4x4 (luz em cima/esquerda, sombra embaixo/direita)."""
    t = Tela(16, 16, "#26272b")
    for by in range(0, 16, 4):
        for bx in range(0, 16, 4):
            t.p(bx + 1, by + 1, "#3a3d41")
            t.p(bx + 2, by + 2, "#1b1c1f")
    return t.img


def tala_quadriculada():
    """Tala de madeira quadriculada (8x8): losangos escuros, 1 px claro no topo de cada um."""
    t = Tela(8, 8, "#3a2418")
    for y in range(8):
        for x in range(8):
            if (x + y) % 4 == 0 or (x - y) % 4 == 0:
                t.p(x, y, "#24150d")
    for y in range(1, 8, 4):
        for x in range(0, 8, 4):
            t.p(x + 2, y, "#5a3a24")
    return t.img


def madeira_coronha():
    """Madeira escura de coronha: veios horizontais compridos ondulando, polimento da mão, uma lasca."""
    r = random.Random(306)
    t = Tela(16, 16, "#7a4a28")
    for _ in range(5):
        x, y = r.randint(0, 15), r.randint(0, 15)
        for k in range(r.randint(6, 12)):
            t.p(x + k, y, "#5a3519")
            if r.random() < 0.25:
                y += r.choice([-1, 1])
    t.mancha(r, 6, 6, 4, "#8a5a32")
    for dx in range(2):
        for dy in range(3):
            t.p(13 + dx, 12 + dy, "#4a3828")
    return t.img


def cano_fuligem():
    """Faixa da ponta do cano (16x8): fuligem preta na boca (direita) sumindo para trás em faixas."""
    r = random.Random(307)
    t = Tela(16, 8, "#2c2e33")
    for y in range(8):
        for x in range(16):
            if x >= 12:
                t.p(x, y, "#0c0a08")
            elif x >= 9 and (x + y) % 2 == 0:
                t.p(x, y, "#1c1d20")
    for _ in range(3):
        x, y = r.randint(7, 11), r.randint(0, 7)
        t.p(x, y, "#3c3936"); t.p(x + 1, y, "#3c3936")
    return t.img


def _fita(base, claro, borda, solta, semente):
    r = random.Random(semente)
    t = Tela(16, 16, base)
    for y in range(16):
        for x in range(16):
            if (x + y) % 5 == 0:
                t.p(x, y, borda)
            elif (x + y) % 5 == 1 and y % 4 == 1:
                t.p(x, y, claro)
                t.p(x + 1, y, claro)
    x, y = r.randint(0, 14), r.randint(0, 14)
    for dx in range(2):
        for dy in range(2):
            t.p(x + dx, y + dy, solta)
    return t.img


def fita_prata():
    """Fita adesiva prateada enrolada em diagonal (escopeta, fuzil, machado)."""
    return _fita("#8d8d88", "#b8b4a8", "#6a6862", "#3c3936", 308)


def fita_oliva():
    """Fita verde-oliva enrolada (IA2)."""
    return _fita("#4d5a2c", "#64733a", "#2b3318", "#64733a", 309)


def oliva_granada():
    """Tinta verde-oliva de granada: manchas, lascas mostrando o metal claro e um escorrido de ferrugem."""
    r = random.Random(310)
    t = Tela(16, 16, "#4d5a2c")
    for _ in range(3):
        t.mancha(r, r.randint(0, 15), r.randint(0, 15), r.randint(3, 5), "#64733a")
    for _ in range(2):
        x, y = r.randint(0, 14), r.randint(0, 14)
        t.p(x, y, "#8a9358"); t.p(x + 1, y, "#8a9358"); t.p(x, y + 1, "#2b3318")
    x = r.randint(2, 13)
    t.p(x, 9, "#c04020"); t.p(x, 10, "#c04020"); t.p(x, 11, "#6e4a32")
    return t.img


def borracha_soleira():
    """Borracha de soleira de coronha (8x8): sulcos horizontais e pó na borda de baixo."""
    t = Tela(8, 8, "#2e2a26")
    for y in range(0, 8, 2):
        for x in range(8):
            t.p(x, y, "#1c1a18")
    for x in range(1, 7, 3):
        t.p(x, 7, "#3c3936"); t.p(x + 1, 7, "#3c3936")
    return t.img


def couro_cabo():
    """Cabo de couro em arruelas: linha escura a cada 3 px com brilho logo acima, mancha de suor."""
    r = random.Random(312)
    t = Tela(16, 16, "#6b4a2e")
    for y in range(1, 16, 3):
        for x in range(16):
            t.p(x, y, "#553820")
            if r.random() < 0.6:
                t.p(x, y - 1, "#8a6440")
    t.mancha(r, r.randint(3, 12), r.randint(3, 12), 3, "#4a3828")
    return t.img


def ferrugem_arma():
    """Adesivo 8x8: mancha de ferrugem com escorrido (troca as caixas CorrodedMetal das armas)."""
    img, px = adesivo(8, 8)
    for (x, y) in ((2, 1), (3, 1), (4, 1), (1, 2), (2, 2), (3, 2), (4, 2), (5, 2), (2, 3), (3, 3), (4, 3)):
        px[x, y] = hexc("#c04020") + (255,)
    px[3, 2] = hexc("#882808") + (255,)
    px[2, 3] = hexc("#7a3e1f") + (255,)
    for y in (4, 5, 6):
        px[3, y] = hexc("#6e4a32" if y < 6 else "#7a3e1f") + (255,)
    return img


# ----- adesivos (não repetem; fundo transparente) -----
def adesivo(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, img.load()


LETRAS = {  # 3x5, só as usadas nas pichações inventadas
    "Z": ["111", "001", "010", "100", "111"], "U": ["101", "101", "101", "101", "111"], "M": ["101", "111", "111", "101", "101"],
    "B": ["110", "101", "110", "101", "110"], "I": ["111", "010", "010", "010", "111"], "S": ["111", "100", "111", "001", "111"],
    "O": ["111", "101", "101", "101", "111"], "C": ["111", "100", "100", "100", "111"], "R": ["110", "101", "110", "101", "101"],
    "E": ["111", "100", "110", "100", "111"], "V": ["101", "101", "101", "101", "010"], "A": ["010", "101", "111", "101", "101"],
    "F": ["111", "100", "110", "100", "100"], "G": ["111", "100", "101", "101", "111"], "!": ["010", "010", "010", "000", "010"],
}


def pichacao(texto, cor, sombra, semente):
    """Tag inventada em letra de spray 3x5 (pixel dobrado, levemente torta), com escorrido e sombra."""
    r = random.Random(semente)
    w = len(texto) * 8 + 4
    img, px = adesivo(w, 16)
    for i, ch in enumerate(texto):
        g = LETRAS.get(ch)
        if not g:
            continue
        x0, y0 = 2 + i * 8, 2 + r.choice([0, 0, 1])
        for ly, linha in enumerate(g):
            for lx, b in enumerate(linha):
                if b == "1":
                    for dx in range(2):
                        for dy in range(2):
                            X, Y = x0 + lx * 2 + dx, y0 + ly * 2 + dy
                            if X + 1 < w and Y + 1 < 16 and px[X + 1, Y + 1][3] == 0:
                                px[X + 1, Y + 1] = hexc(sombra) + (255,)
                            px[X, Y] = hexc(cor) + (255,)
        if r.random() < 0.5:  # escorrido da tinta
            X = x0 + r.randint(0, 5)
            for k in range(r.randint(2, 4)):
                if y0 + 10 + k < 16:
                    px[X, y0 + 10 + k] = hexc(cor) + (255,)
    return img


def pichacao_zumbis():
    return pichacao("ZUMBIS!", "#e0c040", "#0c0a08", 171)


def pichacao_socorro():
    return pichacao("SOCORRO", "#f0ece4", "#882808", 172)


def pichacao_fuga():
    return pichacao("FUGA", "#5a7830", "#0c0a08", 173)


def parafuso():
    """Parafuso com ferrugem escorrida (8x16) para pôr em chapas e lataria."""
    img, px = adesivo(8, 16)
    me, f = PALETA["metal"], PALETA["ferrugem"]
    for (x, y, c) in ((3, 2, me[2]), (4, 2, me[1]), (3, 3, me[1]), (4, 3, me[0])):
        px[x, y] = hexc(c) + (255,)
    for k in range(8):
        px[3 + (1 if k > 4 else 0), 4 + k] = hexc(f[2] if k < 3 else f[0]) + (200 - k * 15,)
    return img


# ----- animada: lona balançando (folha de 4 quadros 32x32 lado a lado = 128x32) -----
def lona_animada():
    sheet = Image.new("RGB", (128, 32))
    for q in range(4):
        r = random.Random(181)
        t = Tela(32, 32, "#3d6e8f")
        fase = q * 2
        for y in range(32):
            for x in range(32):
                dobra = (x + fase + (y // 8)) % 8
                if dobra in (0, 1):
                    t.p(x, y, "#4e82a2")  # crista da dobra iluminada
                elif dobra in (5, 6):
                    t.p(x, y, "#2e5674")  # vão da dobra
        for _ in range(3):
            t.mancha(r, r.randint(0, 31), r.randint(18, 31), 4, "#6a6450")  # barro
        sheet.paste(t.img, (q * 32, 0))
    return sheet


TEXTURAS = {  # ladrilhos que repetem (nome: função, uso, px por stud)
    "concreto_rachado": concreto_rachado, "reboco": reboco, "tijolo": tijolo, "telha_barro": telha_barro,
    "telha_amianto": telha_amianto, "asfalto": asfalto, "asfalto_faixa": asfalto_faixa, "calcada": calcada,
    "compensado": compensado, "chapa_zinco": chapa_zinco, "ferrugem_pura": ferrugem_pura,
    "lataria_vinho": lataria_vinho, "lataria_azul": lataria_azul, "lataria_branca": lataria_branca,
    "lataria_verde": lataria_verde, "lataria_preta": lataria_preta, "lataria_amarela": lataria_amarela,
    "vidro_sujo": vidro_sujo, "pneu": pneu,
    "tecido_tatico": tecido_tatico, "lona_mochila": lona_mochila, "capacete_fosco": capacete_fosco,
    "fita_isolante": fita_isolante, "madeira_cabo": madeira_cabo,
    # armas (studs = ladrilho numa arma de escala 0,12; o jogo ajusta pela escala de cada arma)
    "aco_oxidado": aco_oxidado, "aco_escovado": aco_escovado, "polimero_gasto": polimero_gasto,
    "grip_pontilhado": grip_pontilhado, "tala_quadriculada": tala_quadriculada, "madeira_coronha": madeira_coronha,
    "cano_fuligem": cano_fuligem, "fita_prata": fita_prata, "fita_oliva": fita_oliva, "oliva_granada": oliva_granada,
    "borracha_soleira": borracha_soleira, "couro_cabo": couro_cabo,
}
EXTRAS = {  # não repetem lado a lado: faixa de borda e adesivos
    "ferrugem_borda": ferrugem_borda, "trinca": trinca, "parafuso": parafuso,
    "pichacao_zumbis": pichacao_zumbis, "pichacao_socorro": pichacao_socorro, "pichacao_fuga": pichacao_fuga, "ferrugem_arma": ferrugem_arma,
}
ANIMADAS = {"lona_animada": (lona_animada, 4)}  # folha com N quadros lado a lado

# onde cada uma vai e quantos studs um ladrilho cobre (4 px/stud em prédio e rua, 8 px/stud em carro e equipamento)
USO = {
    "concreto_rachado": ("prédios: paredes de concreto, lajes, viadutos, pilares", 8),
    "reboco": ("casas e predinhos: paredes rebocadas (tijolo aparecendo onde descascou)", 8),
    "tijolo": ("favela e muros: tijolo à vista", 8),
    "telha_barro": ("telhados de telha das casas", 8),
    "telha_amianto": ("telhados de fibrocimento (favela, galpões)", 8),
    "asfalto": ("ruas, estrada, tabuleiro do elevado (em peças de até 64 studs)", 8),
    "asfalto_faixa": ("meio das ruas (a faixa amarela dupla)", 8),
    "calcada": ("calçadas e meio-fio", 4),
    "compensado": ("tapumes, portas, barracos, caixotes", 4),
    "chapa_zinco": ("portas de enrolar, barracos, contêiner", 4),
    "ferrugem_pura": ("carcaças queimadas, tambores, ferragens", 4),
    "lataria_vinho": ("carros vinho (CarroModelo)", 4),
    "lataria_azul": ("carros azuis", 4),
    "lataria_branca": ("carros brancos, táxi, kombi (metade de cima)", 4),
    "lataria_verde": ("carros verdes, viatura do exército", 4),
    "lataria_preta": ("polícia (metade de baixo), carros pretos", 4),
    "lataria_amarela": ("kombi amarela, ônibus", 4),
    "vidro_sujo": ("vidros de carro e janelas", 4),
    "pneu": ("pneus da moto, carros e viatura", 2),
    "tecido_tatico": ("colete balístico, cinto com suspensório", 4),
    "lona_mochila": ("mochila", 4),
    "capacete_fosco": ("capacete", 4),
    "fita_isolante": ("empunhaduras das armas", 2),
    "madeira_cabo": ("cabos de machado, coronhas de madeira", 2),
    "ferrugem_borda": ("borda de baixo da lataria (soleira, para-lama) — faixa", 4),
    "trinca": ("adesivo: vidro quebrado pelos zumbis", 0),
    "parafuso": ("adesivo: parafuso enferrujado em chapas", 0),
    "pichacao_zumbis": ("adesivo: pichação em muros", 0),
    "pichacao_socorro": ("adesivo: pichação em muros e telhados", 0),
    "pichacao_fuga": ("adesivo: pichação em muros", 0),
    "aco_oxidado": ("armas: ferrolho, receptor, armação de metal (aço oxidado azulado)", 1),
    "aco_escovado": ("armas: lâmina da faca e cabeça do machado", 1),
    "polimero_gasto": ("armas: armação de polímero (pistola, IA2)", 1),
    "grip_pontilhado": ("armas: cabo de polímero da pistola", 1),
    "tala_quadriculada": ("armas: talas de madeira da pistola .40", 0.5),
    "madeira_coronha": ("armas: coronha e guarda-mão de madeira (fuzil, escopeta, revólver)", 1),
    "cano_fuligem": ("armas: ponta do cano com fuligem", 1),
    "fita_prata": ("armas: fita adesiva prateada (escopeta, fuzil, machado)", 1),
    "fita_oliva": ("armas: fita verde-oliva (IA2)", 1),
    "oliva_granada": ("armas: corpo da granada, metralhadora da viatura", 1),
    "borracha_soleira": ("armas: soleira de borracha da coronha", 0.5),
    "couro_cabo": ("armas: cabo de couro da faca", 1),
    "ferrugem_arma": ("adesivo: ferrugem nas armas (troca as caixas CorrodedMetal)", 0),
    "lona_animada": ("animada: barracas e toldos balançando (4 quadros, 1 por 0,25 s)", 4),
}


def previa_grade(imgs, arq, por_linha=6):
    esc, rep, marg = 4, 2, 16
    cel = 32 * esc * rep
    linhas = (len(imgs) + por_linha - 1) // por_linha
    W = marg + por_linha * (cel + marg)
    H = marg + linhas * (cel + 34) + 70
    sheet = Image.new("RGB", (W, H), (32, 28, 24))
    d = ImageDraw.Draw(sheet)
    for i, (nome, img) in enumerate(imgs.items()):
        x0 = marg + (i % por_linha) * (cel + marg)
        y0 = marg + (i // por_linha) * (cel + 34)
        w, h = img.size
        big = img.convert("RGBA").resize((w * esc, h * esc), Image.NEAREST)
        if nome in TEXTURAS:
            for a in range(0, cel, w * esc):
                for b in range(0, cel, h * esc):
                    sheet.paste(big, (x0 + a, y0 + b), big)
        else:  # adesivo/animada: uma vez, sobre um fundo de reboco
            fundo = reboco().resize((32 * esc, 32 * esc), Image.NEAREST)
            for a in range(rep):
                for b in range(rep):
                    sheet.paste(fundo, (x0 + a * 32 * esc, y0 + b * 32 * esc))
            esc2 = min(cel // w, cel // h)
            big2 = img.convert("RGBA").resize((w * esc2, h * esc2), Image.NEAREST)
            sheet.paste(big2, (x0 + (cel - w * esc2) // 2, y0 + (cel - h * esc2) // 2), big2)
        d.text((x0, y0 + cel + 6), nome.upper(), fill=(230, 220, 200))
        d.text((x0, y0 + cel + 18), f"{w}x{h}", fill=(170, 160, 140))
    x, y = marg, H - 50
    for fam, cores in PALETA.items():
        for c in cores:
            d.rectangle([x, y, x + 26, y + 26], fill=hexc(c))
            x += 28
        x += 14
    sheet.save(arq)


def manifesto(arq):
    """src/shared/Texturas.luau: a lista para o jogo (o id fica vazio até subir a imagem no Roblox)."""
    linhas = [
        "--!strict",
        "-- Texturas \"Poeira Pintada\" (geradas por ferramentas/texturas.py; ver IDENTIDADE_VISUAL.md).",
        "-- id: o rbxassetid de cada imagem depois de subida no Roblox (Asset Manager > Import). Vazio = ainda não subiu",
        "-- (o jogo ignora). studs: quantos studs um ladrilho cobre (StudsPerTileU/V da Texture); 0 = adesivo (Decal).",
        "-- quadros: para as animadas, quantos quadros lado a lado na folha.",
        "-- ESTE ARQUIVO É GERADO: para mudar o uso/tamanho, mude USO em texturas.py; os ids preenchidos aqui são mantidos.",
        "-- cor: a cor média da textura (o jogo deixa a textura mais transparente quanto mais a peça for de outra cor).",
        "export type Textura = { arquivo: string, largura: number, altura: number, studs: number, quadros: number, cor: string, uso: string, id: string }",
        "local Texturas: { [string]: Textura } = {",
    ]
    antigos = {}
    if os.path.exists(arq):
        import re
        for m in re.finditer(r'(\w+) = \{[^}]*id = "([^"]*)"', open(arq, encoding="utf-8").read()):
            antigos[m.group(1)] = m.group(2)
    tudo = {}
    tudo.update({k: (f, 1) for k, f in TEXTURAS.items()})
    tudo.update({k: (f, 1) for k, f in EXTRAS.items()})
    tudo.update({k: v for k, v in ANIMADAS.items()})
    for nome, (f, quadros) in tudo.items():
        img = f().convert("RGBA")
        w, h = img.size
        soma, n = [0, 0, 0], 0
        for (rr, gg, bb, aa) in img.getdata():
            if aa > 128:
                soma[0] += rr; soma[1] += gg; soma[2] += bb; n += 1
        cor = "#%02x%02x%02x" % tuple(round(s / max(n, 1)) for s in soma)
        uso, studs = USO[nome]
        idv = antigos.get(nome, "")
        linhas.append(f'\t{nome} = {{ arquivo = "{nome}.png", largura = {w}, altura = {h}, studs = {studs}, quadros = {quadros}, cor = "{cor}", uso = "{uso}", id = "{idv}" }},')
    linhas += ["}", "", "return Texturas", ""]
    open(arq, "w", encoding="utf-8").write("\n".join(linhas))


def montagem(arq):
    """Como fica aplicado: uma porta de carro (lataria + ferrugem na borda + janela suja trincada) e um muro."""
    esc = 8
    porta = Image.new("RGB", (64, 48))
    lat = lataria_vinho()
    for a in range(2):
        for b in range(2):
            porta.paste(lat, (a * 32, b * 32))
    borda = ferrugem_borda()
    porta.paste(borda, (0, 32), borda); porta.paste(borda, (32, 32), borda)
    jan = vidro_sujo().crop((0, 0, 40, 16)) if False else vidro_sujo().resize((32, 32)).crop((0, 0, 32, 16))
    janela = Image.new("RGB", (44, 18), hexc("#2a2a2c"))
    v = vidro_sujo()
    janela.paste(v.crop((0, 0, 32, 16)), (1, 1)); janela.paste(v.crop((0, 0, 10, 16)), (33, 1))
    porta.paste(janela, (10, 2))
    tr = trinca().crop((4, 0, 36, 16)) if False else trinca().resize((32, 32)).crop((0, 6, 32, 22))
    porta.paste(tr, (14, 3), tr)
    muro = Image.new("RGB", (64, 48))
    cc = concreto_rachado()
    for a in range(2):
        for b in range(2):
            muro.paste(cc, (a * 32, b * 32))
    out = Image.new("RGB", (64 * esc * 2 + 72, 48 * esc + 48), (32, 28, 24))
    out.paste(porta.resize((64 * esc, 48 * esc), Image.NEAREST), (24, 24))
    out.paste(muro.resize((64 * esc, 48 * esc), Image.NEAREST), (64 * esc + 48, 24))
    out.save(arq)


def pixels(arq):
    """Escreve src/shared/TexturasPixels.luau: os pixels de cada PNG (paleta + índices em hex), para o jogo montar
    as texturas na hora com EditableImage, sem precisar subir as imagens no Roblox."""
    import glob
    paleta, indice, textos = [], {}, {}
    for f in sorted(glob.glob(os.path.join(SAIDA, "*.png"))):
        nome = os.path.splitext(os.path.basename(f))[0]
        if nome in ("previa", "montagem"):
            continue
        img = Image.open(f).convert("RGBA")
        cods = []
        for px in img.get_flattened_data() if hasattr(img, "get_flattened_data") else img.getdata():
            if px[3] == 0:
                px = (0, 0, 0, 0)
            if px not in indice:
                indice[px] = len(paleta)
                paleta.append(px)
            cods.append("%02x" % indice[px])
        assert len(paleta) <= 256
        textos[nome] = (img.size, "".join(cods))
    linhas = [
        "--!strict",
        "-- GERADO por ferramentas/texturas.py (pixels()): não edite à mão. Os pixels de cada textura de",
        "-- Shared/Texturas.luau, para o TexturasMundo montar as imagens na hora (EditableImage) sem subir nada.",
        "-- PALETA: 8 hex por cor (RRGGBBAA). Cada textura: 2 hex por pixel (índice na paleta), linha por linha de cima.",
        "local TexturasPixels = {}",
        'TexturasPixels.PALETA = "' + "".join("%02x%02x%02x%02x" % c for c in paleta) + '"',
        "TexturasPixels.TEXTURAS = {",
    ]
    for nome, ((w, h), s) in textos.items():
        linhas.append('\t%s = { largura = %d, altura = %d, px = "%s" },' % (nome, w, h, s))
    linhas += ["} :: { [string]: { largura: number, altura: number, px: string } }", "return TexturasPixels", ""]
    open(arq, "w", encoding="utf-8").write("\n".join(linhas))


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    todas = {}
    for nome, f in list(TEXTURAS.items()) + list(EXTRAS.items()):
        todas[nome] = f()
    for nome, (f, _q) in ANIMADAS.items():
        todas[nome] = f()
    for nome, img in todas.items():
        img.save(os.path.join(SAIDA, nome + ".png"))
    previa_grade(todas, os.path.join(SAIDA, "previa.png"))
    montagem(os.path.join(SAIDA, "montagem.png"))
    manifesto(os.path.join(AQUI, "..", "src", "shared", "Texturas.luau"))
    pixels(os.path.join(AQUI, "..", "src", "shared", "TexturasPixels.luau"))
    print("ok:", len(todas), "imagens")
