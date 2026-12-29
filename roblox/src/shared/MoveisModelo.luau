--!strict
-- Kit de móveis e tralha do quartel, em peças que podem ficar INCLINADAS (lona em ângulo, encosto de maca, porta
-- entreaberta). Cada função desenha em volta de um quadro `q` (CFrame): origem no chão, no meio do móvel; costas para
-- -Z, frente para +Z. Medidas em studs; as posições são o CENTRO da peça. Quem põe no mapa é o sistema Quartel.
local Types = require(script.Parent.Types)
local Letras = require(script.Parent.Letras)

export type Peca = { cf: CFrame, s: Vector3, c: Color3, mat: Enum.Material?, solido: boolean, cil: boolean?, fixa: boolean?, uso: string? } -- uso: o que dá para fazer ali (sistema Casas: cama, sofa, pia, fogao, luz, horta, poco), no meio da peça, de frente para o +Z dela; cil: cilindro deitado no X da peça; fixa: nunca some de longe
export type Lista = { Peca }
-- o que abre e fecha (porta, gaveta, tampa): cada folha gira ou corre em volta do `pivo`; as peças vêm na posição fechada.
-- abre: do fechado para o aberto; contra: o mesmo para o outro lado (porta: abre para longe de quem mexeu)
export type Folha = { pivo: CFrame, abre: CFrame, contra: CFrame?, pecas: Lista }
export type Abre = {
	nome: string, porta: boolean, som: string, folhas: { Folha }, aviso: Vector3,
	aberto: boolean?, -- começa aberta
	tranca: boolean?, -- porta de casa: dá para trancar por dentro (lado -Z)
	vao: { cf: CFrame, s: Vector3 }?, -- só porta: o vão por onde os zumbis podem querer passar
	tipo: string?, itens: { CFrame }?, tam: number?, -- móvel de vasculhar: o que tem dentro, onde aparece e de que tamanho
}
export type Abres = { Abre }
export type Bloco = (x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?, rx: number?, ry: number?, rz: number?, cil: boolean?) -> ()
type Sorteio = (number, number) -> number

local Moveis = {}

local hex = Color3.fromHex
local M = Enum.Material
local rad = math.rad
local OLIVA, OLIVA_ESC, OLIVA_CL, LONA, LONA_ESC = hex("#5c6339"), hex("#3f4528"), hex("#7b8052"), hex("#6b6e48"), hex("#565a3a")
local FERRO, FERRO_CL, CROMO, PRETO, BRANCO = hex("#3a3d41"), hex("#7d838a"), hex("#b4babf"), hex("#1c1d1f"), hex("#e2ddcf")
local LENCOL, LENCOL_S, COLCHAO, MADEIRA, MAD_ESC = hex("#dcd8cb"), hex("#bdb8a8"), hex("#a9a288"), hex("#8a6238"), hex("#5f4328")
local VERMELHO, AMARELO, AZUL, VERDE_AGUA, SANGUE, PAPELAO = hex("#a83228"), hex("#d8a62a"), hex("#4a7fa8"), hex("#9fb8b0"), hex("#6e2620"), hex("#a88a5c")

local function pincel(L: Lista, q: CFrame): (Bloco, Bloco)
	local function faz(solido: boolean): Bloco
		return function(x, y, z, sx, sy, sz, c, mat, rx, ry, rz, cil)
			local cf = q * CFrame.new(x, y, z)
			if rx or ry or rz then cf = cf * CFrame.Angles(0, rad(ry or 0), 0) * CFrame.Angles(rad(rx or 0), 0, rad(rz or 0)) end
			table.insert(L, { cf = cf, s = Vector3.new(sx, sy, sz), c = c, mat = mat, solido = solido, cil = cil })
		end
	end
	return faz(true), faz(false)
end
Moveis.pincel = pincel

-- folha nova com os pincéis no quadro da dobradiça
local function folha(pivo: CFrame, abre: CFrame, contra: CFrame?): (Folha, Bloco, Bloco)
	local L: Lista = {}
	local S, V = pincel(L, pivo)
	return { pivo = pivo, abre = abre, contra = contra, pecas = L }, S, V
end
Moveis.folha = folha
-- põe um móvel de vasculhar na lista: `itens` são os pontos (no quadro do móvel) onde o que tem dentro aparece
local function guarda(A: Abres, q: CFrame, nome: string, tipo: string?, som: string, aviso: Vector3, tam: number, folhas: { Folha }, itens: { Vector3 })
	local c: { CFrame } = {}
	for _, i in itens do table.insert(c, q * CFrame.new(i)) end
	table.insert(A, { nome = nome, porta = false, som = som, folhas = folhas, aviso = q * aviso, tipo = tipo, itens = c, tam = tam })
end
Moveis.guarda = guarda

-- eixo: "x", "y" ou "z"
local function cilindro(B: Bloco, x: number, y: number, z: number, raio: number, comp: number, eixo: string, c: Color3, mat: Enum.Material?)
	B(x, y, z, comp, raio * 2, raio * 2, c, mat, 0, if eixo == "z" then 90 else 0, if eixo == "y" then 90 else 0, true)
end
Moveis.cilindro = cilindro

-- ponto de uso: uma peça invisível no lugar em que a pessoa mexe, deita ou senta (quem faz funcionar é o sistema Casas)
local function usar(L: Lista, q: CFrame, uso: string, x: number, y: number, z: number)
	table.insert(L, { cf = q * CFrame.new(x, y, z), s = Vector3.one * 0.2, c = FERRO, solido = false, uso = uso })
end
Moveis.usar = usar

-- texto num quadro (lido de +Z), centrado em (x, y, z)
local function texto(L: Lista, q: CFrame, txt: string, x: number, y: number, z: number, px: number, cor: Color3)
	local cx: { Types.Caixa } = {}
	Letras.escrever(cx, txt, x, y, z, px, 0.05, 1, cor)
	for _, b in cx do table.insert(L, { cf = q * CFrame.new(b.o + b.s / 2), s = b.s, c = b.c, mat = b.mat, solido = false }) end
end
Moveis.texto = texto

-- ============================== dormir ==============================
-- cama feita (1), revirada (2) ou só o colchão manchado (3), em cima de um estrado na altura `y`; 3.3 x 7
local function roupaDeCama(V: Bloco, S: Bloco, y: number, estado: number, manta: Color3)
	S(0, y + 0.32, 0, 3.2, 0.64, 7, COLCHAO, M.Fabric)
	for _, x in { -1.61, 1.61 } do V(x, y + 0.52, 0, 0.06, 0.08, 7.02, LENCOL_S, M.Fabric); V(x, y + 0.12, 0, 0.06, 0.08, 7.02, LENCOL_S, M.Fabric) end
	if estado == 3 then
		for k = -2, 2 do V(k * 0.6, y + 0.66, 0, 0.12, 0.03, 6.8, hex("#8b94a3"), M.Fabric) end -- listras do colchão
		V(0.3, y + 0.67, 0.9, 1.7, 0.03, 2, SANGUE, nil, 0, 20, 0); V(-0.5, y + 0.67, -0.6, 0.8, 0.03, 0.9, SANGUE, nil, 0, -15, 0)
		return
	end
	V(0, y + 0.68, 0, 3.26, 0.1, 6.9, LENCOL, M.Fabric)
	-- travesseiro fofo: miolo alto e beirada baixa
	local tx, tr = if estado == 2 then 0.35 else 0, if estado == 2 then 17 else 0
	V(tx, y + 0.86, -2.65, 2.5, 0.3, 1.35, BRANCO, M.Fabric, -6, tr, 0); V(tx, y + 1.02, -2.65, 2, 0.24, 0.95, BRANCO, M.Fabric, -6, tr, 0); V(tx, y + 0.98, -2.62, 0.5, 0.2, 0.7, LENCOL_S, M.Fabric, -6, tr, 0)
	if estado == 1 then
		V(0, y + 0.8, 1.05, 3.4, 0.16, 4.9, manta, M.Fabric); V(0, y + 0.84, -1.15, 3.42, 0.2, 0.75, LENCOL, M.Fabric) -- manta e a dobra do lençol
		for _, x in { -1.72, 1.72 } do V(x, y + 0.36, 1.05, 0.1, 0.84, 4.9, manta:Lerp(PRETO, 0.12), M.Fabric) end
		V(0, y + 0.4, 3.52, 3.4, 0.8, 0.1, manta:Lerp(PRETO, 0.12), M.Fabric); V(0, y + 0.89, 2.5, 3.42, 0.04, 0.3, AMARELO:Lerp(manta, 0.5), M.Fabric)
	else -- manta embolada, caindo de um lado
		V(-0.5, y + 0.82, 1.6, 2.5, 0.2, 3.3, manta, M.Fabric, 0, 14, 3); V(-0.2, y + 1.02, 0.5, 2.4, 0.4, 0.8, manta:Lerp(BRANCO, 0.08), M.Fabric, 0, -18, 6); V(0.2, y + 1, 1.7, 1.9, 0.34, 0.7, manta:Lerp(PRETO, 0.1), M.Fabric, 0, 24, -5)
		V(-1.82, y + 0.05, 1.7, 0.14, 1.7, 2.6, manta:Lerp(PRETO, 0.12), M.Fabric, 0, 0, -7); V(0.9, y + 0.76, 0.4, 1, 0.08, 1.6, LENCOL_S, M.Fabric, 0, 30, 0)
	end
end

-- beliche de ferro: cabeceira em -Z; 3.7 x 7.5 x 7.4
function Moveis.beliche(L: Lista, q: CFrame, baixo: number, cima: number, r: Sorteio)
	local S, V = pincel(L, q)
	for _, x in { -1.75, 1.75 } do
		for _, z in { -3.65, 3.65 } do
			S(x, 3.6, z, 0.26, 7.2, 0.26, OLIVA_ESC, M.Metal); V(x, 7.26, z, 0.34, 0.14, 0.34, FERRO_CL, M.Metal); V(x, 0.08, z, 0.38, 0.16, 0.38, PRETO)
		end
		for _, y in { 1.25, 4.75 } do V(x, y, 0, 0.18, 0.34, 7.2, OLIVA, M.Metal) end
	end
	for _, z in { -3.65, 3.65 } do -- cabeceira e pés: travessas e barrinhas
		for _, y in { 1.25, 2.7, 4.75, 6.4 } do V(0, y, z, 3.4, 0.2, 0.18, OLIVA, M.Metal) end
		for _, x in { -0.85, 0, 0.85 } do V(x, 1.95, z, 0.12, 1.3, 0.12, OLIVA_CL, M.Metal); V(x, 5.55, z, 0.12, 1.5, 0.12, OLIVA_CL, M.Metal) end
	end
	for _, y in { 1.2, 4.7 } do for k = -3, 3 do V(0, y, k * 1.02, 3.4, 0.08, 0.16, FERRO_CL, M.Metal) end end -- estrado
	roupaDeCama(V, S, 1.4, baixo, OLIVA); roupaDeCama(V, S, 4.9, cima, if r(0, 1) < 0.3 then hex("#6b6558") else OLIVA)
	V(1.85, 6.1, -0.4, 0.14, 0.14, 4, FERRO_CL, M.Metal); for _, z in { -2.3, 1.5 } do V(1.85, 5.5, z, 0.14, 1.3, 0.14, FERRO_CL, M.Metal) end -- proteção de cima
	for _, z in { 2.1, 3.3 } do V(1.95, 3, z, 0.12, 5.6, 0.12, FERRO_CL, M.Metal, 0, 0, -3) end -- escadinha
	for k = 0, 3 do V(1.98 + 0.05 * k, 1.1 + k * 1.15, 2.7, 0.12, 0.12, 1.2, CROMO, M.Metal) end
	V(0, 2.1, 3.77, 1.1, 0.5, 0.05, BRANCO); V(-0.1, 2.1, 3.81, 0.7, 0.08, 0.03, PRETO) -- plaquinha com o nome
	if r(0, 1) < 0.6 then -- farda pendurada no pé da cama
		V(-0.9, 5.75, 3.86, 1.5, 1.5, 0.14, OLIVA_CL, M.Fabric, 3, 0, 2); V(-1.75, 5.8, 3.86, 0.45, 1.1, 0.14, OLIVA, M.Fabric, 0, 0, -10); V(-0.05, 5.8, 3.86, 0.45, 1.1, 0.14, OLIVA, M.Fabric, 0, 0, 12)
	end
	for k, x in { -0.9, -0.35 } do V(x, 0.2, 2.6, 0.42, 0.24, 1.1, PRETO, nil, 0, k * 9, 0); V(x, 0.55, 2.25, 0.42, 0.55, 0.42, hex("#2b2622"), nil, 0, k * 9, 0) end -- coturnos
	usar(L, q, "cama", 0, 2.1, 0)
end

-- cama de solteiro de ferro (oficiais); 3.7 x 7.5
function Moveis.cama(L: Lista, q: CFrame, estado: number, manta: Color3)
	local S, V = pincel(L, q)
	for _, z in { -3.65, 3.65 } do
		local h = if z < 0 then 4.2 else 2.8
		for _, x in { -1.75, 1.75 } do V(x, h / 2, z, 0.24, h, 0.24, FERRO, M.Metal); V(x, h + 0.1, z, 0.34, 0.24, 0.34, AMARELO, M.Metal) end
		for _, y in { 1.3, h - 0.2 } do V(0, y, z, 3.4, 0.18, 0.16, FERRO, M.Metal) end; for k = -2, 2 do V(k * 0.6, (h + 1.1) / 2, z, 0.1, h - 1.4, 0.1, FERRO_CL, M.Metal) end
	end
	for _, x in { -1.7, 1.7 } do V(x, 1.25, 0, 0.18, 0.34, 7.2, FERRO, M.Metal) end
	roupaDeCama(V, S, 1.4, estado, manta)
	V(-0.7, 0.18, 3, 0.45, 0.26, 1.1, PRETO, nil, 0, 8, 0); V(0, 0.18, 3, 0.45, 0.26, 1.1, PRETO, nil, 0, -5, 0)
	usar(L, q, "cama", 0, 2.1, 0)
end

-- baú de ferro/madeira aos pés da cama; 2.8 x 1.5 x 1.5
function Moveis.bau(L: Lista, q: CFrame, aberto: boolean, A: Abres?)
	local S, V = pincel(L, q)
	for _, x in { -1.38, 1.38 } do V(x, 0.65, 0, 0.12, 1.34, 1.56, FERRO, M.Metal) end
	for _, x in { -0.7, 0.7 } do V(x, 0.98, 0.78, 0.24, 0.5, 0.08, CROMO, M.Metal) end; V(0, 0.7, 0.78, 0.9, 0.36, 0.04, BRANCO)
	if A then -- oco, com a tampa solta
		S(0, 0.1, 0, 2.8, 0.2, 1.5, OLIVA, M.Wood); for _, z in { -0.69, 0.69 } do S(0, 0.7, z, 2.8, 1.2, 0.12, OLIVA, M.Wood) end; for _, x in { -1.33, 1.33 } do S(x, 0.7, 0, 0.12, 1.2, 1.3, OLIVA, M.Wood) end
		V(-0.6, 0.35, 0, 1.2, 0.3, 1.1, OLIVA_CL, M.Fabric, 0, 6, 0); V(0.7, 0.32, 0, 1, 0.24, 1, BRANCO, M.Fabric, 0, -8, 0)
		local f, _, P = folha(q * CFrame.new(0, 1.32, -0.76), CFrame.Angles(rad(-98), 0, 0))
		P(0, 0.09, 0.76, 2.9, 0.18, 1.62, OLIVA_ESC, M.Wood); for _, x in { -0.7, 0.7 } do P(x, 0.02, 1.58, 0.26, 0.3, 0.06, CROMO, M.Metal) end
		guarda(A, q, "Baú", "bau", "madeira", Vector3.new(0, 1.4, 0.7), 0.9, { f }, { Vector3.new(-0.65, 0.5, 0), Vector3.new(0.65, 0.5, 0) })
		return
	end
	S(0, 0.65, 0, 2.8, 1.3, 1.5, OLIVA, M.Wood)
	if aberto then
		V(0, 2, -0.85, 2.84, 0.2, 1.5, OLIVA_ESC, M.Wood, -76, 0, 0); V(0, 1.32, 0, 2.5, 0.06, 1.2, PRETO); V(-0.5, 1.42, 0.05, 1.1, 0.22, 0.9, OLIVA_CL, M.Fabric, 0, 12, 0); V(0.7, 1.42, 0, 0.8, 0.2, 0.8, BRANCO, M.Fabric, 0, -20, 0)
	else
		V(0, 1.38, 0, 2.9, 0.18, 1.6, OLIVA_ESC, M.Wood)
	end
