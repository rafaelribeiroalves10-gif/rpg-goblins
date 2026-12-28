#!/usr/bin/env python3
"""Esculpe o herói de olhos verdes e grava heroi.glb (malha + esqueleto + animações).
Requer: pip install numpy scikit-image fast-simplification
Uso:    python3 gerar_modelo.py
Metros, Y para cima, olhando para +Z. "E" = esquerda do personagem (+X), "D" = direita (-X)."""
import json, multiprocessing, os, pathlib, struct, sys
import numpy as np
from skimage.measure import marching_cubes
import fast_simplification

V = lambda *a: np.array(a, float)
rnd = np.random.default_rng(7)

# ───────────── campos de distância ─────────────
def smin(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def smax(a, b, k): return -smin(-a, -b, k)
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def elip(p, c, r):
    q = p - c; k0 = np.linalg.norm(q / r, axis=1); k1 = np.linalg.norm(q / (r * r), axis=1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-9)
def cone(p, a, b, ra, rb, esc=None):
    """cápsula afilada; esc achata os eixos"""
    if esc is not None: p, a, b = p / esc, a / esc, b / esc
    ab = b - a; t = np.clip((p - a) @ ab / (ab @ ab), 0, 1)
    d = np.linalg.norm(p - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)
    return d * (min(esc) if esc is not None else 1)
def caixa(p, c, h, r, M=None):
    q = p - c
    if M is not None: q = q @ M.T
    q = np.abs(q) - (h - r); return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r
def poli(x, y, P):
    P = np.array(P, float); d = np.full(len(x), 1e9); s = np.ones(len(x)); n = len(P)
    for i in range(n):
        a, b = P[i], P[i - 1]; e = b - a; wx, wy = x - a[0], y - a[1]
        t = np.clip((wx * e[0] + wy * e[1]) / (e @ e), 0, 1); d = np.minimum(d, (wx - e[0] * t) ** 2 + (wy - e[1] * t) ** 2)
        c1, c2, c3 = y >= a[1], y < b[1], e[0] * wy > e[1] * wx
        s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
    return s * np.sqrt(d)
def ruido(p, f, sem=0):
    r = np.random.default_rng(100 + sem); o = 0
    for i in range(5):
        k = r.normal(size=3); k *= f * (.6 + .3 * i) / np.linalg.norm(k); o = o + np.sin(p @ k + r.uniform(0, 6.28)) / 5
    return o
def dobra(f): return (1 - np.abs(np.sin(f))) ** 1.6      # crista fina, vale largo
esp = lambda p: np.column_stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]])

# ───────────── juntas ─────────────
J = {'quadril': V(0, .98, 0), 'coluna': V(0, 1.10, 0), 'peito': V(0, 1.27, -.01), 'pescoco': V(0, 1.50, -.02), 'cabeca': V(0, 1.625, -.005)}
PAI = {'quadril': None, 'coluna': 'quadril', 'peito': 'coluna', 'pescoco': 'peito', 'cabeca': 'pescoco'}
for L, s in (('E', 1), ('D', -1)):
    for n, v, pai in (('ombro', V(.05, 1.47, -.01), 'peito'), ('braco', V(.212, 1.445, -.01), 'ombro'), ('antebraco', V(.283, 1.175, -.015), 'braco'),
                      ('mao', V(.325, .925, .035), 'antebraco'), ('dedos', V(.333, .838, .046), 'mao'), ('coxa', V(.098, .93, 0), 'quadril'),
                      ('canela', V(.118, .515, .012), 'coxa'), ('pe', V(.128, .10, -.02), 'canela')):
        J[n + L] = v * V(s, 1, 1); PAI[n + L] = 'quadril' if pai == 'quadril' else pai if pai == 'peito' else pai + L
J['jaqueta'] = V(0, .96, -.13); PAI['jaqueta'] = 'quadril'
J['mangaD'] = V(-.03, .97, .17); PAI['mangaD'] = 'quadril'
J['mangaE'] = V(.05, .97, .165); PAI['mangaE'] = 'quadril'
OS = list(J); IX = {n: i for i, n in enumerate(OS)}

# ───────────── partes ─────────────
def cabeca(p):
    q = esp(p)
    d = elip(p, V(0, 1.735, -.012), V(.079, .095, .098))
    d = smin(d, elip(p, V(0, 1.665, .022), V(.060, .078, .070)), .035)
    d = smin(d, elip(p, V(0, 1.612, .056), V(.027, .020, .026)), .03)               # queixo
    d = smin(d, cone(q, V(.060, 1.655, -.005), V(.024, 1.607, .055), .016, .014), .025)  # maxilar
    d = smin(d, cone(q, V(.012, 1.708, .078), V(.052, 1.712, .060), .010, .009), .014)  # sobrancelha
    d = smin(d, cone(p, V(0, 1.700, .080), V(0, 1.664, .090), .008, .0105), .018)     # nariz
    d = smin(d, cone(q, V(.0, 1.632, .083), V(.018, 1.630, .076), .007, .004), .009)  # boca
    d = smax(d, -elip(q, V(.036, 1.690, .098), V(.022, .012, .016)), .014)            # órbita
    o = smax(elip(q, V(.084, 1.690, -.010), V(.012, .034, .021)), -elip(q, V(.096, 1.692, -.004), V(.010, .022, .012)), .006)
    d = smin(d, o, .008)
    n = cone(p, V(0, 1.44, -.025), V(0, 1.65, -.012), .067, .053)
    n = smin(n, cone(q, V(.022, 1.47, .035), V(.058, 1.645, -.02), .014, .016), .025)
    return smin(d, n, .03)

def torso(p):
    q = esp(p)
    d = elip(p, V(0, 1.30, -.012), V(.172, .215, .115))
    d = smin(d, elip(q, V(.125, 1.275, -.035), V(.078, .165, .082)), .05)             # dorsais
    d = smin(d, elip(q, V(.088, 1.362, .055), V(.100, .078, .060)), .03)              # peitoral
    d = smin(d, cone(q, V(.035, 1.500, -.03), V(.205, 1.462, -.012), .056, .054), .045)  # trapézio
    d = smin(d, elip(p, V(0, 1.07, -.002), V(.142, .20, .100)), .07)                  # cintura
    d = smin(d, elip(q, V(.034, 1.12, .072), V(.034, .11, .034)), .03)                # abdômen
    return smin(d, cone(p, V(0, 1.42, -.050), V(0, 1.485, -.040), .078, .070), .04)     # nuca da camisa
def manga(q, corte=True):
    d = elip(q, V(.222, 1.425, -.010), V(.073, .088, .074))
    d = smin(d, cone(q, V(.222, 1.42, -.01), V(.270, 1.235, -.012), .066, .0655), .03)
    ax = V(.071, -.27, -.005); ax /= np.linalg.norm(ax); t = (q - V(.2685, 1.235, -.012)) @ ax
    return (smax(d, t, .008) if corte else d), t
