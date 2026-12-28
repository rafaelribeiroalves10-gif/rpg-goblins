"""Animações de luta dos dois heróis. Cada golpe é uma lista de quadros-chave com alvos de mãos, pés e
quadril; os quadros são misturados e resolvidos por IK, então os pés ficam plantados e o braço estica de verdade.
O personagem olha para +Z (o adversário), com o pé esquerdo à frente. Usado pelos dois gerar_modelo.py."""
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent / 'olhos-verdes'))
import numpy as np
import gerar_modelo as g
V, J, OS, ss, rx, ry, rz = g.V, g.J, g.OS, g.ss, g.rx, g.ry, g.rz
un = lambda v: v / np.linalg.norm(v)

# ───────────── rotações ─────────────
def quadro(d, n): d = un(d); n = un(n - d * (n @ d)); return np.column_stack([d, n, np.cross(d, n)])
def de_q(q): x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
def meio(A, B, t):
    a, b = g.quat(A), g.quat(B); c = a @ b
    if c < 0: b, c = -b, -c
    if c > .9995: return de_q(un(a + (b - a) * t))
    o = np.arccos(c); return de_q((np.sin((1 - t) * o) * a + np.sin(t * o) * b) / np.sin(o))
def leva(a, b):
    a, b = un(a), un(b); v = np.cross(a, b); c = max(a @ b, -.9995); K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + K + K @ K / (1 + c)
def gira(e, a): e = un(e); K = np.array([[0, -e[2], e[1]], [e[2], 0, -e[0]], [-e[1], e[0], 0]]); return np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * K @ K
abre = lambda L, a: gira(g.MF * (V(1, 1, 1) if L == 'E' else V(-1, 1, 1)), a if L == 'E' else -a)      # >0 abre a mão, <0 fecha
def ortog(u, polo):
    p = polo - u * (polo @ u)
    if np.linalg.norm(p) < 1e-3: p = V(0, 1, .3) - u * (V(0, 1, .3) @ u)
    return un(p)
def braco_ate(R, Hq, L, punho, polo, dorso, mao=np.eye(3)):
    """coloca o punho num ponto do mundo com o dorso da mão virado para 'dorso'"""
    s = 1 if L == 'E' else -1; Rw, T = np.eye(3), Hq
    for n, pai in (('quadril', None), ('coluna', 'quadril'), ('peito', 'coluna'), ('ombro' + L, 'peito'), ('braco' + L, 'ombro' + L)):
        if pai: T = T + Rw @ (J[n] - J[pai])
        if n[:5] != 'braco': Rw = Rw @ R.get(n, np.eye(3))
    o, c, m = J['braco' + L], J['antebraco' + L], J['mao' + L]; l1, l2 = np.linalg.norm(c - o), np.linalg.norm(m - c); d = punho - T; D = np.clip(np.linalg.norm(d), .14, (l1 + l2) * .996); u = un(d); pl = ortog(u, polo)
    k = np.clip((l1 * l1 + D * D - l2 * l2) / (2 * l1 * D), -1, 1); cot = T + u * l1 * k + pl * l1 * np.sqrt(1 - k * k); db = -g.MN * V(s, 1, 1)
    Rf = quadro(T + u * D - cot, dorso) @ quadro(m - c, db).T; a = leva(Rw @ (c - o), cot - T) @ Rw; b = leva(Rf @ (c - o), cot - T) @ Rf; Ru = meio(a, b, .45)
    R['braco' + L] = Rw.T @ Ru; R['antebraco' + L] = Ru.T @ Rf; R['mao' + L] = mao
def perna_ate(R, Hq, Rq, L, tor, polo, Mp):
    h, k, a = J['coxa' + L], J['canela' + L], J['pe' + L]; T = Hq + Rq @ (h - J['quadril']); l1, l2 = np.linalg.norm(k - h), np.linalg.norm(a - k); d = tor - T; D = np.clip(np.linalg.norm(d), .2, (l1 + l2) * .997); u = un(d); pl = ortog(u, polo)
    c = np.clip((l1 * l1 + D * D - l2 * l2) / (2 * l1 * D), -1, 1); kn = T + u * l1 * c + pl * l1 * np.sqrt(1 - c * c); R1 = g.base(kn - T, pl) @ g.base(k - h, V(0, 0, 1)).T; R2 = g.base(T + u * D - kn, pl) @ g.base(a - k, V(0, 0, 1)).T
    R['coxa' + L] = Rq.T @ R1; R['canela' + L] = R1.T @ R2; R['pe' + L] = R2.T @ Mp