end

-- armário de aço de duas portas; 3 x 6.8 x 1.8
function Moveis.armario(L: Lista, q: CFrame, aberto: boolean, r: Sorteio, A: Abres?, pintura: Color3?, tipo: string?)
	local S, V = pincel(L, q)
	local cor = pintura or FERRO_CL:Lerp(OLIVA, 0.35)
	local mat = if pintura then M.Wood else M.Metal
	S(0, 3.5, -0.8, 3, 6.6, 0.12, cor, mat); for _, x in { -1.45, 1.45 } do S(x, 3.5, 0, 0.12, 6.6, 1.7, cor, mat) end
	S(0, 6.8, 0, 3.1, 0.14, 1.8, cor, mat); S(0, 0.2, 0, 3, 0.16, 1.7, cor, mat); V(0, 3.5, 0, 0.1, 6.5, 1.6, cor, mat)
	for _, x in { -1.3, 1.3 } do V(x, 0.06, 0, 0.24, 0.12, 1.4, PRETO) end
	if A then -- as duas portas abrem; de um lado prateleiras, do outro o cabide
		for _, y in { 2.4, 4.6 } do V(-0.72, y, 0, 1.36, 0.1, 1.5, cor, mat) end
		V(0.73, 5.5, 0, 1.3, 0.08, 1.5, cor, mat); V(0.73, 5.1, 0, 1.3, 0.1, 0.1, CROMO, M.Metal); V(0.55, 3.8, 0, 0.35, 2.4, 1.2, OLIVA, M.Fabric, 0, 6, 0); V(0.95, 3.9, 0, 0.3, 2.2, 1.1, if pintura then AZUL else OLIVA_ESC, M.Fabric); V(0.7, 0.5, 0.2, 0.9, 0.4, 1, PRETO)
		local fs: { Folha } = {}
		for _, l in { -1, 1 } do
			local d, _, P = folha(q * CFrame.new(l * 1.44, 3.5, 0.86), CFrame.Angles(0, rad(l * 112), 0))
			P(-l * 0.71, 0, 0, 1.4, 6.4, 0.1, cor, mat); for i = 0, 3 do P(-l * 0.71, 2.2 - i * 0.24, 0.07, 0.9, 0.09, 0.05, FERRO, M.Metal) end; for i = 0, 1 do P(-l * 0.71, -2.5 - i * 0.24, 0.07, 0.9, 0.09, 0.05, FERRO, M.Metal) end
			P(-l * 1.22, 0, 0.1, 0.12, 0.7, 0.12, CROMO, M.Metal); if not pintura then P(-l * 0.71, 1, 0.07, 0.5, 0.34, 0.04, BRANCO) end
			table.insert(fs, d)
		end
		guarda(A, q, if pintura then "Guarda-roupa" else "Armário", tipo or "armario", if pintura then "madeira" else "metal", Vector3.new(0, 3.4, 1), 0.85, fs, { Vector3.new(-0.72, 2.46, 0.2), Vector3.new(-0.72, 4.66, 0.2), Vector3.new(-0.72, 0.3, 0.2) })
	end
	for k, x in { -0.73, 0.73 } do
		if A then break end
		if aberto and k == 2 then
			V(1.78, 3.5, 1.45, 0.1, 6.4, 1.4, cor, mat, 0, 25, 0); V(0.73, 5.5, 0, 1.3, 0.08, 1.5, FERRO_CL, M.Metal)
			V(0.73, 5.1, 0, 1.3, 0.1, 0.1, CROMO, M.Metal); V(0.55, 3.8, 0, 0.35, 2.4, 1.2, OLIVA, M.Fabric, 0, 6, 0); V(0.95, 3.9, 0, 0.3, 2.2, 1.1, OLIVA_ESC, M.Fabric) -- fardas no cabide
			V(0.7, 0.5, 0.2, 0.9, 0.4, 1, PRETO); V(0.6, 5.8, 0, 0.8, 0.5, 0.9, PAPELAO, M.Cardboard)
		else
			S(x, 3.5, 0.83, 1.38, 6.4, 0.1, cor, mat)
			for i = 0, 3 do V(x, 5.7 - i * 0.24, 0.9, 0.9, 0.09, 0.05, FERRO, M.Metal) end; for i = 0, 1 do V(x, 1 - i * 0.24, 0.9, 0.9, 0.09, 0.05, FERRO, M.Metal) end
			V(x + (if k == 1 then 0.5 else -0.5), 3.5, 0.92, 0.12, 0.7, 0.12, CROMO, M.Metal); V(x, 4.5, 0.9, 0.5, 0.34, 0.04, BRANCO)
		end
	end
	if r(0, 1) < 0.5 then V(-0.4, 7.1, 0, 1.7, 0.5, 1.2, MAD_ESC, M.Fabric, 0, 10, 0); V(-0.4, 7.4, 0, 0.5, 0.14, 0.2, PRETO) -- mala
	else cilindro(V, 0.5, 7.1, 0, 0.55, 0.45, "y", OLIVA, M.Metal); V(0.5, 7.35, 0, 0.7, 0.16, 0.7, OLIVA, M.Metal) end -- capacete velho
end

-- cama de hospital: cabeceira em -Z, encosto levantado; 3.6 x 7.8
function Moveis.camaHospital(L: Lista, q: CFrame, usada: boolean)
	local S, V = pincel(L, q)
	for _, x in { -1.45, 1.45 } do
		for _, z in { -3, 3 } do V(x, 0.95, z, 0.2, 1.3, 0.2, CROMO, M.Metal); cilindro(V, x, 0.28, z, 0.28, 0.18, "x", PRETO) end
		V(x, 1.55, 0, 0.2, 0.24, 7, CROMO, M.Metal)
		for _, y in { 2.7, 3.1 } do V(x * 1.17, y, 0.9, 0.1, 0.12, 3.2, CROMO, M.Metal) end; for k = 0, 3 do V(x * 1.17, 2.5, -0.55 + k * 0.98, 0.1, 1.3, 0.1, CROMO, M.Metal) end -- grade lateral
	end
	S(0, 1.75, 0, 3.1, 0.24, 7.2, FERRO_CL, M.Metal); V(0, 1, 0, 0.3, 1.2, 4, FERRO, M.Metal, 18, 0, 0) -- estrado e a sanfona
	S(0, 2.18, 1.2, 3.1, 0.6, 4.6, hex("#c7d2d2"), M.Fabric); S(0, 2.85, -2.15, 3.1, 0.55, 2.9, hex("#c7d2d2"), M.Fabric, 32, 0, 0) -- colchão dobrado
	V(0, 2.52, 1.3, 3.2, 0.08, 4.4, BRANCO, M.Fabric); V(0, 3.13, -2, 3.16, 0.08, 2.8, BRANCO, M.Fabric, 32, 0, 0)
	V(0, 3.72, -2.75, 2.3, 0.4, 1.1, BRANCO, M.Fabric, 32, 0, 0); V(0, 3.9, -2.75, 1.7, 0.2, 0.8, LENCOL, M.Fabric, 32, 0, 0) -- travesseiro
	S(0, 2.6, -3.72, 3.5, 2.6, 0.24, hex("#d9d3c2"), M.Plastic); V(0, 3.95, -3.72, 3.5, 0.2, 0.34, VERDE_AGUA, M.Plastic); S(0, 2.2, 3.72, 3.5, 1.8, 0.24, hex("#d9d3c2"), M.Plastic); V(0, 3.15, 3.72, 3.5, 0.2, 0.34, VERDE_AGUA, M.Plastic)
	V(0, 2.4, 3.9, 1, 1.2, 0.06, MADEIRA, M.Wood, -6, 0, 0); V(0, 2.38, 3.95, 0.8, 1, 0.04, BRANCO, nil, -6, 0, 0); V(0, 2.95, 3.96, 0.4, 0.12, 0.08, CROMO, M.Metal) -- prancheta
	if usada then
		V(0.4, 2.64, 1.9, 2.7, 0.2, 2.6, VERDE_AGUA, M.Fabric, 0, -12, 3); V(-0.3, 2.78, 0.9, 2, 0.34, 0.7, VERDE_AGUA:Lerp(PRETO, 0.08), M.Fabric, 0, 20, -4); V(1.72, 1.9, 2.1, 0.1, 1.3, 2, VERDE_AGUA:Lerp(PRETO, 0.12), M.Fabric, 0, 0, 5)
		V(-0.5, 2.58, 0.1, 1.5, 0.03, 1.3, SANGUE, nil, 0, 15, 0); V(0.4, 3.19, -1.7, 0.9, 0.03, 0.8, SANGUE, nil, 32, 0, 0)
	else
		V(0, 2.6, 1.7, 3.3, 0.14, 3.6, VERDE_AGUA, M.Fabric); V(0, 2.64, -0.25, 3.32, 0.16, 0.6, BRANCO, M.Fabric); for _, x in { -1.66, 1.66 } do V(x, 2.25, 1.7, 0.08, 0.8, 3.6, VERDE_AGUA:Lerp(PRETO, 0.1), M.Fabric) end
	end
	usar(L, q, "cama", 0, 3.1, 0)
end

-- suporte de soro com a bolsa e a mangueira; e criado-mudo com monitor
function Moveis.soro(L: Lista, q: CFrame)
	local _, V = pincel(L, q)
	for k = 0, 2 do V(0, 0.16, 0, 0.12, 0.12, 1.7, FERRO_CL, M.Metal, 0, k * 60, 0) end
	V(0, 3.2, 0, 0.12, 6.2, 0.12, CROMO, M.Metal); V(0, 6.3, 0, 1.3, 0.1, 0.1, CROMO, M.Metal)
	V(0.55, 5.7, 0, 0.6, 0.95, 0.2, hex("#cfe0e2"), M.Glass); V(0.55, 5.45, 0, 0.5, 0.45, 0.22, hex("#e0b0a0")); V(-0.55, 5.8, 0, 0.5, 0.8, 0.18, SANGUE:Lerp(VERMELHO, 0.4), M.Glass)
	V(0.7, 4.1, 0.2, 0.06, 2.4, 0.06, hex("#dfe6e6"), nil, 8, 0, 6); V(0.95, 2.95, 0.7, 0.06, 0.06, 1.3, hex("#dfe6e6"), nil, 20, 20, 0)
end
-- fileira de gavetas numa frente (`z`) de largura w: `ys` é o meio de cada uma, de cima para baixo. Abrem em escadinha
local function gavetas(A: Abres, q: CFrame, nome: string, tipo: string, som: string, z: number, w: number, fundo: number, alt: number, ys: { number }, cor: Color3, mat: Enum.Material)
	local fs: { Folha }, itens: { Vector3 } = {}, {}
	local n = #ys
	for k, y in ys do
		local corre = math.min(fundo - 0.2, fundo * 0.45 + (k - 1) * 0.55)
		local f, _, P = folha(q * CFrame.new(0, y, z), CFrame.new(0, 0, corre))
		P(0, 0, 0.03, w - 0.16, alt - 0.08, 0.08, cor, mat); P(0, 0.08, 0.12, math.min(0.8, w * 0.4), 0.1, 0.1, CROMO, M.Metal)
		P(0, -alt / 2 + 0.1, -fundo / 2, w - 0.3, 0.06, fundo - 0.1, cor:Lerp(PRETO, 0.35), mat); for _, l in { -1, 1 } do P(l * (w / 2 - 0.16), -0.05, -fundo / 2, 0.06, alt * 0.66, fundo - 0.1, cor:Lerp(PRETO, 0.2), mat) end
		table.insert(fs, f)
		if n - k < 3 then table.insert(itens, Vector3.new(0, y - alt / 2 + 0.14, z + corre - (if k == 1 then corre / 2 else 0.32))) end
	end
	guarda(A, q, nome, tipo, som, Vector3.new(0, ys[1], z + 0.2), math.min(0.62, w * 0.6), fs, itens)
end
Moveis.gavetas = gavetas

function Moveis.criado(L: Lista, q: CFrame, monitor: boolean, A: Abres?, tipo: string?)
	local S, V = pincel(L, q)
	S(0, 1.4, 0, 1.7, 2.4, 1.6, hex("#d6d1c2"), M.Metal); V(0, 2.66, 0, 1.84, 0.14, 1.74, FERRO_CL, M.Metal)
	if A then gavetas(A, q, "Criado-mudo", tipo or "criado", "metal", 0.82, 1.66, 1.4, 0.86, { 2.05, 1.1 }, BRANCO, M.Metal)
	else for _, y in { 2.05, 1.1 } do V(0, y, 0.83, 1.5, 0.8, 0.06, BRANCO, M.Metal); V(0, y + 0.1, 0.89, 0.6, 0.1, 0.08, CROMO, M.Metal) end end
	for _, x in { -0.7, 0.7 } do V(x, 0.1, 0.6, 0.2, 0.2, 0.2, PRETO); V(x, 0.1, -0.6, 0.2, 0.2, 0.2, PRETO) end
	if monitor then
		V(0, 3.45, -0.1, 1.4, 1.2, 0.8, BRANCO, M.Plastic, -8, 0, 0); V(0, 3.5, 0.32, 1.1, 0.8, 0.06, hex("#15241c"), M.Glass, -8, 0, 0)
		for k = 0, 4 do V(-0.4 + k * 0.2, 3.5 + (if k == 2 then 0.18 else 0), 0.37, 0.18, 0.06, 0.03, hex("#4fd07a"), M.Neon, 0, 0, if k == 1 then 60 elseif k == 3 then -60 else 0) end
	else
		cilindro(V, -0.4, 2.95, 0.1, 0.18, 0.45, "y", BRANCO, M.Plastic); V(0.35, 2.8, 0, 0.9, 0.12, 0.7, CROMO, M.Metal, 0, 15, 0); V(0.3, 2.9, 0, 0.6, 0.08, 0.1, FERRO, M.Metal, 0, 35, 0)
	end
end

-- maca de campanha: lona em duas varas, pernas em X; 2.8 x 7
function Moveis.maca(L: Lista, q: CFrame, estado: number)
	local S, V = pincel(L, q)
	for _, x in { -1.3, 1.3 } do V(x, 1.75, 0, 0.18, 0.18, 7.4, MAD_ESC, M.Wood) end
	for _, z in { -2.6, 0, 2.6 } do V(0, 0.85, z, 0.14, 2.9, 0.14, MADEIRA, M.Wood, 0, 0, 54); V(0, 0.85, z + 0.16, 0.14, 2.9, 0.14, MADEIRA, M.Wood, 0, 0, -54) end
	S(0, 1.66, 0, 2.5, 0.12, 6.8, OLIVA_CL, M.Fabric); V(0, 1.75, 2.4, 2.3, 0.06, 0.1, LONA_ESC, M.Fabric); V(0, 1.75, -1.6, 2.3, 0.06, 0.1, LONA_ESC, M.Fabric)
	if estado == 1 then -- saco de dormir aberto
		V(0, 1.9, 0.5, 2.1, 0.32, 5.2, OLIVA_ESC, M.Fabric); for k = -2, 2 do V(0, 2.08, 0.5 + k, 2.12, 0.05, 0.12, OLIVA, M.Fabric) end; V(0.5, 2.12, -1.4, 1.5, 0.14, 1.6, hex("#a4552e"), M.Fabric, 0, 18, 8); V(0, 2, -2.8, 1.7, 0.36, 0.9, BRANCO, M.Fabric)
	elseif estado == 2 then -- cobertor enrolado nos pés
		cilindro(V, 0, 2.05, 2.7, 0.42, 2, "x", OLIVA, M.Fabric); for _, x in { -0.6, 0.6 } do V(x, 2.05, 2.7, 0.1, 0.9, 0.9, MAD_ESC, M.Fabric, 45, 0, 0) end; V(0, 1.92, -2.8, 1.8, 0.32, 0.9, LENCOL, M.Fabric)
	else V(0.2, 1.74, 0.2, 1.4, 0.04, 2.2, SANGUE, nil, 0, 10, 0); V(-0.2, 1.92, -2.8, 1.7, 0.3, 0.9, LENCOL, M.Fabric, 0, 12, 0) end
