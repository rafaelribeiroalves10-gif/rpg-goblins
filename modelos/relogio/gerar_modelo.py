#!/usr/bin/env python3
"""Esculpe o herói do relógio e grava heroi.glb. Usa as ferramentas de ../olhos-verdes/gerar_modelo.py
(campos de distância, esqueleto, pesos, exportação) e troca rosto, cabelo, roupa, relógio e poses.
Requer: pip install numpy scikit-image fast-simplification      Uso: python3 gerar_modelo.py"""
import pathlib, sys
AQUI = pathlib.Path(__file__).resolve().parent; sys.path.insert(0, str(AQUI.parent / 'olhos-verdes')); sys.dont_write_bytecode = True
import numpy as np
import gerar_modelo as g
V, J, IX, OS = g.V, g.J, g.IX, g.OS
smin, smax, ss, elip, cone, dobra, ruido, esp, poli, hexc, mix = g.smin, g.smax, g.ss, g.elip, g.cone, g.dobra, g.ruido, g.esp, g.poli, g.hexc, g.mix
un = lambda v: v / np.linalg.norm(v)
rnd = np.random.default_rng(11)

# ───────────── cabeça e rosto ─────────────
def cabeca(p):
    q = esp(p)
    d = elip(p, V(0, 1.735, -.014), V(.080, .096, .099))
    d = smin(d, elip(p, V(0, 1.672, .020), V(.064, .074, .068)), .035)
    d = smin(d, elip(p, V(0, 1.611, .058), V(.021, .017, .022)), .034)                 # queixo
    d = smin(d, cone(q, V(.056, 1.654, .000), V(.018, 1.609, .056), .014, .012), .028)  # maxilar
    d = smin(d, elip(q, V(.043, 1.668, .052), V(.022, .020, .022)), .022)              # maçã do rosto
    d = smin(d, cone(q, V(.010, 1.708, .082), V(.048, 1.713, .064), .007, .007), .016)
    d = smax(d, -elip(q, V(.037, 1.690, .102), V(.026, .013, .016)), .014)             # órbita
    d = smin(d, cone(p, V(0, 1.698, .084), V(0, 1.657, .101), .0045, .0068), .010)     # nariz
    d = smin(d, elip(q, V(.007, 1.654, .092), V(.0065, .005, .008)), .006)
    d = smin(d, elip(p, V(0, 1.6335, .085), V(.017, .0045, .008)), .007); d = smin(d, elip(p, V(0, 1.6225, .083), V(.013, .0045, .008)), .007)  # lábios
    o = smax(elip(q, V(.085, 1.688, -.010), V(.012, .031, .020)), -elip(q, V(.096, 1.690, -.004), V(.010, .020, .012)), .006); d = smin(d, o, .008)
    n = cone(p, V(0, 1.44, -.025), V(0, 1.65, -.014), .057, .046); n = smin(n, cone(q, V(.020, 1.47, .028), V(.056, 1.645, -.02), .012, .014), .025)
    return smin(d, n, .025)
def risco(x, y, P, R):
    d = np.full(len(x), 1e9)
    for (a, b), r0, r1 in zip(zip(P[:-1], P[1:]), R[:-1], R[1:]):
        a, b = np.array(a), np.array(b); e = b - a; t = np.clip(((x - a[0]) * e[0] + (y - a[1]) * e[1]) / (e @ e), 0, 1); d = np.minimum(d, np.hypot(x - a[0] - t * e[0], y - a[1] - t * e[1]) - (r0 + (r1 - r0) * t))
    return d