# ───────────── pose por parâmetros ─────────────
# h quadril · q/c/p/k giro (guinada, inclinação, tombo) de quadril, coluna, peito, cabeça · fE/fD pé (x, y, z, guinada, inclinação)
# jE/jD para onde aponta o joelho · mE/mD punho · eE/eD para onde aponta o cotovelo · dE/dD dorso da mão · gE/gD mão (-1 fechada, 0 solta, .3 aberta)
GUARDA = dict(h=(0, .895, 0), q=(-.55, .06, 0), c=(-.05, .08, 0), p=(-.02, .10, 0), k=(.52, -.10, 0), fE=(.07, 0, .23, -.12, 0), fD=(-.11, 0, -.25, -.85, .28), jE=(.12, 0, 1), jD=(-.75, 0, 1),
              mE=(.08, 1.36, .43), mD=(-.10, 1.385, .285), eE=(.55, -1, .1), eD=(-.8, -1, -.1), dE=(.75, .1, .6), dD=(-.8, .1, .5), gE=-1, gD=-1)
def monta(P):
    G = lambda v: ry(v[0]) @ rx(v[1]) @ rz(v[2]); Hq = V(*P['h']); Rq = G(P['q']); R = {'quadril': Rq, 'coluna': G(P['c']), 'peito': G(P['p'])}; k = V(*P['k']); R['pescoco'] = G(k * .45); R['cabeca'] = G(k * .55)
    for L, s in (('E', 1), ('D', -1)):
        x, y, z, gu, inc = P['f' + L]; piv = V(0, 0, .12) if inc > 0 else V(0, 0, 0); Y = ry(gu); M = Y @ rx(inc); perna_ate(R, Hq, Rq, L, V(x, y, z) + Y @ (piv + rx(inc) @ (V(0, .10, 0) - piv)), V(*P['j' + L]), M)
        m = V(*P['m' + L]); alto = float(ss(1.45, 1.9, m[1])); R['ombro' + L] = rz(s * .35 * alto) @ ry(-s * .22 * float(ss(.45, .7, m[2])))
        braco_ate(R, Hq, L, m, V(*P['e' + L]), V(*P['d' + L])); c = P['g' + L]; R['dedos' + L] = abre(L, 1.45 * c if c < 0 else c)
    T = float(ss(.7, 1.3, abs(P['q'][1])))                                        # pano: pende com a gravidade quando está de pé
    R['jaqueta'] = rx(-P['q'][1] * .7 * (1 - T) + P.get('v', 0) + 1.5 * max(0, .72 - P['h'][1]) * (1 - T)); lev = [-np.arctan2((R['coxa' + L] @ V(0, -1, 0))[2], max(.15, -(R['coxa' + L] @ V(0, -1, 0))[1])) for L in 'ED']
    for L, a in zip('ED', lev): R['manga' + L] = rx(float(np.clip(a * .6, -.95, .12)) - .04 - P.get('v', 0) * .5)
    return R, Hq
EASE = {'s': lambda t: t * t * (3 - 2 * t), 'i': lambda t: t ** 2.4, 'o': lambda t: 1 - (1 - t) ** 2.6, 'l': lambda t: t}
def clipe(dur, chaves, qps=40):
    """chaves: (fração do tempo, suavização até ela, {diferenças em relação à guarda})"""
    K = [(t, e, {**GUARDA, **d}) for t, e, d in chaves]
    def f(x):
        x = min(max(x, 0), 1)
        for a, b in zip(K[:-1], K[1:]):
            if x <= b[0] + 1e-9: break
        u = EASE[b[1]](min(1, max(0, (x - a[0]) / (b[0] - a[0])))); return monta({n: np.array(a[2].get(n, 0), float) * (1 - u) + np.array(b[2].get(n, 0), float) * u for n in set(a[2]) | set(b[2])})
    q = max(8, round(dur * qps)); return dur, q, f, True                           # True = clipe aberto (não emenda fim com começo)