end

-- ============================== barracas ==============================
-- parede em triângulo/cumeeira feita de tiras (a lona do telhado cobre os cantos)
local function oitao(V: Bloco, z: number, y0: number, meia: number, alt: number, c: Color3, vao: number)
	local n = math.max(6, math.floor(alt / 0.6))
	for k = 0, n - 1 do
		local w = meia * (1 - (k + 0.75) / n)
		local y = y0 + (k + 0.5) * alt / n
		if vao > 0 and w > vao / 2 and k < n * 0.72 then
			local m = w - vao / 2
			V(-(vao / 2 + m / 2), y, z, m, alt / n + 0.04, 0.14, c, M.Fabric); V(vao / 2 + m / 2, y, z, m, alt / n + 0.04, 0.14, c, M.Fabric)
		else V(0, y, z, 2 * w, alt / n + 0.04, 0.14, c, M.Fabric) end
	end
	-- barra inclinada embaixo do telhado: esconde os degraus das tiras
	local ang, comp = math.atan2(alt, meia), math.sqrt(meia * meia + alt * alt)
	for _, l in { -1, 1 } do V(l * (meia / 2 - 0.45 * math.sin(ang)), y0 + alt / 2 - 0.45 * math.cos(ang), z, comp - 0.6, 0.9, 0.18, c, M.Fabric, 0, 0, -l * math.deg(ang)) end
end
local function estaca(V: Bloco, x0: number, y0: number, z0: number, x1: number, z1: number) -- corda esticada até a estaca
	local dx, dz = x1 - x0, z1 - z0
	local h = math.sqrt(dx * dx + dz * dz)
	V((x0 + x1) / 2, y0 / 2 + 0.15, (z0 + z1) / 2, 0.07, 0.07, math.sqrt(h * h + y0 * y0), hex("#cbbf9d"), M.Fabric, math.deg(math.atan2(y0, h)), math.deg(math.atan2(dx, dz)), 0)
	V(x1, 0.35, z1, 0.18, 0.9, 0.18, MAD_ESC, M.Wood, 18, math.deg(math.atan2(dx, dz)), 0)
end

-- barraca de soldado: duas águas até o chão, 12.4 x 12, entrada em +Z com as abas abertas
function Moveis.barraca(L: Lista, q: CFrame, cor: number, r: Sorteio)
	local S, V = pincel(L, q)
	local c = if cor == 1 then LONA elseif cor == 2 then LONA:Lerp(hex("#8a7d58"), 0.45) else OLIVA
	local ce = c:Lerp(PRETO, 0.18)
	local MW, H, C = 6, 9.4, 12
	local ang, comp = math.deg(math.atan2(H, MW)), math.sqrt(MW * MW + H * H) + 0.3
	V(0, 0.06, 0, 11.4, 0.1, C - 0.4, ce, M.Fabric) -- lona do chão
	for _, l in { -1, 1 } do
		local x = l * MW / 2
		S(x, H / 2, 0, comp, 0.18, C, c, M.Fabric, 0, 0, -l * ang)
		-- costuras, barra de baixo dobrada e a aba da janela enrolada
		for _, z in { -C / 2 + 0.15, -C / 6, C / 6, C / 2 - 0.15 } do V(x + l * 0.11, H / 2 + 0.07, z, comp, 0.08, 0.2, ce, M.Fabric, 0, 0, -l * ang) end
		V(l * (MW + 0.25), 0.12, 0, 1, 0.12, C + 0.2, ce, M.Fabric, 0, 0, -l * 6); for k = -2, 2 do V(l * (MW + 0.45), 0.3, k * 2.4 + 0.3, 0.8, 0.4, 1.3, hex("#7a6a50"), M.Ground, 0, k * 13, 0) end -- terra e pedra segurando
		V(l * 3.38, 4.3, 2.6, 1.9, 0.06, 1.7, PRETO, M.Fabric, 0, 0, -l * ang)
		cilindro(V, l * 2.75, 5.35, 2.6, 0.2, 2, "z", ce, M.Fabric)
		-- aba da porta: aberta para fora, presa com um laço
		V(l * 3, 3.6, C / 2 + 0.75, 0.12, 6.6, 2.4, c:Lerp(BRANCO, 0.06), M.Fabric, 0, l * 32, l * 24); V(l * 3.35, 2.9, C / 2 + 0.8, 0.2, 0.18, 2.5, MAD_ESC, M.Fabric, 0, l * 32, l * 24)
		for _, z in { -4.6, 0, 4.6 } do estaca(V, l * 3.9, 3.3, z, l * 7.5, z) end
	end
	oitao(V, -C / 2 + 0.1, 0.05, MW, H, ce, 0)
	V(0, H + 0.08, 0, 0.5, 0.26, C + 0.5, ce, M.Fabric); for _, z in { -C / 2 + 0.5, C / 2 - 0.4 } do V(0, H / 2, z, 0.26, H, 0.26, MADEIRA, M.Wood); V(0, H + 0.5, z, 0.14, 0.8, 0.14, FERRO, M.Metal) end
	estaca(V, 0, H, C / 2 + 0.2, 0.6, C / 2 + 5); estaca(V, 0, H, -C / 2 - 0.2, 0, -C / 2 - 4.5)
	V(2.55, 5.55, -0.9, 0.9, 0.08, 0.9, hex("#7c7a52"), M.Fabric, 0, 0, -ang); V(-3.45, 4.15, -2.6, 1.3, 0.08, 1.1, hex("#8d8560"), M.Fabric, 0, 0, ang) -- remendos
	-- dentro: duas macas, lampião pendurado, mochila, cantil
	Moveis.maca(L, q * CFrame.new(-3.3, 0.1, -1.6), 1); Moveis.maca(L, q * CFrame.new(3.3, 0.1, -1.6), math.floor(r(1, 3.99)))
	V(0, 7.8, 0, 0.06, 3.2, 0.06, PRETO); V(0, 6.15, 0, 0.5, 0.16, 0.5, FERRO, M.Metal); V(0, 5.8, 0, 0.36, 0.55, 0.36, hex("#ffdf9a"), M.Neon); V(0, 5.48, 0, 0.55, 0.14, 0.55, FERRO, M.Metal)
	V(-0.1, 0.8, -4.7, 1.4, 1.5, 0.9, OLIVA_ESC, M.Fabric, -8, 12, 0); V(-0.1, 1.6, -4.75, 1.45, 0.3, 1, OLIVA, M.Fabric, -8, 12, 0); V(0, 0.65, -4.15, 0.9, 0.7, 0.3, OLIVA, M.Fabric, -8, 12, 0)
end

-- barraca grande da saúde: paredes de lona, duas águas, cruz; 18 x 20, entrada em +Z
function Moveis.barracaSaude(L: Lista, q: CFrame, r: Sorteio)
	local S, V = pincel(L, q)
	local MW, HP, HC, C = 9, 6.4, 11.4, 20
	local c, ce = LONA:Lerp(BRANCO, 0.08), LONA_ESC
	V(0, 0.06, 0, 2 * MW, 0.1, C, hex("#77765a"), M.Fabric); for k = -4, 4 do V(0, 0.13, k * 2.2, 5, 0.06, 1.9, MADEIRA:Lerp(FERRO_CL, 0.35), M.WoodPlanks) end -- estrado do corredor
	local dy = HC - HP
	local ang, comp = math.deg(math.atan2(dy, MW + 0.9)), math.sqrt((MW + 0.9) ^ 2 + dy * dy)
	for _, l in { -1, 1 } do
		S(l * (MW + 0.9) / 2, HP + dy / 2 - 0.05, 0, comp, 0.2, C + 1.6, c, M.Fabric, 0, 0, -l * ang)
		for k = -2, 2 do V(l * (MW + 0.9) / 2, HP + dy / 2 + 0.08, k * 5, comp, 0.12, 0.24, ce, M.Fabric, 0, 0, -l * ang) end
		-- cruz no telhado, inclinada junto
		V(l * 5, HP + dy * 0.5 + 0.12, 1, 5.4, 0.1, 5.4, BRANCO, M.Fabric, 0, 0, -l * ang); V(l * 5, HP + dy * 0.5 + 0.2, 1, 4.4, 0.1, 1.3, VERMELHO, M.Fabric, 0, 0, -l * ang); V(l * 5, HP + dy * 0.5 + 0.2, 1, 1.3, 0.1, 4.4, VERMELHO, M.Fabric, 0, 0, -l * ang)
		V(l * (MW + 0.75), HP - 0.45, 0, 0.12, 0.8, C + 1.6, ce, M.Fabric, 0, 0, l * 8) -- saia do beiral
		-- parede com três janelas de tela e as abas enroladas
		S(l * MW, 1.3, 0, 0.16, 2.6, C, c, M.Fabric); S(l * MW, 5.9, 0, 0.16, 1.2, C, c, M.Fabric)
		for k = -2, 2 do if math.abs(k) ~= 1 then S(l * MW, 4, k * 4.6 + (if k == 0 then 0 else (if k > 0 then 0.1 else -0.1)), 0.16, 2.8, if k == 0 then 4 else 1.8, c, M.Fabric) end end
		for _, z in { -5, 5 } do V(l * MW, 4, z, 0.06, 2.8, 6, hex("#2c2f26"), M.Glass); for k = -2, 2 do V(l * MW, 4, z + k, 0.1, 2.8, 0.05, ce) end; cilindro(V, l * (MW + 0.2), 5.45, z, 0.24, 5.8, "z", ce, M.Fabric); for _, d in { -1.8, 1.8 } do V(l * (MW + 0.2), 5.45, z + d, 0.62, 0.62, 0.12, MAD_ESC, M.Fabric, 0, 0, 45) end end
		for _, z in { -9.6, -3.2, 3.2, 9.6 } do S(l * (MW - 0.2), HP / 2, z, 0.26, HP, 0.26, FERRO_CL, M.Metal); estaca(V, l * (MW + 0.9), HP - 0.2, z, l * (MW + 4), z) end
	end
	for _, z in { -C / 2, C / 2 } do -- frente e fundo: parede e o triângulo em cima
		local vao = if z > 0 then 7 else 0
		if vao > 0 then for _, l in { -1, 1 } do S(l * (MW + vao / 2) / 2, HP / 2, z, MW - vao / 2, HP, 0.16, c, M.Fabric) end else S(0, HP / 2, z, 2 * MW, HP, 0.16, c, M.Fabric) end
		oitao(V, z, HP, MW, dy - 0.15, c:Lerp(PRETO, 0.06), 0)
	end
	-- entrada: abas presas dos lados, toldo com dois paus, placa com a cruz
	for _, l in { -1, 1 } do cilindro(V, l * 3.7, 3.1, C / 2 + 0.3, 0.42, 6, "y", ce, M.Fabric); V(l * 3.7, 3, C / 2 + 0.3, 1, 0.2, 1, MAD_ESC, M.Fabric, 0, 45, 0); S(l * 3.6, 3.2, C / 2 + 3.7, 0.24, 6.4, 0.24, MADEIRA, M.Wood); estaca(V, l * 3.6, 6.3, C / 2 + 3.7, l * 5.6, C / 2 + 7) end
	V(0, 6.5, C / 2 + 2, 7.8, 0.14, 4.2, c, M.Fabric, 4, 0, 0); V(0, 8.7, C / 2 + 0.18, 3.6, 3, 0.1, BRANCO, M.Fabric); V(0, 8.7, C / 2 + 0.26, 2.4, 0.7, 0.08, VERMELHO); V(0, 8.7, C / 2 + 0.26, 0.7, 2.4, 0.08, VERMELHO)
	V(0, HC + 0.02, 0, 0.6, 0.24, C + 1.8, ce, M.Fabric)
	for _, z in { -6.5, 0, 6.5 } do V(0, HC - 0.6, z, 0.2, 0.3, 0.2, FERRO, M.Metal); V(0, HC - 2, z, 0.06, 2.6, 0.06, PRETO); V(0, HC - 3.4, z, 1.5, 0.3, 1.5, FERRO, M.Metal); V(0, HC - 3.62, z, 1, 0.16, 1, hex("#ffdf9a"), M.Neon) end
	-- dentro: quatro macas com soro, mesa de instrumentos, biombo, lixo hospitalar
	for k, p in { { -6.4, -5.2 }, { -6.4, 4 }, { 6.4, -5.2 }, { 6.4, 4 } } do Moveis.maca(L, q * CFrame.new(p[1], 0.1, p[2]), if k == 2 then 3 else k % 3 + 1); Moveis.soro(L, q * CFrame.new(p[1] + (if p[1] < 0 then 2.3 else -2.3), 0.1, p[2] - 2.6)) end
	Moveis.mesaInstrumentos(L, q * CFrame.new(0, 0.1, -8))
	for k = 0, 2 do V(-6.4 + (k - 1) * 1.7, 3, -0.6, 1.7, 4.6, 0.08, VERDE_AGUA, M.Fabric, 0, if k % 2 == 0 then 14 else -14, 0); V(-7.25 + (k - 1) * 1.7, 2.8, -0.6, 0.1, 5.4, 0.1, CROMO, M.Metal) end
	cilindro(V, 7.8, 0.9, -0.4, 0.6, 1.6, "y", hex("#c9b23a"), M.Plastic); V(7.8, 1.75, -0.4, 1.1, 0.14, 1.1, PRETO); for _ = 1, 5 do V(r(-3, 3), 0.2, r(-6, 8), r(0.3, 0.9), 0.05, r(0.3, 0.9), if r(0, 1) < 0.5 then BRANCO else SANGUE, M.Fabric, 0, r(0, 90), 0) end
end

function Moveis.mesaInstrumentos(L: Lista, q: CFrame)
	local S, V = pincel(L, q)
	S(0, 2.9, 0, 5, 0.16, 2.2, CROMO, M.Metal); V(0, 1, 0, 4.7, 0.1, 2, FERRO_CL, M.Metal); for _, x in { -2.35, 2.35 } do for _, z in { -0.95, 0.95 } do S(x, 1.5, z, 0.14, 2.8, 0.14, CROMO, M.Metal) end end
	V(-1.4, 3.03, 0, 1.8, 0.06, 1.4, VERDE_AGUA, M.Fabric, 0, 6, 0); for k = 0, 5 do V(-2 + k * 0.24, 3.1, 0, 0.07, 0.06, 0.9 - (k % 3) * 0.15, CROMO, M.Metal, 0, 6 + k * 2, 0) end
	V(0.7, 3.12, 0.1, 1.2, 0.24, 0.8, CROMO, M.Metal); V(0.7, 3.25, 0.1, 1, 0.04, 0.6, SANGUE); cilindro(V, 1.8, 3.35, 0.3, 0.2, 0.7, "y", hex("#8a5a2a"), M.Glass); cilindro(V, 2.1, 3.3, -0.4, 0.16, 0.6, "y", BRANCO, M.Plastic); V(1.5, 1.3, 0, 1.4, 0.5, 1, PAPELAO, M.Cardboard, 0, 8, 0); V(-1, 1.25, 0, 1.6, 0.4, 1.1, BRANCO, M.Fabric)
end

-- ============================== mesas, cadeiras e prateleiras ==============================
function Moveis.cadeira(L: Lista, q: CFrame, cor: Color3?, caida: boolean?)
	local S, V = pincel(L, if caida then q * CFrame.new(0, 0.95, 0) * CFrame.Angles(rad(-90), 0, 0) * CFrame.new(0, -1.2, 0) else q)
	local c = cor or OLIVA
	S(0, 1.7, 0, 1.6, 0.16, 1.5, c, M.Metal); V(0, 3.05, -0.85, 1.6, 0.9, 0.12, c, M.Metal, -10, 0, 0)
	for _, x in { -0.75, 0.75 } do V(x, 1.75, -0.35, 0.12, 3.6, 0.12, FERRO_CL, M.Metal, -14, 0, 0); V(x, 0.85, 0.1, 0.12, 2, 0.12, FERRO_CL, M.Metal, 32, 0, 0) end
	V(0, 0.5, 0.6, 1.5, 0.1, 0.1, FERRO_CL, M.Metal)