def decalque(d2, p, alt): return np.maximum(np.maximum(d2, np.abs(cabeca(p) - alt) - .0013), .03 - p[:, 2])   # desenho 2D colado na pele
OY = 1.6885; oy = lambda L: [(x, y + OY) for x, y in L]
OLHO = oy([(.0185, -.0032), (.025, .0022), (.037, .0042), (.050, .0036), (.0570, .0020), (.049, -.0046), (.036, -.0066), (.025, -.0054)]); IRIS = (.0385, OY + .0008)
def olho_branco(p): q = esp(p); return decalque(poli(q[:, 0], q[:, 1], OLHO), p, .0006)
def iris(p): q = esp(p); return decalque(np.maximum(poli(q[:, 0], q[:, 1], OLHO) + .0004, np.hypot(q[:, 0] - IRIS[0], q[:, 1] - IRIS[1]) - .0088), p, .0014)
def tracos(p):
    x, y, _ = esp(p).T
    d = risco(x, y, oy([(.0140, -.0062), (.0240, .0034), (.037, .0062), (.051, .0054), (.0640, .0042)]), [.0008, .0020, .0030, .0030, .0006])      # cílios
    d = np.minimum(d, risco(x, y, oy([(.0235, -.0064), (.036, -.0082), (.050, -.0060), (.059, .0012)]), [.0006, .0013, .0015, .0008]))
    d = np.minimum(d, risco(x, y, oy([(.025, .0095), (.040, .0118), (.054, .0098)]), [.0002, .0006, .0002]))                                      # dobra da pálpebra
    d = np.minimum(d, risco(x, y, [(.0040, 1.6500), (.0085, 1.6515)], [.0008, .0010]))                                                             # narina
    return decalque(np.minimum(d, risco(x, y, [(0, 1.6280), (.012, 1.6278), (.021, 1.6262)], [.0009, .0008, .0004])), p, .0022)                    # boca
def sobrancelha(p): x, y, _ = esp(p).T; return decalque(risco(x, y, oy([(.0120, .0085), (.031, .0165), (.050, .0205), (.066, .0165)]), [.0026, .0036, .0028, .0006]), p, .0022)

# ───────────── cabelo: mechas que escorrem pelo crânio ─────────────
CC, CR = V(0, 1.744, -.014), V(.088, .104, .108); MECHAS = []
def montar():
    U = rnd.uniform
    def mecha(az, el, giro, comp, r, solta, ponta=.0):
        """desce pela superfície a partir de (az,el); giro entorta para o lado, solta afasta a ponta"""
        P = []
        for i in range(9):
            f = i / 8; e = el - comp * f; a = az + giro * f ** 1.3 / max(.35, np.cos(e)) * .6; n = V(np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e))
            P.append(CC + n * (CR + .003 + solta * f ** 2) + V(0, ponta * f ** 3, 0))
        MECHAS.append((np.array(P), r))
    for k, (el, n, c) in enumerate(((1.35, 9, .95), (1.05, 15, .95), (.72, 19, .85), (.38, 22, .72))):      # camadas do topo para a nuca
        for i in range(n):
            az = (i + .5 * (k % 2)) / n * 6.283 + U(-.08, .08); frente = abs((az + np.pi) % 6.283 - np.pi) < .95
            if frente and k > 1: continue
            mecha(az, el + U(-.12, .12), U(.35, .85), c * U(.75, 1.25), U(.015, .023), U(.004, .024), U(-.006, .014))
    for i in range(17):                                                                                      # nuca
        az = np.pi + (i / 16 - .5) * 3.1; mecha(az, .10 + U(-.06, .06), U(-.15, .15), U(.62, .82), U(.013, .017), U(-.012, .004), U(-.012, 0))
    for s in (-1, 1):                                                                                        # costeletas
        for a in (1.02, 1.18, 1.36, 1.55): mecha(s * a, .42, s * U(-.05, .12), U(.88, 1.10) - (.25 if a > 1.3 else 0), U(.011, .014), U(-.002, .006), -.004)
    for az, el, giro, c, r in ((-1.25, .95, .35, 1.12, .017), (-1.05, .9, .45, .98, .015), (-.95, 1.0, .62, .92, .019), (-.75, 1.0, .70, 1.10, .017), (-.60, 1.05, .75, .88, .020), (-.42, 1.05, .72, 1.08, .016), (-.25, 1.1, .78, .92, .019),
            (-.08, 1.08, .70, 1.16, .016), (.10, 1.1, .66, .94, .020), (.25, 1.05, .55, 1.16, .015), (.42, 1.05, .50, 1.00, .019), (.62, 1.0, .42, 1.16, .016), (.82, .95, .30, 1.05, .017)):
        mecha(az, el, giro, c, r, U(.004, .013), -.003)                                                      # franja jogada para o lado
    for az in (-1.1, -.7, -.3, .1, .5): mecha(az, 1.32, .8, U(.72, .95), .021, .010)
    for az, el, gi, c, so, po in ((1.2, 1.0, .6, .70, .045, .034), (.5, 1.3, .6, .55, .034, .040), (1.45, .75, .5, .62, .042, .022), (-1.0, 1.2, -.3, .5, .030, .030), (-1.3, .95, -.4, .5, .030, .022), (1.7, .55, .3, .55, .034, .018), (-1.7, .5, -.3, .5, .030, .016), (3.4, 1.0, .4, .55, .030, .026), (2.5, .8, .4, .5, .032, .020)):
        mecha(az, el, gi, c, .012, so, po)                                                                    # fios rebeldes
