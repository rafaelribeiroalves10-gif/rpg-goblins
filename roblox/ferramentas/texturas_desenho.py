#!/usr/bin/env python3
"""As MESMAS 30 propostas de textura (texturas_propostas.py), agora em FORMATO DE DESENHO (não pixel art).

Cara de ilustração feita à mão / página de quadrinho: aguada de cor por baixo (com a borda do pigmento mais
escura), traço de caneta com espessura variando e leve tremor, hachura e contra-hachura nas sombras,
pontilhado, sujeira desenhada e contorno na cor mais escura da paleta (nunca preto puro).
Continua sendo ladrilho: tudo é desenhado com as coordenadas dando a volta (wrap) — cada forma é desenhada
nas 9 posições vizinhas e todo ruído/hachura é periódico — então emenda lado a lado sem costura.

  - trabalho em 512x512 e redução LANCZOS para 128x128 (feita sobre o ladrilho 3x3, para não criar costura);
  - mesmas 3 variações de cor de cada proposta (lidas de texturas_propostas.GRUPOS, sem alterar nada lá);
  - sementes fixas por textura: rodar de novo dá as mesmas imagens, e as 3 cores usam o mesmo desenho.

Uso: python3 ferramentas/texturas_desenho.py [nome ...]   (com nomes: só gera esses, sem folhas/CORES.md)
  -> texturas/desenho/<grupo>_<nome>_<variacao>.png (128x128)
  -> texturas/desenho/predios.png, armas.png, personagens.png (folhas: 2x2 de cada, cores principais)
  -> texturas/desenho/comparacao.png (pixel x desenho, 6 texturas)
  -> texturas/desenho/CORES.md

O motor de desenho (classe Des) também é usado por ferramentas/texturas_quadrinho.py.
"""
import math
import os
import re
import sys
import zlib
import random

sys.dont_write_bytecode = True  # não mexer no __pycache__ versionado
import numpy as np  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import texturas_propostas as TP  # noqa: E402  (só lê GRUPOS/TITULOS/fonte; não altera nada)

SAIDA = os.path.join(AQUI, "..", "texturas", "desenho")
PROPOSTAS = os.path.join(AQUI, "..", "texturas", "propostas")

U = 128            # unidades do desenho = pixels finais
S = 512            # resolução de trabalho
K = S / U          # px de trabalho por unidade
_t = np.arange(S) / S
XX, YY = np.meshgrid(_t, _t)          # 0..1, dá a volta
_FX = np.fft.fftfreq(S)[None, :]
_FY = np.fft.fftfreq(S)[:, None]
_F2 = _FX ** 2 + _FY ** 2
PI2 = 2 * math.pi


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255.0


def lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def borrar(a, sig):
    """Desfoque gaussiano periódico (FFT): não cria costura na borda do ladrilho. sig em px de trabalho."""
    return np.real(np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * (math.pi * sig) ** 2 * _F2)))


def liso(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def rolar(m, dx=0.0, dy=0.0):
    """Desloca uma máscara (em unidades) dando a volta."""
    return np.roll(np.roll(m, int(round(dy * K)), axis=0), int(round(dx * K)), axis=1)


def ret(x, y, w, h):
    return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]


def girar(pts, ang, cx, cy):
    c, s = math.cos(ang), math.sin(ang)
    return [(cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c) for x, y in pts]


class Des:
    """Uma folha de desenho 512x512 que dá a volta, com caneta, pincel, hachura e pontilhado."""

    def __init__(self, cores, semente, fundo=None, tinta=None):
        self.r = random.Random(semente)
        self.g = np.random.default_rng(semente)
        self.c = [rgb(h) for h in cores]
        esc = min(self.c, key=lum)
        self.tinta = rgb(tinta) if tinta else esc * 0.55 + 0.012   # cor mais escura da paleta, escurecida
        self.img = np.zeros((S, S, 3)) + (self.c[0] if fundo is None else fundo)
        gr = borrar(self.g.random((S, S)), 1.1)
        self.grao = (gr - gr.min()) / (gr.max() - gr.min())   # grão do papel / granulação da aguada
        self.alfa = None

    # ------------------------------------------------------------------ ruído periódico
    def ruido(self, f, n=18, dir_=None, esp=0.3):
        acc = np.zeros((S, S))
        for _ in range(n):
            a = self.r.uniform(0, PI2) if dir_ is None else dir_ + self.r.gauss(0, esp)
            m = f * self.r.uniform(0.7, 1.3)
            kx, ky = round(m * math.cos(a)), round(m * math.sin(a))
            if kx == 0 and ky == 0:
                kx = 1
            acc += np.cos(PI2 * (kx * XX + ky * YY) + self.r.uniform(0, PI2))
        return (acc - acc.min()) / (acc.max() - acc.min() + 1e-9)

    def fbm(self, f=2, oit=3, dir_=None):
        acc, peso = 0, 0
        for i in range(oit):
            acc = acc + self.ruido(f * 2 ** i, dir_=dir_) * 0.5 ** i
            peso += 0.5 ** i
        return acc / peso

    # ------------------------------------------------------------------ máscaras (9 cópias = dá a volta)
    def _mascara(self, polys):
        im = Image.new("L", (S, S), 0)
        dr = ImageDraw.Draw(im)
        for p in polys:
            px = [(x * K, y * K) for x, y in p]
            xs = [q[0] for q in px]
            ys = [q[1] for q in px]
            for ox in (-S, 0, S):
                if max(xs) + ox < -2 or min(xs) + ox > S + 2:
                    continue
                for oy in (-S, 0, S):
                    if max(ys) + oy < -2 or min(ys) + oy > S + 2:
                        continue
                    dr.polygon([(x + ox, y + oy) for x, y in px], fill=255)
        return np.asarray(im, float) / 255.0

    def tremer(self, pts, fechado, amp=0.5, passo=1.2):
        P = np.array(pts, float)
        if fechado:
            P = np.vstack([P, P[:1]])
        seg = np.hypot(*np.diff(P, axis=0).T)
        cum = np.concatenate([[0], np.cumsum(seg)])
        L = max(cum[-1], 1e-6)
        n = max(3, int(L / passo))
        t = np.linspace(0, L, n, endpoint=not fechado)
        Q = np.stack([np.interp(t, cum, P[:, 0]), np.interp(t, cum, P[:, 1])], 1)
        s = t / L
        T = (np.roll(Q, -1, 0) - np.roll(Q, 1, 0)) if fechado else np.gradient(Q, axis=0)
        T /= np.hypot(T[:, 0], T[:, 1])[:, None] + 1e-9
        N = np.stack([-T[:, 1], T[:, 0]], 1)
        f1, f2 = max(1, round(L / 40)), max(2, round(L / 13))
        if not fechado:
            f1, f2 = f1 * self.r.uniform(0.7, 1.3), f2 * self.r.uniform(0.7, 1.3)
        off = amp * (0.65 * np.sin(PI2 * f1 * s + self.r.uniform(0, PI2))
                     + 0.35 * np.sin(PI2 * f2 * s + self.r.uniform(0, PI2)))
        return Q + N * off[:, None], N, s, L

    def traco(self, pts, w, cor=None, alfa=1.0, fechado=False, amp=0.5, afina="ambos", pressao=0.35, lote=None):
        """Traço de caneta/pincel: espessura variando (pressão), pontas afinando e leve tremor."""
        Q, N, s, L = self.tremer(pts, fechado, amp)
        f = self.r.randint(1, 3)
        wv = w * (1 - pressao / 2 + pressao * (0.5 + 0.5 * np.sin(PI2 * f * s + self.r.uniform(0, PI2))))
        if not fechado and afina:
            if afina == "ambos":
                tap = np.minimum(s * L, (1 - s) * L) / (1.5 + w)
            elif afina == "ponta":
                tap = ((1 - s) * L) / (2.5 + 2 * w)
            else:  # "base": fino no começo, grosso no fim (escorrido com gota)
                tap = (s * L) / (2.5 + 2 * w)
            wv = wv * np.clip(tap, 0.12, 1) ** 0.6
        A = Q + N * (wv / 2)[:, None]
        B = Q - N * (wv / 2)[:, None]
        n = len(Q)
        quads = []
        for i in range(n if fechado else n - 1):
            j = (i + 1) % n
            quads.append([tuple(A[i]), tuple(A[j]), tuple(B[j]), tuple(B[i])])
        if lote is not None:
            lote.extend(quads)
            return None
        m = self._mascara(quads)
        self.pinta(m * alfa, self.tinta if cor is None else cor)
        return m

    def pinta_lote(self, lote, cor=None, alfa=1.0):
        if lote:
            m = self._mascara(lote)
            self.pinta(m * alfa, self.tinta if cor is None else cor)
            return m
        return np.zeros((S, S))

    def forma(self, pts, amp=0.5):
        return self.formas([pts], amp)

    def formas(self, lista, amp=0.5):
        return self._mascara([[tuple(q) for q in self.tremer(p, True, amp)[0]] for p in lista])

    # ------------------------------------------------------------------ tinta e pincel
    def pinta(self, A, cor):
        A = np.clip(A, 0, 1)[..., None]
        self.img = self.img + (cor - self.img) * A

    def aguada(self, m, cor, alfa=0.9, borda=0.3, grao=0.25, var=0.08, macio=0.6):
        """Aguada: cor transparente com variação, granulação e o pigmento acumulado (mais escuro) na borda."""
        if macio:
            m = np.clip(borrar(m, macio * K), 0, 1)
        borda_m = np.clip((m - borrar(m, 2.5 * K)) * 2.5, 0, 1)
        C = cor[None, None, :] * (1 - borda * borda_m[..., None]) * (1 + var * 2 * (self.ruido(4) - 0.5)[..., None])
        self.pinta(m * alfa * (1 - grao * self.grao), np.clip(C, 0, 1))

    def fundo(self, cor, var=0.1, dir_=None, cor2=None, quant2=0.35):
        n = self.fbm(2, 3)
        pin = self.ruido(9, dir_=self.r.uniform(0, PI2) if dir_ is None else dir_, esp=0.12)
        self.img = np.clip(cor[None, None, :] * (1 + var * 2 * (n - 0.5) + 0.07 * (pin - 0.5))[..., None], 0, 1)
        if cor2 is not None:
            m = liso(1 - quant2 - 0.07, 1 - quant2 + 0.07, self.fbm(2, 3))
            self.aguada(m, cor2, 0.85, borda=0.35, grao=0.3, macio=0.8)

    def hachura(self, tom, dir_=(1, 1), n=28, w=0.6, cor=None, alfa=0.8, limiar=0.3, quebra=0.3, tremor=0.2,
                fase=0.0, so_cob=False):
        """Hachura periódica: linhas na direção (a,b) inteira, n por ladrilho; afinam conforme o tom cai."""
        a, b = dir_
        u = n * (a * XX + b * YY) + fase
        u = u + tremor * 2 * (self.ruido(3) - 0.5) + 0.06 * (self.ruido(10) - 0.5)
        k = np.floor(u)
        g = math.gcd(abs(a) * n, abs(b) * n) or 1
        pres = self.g.uniform(0.6, 1.25, g)
        desl = self.g.uniform(-0.12, 0.12, g)
        ki = k.astype(int) % g
        dist = np.abs(u - k - 0.5 - desl[ki]) * S / (n * math.hypot(a, b))
        tom = np.asarray(tom, float)
        wpx = w * K * pres[ki] * np.clip((tom - limiar) / 0.3, 0, 1) * (0.7 + 0.6 * self.ruido(6))
        if quebra:
            wpx = wpx * np.clip((self.ruido(8) - quebra) / 0.08, 0, 1)
        cob = np.clip(wpx / 2 - dist + 0.5, 0, 1)
        if so_cob:
            return cob
        self.pinta(cob * alfa, self.tinta if cor is None else cor)
        return cob

    def isolinha(self, campo, nivel, w, cor=None, alfa=0.9, periodo=None, quebra=0.0):
        gx = (np.roll(campo, -1, 1) - np.roll(campo, 1, 1)) / 2
        gy = (np.roll(campo, -1, 0) - np.roll(campo, 1, 0)) / 2
        if periodo:
            gx = (gx + periodo / 2) % periodo - periodo / 2
            gy = (gy + periodo / 2) % periodo - periodo / 2
        gm = np.hypot(gx, gy) + 1e-9
        v = campo - nivel
        if periodo:
            v = ((v / periodo + 0.5) % 1 - 0.5) * periodo
        dist = np.abs(v) / gm
        wpx = w * K * (0.7 + 0.6 * self.ruido(5))
        if quebra:
            wpx = wpx * np.clip((self.ruido(7) - quebra) / 0.08, 0, 1)
        cob = np.clip(wpx / 2 - dist + 0.5, 0, 1)
        self.pinta(cob * alfa, self.tinta if cor is None else cor)
        return cob

    def pontilhado(self, tom, n, r=(0.4, 0.9), cor=None, alfa=0.8):
        polys = []
        for _ in range(n):
            x, y = self.r.uniform(0, U), self.r.uniform(0, U)
            if tom is not None and tom[int(y * K) % S, int(x * K) % S] < self.r.random():
                continue
            rr = self.r.uniform(*r)
            polys.append([(x + rr * math.cos(a), y + rr * math.sin(a)) for a in np.linspace(0, PI2, 7, endpoint=False)])
        return self.pinta_lote(polys, cor, alfa)

    def reticula(self, tom, n=24, rmax=0.62, cor=None, alfa=0.9, ang=0.26):
        """Retícula de quadrinho (ben-day): grade periódica de pontos cujo raio cresce com o tom."""
        c, s = math.cos(ang), math.sin(ang)
        # grade inclinada mas periódica: vetores inteiros (n, m) e (-m, n)
        m_ = max(1, round(n * math.tan(ang)))
        u = n * XX + m_ * YY
        v = -m_ * XX + n * YY
        du = (u % 1) - 0.5
        dv = (v % 1) - 0.5
        passo = S / math.hypot(n, m_)
        dist = np.hypot(du, dv) * passo
        rad = rmax * passo * np.sqrt(np.clip(np.asarray(tom, float), 0, 1))
        cob = np.clip(rad - dist + 0.5, 0, 1)
        self.pinta(cob * alfa, self.tinta if cor is None else cor)
        return cob

    def sombreado(self, alfa=0.35, dir_=(1, 1), n=30, limiar=0.55, cruz=True, w=0.5):
        tom = self.fbm(2, 3)
        self.hachura(tom, dir_, n, w, alfa=alfa, limiar=limiar)
        if cruz:
            self.hachura(tom, (dir_[0], -dir_[1]) if dir_[1] else (0, 1), n, w * 0.9, alfa=alfa, limiar=limiar + 0.15)

    def bolha(self, cx, cy, r, irr=0.3, n=36, alon=1.0, ang=0.0, serr=0.0):
        hs = [(k, self.r.uniform(-1, 1), self.r.uniform(0, PI2)) for k in range(2, 6)]
        pts = []
        for i in range(n):
            t = PI2 * i / n
            rr = r * (1 + irr * sum(a * math.sin(k * t + p) for k, a, p in hs) / 2.2)
            rr *= 1 + serr * self.r.uniform(-1, 1)
            x, y = rr * math.cos(t) * alon, rr * math.sin(t)
            c, s = math.cos(ang), math.sin(ang)
            pts.append((cx + x * c - y * s, cy + x * s + y * c))
        return pts

    def sujeira(self, n, rmin, rmax, cor=None, alfa=0.35, onde=None):
        cor = self.tinta if cor is None else cor
        lst, ln = [], []
        for _ in range(n):
            cx, cy = onde() if onde else (self.r.uniform(0, U), self.r.uniform(0, U))
            p = self.bolha(cx, cy, self.r.uniform(rmin, rmax), irr=0.5, serr=0.08)
            lst.append(p)
            a = self.r.randint(0, len(p) - 1)
            seg = [p[(a + i) % len(p)] for i in range(int(len(p) * self.r.uniform(0.3, 0.6)))]
            self.traco(seg, 0.5, amp=0.3, lote=ln)
            for _ in range(self.r.randint(2, 5)):  # respingos
                ang, dd = self.r.uniform(0, PI2), self.r.uniform(rmax, rmax * 2)
                x, y, rr = cx + dd * math.cos(ang), cy + dd * math.sin(ang), self.r.uniform(0.3, 0.9)
                ln.append([(x + rr * math.cos(t), y + rr * math.sin(t)) for t in np.linspace(0, PI2, 6, endpoint=False)])
        self.aguada(self.formas(lst, 0.6), cor, alfa, borda=0.6, grao=0.4)
        self.pinta_lote(ln, cor * 0.8, min(1, alfa * 1.6))

    def borda_de(self, m, dx=0, dy=0):
        """Faixa de m que some quando m é deslocada (dx,dy): borda de cima, de baixo etc."""
        return np.clip(m - rolar(m, dx, dy), 0, 1)

    def finaliza(self):
        self.img = np.clip(self.img * (0.95 + 0.09 * self.grao[..., None]), 0, 1)
        im = Image.fromarray((self.img * 255).round().astype(np.uint8), "RGB")
        big = Image.new("RGB", (3 * S, 3 * S))
        for a in range(3):
            for b in range(3):
                big.paste(im, (a * S, b * S))
        red = big.resize((3 * U, 3 * U), Image.LANCZOS).crop((U, U, 2 * U, 2 * U))
        if self.alfa is None:
            return red
        am = Image.fromarray((np.clip(self.alfa, 0, 1) * 255).round().astype(np.uint8), "L")
        bigA = Image.new("L", (3 * S, 3 * S))
        for a in range(3):
            for b in range(3):
                bigA.paste(am, (a * S, b * S))
        red = red.convert("RGBA")
        red.putalpha(bigA.resize((3 * U, 3 * U), Image.LANCZOS).crop((U, U, 2 * U, 2 * U)))
        return red