end
-- mesa simples com tampo de tábuas; w x d
function Moveis.mesa(L: Lista, q: CFrame, w: number, d: number, cor: Color3)
	local S, V = pincel(L, q)
	S(0, 2.85, 0, w, 0.2, d, cor, M.Wood); V(0, 2.62, 0, w - 0.5, 0.26, d - 0.5, cor:Lerp(PRETO, 0.3), M.Wood)
	for k = 1, math.floor(d / 0.8) - 1 do V(0, 2.96, -d / 2 + k * 0.8, w, 0.02, 0.05, cor:Lerp(PRETO, 0.35)) end
	for _, x in { -w / 2 + 0.3, w / 2 - 0.3 } do for _, z in { -d / 2 + 0.3, d / 2 - 0.3 } do S(x, 1.35, z, 0.3, 2.7, 0.3, cor:Lerp(PRETO, 0.25), M.Wood) end; V(x, 0.7, 0, 0.16, 0.2, d - 0.8, cor:Lerp(PRETO, 0.25), M.Wood) end
end
-- mesa do rancho com dois bancos presos, bandejas e canecas; w ao longo de X
function Moveis.mesaRancho(L: Lista, q: CFrame, w: number, r: Sorteio)
	local S, V = pincel(L, q)
	S(0, 3, 0, w, 0.18, 3, FERRO_CL, M.Metal); for _, z in { -1.52, 1.52 } do V(0, 3, z, w, 0.26, 0.1, CROMO, M.Metal) end
	for _, x in { -w / 2 + 1, w / 2 - 1 } do V(x, 1.5, 0.7, 0.2, 3.4, 0.2, FERRO, M.Metal, 24, 0, 0); V(x, 1.5, -0.7, 0.2, 3.4, 0.2, FERRO, M.Metal, -24, 0, 0); V(x, 1.35, 0, 0.18, 0.2, 5.4, FERRO, M.Metal) end
	for _, z in { -2.7, 2.7 } do S(0, 1.7, z, w, 0.22, 1.1, MADEIRA, M.Wood); V(0, 1.82, z, w, 0.02, 0.06, MAD_ESC); for _, x in { -w / 2 + 1, w / 2 - 1 } do V(x, 0.8, z, 0.2, 1.6, 0.7, FERRO, M.Metal) end end
	local n = math.floor(w / 2.6)
	for k = 0, n - 1 do
		local x, z = -w / 2 + 1.3 + k * w / n, if k % 2 == 0 then 0.7 else -0.7
		if r(0, 1) < 0.2 then continue end
		local g = r(-14, 14)
		V(x, 3.13, z, 1.7, 0.08, 1.15, CROMO, M.Metal, 0, g, 0); V(x - 0.4, 3.19, z, 0.7, 0.06, 0.9, FERRO_CL, M.Metal, 0, g, 0); V(x + 0.45, 3.2, z + 0.2, 0.6, 0.1, 0.45, hex("#7a5a34"), nil, 0, g, 0); V(x - 0.4, 3.24, z, 0.5, 0.08, 0.5, hex("#b59a5a"), nil, 0, g + 20, 0)
		cilindro(V, x + 0.95, 3.34, z - 0.5, 0.2, 0.46, "y", if k % 2 == 0 then OLIVA else BRANCO, M.Metal)
	end
end
-- estante de aço com 4 prateleiras; 7 x 8 x 2.2. tipo: "caixas", "latas", "agua" ou "vazia"
function Moveis.estante(L: Lista, q: CFrame, tipo: string, r: Sorteio)
	local S, V = pincel(L, q)
	for _, x in { -3.4, 3.4 } do for _, z in { -0.95, 0.95 } do S(x, 4.1, z, 0.18, 8.2, 0.18, FERRO, M.Metal) end end
	for _, l in { -1, 1 } do V(0, 4.2, -1.04, 0.1, 9.6, 0.06, FERRO_CL, M.Metal, 0, 0, l * 41) end -- X de trás
	for p = 0, 3 do
		local y = 0.5 + p * 2.3
		S(0, y, 0, 7, 0.14, 2.1, FERRO_CL, M.Metal); V(0, y, 1.06, 7, 0.26, 0.06, FERRO, M.Metal); V(-2.6, y, 1.1, 0.9, 0.2, 0.03, AMARELO)
		if tipo == "latas" and p < 3 then
			for k = 0, 6 do
				if r(0, 1) < 0.2 then continue end
				local c = ({ hex("#b5532a"), hex("#4f7a3a"), hex("#9a9c96"), VERMELHO })[(k + p) % 4 + 1]
				for h = 0, if r(0, 1) < 0.6 then 1 else 0 do cilindro(V, -2.9 + k * 0.96, y + 0.52 + h * 0.86, r(-0.1, 0.3), 0.36, 0.82, "y", c, M.Metal); V(-2.9 + k * 0.96, y + 0.95 + h * 0.86, 0.1, 0.5, 0.04, 0.5, CROMO, M.Metal) end
			end
		elseif tipo == "agua" and p < 3 then
			for k = 0, 4 do if r(0, 1) < 0.8 then local x = -2.7 + k * 1.35; cilindro(V, x, y + 0.75, 0, 0.5, 1.3, "y", hex("#8fc0dc"), M.Glass); cilindro(V, x, y + 1.55, 0, 0.18, 0.3, "y", AZUL, M.Plastic); V(x, y + 0.75, 0.48, 0.7, 0.5, 0.04, BRANCO) end end
		elseif tipo ~= "vazia" then
			local x = -3.2
			while x < 2.2 do
				local w, h, g = r(1.1, 1.8), r(0.8, 1.7), r(-7, 7)
				if r(0, 1) < 0.86 then
					local c = if r(0, 1) < 0.65 then PAPELAO:Lerp(PRETO, r(0, 0.2)) else OLIVA
					V(x + w / 2, y + 0.07 + h / 2, 0, w, h, 1.6, c, M.Cardboard, 0, g, 0); V(x + w / 2, y + 0.09 + h, 0, 0.26, 0.03, 1.62, hex("#cdb98c"), nil, 0, g, 0); V(x + w / 2, y + 0.07 + h / 2, 0.84, w * 0.45, h * 0.35, 0.05, BRANCO, nil, 0, g, 0)
				end
				x += w + 0.16
			end
		end
	end
end

-- caixote de madeira do exército; aberto: tampa encostada e a palha com o que tem dentro
function Moveis.caixote(L: Lista, q: CFrame, w: number, h: number, d: number, aberto: boolean, faixa: Color3, A: Abres?, tipo: string?)
	local S, V = pincel(L, q)
	if A then
		S(0, 0.1, 0, w, 0.2, d, OLIVA, M.Wood); for _, l in { -1, 1 } do S(0, h / 2, l * (d / 2 - 0.07), w, h, 0.14, OLIVA, M.Wood); S(l * (w / 2 - 0.07), h / 2, 0, 0.14, h, d - 0.28, OLIVA, M.Wood) end
		V(0, h * 0.4, 0, w - 0.3, 0.08, d - 0.3, hex("#c9b26a"), M.Grass)
	else S(0, h / 2, 0, w, h, d, OLIVA, M.Wood) end
	for _, x in { -w / 2 + 0.2, w / 2 - 0.2 } do for _, z in { -d / 2 - 0.04, d / 2 + 0.04 } do V(x, h / 2, z, 0.34, h, 0.1, OLIVA_ESC, M.Wood) end; V(x * 1.02, h / 2, 0, 0.1, 0.2, d * 0.5, hex("#b8a57a"), M.Fabric) end
	for k = 1, math.floor(h / 0.5) - 1 do for _, z in { -d / 2 - 0.01, d / 2 + 0.01 } do V(0, k * 0.5, z, w, 0.05, 0.03, PRETO) end end
	V(0, h * 0.55, d / 2 + 0.07, w * 0.42, h * 0.34, 0.03, faixa); V(0, h * 0.55, d / 2 + 0.09, w * 0.3, h * 0.08, 0.03, PRETO)
	if A then
		local f, _, P = folha(q * CFrame.new(0, h, -d / 2), CFrame.Angles(rad(-104), 0, 0))
		P(0, 0.08, d / 2, w + 0.14, 0.16, d + 0.14, OLIVA_ESC, M.Wood); for _, x in { -w / 4, w / 4 } do P(x, -0.12, d + 0.1, 0.26, 0.4, 0.08, CROMO, M.Metal) end
		guarda(A, q, "Caixote", tipo or "municao", "madeira", Vector3.new(0, h, d / 2), 1, { f }, { Vector3.new(-w / 4, h * 0.4 + 0.05, 0), Vector3.new(w / 4, h * 0.4 + 0.05, 0) })
	elseif aberto then
		V(0, h + 0.02, 0, w - 0.3, 0.08, d - 0.3, hex("#c9b26a"), M.Grass); V(0, h * 0.62, -d / 2 - 0.42, w, 0.14, h * 1.25, OLIVA, M.Wood, -72, 0, 0)
		for k = 0, math.floor((w - 0.8) / 0.4) do V(-w / 2 + 0.5 + k * 0.4, h + 0.12, 0, 0.16, 0.16, d * 0.55, hex("#c9a23a"), M.Metal, 0, 0, 45) end
	else V(0, h + 0.08, 0, w + 0.14, 0.16, d + 0.14, OLIVA_ESC, M.Wood); for _, x in { -w / 4, w / 4 } do V(x, h - 0.12, d / 2 + 0.1, 0.26, 0.4, 0.08, CROMO, M.Metal) end end
end

-- ============================== arsenal ==============================
-- estante de fuzis de pé; 10 x 6.4. As armas são postas pelo sistema Suportes nos pontos de `vagasFuzil`
function Moveis.estanteFuzis(L: Lista, q: CFrame)
	local S, V = pincel(L, q)
	S(0, 3.4, -0.1, 10, 6.4, 0.2, OLIVA, M.Wood); for k = 0, 6 do V(0, 0.6 + k * 0.95, 0.01, 10, 0.05, 0.03, OLIVA_ESC) end
	for _, x in { -4.95, 4.95 } do S(x, 3.4, 0.7, 0.24, 6.6, 1.8, MAD_ESC, M.Wood) end; S(0, 6.75, 0.6, 10.3, 0.22, 2, MAD_ESC, M.Wood)
	S(0, 0.5, 0.75, 9.7, 0.9, 1.7, MADEIRA, M.Wood); V(0, 0.98, 0.8, 9.6, 0.06, 1.4, hex("#4a5a3a"), M.Fabric); V(0, 0.55, 1.62, 9.7, 0.2, 0.06, AMARELO)
	V(0, 3.95, 0.3, 9.7, 0.3, 0.5, MADEIRA, M.Wood) -- barra onde o cano encosta, com os berços forrados
	for k = 0, 4 do
		local x = -3.9 + k * 1.95
		for _, d in { -0.62, 0.62 } do V(x + d, 3.95, 0.8, 0.16, 0.34, 0.7, MAD_ESC, M.Wood); V(x + d, 1.2, 0.85, 0.12, 0.4, 1.1, MAD_ESC, M.Wood) end
		V(x, 0.55, 1.66, 0.7, 0.44, 0.04, BRANCO); texto(L, q, tostring(k + 1), x, 0.55, 1.69, 0.07, PRETO); V(x, 6.35, 0.06, 0.24, 0.24, 0.1, CROMO, M.Metal)
	end
	-- a corrente com o cadeado, arrebentada
	for k = 0, 7 do V(-4.7 + k * 0.32, 2.9 - k * 0.24, 1.35, 0.3, 0.12, 0.2, FERRO_CL, M.Metal, 0, 0, if k % 2 == 0 then -35 else -55) end
	V(-2.3, 0.75, 1.75, 0.5, 0.5, 0.24, AMARELO, M.Metal, 0, 0, 20); V(-2.2, 1.1, 1.75, 0.34, 0.3, 0.12, CROMO, M.Metal, 0, 0, 20)
end
function Moveis.vagasFuzil(q: CFrame): { CFrame }
	local v = {}
	for k = 0, 4 do table.insert(v, q * CFrame.new(-3.9 + k * 1.95, 1.02, 0.6)) end
	return v
end
-- painel furado com ganchos para pistolas; 8.4 x 4.6, na altura do peito
function Moveis.painelPistolas(L: Lista, q: CFrame)
	local S, V = pincel(L, q)
	S(0, 5.6, -0.1, 8.4, 4.6, 0.2, hex("#8b8468"), M.Wood); for _, y in { 3.3, 7.9 } do V(0, y, 0, 8.7, 0.22, 0.4, OLIVA_ESC, M.Metal) end; for _, x in { -4.25, 4.25 } do V(x, 5.6, 0, 0.22, 4.8, 0.4, OLIVA_ESC, M.Metal) end
	for i = 0, 8 do for j = 0, 3 do V(-3.8 + i * 0.95, 4.1 + j * 1, 0.01, 0.12, 0.12, 0.03, PRETO) end end
	for k = 0, 7 do
		local x, y = -3 + (k % 4) * 2, if k < 4 then 6.3 else 4.2
		for _, d in { -0.35, 0.25 } do V(x + d, y - 0.05, 0.3, 0.1, 0.1, 0.6, CROMO, M.Metal, -12, 0, 0); V(x + d, y + 0.08, 0.58, 0.1, 0.24, 0.1, CROMO, M.Metal) end
		V(x, y - 0.45, 0.03, 0.9, 0.24, 0.05, BRANCO); V(x, y - 0.45, 0.06, 0.6, 0.06, 0.03, PRETO)
	end
end
function Moveis.vagasPistola(q: CFrame): { CFrame }
	local v = {}
	for k = 0, 7 do table.insert(v, q * CFrame.new(-3 + (k % 4) * 2, if k < 4 then 6.3 else 4.2, 0.12)) end
	return v
end
-- cavalete de arma pesada: base, dois berços em Y com borracha; 6.4 x 3.4
function Moveis.cavalete(L: Lista, q: CFrame)
	local S, V = pincel(L, q)
	S(0, 0.25, 0, 6.4, 0.5, 2.4, OLIVA_ESC, M.Metal); for k = 0, 9 do V(-2.9 + k * 0.64, 0.3, 1.22, 0.34, 0.42, 0.05, if k % 2 == 0 then AMARELO else PRETO, nil, 0, 0, 20) end
	for _, x in { -1.6, 1.6 } do
		S(x, 1.5, 0, 0.4, 2.2, 0.6, OLIVA, M.Metal); V(x, 1.1, 0.5, 0.2, 1.9, 0.2, OLIVA_ESC, M.Metal, 32, 0, 0); V(x, 1.1, -0.5, 0.2, 1.9, 0.2, OLIVA_ESC, M.Metal, -32, 0, 0)
		V(x, 2.85, 0.62, 0.4, 0.9, 0.2, OLIVA, M.Metal, 22, 0, 0); V(x, 2.85, -0.62, 0.4, 0.9, 0.2, OLIVA, M.Metal, -22, 0, 0); V(x, 2.62, 0, 0.5, 0.12, 0.9, PRETO)
	end
	V(0, 0.9, 1.1, 2.2, 0.7, 0.1, BRANCO, M.Metal, -20, 0, 0); texto(L, q * CFrame.new(0, 0.9, 1.17) * CFrame.Angles(rad(-20), 0, 0), "PESADA", 0, 0, 0, 0.08, VERMELHO)