montar()
def dist_mecha(s, P, r):
    R = r * np.array([.5, .8, .95, 1, .95, .82, .62, .36, .04]); dm = np.full(len(s), 1e9)
    for i in range(8): dm = np.minimum(dm, cone(s, P[i], P[i + 1], R[i], R[i + 1]))
    return dm
def cabelo(p):
    d = elip(p, CC, CR - .002); linha = np.interp(p[:, 2], [-.11, -.05, .00, .04, .07, .10], [1.655, 1.665, 1.700, 1.745, 1.765, 1.775]); d = smax(d, linha - p[:, 1], .010)
    for P, r in MECHAS:
        m = np.all((p > P.min(0) - .04) & (p < P.max(0) + .04), 1)
        if not m.any(): continue
        d[m] = smin(d[m], dist_mecha(p[m], P, r), .0022)
    return smax(d, -(cabeca(p) + .004), .002)

# ───────────── camiseta larga ─────────────
BARRA = .855
def torso(p):
    q = esp(p); y, z = p[:, 1], p[:, 2]
    d = elip(p, V(0, 1.31, -.012), V(.170, .205, .112)); d = smin(d, elip(q, V(.075, 1.355, .035), V(.095, .080, .068)), .05)
    d = smin(d, cone(q, V(.040, 1.512, -.028), V(.200, 1.455, -.012), .050, .050), .045)
    cx, cz = np.interp(y, [.85, 1.0, 1.15, 1.3], [.192, .176, .162, .165]), np.interp(y, [.85, 1.0, 1.15, 1.3], [.150, .134, .116, .112])
    tubo = (np.sqrt((p[:, 0] / cx) ** 2 + ((z + .004) / cz) ** 2) - 1) * .13; return smin(d, smax(tubo, y - 1.33, .06), .05)
def manga(q, corte=True):
    d = elip(q, V(.220, 1.420, -.010), V(.068, .080, .070)); d = smin(d, cone(q, V(.222, 1.41, -.01), V(.274, 1.215, -.012), .064, .071), .03)
    t = (q - V(.272, 1.222, -.012)) @ un(V(.071, -.27, -.005)); return (smax(d, t, .006) if corte else d), t