# =====================================================================================================
# PRÉDIOS / CIDADE
# =====================================================================================================

def azulejo(d):
    rej, esm, des, esc, las = d.c
    d.fundo(esm, var=0.06)
    az = [ret(ox + 2.2, oy + 2.2, 59.6, 59.6) for ox in (0, 64) for oy in (0, 64)]
    M = d.formas(az, 0.5)
    d.aguada(1 - M, rej, 0.95, borda=0.1, macio=0.3)
    lx, ly = (XX * U % 64) / 64, (YY * U % 64) / 64
    d.hachura(liso(1.2, 1.75, lx + ly) * M, (1, -1), 30, 0.5, alfa=0.5)
    d.hachura(1 - M, (1, 1), 48, 0.45, alfa=0.45, limiar=0.2)
    miolo, ln_des, ln_t = [], [], []
    for ox in (0, 64):
        for oy in (0, 64):
            cx, cy = ox + 32, oy + 32
            miolo.append([(cx, cy - 11), (cx + 11, cy), (cx, cy + 11), (cx - 11, cy)])
            out = [(cx, cy - 23), (cx + 23, cy), (cx, cy + 23), (cx - 23, cy)]
            d.traco(out, 2.6, fechado=True, amp=0.6, lote=ln_des)
            d.traco(out, 0.6, fechado=True, amp=0.8, lote=ln_t)
            for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):  # folhinhas nas diagonais
                ln_des.append([tuple(q) for q in d.tremer(d.bolha(cx + 16 * sx, cy + 16 * sy, 3.2, 0.2, 14, 1.8,
                                                                  math.atan2(sy, sx)), True, 0.3)[0]])
    mm = d.formas(miolo, 0.5)
    d.aguada(mm, des, 0.9, borda=0.4)
    d.pinta_lote(ln_des, des, 0.95)
    d.pinta_lote(ln_t, None, 0.6)
    cant = [[(gx, gy - 8), (gx + 8, gy), (gx, gy + 8), (gx - 8, gy)] for gx in (0, 64) for gy in (0, 64)]
    d.aguada(d.formas(cant, 0.5), esc, 0.95, borda=0.3)
    ln = []
    for p in cant + miolo:
        d.traco(p, 0.8, fechado=True, lote=ln)
    for ox in (0, 64):
        for oy in (0, 64):
            cx, cy = ox + 32, oy + 32
            d.traco([(cx - 4, cy), (cx + 4, cy)], 1.6, esc, lote=ln)
            d.traco([(cx, cy - 4), (cx, cy + 4)], 1.6, esc, lote=ln)
    for p in az:
        d.traco(p, 1.0, fechado=True, amp=0.45, lote=ln)
    d.pinta_lote(ln, None, 0.85)
    lasca = d.bolha(57, 6, 5.5, 0.4, serr=0.15)
    ml = d.forma(lasca, 0.3)
    d.aguada(ml, las, 1, borda=0.4)
    d.hachura(ml, (1, -1), 60, 0.4, alfa=0.6)
    d.traco(lasca, 0.8, fechado=True, amp=0.2)
    d.traco([(70, 98), (74, 104), (73, 109), (78, 114), (80, 121)], 0.7, alfa=0.85)
    d.traco([(74, 104), (80, 106)], 0.5, alfa=0.7)
    d.sujeira(4, 2, 5, rej * 0.8, 0.25)


def pastilha(d):
    rej, base, cla, esc, falta = d.c
    d.fundo(rej, var=0.1)
    grupos = {0: [], 1: [], 2: [], 3: []}
    todos = []
    for gy in range(8):
        for gx in range(8):
            k = d.r.choice([0, 0, 0, 1, 2])
            if d.r.random() < 0.07:
                k = 3
            p = ret(gx * 16 + 1.6, gy * 16 + 1.6, 12.8, 12.8)
            grupos[k].append(p)
            todos.append((p, k))
    M = np.zeros((S, S))
    for k, cor in ((0, base), (1, cla), (2, esc), (3, falta)):
        if grupos[k]:
            m = d.formas(grupos[k], 0.45)
            d.aguada(m, cor, 0.96, borda=0.4, grao=0.3)
            M = np.maximum(M, m)
            if k == 3:
                d.hachura(m, (1, 1), 40, 0.6, alfa=0.8)
                d.hachura(m, (1, -1), 40, 0.6, alfa=0.7)
    d.hachura(np.clip(rolar(M, 1.8, 1.8) - M, 0, 1), (1, 1), 48, 0.5, alfa=0.7, limiar=0.15)
    d.pontilhado(1 - M, 900, (0.3, 0.6), None, 0.5)
    ln, br = [], []
    for p, k in todos:
        d.traco(p, 0.7, fechado=True, amp=0.45, lote=ln)
        if k in (0, 1):
            x, y = p[0]
            d.traco([(x + 2.5, y + 8), (x + 2.5, y + 2.5), (x + 8, y + 2.5)], 1.3, afina="ambos", lote=br)
    d.pinta_lote(br, np.minimum(cla * 1.12, 1), 0.9)
    d.pinta_lote(ln, None, 0.7)
    d.sombreado(0.25, (2, 1), 34, 0.6)


