--!strict
-- O RIO TIETÊ do mapa da escola: canal reto, fundo e sujo que corta o mapa inteiro no fim da RUA DA FÁBRICA (rua 4).
--   Barranco de concreto inclinado dos dois lados (dá para sair da água por qualquer ponto), 12 studs de água de nadar
--   (Terrain, feita no sistema Mapa, que também abre o vão no chão), espuma, lixo boiando, aguapé, canos de esgoto.
--   Na cidade: ciclovia da marginal, árvores e capivaras. Do outro lado: uma faixa vazia com as torres de alta
--   tensão e o campinho, e depois o bairro que fecha o mapa (MargemModelo).
--   Atravessam: a PONTE da rua (com um buraco na pista), uma passarela de ferro e uma adutora.
-- Desenhado no eixo da rua 4: z = para longe da escola, x = ao longo do rio. Entra no mapa pelo BairrosModelo.
local Letras = require(script.Parent.Letras)
local RuasModelo = require(script.Parent.RuasModelo)
local Moveis = require(script.Parent.MoveisModelo)
local FabricaModelo = require(script.Parent.FabricaModelo)

local RioModelo = {}

RioModelo.RUA = RuasModelo.RIO.rua
RioModelo.Z0, RioModelo.Z1 = RuasModelo.RIO.de, RuasModelo.RIO.ate -- beiras do canal
RioModelo.FIM = 1024 -- até onde vai para cada lado (a borda do mapa)
RioModelo.NIVEL, RioModelo.FUNDO = -8, -20 -- a água vai de um ao outro (múltiplos de 4, a grade do Terrain)
RioModelo.PASSARELA, RioModelo.ADUTORA = -250, 236 -- x das outras travessias

local hex = Color3.fromHex
local M = Enum.Material
local rad, sin, cos = math.rad, math.sin, math.cos
local CONCRETO, CONC_ESC, CONC_CL, LODO, TERRA = hex("#8d877d"), hex("#635f58"), hex("#a8a295"), hex("#3f3d2c"), hex("#5e4e3a")
local FERRO, FERRO_CL, FERRUGEM, PRETO, BRANCO = hex("#3a3d41"), hex("#7d838a"), hex("#7a4a2e"), hex("#1c1d1f"), hex("#e2ddcf")
local VERMELHO, AMARELO, AZUL, VERDE, LARANJA = hex("#a83228"), hex("#d8a62a"), hex("#3d6e8f"), hex("#4f7a5a"), hex("#c9702a")
local ASFALTO, GRAMA, MATO, TRONCO, ESPUMA, ESGOTO = hex("#3c3936"), hex("#6a7340"), hex("#8a8448"), hex("#4a3a2c"), hex("#cfc9b4"), hex("#4b4a30")
local cilindro, pincel = Moveis.cilindro, Moveis.pincel

type L = Moveis.Lista
type Bloco = (number, number, number, number, number, number, Color3, Enum.Material?, number?, number?, number?, boolean?) -> ()
local function barra(B: Bloco, ax: number, ay: number, az: number, bx: number, by: number, bz: number, e: number, c: Color3, mat: Enum.Material?)
	local dx, dy, dz = bx - ax, by - ay, bz - az
	local plano = math.sqrt(dx * dx + dz * dz)
	B((ax + bx) / 2, (ay + by) / 2, (az + bz) / 2, e, e, math.sqrt(plano * plano + dy * dy), c, mat or M.Metal, -math.deg(math.atan2(dy, plano)), if plano < 0.01 then 0 else math.deg(math.atan2(dx, dz)), 0)
end

-- ============================== bichos ==============================
local function capivara(I: L, q: CFrame, deitada: boolean, e: number)
	local _, V = pincel(I, q)
	local c, c2 = hex("#7a5636"), hex("#5e4128")
	local h = if deitada then 0.75 * e else 1.6 * e
	V(0, h, 0, 1.5 * e, 1.5 * e, 3 * e, c, M.Fabric); V(0, h + 0.1 * e, -1.4 * e, 1.3 * e, 1.3 * e, 0.6 * e, c2, M.Fabric)
	V(0, h + 0.8 * e, 1.8 * e, 1.05 * e, 1.1 * e, 1.3 * e, c, M.Fabric); V(0, h + 0.65 * e, 2.6 * e, 0.95 * e, 0.8 * e, 0.6 * e, c2, M.Fabric)
	for _, l in { -1, 1 } do
		V(l * 0.42 * e, h + 1.45 * e, 1.35 * e, 0.24 * e, 0.3 * e, 0.16 * e, c2, M.Fabric); V(l * 0.54 * e, h + 1.05 * e, 2 * e, 0.06, 0.16 * e, 0.18 * e, PRETO)
		if not deitada then for _, z in { -1, 1 } do V(l * 0.5 * e, 0.45 * e, z * e, 0.4 * e, 0.9 * e, 0.4 * e, c2, M.Fabric) end end
	end
end
local function garca(I: L, q: CFrame)
	local _, V = pincel(I, q)
	for _, l in { -0.2, 0.2 } do V(l, 0.9, 0, 0.1, 1.8, 0.1, PRETO) end
	V(0, 2.1, 0, 0.7, 0.8, 1.5, BRANCO, M.Fabric, -18, 0, 0); V(0, 3, 0.7, 0.24, 1.5, 0.24, BRANCO, M.Fabric, 16, 0, 0); V(0, 3.85, 1, 0.34, 0.34, 0.6, BRANCO, M.Fabric); V(0, 3.8, 1.6, 0.12, 0.12, 0.8, AMARELO)
end