g.torso, g.manga = torso, manga                                                       # braço e pesos da base passam a usar esta camiseta
def camiseta(p):
    q = esp(p); m, t = manga(q); d = smin(torso(p), m, .035); x, y, z = p.T; th = np.arctan2(x, z)
    d = d - .0095 * dobra(y * 15 + x * 11 + 1.1 * ruido(p, 9, 61)) * ss(1.22, 1.05, y) * ss(.22, .17, q[:, 0])
    d = d - .0065 * dobra(th * 2.5 + 2.2 * y + ruido(p, 6, 62)) * ss(1.15, .92, y)
    d = d - .0060 * dobra(y * 26 - q[:, 0] * 36 + ruido(p, 12, 63)) * ss(.10, .17, q[:, 0]) * ss(1.44, 1.34, y)
    gola, plano = np.sqrt((x / 1.04) ** 2 + (z + .024) ** 2), y - 1.522 + np.where(z > -.02, .42, .16) * (z + .02)
    d = smax(d, -np.maximum(gola - .066, -plano - .012), .006)
    d = smin(d, np.hypot(gola - .0675, plano) - .0062, .005)                          # ribana
    barra = BARRA + .010 * np.sin(th * 2 + 1); oco = np.maximum(d + .011, y - barra - .07); d = np.maximum(d, -oco)          # barra e mangas ocas
    d = np.maximum(d, -np.maximum(m + .009, np.maximum(-.045 - t, .20 - q[:, 0])))
    return smax(d, barra - y, .004)

def braco(p): return np.maximum(g.braco(p), -.105 - manga(esp(p), False)[1])           # some dentro da manga

# ───────────── calça reta e tênis escuro ─────────────
def calca(p):
    x, y, z = p.T; q = esp(p); H, K, A = V(.092, .90, 0), V(.117, .515, .014), V(.130, .10, -.026); M = V(-1, 1, 1)
    perna = lambda a: smin(cone(a, H, K, .090, .066), cone(a, K, A, .068, .066), .03)
    d = smin(perna(q), perna(q * M), .010); d = smin(d, elip(p, V(0, .955, -.004), V(.150, .125, .112)), .05); d = smin(d, elip(q, V(.070, .90, -.060), V(.078, .085, .055)), .04)
    cx = np.interp(y, [.1, .515, .92], [.130, .117, .092]); th = np.arctan2(q[:, 0] - cx, z); s = np.where(x > 0, 0., 2.1)
    f = dobra(y * 40 + 1.4 * np.sin(th + .7 + s) + .8 * ruido(p, 16, 3)) * ss(.32, .14, y) + .8 * dobra(y * 30 + 1.8 * np.sin(th + 2.2 + s) + ruido(p, 13, 4)) * ss(.34, .47, y) * ss(.64, .54, y) + .6 * dobra(y * 26 - q[:, 0] * 36 + ruido(p, 11, 5)) * ss(.64, .76, y) * ss(-.03, .05, z)
    d = d - .0085 * f; d = d + .003 * np.exp(-((th - 1.75) / .035) ** 2) * ss(.12, .2, y) * ss(.88, .8, y)           # costura lateral
    return smax(smax(d, .072 + .036 * ss(-.02, .05, z) - y, .006), y - 1.03, .01)

# ───────────── relógio (antebraço esquerdo) ─────────────
C, P0 = J['antebracoE'], J['maoE']; EA = un(C - P0); ED = -g.MN; ED = un(ED - EA * (ED @ EA)); EL = np.cross(EA, ED)
def rel(p): q = p - P0; return q @ EA, q @ ED, q @ EL
def perna_braco(p): return smin(cone(p, P0 - EA * .02, C, .0265, .0385), g.braco(p), .006)
SM, HM = .050, .0480                                                                  # posição e altura do mostrador
def rl_corpo(p):
    s, n, l = rel(p); b = perna_braco(p); d = smax(smax(b - .0085, .008 - s, .004), s - .150, .004)
    d = d + .0022 * (np.exp(-((s - .098) / .0016) ** 2) + np.exp(-((np.abs(l) - .012) / .0014) ** 2) * (n > 0) * ss(.082, .088, s))   # frisos
    r = np.hypot(s - SM, l); cx = smax(np.maximum(r - .0325, n - HM), -n + .010, .003); cx = np.maximum(cx, -(np.maximum(np.abs(r - .0255) - .0028, HM - .0030 - n)))
    a = np.arctan2(l, s - SM); garra = np.maximum(np.maximum(np.abs(np.sin(2 * a)) * -1 + .93, np.abs(r - .034) - .005) * np.where(True, .02, 1), np.maximum(np.abs(r - .034) - .005, np.maximum(n - HM + .004, .012 - n)))
    bot = lambda ang: np.maximum(np.hypot(np.hypot(s - SM - .036 * np.cos(ang), l - .036 * np.sin(ang)), 0) - .006, np.maximum(n - HM + .006, .014 - n))
    d = smin(d, cx, .003)
    for ang in (.785, 2.356, 3.927, 5.498): d = np.minimum(d, bot(ang))
    return d