def camisa(p):
    q = esp(p); m, _ = manga(q); d = smin(torso(p), m, .035)
    y, x, z = p[:, 1], p[:, 0], p[:, 2]
    d = d - .0045 * dobra(y * 42 + 5 * np.abs(x) * 3 + 1.2 * ruido(p, 16, 1)) * ss(1.24, 1.10, y) * ss(.21, .16, q[:, 0])
    d = d - .004 * dobra(y * 36 - q[:, 0] * 55 + ruido(p, 18, 2)) * ss(.13, .19, q[:, 0]) * ss(1.44, 1.36, y)
    gola, plano = np.sqrt((x / 1.04) ** 2 + (z + .024) ** 2), y - 1.508 + np.where(z > -.02, .42, .16) * (z + .02)
    d = smax(d, -np.maximum(gola - .073, -plano - .012), .006)
    return np.maximum(d, .96 - y)

def dedo(q, a, d, n, comp, r, curva):
    o = 1e9; ang = curva[0]; pa = a; ls = (comp * .46, comp * .31, comp * .23)
    for i, l in enumerate(ls):
        if i: ang += curva[i]
        b = pa + l * (np.cos(ang) * d + np.sin(ang) * n); o = np.minimum(o, cone(q, pa, b, r * (1 - .09 * i), r * (.93 - .11 * i))) if i == 0 else smin(o, cone(q, pa, b, r * (1 - .09 * i), r * (.93 - .11 * i)), .004); pa = b
    return o
MD = V(.06, -1, .10); MD /= np.linalg.norm(MD)                       # eixo da mão
MN = V(-1, -.06, -.32); MN -= MD * (MN @ MD); MN /= np.linalg.norm(MN)  # normal da palma (para a coxa)
MF = np.cross(MD, MN); MF *= np.sign(MF[2])                           # lado do polegar
def braco(p):
    q = esp(p); O, C, P = V(.215, 1.43, -.01), J['antebracoE'], J['maoE']
    d = cone(q, O, C, .054, .040)
    d = smin(d, elip(q, V(.246, 1.29, .018), V(.036, .078, .036)), .03)               # bíceps
    d = smin(d, elip(q, V(.258, 1.30, -.036), V(.036, .085, .034)), .03)              # tríceps
    d = smin(d, cone(q, C, P, .040, .0245), .02)
    d = smin(d, elip(q, V(.305, 1.105, .006), V(.036, .082, .039)), .03)              # antebraço
    d = smin(d, elip(q, V(.280, 1.10, .010), V(.029, .075, .034)), .025)
    d = smin(d, cone(q, V(.322, 1.05, .040), V(.334, .94, .052), .012, .010), .02)    # tendão
    pc = P + MD * .046; Mr = np.array([MD, MN, MF])
    d = smin(d, caixa(q, pc, V(.046, .0155, .040), .014, Mr), .022)
    d = smin(d, elip((q - pc) @ Mr.T, V(-.012, .010, .020), V(.032, .015, .018)), .014)
    for f, comp, r, cu in ((.031, .072, .0092, (.18, .40, .30)), (.0105, .080, .0095, (.30, .50, .36)), (-.0105, .074, .0090, (.40, .56, .40)), (-.030, .059, .0080, (.48, .60, .42))):
        a = P + MD * (.088 - abs(f - .008) * .18) + MF * f; d = smin(d, dedo(q, a, MD + MF * f * 2.2, MN, comp, r, cu), .006)
    a = P + MD * .022 + MF * .030 + MN * .006
    d = smin(d, dedo(q, a, (MD * .90 + MF * .40) / .985, MN, .088, .0112, (.32, .22, .20)), .012)
    m, t = manga(q, False); d = np.where(t < .012, np.maximum(d, m + .009 * ss(.012, -.004, t)), d); d = np.maximum(d, -.035 - t)   # não fura a manga
    return np.maximum(d, q[:, 1] - 1.42)

def calca(p):
    x, y, z = p.T; q = esp(p); ld = x > 0; d0 = None
    H, K, A = V(.098, .92, 0), V(.120, .515, .018), V(.131, .10, -.026)
    perna = smin(cone(q, H, K, .112, .092), cone(q, K, A, .094, .093), .04)
    # as duas pernas são distâncias separadas: a união é real, com vão entre elas
    outra = smin(cone(q * V(-1, 1, 1), H, K, .112, .092), cone(q * V(-1, 1, 1), K, A, .094, .093), .04)
    d = smin(perna, outra, .012); quad = elip(p, V(0, .955, -.004), V(.168, .135, .128)); d = smin(d, quad, .05)
    d = smin(d, elip(q, V(.075, .90, -.075), V(.085, .09, .06)), .05)
    cx = np.interp(y, [.1, .515, .92], [.131, .120, .098]); th = np.arctan2(q[:, 0] - cx, z); s = np.where(ld, 0., 2.1)
    f1 = dobra(y * 34 + 1.5 * np.sin(th * 1 + .7 + s) + .8 * np.sin(th * 2 + s) + .8 * ruido(p, 14, 3)) * ss(.36, .16, y)
    f2 = dobra(y * 26 + 1.9 * np.sin(th + 2.2 + s) + 1.0 * ruido(p, 12, 4)) * ss(.30, .46, y) * ss(.68, .54, y) * .8
    f3 = dobra(y * 24 - q[:, 0] * 34 + 1.0 * ruido(p, 11, 5)) * ss(.62, .76, y) * ss(.94, .84, y) * ss(-.03, .05, z) * .55
    f4 = dobra(th * 1.6 + y * 7 + s + ruido(p, 9, 6)) * .32
    d = d - .0135 * (f1 + f2 + f3 + f4 * ss(.12, .3, y))
    fly = np.exp(-(x / .0035) ** 2) * ss(.80, .84, y) * (z > 0); d = d + .004 * fly          # costura
    barra = .060 + .078 * ss(-.02, .065, z) + .006 * np.sin(th * 3 + s)
    return smax(smax(d, barra - y, .008), y - 1.03, .01)

def pano(p, eixo, larg, esp_, sem):
    """manga pendurada: tubo achatado seguindo uma polilinha"""
    d = np.full(len(p), 1e9)
    for i in range(len(eixo) - 1):
        d = smin(d, cone(p, V(*eixo[i]), V(*eixo[i + 1]), larg[i], larg[i + 1], V(1, 1, esp_)), .012)
    return d