-- ============================== mato e árvores ==============================
local function arvore(o: FabricaModelo.Obra, x: number, z: number, tipo: number, e: number)
	local r = o.r
	local _, T = pincel(o.mod.inclinado, o.onde(x, 0, z, r(0, 360)))
	if tipo == 1 then -- eucalipto: tronco claro e alto, copa rala lá em cima
		local h = 22 * e
		o.S(x - 0.6, 0, z - 0.6, 1.2, h, 1.2, hex("#a89a84"), M.Wood); T(0.2, h * 0.4, 0.55, 0.8, 3, 0.3, hex("#7d6a52"), M.Wood)
		for k, p in { { 0, 1.5, 0, 5 }, { 2, -2, 1, 4 }, { -2, -3.4, -1, 3.8 }, { 0.6, -6.4, -1.8, 3 } } do T(p[1], h + p[2], p[3], p[4], 3.2, p[4], (if k % 2 == 0 then hex("#6b7a4e") else hex("#7c8a5a")), M.Grass, 0, k * 27, 0) end
	elseif tipo == 2 then -- seca
		o.S(x - 0.6, 0, z - 0.6, 1.2, 9 * e, 1.2, TRONCO, M.Wood); for k = 0, 3 do T(sin(k * 1.6) * 1.6, 7 * e + k * 0.9, cos(k * 1.6) * 1.6, 0.4, 4.4, 0.4, TRONCO, M.Wood, 42, k * 92, 0) end
	else -- copada, ou chorão com os galhos caindo para a água
		local c = if tipo == 3 then hex("#5f7438") else hex("#66803e")
		o.S(x - 0.8 * e, 0, z - 0.8 * e, 1.6 * e, 8 * e, 1.6 * e, TRONCO, M.Wood); T(1.5 * e, 8 * e, 0, 0.8, 4.6 * e, 0.8, TRONCO, M.Wood, 0, 0, -38); T(-1.5 * e, 8.4 * e, 0, 0.8, 4.6 * e, 0.8, TRONCO, M.Wood, 0, 0, 34)
		for k, p in { { 0, 13, 0, 6.6 }, { 3.6, 11.4, 1, 5.2 }, { -3.6, 11.8, -0.6, 5.4 }, { 0.2, 11, -3.6, 5 }, { -0.2, 11, 3.6, 4.8 } } do T(p[1] * e, p[2] * e, p[3] * e, p[4] * e, p[4] * 0.68 * e, p[4] * e, c:Lerp(TERRA, (k % 3) * 0.13), M.Grass, 0, k * 23, 0) end
		if tipo == 3 then for k = 0, 9 do local a = k * 0.63; local h = r(3, 6) * e; T(sin(a) * 5.6 * e, 10 * e - h / 2, cos(a) * 5.6 * e, 0.8, h, 0.4, c:Lerp(GRAMA, r(0, 0.8)), M.Grass, 0, k * 36, 0) end end
	end
end
local function tufo(o: FabricaModelo.Obra, x: number, z: number, y: number)
	local r = o.r
	for _ = 1, 3 do local h = r(0.6, 2.2); o.V(x + r(-1, 1), y, z + r(-1, 1), r(0.4, 1.1), h, r(0.4, 1.1), if r(0, 1) < 0.6 then GRAMA else MATO, M.Grass) end
end

-- ============================== lixo ==============================
local function lixo(I: L, q: CFrame, k: number, r: (number, number) -> number)
	local _, V = pincel(I, q)
	local t = k % 9
	if t == 0 then for j = 0, 7 do local a = rad(j * 45); V(sin(a) * 1, 0.2, cos(a) * 1, 0.95, 0.7, 0.55, PRETO, M.Plastic, 0, j * 45, 0) end -- pneu
	elseif t == 1 then V(0, 0.3, 0, 1.6, 1, 1.4, hex("#2a2c30"), M.Plastic, r(0, 20), 0, 0); V(0.1, 0.95, 0, 0.4, 0.5, 0.4, hex("#2a2c30"), M.Plastic) -- saco
	elseif t == 2 or t == 5 then for j = 0, 2 do cilindro(V, r(-1.4, 1.4), 0.1, r(-1.4, 1.4), 0.24, 1, if j == 1 then "x" else "z", if j == 0 then hex("#7fae8a") else hex("#a9c4cc"), M.Glass) end; V(r(-1, 1), 0.1, r(-1, 1), 0.7, 0.3, 0.5, ({ VERMELHO, AZUL, AMARELO })[k % 3 + 1], M.Plastic) -- garrafas e embalagem
	elseif t == 3 then V(0, 0.1, 0, 4, 0.3, 0.8, hex("#8a6a46"), M.Wood, 0, 0, 4); V(0.6, 0.2, 0.9, 2.8, 0.24, 0.6, hex("#6e5236"), M.Wood, 0, 24, 0) -- tábuas
	elseif t == 4 then V(0, 0.3, 0, 1.5, 1.1, 1, BRANCO, M.Plastic, 24, 0, 12); V(0, 0.9, 0.4, 0.8, 0.14, 0.14, BRANCO, M.Plastic, 24, 0, 12) -- galão
	elseif t == 6 then V(0, 0.2, 0, 2.2, 0.7, 1.6, hex("#b8ac94"), M.Cardboard, 6, 0, -8)
	elseif t == 7 then cilindro(V, 0, 0.3, 0, 1, 3, "x", if k % 2 == 0 then AZUL else FERRUGEM, M.CorrodedMetal); for _, l in { -0.8, 0.8 } do cilindro(V, l, 0.3, 0, 1.05, 0.14, "x", FERRO, M.Metal) end -- tambor
	else V(0, 0.4, 0, 0.9, 0.9, 0.9, VERMELHO, M.Plastic, 30, 30, 0); V(0, 0.4, 0, 0.92, 0.3, 0.92, BRANCO, M.Plastic, 30, 30, 0) end -- bola
end
local function sofa(I: L, q: CFrame, c: Color3)
	local S, V = pincel(I, q)
	S(0, 0.8, 0, 5.4, 1.2, 2.2, c, M.Fabric); V(0, 1.9, -0.9, 5.4, 1.8, 0.6, c, M.Fabric, -8, 0, 0); for _, l in { -2.6, 2.6 } do V(l, 1.4, 0, 0.6, 1.4, 2.2, c:Lerp(PRETO, 0.2), M.Fabric) end; V(1.1, 1.5, 0.1, 2, 0.4, 1.8, c:Lerp(BRANCO, 0.15), M.Fabric, 0, 9, 0)
end