def rl_verde(p):
    s, n, l = rel(p); b = perna_braco(p); r = np.hypot(s - SM, l)
    aro = np.maximum(np.abs(r - .0255) - .0022, np.abs(n - HM + .0015) - .0018)
    amp = np.maximum(np.maximum(np.abs(l) - .0035 - .80 * np.abs(s - SM), r - .0205), np.abs(n - HM - .0004) - .0016)     # ampulheta
    punho = np.maximum(np.abs(s - .134) - .010, np.abs(b - .0085) - .0026)
    fita = np.maximum(np.maximum(np.abs(np.abs(l) - .019) - .0016, np.abs(s - .108) - .018), np.maximum(np.abs(b - .0085) - .0014, -n))
    return np.minimum(np.minimum(aro, amp), np.minimum(punho, fita))

# ───────────── cores ─────────────
def c_pele(p, n, t, b0='#dcb39b'):
    b = mix(hexc(b0), hexc('#a87a68'), ss(.1, -.7, n[:, 2]) * .6); b = mix(b, hexc('#f0cdb6'), ss(.4, 1, n[:, 2]) * .5); b = mix(b, hexc('#a06f60'), ss(.15, .30, t)); return b
def c_braco(p, n, t):
    b = c_pele(p, n, t); v = ss(.955, .995, np.sin(p[:, 1] * 30 + np.abs(p[:, 0]) * 95 + 2.4 * ruido(p, 17, 31))) * ss(.95, 1.0, p[:, 1]) * ss(1.2, 1.12, p[:, 1]) * .45; return mix(mix(b, hexc('#5a3a30'), v), hexc('#231513'), ss(.36, .62, t))
def c_cabeca(p, n, t):
    b = c_pele(p, n, t * np.where(p[:, 2] > .045, .12, .5), '#e2baa2'); b = mix(b, hexc('#9d7162'), ss(1.60, 1.575, p[:, 1]) * .75); b = mix(b, hexc('#b98a78'), ss(1.712, 1.728, p[:, 1]) * .8)     # sombra do queixo e da franja
    c = np.exp(-((np.abs(p[:, 0]) - .044) / .014) ** 2 - ((p[:, 1] - 1.664) / .009) ** 2) * (p[:, 2] > .02); return mix(b, hexc('#d98f7e'), c * .35)
def c_iris(p, n, t):
    r = np.hypot(np.abs(p[:, 0]) - IRIS[0], p[:, 1] - IRIS[1]); b = mix(hexc('#b8f07a'), hexc('#3f9a3a'), ss(.003, .0075, r)); b = mix(b, hexc('#123a16'), ss(.0072, .0082, r)); b = mix(b, hexc('#071008'), ss(.0036, .0030, r))
    return mix(b, hexc('#ffffff'), ss(.0021, .0015, np.hypot(np.abs(p[:, 0]) - IRIS[0] + .0028, p[:, 1] - IRIS[1] - .0030)))
def c_cabelo(p, n, t):
    M = np.array([dist_mecha(p, P, r) for P, r in MECHAS]); D = np.partition(M, 1, axis=0); qual = np.argmin(M, axis=0); tom = np.random.default_rng(3).uniform(0, 1, len(MECHAS))[qual]
    traço = ss(.0016, .0004, D[1] - D[0]) * .85; f = ss(.55, 1, tom); b = mix(hexc('#4d3a28'), hexc('#735839'), ss(.0, .9, n[:, 1] * .6 + n[:, 2] * .5)); b = mix(b, hexc('#96764c'), f * ss(-.2, .8, n[:, 1]) * .6); b = mix(b, hexc('#3a2a1c'), ss(.35, 0, tom) * .45); return mix(b, hexc('#1c120c'), np.maximum(ss(.16, .42, t), traço))