d = dict
def ciclo(dur, q, fn): return dur, q, lambda x: monta({**GUARDA, **fn(2 * np.pi * x)}), False
def respira(w): s, c = np.sin(w), np.cos(w); return d(h=(0, .893 + .010 * s, .008 * c), mE=(.08, 1.36 + .013 * np.sin(w - .5), .43 + .010 * c), mD=(-.10, 1.385 + .012 * np.sin(w - .8), .285), p=(-.02, .10 + .015 * s, 0), v=.03 * c)
def passo(w, s):                                                                   # deslize de guarda: um pé vai, o outro acompanha
    a, b = np.sin(w), np.sin(w - 1.9); up = lambda x: .045 * max(0, x); return d(h=(0, .885 + .014 * np.cos(2 * w), s * .02 * a), fE=(.07, up(np.cos(w) * s), .23 + .085 * a, -.12, .1 * max(0, -a)), fD=(-.11, up(np.cos(w - 1.9) * s), -.25 + .085 * b, -.85, .28), q=(-.55 + .05 * a, .06 + .04 * s, 0), v=.12 * s + .05 * np.cos(w))

BAIXO = d(h=(0, .56, -.02), q=(-.5, .22, 0), c=(-.05, .16, 0), p=(0, .14, 0), k=(.48, -.42, 0), fE=(.10, 0, .22, 0, 0), fD=(-.13, 0, -.20, -.7, .75), mE=(.09, 1.03, .42), mD=(-.10, 1.06, .30))
DEF = d(h=(0, .87, -.05), q=(-.45, .02, 0), c=(0, .10, 0), p=(.08, .14, 0), k=(.35, .10, 0), mE=(.075, 1.50, .29), mD=(-.055, 1.47, .33), eE=(.25, -1, .5), eD=(-.25, -1, .5), dE=(.2, 0, 1), dD=(-.2, 0, 1))
CHAO = d(h=(0, .135, -.42), q=(-.1, -1.50, 0), c=(0, -.04, 0), p=(0, .0, 0), k=(.3, .12, 0), fE=(.20, .10, .36, .3, -1.1), fD=(-.10, .10, .40, -.4, -1.2), jE=(.4, 1, 0), jD=(-.5, 1, .0), mE=(.52, .09, -.72), mD=(-.50, .09, -.62), eE=(.5, .2, .3), eD=(-.5, .2, .3), dE=(0, 1, .2), dD=(0, 1, .2), gE=-.2, gD=-.2)
SOCO = d(dE=(0, 1, 0), dD=(0, 1, 0))
def comuns():
    C = {}
    C['Guarda'] = ciclo(1.1, 24, respira); C['Avancar'] = ciclo(.56, 18, lambda w: passo(w, 1)); C['Recuar'] = ciclo(.60, 18, lambda w: passo(-w, -1))
    C['Soco1'] = clipe(.30, [(0, 's', {}), (.12, 's', d(mE=(.10, 1.36, .36), p=(.05, .1, 0))), (.36, 'o', d(h=(0, .88, .07), q=(-.72, .06, 0), p=(-.22, .10, 0), k=(.85, -.08, 0), mE=(.0, 1.44, .84), eE=(.6, -1, 0), dE=(0, 1, 0), fE=(.07, 0, .30, -.12, 0))), (.52, 's', d(h=(0, .88, .07), q=(-.70, .06, 0), p=(-.20, .10, 0), k=(.82, -.08, 0), mE=(.01, 1.43, .80), dE=(0, 1, 0), fE=(.07, 0, .30, -.12, 0))), (1, 's', {})])
    dir_ = d(h=(.02, .87, .12), q=(.22, .10, 0), c=(.16, .08, 0), p=(.24, .08, 0), k=(-.50, -.08, 0), mD=(.0, 1.42, .90), eD=(-.7, -1, 0), dD=(0, 1, 0), mE=(.13, 1.40, .30), fE=(.09, 0, .30, .1, 0), fD=(-.12, 0, -.20, -.35, .62), jD=(-.3, 0, 1), v=.12)
    C['Soco2'] = clipe(.38, [(0, 's', {}), (.18, 's', d(q=(-.68, .06, 0), mD=(-.15, 1.38, .20), h=(0, .88, -.02))), (.42, 'o', dir_), (.58, 's', dir_), (1, 's', {})])
    ag = d(h=(.0, .70, .05), q=(-.75, .22, 0), c=(-.12, .15, 0), p=(-.12, .12, 0), k=(.8, -.35, 0), mD=(-.20, .98, .18), eD=(-.6, -.4, -1), dD=(-.2, -1, .4), mE=(.10, 1.22, .38), fE=(.09, 0, .27, 0, 0))
    up = d(h=(.02, .965, .15), q=(.35, -.10, 0), c=(.15, -.10, 0), p=(.22, -.12, .10), k=(-.55, -.25, 0), mD=(.0, 1.78, .50), eD=(-.4, -1, .3), dD=(0, .1, 1), mE=(.18, 1.20, .22), fE=(.09, 0, .29, .1, .1), fD=(-.12, 0, -.12, -.3, .80), jD=(-.3, 0, 1), v=-.15)
    C['Gancho'] = clipe(.58, [(0, 's', {}), (.26, 's', ag), (.46, 'o', up), (.62, 's', up), (1, 's', {})])
    cam = d(h=(0, .93, .06), q=(-.15, -.05, 0), c=(0, -.02, 0), k=(.15, .02, 0), fD=(-.07, .72, .22, 0, -.5), jD=(-.15, .6, 1), fE=(.06, 0, .14, .45, 0), jE=(.4, 0, 1))
    ch = d(h=(.01, .955, .14), q=(.25, -.22, 0), c=(.05, -.18, 0), p=(.05, -.05, 0), k=(-.2, .30, 0), fD=(-.02, 1.06, .97, 0, -1.45), jD=(-.1, 1, .3), fE=(.06, 0, .12, .9, .12), jE=(.7, 0, 1), mE=(.20, 1.20, .30), mD=(-.28, 1.12, .02), v=.18)
    C['Chute'] = clipe(.52, [(0, 's', {}), (.24, 's', cam), (.42, 'o', ch), (.56, 's', ch), (.74, 's', cam), (1, 's', {})])
    ca = d(h=(0, .94, .05), q=(.0, -.06, .06), fD=(-.22, .80, .08, -.5, -.2), jD=(-.8, .5, 1), fE=(.05, 0, .12, .7, .1), jE=(.6, 0, 1), mE=(.16, 1.32, .30), k=(.05, 0, 0))
    al = d(h=(.02, .975, .10), q=(.80, -.42, .10), c=(.05, -.25, 0), p=(.1, -.06, 0), k=(-.75, .40, 0), fD=(.02, 1.50, .74, .5, -.75), jD=(-.5, 1, .3), fE=(.05, 0, .10, 1.4, .22), jE=(1, 0, .6), mE=(.26, 1.24, .06), mD=(-.36, 1.00, -.18), eD=(-.6, -.4, -1), v=.25)
    C['ChuteAlto'] = clipe(.66, [(0, 's', {}), (.24, 's', ca), (.44, 'o', al), (.56, 's', al), (.76, 's', ca), (1, 's', {})])
    ra = {**BAIXO, **d(h=(0, .47, -.06), q=(.35, .05, .0), k=(-.3, -.2, 0), fD=(.02, .05, .84, .5, -.55), jD=(-.3, 1, .2), fE=(.12, 0, .06, .5, .7), jE=(.6, .3, 1), mE=(.22, .95, .25), mD=(-.34, .30, -.30), dD=(0, 1, 0), gD=.1)}
    C['Rasteira'] = clipe(.56, [(0, 's', BAIXO), (.20, 's', {**BAIXO, **d(fD=(-.20, .10, .05, -.3, 0))}), (.42, 'o', ra), (.56, 's', ra), (1, 's', BAIXO)])
    vo = d(h=(0, .95, 0), q=(.15, -.30, 0), c=(0, .05, 0), p=(0, .15, 0), k=(-.1, .1, 0), fD=(-.02, .62, .80, 0, -1.0), jD=(-.1, 1, .3), fE=(.08, .52, -.02, 0, .5), jE=(.1, .6, 1), mE=(.24, 1.25, .28), mD=(-.34, 1.20, -.12), v=-.35)
    C['Voadora'] = clipe(.55, [(0, 's', d(fD=(-.08, .55, .15, 0, 0), fE=(.08, .45, .05, 0, .5), jD=(-.2, .6, 1), v=-.2)), (.28, 'o', vo), (.75, 's', vo), (1, 's', d(fE=(.08, .15, .12, 0, .3), fD=(-.10, .12, -.10, -.4, .5)))])
    ar = d(h=(0, .95, 0), q=(-.45, .10, 0), fE=(.08, .42, .20, 0, .55), fD=(-.12, .30, -.12, -.4, .7), jE=(.15, .5, 1), jD=(-.4, .4, 1), mE=(.20, 1.30, .36), mD=(-.22, 1.30, .22), v=-.30)
    C['Pulo'] = clipe(.80, [(0, 's', d(h=(0, .76, 0))), (.10, 'o', d(h=(0, .98, 0), fD=(-.11, .05, -.22, -.6, .7), v=.15)), (.42, 's', ar), (.85, 's', d(fE=(.08, .10, .18, 0, .2), fD=(-.11, .08, -.2, -.6, .45), v=-.25)), (1, 's', d(h=(0, .80, 0)))])
    C['Agachar'] = (1.2, 16, lambda x: monta({**GUARDA, **BAIXO, 'h': (0, .56 + .006 * np.sin(2 * np.pi * x), -.02)}), False)
    C['Defesa'] = (1.0, 12, lambda x: monta({**GUARDA, **DEF, 'h': (0, .87 + .004 * np.sin(2 * np.pi * x), -.05)}), False)
    BA = {**BAIXO, **d(h=(0, .55, -.05), mE=(.075, 1.17, .30), mD=(-.055, 1.13, .34), eE=(.25, -1, .5), eD=(-.25, -1, .5), dE=(.2, 0, 1), dD=(-.2, 0, 1), k=(.4, -.1, 0))}; C['DefesaBaixa'] = (1.0, 12, lambda x: monta({**GUARDA, **BA, 'v': .02 * np.sin(2 * np.pi * x)}), False)
    ro = d(h=(0, .88, -.12), q=(-.75, -.14, 0), c=(-.15, -.16, .05), p=(-.15, -.16, .05), k=(.1, -.75, .15), mE=(.26, 1.18, .30), mD=(-.28, 1.12, .12), gE=-.4, gD=-.4, fE=(.07, .02, .19, -.1, -.25), v=.18)
    C['DanoAlto'] = clipe(.40, [(0, 's', {}), (.22, 'o', ro), (.45, 's', ro), (1, 's', {})])
    ba = d(h=(0, .82, -.16), q=(-.45, .34, 0), c=(0, .30, 0), p=(0, .24, 0), k=(.4, .20, 0), mE=(.08, 1.02, .30), mD=(-.10, 1.00, .26), dE=(.3, .2, 1), dD=(-.3, .2, 1), gE=-.3, gD=-.3)
    C['DanoBaixo'] = clipe(.42, [(0, 's', {}), (.22, 'o', ba), (.5, 's', ba), (1, 's', {})])
    qa = d(h=(0, .92, -.15), q=(-.4, -.75, .1), c=(0, -.20, 0), p=(0, -.12, 0), k=(.2, -.3, 0), fE=(.14, .42, .38, 0, -.6), fD=(-.14, .28, .28, -.3, -.4), jE=(.2, 1, .4), jD=(-.4, 1, .4), mE=(.38, 1.42, .22), mD=(-.44, 1.30, .10), gE=.1, gD=.1, v=-.5)
    ba2 = {**CHAO, **d(h=(0, .20, -.42), fE=(.20, .40, .26, .2, -.6), fD=(-.12, .30, .32, -.4, -.8), mE=(.46, .36, -.66), mD=(-.44, .30, -.58), k=(.2, .4, 0))}
    C['Queda'] = clipe(.95, [(0, 's', ro), (.28, 'o', qa), (.55, 'i', CHAO), (.68, 'o', ba2), (.84, 'i', CHAO), (1, 's', CHAO)])
    se = d(h=(0, .20, -.36), q=(-.3, -.45, 0), c=(0, .15, 0), p=(0, .20, 0), k=(.3, .1, 0), fE=(.13, 0, .12, 0, 0), fD=(-.14, 0, .02, -.4, 0), jE=(.2, 1, .5), jD=(-.5, 1, .5), mE=(.30, .55, .05), mD=(-.34, .10, -.58), dD=(0, 1, 0), gD=.1, eD=(-1, .1, -.4))
    C['Levantar'] = clipe(.80, [(0, 's', CHAO), (.38, 's', se), (.68, 's', {**BAIXO, **d(h=(0, .52, -.08), mD=(-.22, .45, .10))}), (1, 's', {})])
    return C