end
-- bancada do armeiro: tampo grosso, gavetas, morsa, luminária de braço, óleo e peças; 8 x 3
function Moveis.bancadaArmeiro(L: Lista, q: CFrame)
	local S, V = pincel(L, q)
	S(0, 2.9, 0, 8, 0.36, 3, MADEIRA, M.Wood); S(-2.9, 1.4, 0, 2, 2.6, 2.6, OLIVA, M.Metal); S(3.2, 1.4, 0, 1.4, 2.6, 2.6, OLIVA, M.Metal)
	for k = 0, 2 do V(-2.9, 0.6 + k * 0.82, 1.33, 1.8, 0.7, 0.06, OLIVA_CL, M.Metal); V(-2.9, 0.7 + k * 0.82, 1.42, 0.7, 0.1, 0.12, CROMO, M.Metal) end; V(3.2, 1.4, 1.33, 1.2, 2.3, 0.06, OLIVA_CL, M.Metal)
	V(0.2, 3.1, 0.3, 3.6, 0.05, 1.8, hex("#3a5a4a"), M.Fabric) -- pano verde com uma arma desmontada: cano, ferrolho, mola, pinos
	V(0, 3.18, 0, 2.6, 0.14, 0.14, PRETO, M.Metal, 0, 4, 0); V(-0.6, 3.19, 0.5, 1.2, 0.16, 0.3, FERRO_CL, M.Metal, 0, -8, 0); V(0.9, 3.17, 0.55, 0.9, 0.1, 0.1, CROMO, M.Metal, 0, 12, 0); for k = 0, 3 do V(1.5 + k * 0.12, 3.15, 0.9, 0.06, 0.06, 0.3, CROMO, M.Metal, 0, k * 25, 0) end
	V(-3, 3.4, 0.8, 0.9, 0.6, 0.8, hex("#2f5a7a"), M.Metal); V(-3, 3.95, 1, 1, 0.6, 0.24, hex("#2f5a7a"), M.Metal); V(-3, 3.95, 1.4, 1, 0.6, 0.2, FERRO_CL, M.Metal); V(-3, 3.5, 1.9, 0.12, 0.12, 0.9, CROMO, M.Metal); V(-3, 3.5, 2.3, 0.9, 0.1, 0.1, CROMO, M.Metal, 0, 0, 25) -- morsa
	V(3.4, 3.2, -0.9, 0.9, 0.18, 0.9, PRETO, M.Metal); V(3.2, 4.2, -0.8, 0.12, 2.2, 0.12, PRETO, M.Metal, 0, 0, 16); V(2.3, 5.4, -0.6, 1.9, 0.12, 0.12, PRETO, M.Metal, 0, 0, -12); V(1.4, 5.35, -0.5, 0.9, 0.5, 0.9, VERMELHO, M.Metal, 14, 0, 10); V(1.38, 5.08, -0.48, 0.6, 0.1, 0.6, hex("#ffdf9a"), M.Neon, 14, 0, 10)
	cilindro(V, 2.6, 3.4, 0.4, 0.18, 0.6, "y", AMARELO, M.Metal); V(2.6, 3.85, 0.4, 0.08, 0.4, 0.08, FERRO_CL, M.Metal, 0, 0, 20); cilindro(V, 3.1, 3.35, 0.7, 0.22, 0.5, "y", FERRO_CL, M.Metal); for k = 0, 2 do V(3.05 + k * 0.08, 3.75, 0.7, 0.06, 0.6, 0.06, MADEIRA, M.Wood, k * 8 - 8, 0, k * 6) end
end

-- ============================== enfermaria: armário de remédio ==============================
-- branco, com cruz, portas de vidro abertas e 3 prateleiras de 2 lugares; 5.4 x 7.4 x 1.8
Moveis.PRATELEIRA = { 1.3, 3.15, 5 }
function Moveis.armarioRemedio(L: Lista, q: CFrame, A: Abres?, tipo: string?)
	local S, V = pincel(L, q)
	local c = hex("#d9dcd6")
	S(0, 3.75, -0.82, 5.4, 7.1, 0.14, c, M.Metal); for _, x in { -2.65, 2.65 } do S(x, 3.75, 0, 0.14, 7.1, 1.7, c, M.Metal) end; S(0, 7.3, 0, 5.6, 0.16, 1.9, c, M.Metal); S(0, 0.6, 0, 5.4, 0.9, 1.7, c, M.Metal)
	for _, x in { -1.3, 1.3 } do V(x, 0.62, 0.88, 2.3, 0.7, 0.06, BRANCO, M.Metal); V(x, 0.7, 0.95, 0.8, 0.1, 0.1, CROMO, M.Metal) end
	for i, y in Moveis.PRATELEIRA do
		if i > 1 then S(0, y - 0.07, 0, 5.2, 0.12, 1.55, CROMO, M.Metal) end
		V(0, y - 0.07, 0.82, 5.2, 0.24, 0.05, BRANCO); V(0, y + 0.8, -0.72, 0.06, 1.6, 0.06, FERRO_CL)
	end
	V(0, 8.2, 0, 1.8, 1.6, 0.3, BRANCO, M.Metal); V(0, 8.2, 0.18, 1.2, 0.36, 0.06, VERMELHO); V(0, 8.2, 0.18, 0.36, 1.2, 0.06, VERMELHO)
	if A then -- portas de vidro que abrem (com `tipo`, o que tem dentro é sorteado; sem, são os lugares de Suportes.remedio)
		local fs: { Folha } = {}
		for _, l in { -1, 1 } do
			local d, _, P = folha(q * CFrame.new(l * 2.68, 4.2, 0.94), CFrame.Angles(0, rad(l * 118), 0))
			P(-l * 1.32, 0, 0, 2.3, 5.9, 0.05, hex("#a9c4c8"), M.Glass); for _, y in { -3, 3 } do P(-l * 1.32, y, 0, 2.62, 0.2, 0.14, c, M.Metal) end; for _, x in { 0.1, 2.52 } do P(-l * x, 0, 0, 0.2, 6.1, 0.14, c, M.Metal) end; P(-l * 2.4, 0, 0.14, 0.12, 0.6, 0.12, CROMO, M.Metal)
			table.insert(fs, d)
		end
		local itens: { Vector3 } = {}
		if tipo then for i, y in Moveis.PRATELEIRA do table.insert(itens, Vector3.new(if i % 2 == 0 then 1.2 else -1.2, y, 0.1)) end end
		guarda(A, q, "Armário de remédios", tipo, "vidro", Vector3.new(0, 4.2, 1.1), 1, fs, itens)
		return
	end
	for _, l in { -1, 1 } do -- portas de vidro escancaradas
		local d = q * CFrame.new(l * 2.7, 4.2, 0.85) * CFrame.Angles(0, rad(l * 28), 0)
		local _, P = pincel(L, d)
		P(0, 0, 1.25, 0.05, 5.9, 2.3, hex("#a9c4c8"), M.Glass); for _, y in { -3, 3 } do P(0, y, 1.25, 0.14, 0.2, 2.6, c, M.Metal) end; for _, z in { 0.05, 2.5 } do P(0, 0, z, 0.14, 6.1, 0.2, c, M.Metal) end; P(-l * 0.16, 0, 2.3, 0.12, 0.6, 0.12, CROMO, M.Metal)
	end
end
function Moveis.vagasRemedio(q: CFrame): { CFrame }
	local v = {}
	for _, y in Moveis.PRATELEIRA do for _, x in { -1.3, 1.3 } do table.insert(v, q * CFrame.new(x, y, 0.1)) end end
	return v
end

-- ============================== oficina ==============================
function Moveis.pneu(L: Lista, q: CFrame, raio: number, larg: number, deitado: boolean)
	local _, V = pincel(L, if deitado then q else q * CFrame.new(0, raio, 0) * CFrame.Angles(0, 0, rad(90)) * CFrame.new(0, -larg / 2, 0))
	cilindro(V, 0, larg / 2, 0, raio, larg, "y", PRETO); cilindro(V, 0, larg / 2, 0, raio * 0.55, larg + 0.06, "y", OLIVA_ESC, M.Metal); cilindro(V, 0, larg / 2, 0, raio * 0.2, larg + 0.14, "y", FERRO_CL, M.Metal)
	for k = 0, 3 do V(0, larg / 2, 0, raio * 2 + 0.12, larg * 0.7, 0.24, hex("#2b2b2c"), nil, 0, k * 45 + 22, 0) end -- garras
end
function Moveis.tambor(L: Lista, q: CFrame, cor: Color3)
	local S, V = pincel(L, q)
	cilindro(S, 0, 1.45, 0, 0.95, 2.9, "y", cor, M.Metal); for _, y in { 0.1, 1, 1.9, 2.85 } do cilindro(V, 0, y, 0, 1.02, 0.12, "y", cor:Lerp(PRETO, 0.25), M.Metal) end
	V(0.45, 2.95, 0.2, 0.26, 0.12, 0.26, CROMO, M.Metal); V(0, 1.45, 0.98, 0.8, 0.6, 0.04, AMARELO, nil, 0, 0, 45)
end
function Moveis.carrinhoFerramentas(L: Lista, q: CFrame)
	local S, V = pincel(L, q)
	S(0, 2, 0, 2.8, 3.2, 1.8, VERMELHO, M.Metal); for k = 0, 4 do V(0, 0.75 + k * 0.62, 0.93, 2.6, 0.54, 0.06, VERMELHO:Lerp(BRANCO, 0.08), M.Metal); V(0, 0.92 + k * 0.62, 1, 2.2, 0.08, 0.1, CROMO, M.Metal) end
	V(0, 3, 1.4, 2.5, 0.3, 1.1, VERMELHO:Lerp(PRETO, 0.2), M.Metal); for k = 0, 4 do V(-0.9 + k * 0.45, 3.2, 1.4, 0.14, 0.1, 0.8, CROMO, M.Metal, 0, k * 6 - 12, 0) end -- gaveta aberta
	for _, x in { -1.1, 1.1 } do for _, z in { -0.6, 0.6 } do cilindro(V, x, 0.22, z, 0.22, 0.2, "x", PRETO) end end; V(-1.55, 3, 0, 0.12, 0.12, 1.5, CROMO, M.Metal); V(0.5, 3.7, 0, 1, 0.2, 0.2, CROMO, M.Metal, 0, 28, 0); V(-0.6, 3.75, 0.1, 0.8, 0.3, 0.5, FERRO, M.Metal, 0, -10, 0)
end
-- guincho de oficina com um motor pendurado
function Moveis.guincho(L: Lista, q: CFrame)
	local S, V = pincel(L, q)
	for _, x in { -1.5, 1.5 } do S(x, 0.35, 0.4, 0.3, 0.3, 5, AMARELO, M.Metal); for _, z in { -1.9, 2.7 } do cilindro(V, x, 0.2, z, 0.2, 0.2, "x", PRETO) end end
	V(0, 0.35, -1.9, 3.2, 0.3, 0.3, AMARELO, M.Metal); S(0, 3.4, -1.9, 0.4, 6, 0.4, AMARELO, M.Metal); V(0, 6.6, 0, 0.4, 0.4, 4.8, AMARELO, M.Metal, -10, 0, 0); V(0, 4.8, -1.1, 0.26, 3.6, 0.26, CROMO, M.Metal, 28, 0, 0)
	for k = 0, 5 do V(0, 6.6 - k * 0.3, 2, 0.12, 0.26, if k % 2 == 0 then 0.22 else 0.1, FERRO, M.Metal) end
	S(0, 3.9, 2, 1.7, 1.5, 2.4, FERRO, M.Metal); V(0, 4.8, 2, 1.2, 0.5, 2.2, FERRO_CL, M.Metal); for k = 0, 3 do V(0.95, 4.3, 1.15 + k * 0.56, 0.5, 0.26, 0.26, hex("#6e4a32"), M.CorrodedMetal, 0, 0, -20); V(-0.75, 5.05, 1.15 + k * 0.56, 0.2, 0.4, 0.2, BRANCO) end; cilindro(V, 0, 3.8, 3.35, 0.55, 0.24, "z", CROMO, M.Metal); V(0, 3, 2, 1.3, 0.5, 1.6, PRETO, M.Metal)
end
function Moveis.bancadaOficina(L: Lista, q: CFrame)
	local S, V = pincel(L, q)
	S(0, 2.9, 0, 9, 0.3, 2.8, MAD_ESC, M.Wood); for _, x in { -4.2, 4.2 } do for _, z in { -1.1, 1.1 } do S(x, 1.4, z, 0.3, 2.8, 0.3, FERRO, M.Metal) end end; V(0, 0.8, 0, 8.6, 0.14, 2.4, FERRO_CL, M.Metal)
	S(0, 6, -1.35, 9, 4, 0.16, hex("#7a7462"), M.Wood) -- painel com o contorno das ferramentas
	for k = 0, 7 do
		local x = -3.9 + k * 1.1
		if k % 3 ~= 2 then V(x, 6.3, -1.2, 0.2, 1.7, 0.1, CROMO, M.Metal, 0, 0, k * 3 - 8); V(x, 7.2, -1.2, 0.5, 0.36, 0.12, if k % 2 == 0 then VERMELHO else FERRO_CL, M.Metal, 0, 0, k * 3 - 8) else V(x, 6.4, -1.24, 0.5, 1.9, 0.03, hex("#a39a7c")) end
	end
	V(-3, 3.4, 0.2, 1.8, 0.7, 0.9, VERMELHO, M.Metal, 0, 8, 0); V(-3, 3.95, 0.2, 0.9, 0.12, 0.16, CROMO, M.Metal, 0, 8, 0); V(0.4, 3.2, 0.2, 1.5, 0.24, 0.26, CROMO, M.Metal, 0, -20, 0); cilindro(V, 2.4, 3.4, -0.2, 0.32, 0.8, "y", hex("#4f7a3a"), M.Metal); cilindro(V, 3.3, 3.35, 0.2, 0.28, 0.6, "y", AMARELO, M.Metal); V(1.5, 1.2, 0, 1.8, 0.7, 1.3, PAPELAO, M.Cardboard, 0, 6, 0); V(-2, 1.15, 0, 2, 0.6, 1.4, FERRO, M.Metal)
end

-- ============================== cozinha do rancho ==============================
function Moveis.fogao(L: Lista, q: CFrame)
	local S, V = pincel(L, q)
	S(0, 1.7, 0, 5, 3, 2.6, CROMO, M.Metal); V(0, 3.26, 0, 5.1, 0.14, 2.7, FERRO, M.Metal); V(-1.1, 1.5, 1.33, 2.2, 1.7, 0.08, FERRO, M.Metal); V(-1.1, 1.5, 1.39, 1.6, 0.9, 0.05, PRETO, M.Glass); V(-1.1, 2.5, 1.45, 2, 0.12, 0.14, CROMO, M.Metal)
	for k = 0, 3 do cilindro(V, -1.9 + k * 1.25, 2.95, 1.38, 0.16, 0.2, "z", PRETO) end
	for _, x in { -1.2, 1.2 } do cilindro(V, x, 4.2, 0, 0.95, 1.7, "y", FERRO_CL, M.Metal); cilindro(V, x, 5.1, 0, 1, 0.14, "y", CROMO, M.Metal); V(x, 5.26, 0, 0.6, 0.2, 0.2, PRETO); for _, l in { -1, 1 } do V(x + l * 1.05, 4.6, 0, 0.24, 0.14, 0.6, PRETO, M.Metal) end end
	V(0, 8.6, -0.1, 5.4, 0.9, 3, CROMO, M.Metal); V(0, 8.1, 1.2, 5.4, 0.7, 0.14, CROMO, M.Metal, 24, 0, 0); V(0, 9.9, -0.5, 1.8, 2, 1.6, FERRO_CL, M.Metal) -- coifa
	usar(L, q, "fogao", 0, 3.6, 1.3)
end
function Moveis.pia(L: Lista, q: CFrame)
	local S, V = pincel(L, q)
	S(0, 1.5, 0, 4.6, 2.9, 2.4, FERRO_CL, M.Metal); V(0, 3.05, 0, 4.8, 0.18, 2.6, CROMO, M.Metal); for _, x in { -1.1, 1.1 } do V(x, 3.16, 0.1, 1.8, 0.04, 1.6, FERRO, M.Metal) end
	V(0, 3.7, -0.9, 0.18, 1.2, 0.18, CROMO, M.Metal); V(0, 4.3, -0.4, 0.18, 0.18, 1.1, CROMO, M.Metal); for k = 0, 4 do V(1.1, 3.25 + k * 0.1, 0.1, 1.2, 0.08, 1.2, BRANCO, nil, 0, k * 11, 0) end; cilindro(V, -1.1, 3.45, 0.1, 0.5, 0.5, "y", FERRO_CL, M.Metal)
	for _, x in { -1.1, 1.1 } do V(x, 1.4, 1.23, 2, 2.4, 0.06, CROMO, M.Metal); V(x * 0.3, 1.6, 1.32, 0.12, 0.8, 0.12, FERRO, M.Metal) end
	usar(L, q, "pia", 0, 3.6, 1.2)