def c_camiseta(p, n, t): b = mix(hexc('#1d1d20'), hexc('#2b2b2f'), .5 + .5 * ruido(p, 7, 71)); return mix(b, hexc('#070708'), ss(.10, .34, t))
def c_calca(p, n, t):
    b = mix(hexc('#4c5674'), hexc('#5f6988'), .5 + .5 * ruido(p, 9, 41)); b = mix(b, hexc('#353c56'), ss(.1, .8, -n[:, 2]) * .6); b = mix(b, hexc('#2a2f45'), ss(.12, .30, t)); return mix(b, hexc('#0c0e16'), ss(.30, .50, t))
def c_tenis(p, n, t): P = g.pe_local(p); b = mix(hexc('#2c2f31'), hexc('#4a5250'), ss(.115, .13, P[:, 2]) * ss(.03, .05, P[:, 1])); return mix(b, hexc('#070808'), ss(.2, .42, t))
def c_sola(p, n, t): return mix(hexc('#5b625f'), hexc('#0d0e0e'), ss(.16, .4, t))
def c_rel(p, n, t): b = mix(hexc('#16191a'), hexc('#363d3c'), ss(.2, .9, n @ ED)); return mix(b, hexc('#040505'), ss(.15, .4, t))

# ───────────── pesos ─────────────
def w_camiseta(p):
    W = g.w_tronco(p); y = p[:, 1]; f = ss(1.0, .86, y) * .45 * ss(-.05, .06, p[:, 2]); e = ss(-.05, .05, p[:, 0]); W = W * (1 - f)[:, None]; W[:, IX['coxaE']] += f * e; W[:, IX['coxaD']] += f * (1 - e); return W

CEN = V(0, 1.50, -.015); ESC = 1.06; DESCE = V(0, .018, 0)
def maior(f): return lambda p: f(CEN + (p + DESCE - CEN) / ESC) * ESC
def cor_m(f): return lambda p, n, t: f(CEN + (p + DESCE - CEN) / ESC, n, t)
F, cab = g.w_fixo, ((-.08, 1.655, .02), (.08, 1.735, .135))
g.MAT.clear(); g.MAT.update({'pele': (.7, None), 'cabelo': (.55, None), 'tecido': (.92, None), 'tenis': (.75, None), 'relogio': (.35, None), 'verde': (.4, (.16, .9, .14)), 'olho': (.4, None), 'traco': (1, None)})
c1 = g.cor1
g.PARTES[:] = [
 ('cabeca', maior(cabeca), ((-.11, 1.40, -.14), (.11, 1.88, .14)), .0032, 16000, cor_m(c_cabeca), g.w_cabeca, 'pele', .0024),
 ('olho_branco', maior(olho_branco), cab, .0010, 2400, c1('#e9ece6'), F('cabeca'), 'olho', 0),
 ('iris', maior(iris), cab, .0007, 5000, cor_m(c_iris), F('cabeca'), 'olho', 0),
 ('tracos', maior(tracos), ((-.08, 1.60, .02), (.08, 1.735, .135)), .0008, 7000, c1('#120c0b'), F('cabeca'), 'traco', 0),
 ('sobrancelhas', maior(sobrancelha), cab, .0010, 2400, c1('#35241a'), F('cabeca'), 'traco', 0),
 ('cabelo', maior(cabelo), ((-.20, 1.55, -.21), (.20, 1.97, .18)), .0027, 46000, cor_m(c_cabelo), F('cabeca'), 'cabelo', .0020),
 ('camiseta', camiseta, ((-.36, .82, -.21), (.36, 1.56, .21)), .0050, 34000, c_camiseta, w_camiseta, 'tecido', .0036),
 ('bracos', braco, ((-.40, .70, -.09), (.40, 1.44, .15)), .0033, 30000, c_braco, g.w_braco, 'pele', .0028),
 ('calca', calca, ((-.25, .04, -.17), (.25, 1.05, .17)), .0050, 32000, c_calca, lambda p: g.w_perna(p, False), 'tecido', .0040),
 ('relogio', rl_corpo, ((.23, .90, -.06), (.41, 1.12, .10)), .0017, 16000, c_rel, F('antebracoE'), 'relogio', .0022),
 ('relogio_verde', rl_verde, ((.23, .90, -.06), (.41, 1.12, .10)), .0012, 12000, c1('#7dff62'), F('antebracoE'), 'verde', 0),
 ('tenis', g.cabedal, ((-.24, .02, -.14), (.24, .20, .23)), .0036, 14000, c_tenis, g.w_pe, 'tenis', .0034),
 ('solas', g.sola, ((-.24, -.01, -.14), (.24, .07, .23)), .0034, 12000, c_sola, g.w_pe, 'tenis', .0034),
 ('cadarcos', g.cadarco, ((-.22, .06, -.02), (.22, .16, .13)), .0022, 6000, c1('#6d7673'), g.w_pe, 'tenis', .0014)]