def jaq_faixa(p):
    x, y, z = p.T; th = np.arctan2(x, z); R = 1 / np.sqrt((np.sin(th) / .182) ** 2 + (np.cos(th) / .142) ** 2)
    r = np.hypot(x, z); yc = .985 + .020 * np.cos(th * 1) + .006 * np.sin(th * 3); g = .046 - .010 * ss(-.2, 1, np.cos(th))
    u, v = r - R, (y - yc) / 1.5; d = np.hypot(u, v) - g * .72
    d = d - .008 * dobra((y - yc) * 55 + np.sin(th) * 2.6 * np.sign(x) + ruido(p, 10, 8))
    nó = elip(p, V(.012, 1.002, .166), V(.046, .040, .034)); nó = nó - .008 * dobra((x - .012) * 60 + (y - 1) * 34)
    nó = smin(nó, cone(p, V(-.035, .985, .160), V(.05, 1.022, .168), .018, .022), .012)
    return smin(d, nó, .012)
EIXD = [(-.004, .995, .168), (-.034, .94, .168), (-.055, .80, .158), (-.066, .66, .150), (-.070, .555, .146)]
EIXE = [(.030, .995, .166), (.085, .93, .158), (.128, .84, .148), (.150, .74, .143), (.160, .665, .140)]
def jaq_manga(p, E, L, sem, fim):
    d = pano(p, E, L, .42, sem); y = p[:, 1]
    cx = np.interp(y, [e[1] for e in E[::-1]], [e[0] for e in E[::-1]])
    d = d - .0052 * dobra((p[:, 0] - cx) * 58 + 1.1 * np.sin(y * 8 + sem) + .3 * ruido(p, 7, sem)) * ss(.040, .024, np.abs(p[:, 0] - cx)) * ss(fim + .04, fim + .09, y)
    d = d + .005 * np.exp(-((y - fim - .040) / .0035) ** 2)                                  # punho
    return smax(d, fim - y + .08 * (p[:, 0] - cx), .006)
def jaq_costas(p):
    x, y, z = p.T; th = np.arctan2(np.abs(x), z); t = np.clip((1.0 - y) / .5, 0, 1)
    a, b = .200 + .048 * t ** .8, .162 + .040 * t ** .9
    R = 1 / np.sqrt((np.sin(th) / a) ** 2 + (np.cos(th) / b) ** 2)
    R = R + (.004 + .017 * t) * np.sin(np.arctan2(x, z) * 9 + 2.0 * t + 1.2 * ruido(p, 6, 11)) * ss(.6, 1.4, th) + .006 * ruido(p, 24, 12)
    d = np.abs(np.hypot(x, z) - R) - (.0085 + .004 * (1 - t))
    lim = np.interp(t, [0, .12, .35, .7, 1], [.45, .85, 1.22, 1.42, 1.55]) + .07 * np.sin(y * 24 + np.sign(x))
    d = smax(d, (lim - th) * R, .010)
    barra = .530 - .035 * ss(2.3, 1.5, th) + .012 * np.sin(np.arctan2(x, z) * 5 + 1)
    d = d + .0035 * np.exp(-((y - barra - .035) / .0035) ** 2)
    return smax(smax(d, barra - y, .008), y - 1.0, .01) * .85

def pe_local(p):
    q = esp(p) - V(.128, 0, -.02); c, s = np.cos(.12), np.sin(.12)
    return np.column_stack([q[:, 0] * c - q[:, 2] * s, q[:, 1], q[:, 0] * s + q[:, 2] * c])
def contorno_sola(x, z, f=0):
    w = np.interp(z, [-.09, -.04, .03, .10, .15, .20], [.036, .041, .043, .053, .052, .034]); cx = np.interp(z, [-.09, .05, .2], [0, .001, -.004])
    e1 = np.hypot((x - cx) / .040, (z + .062) / .042); e2 = np.hypot((x - cx) / .054, (z - .135) / .070)
    meio = np.maximum(np.abs(x - cx) - w, np.maximum(-.062 - z, z - .135))
    return smin(smin((e1 - 1) * .040, (e2 - 1) * .055, .006), meio, .012) - f
def sola(p):
    x, y, z = pe_local(p).T; sobe = .016 * ss(.12, .21, z); d2 = contorno_sola(x, z, .007)
    th = np.arctan2(x, z - .04); dente = ss(-.1, .35, np.sin(z * 175 + np.sign(x) * .6)) * .007 * ss(.026, .020, y - sobe)
    return smax(d2 + dente, np.abs(y - sobe - .021) - .021, .008)
def cabedal(p):
    P = pe_local(p); x, y, z = P.T; Q = np.column_stack([np.abs(x), y, z])
    d = elip(P, V(0, .045, .128), V(.054, .050, .078))
    d = smin(d, elip(P, V(0, .062, .035), V(.047, .062, .105)), .03)
    d = smin(d, elip(P, V(0, .075, -.045), V(.040, .078, .050)), .03)
    d = smin(d, cone(P, V(0, .10, -.02), V(0, .135, -.024), .044, .042), .02)
    bico = np.hypot(x / .049, (z - .150) / .062) - 1; d = d + .0035 * np.exp(-(bico / .07) ** 2) * (y > .04)
    lado = z - .035 - .9 * (y - .05); d = d + .0028 * np.exp(-((lado + .055) / .0028) ** 2) * (np.abs(x) > .02)
    d = smin(d, cone(Q, V(0, .117, .045), V(0, .083, .100), .016, .015, V(1.35, 1, 1)), .012)    # língua
    return smax(d, .034 - y, .005)
def cadarco(p):
    P = pe_local(p); Q = np.column_stack([np.abs(P[:, 0]), P[:, 1], P[:, 2]]); d = np.full(len(p), 1e9)
    for i in range(4):
        yl, zl = (.1285, .1235, .1160, .1060)[i], .068 + .0155 * i; a = V(0, yl, zl); b = V(.031, yl - .017, zl - .009); d = np.minimum(d, cone(Q, a, b, .0042, .0042))
    for s in (-1, 1):
        d = np.minimum(d, cone(P, V(0, .1315, .070), V(s * .026, .130, .082), .0036, .0036)); d = np.minimum(d, cone(P, V(s * .026, .130, .082), V(s * .036, .108, .090), .0036, .0030))
    return d