def cobogo(d):
    jun, furo, base, rea, suj = d.c
    d.fundo(base, var=0.08)
    blocos = [ret(ox + 2, oy + 2, 60, 60) for ox in (0, 64) for oy in (0, 64)]
    MB = d.formas(blocos, 0.5)
    d.aguada(1 - MB, jun, 0.95, borda=0.1, macio=0.3)
    furos = [d.bolha(ox + 32, oy + 31, 19, 0.06, 44) for ox in (0, 64) for oy in (0, 64)]
    MF = d.formas(furos, 0.5)
    lx, ly = (XX * U % 64) / 64, (YY * U % 64) / 64
    d.hachura(liso(1.35, 1.8, lx + ly) * MB * (1 - MF), (1, -1), 34, 0.5, alfa=0.55)
    d.aguada(MF, furo, 1, borda=0.2)
    paredes = MF * (1 - rolar(MF, 0, -6))
    d.aguada(paredes, rea, 0.9, borda=0.3, macio=0.4)
    d.hachura(MF * (1 - paredes), (1, 1), 34, 0.7, alfa=0.7, limiar=0.2)
    d.hachura(MF * (1 - paredes), (1, -1), 34, 0.6, alfa=0.6, limiar=0.2)
    rl, ln, es = [], [], []
    for ox in (0, 64):
        for oy in (0, 64):
            d.traco([(ox + 6, oy + 58), (ox + 6, oy + 6), (ox + 58, oy + 6)], 1.8, lote=rl)
            for _ in range(2):
                x = ox + d.r.uniform(22, 42)
                d.traco([(x, oy + 51), (x + d.r.uniform(-1, 1), oy + 51 + d.r.uniform(5, 10))], 2.0, lote=es)
    d.pinta_lote(rl, rea, 0.7)
    d.pinta_lote(es, suj, 0.55)
    for p in blocos:
        d.traco(p, 1.3, fechado=True, amp=0.5, lote=ln)
    for p in furos:
        d.traco(p, 1.5, fechado=True, amp=0.5, lote=ln)
    d.pinta_lote(ln, None, 0.9)
    d.sujeira(5, 2, 5, suj, 0.4, onde=lambda: (d.r.choice((0, 64)) + d.r.uniform(6, 58), d.r.choice((0, 64)) + 57))


def grade_ferro(d):
    som, base, rea, fer = d.c
    d.img[:] = d.tinta
    barras = [ret(x0, -12, 7, 152) for x0 in (12, 44, 76, 108)] + [ret(-12, y0 - 3.5, 152, 7) for y0 in (0, 64)]
    M = d.formas(barras, 0.4)
    enf = []
    for cx in (28, 92):
        for r_ in (9, 4):
            p = [(cx, 32 - r_ * 1.4), (cx + r_, 32), (cx, 32 + r_ * 1.4), (cx - r_, 32)]
            d.traco(p, 3.0 if r_ == 9 else 2.4, fechado=True, amp=0.3, lote=enf)
        d.traco([(cx, 3.5), (cx, 32 - 12.6)], 2.4, afina=None, lote=enf)
        d.traco([(cx, 32 + 12.6), (cx, 60.5)], 2.4, afina=None, lote=enf)
    M = np.maximum(M, d._mascara(enf))
    d.aguada(M, base, 1, borda=0.25, macio=0.2)
    sombra = np.clip(M * (1 - rolar(M, -3, 0)) + M * (1 - rolar(M, 0, -2.5)), 0, 1)
    d.pinta(sombra * 0.8, som)
    d.hachura(sombra, (1, 1), 44, 0.55, alfa=0.7, limiar=0.1)
    luz = []
    for x0 in (12, 44, 76, 108):
        d.traco([(x0 + 1.8, -6), (x0 + 1.8, 134)], 1.4, afina=None, lote=luz)
    for y0 in (0, 64):
        d.traco([(-6, y0 - 2), (134, y0 - 2)], 1.2, afina=None, lote=luz)
    d.pinta(d._mascara(luz) * M * 0.85, rea)
    fe = []
    for x0 in (12, 44, 76, 108):
        for y0 in (0, 64):
            if d.r.random() < 0.7:
                d.traco([(x0 + 4, y0 + 3.5), (x0 + 4.3, y0 + 3.5 + d.r.uniform(6, 16))], 2.6, afina="ponta", lote=fe)
    for _ in range(6):
        x0 = d.r.choice((12, 44, 76, 108)) + 3.5
        y = d.r.uniform(8, 56) + d.r.choice((0, 64))
        fe.append([tuple(q) for q in d.tremer(d.bolha(x0, y, 2.2, 0.5), True, 0.3)[0]])
    mf = d._mascara(fe) * M
    d.pinta(mf * 0.9, fer)
    d.pontilhado(mf, 300, (0.3, 0.6), fer * 0.6, 0.8)
    ln = []
    for x0 in (12, 44, 76, 108):
        d.traco([(x0, -6), (x0, 134)], 1.0, afina=None, amp=0.4, lote=ln)
        d.traco([(x0 + 7, -6), (x0 + 7, 134)], 1.2, afina=None, amp=0.4, lote=ln)
    for y0 in (0, 64):
        d.traco([(-6, y0 - 3.5), (134, y0 - 3.5)], 1.0, afina=None, amp=0.4, lote=ln)
        d.traco([(-6, y0 + 3.5), (134, y0 + 3.5)], 1.2, afina=None, amp=0.4, lote=ln)
    ml = d.pinta_lote(ln, None, 0.95)
    d.alfa = np.clip(np.maximum(M, ml * 0.95), 0, 1)


def portao_garagem(d):
    fre, base, rea, fer, fesc = d.c
    d.fundo(base, var=0.07, dir_=0.0)
    ly = (YY * U % 16) / 16
    d.pinta(liso(0.55, 0.95, ly) * 0.35, fre)
    d.hachura(liso(0.55, 0.9, ly), (1, 1), 44, 0.55, alfa=0.6)
    luz, fr = [], []
    for i in range(8):
        y = i * 16
        d.traco([(-6, y + 1.6), (134, y + 1.6)], 2.0, afina=None, amp=0.35, lote=luz)
        d.traco([(-6, y + 14.6), (134, y + 14.6)], 1.5, afina=None, amp=0.35, lote=fr)
    d.pinta_lote(luz, rea, 0.85)
    d.pinta_lote(fr, None, 0.9)
    ferr = [d.bolha(d.r.uniform(0, 128), d.r.uniform(114, 126), d.r.uniform(6, 12), 0.5, alon=1.6, serr=0.1)
            for _ in range(6)]
    mf = d.formas(ferr, 0.8)
    d.aguada(mf, fer, 0.9, borda=0.5, grao=0.4)
    d.hachura(mf * liso(0.1, 0.9, (YY * U - 108) / 20), (1, -1), 44, 0.55, fesc, 0.8, limiar=0.2)
    d.pontilhado(mf, 600, (0.3, 0.8), fesc, 0.8)
    es = []
    for _ in range(5):
        x, y = d.r.uniform(0, 128), d.r.choice((15, 31, 47, 63, 79))
        d.traco([(x, y), (x + d.r.uniform(-0.6, 0.6), y + d.r.uniform(8, 18))], 2.0, afina="ponta", lote=es)
    d.pinta_lote(es, fer, 0.75)
    ln = []
    for p in ferr:
        a = d.r.randint(0, 35)
        d.traco([p[(a + i) % 36] for i in range(20)], 0.6, amp=0.3, lote=ln)
    for _ in range(2):  # amassados
        x, y = d.r.uniform(10, 110), d.r.choice((20, 52, 84))
        d.traco([(x, y + 4), (x + 5, y + 1), (x + 10, y + 4)], 0.8, lote=ln)
        d.hachura(d.forma(d.bolha(x + 5, y + 6, 4, 0.2, alon=1.4), 0.3), (1, 0), 60, 0.4, alfa=0.6)
    d.pinta_lote(ln, None, 0.75)
    d.sujeira(4, 2, 4, fesc, 0.25)


def piso_caquinho(d):
    rej, base, cla, ac1, ac2 = d.c
    d.fundo(base)
    sem = [(d.r.random(), d.r.random()) for _ in range(26)]
    cores = [base] * len(sem)
    tipo = [0] * len(sem)
    for k, (cor, t) in zip(d.r.sample(range(len(sem)), 6), ((ac1, 1), (ac1, 1), (ac1, 1), (ac2, 2), (ac2, 2), (ac2, 2))):
        cores[k], tipo[k] = cor, t
    Xn = XX + 0.006 * (d.ruido(6) - 0.5)
    Yn = YY + 0.006 * (d.ruido(6) - 0.5)
    D = []
    for sx, sy in sem:
        dx = np.abs(Xn - sx)
        dx = np.minimum(dx, 1 - dx)
        dy = np.abs(Yn - sy)
        dy = np.minimum(dy, 1 - dy)
        D.append(np.maximum(dx, dy) * 0.5 + (dx + dy) * 0.5)
    D = np.stack(D)
    idx = np.argsort(D, axis=0)
    d1 = np.take_along_axis(D, idx[:1], 0)[0]
    d2 = np.take_along_axis(D, idx[1:2], 0)[0]
    dono = idx[0]
    tab = np.array([c * (1 + d.r.uniform(-0.06, 0.06)) for c in cores])
    dif = d2 - d1
    ruid = d.ruido(4)
    d.img = np.clip(tab[dono] * (1 + 0.08 * (ruid - 0.5))[..., None], 0, 1)
    d.img *= (1 - 0.2 * (1 - liso(0.018, 0.05, dif)))[..., None]   # pigmento acumulado na beira do caco
    rejunte = 1 - liso(0.014, 0.02, dif)
    d.pinta(rejunte, rej)
    tp = np.array(tipo)[dono]
    topo = ((dono != np.roll(dono, int(2.5 * K), 0)) & (dif > 0.02)).astype(float)
    d.pinta(np.clip(borrar(topo * (tp == 0), 1.0), 0, 1) * 0.9, cla)
    d.hachura(rejunte, (1, 1), 48, 0.45, alfa=0.5, limiar=0.2)
    d.hachura((tp == 2) * (1 - rejunte) * liso(0.3, 0.6, ruid), (1, -1), 40, 0.5, alfa=0.45, limiar=0.1)
    tinta = (1 - liso(0.0, 0.0045, np.abs(dif - 0.021))) * np.clip((d.ruido(7) - 0.2) / 0.1, 0, 1)
    d.pinta(tinta * 0.9, d.tinta)
    d.sombreado(0.3, (2, 1), 30, 0.6)
    d.sujeira(4, 2, 4, None, 0.2)


