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
    return t.img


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


TEXTURAS = {
    "concreto_rachado": concreto_rachado,
    "lataria_vinho": lataria_vinho,
    "vidro_sujo": vidro_sujo,
}
EXTRAS = {  # não repetem lado a lado: faixa de borda e adesivo
    "ferrugem_borda": ferrugem_borda,
    "trinca": trinca,
}


def previa(imgs, arq):
    esc, rep, marg = 6, 3, 24
    lado = 32 * esc * rep
    W = marg + len(imgs) * (lado + marg)
    H = marg + lado + 40 + 70
    sheet = Image.new("RGB", (W, H), (32, 28, 24))
    d = ImageDraw.Draw(sheet)
    for i, (nome, img) in enumerate(imgs.items()):
        big = img.resize((32 * esc, 32 * esc), Image.NEAREST)
        x0 = marg + i * (lado + marg)
        for a in range(rep):
            for b in range(rep):
                sheet.paste(big, (x0 + a * 32 * esc, marg + b * 32 * esc))
        d.text((x0, marg + lado + 10), nome.replace("_", " ").upper() + "  (32x32, repetida 3x3)", fill=(230, 220, 200))
    # paleta
    x, y = marg, marg + lado + 40
    for fam, cores in PALETA.items():
        for c in cores:
            d.rectangle([x, y, x + 26, y + 26], fill=hexc(c))
            x += 28
        x += 14
    sheet.save(arq)


def montagem(arq):
    """Como fica aplicado: uma porta de carro (lataria + ferrugem na borda + janela suja trincada) e um muro."""
    esc = 8
    porta = Image.new("RGB", (64, 48))
    lat = lataria_vinho()
    for a in range(2):
        for b in range(2):
            porta.paste(lat, (a * 32, b * 32))
    borda = ferrugem_borda()
    porta.paste(borda, (0, 32)); porta.paste(borda, (32, 32))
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


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    imgs = {nome: f() for nome, f in TEXTURAS.items()}
    for nome, img in imgs.items():
        img.save(os.path.join(SAIDA, nome + ".png"))
    for nome, f in EXTRAS.items():
        f().save(os.path.join(SAIDA, nome + ".png"))
    previa(imgs, os.path.join(SAIDA, "previa.png"))
    montagem(os.path.join(SAIDA, "montagem.png"))
    print("ok:", ", ".join(imgs))