# cabelo: calota + mechas curvas
MECHAS = []
def montar_mechas():
    C, Rr = V(0, 1.746, -.014), V(.086, .105, .105)
    def mecha(az, el, dirc, comp, r, cai, vira):
        n = V(np.sin(az) * np.cos(el), np.sin(el), np.cos(az) * np.cos(el)); p = C + n * Rr * .97; v = V(*dirc) - n * (V(*dirc) @ n) * .75 + n * .30; v /= np.linalg.norm(v)
        P = [p]
        for i in range(5):
            f = i / 4; p = p + v * comp / 5; P.append(p); v = v + V(0, -cai * (1 - f), 0) * .5 + (n * .7 + V(0, .75, 0)) * vira * f ** 2; v /= np.linalg.norm(v)
        MECHAS.append((np.array(P), r))
    U = rnd.uniform
    for i in range(44):                                            # topo, saindo do redemoinho
        az = i * 2.39996 + U(-.12, .12); el = .62 + .85 * ((i * .618) % 1); mecha(az, el, (np.sin(az + .35), .1, np.cos(az + .35)), U(.070, .105), U(.010, .0145), U(.40, .75), U(.0, .55))
    for i in range(42):                                            # laterais e nuca
        az = .75 + ((i * .618) % 1) * (6.283 - 1.5) + U(-.08, .08); mecha(az, U(-.22, .6), (np.sin(az) * .55, -.6, np.cos(az) * .55), U(.060, .092), U(.009, .0135), U(.2, .5), U(.1, 1.0))
    for i in range(17):                                            # franja
        az = -.95 + i / 16 * 1.9 + U(-.05, .05); mecha(az, U(.55, .72), (np.sin(az) * .8 - .25, -.35, .7), U(.068, .096), U(.0085, .0125), U(.75, 1.0), U(0, .25))
    for i in range(24):                                            # topo caindo para a frente
        az = -1.15 + ((i * .618) % 1) * 2.3; mecha(az, .85 + .65 * (i / 23), (np.sin(az) * .9 - .15, .1, .8), U(.075, .105), U(.0095, .0135), U(.5, .8), U(.05, .6))
    for az, el, dr, c, r, ca, vi in ((1.45, .25, (1, -.25, .1), .085, .010, .3, 1.9), (-1.45, .22, (-1, -.3, .1), .090, .010, .3, 1.9), (1.3, .75, (1, .15, .2), .090, .011, .3, 1.7),
            (-1.4, .62, (-1, .1, .1), .085, .010, .4, 1.6), (.8, 1.0, (.9, .3, 0), .085, .010, .3, 1.0), (-.2, 1.3, (.5, .4, .1), .060, .009, .4, .5), (2.4, .9, (.6, .5, -.8), .08, .011, .3, 1.4), (-2.3, .7, (-.7, .3, -.8), .085, .011, .3, 1.5),
            (1.62, -.02, (.7, -.7, .2), .075, .009, .2, 1.8), (-1.62, -.02, (-.7, -.7, .2), .080, .009, .2, 1.8)): mecha(az, el, dr, c, r, ca, vi)
montar_mechas()
def dist_mecha(s, P, r):
    R = [r * .8, r, r * .92, r * .70, r * .42, .0014]; dm = np.full(len(s), 1e9)
    for i in range(5): dm = np.minimum(dm, cone(s, P[i], P[i + 1], R[i], R[i + 1]))
    return dm
def cabelo(p):
    cal = elip(p, V(0, 1.750, -.018), V(.090, .108, .109))
    linha = np.interp(p[:, 2], [-.11, -.02, .02, .06, .09], [1.640, 1.685, 1.705, 1.745, 1.765]); d = smax(cal, linha - p[:, 1], .012)
    for P, r in MECHAS:
        lo, hi = P.min(0) - .05, P.max(0) + .05; m = np.all((p > lo) & (p < hi), 1)
        if not m.any(): continue
        s = p[m]; dm = np.full(len(s), 1e9); R = [r * .8, r, r * .92, r * .70, r * .42, .0014]
        for i in range(5): dm = np.minimum(dm, cone(s, P[i], P[i + 1], R[i], R[i + 1]))
        d[m] = smin(d[m], dm, .0035)
    return d

# emblema do peito: traçado direto do desenho (pixels do recorte -> metros)
def px(L, esc=.29 / 620, cx=377, cy=262): return [((X - cx) * esc, 1.362 - (Y - cy) * esc) for X, Y in L]
EMB = [px([(177, 66), (369, 158), (376, 378), (330, 350), (302, 204), (192, 141), (146, 196), (236, 334), (238, 388), (66, 188)]), px([(141, 292), (237, 398), (242, 458), (136, 354)])]
def emblema(p):
    x, y, z = p.T; X = -np.abs(x) ; d2 = np.minimum(poli(X, y, EMB[0]), poli(X, y, EMB[1]))
    d2 = np.maximum(d2, .0022 - np.abs(x)); return np.maximum(np.maximum(d2, np.abs(torso(p) - .002) - .0035), -z)
def olhos(p):
    q = esp(p); P = [(.020, 1.6845), (.030, 1.6795), (.045, 1.6825), (.0615, 1.6945), (.048, 1.6965), (.031, 1.6920)]
    d2 = poli(q[:, 0], q[:, 1], P); return np.maximum(np.maximum(d2, np.abs(cabeca(p) - .001) - .0038), -p[:, 2])

# ───────────── cores ─────────────
hexc = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255
mix = lambda a, b, t: a + (b - a) * np.asarray(t)[:, None]
def tinta(sdf, p, n, e): return np.clip(1 - sdf(p + n * e) / e, 0, 1)          # vale côncavo = traço de nanquim
def c_cabelo(p, n, t):
    M = np.array([dist_mecha(p, P, r) for P, r in MECHAS]); D = np.partition(M, 1, axis=0); tom = np.random.default_rng(3).uniform(0, 1, len(MECHAS))[np.argmin(M, axis=0)]
    b = mix(hexc('#0b0c0e'), hexc('#2b3033'), ss(.35, 1, tom) * ss(-.3, .8, n[:, 1])); return mix(b, hexc('#020202'), np.maximum(ss(.16, .42, t), ss(.0016, .0004, D[1] - D[0]) * .9 * (FATOR == 1)))
def c_cabeca(p, n, t):
    b = mix(hexc('#070808'), hexc('#0b0c0c'), ss(1.5, 1.6, p[:, 1])); g = np.exp(-(((np.abs(p[:, 0]) - .041) / .026) ** 2 + ((p[:, 1] - 1.688) / .017) ** 2)) * (p[:, 2] > .03); return mix(b, hexc('#2f8a35'), g * .75)
def c_camisa(p, n, t):
    q = esp(p); lim = 1.205 - 2.2 * (q[:, 0] - .02) ** 2 + .006 * np.sin(p[:, 0] * 60); b = mix(hexc('#0b0c0e'), hexc('#332e2a'), ss(lim + .004, lim - .004, p[:, 1])); return mix(b, hexc('#060606'), ss(.12, .4, t))