end
function Moveis.geladeira(L: Lista, q: CFrame, A: Abres?, tipo: string?)
	local S, V = pincel(L, q)
	V(-0.9, 6, 1.45, 0.7, 0.9, 0.03, BRANCO, nil, 0, 0, 5)
	if A then -- lado direito oco, com prateleiras e a porta que abre
		S(0, 3.9, -1.2, 3.6, 7.4, 0.2, CROMO, M.Metal); for _, x in { -1.72, 1.72 } do S(x, 3.9, 0, 0.16, 7.4, 2.4, CROMO, M.Metal) end; S(0, 7.5, 0, 3.3, 0.2, 2.4, CROMO, M.Metal); S(0, 0.35, 0, 3.3, 0.3, 2.4, CROMO, M.Metal); S(-0.86, 3.9, 0, 1.66, 7, 2.3, CROMO, M.Metal)
		V(-0.92, 4, 1.32, 1.7, 7, 0.24, FERRO_CL, M.Metal); V(-0.25, 4, 1.5, 0.14, 1.6, 0.16, FERRO, M.Metal); V(0.85, 3.9, -1.06, 1.6, 7, 0.06, hex("#dfe6e6"))
		for k = 0, 3 do V(0.85, 1.6 + k * 1.6, 0, 1.6, 0.08, 2.1, CROMO, M.Metal) end; V(1.3, 1.94, -0.5, 0.5, 0.6, 0.5, VERMELHO); V(0.4, 3.54, -0.6, 0.5, 0.6, 0.5, hex("#8fc0dc"), M.Glass)
		local f, _, P = folha(q * CFrame.new(1.8, 4, 1.26), CFrame.Angles(0, rad(112), 0))
		P(-0.88, 0, 0, 1.76, 7, 0.16, FERRO_CL, M.Metal); P(-1.6, 0, 0.16, 0.14, 1.6, 0.16, FERRO, M.Metal); P(-0.88, 2, 0.1, 0.7, 0.9, 0.03, AMARELO, nil, 0, 0, -6)
		guarda(A, q, "Geladeira", tipo or "geladeira", "metal", Vector3.new(0.6, 3.8, 1.5), 0.9, { f }, { Vector3.new(0.8, 3.26, 0.4), Vector3.new(0.8, 4.86, 0.4), Vector3.new(0.8, 1.66, 0.4) })
		return
	end
	S(0, 3.9, 0, 3.6, 7.4, 2.6, CROMO, M.Metal); V(-0.92, 4, 1.36, 1.7, 7, 0.12, FERRO_CL, M.Metal); V(1.7, 4, 2.1, 0.14, 7, 1.7, FERRO_CL, M.Metal, 0, 14, 0); V(-0.25, 4, 1.5, 0.14, 1.6, 0.16, FERRO, M.Metal); V(0.9, 4, 1.32, 1.6, 6.8, 0.04, hex("#22282b"))
	for k = 0, 3 do V(0.9, 1.6 + k * 1.6, 1.36, 1.5, 0.08, 0.1, CROMO, M.Metal) end; V(0.7, 2, 1.38, 0.6, 0.6, 0.2, VERMELHO); V(1.2, 3.6, 1.38, 0.5, 0.6, 0.2, hex("#8fc0dc"), M.Glass)
end
function Moveis.sacos(L: Lista, q: CFrame, n: number)
	local S, V = pincel(L, q)
	for k = 0, 2 do S(0, 0.2, -1.1 + k * 1.1, 4.4, 0.16, 0.8, MADEIRA, M.Wood) end; for k = 0, 2 do V(-1.8 + k * 1.8, 0.05, 0, 0.4, 0.1, 3, MAD_ESC, M.Wood) end
	for k = 0, n - 1 do
		local f = math.floor(k / 2)
		local x, y, g = if k % 2 == 0 then -1.1 else 1.1, 0.75 + f * 0.86, (k * 37) % 13 - 6
		S(x, y, 0, 2.1, 0.8, 2.9, hex("#c2b48c"):Lerp(PAPELAO, (k % 3) * 0.2), M.Fabric, 0, g, 0); V(x, y, 1.5, 1.4, 0.5, 0.3, hex("#a89a72"), M.Fabric, 0, g, 0); V(x, y + 0.41, 0, 1, 0.03, 1.2, AZUL:Lerp(PAPELAO, 0.4), nil, 0, g, 0)
	end
end

-- ============================== detalhes de sala ==============================
function Moveis.luminaria(L: Lista, q: CFrame, acesa: boolean) -- q no teto
	local _, V = pincel(L, q)
	for _, x in { -1.3, 1.3 } do V(x, -0.5, 0, 0.06, 1, 0.06, PRETO) end
	V(0, -1.1, 0, 3.6, 0.3, 0.9, FERRO_CL, M.Metal); V(0, -1.2, 0.42, 3.6, 0.12, 0.5, FERRO_CL, M.Metal, 35, 0, 0); V(0, -1.2, -0.42, 3.6, 0.12, 0.5, FERRO_CL, M.Metal, -35, 0, 0); V(0, -1.32, 0, 3.2, 0.14, 0.24, if acesa then hex("#fff2cf") else hex("#8e8a7c"), if acesa then M.Neon else M.Glass)
end
function Moveis.ventilador(L: Lista, q: CFrame)
	local _, V = pincel(L, q)
	V(0, -0.8, 0, 0.14, 1.6, 0.14, FERRO, M.Metal); cilindro(V, 0, -1.6, 0, 0.45, 0.4, "y", FERRO_CL, M.Metal); for k = 0, 3 do V(0, -1.62, 0, 5.6, 0.08, 0.6, if k == 3 then MAD_ESC else MADEIRA, M.Wood, 5, k * 90 + 20, 0) end
end
function Moveis.extintor(L: Lista, q: CFrame)
	local _, V = pincel(L, q)
	cilindro(V, 0, 3.1, 0.4, 0.34, 1.5, "y", VERMELHO, M.Metal); V(0, 4, 0.4, 0.3, 0.3, 0.3, PRETO, M.Metal); V(0.3, 3.5, 0.5, 0.1, 1.2, 0.1, PRETO, nil, 0, 0, 12); V(0, 5.2, 0.06, 0.9, 0.9, 0.08, VERMELHO); V(0, 5.2, 0.11, 0.4, 0.4, 0.05, BRANCO)
end
function Moveis.mural(L: Lista, q: CFrame, r: Sorteio)
	local _, V = pincel(L, q)
	V(0, 5.4, 0.08, 6, 3.4, 0.12, hex("#a07a4c"), M.Fabric); for _, y in { 3.65, 7.15 } do V(0, y, 0.1, 6.3, 0.2, 0.2, MAD_ESC, M.Wood) end; for _, x in { -3.05, 3.05 } do V(x, 5.4, 0.1, 0.2, 3.6, 0.2, MAD_ESC, M.Wood) end
	for k = 0, 6 do local x, y, g = -2.3 + (k % 4) * 1.5, if k < 4 then 6.2 else 4.7, r(-9, 9); V(x, y, 0.17, r(0.8, 1.2), r(0.9, 1.3), 0.03, if k % 3 == 1 then hex("#e0d39a") else BRANCO, nil, 0, 0, g); V(x, y + 0.45, 0.2, 0.12, 0.12, 0.05, VERMELHO); for l = 0, 2 do V(x, y + 0.2 - l * 0.22, 0.19, 0.6, 0.05, 0.02, FERRO, nil, 0, 0, g) end end
end

-- ============================== blindado ==============================
-- casco em cunha, torre facetada, rodas redondas; frente para +Z; 9.6 x 17
function Moveis.blindado(L: Lista, q: CFrame)
	local S, V = pincel(L, q)
	S(0, 2.7, -0.6, 6.6, 2.4, 14, OLIVA, M.Metal); V(0, 3.3, 7, 6.6, 0.3, 3.4, OLIVA_CL, M.Metal, 32, 0, 0); V(0, 1.9, 7.1, 6.6, 0.3, 2.2, OLIVA_ESC, M.Metal, -42, 0, 0); S(0, 2.6, 6.8, 6.5, 1.2, 1.6, OLIVA, M.Metal)
	for _, l in { -1, 1 } do
		local x = l * 4.1
		S(x, 3.75, 0, 2.2, 0.26, 17, OLIVA, M.Metal); V(x, 3.45, 8.6, 2.2, 0.24, 1.5, OLIVA_ESC, M.Metal, 28, 0, 0); V(x, 3.45, -8.6, 2.2, 0.24, 1.5, OLIVA_ESC, M.Metal, -28, 0, 0)
		S(x, 2, 0, 1.4, 2.6, 13, PRETO, M.Metal) -- miolo escuro
		for k = 0, 5 do cilindro(V, x + l * 0.35, 1.2, -5.6 + k * 2.25, 1.05, 1, "x", OLIVA_ESC, M.Metal); cilindro(V, x + l * 0.9, 1.2, -5.6 + k * 2.25, 0.4, 0.2, "x", OLIVA_CL, M.Metal) end
		for _, z in { -7.6, 7.8 } do cilindro(V, x + l * 0.35, 2, z, 0.8, 1, "x", FERRO, M.Metal) end
		for k = 0, 13 do V(x, 0.12, -6.2 + k * 0.96, 2, 0.22, 0.7, FERRO, M.Metal); V(x, 3.1, -7.3 + k * 1.12, 2, 0.2, 0.8, FERRO, M.Metal) end -- lagarta
		for _, z in { -7.35, 7.55 } do for k = 0, 2 do V(x, 0.7 + k * 0.75, z + (if z > 0 then 1 else -1) * (0.5 + k * 0.28), 2, 0.2, 0.8, FERRO, M.Metal, (if z > 0 then -1 else 1) * (48 + k * 8), 0, 0) end end
		V(l * 2.6, 3.7, 7.35, 0.8, 0.6, 0.5, FERRO, M.Metal); V(l * 2.6, 3.7, 7.62, 0.5, 0.4, 0.06, hex("#e8dfc0"), M.Glass); V(l * 4.1, 4.3, -4.6, 1.6, 0.9, 3.4, OLIVA_ESC, M.Metal); V(l * 4.1, 4.4, 1.6, 1.4, 0.8, 1.8, if l > 0 then MADEIRA else OLIVA_CL, M.Fabric, 0, 8, 0)
	end
	-- torre: miolo, chapas inclinadas, escotilha aberta, canhão levemente erguido
	cilindro(S, 0, 4.15, -0.6, 3, 0.4, "y", OLIVA_ESC, M.Metal); S(0, 5.3, -0.9, 5, 2, 5.4, OLIVA, M.Metal)
	V(0, 5.3, 2.4, 4.6, 2, 0.4, OLIVA_CL, M.Metal, -28, 0, 0); for _, l in { -1, 1 } do V(l * 2.75, 5.25, -0.9, 0.4, 2.1, 5.2, OLIVA, M.Metal, 0, 0, l * 18) end; V(0, 5.2, -4.4, 4.4, 1.5, 1.6, OLIVA_ESC, M.Metal)
	V(0, 5.4, 3.2, 1.5, 1.3, 1.2, OLIVA_ESC, M.Metal, -5, 0, 0)
	local c = q * CFrame.new(0, 5.5, 3.6) * CFrame.Angles(rad(-5), 0, 0)
	local CS, CV = pincel(L, c)
	cilindro(CS, 0, 0, 4, 0.36, 8, "z", OLIVA, M.Metal); cilindro(CV, 0, 0, 5, 0.52, 1.5, "z", OLIVA_ESC, M.Metal); cilindro(CV, 0, 0, 8.2, 0.5, 0.9, "z", FERRO, M.Metal)
	cilindro(V, 1.1, 6.45, -1.6, 0.9, 0.36, "y", OLIVA_ESC, M.Metal); V(1.1, 7.1, -2.6, 1.6, 0.2, 1.5, OLIVA, M.Metal, 70, 0, 0); V(-1.2, 6.5, -0.4, 0.9, 0.5, 0.9, FERRO, M.Metal); V(-1.2, 6.55, 0.08, 0.6, 0.3, 0.06, hex("#7fa3b0"), M.Glass); V(-2, 9, -3.6, 0.1, 5.6, 0.1, PRETO, M.Metal, -6, 0, 4)
	texto(L, q * CFrame.new(3, 5.4, -0.9) * CFrame.Angles(0, rad(90), rad(0)), "12", 0, 0, 0.12, 0.24, BRANCO)
end