def lanca(vem, sai, t=(.34, .50, .74)): return clipe(1.15, [(0, 's', {}), (t[0], 's', vem), (t[0] + .10, 's', vem), (t[1], 'o', sai), (t[2], 's', sai), (1, 's', {})])
def olhos_verdes():
    C = comuns()
    vem = d(h=(-.03, .78, -.12), q=(-1.0, .10, 0), c=(-.15, .10, 0), p=(-.15, .08, 0), k=(1.15, -.05, 0), mE=(-.14, 1.06, .02), mD=(-.26, 1.00, -.12), eE=(.5, -.6, .4), eD=(-1, .2, -.8), dE=(.4, .7, .6), dD=(-.6, -.6, -.3), gE=.15, gD=.15, fE=(.10, 0, .27, 0, 0), v=.1)
    sai = d(h=(0, .80, .14), q=(-.15, .12, 0), c=(0, .06, 0), p=(.02, .02, 0), k=(.10, -.08, 0), mE=(.085, 1.27, .74), mD=(-.075, 1.27, .74), eE=(1, -.5, 0), eD=(-1, -.5, 0), dE=(.35, 1, .1), dD=(-.35, 1, .1), gE=.6, gD=.6, fE=(.10, 0, .36, .1, 0), fD=(-.13, 0, -.32, -.5, .5), v=.3)
    C['Especial'] = lanca(vem, sai)
    br = d(h=(0, .955, 0), q=(-.15, 0, 0), c=(0, -.05, 0), p=(0, -.08, 0), k=(.12, -.15, 0), fE=(.13, 0, .05, .2, 0), fD=(-.13, 0, -.06, -.3, 0), mE=(.36, 1.02, .16), mD=(-.36, 1.02, .12), eE=(1, 0, -.4), eD=(-1, 0, -.4), dE=(1, .2, .2), dD=(-1, .2, .2))
    C['Vitoria'] = clipe(2.6, [(0, 's', {}), (.22, 's', {**br, **d(k=(.12, .30, 0))}), (.42, 'o', br), (1, 's', {**br, **d(p=(0, -.05, 0), h=(0, .953, 0))})]); return C