def c_braco(p, n, t):
    b = mix(hexc('#c08d75'), hexc('#8d5f50'), ss(.1, -.7, n[:, 2]) * .75); b = mix(b, hexc('#d6a78d'), ss(.4, 1, n[:, 2]) * .55); b = mix(b, hexc('#8a5a4c'), ss(.15, .30, t))
    v = ss(.955, .995, np.sin(p[:, 1] * 30 + np.abs(p[:, 0]) * 95 + 2.4 * ruido(p, 17, 31))) * ss(.95, 1.0, p[:, 1]) * ss(1.24, 1.18, p[:, 1]) * .55; b = mix(b, hexc('#4a2c26'), v); return mix(b, hexc('#1d1110'), ss(.36, .62, t))
def c_calca(p, n, t):
    b = mix(hexc('#3b3a4c'), hexc('#4a485c'), .5 + .5 * ruido(p, 9, 41)); b = mix(b, hexc('#2a2938'), ss(.1, .8, -n[:, 2]) * .6); b = mix(b, hexc('#5a546c'), ss(.6, 1, np.abs(n[:, 0])) * .35); b = mix(b, hexc('#20202c'), ss(.12, .30, t)); return mix(b, hexc('#09090d'), ss(.30, .50, t))
def c_jaq(p, n, t):
    b = mix(hexc('#2c2d29'), hexc('#44463f'), ss(-.2, .8, ruido(p, 26, 51))); return mix(b, hexc('#090a09'), ss(.14, .42, t))
def c_manga(p, n, t): b = c_jaq(p, n, t); return mix(b, hexc('#62645d'), ss(.35, .9, n[:, 2]) * ss(-.3, .5, ruido(p * V(1, .12, 1), 70, 52)) * .6 * (1 - ss(.1, .3, t)))
def c_tenis(p, n, t):
    P = pe_local(p); b = mix(hexc('#efedea'), hexc('#a9a6ab'), ss(.03, -.01, P[:, 2] - .035 - .9 * (P[:, 1] - .05)) * .75); b = mix(b, hexc('#8f8c92'), ss(-.05, -.6, n[:, 1]) * .8); return mix(b, hexc('#17161a'), ss(.22, .42, t))
def c_sola(p, n, t): return mix(mix(hexc('#e6e3df'), hexc('#77747a'), ss(-.2, -.8, n[:, 1])), hexc('#17161a'), ss(.16, .4, t))
cor1 = lambda h: (lambda p, n, t: np.tile(hexc(h), (len(p), 1)))

# ───────────── pesos do esqueleto ─────────────
def zera(p): return np.zeros((len(p), len(OS)))
def cadeia(p, W, nomes, larg, base=1.):
    """distribui peso ao longo de uma cadeia de juntas com transição suave em cada uma"""
    resto = np.ones(len(p)) * base
    for i, n in enumerate(nomes):
        if i + 1 < len(nomes):
            a, b = J[n], J[nomes[i + 1]]; dr = b - a
            if i + 2 < len(nomes): dr = dr / np.linalg.norm(dr) + (J[nomes[i + 2]] - b) / np.linalg.norm(J[nomes[i + 2]] - b)
            dr = dr / np.linalg.norm(dr); s = ss(-larg[i], larg[i], (p - b) @ dr)
        else: s = 0
        W[:, IX[n]] += resto * (1 - s); resto = resto * s
    return W
def w_tronco(p, bracos=True):
    W = zera(p); y = p[:, 1]; a, b, c = ss(1.02, 1.14, y), ss(1.17, 1.32, y), ss(1.47, 1.56, y) * ss(.12, .07, np.abs(p[:, 0]))
    W[:, IX['quadril']] = 1 - a; W[:, IX['coluna']] = a * (1 - b); W[:, IX['peito']] = b * (1 - c); W[:, IX['pescoco']] = c
    if bracos:
        q = esp(p); so = ss(-.015, .020, torso(q) - manga(q, False)[0])                 # só o que é manga segue o braço
        for L, s in (('E', 1), ('D', -1)):
            m = ss(-.045, .055, (p - J['braco' + L]) @ (V(s * .80, -.60, 0))) * ss(.13, .19, s * p[:, 0]) * so; o = ss(.05, .17, s * p[:, 0]) * ss(1.36, 1.46, y) * .6 * (1 - m)
            W = W * (1 - m - o)[:, None]; W[:, IX['braco' + L]] += m; W[:, IX['ombro' + L]] += o
    return W
def w_braco(p):
    W = zera(p)
    for L, s in (('E', 1), ('D', -1)): m = p[:, 0] * s > 0; W[m] = cadeia(p[m], zera(p[m]), ['braco' + L, 'antebraco' + L, 'mao' + L, 'dedos' + L], [.035, .03, .014])
    return W
def w_perna(p, pe=True):
    W = zera(p); e = ss(-.025, .025, p[:, 0])
    for L, s, k in (('E', 1, e), ('D', -1, 1 - e)):
        m = ss(-.075, .075, (p - J['coxa' + L]) @ V(s * .15, -.985, 0)) * k; cadeia(p, W, ['coxa' + L, 'canela' + L, 'pe' + L] if pe else ['coxa' + L, 'canela' + L], [.07, .05], m)
    W[:, IX['quadril']] += 1 - W.sum(1); return W
def w_cabeca(p):
    W = zera(p); a, b = ss(1.46, 1.54, p[:, 1]), ss(1.58, 1.66, p[:, 1] + .3 * np.maximum(p[:, 2], 0)); W[:, IX['peito']] = 1 - a; W[:, IX['pescoco']] = a * (1 - b); W[:, IX['cabeca']] = a * b; return W
def w_fixo(n): return lambda p: (lambda W: (W.__setitem__((slice(None), IX[n]), 1.), W)[1])(zera(p))
def w_pe(p): W = zera(p); W[p[:, 0] > 0, IX['peE']] = 1; W[p[:, 0] <= 0, IX['peD']] = 1; return W
def w_manga(n): return lambda p: (lambda s, W: (W.__setitem__((slice(None), IX[n]), s), W.__setitem__((slice(None), IX['quadril']), 1 - s), W)[2])(ss(.99, .90, p[:, 1]), zera(p))
def w_costas(p):
    W = zera(p); t = ss(.98, .78, p[:, 1]); lado = ss(.03, .20, np.abs(p[:, 0])) * ss(-.16, .02, p[:, 2]) * .8; e = p[:, 0] > 0
    W[:, IX['coxaE']] = t * lado * e; W[:, IX['coxaD']] = t * lado * ~e; W[:, IX['jaqueta']] = t * (1 - lado); W[:, IX['quadril']] = 1 - t; return W