-- ============================== helicóptero caído ==============================
-- `q` = quadro da fuselagem, já tombado (nariz para +Z, porta aberta em -X, piso em y 1.2); `chao` = quadro reto no
-- chão, para o que se soltou: cauda, pá quebrada, porta, estilhaços
Moveis.HELI_PISO = 1.3
function Moveis.helicoptero(L: Lista, q: CFrame, chao: CFrame, r: Sorteio)
	local S, V = pincel(L, q)
	local C, CE, CC, FULIGEM, VID = OLIVA, OLIVA_ESC, OLIVA_CL, hex("#26231f"), hex("#7fa3b0")
	-- cabine: piso, quinas chanfradas embaixo e em cima, teto
	S(0, 1.05, -0.5, 6.2, 0.3, 12, FERRO, M.DiamondPlate); V(0, 0.45, -0.5, 4.8, 0.9, 11.6, CE, M.Metal); S(0, 7.35, -1, 5.2, 0.3, 11, C, M.Metal)
	for _, l in { -1, 1 } do
		V(l * 2.95, 0.85, -0.5, 1.6, 0.24, 11.8, CE, M.Metal, 0, 0, l * 38); V(l * 3.05, 7, -1, 1.5, 0.24, 11, C, M.Metal, 0, 0, -l * 38)
		for _, z in { -6.2, -2.6, 2.6, 4.4 } do S(l * 3.5, 4, z, 0.3, 5.6, 0.5, C, M.Metal) end -- montantes
		V(l * 3.5, 6.55, 0, 0.36, 0.3, 11, CE, M.Metal); V(l * 3.62, 1.35, -0.5, 0.14, 0.3, 11.6, FERRO, M.Metal) -- trilhos da porta
		S(l * 3.5, 4, -4.4, 0.24, 5.4, 3.3, C, M.Metal); V(l * 3.64, 4.8, -4.4, 0.06, 1.7, 1.9, VID, M.Glass); for k = 0, 6 do V(l * 3.64, 6.2, -5.8 + k * 0.46, 0.05, 0.1, 0.1, CC, M.Metal) end
		-- porta do piloto (só a de +X ficou) e a janela dela
		if l > 0 then S(3.5, 2.5, 3.5, 0.24, 2.6, 1.6, C, M.Metal); V(3.5, 5.1, 3.5, 0.08, 2.6, 1.5, VID, M.Glass) end
	end
	-- porta de correr fechada do lado +X, com duas janelas; a de -X está no chão
	S(3.55, 4, 0, 0.24, 5.4, 5, CC, M.Metal); for _, z in { -1.2, 1.2 } do V(3.69, 4.9, z, 0.06, 1.8, 1.8, VID, M.Glass); V(3.72, 4.9, z, 0.05, 2, 0.12, CE, M.Metal) end; V(3.75, 3.5, -2, 0.16, 0.2, 0.7, CROMO, M.Metal)
	S(0, 4.1, -6.4, 6.6, 5.8, 0.3, C, M.Metal); V(0, 4, -6.2, 5.6, 4.6, 0.12, hex("#7a7558"), M.Fabric) -- fundo forrado
	for k = -2, 2 do for y = 0, 2 do V(k * 1.1, 2.6 + y * 1.4, -6.12, 0.14, 0.14, 0.06, FERRO) end end
	-- cabine de comando: nariz arredondado em chapas, para-brisa trincado, painel, manches
	S(0, 1.9, 6.4, 6, 1.6, 4, C, M.Metal); V(0, 1.9, 8.8, 5, 1.7, 1.2, C, M.Metal, 14, 0, 0); V(0, 2.75, 8.6, 5.2, 0.24, 2.2, CC, M.Metal, 20, 0, 0); V(0, 1.1, 8.7, 4.6, 0.3, 1.9, CE, M.Metal, -24, 0, 0)
	for _, l in { -1, 1 } do V(l * 2.75, 2, 8, 0.3, 1.6, 2.4, C, M.Metal, 0, -l * 20, 0); V(l * 3.05, 2.7, 5.9, 0.24, 1.6, 3, C, M.Metal, 0, 0, l * 6); V(l * 1.6, 0.9, 8.4, 0.7, 0.6, 0.5, FERRO, M.Metal); cilindro(V, l * 1.6, 0.9, 8.75, 0.26, 0.1, "z", hex("#e8dfc0"), M.Glass) end
	V(-1.45, 5, 6.2, 2.5, 0.08, 4.3, VID, M.Glass, 52, 0, 0) -- vidro do piloto; o outro estourou e só sobraram cacos na moldura
	for k = 0, 4 do V(0.5 + k * 0.5, 3.6 + (k % 2) * 0.12, 7.35, 0.4, 0.1, 0.9 - (k % 3) * 0.24, VID, M.Glass, 52, 0, k * 9 - 18) end
	for _, x in { -2.8, 0, 2.8 } do V(x, 5, 6.2, 0.24, 0.24, 4.6, CE, M.Metal, 52, 0, 0) end; V(0, 6.85, 4.75, 5.8, 0.3, 0.3, CE, M.Metal); V(0, 3.15, 7.6, 5.8, 0.26, 0.3, CE, M.Metal)
	for k = 0, 5 do V(-1.5 + math.cos(k * 1.05) * 0.5, 4.9 + math.sin(k * 1.05) * 0.4, 6.4 - math.sin(k * 1.05) * 0.3, 0.9, 0.05, 0.05, BRANCO, nil, 52, k * 30, k * 60) end -- trinca
	S(0, 3, 5.7, 5, 1.2, 0.8, PRETO, M.Metal, -14, 0, 0); for k = 0, 9 do cilindro(V, -1.9 + (k % 5) * 0.95, if k < 5 then 3.3 else 2.8, 5.24, 0.19, 0.08, "z", if k % 4 == 1 then AMARELO else BRANCO, M.Metal) end
	for _, x in { -1.6, 1.6 } do -- bancos dos pilotos com cinto
		S(x, 2, 3.2, 1.8, 0.4, 1.7, PRETO, M.Fabric); V(x, 1.5, 3.2, 1, 0.7, 1, FERRO, M.Metal); V(x, 3.6, 2.4, 1.8, 3, 0.36, PRETO, M.Fabric, -9, 0, 0); V(x, 5.3, 2.2, 1, 0.6, 0.3, PRETO, M.Fabric, -9, 0, 0)
		for _, d in { -0.45, 0.45 } do V(x + d, 3.6, 2.64, 0.16, 2.8, 0.06, hex("#b8a57a"), M.Fabric, -9, 0, d * 8) end; V(x, 2.6, 4.5, 0.12, 1.5, 0.12, FERRO, M.Metal, 14, 0, 0); V(x, 3.4, 4.7, 0.3, 0.4, 0.24, PRETO, nil, 14, 0, 0)
	end
	V(-1.6, 2.23, 3.3, 1.2, 0.04, 1.2, SANGUE, nil, 0, 14, 0)
	-- bancada da tropa no fundo, rede de carga, fios pendurados do teto, extintor
	S(0.6, 2.4, -5.4, 4.8, 0.2, 1.4, hex("#a4552e"), M.Fabric); V(0.6, 3.8, -6, 4.8, 1.8, 0.1, hex("#a4552e"), M.Fabric, -5, 0, 0); for k = 0, 3 do V(-1.5 + k * 1.4, 1.7, -5, 0.1, 1.4, 0.1, CROMO, M.Metal) end
	for k = 0, 5 do V(-2 + k * 0.7, 6.4 - (k % 3) * 0.3, r(-3, 1.5), 0.07, 1.6 + (k % 3) * 0.6, 0.07, ({ VERMELHO, PRETO, AMARELO })[k % 3 + 1], nil, r(-16, 16), 0, r(-16, 16)) end
	V(0.4, 7.12, -1, 2.2, 0.1, 3, PRETO, M.Metal); V(1.6, 6.5, -0.4, 1.4, 0.08, 2, C, M.Metal, 0, 10, -48) -- chapa do forro solta
	-- metralhadora de porta no suporte
	V(-3.2, 2.2, 1.9, 0.18, 2.2, 0.18, FERRO, M.Metal); V(-3.6, 3.4, 1.9, 2.4, 0.34, 0.3, PRETO, M.Metal, 0, 14, -7); V(-5.3, 3.62, 2.32, 1.6, 0.14, 0.14, PRETO, M.Metal, 0, 14, -7); V(-3, 3.05, 2.2, 0.8, 0.7, 0.5, CE, M.Metal)
	-- motores em cima: casa de máquinas, tomadas de ar, escapes, fuligem
	S(0, 8.2, -2, 4.2, 1.5, 7, CE, M.Metal); V(0, 9, -1.4, 2.6, 0.5, 4.6, C, M.Metal); V(0, 8.3, 2, 3.8, 1.4, 0.3, C, M.Metal, -40, 0, 0); V(0, 8.2, -5.9, 3.8, 1.3, 0.3, C, M.Metal, 34, 0, 0)
	for _, l in { -1, 1 } do cilindro(V, l * 1.75, 8.2, -1.8, 0.95, 5.6, "z", C, M.Metal); cilindro(V, l * 1.75, 8.2, 1.1, 0.75, 0.2, "z", PRETO); cilindro(V, l * 1.75, 8.2, 1.16, 0.26, 0.24, "z", CROMO, M.Metal); V(l * 2.3, 8.35, -5.1, 0.9, 0.9, 1.6, hex("#6e4a32"), M.CorrodedMetal, 0, -l * 24, 0); V(l * 3.15, 5.6, -5.4, 1.1, 0.08, 2.4, FULIGEM, nil, 0, 0, -l * 80) end
	V(2.5, 9.1, -2.4, 1.6, 0.1, 2, C, M.Metal, 0, 8, 62); for k = 0, 3 do V(2.5, 8.7, -3.1 + k * 0.45, 0.4, 0.3, 0.2, if k % 2 == 0 then CROMO else hex("#6e4a32"), M.Metal, 0, k * 14, 0) end -- capota aberta
	-- rotor: mastro, cubo, 3 pás (uma dobrada até o chão, uma torta, uma inteira) e o toco da quarta
	cilindro(V, 0, 9.9, -1.4, 0.32, 1.8, "y", FERRO_CL, M.Metal); cilindro(V, 0, 10.7, -1.4, 0.85, 0.36, "y", FERRO, M.Metal); V(0, 10.9, -1.4, 0.5, 0.5, 0.5, CROMO, M.Metal); for k = 0, 3 do local a = k * math.pi / 2 + 0.6; V(math.sin(a) * 0.45, 9.8, -1.4 + math.cos(a) * 0.45, 0.1, 1.5, 0.1, CROMO, M.Metal) end
	local function pa(giro: number, queda: number, comp: number, dobra: number, resto: number)
		local b = q * CFrame.new(0, 10.75, -1.4) * CFrame.Angles(0, rad(giro), 0) * CFrame.Angles(rad(queda), 0, 0)
		local _, P = pincel(L, b)
		P(0, 0, 1.3, 0.4, 0.3, 1.8, FERRO_CL, M.Metal); P(0, 0, 2 + comp / 2, 1.25, 0.16, comp, PRETO, M.Metal); P(0.5, 0.02, 2 + comp / 2, 0.16, 0.17, comp, FERRO, M.Metal)
		if resto > 0 then
			local _, D = pincel(L, b * CFrame.new(0, 0, 2 + comp) * CFrame.Angles(rad(dobra), 0, 0))
			D(0, 0, resto / 2, 1.25, 0.16, resto, PRETO, M.Metal); D(0, 0.01, resto - 0.7, 1.27, 0.17, 0.9, AMARELO, M.Metal)
		end
	end
	pa(28, 3, 8, 4, 5); pa(118, 12, 5.5, 46, 5.6); pa(208, -2, 9, 14, 4); pa(298, 6, 1.6, 0, 0)
	-- esquis: um amassado embaixo da barriga, o outro aberto para o lado
	cilindro(V, 3.9, 0.35, 0, 0.2, 11, "z", FERRO, M.Metal); V(3.9, 0.7, 5.8, 0.36, 0.36, 1.4, FERRO, M.Metal, -36, 0, 0); for _, z in { -3, 3 } do V(3.2, 0.7, z, 1.8, 0.24, 0.24, FERRO, M.Metal, 0, 0, -24) end
	-- raiz da cauda, rasgada: costelas, cabos e chapas tortas
	S(0, 5.2, -7.9, 2.6, 2.6, 3, C, M.Metal); for _, l in { -1, 1 } do V(l * 1.7, 5, -7.2, 1.2, 2.8, 2, C, M.Metal, 0, l * 34, 0) end; V(0, 5.2, -9.42, 2.2, 2.2, 0.08, PRETO)
	for k = 0, 7 do local a = k * math.pi / 4; V(math.cos(a) * 1.2, 5.2 + math.sin(a) * 1.2, -9.8, 0.5, 0.1, r(0.7, 1.5), CC, M.Metal, r(-28, 28), r(-24, 24), math.deg(a) + 90) end
	for k = 0, 3 do V(-0.6 + k * 0.4, 4.6 - k * 0.2, -10, 0.09, 0.09, 1.8, ({ VERMELHO, AMARELO, PRETO, CROMO })[k + 1], nil, 24 + k * 13, k * 12 - 18, 0) end
	-- número e estrela dos dois lados; furos de tiro
	for _, l in { -1, 1 } do
		texto(L, q * CFrame.new(l * 3.64, 3, -4.4) * CFrame.Angles(0, rad(l * 90), 0), "K16", 0, 0, 0, 0.22, BRANCO); for _ = 1, 5 do V(l * 3.65, r(2, 6), r(-5.8, -3), 0.05, 0.16, 0.16, PRETO, nil, 45, 0, 0) end
	end

	-- ===== no chão =====
	-- cauda partida: cone em três gomos, deriva, estabilizador e rotor de cauda torto
	local cs, cv = pincel(L, chao * CFrame.new(2.6, 1.05, -13) * CFrame.Angles(0, rad(-16), 0) * CFrame.Angles(rad(-2), 0, rad(-14)))
	for k = 0, 2 do local w = 2.3 - k * 0.4; cs(0, k * 0.1, -k * 3.6, w, w, 3.7, C, M.Metal); cv(0, k * 0.1, 1.7 - k * 3.6, w + 0.1, w + 0.1, 0.2, CE, M.Metal) end
	cv(0, 0, 1.9, 1.9, 1.9, 0.08, PRETO); for k = 0, 5 do local a = k * math.pi / 3; cv(math.cos(a), math.sin(a), 2.3, 0.5, 0.1, r(0.6, 1.3), CC, M.Metal, r(-30, 30), r(-24, 24), math.deg(a) + 90) end
	cv(0, 0.25, -5.6, 1.62, 0.7, 0.9, AMARELO, M.Metal); cs(0, 2.6, -9.8, 0.4, 5.2, 2.2, C, M.Metal, -26, 0, 0); cv(0, 4.8, -10.8, 0.44, 0.5, 2, CC, M.Metal, -26, 0, 0); cv(0, 0.4, -7, 6, 0.2, 1.6, C, M.Metal)
	cilindro(cv, 0.4, 3.6, -10.3, 0.35, 0.5, "x", FERRO_CL, M.Metal); cv(0.7, 3.6, -10.3, 0.12, 5, 0.5, PRETO, M.Metal, 24, 0, 0); cv(0.9, 4.2, -9.6, 0.12, 0.5, 2.6, PRETO, M.Metal, 24, 26, 0)
	local gs, gv = pincel(L, chao)
	-- pá fincada no asfalto, porta arrancada, rastro e fuligem
	gs(-12.5, 3.2, 6, 1.25, 7.4, 0.18, PRETO, M.Metal, 14, 34, 10); gv(-12.2, 6.3, 6.8, 1.27, 0.9, 0.2, AMARELO, M.Metal, 14, 34, 10); gv(-12.6, 0.1, 5.4, 2.4, 0.5, 1.8, hex("#3c3936"), M.Asphalt, 0, 24, 8)
	gs(-8.6, 0.5, -1.4, 5.4, 0.24, 5, CC, M.Metal, 0, 22, 9); for _, z in { -2.5, -0.2 } do gv(-8.6, 0.66, z, 1.7, 0.06, 1.7, VID, M.Glass, 0, 22, 9) end
	cilindro(gv, 0, 0.23, 0, 9, 0.03, "y", hex("#2b2725")); cilindro(gv, 2, 0.25, -9, 5, 0.03, "y", FULIGEM); for _, x in { -3, 0.4, 3.2 } do gv(x, 0.26, -14, 0.9, 0.05, 12, hex("#1f1c1a"), nil, 0, x * 2, 0) end
	for k = 0, 5 do gv(-3.4 + k * 1.4, 0.3, 9.6 + (k % 2) * 0.5, r(1, 1.8), r(0.4, 0.8), r(0.8, 1.5), hex("#4a4642"), M.Asphalt, r(-20, 20), r(0, 90), r(-20, 20)) end -- asfalto levantado pelo nariz
	for _ = 1, 24 do gv(r(-14, 14), 0.28, r(-18, 13), r(0.3, 1.5), 0.08, r(0.3, 1.1), ({ C, FERRO, CC, FULIGEM })[math.floor(r(1, 4.99))], M.CorrodedMetal, r(-14, 14), r(0, 180), r(-14, 14)) end
	for _ = 1, 10 do gv(r(-5, 5), 0.29, r(5, 12), r(0.2, 0.5), 0.04, r(0.2, 0.5), VID, M.Glass, 0, r(0, 90), 0) end
	-- carga espalhada: caixotes, capacete de piloto, maca
	Moveis.caixote(L, chao * CFrame.new(-10.6, 0.2, -7) * CFrame.Angles(0, rad(35), 0), 3, 1.6, 2, true, AMARELO); Moveis.caixote(L, chao * CFrame.new(-7.4, 1.2, -9.6) * CFrame.Angles(0, rad(-20), 0) * CFrame.Angles(0, 0, rad(90)), 2.6, 1.4, 1.8, false, VERMELHO); Moveis.maca(L, chao * CFrame.new(-13, 0.1, -1) * CFrame.Angles(0, rad(12), 0), 3)
	cilindro(gv, -6.4, 0.55, 3.4, 0.55, 0.8, "y", BRANCO, M.Metal); gv(-6.4, 0.55, 3.9, 0.8, 0.4, 0.2, PRETO, M.Glass)
end

-- ===================== de vasculhar (casa, hospital, escola) =====================
-- gaveteiro de chão: arquivo de aço, cômoda, gaveteiro embaixo de mesa
function Moveis.gaveteiro(L: Lista, q: CFrame, A: Abres, nome: string, tipo: string, w: number, h: number, d: number, n: number, cor: Color3, mat: Enum.Material)
	local S, V = pincel(L, q)
	S(0, h / 2 + 0.05, 0, w, h - 0.1, d, cor, mat); V(0, h + 0.04, 0, w + 0.14, 0.12, d + 0.14, cor:Lerp(PRETO, 0.25), mat); V(0, 0.08, 0, w - 0.2, 0.16, d - 0.2, PRETO)
	local alt = (h - 0.4) / n
	local ys: { number } = {}
	for k = 1, n do table.insert(ys, h - 0.1 - (k - 0.5) * alt) end
	gavetas(A, q, nome, tipo, if mat == M.Metal then "metal" else "madeira", d / 2 + 0.02, w, d - 0.3, alt, ys, cor:Lerp(BRANCO, 0.12), mat)