def relogio():
    C = comuns()
    vem = d(h=(0, .86, -.03), q=(-.35, .06, 0), c=(0, .06, 0), p=(.05, .08, 0), k=(.25, .28, 0), mE=(-.02, 1.20, .33), eE=(.8, -.7, 0), dE=(0, .9, .5), mD=(-.10, 1.36, .37), eD=(-1, .2, .1), dD=(-.1, 1, .2), gD=.1, v=.05)
    sai = d(h=(0, .84, .12), q=(-.70, .08, 0), c=(-.05, .05, 0), p=(-.10, .04, 0), k=(.78, -.04, 0), mE=(.0, 1.37, .82), eE=(.5, -1, 0), dE=(.1, 1, .1), gE=-1, mD=(-.045, 1.31, .54), eD=(-1, -.6, 0), dD=(-.9, -.1, .2), gD=-.5, fE=(.09, 0, .33, 0, 0), fD=(-.13, 0, -.31, -.7, .4), v=.2)
    C['Especial'] = lanca(vem, sai)
    lv = d(h=(0, .955, 0), q=(-.2, 0, 0), c=(0, -.04, 0), p=(0, -.06, -.05), k=(.2, -.28, 0), fE=(.13, 0, .05, .2, 0), fD=(-.13, 0, -.06, -.3, 0), mE=(.24, 1.93, .10), eE=(1, -.2, .2), dE=(-.3, 0, 1), mD=(-.30, 1.02, .10), eD=(-1, 0, -.3), dD=(-1, .1, .2))
    C['Vitoria'] = clipe(2.6, [(0, 's', {}), (.20, 's', {**lv, **d(h=(0, .84, 0), mE=(.12, 1.15, .30), k=(.2, .15, 0))}), (.36, 'o', lv), (1, 's', {**lv, **d(k=(.2, -.22, 0))})]); return C