CEN = V(0, 1.50, -.015); ESC, DESCE = 1.09, V(0, .020, 0)                          # cabeça um pouco maior e pescoço mais curto
def maior(f): return lambda p: f(CEN + (p + DESCE - CEN) / ESC) * ESC
def cor_m(f): return lambda p, n, t: f(CEN + (p + DESCE - CEN) / ESC, n, t)
# ───────────── nome, campo, caixa, passo, triângulos, cor, pesos, material, contorno ─────────────
PARTES = [
 ('cabeca', maior(cabeca), ((-.12, 1.40, -.15), (.12, 1.88, .15)), .0036, 11000, cor_m(c_cabeca), w_cabeca, 'sombra', .0022),
 ('cabelo', maior(cabelo), ((-.23, 1.57, -.23), (.23, 1.97, .20)), .0030, 40000, cor_m(c_cabelo), w_fixo('cabeca'), 'cabelo', .0016),
 ('olhos', maior(olhos), ((-.08, 1.655, .02), (.08, 1.715, .14)), .0011, 1600, cor1('#c8ffb8'), w_fixo('cabeca'), 'olhos', 0),
 ('camisa', camisa, ((-.35, .94, -.18), (.35, 1.63, .17)), .0055, 22000, c_camisa, w_tronco, 'tecido', .0035),
 ('emblema', emblema, ((-.16, 1.25, .02), (.16, 1.47, .15)), .0016, 5000, cor1('#93bd80'), w_tronco, 'emblema', 0),
 ('bracos', braco, ((-.40, .70, -.09), (.40, 1.44, .15)), .0033, 30000, c_braco, w_braco, 'pele', .0028),
 ('calca', calca, ((-.27, .03, -.18), (.27, 1.05, .18)), .0055, 40000, c_calca, lambda p: w_perna(p, False), 'tecido', .0042),
 ('jaqueta_faixa', jaq_faixa, ((-.26, .88, -.22), (.26, 1.08, .24)), .0040, 14000, c_jaq, w_fixo('quadril'), 'tecido', .0036),
 ('jaqueta_mangaD', lambda p: jaq_manga(p, EIXD, [.020, .034, .041, .043, .042], 1, .535), ((-.14, .50, .10), (.06, 1.03, .21)), .0036, 8000, c_manga, w_manga('mangaD'), 'tecido', .0036),
 ('jaqueta_mangaE', lambda p: jaq_manga(p, EIXE, [.020, .036, .043, .045, .044], 4, .650), ((-.02, .61, .08), (.23, 1.03, .21)), .0036, 7000, c_manga, w_manga('mangaE'), 'tecido', .0036),
 ('jaqueta_costas', jaq_costas, ((-.32, .46, -.28), (.32, 1.02, .20)), .0050, 24000, c_jaq, w_costas, 'tecido', .0040),
 ('tenis', cabedal, ((-.24, .02, -.14), (.24, .20, .23)), .0036, 14000, c_tenis, w_pe, 'tenis', .0034),
 ('solas', sola, ((-.24, -.01, -.14), (.24, .07, .23)), .0034, 12000, c_sola, w_pe, 'tenis', .0034),
 ('cadarcos', cadarco, ((-.22, .06, -.02), (.22, .16, .13)), .0022, 6000, cor1('#dcdad8'), w_pe, 'tenis', .0018),
]
MAT = {'sombra': (.62, None), 'cabelo': (.42, None), 'olhos': (.5, (.42, 1, .36)), 'tecido': (.92, None), 'emblema': (.7, (.05, .11, .04)), 'pele': (.72, None), 'tenis': (.6, None)}

def malha(f, cx, h, alvo):
    lo, hi = V(*cx[0]), V(*cx[1]); ax = [np.arange(lo[i], hi[i] + h, h) for i in range(3)]; n = [len(a) for a in ax]; vol = np.empty(n, np.float32)
    Y, Z = np.meshgrid(ax[1], ax[2], indexing='ij'); m = Y.size; bl = max(1, 400000 // m)
    for i in range(0, n[0], bl):
        X = ax[0][i:i + bl]; P = np.column_stack([np.repeat(X, m), np.tile(Y.ravel(), len(X)), np.tile(Z.ravel(), len(X))]); vol[i:i + bl] = f(P).reshape(len(X), n[1], n[2])
    v, t, _, _ = marching_cubes(vol, 0, spacing=(h, h, h)); v = v + lo
    if len(t) > alvo: v, t = fast_simplification.simplify(v.astype(np.float32), t.astype(np.int32), target_count=alvo, agg=3)
    v = v.astype(float); fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); e = 6e-4
    g = np.column_stack([f(v + e * np.eye(3)[i]) - f(v - e * np.eye(3)[i]) for i in range(3)]); g /= np.maximum(np.linalg.norm(g, axis=1), 1e-9)[:, None]
    if (fn * g[t[:, 0]]).sum() < 0: t = t[:, ::-1]; fn = -fn
    vn = np.zeros_like(v)
    for i in range(3): np.add.at(vn, t[:, i], fn)
    vn /= np.maximum(np.linalg.norm(vn, axis=1), 1e-12)[:, None]; ruim = ((g * vn).sum(1) < .6) & (np.linalg.norm(vn, axis=1) > .5); g[ruim] = vn[ruim]   # quinas vivas
    g[np.linalg.norm(g, axis=1) < .5] = V(0, 1, 0)
    return v, t.astype(np.uint32), g

FATOR = 1.
def fazer(i):
    nome, f, cx, h, alvo, fc, fw, mat, ct = PARTES[i]; v, t, n = malha(f, cx, h, int(max(min(alvo, 1500), alvo * FATOR))); return v, t, n, fc(v, n, tinta(f, v, n, .007)), np.maximum(fw(v), 0)

# ───────────── animação ─────────────
def rx(a): c, s = np.cos(a), np.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a): c, s = np.cos(a), np.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(a): c, s = np.cos(a), np.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def quat(M):
    w = np.sqrt(max(0, 1 + M[0, 0] + M[1, 1] + M[2, 2])) / 2
    if w > 1e-4: q = V(M[2, 1] - M[1, 2], M[0, 2] - M[2, 0], M[1, 0] - M[0, 1]) / (4 * w); return np.append(q, w)
    i = int(np.argmax(np.diag(M))); j, k = (i + 1) % 3, (i + 2) % 3; r = np.sqrt(1 + M[i, i] - M[j, j] - M[k, k]); q = np.zeros(4); q[i] = r / 2; q[j] = (M[j, i] + M[i, j]) / (2 * r); q[k] = (M[k, i] + M[i, k]) / (2 * r); q[3] = (M[k, j] - M[j, k]) / (2 * r); return q