end
-- carrinho de medicação: gavetas coloridas, bandeja com frascos, rodinhas
function Moveis.carrinhoRemedio(L: Lista, q: CFrame, A: Abres, cor: Color3)
	local S, V = pincel(L, q)
	S(0, 1.85, 0, 2.6, 2.7, 1.8, BRANCO, M.Metal); V(0, 3.26, 0, 2.9, 0.12, 2, cor, M.Plastic); for _, z in { -0.98, 0.98 } do V(0, 3.42, z, 2.9, 0.22, 0.06, cor, M.Plastic) end; for _, x in { -1.43, 1.43 } do V(x, 3.42, 0, 0.06, 0.22, 2, cor, M.Plastic) end
	for _, x in { -1.05, 1.05 } do for _, z in { -0.7, 0.7 } do cilindro(V, x, 0.24, z, 0.24, 0.16, "x", PRETO); V(x, 0.45, z, 0.12, 0.2, 0.12, CROMO, M.Metal) end end
	V(-1.75, 3.1, 0, 0.12, 0.12, 1.6, CROMO, M.Metal); for _, z in { -0.75, 0.75 } do V(-1.55, 3.1, z, 0.5, 0.12, 0.12, CROMO, M.Metal) end
	V(1.5, 2, 0, 0.34, 1.1, 0.9, AMARELO, M.Plastic); cilindro(V, -1, 3.6, -0.6, 0.16, 0.6, "y", hex("#8a5a2a"), M.Glass); cilindro(V, -0.6, 3.55, -0.65, 0.14, 0.5, "y", BRANCO, M.Plastic); V(0.9, 3.42, -0.5, 0.8, 0.22, 0.6, VERDE_AGUA, M.Fabric, 0, 9, 0)
	gavetas(A, q, "Carrinho de remédios", "carrinho", "metal", 0.92, 2.5, 1.6, 0.62, { 2.8, 2.14, 1.48, 0.82 }, cor, M.Metal)
end
-- caixa de primeiros socorros na parede (q no chão, encostado nela)
function Moveis.caixaSocorros(L: Lista, q: CFrame, A: Abres)
	local _, V = pincel(L, q * CFrame.new(0, 4.6, 0))
	V(0, 0, 0.06, 2.2, 2, 0.12, BRANCO, M.Metal); for _, x in { -1.06, 1.06 } do V(x, 0, 0.42, 0.1, 2, 0.72, BRANCO, M.Metal) end; for _, y in { -0.96, 0, 0.96 } do V(0, y, 0.42, 2.1, 0.08, 0.72, BRANCO, M.Metal) end
	local f, _, P = folha(q * CFrame.new(-1.1, 4.6, 0.82), CFrame.Angles(0, rad(-116), 0))
	P(1.1, 0, 0, 2.2, 2, 0.1, BRANCO, M.Metal); P(1.1, 0, 0.07, 1.2, 0.36, 0.05, VERMELHO); P(1.1, 0, 0.07, 0.36, 1.2, 0.05, VERMELHO); P(2.02, 0, 0.1, 0.1, 0.4, 0.12, CROMO, M.Metal)
	guarda(A, q, "Primeiros socorros", "socorros", "metal", Vector3.new(0, 4.6, 1), 0.72, { f }, { Vector3.new(-0.5, 3.7, 0.42), Vector3.new(0.5, 4.66, 0.42) })
end
-- caixa de papelão com duas abas
function Moveis.papelao(L: Lista, q: CFrame, A: Abres, w: number, h: number, d: number, tipo: string, faixa: Color3?)
	local S, V = pincel(L, q)
	local c = PAPELAO
	S(0, 0.08, 0, w, 0.16, d, c, M.Cardboard); for _, l in { -1, 1 } do S(0, h / 2, l * (d / 2 - 0.06), w, h, 0.12, c, M.Cardboard); S(l * (w / 2 - 0.06), h / 2, 0, 0.12, h, d - 0.24, c, M.Cardboard) end
	V(0, h * 0.5, d / 2 + 0.02, w * 0.5, h * 0.36, 0.04, faixa or BRANCO); if faixa then V(0, h * 0.5, d / 2 + 0.05, w * 0.1, h * 0.3, 0.04, BRANCO); V(0, h * 0.5, d / 2 + 0.05, w * 0.26, h * 0.11, 0.04, BRANCO) end
	V(0, h * 0.25, 0, w - 0.26, 0.08, d - 0.26, c:Lerp(BRANCO, 0.35), M.Cardboard)
	local fs: { Folha } = {}
	for _, l in { -1, 1 } do
		local f, _, P = folha(q * CFrame.new(l * w / 2, h, 0), CFrame.Angles(0, 0, rad(-l * 138)))
		P(-l * w / 4, 0.03, 0, w / 2 - 0.02, 0.06, d, c:Lerp(BRANCO, 0.08), M.Cardboard); P(-l * (w / 2 - 0.12), 0.07, 0, 0.2, 0.03, d + 0.02, hex("#cdb98c"))
		table.insert(fs, f)
	end
	guarda(A, q, "Caixa", tipo, "papelao", Vector3.new(0, h, d / 3), 0.9, fs, { Vector3.new(-w / 4, h * 0.25 + 0.05, 0), Vector3.new(w / 4, h * 0.25 + 0.05, 0) })
end
function Moveis.cofre(L: Lista, q: CFrame, A: Abres)
	local S, V = pincel(L, q)
	S(0, 1.6, -1.1, 3, 3.2, 0.3, FERRO, M.Metal); for _, x in { -1.35, 1.35 } do S(x, 1.6, 0.05, 0.3, 3.2, 2.1, FERRO, M.Metal) end; for _, y in { 0.15, 3.05 } do S(0, y, 0.05, 2.5, 0.3, 2.1, FERRO, M.Metal) end; V(0, 1.6, 0, 2.4, 0.1, 1.9, FERRO_CL, M.Metal)
	local f, _, P = folha(q * CFrame.new(-1.45, 1.6, 1.25), CFrame.Angles(0, rad(-108), 0))
	P(1.45, 0, 0, 2.9, 3.1, 0.4, FERRO_CL, M.Metal); cilindro(P, 1.6, 0.4, 0.3, 0.42, 0.2, "z", CROMO, M.Metal); P(1.6, -0.5, 0.3, 1, 0.14, 0.14, CROMO, M.Metal, 0, 0, 30); P(1.6, -0.5, 0.3, 1, 0.14, 0.14, CROMO, M.Metal, 0, 0, -60)
	guarda(A, q, "Cofre", "cofre", "metal", Vector3.new(0, 1.8, 1.6), 0.9, { f }, { Vector3.new(-0.6, 1.68, 0), Vector3.new(0.6, 1.68, 0), Vector3.new(0, 0.32, 0.1) })
end
-- geladeira de casa: congelador em cima, porta grande embaixo
function Moveis.refrigerador(L: Lista, q: CFrame, A: Abres)
	local S, V = pincel(L, q)
	local c = hex("#dcdad0")
	S(0, 3, -1, 2.6, 6, 0.2, c, M.Metal); for _, x in { -1.22, 1.22 } do S(x, 3, 0, 0.16, 6, 2, c, M.Metal) end; S(0, 5.95, 0, 2.6, 0.16, 2.1, c, M.Metal); S(0, 0.2, 0, 2.4, 0.4, 2, c, M.Metal); V(0, 4.3, 0, 2.3, 0.12, 1.9, c, M.Metal); for _, y in { 1.7, 3 } do V(0, y, 0, 2.3, 0.07, 1.7, CROMO, M.Metal) end
	local fs: { Folha } = {}
	for _, p in { { 5.15, 1.5, 70 }, { 2.3, 3.9, 114 } } do
		local f, _, P = folha(q * CFrame.new(1.3, p[1], 1.08), CFrame.Angles(0, rad(p[3]), 0))
		P(-1.3, 0, 0, 2.6, p[2], 0.2, c:Lerp(BRANCO, 0.3), M.Metal); P(-2.35, 0, 0.16, 0.12, p[2] * 0.5, 0.14, CROMO, M.Metal); if p[2] > 2 then P(-1, 0.8, 0.12, 0.5, 0.6, 0.03, AMARELO, nil, 0, 0, 7) end
		table.insert(fs, f)
	end
	guarda(A, q, "Geladeira", "cozinha", "metal", Vector3.new(-0.4, 3, 1.3), 0.8, fs, { Vector3.new(0, 1.76, 0.2), Vector3.new(0, 3.06, 0.2) })
end
function Moveis.sofa(L: Lista, q: CFrame, cor: Color3)
	local S, V = pincel(L, q)
	S(0, 0.9, 0.1, 6, 1.4, 2.4, cor, M.Fabric); V(0, 2.4, -1, 6, 2.2, 0.7, cor:Lerp(PRETO, 0.1), M.Fabric, -8, 0, 0); for _, x in { -3.1, 3.1 } do S(x, 1.3, 0, 0.7, 2.4, 2.8, cor:Lerp(PRETO, 0.18), M.Fabric) end
	for _, x in { -1.4, 1.4 } do V(x, 1.75, 0.2, 2.6, 0.4, 2.1, cor:Lerp(BRANCO, 0.12), M.Fabric, 0, x, 0) end
	usar(L, q, "sofa", -1.4, 1.95, 0.35); usar(L, q, "sofa", 1.4, 1.95, 0.35)
end
-- bancada de cozinha de casa: pia de um lado, fogão de duas bocas do outro; 4.4 x 3.2 x 2.2
function Moveis.bancada(L: Lista, q: CFrame, cor: Color3)
	local S, V = pincel(L, q)
	S(0, 1.5, 0, 4.4, 3, 2.1, cor, M.Wood); V(0, 3.06, 0.04, 4.5, 0.16, 2.3, hex("#c9c4b6"), M.Marble); V(0, 0.12, 1.06, 4.3, 0.24, 0.06, PRETO)
	for _, x in { -1.65, -0.6 } do V(x, 1.6, 1.08, 0.98, 2.4, 0.08, cor:Lerp(BRANCO, 0.12), M.Wood); V(x + (if x < -1 then 0.34 else -0.34), 1.9, 1.16, 0.1, 0.6, 0.1, CROMO, M.Metal) end
	V(-1.1, 3.15, 0.1, 1.7, 0.05, 1.3, FERRO_CL, M.Metal); V(-1.1, 3.18, 0.1, 1.4, 0.03, 1, FERRO, M.Metal); V(-1.1, 3.6, -0.75, 0.16, 1, 0.16, CROMO, M.Metal); V(-1.1, 4.05, -0.4, 0.16, 0.16, 0.8, CROMO, M.Metal); V(-0.75, 3.3, -0.75, 0.3, 0.2, 0.2, CROMO, M.Metal) -- cuba e torneira
	V(1.15, 1.6, 1.08, 1.9, 2.5, 0.1, BRANCO, M.Metal); V(1.15, 1.3, 1.14, 1.4, 1.1, 0.05, PRETO, M.Glass); V(1.15, 2.2, 1.22, 1.5, 0.12, 0.12, CROMO, M.Metal); for k = 0, 2 do V(0.6 + k * 0.55, 2.62, 1.16, 0.24, 0.24, 0.1, PRETO) end
	for _, x in { 0.65, 1.65 } do cilindro(V, x, 3.2, 0.05, 0.38, 0.12, "y", FERRO, M.Metal) end; cilindro(V, 0.65, 3.6, 0.05, 0.42, 0.7, "y", VERMELHO, M.Metal); V(0.65, 3.98, 0.05, 0.9, 0.08, 0.16, PRETO) -- bocas e panela
	usar(L, q, "pia", -1.1, 3.6, 1.1); usar(L, q, "fogao", 1.15, 3.6, 1.1)
end

-- lâmpada pendurada (q no teto) que acende; o interruptor fica em `chave` (quadro na parede, +Z para fora dela)
function Moveis.lampada(L: Lista, q: CFrame, chave: CFrame)
	local _, V = pincel(L, q)
	V(0, -0.4, 0, 0.08, 0.8, 0.08, PRETO); V(0, -0.85, 0, 1.1, 0.2, 1.1, hex("#d9a43a"), M.Metal); V(0, -1.05, 0, 0.4, 0.3, 0.4, BRANCO, M.Glass)
	local _, W = pincel(L, chave)
	W(0, 0, 0.04, 0.5, 0.75, 0.08, BRANCO, M.Plastic); W(0, 0.06, 0.1, 0.18, 0.32, 0.06, FERRO_CL, M.Plastic)
	table.insert(L, { cf = CFrame.new((q * CFrame.new(0, -1.3, 0)).Position), s = Vector3.one * 0.2, c = FERRO, solido = false, uso = "lampada" })
	usar(L, chave, "luz", 0, 0, 0.2)
end

-- canteiro de horta: caixa de tábua com terra e três fileiras de verdura; 7 x 5
function Moveis.horta(L: Lista, q: CFrame, r: Sorteio)
	local S, V = pincel(L, q)
	for _, z in { -2.4, 2.4 } do S(0, 0.45, z, 7, 0.9, 0.24, MADEIRA, M.Wood) end; for _, x in { -3.4, 3.4 } do S(x, 0.45, 0, 0.24, 0.9, 4.6, MADEIRA, M.Wood) end
	S(0, 0.35, 0, 6.6, 0.7, 4.6, hex("#5a4632"), M.Ground)
	for f = -1, 1 do
		for k = 0, 4 do
			local x, z, c = -2.6 + k * 1.3 + r(-0.15, 0.15), f * 1.45, if f == 0 then hex("#6d9a45") else hex("#4f7a38")
			if f == 0 then V(x, 1.2, z, 0.14, 1.1, 0.14, MAD_ESC, M.Wood); V(x, 1.4, z, 0.7, 0.8, 0.7, c, M.Grass, 0, r(0, 90), 0); V(x + 0.3, 1.3, z + 0.28, 0.26, 0.26, 0.26, VERMELHO)
			else V(x, 0.95, z, 0.95, 0.4, 0.95, c, M.Grass, 0, r(0, 90), 0); V(x, 1.15, z, 0.5, 0.3, 0.5, hex("#86b356"), M.Grass, 0, r(0, 90), 0) end
		end
	end
	V(3.1, 1.6, 2.1, 0.16, 2.6, 0.16, MAD_ESC, M.Wood, 0, 0, 5); V(3.1, 2.7, 2.1, 1.3, 0.7, 0.1, MADEIRA, M.Wood, 0, 0, 5)
	usar(L, q, "horta", 0, 1.4, 1.6)
end

-- bomba d'água manual sobre uma laje; 3 x 3
function Moveis.bomba(L: Lista, q: CFrame)
	local S, V = pincel(L, q)
	S(0, 0.2, 0, 3, 0.4, 3, hex("#8d877d"), M.Concrete); S(0, 1.7, -0.4, 0.6, 2.8, 0.6, hex("#3f6d5a"), M.Metal); V(0, 3.2, -0.4, 0.8, 0.4, 0.8, FERRO, M.Metal)
	V(0, 2.5, 0.2, 0.3, 0.3, 1, hex("#3f6d5a"), M.Metal); V(0, 2.25, 0.62, 0.3, 0.5, 0.26, hex("#3f6d5a"), M.Metal); V(0, 3.1, -1.3, 0.16, 0.16, 1.7, FERRO, M.Metal, -28, 0, 0); cilindro(V, 0, 0.75, 0.7, 0.55, 0.7, "y", FERRO_CL, M.Metal)
	usar(L, q, "poco", 0, 2, 1.2)
end

-- caixa registradora (q em cima do balcão): a gaveta do dinheiro abre
function Moveis.registradora(L: Lista, q: CFrame, A: Abres)
	local _, V = pincel(L, q)
	V(0, 0.35, 0, 1.8, 0.7, 1.6, FERRO, M.Metal); V(0, 1, -0.2, 1.6, 0.7, 0.9, FERRO, M.Metal, -22, 0, 0); V(0, 1.16, 0.12, 1.3, 0.4, 0.06, hex("#3a5a4a"), M.Glass, -22, 0, 0); for k = 0, 8 do V(-0.5 + (k % 3) * 0.24, 0.92 - math.floor(k / 3) * 0.12, 0.34 + math.floor(k / 3) * 0.14, 0.18, 0.08, 0.1, BRANCO) end
	gavetas(A, q, "Caixa registradora", "registradora", "metal", 0.82, 1.7, 1.3, 0.56, { 0.34 }, FERRO_CL, M.Metal)
end

return Moveis