# ───────────── poses ─────────────
rx, ry, rz = g.rx, g.ry, g.rz
def quadro(d, n): d = un(d); n = un(n - d * (n @ d)); return np.column_stack([d, n, np.cross(d, n)])
def de_q(q): x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
def meio(A, B, t):
    a, b = g.quat(A), g.quat(B); c = a @ b
    if c < 0: b, c = -b, -c
    if c > .9995: return de_q(un(a + (b - a) * t))
    o = np.arccos(c); return de_q((np.sin((1 - t) * o) * a + np.sin(t * o) * b) / np.sin(o))
def leva(a, b):
    a, b = un(a), un(b); v = np.cross(a, b); c = a @ b; K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + K + K @ K / (1 + c)
def braco_ate(R, Hq, L, punho, polo, dorso, mao=np.eye(3)):
    """coloca o punho num ponto do mundo com o dorso da mão virado para 'dorso'"""
    s = 1 if L == 'E' else -1; Rw, T = np.eye(3), Hq
    for n, pai in (('quadril', None), ('coluna', 'quadril'), ('peito', 'coluna'), ('ombro' + L, 'peito'), ('braco' + L, 'ombro' + L)):
        if pai: T = T + Rw @ (J[n] - J[pai])
        if n[:5] != 'braco': Rw = Rw @ R.get(n, np.eye(3))
    o, c, m = J['braco' + L], J['antebraco' + L], J['mao' + L]; l1, l2 = np.linalg.norm(c - o), np.linalg.norm(m - c); d = punho - T; D = min(np.linalg.norm(d), (l1 + l2) * .998); u = un(d); pl = un(polo - u * (polo @ u))
    k = (l1 * l1 + D * D - l2 * l2) / (2 * l1 * D); cot = T + u * l1 * k + pl * l1 * np.sqrt(max(0, 1 - k * k)); db = -g.MN * V(s, 1, 1)
    Rf = quadro(T + u * D - cot, dorso) @ quadro(m - c, db).T; a = leva(Rw @ (c - o), cot - T) @ Rw; b = leva(Rf @ (c - o), cot - T) @ Rf; Ru = meio(a, b, .45)
    R['braco' + L] = Rw.T @ Ru; R['antebraco' + L] = Ru.T @ Rf; R['mao' + L] = mao
EIXO_D = g.MF                                                                          # eixo em que os dedos dobram
def gira(e, a): e = un(e); K = np.array([[0, -e[2], e[1]], [e[2], 0, -e[0]], [-e[1], e[0], 0]]); return np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * K @ K
abre = lambda L, a: gira(EIXO_D * (V(1, 1, 1) if L == 'E' else V(-1, 1, 1)), a if L == 'E' else -a)
def pernas(R, Hq, Rq, pes):
    for L, (x, z, giro, inc) in pes.items():
        a, M = g.sola_no_chao(L, x, 0, z, inc); s = 1 if L == 'E' else -1; M = ry(s * giro) @ M; R['pe' + L] = g.ik(R, L, Hq, Rq, a, .25 + giro).T @ M
