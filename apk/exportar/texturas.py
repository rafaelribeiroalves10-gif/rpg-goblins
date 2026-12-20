#!/usr/bin/env python3
"""Gera apk/web/src/texdata.js: as texturas do jogo (estilo cartoon quando existe, senão Poeira Pintada) em base64,
com o tamanho do ladrilho em studs e a cor média (iguais a roblox/src/shared/Texturas.luau). Só leitura do Roblox."""
import base64, os, re, json
from PIL import Image
AQUI = os.path.dirname(os.path.abspath(__file__))
R = os.path.join(AQUI, "..", "..", "roblox")
man = open(os.path.join(R, "src", "shared", "Texturas.luau"), encoding="utf-8").read()
tex = {}
for m in re.finditer(r'(\w+) = \{ arquivo = "([^"]+)", largura = (\d+), altura = (\d+), studs = ([\d.]+), quadros = (\d+)', man):
    n, arq, w, h, st, q = m.groups()
    cart = os.path.join(R, "texturas", "cartoon", arq)
    cam = cart if os.path.exists(cart) else os.path.join(R, "texturas", arq)
    im = Image.open(cam).convert("RGBA")
    px = [p for p in im.get_flattened_data() if p[3] > 0]
    cor = [round(sum(p[i] for p in px) / len(px)) / 255 for i in range(3)]
    tex[n] = dict(uri="data:image/png;base64," + base64.b64encode(open(cam, "rb").read()).decode(), w=im.size[0], h=im.size[1],
                  studs=float(st), q=int(q), cor=cor, cartoon=cam == cart)
open(os.path.join(AQUI, "..", "web", "src", "texdata.js"), "w").write("export default " + json.dumps(tex) + ";\n")
print(len(tex), "texturas,", sum(t["cartoon"] for t in tex.values()), "no estilo cartoon")