def laje_infiltracao(d):
    base, cla, man, bor, sal = d.c
    d.fundo(base, var=0.06, cor2=cla, quant2=0.45)
    p = d.bolha(62, 54, 30, 0.32, 56, alon=1.15)
    m = d.forma(p, 1.0)
    d.aguada(m, man, 0.75, borda=0.7, grao=0.35, macio=1.2)
    d.traco(p, 1.6, bor, 0.85, fechado=True, amp=1.2)
    p2 = [(62 + (x - 62) * 0.78, 54 + (y - 54) * 0.78) for x, y in p]
    d.traco(p2, 1.0, bor, 0.5, fechado=True, amp=1.4)
    p3 = [(62 + (x - 62) * 1.13, 54 + (y - 54) * 1.13) for x, y in p]
    d.traco(p3, 0.8, man, 0.45, fechado=True, amp=1.6)
    baixo = sorted(p, key=lambda q: -q[1])[:12]
    es = []
    for _ in range(3):
        x, y = d.r.choice(baixo)
        d.traco([(x, y - 2), (x + d.r.uniform(-1, 1), y + d.r.uniform(14, 30))], 2.6, afina="base", lote=es)
    d.pinta_lote(es, man, 0.7)
    topo = min(q[1] for q in p)
    d.hachura(m * liso(0.45, 0.95, (YY * U - topo) / 60), (1, -1), 34, 0.5, alfa=0.45)
    anel = np.clip(borrar(np.abs(m - borrar(m, 2 * K)), 3 * K) * 6, 0, 1)
    d.pontilhado(anel, 1400, (0.4, 1.1), sal, 0.95)
    d.traco([(4, 100), (12, 104), (16, 112), (25, 116), (30, 124)], 0.8, alfa=0.8)
    d.traco([(100, 6), (104, 14), (112, 16), (116, 22)], 0.7, alfa=0.75)
    d.sombreado(0.25, (1, 1), 28, 0.62)