-- torre de alta tensão em treliça; x, z do pé
local ALTO = 58
local function torre(I: L, x: number, z: number)
	local S, V = pincel(I, CFrame.new(x, 0, z))
	local function w(y: number): number return 4.6 - y / ALTO * 3.8 end
	for _, a in { -1, 1 } do for _, b in { -1, 1 } do
		S(a * 4.6, 0.6, b * 4.6, 1.8, 1.2, 1.8, CONCRETO, M.Concrete); barra(S, a * 4.6, 0, b * 4.6, a * w(20), 20, b * w(20), 0.5, FERRO_CL); barra(V, a * w(20), 20, b * w(20), a * 0.8, ALTO, b * 0.8, 0.4, FERRO_CL)
	end end
	for k = 0, 5 do
		local y, y2 = 2 + k * 8, 10 + k * 8
		local a, b = w(y), w(y2)
		for _, l in { -1, 1 } do barra(V, -a, y, l * a, b, y2, l * b, 0.22, FERRO_CL); barra(V, a, y, l * a, -b, y2, l * b, 0.22, FERRO_CL); barra(V, l * a, y, -a, l * b, y2, b, 0.22, FERRO_CL); V(0, y2, l * b, 2 * b, 0.22, 0.22, FERRO_CL, M.Metal); V(l * b, y2, 0, 0.22, 0.22, 2 * b, FERRO_CL, M.Metal) end
	end
	for _, y in { 42, 50 } do
		for _, l in { -1, 1 } do barra(V, 0, y + 2.4, 0, 0, y, l * 10, 0.3, FERRO_CL); barra(V, 0, y - 0.6, 0, 0, y, l * 10, 0.34, FERRO_CL); cilindro(V, 0, y - 1.3, l * 9.6, 0.3, 2.2, "y", hex("#7a9a94"), M.Glass) end
	end
	V(0, 3.4, -4.9, 2.4, 1.6, 0.1, AMARELO, M.Metal); V(0, 3.4, -4.96, 0.4, 1, 0.04, PRETO)
end

-- boca de esgoto no barranco: `l` = 1 na beira da cidade (olha para +Z), -1 na outra
local function boca(o: FabricaModelo.Obra, x: number, l: number)
	local I = o.mod.inclinado
	local beira = if l > 0 then RioModelo.Z0 else RioModelo.Z1
	local S, V = pincel(I, CFrame.new(x, -3.6, beira + l * 3.4) * CFrame.Angles(0, if l > 0 then 0 else math.pi, 0))
	for j = 0, 7 do local a = rad(j * 45); S(sin(a) * 2.2, cos(a) * 2.2, 0, 2, 0.5, 5, CONC_CL, M.Concrete, 0, 0, -j * 45) end; V(0, 0, -1.6, 3.6, 3.6, 0.2, PRETO); S(0, -0.4, -1.8, 8, 7, 2.6, CONC_ESC, M.Concrete)
	for j = -1, 1 do V(j * 1.1, 0, 2.3, 0.2, 3.8, 0.2, FERRUGEM, M.CorrodedMetal, 0, 0, j * 8) end
	V(0, -1.6, 0.6, 2.6, 0.3, 4.4, ESGOTO, M.Glass); V(0, -3.2, 3.2, 2.4, 3.6, 0.5, ESGOTO, M.Glass, -14, 0, 0); V(0, -2.6, 3.3, 0.8, 3, 0.56, ESPUMA, M.Glass, -14, 0, 0)
	for k = 0, 9 do V(o.r(-4, 4), -4.3, 4 + o.r(0, 6), o.r(1, 3), o.r(0.3, 1.2), o.r(1, 3), ESPUMA:Lerp(LODO, o.r(0, 0.25)), M.Fabric, 0, k * 40, 0) end
end