def base(d, polo): d = d / np.linalg.norm(d); x = np.cross(polo, d); x /= np.linalg.norm(x); return np.column_stack([x, d, np.cross(x, d)])
def ik(R, L, Hq, Rq, alvo, abre=.10):
    s = 1 if L == 'E' else -1; h, k, a = J['coxa' + L], J['canela' + L], J['pe' + L]; Hw = Hq + Rq @ (h - J['quadril']); l1, l2 = np.linalg.norm(k - h), np.linalg.norm(a - k)
    d = alvo - Hw; D = np.linalg.norm(d); Dm = min(D, (l1 + l2) * .9985); u = d / D; polo = V(s * abre, 0, 1); polo = polo - u * (polo @ u); polo /= np.linalg.norm(polo)
    c = (l1 * l1 + Dm * Dm - l2 * l2) / (2 * l1 * Dm); kn = Hw + u * l1 * c + polo * l1 * np.sqrt(max(0, 1 - c * c)); an = Hw + u * Dm; z = V(0, 0, 1)
    R1 = base(kn - Hw, polo) @ base(k - h, z).T; R2 = base(an - kn, polo) @ base(a - k, z).T; R['coxa' + L] = Rq.T @ R1; R['canela' + L] = R1.T @ R2; return R2
def sola_no_chao(L, x, y, z, inc):
    """tornozelo e rotação do pé dado o ponto da sola; inc>0 levanta o calcanhar apoiando na ponta"""
    s = 1 if L == 'E' else -1; M = ry(s * .06) @ rx(inc); piv = V(0, 0, .12) if inc > 0 else V(0, 0, -.06); a0 = V(0, .10, 0); return V(s * x, y, z) + piv + M @ (a0 - piv), M
def quadro_andar(f, passo, apoio, desnivel, esc):
    """f em [0,1). desnivel = altura de cada degrau (0 = plano)."""
    R = {}; w = 2 * np.pi * f; Hq = V(.012 * np.sin(w), .955 - (.018 if not esc else .070) - .014 * np.cos(2 * w + (.5 if esc else 0)), 0 if not esc else .01); Rq = ry(.10 * np.cos(w)) @ rz(-.030 * np.sin(w)) @ rx(.02)
    for L, o in (('E', 0.), ('D', .5)):
        g = (f + o) % 1; z0, z1 = passo * apoio, -passo * apoio
        if g < apoio: k = g / apoio; z = z0 + (z1 - z0) * k; y = desnivel * (2 * apoio) * (k - .5) ; inc = (-.22 * (1 - ss(0, .18, k)) if not esc else .24 * (1 - ss(0, .2, k))) + .55 * ss(.62, 1, k)
        else:
            k = (g - apoio) / (1 - apoio); e = k * k * (3 - 2 * k); z = z1 + (z0 - z1) * e; ytop, ybot = desnivel * apoio, -desnivel * apoio
            y = ytop + (ybot - ytop) * ss(.30, 1, k) + (.075 if not esc else .055) * np.sin(np.pi * k) ** 1.2; inc = .55 * (1 - ss(0, .55, k)) + (-.22 if not esc else .24) * ss(.55, 1, k) + (.25 * np.sin(np.pi * k))
        alvo, Mp = sola_no_chao(L, .105, y, z, inc); R2 = ik(R, L, Hq, Rq, alvo); R['pe' + L] = R2.T @ Mp
    amp = .42 if not esc else .28
    for L, s, o in (('E', 1, np.pi), ('D', -1, 0)):
        b = np.cos(w + o); R['braco' + L] = rx(-amp * b) @ rz(s * .05); R['antebraco' + L] = rx(-.22 - .16 * b); R['mao' + L] = rx(-.05 + .08 * np.cos(w + o - .6)); R['ombro' + L] = ry(-s * .05 * b)
        R['dedos' + L] = np.eye(3)
    R['coluna'] = ry(-.09 * np.cos(w)) @ rz(.028 * np.sin(w)); R['peito'] = ry(-.10 * np.cos(w)) @ rx(.02); R['pescoco'] = ry(.05 * np.cos(w)); R['cabeca'] = ry(.04 * np.cos(w)) @ rx(.05 + .012 * np.cos(2 * w))
    R['jaqueta'] = rx(.10 + .10 * np.cos(2 * w - .8)) @ rz(.06 * np.sin(w - .7))
    for L in 'ED':
        c = R['coxa' + L]; sobe = -np.arctan2(c[2, 1], c[1, 1]); R['manga' + L] = rx(-max(.0, sobe) * .78 - .03 - .05 * (1 + np.sin(2 * w - 1))) @ rz(.05 * np.sin(w - .9))
    R['quadril'] = Rq; return R, Hq
def quadro_parado(f, poder=False):
    R = {}; w = 2 * np.pi * f; r = np.sin(w); Hq = V(.004 * np.sin(w), .962 + .0025 * r, 0); Rq = rz(.004 * r)
    k = 0.
    if poder: k = ss(0, .28, f) * ss(1, .80, f); tr = np.sin(w * 14) * .012 * k; Hq = Hq + V(0, -.055 * k, -.01 * k)
    for L, s in (('E', 1), ('D', -1)):
        a, M = sola_no_chao(L, .125 + (.06 if poder else 0), 0, .03 * s, 0); R2 = ik(R, L, Hq, Rq, a, .22); R['pe' + L] = R2.T @ M
        if poder:
            R['braco' + L] = rx(-.38 * k + tr) @ rz(s * (.02 + .50 * k)); R['antebraco' + L] = rx(-.12 - 1.05 * k) @ ry(-s * .25 * k); R['mao' + L] = rz(s * .10 * k) @ rx(-.20 * k); R['dedos' + L] = rz(-s * .55 * k + tr); R['ombro' + L] = rz(s * .10 * k)
        else: R['braco' + L] = rz(s * (.012 + .012 * r)); R['antebraco' + L] = rx(-.10 - .02 * r); R['mao' + L] = rx(.02 * r); R['dedos' + L] = rz(-s * .05 * r); R['ombro' + L] = rz(s * .014 * r)
    R['coluna'] = rx(.012 * r + .05 * k); R['peito'] = rx(-.018 * r - .16 * k); R['pescoco'] = rx(.01 * r); R['cabeca'] = rx(.05 + .01 * r + .10 * k) @ ry(0 if poder else .10 * np.sin(w))
    R['jaqueta'] = rx(.02 * r + .16 * k); R['mangaE'] = rx(-.02 - .02 * r - .22 * k); R['mangaD'] = rx(-.02 + .02 * r - .22 * k); R['quadril'] = Rq; return R, Hq
CLIPES = {'Escada': (1.5, 36, lambda f: quadro_andar(f, .32, .60, .17, True)), 'Andar': (1.15, 32, lambda f: quadro_andar(f, .36, .60, 0, False)),
          'Parado': (4., 32, quadro_parado), 'Poder': (3.6, 90, lambda f: quadro_parado(f, True))}