def muro_chapiscado(d):
    som, base, rea, pic = d.c
    d.fundo(base, var=0.1)
    gr = [d.bolha(d.r.uniform(0, 128), d.r.uniform(0, 128), d.r.uniform(2, 4.5), 0.4, 14) for _ in range(75)]
    M = d.formas(gr, 0.3)
    d.aguada(M, pic, 0.8, borda=0.2, macio=0.3)
    d.pinta(np.clip(rolar(borrar(M, 2), 1.5, 1.5) - M, 0, 1) * 0.75, som)
    d.pinta(M * (1 - rolar(M, 0, 1.2)) * 0.9, rea)
    ln = []
    for p in gr:
        if d.r.random() < 0.55:
            n = len(p)
            d.traco([p[i % n] for i in range(-1, n // 2)], 0.55, amp=0.2, lote=ln)
    d.pinta_lote(ln, None, 0.75)
    d.pontilhado(d.fbm(3, 2), 1500, (0.3, 0.6), som * 0.8, 0.7)
    d.sombreado(0.3, (1, 1), 28, 0.58)


def lambe_lambe(d):
    par, p1, t1, p2, t2, fun = d.c
    d.fundo(par, var=0.1)
    d.hachura(liso(0.4, 0.8, d.fbm(2, 2)), (1, -1), 30, 0.5, alfa=0.4)

    def cartaz(x, y, w, h, papel, tinta, ang):
        cx, cy = x + w / 2, y + h / 2
        R = lambda pts: girar(pts, ang, cx, cy)  # noqa: E731
        pts = R(ret(x, y, w, h))
        d.pinta(d.forma([(a + 1.5, b + 2) for a, b in pts], 0.6) * 0.35, d.tinta)
        m = d.forma(pts, 0.6)
        d.aguada(m, papel, 0.97, borda=0.35, grao=0.3)
        ln = []
        d.traco(R([(x + 4, y + 7), (x + w - 4, y + 7)]), 5.0, pressao=0.25, lote=ln)
        yy = y + 15
        while yy < y + h - 5:
            xx, fim = x + 4, x + 4 + (w - 8) * d.r.uniform(0.5, 0.95)
            while xx < fim - 2:
                l_ = min(fim, xx + d.r.uniform(4, 11))
                d.traco(R([(xx, yy), (l_, yy)]), 1.4, amp=0.3, lote=ln)
                xx = l_ + 2.2
            yy += 5
        d.pinta_lote(ln, tinta, 0.92)
        rasgo = d.bolha(x + d.r.uniform(4, w - 4), y + h - d.r.uniform(3, 7), d.r.uniform(4, 7), 0.5, serr=0.25)
        d.aguada(d.forma(rasgo, 0.2), d.r.choice([fun, par]), 1, borda=0.3, macio=0.2)
        d.traco(rasgo, 0.7, fechado=True, amp=0.2, alfa=0.85)
        ca = R([(x + w, y), (x + w - 7, y), (x + w, y + 7)])
        mc = d.forma(ca, 0.2)
        d.aguada(mc, fun, 1, borda=0.2, macio=0.2)
        d.hachura(mc, (1, 1), 60, 0.4, alfa=0.6, limiar=0.1)
        d.traco(pts, 0.9, fechado=True, amp=0.5, alfa=0.85)
        d.traco([ca[1], ca[2]], 0.7, alfa=0.8)
        for _ in range(2):  # rugas da cola
            a, b = d.r.uniform(x + 4, x + w - 4), d.r.uniform(y + 10, y + h - 6)
            d.traco(R([(a, b), (a + d.r.uniform(-5, 5), b + d.r.uniform(4, 9))]), 0.5, alfa=0.3)
    cartaz(4, 4, 56, 72, p1, t1, 0.03)
    cartaz(68, 20, 52, 80, p2, t2, -0.04)
    cartaz(32, 84, 52, 48, p1, t1, 0.05)
    cartaz(96, 104, 40, 40, p2, t2, -0.02)
    d.sujeira(4, 2, 4, None, 0.25)


def mato_rachado(d):
    con, cla, fre, mat, mcl, lim = d.c
    d.fundo(con, var=0.08, cor2=cla, quant2=0.4)
    juntas = [[(-6, 64), (134, 64)], [(0, -6), (0, 134)]]
    x, y, rach = 24, 6, [(24, 6)]
    for _ in range(12):
        x += d.r.uniform(1, 5)
        y += d.r.uniform(2, 5)
        rach.append((x, y))
    lj = []
    for j in juntas:
        d.traco(j, 3.4, afina=None, amp=0.6, lote=lj)
    mj = d._mascara(lj)
    d.aguada(mj, fre, 1, borda=0.2, macio=0.3)
    som = np.clip(rolar(borrar(mj, 3), 0, 2.5) - mj, 0, 1) + np.clip(rolar(borrar(mj, 3), 2.5, 0) - mj, 0, 1)
    d.hachura(np.clip(som * 3, 0, 1), (1, 1), 40, 0.5, alfa=0.6, limiar=0.15)
    ln = []
    for j in juntas:
        d.traco(j, 1.2, afina=None, amp=0.6, lote=ln)
    d.traco(rach, 1.2, amp=0.6, lote=ln)
    d.traco([rach[5], (rach[5][0] + 8, rach[5][1] + 2), (rach[5][0] + 13, rach[5][1] + 6)], 0.7, lote=ln)
    d.pinta_lote(ln, None, 0.92)
    d.traco([(a, b - 1) for a, b in rach], 0.7, cla, 0.7, amp=0.5)
    pontos = [(d.r.uniform(0, 128), 64) for _ in range(6)] + [(0, d.r.uniform(0, 128)) for _ in range(4)] + rach[2::3]
    d.aguada(d.formas([d.bolha(a, b, d.r.uniform(3, 6), 0.5, alon=1.5) for a, b in pontos[:8]], 0.6), lim, 0.75,
             borda=0.5)
    d.pontilhado(liso(0.5, 0.8, d.fbm(4, 2)), 500, (0.3, 0.7), lim * 0.8, 0.8)
    fol, ln, br = [], [], []
    for a, b in pontos:
        for k in range(d.r.randint(4, 6)):
            bx = a + (k - 2.5) * 1.3
            h = d.r.uniform(5, 12)
            inc = d.r.uniform(-5, 5)
            pts = [(bx, b + 1), (bx + inc * 0.4, b - h * 0.5), (bx + inc, b - h)]
            d.traco(pts, 2.2, afina="ponta", amp=0.3, lote=fol)
            d.traco([(q[0] + 0.7, q[1]) for q in pts], 0.5, afina="ponta", amp=0.3, lote=ln)
            d.traco(pts[1:], 0.8, afina="ponta", amp=0.2, lote=br)
    d.pinta_lote(fol, mat, 1)
    d.pinta_lote(br, mcl, 0.9)
    d.pinta_lote(ln, None, 0.75)
    d.sombreado(0.25, (1, 1), 28, 0.62)


# =====================================================================================================
# ARMAS
# =====================================================================================================

def _lascas(d, n, rmin, rmax, met, mes, ln):
    las = [d.bolha(d.r.uniform(0, 128), d.r.uniform(0, 128), d.r.uniform(rmin, rmax), 0.6, 18, alon=1.5,
                   ang=d.r.uniform(-0.5, 0.5), serr=0.3) for _ in range(n)]
    ml = d.formas(las, 0.2)
    d.aguada(ml, met, 1, borda=0.15, macio=0.2)
    d.pinta(ml * (1 - rolar(ml, 0, 1.4)) * 0.9, mes)
    d.hachura(ml, (2, 1), 60, 0.35, mes, 0.6, limiar=0.1)
    for p in las:
        d.traco(p, 0.65, fechado=True, amp=0.15, lote=ln)
    return ml


def camuflagem_gasta(d):
    base, m1, m2, met, mes = d.c
    d.fundo(base, var=0.08)
    ln = []
    for cor, n, rr, irr in ((m1, 4, (16, 26), 0.5), (m2, 5, (8, 14), 0.55)):
        bs = [d.bolha(d.r.uniform(0, 128), d.r.uniform(0, 128), d.r.uniform(*rr), irr, 40, alon=1.7,
                      ang=d.r.uniform(-0.8, -0.3)) for _ in range(n)]
        d.aguada(d.formas(bs, 0.8), cor, 0.95, borda=0.3, grao=0.3)
        for p in bs:
            a = d.r.randint(0, 39)
            d.traco([p[(a + i) % 40] for i in range(d.r.randint(12, 26))], 0.5, amp=0.3, lote=ln)
    d.pinta_lote(ln, None, 0.45)
    ln = []
    _lascas(d, 8, 2.5, 5, met, mes, ln)
    for _ in range(5):
        x, y = d.r.uniform(0, 128), d.r.uniform(0, 128)
        d.traco([(x, y), (x + d.r.uniform(8, 18), y + d.r.uniform(-4, 4))], 0.6, met, 0.85)
    d.pinta_lote(ln, None, 0.85)
    d.sombreado(0.3, (1, 1), 30, 0.6)


def cerakote_descascado(d):
    tin, cla, esc, aco, aes = d.c
    d.fundo(tin, var=0.07)
    d.aguada(d.formas([d.bolha(d.r.uniform(0, 128), d.r.uniform(0, 50), d.r.uniform(12, 20), 0.5, alon=1.6)
                       for _ in range(3)], 0.8), cla, 0.7, borda=0.3)
    d.aguada(d.formas([d.bolha(d.r.uniform(0, 128), d.r.uniform(70, 125), d.r.uniform(10, 16), 0.5, alon=1.6)
                       for _ in range(3)], 0.8), esc, 0.6, borda=0.3)
    ln = []
    ml = _lascas(d, 5, 5, 10, aco, aes, ln)
    d.pinta(np.clip(rolar(ml, 0, -1.2) - ml, 0, 1) * 0.8, cla)   # beira da tinta levantada pega luz
    d.traco([(24, 104), (40, 98), (52, 95)], 0.9, aco, 0.9)
    d.traco([(24, 105), (40, 99), (52, 96)], 0.4, None, 0.6)
    d.pinta_lote(ln, None, 0.9)
    d.pontilhado(None, 900, (0.25, 0.5), None, 0.3)
    d.sombreado(0.3, (1, 1), 32, 0.6)


def aco_damasco(d):
    esc, med, cla, rea = d.c
    v = np.sin(PI2 * (2 * XX + 0.35 * np.sin(PI2 * YY) + 0.12 * np.sin(PI2 * (XX + 2 * YY))))
    v = v + 0.12 * (d.ruido(5) - 0.5)
    d.fundo(med, var=0.06, dir_=0.0)
    d.aguada(liso(-0.5, -0.62, v), esc, 0.95, borda=0.35, macio=0.4)
    d.aguada(liso(0.05, 0.2, v), cla, 0.9, borda=0.25, macio=0.4)
    d.aguada(liso(0.7, 0.82, v), rea, 0.9, borda=0.1, macio=0.4)
    d.hachura(liso(0.45, 0.85, -v), (1, 2), 22, 0.55, alfa=0.6, limiar=0.15)
    d.isolinha(v, -0.56, 1.2, None, 0.95, quebra=0.15)
    d.isolinha(v, 0.12, 0.6, None, 0.6, quebra=0.35)
    br = []
    for _ in range(6):
        x, y = d.r.uniform(0, 128), d.r.uniform(0, 128)
        d.traco([(x, y), (x + d.r.uniform(10, 22), y + d.r.uniform(-1, 1))], 0.9, lote=br)
    d.pinta_lote(br, np.minimum(rea * 1.15, 1), 0.55)
    d.sujeira(3, 2, 4, esc, 0.25)


def madeira_clara(d):
    vei, base, cla, rea, no_ = d.c
    kx, ky = 0.68, 0.42
    dx = (XX - kx + 0.5) % 1 - 0.5
    dy = (YY - ky + 0.5) % 1 - 0.5
    r2 = (dx * 1.6) ** 2 + (dy * 3.2) ** 2
    g = 9 * YY + 1.0 * np.sin(PI2 * XX) + 0.5 * np.sin(2 * PI2 * XX + 1) + 1.6 * np.exp(-r2 / 0.006)
    g = g + 0.25 * (d.ruido(3) - 0.5)
    fr = g % 1
    d.fundo(base, var=0.07, dir_=0.0)
    d.aguada(liso(0.38, 0.45, fr) * (1 - liso(0.68, 0.75, fr)), cla, 0.8, borda=0.3, macio=0.4)
    d.aguada(liso(0.06, 0.1, fr) * (1 - liso(0.2, 0.26, fr)), rea, 0.7, borda=0.1, macio=0.4)
    d.hachura(liso(0.78, 0.97, fr), (1, -1), 44, 0.45, alfa=0.45, limiar=0.15)
    d.isolinha(g, 0, 1.1, vei, 0.95, periodo=1, quebra=0.15)
    d.isolinha(g, 0.55, 0.5, vei, 0.55, periodo=1, quebra=0.5)
    no = d.bolha(kx * 128, ky * 128, 3.6, 0.15, 24, alon=1.7)
    d.aguada(d.forma(no, 0.3), no_, 1, borda=0.4, macio=0.3)
    d.traco(no, 0.9, fechado=True, amp=0.3)
    d.traco(d.bolha(kx * 128, ky * 128, 6.0, 0.15, 30, alon=1.8), 0.6, vei, 0.8, fechado=True, amp=0.3)
    poros = []
    for _ in range(140):
        x, y = d.r.uniform(0, 128), d.r.uniform(0, 128)
        d.traco([(x, y), (x + d.r.uniform(1.5, 3.5), y)], 0.45, lote=poros)
    d.pinta_lote(poros, vei, 0.5)
    d.sombreado(0.2, (1, 1), 30, 0.65, cruz=False)


def paracord(d):
    som, base, rea, fio = d.c
    d.fundo(base, var=0.08)
    ly = (YY * U % 16) / 16
    d.pinta(liso(0.55, 0.98, ly) * 0.75, som)
    d.pinta((1 - liso(0.04, 0.32, ly)) * 0.6, rea)
    d.hachura(liso(0.5, 0.9, ly), (1, 1), 48, 0.5, alfa=0.55, limiar=0.15)
    tr, ln = [], []
    for i in range(8):
        y0 = i * 16
        for x in range(0, 128, 8):
            a, b = ((x, y0 + 3), (x + 5, y0 + 12)) if i % 2 == 0 else ((x + 5, y0 + 3), (x, y0 + 12))
            d.traco([a, b], 1.7, amp=0.2, lote=tr)
            d.traco([(a[0] + 1, a[1] + 0.5), (b[0] + 1, b[1] + 0.5)], 0.45, amp=0.2, lote=ln)
        d.traco([(-6, y0), (134, y0)], 1.2, afina=None, amp=0.6, lote=ln)
    d.pinta_lote(tr, fio, 0.9)
    d.pinta_lote(ln, None, 0.7)
    d.sujeira(3, 2, 4, som, 0.25)


def _espiral(cx, cy, esp=1, giro=3.0, a=2.0, b=3.0):
    return [(cx + esp * (a + b * t) * math.cos(t), cy + (a + b * t) * math.sin(t))
            for t in np.linspace(0, giro * math.pi, 50)]


def metal_gravado(d):
    sul, base, cla, rea = d.c
    d.fundo(base, var=0.06, dir_=0.0)
    es = []
    for _ in range(45):
        x, y = d.r.uniform(0, 128), d.r.uniform(0, 128)
        d.traco([(x, y), (x + d.r.uniform(8, 26), y + d.r.uniform(-0.4, 0.4))], 0.5, amp=0.1, lote=es)
    d.pinta_lote(es, cla, 0.55)
    d.hachura(liso(0.55, 0.85, d.fbm(2, 2)), (0, 1), 56, 0.4, alfa=0.35, limiar=0.15)
    gv, br, fl = [], [], []
    for cx, cy, e in ((32, 32, 1), (96, 32, -1), (96, 96, 1), (32, 96, -1)):
        p = _espiral(cx, cy, e, 2.6, 1.5, 2.6)
        cauda = [p[-1], (p[-1][0] + e * 6, p[-1][1] + 10), (cx + e * 20, cy + 24), (cx + e * 30, cy + 26)]
        d.traco(p + cauda[1:], 1.6, amp=0.2, lote=gv)
        d.traco([(x + 0.5, y + 1.0) for x, y in p + cauda[1:]], 0.8, amp=0.2, lote=br)
        for (x, y), ang in ((cauda[1], 0.9 * e), (cauda[2], 0.3 * e)):
            fl.append(d.bolha(x + e * 4, y - 2, 3.2, 0.1, 16, alon=2.0, ang=ang))
    d.pinta_lote(br, rea, 0.75)
    d.pinta_lote(gv, sul, 0.95)
    d.aguada(d.formas(fl, 0.2), sul, 0.45, borda=0.4, macio=0.3)
    ln = []
    for p in fl:
        d.traco(p, 0.7, fechado=True, amp=0.2, lote=ln)
    d.pinta_lote(ln, sul, 0.9)
    d.pontilhado(None, 160, (0.4, 0.7), sul, 0.7)


def spray_improvisado(d):
    met, spr, scl, esc, mcl = d.c
    d.fundo(spr, var=0.1)
    d.aguada(d.formas([d.bolha(d.r.uniform(0, 128), d.r.uniform(0, 60), d.r.uniform(10, 18), 0.4, alon=1.8)
                       for _ in range(3)], 0.8), scl, 0.75, borda=0.15, macio=2.5)
    yb = 90 + 7 * np.sin(PI2 * 2 * XX) + 2 * (d.ruido(6) - 0.5)
    yy = YY * U
    mm = liso(yb - 0.6, yb + 0.6, yy) * (1 - liso(121.5, 122.5, yy))
    d.aguada(mm, met, 1, borda=0.2, macio=0.3)
    d.hachura(mm, (1, 1), 40, 0.45, alfa=0.5, limiar=0.1)
    d.hachura(mm, (1, -1), 40, 0.4, alfa=0.4, limiar=0.1)
    nuv = mm * np.exp(-np.clip(yy - yb, 0, None) / 5)
    d.pontilhado(nuv, 2600, (0.3, 0.9), spr, 0.95)
    d.pontilhado(mm, 120, (0.3, 0.6), mcl, 0.9)
    borda = [(x, 90 + 7 * math.sin(PI2 * 2 * x / 128)) for x in np.linspace(-6, 134, 60)]
    d.traco(borda, 0.8, amp=0.5, alfa=0.7, afina=None)
    d.traco([(-6, 122), (134, 122)], 0.9, amp=0.3, alfa=0.85, afina=None)
    es, go, br = [], [], []
    for x0 in (24, 72, 112):
        y0 = 60 + d.r.uniform(0, 10)
        n = d.r.uniform(14, 24)
        d.traco([(x0, y0), (x0 + 0.5, y0 + n)], 2.2, afina="base", amp=0.3, lote=es)
        go.append(d.bolha(x0 + 0.5, y0 + n + 1, 2.2, 0.1, 14, alon=0.85))
        br.append(d.bolha(x0 - 0.3, y0 + n, 0.6, 0.1, 8))
    d.pinta_lote(es, esc, 0.95)
    d.pinta(d.formas(go, 0.2), esc)
    d.pinta_lote(br, scl, 0.9)
    for p in go:
        d.traco(p, 0.5, fechado=True, amp=0.1, alfa=0.7)
    d.sombreado(0.25, (1, 1), 30, 0.62)


def ferrugem_tinta(d):
    tin, tcl, bol, fer, fes, fcl = d.c
    d.fundo(tin, var=0.08, cor2=tcl, quant2=0.35)
    ln, es, br = [], [], []
    bols = []
    for cx, cy, r_ in ((32, 30, 12), (96, 78, 13), (56, 106, 9), (112, 18, 6)):
        p = d.bolha(cx, cy, r_, 0.5, 40, serr=0.12)
        aro = [(cx + (x - cx) * 1.28, cy + (y - cy) * 1.28) for x, y in p]
        d.aguada(d.forma(aro, 0.6), bol, 0.8, borda=0.3)
        d.traco(aro, 0.6, fechado=True, amp=0.5, lote=ln)
        bols.append(p)
        x, y = max(p, key=lambda q: q[1])
        d.traco([(x, y - 1), (x + d.r.uniform(-1, 1), y + d.r.uniform(10, 20))], 2.2, afina="base", lote=es)
        for _ in range(3):
            a, b = cx + d.r.uniform(-r_ * 0.6, 0), cy + d.r.uniform(-r_ * 0.6, 0)
            d.traco([(a, b), (a + d.r.uniform(2, 4), b + d.r.uniform(-1, 1))], 0.9, lote=br)
    mf = d.formas(bols, 0.4)
    d.aguada(mf, fer, 0.95, borda=0.5, grao=0.35)
    d.pinta_lote(es, fes, 0.9)
    d.pontilhado(mf, 900, (0.3, 0.9), fes, 0.85)
    d.hachura(mf * liso(0.3, 0.7, d.ruido(5)), (1, 1), 50, 0.45, fes, 0.7, limiar=0.1)
    d.hachura(mf * liso(0.5, 0.8, d.ruido(5)), (1, -1), 50, 0.4, fes, 0.6, limiar=0.1)
    d.pinta_lote(br, fcl, 0.9)
    for p in bols:
        d.traco(p, 0.9, fechado=True, amp=0.3, lote=ln)
    d.pinta_lote(ln, None, 0.85)
    d.sujeira(5, 1, 2.5, fer, 0.6)
    d.sombreado(0.25, (1, 1), 30, 0.62)


def carbono_trama(d):
    esc, base, cla, rea, des = d.c
    d.fundo(base, var=0.05)
    cx = np.floor(XX * 8).astype(int)
    cy = np.floor(YY * 8).astype(int)
    u, v = (XX * 8) % 1, (YY * 8) % 1
    horiz = ((cx + cy) % 2 == 0)
    q = (np.where(horiz, v, u) * 3) % 1
    d.pinta(liso(0.55, 1.0, q) * 0.85, esc)
    d.pinta((1 - liso(0.0, 0.45, q)) * 0.9, cla)
    d.pinta((1 - liso(0.0, 0.12, q)) * 0.7, rea)
    d.hachura(liso(0.55, 0.95, q), (1, 1), 40, 0.45, alfa=0.55, limiar=0.15)
    sep = np.minimum(q, 1 - q) * (16 / 3) * K
    d.pinta(np.clip(0.4 * K / 2 - sep + 0.5, 0, 1) * 0.55, d.tinta)
    perp = np.where(horiz, u, v)
    db = np.minimum(perp, 1 - perp) * 16 * K
    wpx = 1.0 * K * (0.7 + 0.6 * d.ruido(5))
    d.pinta(np.clip(wpx / 2 - db + 0.5, 0, 1) * 0.85, d.tinta)
    pts = [d.bolha(i * 16 + 5, j * 16 + 5, 1.0, 0.2, 8) for i in range(8) for j in range(8) if (i - j) % 4 == 0]
    d.pinta_lote(pts, rea, 0.9)
    d.aguada(d.forma(d.bolha(84, 30, 12, 0.5, alon=1.5), 0.6), des, 0.55, borda=0.5)
    for _ in range(4):
        x, y = d.r.uniform(74, 92), d.r.uniform(22, 38)
        d.traco([(x, y), (x + d.r.uniform(6, 12), y + d.r.uniform(-3, 3))], 0.5, des, 0.8)


def serrilhado(d):
    sul, base, cla, pon = d.c
    d.fundo(base, var=0.06)
    a = (8 * (XX + YY)) % 1 - 0.5
    b = (8 * (XX - YY)) % 1 - 0.5
    cima = (b - a) > np.abs(a + b)
    baixo = (a - b) > np.abs(a + b)
    esq = -(a + b) > np.abs(a - b)
    d.pinta(cima * 0.85, cla)
    d.pinta(esq * 0.35, cla)
    d.pinta(baixo * 0.55, sul)
    d.hachura(baixo.astype(float), (1, 0), 64, 0.45, alfa=0.6, limiar=0.1)
    d.hachura((~cima & ~esq).astype(float), (0, 1), 64, 0.35, alfa=0.35, limiar=0.1)
    um = np.ones((S, S))
    d.hachura(um, (1, 1), 8, 1.4, sul, 0.95, limiar=-1, quebra=0, tremor=0.08, fase=0.5)
    d.hachura(um, (1, -1), 8, 1.4, sul, 0.95, limiar=-1, quebra=0, tremor=0.08, fase=0.5)
    d.hachura(um, (1, 1), 8, 0.5, None, 0.8, limiar=-1, quebra=0.35, tremor=0.08, fase=0.5)
    d.hachura(um, (1, -1), 8, 0.5, None, 0.8, limiar=-1, quebra=0.35, tremor=0.08, fase=0.5)
    r = np.hypot(a, b) * (128 / (8 * math.sqrt(2)))
    d.pinta(np.clip(1.2 - r, 0, 1), pon)
    d.sujeira(3, 2, 4, sul, 0.3)


# =====================================================================================================
# PERSONAGENS (roupas)
# =====================================================================================================

def jeans_gasto(d):
    esc, base, tra, des, tde = d.c
    d.fundo(base, var=0.08, dir_=math.pi / 2)
    m = liso(0.55, 0.72, d.fbm(2, 3))
    d.aguada(m, des, 0.85, borda=0.15, grao=0.45, macio=1.0)
    cob = d.hachura(np.ones((S, S)), (1, -1), 22, 0.9, limiar=-1, quebra=0.3, tremor=0.12, so_cob=True)
    d.pinta(cob * (1 - m) * 0.75, tra)
    d.pinta(cob * m * 0.8, tde)
    d.hachura(1 - m, (1, -1), 22, 0.55, esc, 0.5, limiar=0.2, quebra=0.4, tremor=0.12, fase=0.5)
    ln = []
    for _ in range(3):
        x, y = d.r.uniform(0, 128), d.r.uniform(0, 128)
        d.traco([(x, y), (x + 4, y + 3), (x + 2, y + 7), (x + 6, y + 10)], 0.45, lote=ln)
    d.pinta_lote(ln, tde, 0.8)
    d.sombreado(0.2, (1, 1), 26, 0.65, cruz=False)


def flanela_xadrez(d):
    fun, fai, cru, fin, tra = d.c
    d.fundo(fun, var=0.06)
    xx = XX * U + 2 * (d.ruido(4) - 0.5)
    yy = YY * U + 2 * (d.ruido(4) - 0.5)
    mv = liso(47.5, 48.5, xx) * (1 - liso(79.5, 80.5, xx))
    mh = liso(47.5, 48.5, yy) * (1 - liso(79.5, 80.5, yy))
    d.aguada(mv, fai, 0.92, borda=0.25, macio=0.3)
    d.aguada(mh, fai, 0.92, borda=0.25, macio=0.3)
    d.aguada(mv * mh, cru, 0.9, borda=0.2, macio=0.3)
    lv = liso(102.5, 103.3, xx) * (1 - liso(105.2, 106, xx))
    lh = liso(102.5, 103.3, yy) * (1 - liso(105.2, 106, yy))
    d.pinta(np.maximum(lv, lh) * (1 - np.maximum(mv, mh)) * 0.95, fin)
    d.hachura(1 - np.maximum(mv, mh), (1, -1), 30, 0.6, tra, 0.8, limiar=0.2)
    d.hachura(np.maximum(mv, mh) * (1 - mv * mh), (1, -1), 30, 0.5, None, 0.3, limiar=0.2)
    d.hachura(np.ones((S, S)), (1, 1), 30, 0.4, None, 0.15, limiar=-1)
    ln = []
    for x0 in (48, 80):
        d.traco([(x0, -6), (x0, 134)], 0.5, afina=None, amp=0.5, lote=ln)
        d.traco([(-6, x0), (134, x0)], 0.5, afina=None, amp=0.5, lote=ln)
    d.pinta_lote(ln, None, 0.35)
    dob = []
    for x, y in ((14, 20), (90, 90), (20, 100)):
        d.traco([(x, y), (x + 8, y + 6), (x + 18, y + 8)], 0.8, lote=dob)
    md = d.pinta_lote(dob, None, 0.55)
    d.hachura(np.clip((rolar(borrar(md, 6), 0, 2.5) - md) * 4, 0, 1), (1, 1), 44, 0.45, alfa=0.5, limiar=0.1)


def moletom(d):
    esc, base, cla, bol = d.c
    d.fundo(base, var=0.1, cor2=cla, quant2=0.35)
    yy = YY * U
    d.pinta(liso(88, 89, yy) * (1 - liso(115.5, 116.5, yy)) * 0.25, esc)
    ri, lu = [], []
    for x in range(0, 128, 4):
        d.traco([(x, 89.5), (x + 0.3, 115)], 1.6, afina=None, amp=0.3, lote=ri)
        d.traco([(x + 2, 90), (x + 2.2, 114)], 0.8, afina=None, amp=0.3, lote=lu)
    d.pinta_lote(ri, esc, 0.75)
    d.pinta_lote(lu, cla, 0.6)
    d.hachura(liso(116, 118, yy) * (1 - liso(121, 124, yy)), (1, 1), 44, 0.5, alfa=0.6, limiar=0.1)
    ln = []
    d.traco([(-6, 87.2), (134, 87.2)], 1.1, cla, 0.8, afina=None, amp=0.4)
    d.traco([(-6, 88.5), (134, 88.5)], 1.0, afina=None, amp=0.4, lote=ln)
    d.traco([(-6, 116.2), (134, 116.2)], 1.0, afina=None, amp=0.4, lote=ln)
    for x, y in ((10, 20), (70, 44)):
        d.traco([(x, y), (x + 14, y + 10), (x + 30, y + 13), (x + 40, y + 22)], 0.8, lote=ln)
    ml = d.pinta_lote(ln, None, 0.75)
    d.hachura(np.clip((rolar(borrar(ml, 6), 0, 2.5) - ml) * 4, 0, 1) * (1 - liso(86, 88, yy)), (1, 1), 44, 0.45,
              alfa=0.5, limiar=0.1)
    pil = [d.bolha(d.r.uniform(0, 128), d.r.uniform(0, 84), d.r.uniform(0.8, 1.6), 0.3, 10) for _ in range(26)]
    d.pinta_lote(pil, bol, 0.95)
    d.pinta_lote([[(x + 0.6, y + 0.6) for x, y in p[:5]] for p in pil], None, 0.7)
    d.pontilhado(None, 1200, (0.2, 0.45), cla, 0.4)
    d.pontilhado(None, 800, (0.2, 0.45), esc, 0.4)


def camuflado_br(d):
    base, m1, m2, m3 = d.c
    d.fundo(base, var=0.08)
    ln = []
    for cor, n, rr, irr in ((m1, 5, (16, 24), 0.55), (m2, 5, (9, 14), 0.6), (m3, 5, (5, 9), 0.6)):
        bs = [d.bolha(d.r.uniform(0, 128), d.r.uniform(0, 128), d.r.uniform(*rr), irr, 40, alon=1.4,
                      ang=d.r.uniform(0, math.pi)) for _ in range(n)]
        d.aguada(d.formas(bs, 0.9), cor, 0.95, borda=0.3, grao=0.35)
        if cor is not m1:
            for p in bs:
                a = d.r.randint(0, 39)
                d.traco([p[(a + i) % 40] for i in range(d.r.randint(14, 28))], 0.5, amp=0.3, lote=ln)
    d.pinta_lote(ln, None, 0.4)
    d.hachura(np.ones((S, S)), (1, 0), 42, 0.35, None, 0.13, limiar=-1)
    d.hachura(np.ones((S, S)), (0, 1), 42, 0.35, None, 0.13, limiar=-1)
    d.sombreado(0.25, (1, 1), 28, 0.62)


def couro_rachado(d):
    rac, base, cla, rea, esc = d.c
    d.fundo(base, var=0.1, cor2=cla, quant2=0.3)
    d.aguada(d.formas([d.bolha(d.r.uniform(0, 128), d.r.uniform(70, 128), d.r.uniform(10, 18), 0.5, alon=1.5)
                       for _ in range(3)], 0.8), esc, 0.5, borda=0.3)
    ln, br = [], []
    for _ in range(9):
        x, y = d.r.uniform(0, 128), d.r.uniform(0, 128)
        ang = d.r.uniform(-0.6, 0.6)
        pts = [(x, y)]
        for _ in range(d.r.randint(5, 9)):
            ang += d.r.uniform(-0.8, 0.8)
            x, y = x + 3.5 * math.cos(ang), y + 3.5 * math.sin(ang)
            pts.append((x, y))
        d.traco(pts, 1.4, lote=ln)
        d.traco([(a, b - 1.1) for a, b in pts], 0.8, lote=br)
        bx, by = pts[d.r.randint(1, len(pts) - 2)]
        d.traco([(bx, by), (bx + d.r.uniform(-4, 4), by + d.r.uniform(3, 6))], 0.6, lote=ln)
    d.pinta_lote(br, rea, 0.9)
    d.pinta_lote(ln, rac, 1)
    vin = []
    for _ in range(4):
        x, y = d.r.uniform(0, 128), d.r.uniform(0, 128)
        d.traco([(x, y), (x + 10, y + 3), (x + 20, y + 2)], 1.4, lote=vin)
    mv = d.pinta_lote(vin, esc, 0.35)
    d.hachura(np.clip(borrar(mv, 8) * 3, 0, 1), (1, 1), 40, 0.45, alfa=0.45, limiar=0.15)
    d.pontilhado(None, 800, (0.3, 0.65), None, 0.45)
    d.sombreado(0.3, (1, 1), 30, 0.6)


def remendo_costura(d):
    tec, tes, rem, res, lin = d.c
    d.fundo(tec, var=0.08)
    d.hachura(np.ones((S, S)), (1, 1), 32, 0.55, tes, 0.6, limiar=-1, quebra=0.3)
    pts = girar(ret(60, 20, 52, 44), 0.04, 86, 42)
    d.pinta(d.forma([(a + 1.5, b + 2) for a, b in pts], 0.5) * 0.4, d.tinta)
    m = d.forma(pts, 0.5)
    d.aguada(m, rem, 0.97, borda=0.3)
    d.hachura(m, (1, -1), 36, 0.5, res, 0.6, limiar=0.1)
    d.traco(pts, 1.0, fechado=True, amp=0.5, alfa=0.9)
    dentro = girar(ret(63.5, 23.5, 45, 37), 0.04, 86, 42)
    pon, sb = [], []
    Q, _N, _s, L = d.tremer(dentro, True, 0.3, 0.5)
    passo = max(2, int(4 / (L / len(Q))))
    for i in range(0, len(Q) - 2, passo):
        a, b = Q[i], Q[min(i + passo // 2 + 1, len(Q) - 1)]
        d.traco([tuple(a), tuple(b)], 1.1, amp=0.1, lote=pon)
        d.traco([tuple(a + 0.5), tuple(b + 0.5)], 0.5, amp=0.1, lote=sb)
    d.pinta_lote(sb, None, 0.6)
    d.pinta_lote(pon, lin, 1)
    d.traco([(14, 88), (30, 91), (52, 90)], 1.0, alfa=0.9)
    xs = []
    for k in range(9):
        x = 16 + k * 4.2
        d.traco([(x - 1.5, 86.5), (x + 1.5, 93.5)], 0.9, lote=xs)
        d.traco([(x + 1.5, 86.5), (x - 1.5, 93.5)], 0.9, lote=xs)
    d.pinta_lote(xs, lin, 0.95)
    d.sujeira(2, 4, 7, tes, 0.4)
    d.sombreado(0.25, (1, 1), 28, 0.62)


def camiseta_manchada(d):
    base, cla, suo, suj, dob = d.c
    d.fundo(base, var=0.06, cor2=cla, quant2=0.4)
    d.hachura(np.ones((S, S)), (0, 1), 64, 0.3, None, 0.08, limiar=-1)
    p = d.bolha(40, 32, 22, 0.35, 48)
    d.aguada(d.forma(p, 0.8), suo, 0.55, borda=0.8, grao=0.4, macio=1.2)
    d.traco(p, 1.2, suo * 0.85, 0.6, fechado=True, amp=1.0)
    d.traco([(40 + (x - 40) * 0.8, 32 + (y - 32) * 0.8) for x, y in p], 0.8, suo * 0.85, 0.35, fechado=True, amp=1.0)
    san = [d.bolha(96, 96, 8, 0.6, 30, serr=0.1), d.bolha(16, 104, 4.5, 0.5, 20)]
    for _ in range(12):
        a, dd = d.r.uniform(0, PI2), d.r.uniform(10, 18)
        san.append(d.bolha(96 + dd * math.cos(a), 96 + dd * math.sin(a), d.r.uniform(0.5, 1.8), 0.2, 10))
    d.aguada(d.formas(san, 0.3), suj, 0.9, borda=0.6, macio=0.3)
    d.traco([(96, 103), (96.5, 116)], 1.8, suj, 0.85, afina="base")
    for q in san[:2]:
        d.traco(q, 0.6, fechado=True, amp=0.3, alfa=0.6)
    ln, br = [], []
    for pts in ([(60, 52), (76, 58), (90, 64), (120, 70)], [(4, 70), (20, 76), (34, 86)]):
        d.traco(pts, 2.4, lote=br)
        d.traco([(x, y + 1.6) for x, y in pts], 0.9, lote=ln)
    d.pinta_lote(br, cla, 0.6)
    ml = d.pinta_lote(ln, dob * 0.7, 0.85)
    d.hachura(np.clip((rolar(borrar(ml, 6), 0, 2.5) - ml) * 4, 0, 1), (1, 1), 44, 0.45, dob * 0.6, 0.6, limiar=0.1)


def borracha_bota(d):
    sul, base, rea, lam = d.c
    d.fundo(sul, var=0.1)
    vs = []
    for ox in (0, 64):
        for oy in (0, 64):
            for dy in (14, 42):
                cx, cy = ox + 32, oy + dy
                vs.append([(cx - 24, cy + 6), (cx, cy - 8), (cx + 24, cy + 6), (cx + 24, cy + 15), (cx, cy + 1),
                           (cx - 24, cy + 15)])
    m = d.formas(vs, 0.5)
    som = np.clip(rolar(m, 1.5, 2.5) - m, 0, 1)
    d.pinta(som * 0.5, d.tinta)
    d.hachura(som, (1, 1), 48, 0.5, alfa=0.8, limiar=0.1)
    d.hachura(som, (1, -1), 48, 0.45, alfa=0.6, limiar=0.1)
    d.aguada(m, base, 0.97, borda=0.3, macio=0.3)
    d.pinta(m * (1 - rolar(m, 0, 1.6)) * 0.9, rea)
    d.hachura(m * liso(0.5, 0.9, d.ruido(4)), (2, 1), 40, 0.4, alfa=0.35, limiar=0.1)
    ln = []
    for p in vs:
        d.traco(p, 1.1, fechado=True, amp=0.4, lote=ln)
    d.pinta_lote(ln, None, 0.9)
    lama = [d.bolha(d.r.uniform(0, 128), d.r.uniform(0, 128), d.r.uniform(4, 8), 0.6, alon=1.6) for _ in range(5)]
    ml = d.formas(lama, 0.6) * (1 - m * 0.6)
    d.aguada(ml, lam, 0.9, borda=0.5, grao=0.45)
    d.pontilhado(ml, 500, (0.3, 0.8), lam * 0.7, 0.9)
    ln = []
    for p in lama:
        a = d.r.randint(0, 35)
        d.traco([p[(a + i) % 36] for i in range(16)], 0.5, amp=0.3, lote=ln)
    d.pinta_lote(ln, None, 0.6)


def lona_encerada(d):
    esc, base, cla, bri, vin = d.c
    d.fundo(base, var=0.1, cor2=cla, quant2=0.35)
    d.aguada(d.formas([d.bolha(d.r.uniform(0, 128), d.r.uniform(0, 128), d.r.uniform(8, 14), 0.5, alon=1.5)
                       for _ in range(3)], 0.8), esc, 0.5, borda=0.3)
    d.hachura(np.ones((S, S)), (1, 0), 48, 0.3, None, 0.1, limiar=-1)
    d.hachura(np.ones((S, S)), (0, 1), 48, 0.3, None, 0.1, limiar=-1)
    br, vi, ln = [], [], []
    for _ in range(6):
        x, y = d.r.uniform(0, 128), d.r.uniform(0, 128)
        pts = [(x, y)]
        for _ in range(6):
            x, y = x + d.r.uniform(5, 8), y + d.r.uniform(1, 5)
            pts.append((x, y))
        d.traco([(a, b - 1.4) for a, b in pts], 2.4, lote=br)
        d.traco(pts, 1.1, lote=vi)
        d.traco([(a, b + 0.7) for a, b in pts], 0.7, lote=ln)
    d.pinta_lote(br, bri, 0.9)
    mv = d.pinta_lote(vi, vin, 1)
    d.pinta_lote(ln, None, 0.75)
    d.hachura(np.clip((rolar(borrar(mv, 6), 0, 2.5) - mv) * 4, 0, 1), (1, 1), 44, 0.45, alfa=0.5, limiar=0.1)
    d.sombreado(0.3, (1, 1), 30, 0.6)


def _amendoa(p0, p1, larg, n=16):
    (x0, y0), (x1, y1) = p0, p1
    L = math.hypot(x1 - x0, y1 - y0)
    ux, uy = (x1 - x0) / L, (y1 - y0) / L
    nx, ny = -uy, ux
    ida = [(x0 + ux * L * t + nx * larg / 2 * math.sin(math.pi * t), y0 + uy * L * t + ny * larg / 2 * math.sin(math.pi * t))
           for t in np.linspace(0, 1, n)]
    volta = [(x0 + ux * L * t - nx * larg / 2 * math.sin(math.pi * t), y0 + uy * L * t - ny * larg / 2 * math.sin(math.pi * t))
             for t in np.linspace(1, 0, n)[1:-1]]
    return ida + volta


def trico_gorro(d):
    esc, base, cla, lis, lcl = d.c
    d.fundo(esc, var=0.08)
    normais, listra, luz_n, luz_l, ln = [], [], [], [], []
    for row in range(8):
        y = row * 16
        e_listra = row in (5, 6)
        for col in range(8):
            x = col * 16
            esq = _amendoa((x + 1.5, y - 1), (x + 7.5, y + 16), 7.2)
            dir_ = _amendoa((x + 14.5, y - 1), (x + 8.5, y + 16), 7.2)
            (listra if e_listra else normais).extend([esq, dir_])
            for p in (esq, dir_):
                d.traco(p, 0.7, fechado=True, amp=0.35, lote=ln)
            d.traco([(x + 2.5, y + 1), (x + 6.8, y + 11)], 1.1, lote=luz_l if e_listra else luz_n)
            d.traco([(x + 13.5, y + 1), (x + 9.2, y + 11)], 0.8, lote=luz_l if e_listra else luz_n)
    mn = d.formas(normais, 0.35)
    ml = d.formas(listra, 0.35)
    d.aguada(mn, base, 0.97, borda=0.35, macio=0.3)
    d.aguada(ml, lis, 0.97, borda=0.35, macio=0.3)
    ly = (YY * U % 16) / 16
    d.hachura(np.maximum(mn, ml) * liso(0.55, 0.95, ly), (1, 1), 48, 0.45, alfa=0.6, limiar=0.1)
    d.pinta_lote(luz_n, cla, 0.8)
    d.pinta_lote(luz_l, lcl, 0.85)
    d.pinta_lote(ln, None, 0.75)
    d.pontilhado(None, 900, (0.2, 0.45), cla, 0.35)


FUNCOES = {n: globals()[n] for grp in TP.GRUPOS.values() for n, *_ in grp}


# =====================================================================================================
# saída: PNGs, folhas, comparação, CORES.md
# =====================================================================================================

def render(nome, cores, funcoes=None, tinta=None):
    d = Des(cores, zlib.crc32(nome.encode()) & 0xFFFF, tinta=tinta)
    (funcoes or FUNCOES)[nome](d)
    return d.finaliza()


def cores_principais(img, kmin=5, kmax=7):
    """Cores principais (k-means com semente fixa, juntando tons parecidos), da mais escura para a mais clara."""
    a = np.asarray(img.convert("RGBA")).reshape(-1, 4).astype(float)
    a = a[a[:, 3] > 128][:, :3]
    rng = np.random.default_rng(7)
    k = 10
    cen = [a[rng.integers(len(a))]]
    for _ in range(k - 1):  # k-means++
        d2 = np.min(((a[:, None, :] - np.array(cen)[None]) ** 2).sum(-1), 1)
        cen.append(a[rng.choice(len(a), p=d2 / d2.sum())])
    cen = np.array(cen)
    for _ in range(25):
        lab = np.argmin(((a[:, None, :] - cen[None]) ** 2).sum(-1), 1)
        cen = np.array([a[lab == i].mean(0) if np.any(lab == i) else cen[i] for i in range(k)])
    grupos = [[cen[i], float(np.sum(lab == i))] for i in range(k) if np.any(lab == i)]
    while len(grupos) > kmin:  # junta tons parecidos
        melhor = None
        for i in range(len(grupos)):
            for j in range(i + 1, len(grupos)):
                dd = np.linalg.norm(grupos[i][0] - grupos[j][0])
                if dd < 22 and (melhor is None or dd < melhor[0]):
                    melhor = (dd, i, j)
        if melhor is None:
            break
        _, i, j = melhor
        (ci, ni), (cj, nj) = grupos[i], grupos[j]
        grupos[i] = [(ci * ni + cj * nj) / (ni + nj), ni + nj]
        del grupos[j]
    total = sum(n for _c, n in grupos)
    grupos.sort(key=lambda g: -g[1])
    fica = [g for g in grupos if g[1] / total >= 0.02][:kmax]
    if len(fica) < kmin:
        fica = grupos[:kmin]
    fica.sort(key=lambda g: lum(g[0] / 255))
    return ["#%02x%02x%02x" % tuple(int(round(v)) for v in c) for c, _n in fica], [n / total for _c, n in fica]


def _hexrgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def folha(titulo, linhas, arq, sub="cada quadro = a textura repetida 2x2 (para conferir a emenda), 128x128 cada"):
    cel, marg, txt = 256, 18, 62
    W = marg + 3 * (cel + marg)
    topo = 70
    H = topo + len(linhas) * (cel + txt + marg) + marg
    sheet = Image.new("RGB", (W, H), (32, 28, 24))
    d = ImageDraw.Draw(sheet)
    f1, ft, f2 = TP.fonte(14, True), TP.fonte(22, True), TP.fonte(12)
    d.text((marg, 12), titulo, fill=(230, 210, 170), font=ft)
    d.text((marg, 42), sub, fill=(160, 150, 130), font=f2)
    for i, (nome, vars_) in enumerate(linhas):
        y0 = topo + i * (cel + txt + marg)
        for j, (var, img, cores) in enumerate(vars_):
            x0 = marg + j * (cel + marg)
            if img.mode == "RGBA":
                d.rectangle([x0, y0, x0 + cel - 1, y0 + cel - 1], fill=(74, 86, 84))
            for a in range(2):
                for b in range(2):
                    sheet.paste(img, (x0 + a * U, y0 + b * U), img if img.mode == "RGBA" else None)
            d.text((x0, y0 + cel + 5), f"{nome}_{var}", fill=(235, 225, 205), font=f1)
            cx = x0
            for cor in cores:
                d.rectangle([cx, y0 + cel + 26, cx + 28, y0 + cel + 52], fill=_hexrgb(cor), outline=(70, 62, 54))
                cx += 34
    sheet.save(arq)


COMPARA = [("predios", "azulejo", "azul"), ("predios", "lambe_lambe", "amarelo_rosa"),
           ("armas", "aco_damasco", "aco"), ("armas", "ferrugem_tinta", "oliva"),
           ("personagens", "flanela_xadrez", "vermelho"), ("personagens", "couro_rachado", "marrom")]


def comparacao(imgs, arq):
    marg, cel = 18, 256
    W = marg + 2 * (2 * cel + 2 * marg)
    topo = 70
    H = topo + 3 * (cel + 40 + marg) + marg
    sheet = Image.new("RGB", (W, H), (32, 28, 24))
    d = ImageDraw.Draw(sheet)
    ft, f1 = TP.fonte(22, True), TP.fonte(13, True)
    d.text((marg, 12), "PIXEL x DESENHO — mesmas cores, mesmo uso (2x2 cada)", fill=(230, 210, 170), font=ft)
    d.text((marg, 42), "esquerda: proposta em pixel (ampliada sem suavizar até 128)   direita: versão desenho",
           fill=(160, 150, 130), font=TP.fonte(12))
    for i, (g, n, v) in enumerate(COMPARA):
        col, lin = i % 2, i // 2
        x0 = marg + col * (2 * cel + 2 * marg)
        y0 = topo + lin * (cel + 40 + marg)
        px = Image.open(os.path.join(PROPOSTAS, f"{g}_{n}_{v}.png")).convert("RGBA").resize((U, U), Image.NEAREST)
        de = imgs[(g, n, v)].convert("RGBA")
        for a in range(2):
            for b in range(2):
                sheet.paste(px, (x0 + a * U // 1, y0 + b * U), px)
                sheet.paste(de, (x0 + cel + 6 + a * U, y0 + b * U), de)
        d.text((x0, y0 + cel + 6), f"{n}_{v}  —  pixel  |  desenho", fill=(235, 225, 205), font=f1)
    sheet.save(arq)


def cores_pixel():
    txt = open(os.path.join(PROPOSTAS, "CORES.md"), encoding="utf-8").read()
    return {h.lower() for h in re.findall(r"#[0-9a-fA-F]{6}", txt)}


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    so = set(sys.argv[1:])
    pix_rgb = np.array([_hexrgb(h) for h in sorted(cores_pixel())], float)
    md = ["# Texturas em formato de DESENHO — cores", "",
          "Gerado por `ferramentas/texturas_desenho.py`. **Só propostas: nada disto está aplicado no jogo.**",
          "Mesmas 30 texturas e mesmas 3 variações das propostas em pixel (`texturas/propostas/`), redesenhadas",
          "como ilustração (aguada + caneta + hachura), 128x128. Cada linha lista as cores principais extraídas da",
          "imagem final (tons parecidos agrupados), da mais escura para a mais clara, com a fração aproximada da área.",
          ""]
    novas, imgs, total = {}, {}, 0
    for grupo, texs in TP.GRUPOS.items():
        md += ["## " + TP.TITULOS[grupo], ""]
        linhas = []
        for nome, _f, uso, vars_ in texs:
            if so and nome not in so:
                continue
            md += [f"### {nome}", f"Uso sugerido: {uso}.", ""]
            vs = []
            for var, cs in vars_:
                img = render(nome, cs)
                img.save(os.path.join(SAIDA, f"{grupo}_{nome}_{var}.png"))
                imgs[(grupo, nome, var)] = img
                total += 1
                cores, frac = cores_principais(img)
                vs.append((var, img, cores))
                md.append(f"- **{var}**: " + " ".join(f"`{c}` ({p * 100:.0f}%)" for c, p in zip(cores, frac)))
                for c in cores:
                    if np.min(np.linalg.norm(pix_rgb - np.array(_hexrgb(c)), axis=1)) > 12:
                        novas.setdefault(c, []).append(f"{nome}_{var}")
                print("ok", grupo, nome, var, flush=True)
            md.append("")
            linhas.append((nome, vs))
        if linhas and not so:
            folha("DESENHO — " + TP.TITULOS[grupo] + " (propostas, não aplicadas)", linhas,
                  os.path.join(SAIDA, grupo + ".png"))
    if not so:
        comparacao(imgs, os.path.join(SAIDA, "comparacao.png"))
        md += ["## Cores que não estavam no CORES.md das propostas em pixel", "",
               "Critério: cor principal cuja distância (RGB) para TODAS as cores do `texturas/propostas/CORES.md`",
               "passa de 12 — tons novos de verdade (misturas da aguada, tinta escurecida dos contornos, grão do",
               f"papel), não só arredondamento. {len(novas)} cores, da mais escura para a mais clara:", ""]
        for c in sorted(novas, key=lambda h: lum(np.array(_hexrgb(h)) / 255)):
            onde = novas[c]
            md.append(f"- `{c}` — " + ", ".join(onde[:4]) + (f" (+{len(onde) - 4})" if len(onde) > 4 else ""))
        md.append("")
        open(os.path.join(SAIDA, "CORES.md"), "w", encoding="utf-8").write("\n".join(md))
    print("ok:", total, "imagens,", len(novas), "cores novas")