def pose_cruz(f=0, forca=1):
    w = 2 * np.pi * f; tr = .0022 * np.sin(w * 11) * forca; r = np.sin(w); Hq = V(-.01, .915 + .003 * r, .0); Rq = ry(.10) @ rx(.04); R = {'quadril': Rq}
    pernas(R, Hq, Rq, {'E': (.17, -.13, .35, 0), 'D': (.13, .13, .10, 0)}); R['coluna'] = rx(.06) @ ry(.06); R['peito'] = rx(.04 + .008 * r) @ ry(.08); R['ombroD'] = rz(-.12) @ ry(.16); R['ombroE'] = rz(.05) @ ry(-.18)
    b = V(0, -.055 + .003 * r, .055)
    braco_ate(R, Hq, 'D', V(.345, 1.445, .135) + b + V(tr, 0, 0), V(-.1, -.5, 1), V(0, .25, 1), abre('D', .10)); R['dedosD'] = abre('D', .12)
    braco_ate(R, Hq, 'E', V(.195, 1.545, .265) + b + V(tr, tr, 0), V(.12, -1, .1), V(-.05, .22, 1), abre('E', .06)); R['dedosE'] = abre('E', .32)
    R['pescoco'] = rx(.10) @ ry(-.10); R['cabeca'] = rx(.06 + .006 * r) @ ry(-.10) @ rz(-.04); return R, Hq
def parado(f):
    R, H = g.quadro_parado(f); return R, H
def pose_mira(aperta):
    """relógio na altura do peito; a mão direita sobe (0) e bate no mostrador (1)"""
    Hq = V(0, .955 - .012 * aperta, 0); Rq = np.eye(3); R = {'quadril': Rq}; pernas(R, Hq, Rq, {'E': (.14, -.03, .15, 0), 'D': (.13, .03, .1, 0)}); R['coluna'] = rx(.03 + .03 * aperta); R['peito'] = rx(.03 + .04 * aperta)
    pu = V(-.02, 1.235 - .025 * aperta, .285); braco_ate(R, Hq, 'E', pu, V(.6, -.8, -.1), V(-.05, .85, .55)); R['dedosE'] = abre('E', -.35)
    alvo = pu + V(.02, .185, .02) if aperta < .5 else pu + V(-.035, .088, .040); braco_ate(R, Hq, 'D', alvo if aperta >= .5 else pu + V(-.09, .25, .02), V(-.8, -.5, .1), V(-.15, .95, .25), abre('D', -.1)); R['dedosD'] = abre('D', .15)
    R['pescoco'] = rx(.12); R['cabeca'] = rx(.24); return R, Hq
CH = [(0, 'p'), (.16, 'a'), (.24, 'a'), (.285, 'b'), (.36, 'b'), (.46, 'c'), (.84, 'c'), (1, 'p')]                    # linha do tempo da ativação
def ativar(f):
    pe = lambda k: {'p': lambda: parado(0), 'a': lambda: pose_mira(0), 'b': lambda: pose_mira(1), 'c': lambda: pose_cruz(f * 2, 1)}[k]()
    for (t0, a), (t1, b) in zip(CH[:-1], CH[1:]):
        if f <= t1: break
    A, B = pe(a), pe(b); k = float(ss(0, 1, (f - t0) / (t1 - t0))); return {n: meio(A[0].get(n, np.eye(3)), B[0].get(n, np.eye(3)), k) for n in OS}, A[1] + (B[1] - A[1]) * k
def andar(f): return g.quadro_andar(f, .36, .60, 0, False)
g.CLIPES.clear(); g.CLIPES.update({'Energia': (3., 90, pose_cruz), 'Ativar': (6., 144, ativar), 'Andar': (1.15, 32, andar), 'Parado': (4., 32, parado)})
if __name__ == '__main__': g.main(AQUI)