# ───────────── GLB ─────────────
def main(aqui=pathlib.Path(__file__).parent, nome_arq='heroi.glb', fator=1., clipes=None):
    global FATOR; FATOR = fator; clipes = clipes or CLIPES
    bin_ = bytearray(); views, accs = [], []
    def acc(a, tipo, alvo=None, norm=False, mm=False):
        while len(bin_) % 4: bin_.append(0)
        a = np.ascontiguousarray(a); ct = {'float32': 5126, 'uint32': 5125, 'uint8': 5121, 'uint16': 5123}[a.dtype.name]; v = {'buffer': 0, 'byteOffset': len(bin_), 'byteLength': a.nbytes}
        if alvo: v['target'] = alvo
        bin_.extend(a.tobytes()); views.append(v); o = {'bufferView': len(views) - 1, 'componentType': ct, 'count': len(a), 'type': tipo}
        if norm: o['normalized'] = True
        if mm: o['min'] = np.atleast_1d(a.min(0)).tolist(); o['max'] = np.atleast_1d(a.max(0)).tolist()
        accs.append(o); return len(accs) - 1
    lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
    mats, mi = [], {}
    for n, (ro, em) in MAT.items():
        m = {'name': n, 'pbrMetallicRoughness': {'baseColorFactor': [1, 1, 1, 1], 'metallicFactor': 0, 'roughnessFactor': ro}}
        if em: m['emissiveFactor'] = list(em)
        if n == 'olhos': m['extensions'] = {'KHR_materials_emissive_strength': {'emissiveStrength': 4}}
        mi[n] = len(mats); mats.append(m)
    mi['contorno'] = len(mats); mats.append({'name': 'contorno', 'pbrMetallicRoughness': {'baseColorFactor': [.004, .004, .005, 1], 'metallicFactor': 0, 'roughnessFactor': 1}, 'extensions': {'KHR_materials_unlit': {}}})
    corpo, linha, tot = [], [], 0
    with multiprocessing.get_context('fork').Pool(min(4, os.cpu_count() or 1)) as pool: feitas = pool.map(fazer, range(len(PARTES)), 1)
    for (nome, *_, mat, ct), (v, t, n, cor, W) in zip(PARTES, feitas):
        js = np.argsort(-W, axis=1)[:, :4]; w = np.take_along_axis(W, js, 1); w /= w.sum(1)[:, None]
        w8 = np.round(w * 255).astype(int); w8[:, 0] += 255 - w8.sum(1); js = np.where(w8 > 0, js, 0); jt, wt = js.astype(np.uint8), w8.astype(np.uint8)
        cor = np.clip(lin(np.clip(cor, 0, 1)), 0, 1); c16 = np.column_stack([np.round(cor * 65535), np.full(len(v), 65535)]).astype(np.uint16)
        aj, aw, ai = acc(jt, 'VEC4', 34962), acc(wt, 'VEC4', 34962, True), acc(t.ravel(), 'SCALAR', 34963)
        corpo.append({'attributes': {'POSITION': acc(v.astype(np.float32), 'VEC3', 34962, mm=True), 'NORMAL': acc(n.astype(np.float32), 'VEC3', 34962), 'COLOR_0': acc(c16, 'VEC4', 34962, True), 'JOINTS_0': aj, 'WEIGHTS_0': aw}, 'indices': ai, 'material': mi[mat]})
        if ct: linha.append({'attributes': {'POSITION': acc((v + n * ct).astype(np.float32), 'VEC3', 34962, mm=True), 'JOINTS_0': aj, 'WEIGHTS_0': aw}, 'indices': acc(t[:, ::-1].ravel(), 'SCALAR', 34963), 'material': mi['contorno']})
        tot += len(t); print(f'{nome:16s} {len(v):6d} vértices {len(t):6d} triângulos')
    nos = [{'name': n, 'translation': (J[n] - (J[PAI[n]] if PAI[n] else 0)).tolist()} for n in OS]
    for n in OS:
        if PAI[n]: nos[IX[PAI[n]]].setdefault('children', []).append(IX[n])
    ibm = np.tile(np.eye(4), (len(OS), 1, 1))
    for n in OS: ibm[IX[n], 3, :3] = -J[n]
    k = len(OS); nos += [{'name': 'Corpo', 'mesh': 0, 'skin': 0}, {'name': 'Contorno', 'mesh': 1, 'skin': 0}, {'name': 'HeroiOlhosVerdes', 'children': [IX['quadril'], k, k + 1]}]
    anims = []
    for nome, (dur, q, fn, *aberto) in clipes.items():
        fr = [fn(i / q if aberto and aberto[0] else (i % q) / q) for i in range(q + 1)]; ta = acc(np.linspace(0, dur, q + 1).astype(np.float32), 'SCALAR', mm=True); sm, ch = [], []
        for n in OS:
            Q = np.array([quat(R.get(n, np.eye(3))) for R, _ in fr])
            for i in range(1, len(Q)):
                if Q[i] @ Q[i - 1] < 0: Q[i] *= -1
            sm.append({'input': ta, 'output': acc(Q.astype(np.float32), 'VEC4'), 'interpolation': 'LINEAR'}); ch.append({'sampler': len(sm) - 1, 'target': {'node': IX[n], 'path': 'rotation'}})
        sm.append({'input': ta, 'output': acc(np.array([H for _, H in fr], np.float32), 'VEC3'), 'interpolation': 'LINEAR'}); ch.append({'sampler': len(sm) - 1, 'target': {'node': IX['quadril'], 'path': 'translation'}})
        anims.append({'name': nome, 'samplers': sm, 'channels': ch})
    g = {'asset': {'version': '2.0', 'generator': 'gerar_modelo.py'}, 'extensionsUsed': ['KHR_materials_unlit', 'KHR_materials_emissive_strength'], 'scene': 0, 'scenes': [{'nodes': [k + 2]}], 'nodes': nos, 'meshes': [{'name': 'Corpo', 'primitives': corpo}, {'name': 'Contorno', 'primitives': linha}],
         'skins': [{'joints': list(range(len(OS))), 'skeleton': 0, 'inverseBindMatrices': acc(ibm.astype(np.float32), 'MAT4')}], 'materials': mats, 'animations': anims, 'accessors': accs, 'bufferViews': views}
    while len(bin_) % 4: bin_.append(0)
    g['buffers'] = [{'byteLength': len(bin_)}]; j = json.dumps(g, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4)
    out = aqui / nome_arq; out.write_bytes(struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(j) + 8 + len(bin_)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(bin_), 0x004E4942) + bin_)
    print(f'total {tot} triângulos (+ contorno), {len(OS)} ossos, {out.stat().st_size / 1e6:.1f} MB')
if __name__ == '__main__':
    sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent)); import luta; L = luta.olhos_verdes()
    main(clipes={**CLIPES, **L}); main(nome_arq='heroi-leve.glb', fator=.30, clipes={'Parado': CLIPES['Parado'], **L})