function RioModelo.montar(): FabricaModelo.Modelo
	local o = FabricaModelo.obra(7331)
	local S, V, r, onde, em, mod = o.S, o.V, o.r, o.onde, o.em, o.mod
	local I = mod.inclinado
	local Z0, Z1, FIM, AG, FU = RioModelo.Z0, RioModelo.Z1, RioModelo.FIM, RioModelo.NIVEL, RioModelo.FUNDO
	local PA, AD = RioModelo.PASSARELA, RioModelo.ADUTORA
	local PT = 16 -- meia largura da ponte
	local DENSO = 500 -- detalhe só até aqui; mais longe fica o canal e umas árvores
	local function beira(l: number): number return if l > 0 then Z0 else Z1 end
	-- ponto do barranco: d studs para dentro do canal (desce 1,25 por stud)
	local function yEm(d: number): number return -d * 1.25 end

	-- ===== canal =====
	local PASSO = 32
	local LADO, ANG = 16, math.deg(math.atan2(20, 16)) -- corre 16 e desce 20
	local comp = math.sqrt(LADO * LADO + 400)
	for x = -FIM, FIM - PASSO, PASSO do
		for _, l in { -1, 1 } do
			local B, P = pincel(I, CFrame.new(x + PASSO / 2, 0, beira(l)) * CFrame.Angles(0, if l > 0 then 0 else math.pi, 0))
			local a = rad(ANG)
			local tom = CONCRETO:Lerp(CONC_ESC, r(0, 0.45))
			B(0, -10 - cos(a) * 1, 8 - sin(a) * 1, PASSO, 2, comp, tom, M.Concrete, ANG, 0, 0)
			P(0, yEm(5.8) + 0.03, 5.8 + 0.03, PASSO, 0.06, 2.6, LODO:Lerp(GRAMA, 0.25), M.Slate, ANG, 0, 0) -- marca da água
			-- a guia da beira para onde a ponte começa (senão vira degrau na rua)
			local ga, gb = x, x + PASSO
			if gb > -PT and ga < 0 then gb = -PT elseif ga < PT and gb > 0 then ga = PT end
			S(ga, -0.1, if l > 0 then Z0 - 1.8 else Z1, gb - ga, 0.6, 1.8, CONC_CL:Lerp(CONCRETO, r(0, 0.6)), M.Concrete)
			if math.abs(x) < DENSO then
				P(PASSO / 2 - 0.1, yEm(4) + 0.03, 4 + 0.03, 0.2, 0.05, 12, CONC_ESC, nil, ANG, 0, 0); P(0, yEm(2.6) + 0.03, 2.63, PASSO, 0.05, 0.2, CONC_ESC, nil, ANG, 0, 0)
				for _ = 1, 2 do local d = r(1, 6); P(r(-15, 15), yEm(d) + 0.04, d + 0.04, r(0.6, 2), 0.05, r(2, 5), LODO:Lerp(CONC_ESC, r(0.2, 0.7)), M.Slate, ANG, 0, 0) end -- escorrido
				if r(0, 1) < 0.6 then local d = r(1, 5); P(r(-14, 14), yEm(d) + 0.5, d, r(0.8, 1.6), r(1, 2.2), r(0.8, 1.6), GRAMA:Lerp(MATO, r(0, 0.8)), M.Grass) end -- mato na rachadura
				if r(0, 1) < 0.5 then local w = r(6, 13); B(r(-8, 8), yEm(6.6) - 0.6, 7.4, w, 2, r(3, 5), LODO, M.Ground, 8, r(-8, 8), 0) end -- banco de lodo na linha d'água
			end
		end
		S(x, FU - 2, Z0 + 12, PASSO, 2, Z1 - Z0 - 24, LODO, M.Ground)
	end
	for _, l in { -1, 1 } do S(if l < 0 then -FIM else FIM - 3, FU, Z0, 3, 26, Z1 - Z0, CONC_ESC, M.Concrete) end -- as comportas nas bordas do mapa

	-- ===== a ponte da Rua da Fábrica =====
	do
		local BUR0, BUR1 = 643, 653 -- buraco na pista da direita
		local function pista(y: number, h: number, x0: number, x1: number, c: Color3, mat: Enum.Material, solido: boolean)
			local f = if solido then S else V
			if x0 < 9 and x1 > 1.6 then
				if x0 < 1.6 then f(x0, y, Z0, 1.6 - x0, h, Z1 - Z0, c, mat) end; if x1 > 9 then f(9, y, Z0, x1 - 9, h, Z1 - Z0, c, mat) end
				f(1.6, y, Z0, 7.4, h, BUR0 - Z0, c, mat); f(1.6, y, BUR1, 7.4, h, Z1 - BUR1, c, mat)
			else f(x0, y, Z0, x1 - x0, h, Z1 - Z0, c, mat) end
		end
		pista(-2, 2, -PT, PT, CONCRETO, M.Concrete, true); pista(0, 0.1, -10, 10, ASFALTO, M.Asphalt, false)
		for _, l in { -1, 1 } do S(if l > 0 then 10 else -15, 0, Z0 - 6, 5, 0.4, Z1 - Z0 + 12, CONC_CL, M.Concrete) end
		for z = Z0 + 3, Z1 - 9, 14 do V(-0.25, 0.1, z, 0.5, 0.03, 7, AMARELO) end; for k = 0, 9 do V(r(-9, -2), 0.1, r(Z0, Z1 - 5), r(1, 4), 0.02, r(1, 4), hex("#2e2b29"), M.Asphalt) end
		-- vergalhão e cavaletes em volta do buraco
		do local _, P = pincel(I, CFrame.new(0, 0, 0)); for k = 0, 6 do P(2.3 + k, -0.9, BUR0 + r(0.6, 1.6), 0.14, 0.14, r(2, 5), FERRUGEM, M.CorrodedMetal, r(-6, 24), r(-10, 10), 0); if k % 2 == 0 then P(2.3 + k, -1, BUR1 - 1, 0.14, 0.14, 3, FERRUGEM, M.CorrodedMetal, r(-24, 6), 0, 0) end end end
		for k = 0, 9 do V(r(0, 9.6), 0.1, if k % 2 == 0 then BUR0 - r(0.4, 1.8) else BUR1 + r(0, 1.4), r(0.5, 1.5), r(0.2, 0.7), r(0.5, 1.4), CONCRETO, M.Concrete) end
		for _, z in { BUR0 - 4, BUR1 + 4 } do local B, P = pincel(I, onde(5.2, 0.1, z, r(-9, 9))); for _, x in { -2.4, 2.4 } do P(x, 1.4, 0, 0.3, 2.8, 1.4, FERRO, M.Metal) end; B(0, 2.4, 0, 6.4, 0.9, 0.24, BRANCO, M.Wood); for j = 0, 3 do P(-2.5 + j * 1.6, 2.4, 0, 0.7, 0.92, 0.28, LARANJA, M.Wood, 0, 0, 0) end end
		-- parapeito de concreto vazado; um pedaço foi embora (alguém passou direto)
		for _, l in { -1, 1 } do
			local x = if l > 0 then 15 else -16
			for k = 0, 16 do
				local z = Z0 + k * 4
				if l < 0 and (k == 10 or k == 11) then V(x - 0.6, -1.4, z + 0.6, 1.4, 0.8, 2.4, CONC_ESC, M.Concrete); continue end
				S(x, 0, z, 1, 3.4, 0.9, CONC_CL, M.Concrete); S(x + 0.1, 2.8, z + 0.9, 0.8, 0.6, 3.1, CONC_CL, M.Concrete); S(x + 0.25, 0.4, z + 0.9, 0.5, 0.5, 3.1, CONCRETO, M.Concrete); for j = 0, 2 do V(x + 0.3, 0.9, z + 1.3 + j * 1, 0.4, 1.9, 0.4, CONCRETO, M.Concrete) end; S(x + 0.35, 0.9, z + 0.9, 0.3, 1.9, 3.1, CONC_ESC, M.Concrete)
			end
			-- arcos do lado de fora: três vãos em aduelas
			for v = 0, 2 do
				local c, meio = Z0 + 12.6 + v * 21.4, if v == 1 then 10.7 else 10.2
				for k = -5, 5 do local h = 1.2 + (k / 5) ^ 2 * 7.6; V(if l > 0 then PT - 0.4 else -PT - 0.4, -2 - h, c + (k - 0.5) * meio / 5.5, 0.8, h, meio / 5.5, if k % 2 == 0 then CONCRETO else CONC_CL, M.Concrete) end
			end
			for z = Z0 + 8, Z1, 26 do -- postes duplos, uns apagados
				S(l * 13.6 - 0.25, 0.4, z, 0.5, 12, 0.5, FERRO, M.Metal); V(l * 13.6 - 0.6, 0.4, z - 0.35, 1.2, 1.4, 1.2, FERRO, M.Metal); V(l * 13.6 - 1.8, 12.2, z + 0.1, 3.6, 0.3, 0.3, FERRO, M.Metal); for _, s in { -1.7, 1.7 } do V(l * 13.6 + s - 0.5, 11, z - 0.25, 1, 1.2, 1, hex("#ffe2a8"), if (z + l) % 3 == 1 then M.Neon else M.Glass) end
			end
		end
		for _, z in { Z0 + 23.3, Z1 - 23.3 } do -- pilares na água, com a quina que corta a correnteza e a régua do nível
			S(-15, FU, z - 1.6, 30, -2 - FU, 3.2, CONCRETO, M.Concrete); S(-16.4, FU, z - 2.6, 32.8, 13, 5.2, CONC_ESC, M.Concrete); for _, l in { -1, 1 } do local B = pincel(I, onde(l * 16.4, FU + 6.5, z, 45)); B(0, 0, 0, 3.7, 13, 3.7, CONC_ESC, M.Concrete) end
			V(-16.5, AG - 1, z - 2.7, 33, 1.3, 5.4, LODO, M.Slate)
			for k = 0, 7 do V(10, AG + k * 0.7, z - 1.68, 1, 0.35, 0.08, if k > 4 then VERMELHO else BRANCO) end
		end
		-- cabeceiras: quatro torres de pedra com bandeira, e o nome
		for _, x in { -18.6, 15.6 } do for _, z in { Z0 - 3.4, Z1 + 0.4 } do
			S(x, 0, z, 3, 11, 3, CONC_CL, M.Concrete); V(x - 0.4, 0, z - 0.4, 3.8, 1.6, 3.8, CONCRETO, M.Concrete); V(x - 0.3, 10.4, z - 0.3, 3.6, 0.5, 3.6, CONCRETO, M.Concrete); V(x + 0.6, 11, z + 0.6, 1.8, 1.4, 1.8, CONC_CL, M.Concrete); V(x + 1.4, 12.4, z + 1.4, 0.2, 7, 0.2, FERRO, M.Metal); V(x + 1.6, 16.6, z + 1.45, 3.4, 2.2, 0.1, if x < 0 then VERMELHO else VERDE, M.Fabric)
		end end
		for _, s in { -1, 1 } do
			local z = if s < 0 then Z0 - 8 else Z1 + 8
			for _, x in { -17.4, 16.8 } do S(x, 0, z - 0.3, 0.6, 15, 0.6, FERRO, M.Metal) end; V(-17.4, 14.6, z - 0.2, 34.8, 0.5, 0.4, FERRO, M.Metal); V(-14, 11.4, z - 0.15, 28, 3.6, 0.3, hex("#2f6a48"), M.Metal)
			Letras.escrever(mod.visual, "RIO TIETE", -5.4, 13.2, z + s * 0.2, 0.3, 0.08, s, BRANCO); Letras.escrever(mod.visual, if s < 0 then "MARGINAL" else "CENTRO", 7.6 - (if s < 0 then 0 else 1), 13.2, z + s * 0.2, 0.2, 0.08, s, AMARELO)
		end
		o.carro("seda", "batido", VERMELHO, 5.2, 0.1, 629, false, 1, true); o.carro("picape", "queimado", FERRUGEM, 5, 0.1, 672, false, 1, true)
		-- acampamento embaixo da ponte, na beira da cidade: laje, colchão, fogo apagado
		S(-15, -3.2, Z0 + 0.4, 9, 0.6, 7, CONC_ESC, M.Concrete); do local _, P = pincel(I, onde(-11, -2.6, Z0 + 3.4, 12)); P(0, 0.3, 0, 5, 0.5, 2.6, hex("#a9a288"), M.Fabric); P(-1, 0.6, 0, 3, 0.14, 2.7, AZUL, M.Fabric, 0, 5, 0) end
	end

	-- escadas de concreto que descem até a água, nas duas beiras
	for _, p in { { 24, 1 }, { -24, -1 }, { PA + 9, 1 }, { PA - 9, -1 }, { AD - 12, 1 }, { 120, -1 } } do
		local l = p[2]
		for k = 0, 9 do local d = 0.4 + k * 0.8; local z = beira(l) + l * d; S(p[1] - 2, yEm(d) - 1.1, math.min(z, z + l * 1.4), 4, 1.3, 1.4, CONC_CL, M.Concrete) end
		for _, s in { -2.1, 2.1 } do local _, P = pincel(I, CFrame.new()); barra(P, p[1] + s, 3, beira(l), p[1] + s, -7, beira(l) + l * 8, 0.2, AMARELO); barra(P, p[1] + s, 0, beira(l), p[1] + s, 3, beira(l), 0.2, AMARELO); barra(P, p[1] + s, -7, beira(l) + l * 5.6, p[1] + s, -4, beira(l) + l * 5.6, 0.2, AMARELO) end
	end

	-- ===== passarela de ferro =====
	do
		local B, P = pincel(I, CFrame.new(PA, 0, 0))
		B(0, 0.3, 650, 5, 0.4, Z1 - Z0 + 8, FERRO_CL, M.DiamondPlate); for _, l in { -2.5, 2.5 } do
			B(l, 0.2, 650, 0.4, 1, Z1 - Z0 + 8, VERDE, M.Metal); B(l, 4.6, 650, 0.34, 0.34, Z1 - Z0 + 8, VERDE, M.Metal); B(l, 2.4, 650, 0.14, 0.14, Z1 - Z0 + 8, VERDE, M.Metal)
			for k = 0, 18 do local z = Z0 - 4 + k * 4.222; P(l, 2.4, z, 0.3, 4.6, 0.3, VERDE, M.Metal); if k < 18 then barra(P, l, if k % 2 == 0 then 0.4 else 4.5, z, l, if k % 2 == 0 then 4.5 else 0.4, z + 4.222, 0.2, VERDE) end end
		end
		for _, z in { 638, 662 } do for _, x in { -1.9, 1.9 } do cilindro(B, x, FU / 2, z, 0.8, -FU, "y", CONCRETO, M.Concrete) end; P(0, -1, z, 6, 1, 1.4, CONCRETO, M.Concrete); P(0, -5, z, 3.8, 0.4, 0.4, FERRO, M.Metal) end
		for k = 0, 4 do P(r(-1.6, 1.6), 0.54, 625 + k * 12, r(0.8, 1.6), 0.05, r(0.8, 2), FERRUGEM, M.CorrodedMetal, 0, r(0, 90), 0) end
	end
	-- ===== adutora (cano que atravessa; dá para ir por cima) =====
	do
		local B, P = pincel(I, CFrame.new(AD, 0, 0))
		cilindro(B, 0, 1.4, 650, 2, Z1 - Z0 + 24, "z", hex("#4f7f8c"), M.Metal); for k = 0, 7 do cilindro(P, 0, 1.4, 608 + k * 12, 2.2, 0.6, "z", hex("#3d6670"), M.Metal) end
		for _, z in { 606, 694 } do B(0, 0.4, z, 6.4, 5.6, 4, CONCRETO, M.Concrete) end; for _, z in { 634, 666 } do B(0, FU / 2 - 0.6, z, 3, -FU, 3, CONCRETO, M.Concrete); P(0, -0.6, z, 5, 1, 3.4, CONC_ESC, M.Concrete) end
		for k = 0, 3 do P(1.6 + k * 0.6, 0.6 - k * k * 0.9, 644, 0.4, 1 + k * 0.8, 0.5, hex("#a9c4cc"), M.Glass, 0, 0, 24) end; P(0, 3.42, 652, 1.8, 0.06, 4, FERRUGEM, M.CorrodedMetal) -- vazamento
		local _, T = pincel(I, onde(AD, 0, 603.8, 180)); T(0, 2.4, 0, 4, 1.4, 0.1, AZUL, M.Metal); Moveis.texto(I, onde(AD, 0, 603.8, 180), "AGUA", 0, 2.4, 0.08, 0.16, BRANCO)
	end

	-- ===== canos de esgoto, espuma e lixo na água =====
	for _, p in { { -64, 1 }, { 78, 1 }, { -178, 1 }, { 330, 1 }, { -390, 1 }, { -120, -1 }, { 186, -1 }, { 400, -1 } } do boca(o, p[1], p[2]) end
	do
		local _, P = pincel(I, CFrame.new())
		local function espuma(x: number, z: number, n: number, abre: number)
			for k = 1, n * 2 do -- flocos: baixos e largos na beirada da mancha, montinhos no meio
				local a, d = r(0, 2 * math.pi), r(0, 1)
				local w = r(0.7, 2.6) * (1.3 - d * 0.5)
				P(x + sin(a) * d * abre * 1.5, AG + 0.02, z + cos(a) * d * abre, w, 0.16 + (1 - d) * r(0.1, 1.3), w * r(0.7, 1), ESPUMA:Lerp(LODO, d * 0.4 + r(0, 0.16)), M.SmoothPlastic, 0, r(0, 90), 0)
			end
		end
		espuma(24, 639, 26, 7); espuma(26, 662, 26, 7); espuma(-26, 650, 12, 8); espuma(PA + 8, 638, 12, 5); espuma(PA + 8, 662, 10, 5); espuma(AD + 9, 650, 14, 8)
		for _ = 1, 12 do espuma(r(-DENSO, DENSO), r(630, 670), 7, 6) end
		for k = 1, 110 do local x = r(-DENSO, DENSO); if math.abs(x) < 17 or math.abs(x - PA) < 4 or math.abs(x - AD) < 4 then continue end; lixo(I, onde(x, AG - 0.1, r(627, 673), r(0, 360)), k, r) end
		for k = 1, 46 do local l = if k % 2 == 0 then 1 else -1; local d = r(-7, -2.4); lixo(I, onde(if l > 0 then r(-DENSO, DENSO) else r(-300, 300), 0, beira(l) + l * d, r(0, 360)), k * 2 + 1, r) end -- e nas beiras
		for k = 1, 16 do -- ilhas de aguapé
			local x, z = r(-DENSO, DENSO), if k % 2 == 0 then r(626, 634) else r(666, 674)
			for j = 1, 8 do local px, pz = x + r(-4, 4), z + r(-2.4, 2.4); P(px, AG + 0.1, pz, r(1.2, 2.4), 0.24, r(1.2, 2.2), VERDE:Lerp(GRAMA, r(0, 1)), M.Grass, 0, r(0, 90), 0); P(px, AG + 0.6, pz, 0.5, 1, 0.5, hex("#5f8a3a"), M.Grass, r(-14, 14), 0, r(-14, 14)); if j % 4 == 0 then P(px, AG + 1.3, pz, 0.5, 0.6, 0.5, hex("#9a7ab0"), M.Plastic) end end
		end
		-- carro afundado de bico, geladeira, carrinho de feira e sofá
		o.carro("kombi", "largado", BRANCO, -96, AG - 3.6, 646, true, 1, false); S(-104, FU, 641, 16, AG - 3.6 - FU, 10, LODO, M.Ground); espuma(-96, 640, 9, 4)
		P(146, AG + 0.3, 634, 2.6, 2, 5.4, BRANCO, M.Metal, 8, 34, 10); P(146.4, AG + 1.4, 634.2, 2.2, 0.1, 0.2, FERRO, M.Metal, 8, 34, 10); sofa(I, onde(-150, AG - 0.7, 664, 40) * CFrame.Angles(0.12, 0, 0.1), hex("#7a4a3a"))
	end

	-- ===== draga encalhada =====
	do
		local x, z, y = 128, 654, AG - 1.6
		local B, P = pincel(I, onde(x, y, z, 97) * CFrame.Angles(0, 0, rad(3)))
		B(0, 1.4, 0, 14, 3.4, 30, FERRUGEM, M.CorrodedMetal); P(0, 3.14, 0, 13.4, 0.1, 29.4, FERRO_CL, M.DiamondPlate); P(0, 2.6, 0, 14.1, 0.5, 30.1, AMARELO, M.Metal); B(0, 0.8, 16, 11, 2.6, 3, FERRUGEM, M.CorrodedMetal)
		for _, l in { -6.8, 6.8 } do for k = 0, 5 do if (k + l) % 3 ~= 0 then P(l, 4.6, -13.6 + k * 5.4, 0.2, 3, 0.2, AMARELO, M.Metal) end end; P(l, 6, 4, 0.16, 0.16, 20, AMARELO, M.Metal) end
		for _, l in { -2.9, 2.9 } do B(l, 6.6, -9, 0.4, 7, 7, BRANCO, M.Metal) end; B(0, 6.6, -12.4, 6, 7, 0.4, BRANCO, M.Metal); B(0, 10.3, -9, 7.4, 0.5, 8.2, VERMELHO, M.Metal); P(0, 7.6, -12.64, 4.4, 2.4, 0.1, hex("#7fa3b0"), M.Glass); cilindro(P, 1.8, 12.6, -11, 0.5, 4.4, "y", FERRO, M.Metal) -- cabine aberta atrás
		B(0, 4.6, 5, 4.6, 2.8, 4.6, AMARELO, M.Metal); barra(B, 0, 6, 6, 0, 17, 17, 1, AMARELO); barra(P, 0, 17, 17, 0, 9, 25, 0.8, AMARELO); barra(P, 0, 6, 3, 0, 17, 16, 0.14, PRETO); B(0, 7.4, 25.6, 3.4, 3, 2.6, FERRO, M.CorrodedMetal); for j = -1, 1 do P(j * 1.2, 5.6, 26.4, 0.4, 0.9, 0.5, FERRO_CL, M.Metal) end
		B(-3, 4, 11, 5, 2, 6, LODO, M.Ground, 0, 14, 0); for k = 0, 5 do P(-3 + r(-2, 2), 5.1, 11 + r(-2, 2), r(0.6, 1.4), 0.5, r(0.6, 1.4), ({ AZUL, VERMELHO, BRANCO })[k % 3 + 1], M.Plastic, 0, k * 40, 10) end
		table.insert(mod.escadas, { o = Vector3.new(x - 6, AG - 5, z - 9.6), s = Vector3.new(2, 9, 1), c = FERRUGEM, mat = M.Metal }); S(x - 6, AG + 1.6, z - 8.7, 2, 0.4, 2.4, FERRO_CL, M.Metal)
		em(mod.suprimentos, x, AG + 2.3, z + 3)
	end
	-- barquinho emborcado
	do local B, P = pincel(I, onde(-52, 0.2, 701, 24)); B(0, 0.7, 0, 3.2, 1.2, 7, hex("#4a7a8a"), M.Wood); P(0, 1.4, 0, 1.6, 0.5, 6, hex("#3d6670"), M.Wood); P(0, 0.7, 3.9, 2, 1, 1, hex("#4a7a8a"), M.Wood); P(3, 0.2, 0.6, 0.3, 0.2, 6, hex("#8a6a46"), M.Wood, 0, 14, 0) end

	-- ===== beira da cidade: marginal com ciclovia, árvores, bancos, capivaras =====
	for _, t in { { -DENSO, PA - 4 }, { PA + 4, -30 }, { 30, AD - 5 }, { AD + 5, DENSO } } do
		local x = t[1]
		while x < t[2] - 1 do
			local w = math.min(24, t[2] - x)
			V(x, 0, 604.4, w, 0.08, 6.4, hex("#8a3f34"):Lerp(CONC_ESC, r(0, 0.3)), M.Concrete); V(x + 1, 0.08, 607.4, math.min(4, w - 1), 0.02, 0.3, BRANCO); V(x + 13, 0.08, 607.4, 4, 0.02, 0.3, BRANCO); for _, z in { 604.4, 610.5 } do V(x, 0.08, z, w, 0.03, 0.24, BRANCO) end
			x += 24
		end
		for k = 0, math.floor((t[2] - t[1]) / 8) - 1 do -- guarda-corpo, com falhas
			local gx = t[1] + k * 8
			local livre = true
			for _, e in { 24, PA + 9, AD - 12 } do if math.abs(gx + 4 - e) < 7 then livre = false end end
			if not livre or r(0, 1) < 0.16 then continue end
			S(gx, 0.5, 614.6, 0.4, 3, 0.4, FERRO, M.Metal); S(gx, 3.1, 614.7, 8, 0.3, 0.3, AMARELO, M.Metal); V(gx, 1.8, 614.75, 8, 0.2, 0.2, AMARELO, M.Metal)
		end
	end
	local function longe(x: number, m: number): boolean return math.abs(x) > 40 + m and math.abs(x - PA) > 6 + m and math.abs(x - AD) > 6 + m end
	for k = 0, 40 do -- renque de árvores junto da ciclovia
		local x = -DENSO + 12 + k * 24.4 + r(-4, 4)
		if longe(x, 2) then arvore(o, x, r(596, 600.6), ({ 3, 4, 4, 1, 3, 4, 2 })[k % 7 + 1], r(0.8, 1.1)) end
	end
	for k = 0, 30 do -- o vazio entre as casas e o rio, só mato e umas árvores
		local x = (if k % 2 == 0 then 1 else -1) * r(130, DENSO)
		local fim = 600 - math.abs(x) * 0.577 + 62 -- as casas do anel recuam na diagonal
		if longe(x, 2) and fim < 588 then if k % 3 == 0 then arvore(o, x, r(fim, 589), 1 + k % 4, r(0.8, 1.2)) end; for _ = 1, 3 do tufo(o, x + r(-14, 14), r(fim, 594), 0) end end
	end
	for _, x in { -300, -206, -140, 104, 182, 296 } do -- bancos virados para o rio e postes
		local B, P = pincel(I, onde(x, 0, 602, 0)); for j = 0, 2 do P(0, 1.6, -0.5 + j * 0.5, 5, 0.16, 0.42, hex("#8a6238"), M.Wood) end; B(0, 0.8, 0, 4.4, 1.4, 1.3, CONCRETO, M.Concrete); P(0, 2.7, -0.8, 5, 0.9, 0.14, hex("#8a6238"), M.Wood, -10, 0, 0)
		S(x + 9, 0, 602, 0.5, 13, 0.5, FERRO, M.Metal); V(x + 9.1, 12.8, 602, 0.3, 0.3, 4.6, FERRO, M.Metal); V(x + 8.8, 12.4, 605.6, 0.9, 0.4, 1.6, hex("#ffe2a8"), if x % 4 == 0 then M.Neon else M.Glass)
	end
	for k, p in { { -84, 1 }, { 52, 1 }, { -330, 1 }, { 270, 1 }, { 60, -1 }, { -200, -1 } } do -- placas
		local z = beira(p[2]) - p[2] * 3
		local q = onde(p[1], 0, z, if p[2] > 0 then 180 else 0)
		local B, P = pincel(I, q); for _, x in { -2.4, 2.4 } do B(x, 2.6, 0, 0.24, 5.2, 0.24, FERRO, M.Metal) end; P(0, 4.6, 0, 6.6, 3, 0.16, if k % 2 == 1 then AMARELO else BRANCO, M.Metal); Moveis.texto(I, q, "PERIGO", 0, 5.3, 0.1, 0.2, if k % 2 == 1 then PRETO else VERMELHO); Moveis.texto(I, q, "AGUA POLUIDA", 0, 4, 0.1, 0.12, PRETO)
	end
	for k, p in { { -100, 612.6, 40 }, { -104, 611.6, 100 }, { -96.6, 612.4, -30 }, { -108, 603, 160 }, { -93, 603.4, 200 }, { 206, 612.6, 80 }, { 211, 611.8, 20 } } do capivara(I, onde(p[1], 0.1, p[2], p[3]), k % 3 == 1, if k == 3 or k == 5 then 0.6 else 1) end
	capivara(I, onde(-88, AG - 1.3, 630, 90), false, 1); capivara(I, onde(-82, AG - 1.3, 632, 80), false, 1) -- nadando
	for _, p in { { 60, 0.5, 615, 20 }, { -140, 0.5, 685, 190 }, { 122, AG + 1.9, 648, 60 }, { -34, AG + 0.2, 627, 0 }, { 344, 0.5, 615, -20 }, { -260, 4.8, 640, 90 } } do garca(I, onde(p[1], p[2], p[3], p[4])) end

	-- ===== o outro lado: a faixa vazia =====
	for _, x in { -435, -225, 225, 435 } do torre(I, x, 716) end
	do -- os cabos, com barriga, passam por cima da rua
		local _, P = pincel(I, CFrame.new()); local T = { -FIM, -435, -225, 225, 435, FIM }
		for k = 1, #T - 1 do for _, y in { 40.7, 48.7 } do for _, l in { -9.6, 9.6 } do
			local a, b = T[k], T[k + 1]; local n = 4
			for j = 0, n - 1 do local u, w = j / n, (j + 1) / n; barra(P, a + (b - a) * u, y - sin(u * math.pi) * 6, 716 + l, a + (b - a) * w, y - sin(w * math.pi) * 6, 716 + l, 0.16, PRETO) end
		end end end
	end
	for k = 0, 33 do -- mata ciliar rala; de 40 a 190 fica aberto de propósito
		local x = -DENSO + 10 + k * 30 + r(-9, 9)
		if not longe(x, 0) or math.abs(x) > 300 or (x > 40 and x < 190) or math.abs(math.abs(x) - 225) < 9 or math.abs(math.abs(x) - 435) < 9 then continue end
		arvore(o, x, r(692, 702), ({ 3, 1, 4, 2, 1 })[k % 5 + 1], r(0.8, 1.15)); if k % 2 == 0 then arvore(o, x + r(-8, 8), r(734, 742), 1 + k % 4, r(0.8, 1.25)) end
	end
	for _ = 1, 70 do local x = r(-DENSO, DENSO); if math.abs(x) > 17 and math.abs(x) < 306 then tufo(o, x, r(688, 744), 0) end end
	for _, l in { -1, 1 } do for k = 0, 7 do local x = l * (530 + k * 60); arvore(o, x, r(592, 606), 1 + k % 4, r(0.9, 1.2)) end end -- longe, só para não acabar de repente
	sofa(I, onde(92, 0, 722, 200), VERDE); do local _, P = pincel(I, onde(92, 0, 728, 20)); P(0, 1, 0, 3, 2.2, 2, hex("#3a3028"), M.Wood); P(0, 1.1, -1.02, 2.4, 1.6, 0.1, hex("#4a5a54"), M.Glass) end -- alguém ainda assiste TV no nada
	for k = 0, 6 do lixo(I, onde(86 + r(-6, 14), 0, 724 + r(-4, 8), r(0, 360)), k, r) end
	for _, x in { 60, 150 } do for _, z in { 740, 746.6 } do S(x + (z - 740) * 0, 0, z, 0.4, 7, 0.4, BRANCO, M.Metal) end; S(x, 7, 740, 0.4, 0.4, 7, BRANCO, M.Metal) end; V(60, 0, 726, 90, 0.04, 36, hex("#75654e"), M.Ground); for _, z in { 726, 761.6 } do V(60, 0.04, z, 90, 0.03, 0.4, BRANCO) end; V(105, 0.04, 726, 0.4, 0.03, 36, BRANCO) -- campinho de várzea
	do -- outdoor desbotado para quem vem pela ponte
		for _, x in { 32, 44 } do S(x, 0, 706, 0.8, 11, 0.8, FERRO, M.Metal) end; V(28, 10, 705.7, 22, 9, 0.5, hex("#b8ac94"), M.Metal); V(28.6, 10.6, 705.62, 20.8, 7.8, 0.1, AZUL, M.Metal); Letras.escrever(mod.visual, "RIO LIMPO", 39, 16.2, 705.55, 0.34, 0.08, -1, BRANCO); Letras.escrever(mod.visual, "EM BREVE", 39, 12.8, 705.55, 0.28, 0.08, -1, AMARELO)
	end
	em(mod.suprimentos, -10.6, -2.5, 618.6); em(mod.suprimentos, 90, 0.1, 717); em(mod.suprimentos, PA, 0.6, 650); em(mod.suprimentos, -20, 0.1, 700)
	return mod
end

return RioModelo
