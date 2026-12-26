--!strict
-- Os dois lugares da AV. DA ESCOLA (mapa da escola). 1 unidade = 1 stud; origem na beira da calçada, no meio do terreno;
-- x ao longo da rua, z cresce para dentro (a rua fica em -Z). Montados pelo sistema Avenida (peças do FabricaModelo.obra).
--   PRAÇA (84 x 68): coreto, canteiros, ipê amarelo, parquinho, banca de jornal, carrinho de pipoca e a igreja, com
--   bancos, altar, vitrais, sacristia e a torre do sino (escada de mão até em cima: dá para ver a avenida toda).
--   POSTO (60 x 48): cobertura com quatro bombas, loja de conveniência, banheiro e troca de óleo.
local Types = require(script.Parent.Types)
local Letras = require(script.Parent.Letras)
local RuasModelo = require(script.Parent.RuasModelo)
local Moveis = require(script.Parent.MoveisModelo)
local Portas = require(script.Parent.PortasModelo)
local FabricaModelo = require(script.Parent.FabricaModelo)

type Caixa = Types.Caixa
type Obra = FabricaModelo.Obra

local AvenidaModelo = {}

AvenidaModelo.RUA = 1
AvenidaModelo.LUGARES = {
	praca = { nome = "Praca", lado = -1, centro = 300, largura = 84, fundo = 68 },
	posto = { nome = "Posto", lado = 1, centro = 430, largura = 60, fundo = 48 },
} :: { [string]: FabricaModelo.Lugar }

local hex = Color3.fromHex
local M = Enum.Material
local PEDRA, CONCRETO, CONC_ESC, REBOCO, INTERNA, MARMORE = hex("#a39a88"), hex("#8d877d"), hex("#635f58"), hex("#e4dcc6"), hex("#d6ccb2"), hex("#d8d4c8")
local FERRO, FERRO_CL, CROMO, PRETO, BRANCO, VERMELHO, AMARELO = hex("#3a3d41"), hex("#7d838a"), hex("#b4babf"), hex("#1c1d1f"), hex("#e2ddcf"), hex("#a83228"), hex("#d8a62a")
local MADEIRA, MAD_ESC, TELHA, AZUL, VERDE, GRAMA, VIDRO = hex("#8a6238"), hex("#5f4328"), hex("#8a4030"), hex("#3d6e8f"), hex("#4f7a5a"), hex("#6a7340"), hex("#7fa3b0")
local cilindro, pincel = Moveis.cilindro, Moveis.pincel

function AvenidaModelo.quadro(qual: string): (Vector3, number)
	local g = AvenidaModelo.LUGARES[qual]
	return RuasModelo.ponto(AvenidaModelo.RUA, g.lado * FabricaModelo.FRENTE, g.centro), RuasModelo.giro(AvenidaModelo.RUA) + g.lado * math.pi / 2
end

-- ===================== a praça =====================
local function praca(o: Obra)
	local S, V, r, onde, em, ninho, I, AB = o.S, o.V, o.r, o.onde, o.em, o.ninho, o.mod.inclinado, o.mod.abrir
	V(-42, 0, 0, 84, 0.12, 36, PEDRA, M.Cobblestone); V(-42, 0, 36, 84, 0.1, 32, hex("#8f8674"), M.Ground)
	for k = 0, 10 do V(-41 + k * 7.6, 0.12, 0, 0.3, 0.02, 35.6, CONC_ESC) end; V(-4, 0.12, 0, 8, 0.04, 35.6, MARMORE, M.Concrete)
	-- canteiros com mureta, mato e árvore
	local function canteiro(x: number, z: number, w: number, d: number)
		S(x, 0, z, w, 1.1, 0.6, CONCRETO, M.Concrete); S(x, 0, z + d - 0.6, w, 1.1, 0.6, CONCRETO, M.Concrete); S(x, 0, z + 0.6, 0.6, 1.1, d - 1.2, CONCRETO, M.Concrete); S(x + w - 0.6, 0, z + 0.6, 0.6, 1.1, d - 1.2, CONCRETO, M.Concrete)
		S(x + 0.6, 0, z + 0.6, w - 1.2, 0.8, d - 1.2, hex("#5e4e3a"), M.Ground); for _ = 1, 9 do V(r(x + 0.8, x + w - 2), 0.8, r(z + 0.8, z + d - 2), r(0.5, 1.2), r(0.4, 1.5), r(0.5, 1.2), if r(0, 1) < 0.7 then GRAMA else hex("#8a8448"), M.Grass) end
	end
	canteiro(-27, 3, 13, 9); canteiro(14, 3, 13, 9); canteiro(-27, 22, 13, 9)
	local function arvore(x: number, z: number, copa: Color3?)
		local _, T = pincel(I, onde(x, 0.8, z, r(0, 360))); S(x - 0.7, 0.8, z - 0.7, 1.4, 9, 1.4, hex("#4a3a2c"), M.Wood); T(1.6, 9.4, 0, 0.8, 5, 0.8, hex("#4a3a2c"), M.Wood, 0, 0, -38); T(-1.6, 9.8, 0.4, 0.8, 5.4, 0.8, hex("#4a3a2c"), M.Wood, 0, 0, 34); T(0, 10, -1.6, 0.7, 5, 0.7, hex("#4a3a2c"), M.Wood, -36, 0, 0)
		if copa then for k, p in { { 0, 14, 0, 6 }, { 3.4, 12.6, 0.6, 4.6 }, { -3.4, 13, -0.4, 4.8 }, { 0.4, 12.6, -3.2, 4.4 }, { -0.4, 12.4, 3.2, 4.2 } } do T(p[1], p[2], p[3], p[4], p[4] * 0.7, p[4], copa:Lerp(MAD_ESC, (k % 3) * 0.1), M.Grass, 0, k * 23, 0) end; for _ = 1, 10 do T(r(-6, 6), -0.66, r(-6, 6), 0.5, 0.05, 0.5, copa) end end
	end
	arvore(-20.5, 7.5, hex("#e0b42e")); arvore(20.5, 7.5); arvore(-20.5, 26.5)
	-- coreto
	do
		local B, P = pincel(I, CFrame.new(0, 0.12, 19))
		cilindro(B, 0, 0.9, 0, 7, 1.8, "y", MARMORE, M.Concrete); cilindro(P, 0, 1.75, 0, 7.3, 0.3, "y", CONCRETO, M.Concrete); cilindro(P, 0, 1.93, 0, 6.3, 0.06, "y", hex("#9a6a4a"), M.WoodPlanks)
		B(0, 0.45, -7.4, 5, 0.9, 1.8, MARMORE, M.Concrete)
		for k = 0, 7 do
			local a = math.rad(k * 45 + 22.5); local x, z = math.sin(a) * 6.2, math.cos(a) * 6.2
			B(x, 5.6, z, 0.4, 7.4, 0.4, VERDE, M.Metal); P(x, 2.2, z, 0.8, 0.5, 0.8, VERDE, M.Metal)
			if k ~= 3 then local b = math.rad(k * 45 + 45); local mx, mz = math.sin(b) * 5.75, math.cos(b) * 5.75; for _, y in { 2.6, 4.4 } do B(mx, y, mz, 4.6, 0.2, 0.2, VERDE, M.Metal, 0, k * 45 + 45, 0) end; for j = -1, 1 do P(mx + math.cos(b) * j * 1.2, 3.5, mz - math.sin(b) * j * 1.2, 0.14, 1.8, 0.14, VERDE, M.Metal) end end
		end
		for k = 0, 3 do cilindro(P, 0, 9.4 + k * 0.8, 0, 7.8 - k * 1.9, 0.8, "y", if k % 2 == 0 then TELHA else TELHA:Lerp(PRETO, 0.12), M.Slate) end; P(0, 13, 0, 0.3, 2.4, 0.3, FERRO, M.Metal); em(o.mod.luzes, 0, 8.6, 19); P(0, 8.8, 0, 1, 0.5, 1, hex("#ffe2a8"), M.Neon)
		Moveis.caixote(I, onde(2.4, 2.08, 20.6, 20), 3.2, 1.7, 2.2, false, VERMELHO, AB, "cozinha"); Moveis.cadeira(I, onde(-2.6, 2.08, 20.4, 30), nil, false); em(o.mod.suprimentos, -1, 2.14, 17.6)
	end
	-- bancos e lampiões
	local function banco(x: number, z: number, g: number) local B, P = pincel(I, onde(x, 0.12, z, g)); for k = 0, 2 do P(0, 1.55, -0.5 + k * 0.5, 5, 0.16, 0.4, MADEIRA, M.Wood) end; B(0, 0.8, 0, 4.4, 1.4, 1.4, FERRO, M.Metal); for k = 0, 1 do P(0, 2.3 + k * 0.6, -0.8, 5, 0.4, 0.14, MADEIRA, M.Wood, -10, 0, 0) end end
	banco(-10.6, 11, 90); banco(10.6, 11, -90); banco(-10.6, 27, 90); banco(10.6, 28, -90); banco(-36, 24, 90)
	for _, p in { { -12, 2 }, { 12, 2 }, { -12, 33 }, { 12, 33 } } do S(p[1] - 0.25, 0, p[2] - 0.25, 0.5, 9.4, 0.5, FERRO, M.Metal); V(p[1] - 0.6, 0, p[2] - 0.6, 1.2, 1, 1.2, FERRO, M.Metal); V(p[1] - 0.6, 9.4, p[2] - 0.6, 1.2, 1.5, 1.2, hex("#e8dfc0"), M.Glass); V(p[1] - 0.8, 10.9, p[2] - 0.8, 1.6, 0.3, 1.6, FERRO, M.Metal) end
	-- parquinho: escorregador, balanço, gangorra e gira-gira, no chão de areia
	do
		V(15, 0.12, 14.4, 25.4, 0.06, 20.6, hex("#c9b07a"), M.Sand)
		local B, P = pincel(I, onde(36, 0.18, 26, 0))
		B(0, 5, 3.6, 3, 0.3, 3, VERMELHO, M.Metal); for _, x in { -1.4, 1.4 } do for _, z in { 2.2, 5 } do B(x, 4, z, 0.3, 8, 0.3, AMARELO, M.Metal) end end; B(0, 2.6, -1.6, 2.4, 0.2, 9.3, AZUL, M.Metal, -32, 0, 0); for _, x in { -1.3, 1.3 } do P(x, 3, -1.6, 0.16, 0.8, 9.3, AZUL, M.Metal, -32, 0, 0) end; for k = 0, 5 do P(0, 0.7 + k * 0.8, 5.4, 2.6, 0.14, 0.2, AMARELO, M.Metal) end
		local C, Q = pincel(I, onde(22, 0.18, 30, 0)); C(0, 7.6, 0, 11, 0.3, 0.3, VERMELHO, M.Metal); for _, x in { -5.4, 5.4 } do for _, l in { -1, 1 } do C(x, 3.8, l * 1.4, 0.3, 7.9, 0.3, VERMELHO, M.Metal, -l * 20, 0, 0) end end
		for k, x in { -3, 0, 3 } do local a = if k == 2 then 14 else 0; if k < 3 then for _, l in { -0.7, 0.7 } do Q(x + l, 4.8, if a > 0 then -0.7 else 0, 0.06, 5.6, 0.06, PRETO, nil, a, 0, 0) end; Q(x, 2, if a > 0 then -1.4 else 0, 1.7, 0.16, 0.8, MADEIRA, M.Wood, a, 0, 0) else Q(x - 0.7, 4.8, 0, 0.06, 5.6, 0.06, PRETO); Q(x - 0.5, 1.6, 0, 1.7, 0.16, 0.8, MADEIRA, M.Wood, 0, 0, -58) end end
		local _, G = pincel(I, onde(20.4, 0.18, 19, 20)); G(0, 1, 0, 0.6, 2, 0.8, FERRO, M.Metal); G(0, 2, 0, 9, 0.24, 1, AMARELO, M.Wood, 0, 0, 12); for _, l in { -1, 1 } do G(l * 3.6, 2.5 + l * 0.76, 0, 0.14, 1, 0.8, FERRO, M.Metal) end
		local D, E = pincel(I, onde(29, 0.18, 19, 0)); cilindro(D, 0, 0.6, 0, 2.6, 0.3, "y", VERDE, M.Metal); for k = 0, 3 do E(math.sin(k * math.pi / 2) * 2, 1.8, math.cos(k * math.pi / 2) * 2, 0.14, 2.2, 0.14, AMARELO, M.Metal) end; cilindro(E, 0, 2.9, 0, 0.6, 0.2, "y", AMARELO, M.Metal)
		em(o.mod.curas, 31.4, 0.24, 31.6); ninho(28, 0.24, 24, false)
	end
	-- banca de jornal: porta de aço na frente
	do
		S(-39.6, 0, 3, 9.6, 0.4, 7.4, CONC_ESC, M.Concrete); o.parede(true, -39.6, -30, 3, 0.4, 8, { { -37.8, -31.8, 0, 6.8 } }, VERDE, 0.3, M.Metal); o.parede(true, -39.6, -30, 10.1, 0.4, 8, {}, VERDE, 0.3, M.Metal); for _, x in { -39.6, -30.3 } do o.parede(false, 3.3, 10.1, x, 0.4, 8, {}, VERDE, 0.3, M.Metal) end; S(-40, 8.4, 2.2, 10.4, 0.4, 8.6, VERDE:Lerp(PRETO, 0.2), M.Metal)
		Portas.enrolar(AB, onde(-37.75, 0.4, 3.15, 0), 5.9, 6.75, FERRO_CL, { nome = "Banca de jornal" }); V(-39.4, 7.3, 2.86, 9.2, 1.1, 0.12, AMARELO, M.Metal); Letras.escrever(o.mod.visual, "REVISTAS", -34.8, 7.85, 2.82, 0.15, 0.05, -1, PRETO)
		for k = 0, 2 do V(-39.2, 2 + k * 1.7, 9.2, 8.8, 0.12, 0.8, MADEIRA, M.Wood); for j = 0, 6 do if r(0, 1) < 0.75 then V(-38.9 + j * 1.24, 2.12 + k * 1.7, 9.7, 0.9, 1.2, 0.08, ({ VERMELHO, AZUL, AMARELO, BRANCO, VERDE })[(j + k * 2) % 5 + 1]) end end end
		Moveis.gaveteiro(I, onde(-31.6, 0.4, 7, -90), AB, "Gaveta da banca", "mesa", 2.6, 3, 1.8, 3, MADEIRA, M.Wood); Moveis.papelao(I, onde(-38, 0.4, 6.6, 90), AB, 2.2, 1.5, 1.8, "papelao"); em(o.mod.suprimentos, -35, 0.45, 7)
	end
	do -- carrinho de pipoca
		local B, P = pincel(I, onde(8.4, 0.12, 4, 200)); B(0, 1.9, 0, 3.4, 1.8, 2, VERMELHO, M.Metal); P(0, 3.8, 0, 3, 2, 1.7, VIDRO, M.Glass); P(0, 3.2, 0, 2.7, 0.7, 1.5, hex("#efe2b4"), M.Sand); P(0, 5, 0, 3.6, 0.3, 2.2, AMARELO, M.Metal); for _, x in { -1.4, 1.4 } do P(x, 6, 0, 0.12, 2, 0.12, CROMO, M.Metal) end; for k = 0, 3 do P(-1.65 + k * 1.1, 7.1, 0, 1.1, 0.24, 3.2, if k % 2 == 0 then VERMELHO else BRANCO, M.Fabric) end; for _, l in { -1, 1 } do cilindro(P, l * 1.8, 0.95, 0, 0.95, 0.16, "x", PRETO) end
	end
	em(o.mod.suprimentos, -30, 0.18, 16); em(o.mod.suprimentos, 38, 0.24, 16); ninho(-32, 0.18, 30, true)
end

local function igreja(o: Obra)
	local S, V, r, onde, em, ninho, I, AB = o.S, o.V, o.r, o.onde, o.em, o.ninho, o.mod.inclinado, o.mod.abrir
	local Y, H = 1, 15 -- piso; topo da parede da nave
	S(-13, 0, 36, 26, Y, 31, MARMORE, M.Concrete); S(-22, 0, 36, 9, Y, 9.6, MARMORE, M.Concrete); S(13, 0, 50, 10, Y, 17, MARMORE, M.Concrete); S(-5, 0, 34.2, 10, 0.5, 1.8, MARMORE, M.Concrete)
	V(-12.4, Y, 36.8, 24.8, 0.03, 29.6, hex("#9a7a58"), M.WoodPlanks); V(-1.8, Y + 0.03, 36.8, 3.6, 0.03, 20, VERMELHO, M.Fabric)
	-- nave
	o.parede(true, -13, 13, 36, Y, H - Y, { { -2.8, 2.8, 0, 8.4 } }, REBOCO, 0.8, M.Plaster); o.parede(true, -13, 13, 66.2, Y, H - Y, {}, REBOCO, 0.8, M.Plaster)
	o.parede(false, 36.8, 66.2, -13, Y, H - Y, { { 38, 41.6, 0, 7 }, { 48, 50.4, 3.6, 10.6 }, { 53, 55.4, 3.6, 10.6 }, { 58, 60.4, 3.6, 10.6 } }, REBOCO, 0.8, M.Plaster); o.parede(false, 36.8, 66.2, 12.2, Y, H - Y, { { 40, 42.4, 3.6, 10.6 }, { 45, 47.4, 3.6, 10.6 }, { 56, 59.8, 0, 7 } }, REBOCO, 0.8, M.Plaster)
	local CORES = { hex("#3d6e8f"), hex("#d9a43a"), hex("#b3392c"), hex("#4f7a3a") }
	for k, p in { { -13, 48 }, { -13, 53 }, { -13, 58 }, { 12.2, 40 }, { 12.2, 45 } } do for j = 0, 6 do for l = 0, 1 do V(p[1] + 0.34, Y + 3.6 + j, p[2] + l * 1.2, 0.12, 1, 1.2, CORES[(j + l + k) % 4 + 1], M.Glass) end end; V(p[1] - 0.15, Y + 3.3, p[2] - 0.3, 1.1, 0.3, 3, MARMORE, M.Concrete) end
	for _, x in { -13.3, 11.9 } do for _, z in { 35.7, 66.1 } do V(x, 0, z, 1.4, H + 0.4, 1.2, MARMORE, M.Concrete) end end; V(-3.6, Y, 35.8, 0.8, 9.2, 0.3, MARMORE, M.Concrete); V(2.8, Y, 35.8, 0.8, 9.2, 0.3, MARMORE, M.Concrete); V(-3.6, Y + 8.4, 35.7, 7.2, 0.8, 0.4, MARMORE, M.Concrete)
	Portas.porta(AB, onde(-2.75, Y, 36.4, 0), 5.5, 8.35, "madeira", MAD_ESC, { dupla = true, nome = "Porta da igreja" })
	-- frontão em degraus, rosácea, telhado de duas águas com forro
	for k = 0, 8 do for _, z in { 36, 66.2 } do S(-13 + k * 1.44, H + k * 0.8, z, 26 - k * 2.88, 0.8, 0.8, REBOCO, M.Plaster) end end
	do local _, P = pincel(I, CFrame.new(0, H + 1.4, 35.92)); cilindro(P, 0, 0, 0, 2, 0.16, "z", MARMORE, M.Concrete); cilindro(P, 0, 0, -0.04, 1.6, 0.16, "z", CORES[1], M.Glass); for k = 0, 3 do P(0, 0, -0.14, 3.2, 0.14, 0.06, MARMORE, nil, 0, 0, k * 45) end; P(0, 8, 0.4, 0.4, 3.6, 0.4, FERRO, M.Metal); P(0, 8.6, 0.4, 2.2, 0.4, 0.4, FERRO, M.Metal) end
	do
		local T, P = pincel(I, CFrame.new(0, H + 3.9, 51.5)); for _, l in { -1, 1 } do for k = 0, 3 do if not (l == 1 and k == 2) then T(l * 7, 0, -12 + k * 8, 16.2, 0.4, 7.96, if (k + l) % 3 == 0 then TELHA:Lerp(PRETO, 0.12) else TELHA, M.Slate, 0, 0, -l * 29) end end end; P(0, 4.1, 0, 1, 0.5, 32, TELHA:Lerp(PRETO, 0.25), M.Slate)
		for _, z in { -8, 0, 8 } do P(0, -4.4, z, 24.6, 0.5, 0.5, MAD_ESC, M.Wood) end
	end
	-- bancos, uns empurrados; altar com velas; lustre
	local function bancoIgreja(x: number, z: number, g: number) local B, P = pincel(I, onde(x, Y, z, g)); B(0, 1.3, 0, 7.4, 0.24, 1.5, MADEIRA, M.Wood); B(0, 2.4, -0.8, 7.4, 2.4, 0.2, MADEIRA, M.Wood); for _, l in { -3.7, 3.7 } do P(l, 1.7, -0.1, 0.24, 3.4, 1.9, MAD_ESC, M.Wood) end end
	for k = 0, 3 do bancoIgreja(-6.4, 42.6 + k * 4, if k == 1 then 9 else 0); if k ~= 2 then bancoIgreja(6.4, 42.6 + k * 4, if k == 3 then -12 else 0) end end
	S(-9, Y, 59.6, 18, 0.7, 6.6, MARMORE, M.Marble); S(-3, Y + 0.7, 61.8, 6, 3.2, 2, BRANCO, M.Marble); V(-3.3, Y + 3.9, 61.6, 6.6, 0.2, 2.4, MARMORE, M.Marble); V(-1, Y + 4.1, 61.5, 2, 0.06, 2.5, VERMELHO, M.Fabric); for _, x in { -2.6, -2, 2, 2.6 } do V(x - 0.12, Y + 4.1, 62.6, 0.24, 0.9, 0.24, BRANCO); V(x - 0.07, Y + 5, 62.65, 0.14, 0.3, 0.14, hex("#ffc060"), M.Neon) end
	V(-0.3, Y + 6, 65.9, 0.6, 6.4, 0.3, MAD_ESC, M.Wood); V(-1.8, Y + 10, 65.9, 3.6, 0.6, 0.3, MAD_ESC, M.Wood); em(o.mod.luzes, 0, Y + 7, 61); em(o.mod.luzes, 0, Y + 10, 46)
	do local _, P = pincel(I, CFrame.new(0, 11, 48)); cilindro(P, 0, 0, 0, 2, 0.2, "y", FERRO, M.Metal); P(0, 2, 0, 0.1, 4, 0.1, PRETO); for k = 0, 5 do P(math.sin(k * math.pi / 3) * 1.9, 0.4, math.cos(k * math.pi / 3) * 1.9, 0.24, 0.6, 0.24, hex("#ffe2a8"), M.Neon) end end
	-- quem se abrigou aqui: colchões, macas e caixas de curativo
	for k = 0, 1 do local _, P = pincel(I, onde(9.6, Y, 48.4 + k * 3.4 - 1.4, 90)); P(0, 0.3, 0, 2.6, 0.5, 5, hex("#a9a288"), M.Fabric); P(0, 0.62, 0.8, 2.7, 0.14, 3, if k == 0 then AZUL else VERMELHO, M.Fabric, 0, 4, 0) end; Moveis.papelao(I, onde(-10.6, Y, 60.8, 90), AB, 2.4, 1.6, 1.9, "caixa_hosp", VERMELHO); Moveis.caixaSocorros(I, onde(-12.2, Y, 45.6, 90), AB)
	em(o.mod.curas, 6, Y + 0.05, 51); em(o.mod.curas, -11, Y + 0.05, 57); em(o.mod.suprimentos, 10.6, Y + 0.05, 38.6); ninho(0, Y + 0.05, 50, false)
	-- sacristia
	o.parede(true, 13, 23, 50, Y, 9, { { 16.4, 20, 3, 6 } }, REBOCO, 0.6, M.Plaster); o.parede(true, 13, 23, 66.4, Y, 9, {}, REBOCO, 0.6, M.Plaster); o.parede(false, 50.6, 66.4, 22.4, Y, 9, { { 53, 56.8, 0, 7 } }, REBOCO, 0.6, M.Plaster); o.janela(true, 16.4, 20, 50, Y + 3, Y + 6, 0.6); S(12.9, Y + 9, 49.6, 10.6, 0.6, 17.8, TELHA, M.Slate)
	Portas.porta(AB, onde(12.6, Y, 59.75, 90), 3.7, 6.95, "madeira", MADEIRA); Portas.porta(AB, onde(22.7, Y, 56.75, 90), 3.7, 6.95, "madeira", MAD_ESC); S(23, 0, 52.4, 1.6, 0.5, 5, MARMORE, M.Concrete)
	Moveis.armario(I, onde(20.6, Y, 64.8, 180), false, r, AB, MADEIRA, "roupa"); Moveis.gaveteiro(I, onde(16.4, Y, 65.2, 180), AB, "Cômoda da sacristia", "comoda", 3.6, 3.2, 1.8, 3, MAD_ESC, M.Wood); Moveis.cofre(I, onde(21, Y, 60, -90), AB); Moveis.mesa(I, onde(15.8, Y, 52.6, 0), 4.6, 2.4, MADEIRA); em(o.mod.curas, 17.4, Y + 0.05, 61); em(o.mod.luzes, 18, 8, 58)
	-- torre do sino: escada de mão por dentro
	local T0, T1, Z0, Z1, TOPO = -22, -13, 36, 45.6, 24
	o.parede(true, T0, T1, Z0, Y, TOPO - Y, { { -19, -16, 8, 13 } }, REBOCO, 0.8, M.Plaster); o.parede(true, T0, T1, Z1 - 0.8, Y, TOPO - Y, {}, REBOCO, 0.8, M.Plaster); o.parede(false, Z0 + 0.8, Z1 - 0.8, T0, Y, TOPO - Y, {}, REBOCO, 0.8, M.Plaster); S(T1, H, Z0 + 0.8, 0.8, TOPO - H, Z1 - Z0 - 1.6, REBOCO, M.Plaster)
	Portas.porta(AB, onde(-12.6, Y, 41.55, 90), 3.5, 6.95, "madeira", MAD_ESC, { nome = "Porta da torre" })
	S(T0 + 0.8, TOPO - 0.6, Z0 + 0.8, 4.2, 0.6, 8, MADEIRA, M.WoodPlanks); S(T0 + 5, TOPO - 0.6, Z0 + 0.8, 3.2, 0.6, 4.6, MADEIRA, M.WoodPlanks); table.insert(o.mod.escadas, { o = Vector3.new(-15.2, Y, 42.6), s = Vector3.new(2, TOPO - Y + 1, 2), c = FERRO, mat = M.Metal })
	for _, x in { T0, T1 - 1.6 } do for _, z in { Z0, Z1 - 1.6 } do S(x, TOPO, z, 1.6, 9, 1.6, REBOCO, M.Plaster) end end
	for _, z in { Z0, Z1 - 0.6 } do S(T0 + 1.6, TOPO, z, 5.8, 2.6, 0.6, REBOCO, M.Plaster) end; for _, x in { T0, T1 - 0.6 } do S(x, TOPO, Z0 + 1.6, 0.6, 2.6, 6.4, REBOCO, M.Plaster) end; V(T0 - 0.4, TOPO - 1, Z0 - 0.4, 9.8, 0.6, 10.4, MARMORE, M.Concrete)
	S(T0 - 0.4, TOPO + 9, Z0 - 0.4, 9.8, 0.8, 10.4, MARMORE, M.Concrete); for k = 0, 4 do S(T0 + k * 0.9, TOPO + 9.8 + k * 1.8, Z0 + k * 0.95, 9 - k * 1.8, 1.8, 9.6 - k * 1.9, if k % 2 == 0 then TELHA else TELHA:Lerp(PRETO, 0.12), M.Slate) end
	do local _, P = pincel(I, CFrame.new(-17.5, 0, 40.8)); P(0, TOPO + 21, 0, 0.4, 5, 0.4, FERRO, M.Metal); P(0, TOPO + 22, 0, 2.6, 0.4, 0.4, FERRO, M.Metal); P(0, TOPO + 8.4, 0, 6, 0.5, 0.5, MAD_ESC, M.Wood); cilindro(P, 0, TOPO + 7.4, 0, 0.7, 0.8, "y", AMARELO, M.Metal); cilindro(P, 0, TOPO + 6.5, 0, 1.1, 1.2, "y", AMARELO, M.Metal); cilindro(P, 0, TOPO + 5.7, 0, 1.5, 0.5, "y", AMARELO:Lerp(PRETO, 0.15), M.Metal) end
	em(o.mod.armas, -19.6, TOPO + 0.05, 39.4); em(o.mod.suprimentos, -20, TOPO + 0.05, 42.8)
	-- atrás e do lado: cruzeiro, lápides antigas
	for k = 0, 4 do S(-34 + (k % 3) * 4.4, 0, 48 + math.floor(k / 3) * 7, 2, 2.6, 0.5, CONCRETO:Lerp(CONC_ESC, (k % 2) * 0.4), M.Slate); V(-34 + (k % 3) * 4.4, 0.1, 48.6 + math.floor(k / 3) * 7, 2, 0.2, 4, hex("#6e5a46"), M.Ground); V(-33.2 + (k % 3) * 4.4, 1.3, 47.94 + math.floor(k / 3) * 7, 0.2, 1, 0.08, PRETO); V(-33.5 + (k % 3) * 4.4, 1.8, 47.94 + math.floor(k / 3) * 7, 0.8, 0.2, 0.08, PRETO) end
	for k = 0, 5 do S(-42, 0, 36.4 + k * 5.2, 0.4, 3, 0.4, FERRO, M.Metal) end; for _, y in { 1.2, 2.6 } do V(-41.9, y, 36.4, 0.2, 0.2, 26.4, FERRO, M.Metal) end; em(o.mod.suprimentos, -30, 0.15, 60); ninho(-28, 0.15, 52, false); ninho(32, 0.15, 54, false); Moveis.papelao(I, onde(27, 0.1, 62, 200), AB, 2.4, 1.6, 1.9, "papelao")
end

-- ===================== o posto de gasolina =====================
local function posto(o: Obra)
	local S, V, r, onde, em, ninho, I, AB = o.S, o.V, o.r, o.onde, o.em, o.ninho, o.mod.inclinado, o.mod.abrir
	V(-30, 0, 0, 60, 0.12, 48, hex("#6a665e"), M.Concrete); for k = 0, 4 do V(-30 + k * 12, 0.12, 0, 0.14, 0.02, 48, CONC_ESC) end; for _ = 1, 12 do V(r(-27, 22), 0.12, r(2, 26), r(1.5, 5), 0.03, r(1.5, 4), hex("#3a3733")) end
	-- cobertura
	for _, x in { -14, 13 } do for _, z in { 8, 23 } do S(x, 0, z, 1, 11, 1, BRANCO, M.Metal); V(x - 0.1, 0, z - 0.1, 1.2, 2, 1.2, AMARELO, M.Metal) end end
	S(-20, 11, 4, 40, 0.5, 24, BRANCO, M.Metal); for _, z in { 3.8, 27.8 } do V(-20.2, 11, z, 40.4, 2.2, 0.4, VERMELHO, M.Metal); V(-20.2, 11.05, z - 0.04, 40.4, 0.4, 0.48, AMARELO, M.Metal) end; for _, x in { -20.2, 19.8 } do V(x, 11, 4.2, 0.4, 2.2, 23.6, VERMELHO, M.Metal) end; Letras.escrever(o.mod.visual, "POSTO PEDRAVALE", 0, 12.35, 3.7, 0.26, 0.08, -1, BRANCO)
	for _, x in { -9, 8 } do for _, z in { 11, 20 } do V(x - 1.6, 10.8, z, 4, 0.2, 1.4, hex("#fff2cf"), if x < 0 then M.Neon else M.Glass) end end; em(o.mod.luzes, -8.4, 9.6, 15)
	-- ilhas com as bombas; uma mangueira largada no chão
	for n, x in { -10, 7 } do
		S(x, 0, 10, 3, 0.6, 12, CONCRETO, M.Concrete); V(x - 0.05, 0.1, 9.95, 3.1, 0.4, 0.5, AMARELO); V(x - 0.05, 0.1, 21.55, 3.1, 0.4, 0.5, AMARELO)
		for k, z in { 12, 18 } do
			local B, P = pincel(I, onde(x + 1.5, 0.6, z, 90)); local c = if (k + n) % 2 == 0 then VERMELHO else AZUL
			B(0, 2.6, 0, 2.2, 5.2, 1.5, BRANCO, M.Metal); P(0, 5.5, 0, 2.4, 0.7, 1.7, c, M.Metal); P(0, 0.4, 0, 2.3, 0.8, 1.6, c, M.Metal)
			for _, l in { -1, 1 } do P(0, 4.1, l * 0.78, 1.7, 1, 0.06, PRETO, M.Glass); for j = 0, 2 do P(-0.5 + j * 0.5, 4.2, l * 0.82, 0.3, 0.4, 0.04, hex("#8fae7a"), M.Neon) end; P(0.4, 2.3, l * 0.86, 0.4, 1, 0.3, PRETO); P(-0.5, 2, l * 0.8, 0.8, 0.8, 0.05, c); P(0.9, 1.8, l * 0.95, 0.14, 2.2, 0.14, PRETO, nil, 0, 0, 8) end
		end
	end
	do local _, P = pincel(I, onde(-6, 0.12, 14, 30)); for k = 0, 5 do P(k * 0.8, 0.12, math.sin(k) * 0.4, 1, 0.16, 0.16, PRETO, nil, 0, k * 26 - 50, 0) end; P(5, 0.2, 0, 0.9, 0.3, 0.3, VERMELHO, M.Metal, 0, 30, 0) end
	o.carro("hatch", "aberto", hex("#4f6a3a"), -1.6, 0.12, 16, false, 1, true); o.carro("taxi", "batido", BRANCO, 21, 0.12, 13, false, -1, true)
	-- totem de preço
	S(-27.4, 0, 3, 1, 17, 1, FERRO, M.Metal); V(-29.4, 9, 2.8, 5, 8, 1.4, VERMELHO, M.Metal); for k, t in { "GASOL", "ALCOOL", "DIESEL" } do V(-29, 9.5 + (3 - k) * 1.8, 2.7, 4.2, 1.4, 0.12, PRETO, M.Metal); Letras.escrever(o.mod.visual, t, -26.9, 10.2 + (3 - k) * 1.8, 2.66, 0.14, 0.05, -1, AMARELO) end; Letras.escrever(o.mod.visual, "ACABOU", -26.9, 16, 2.76, 0.15, 0.05, -1, BRANCO)
	-- prédio: conveniência, banheiro, troca de óleo
	local Z0, Z1, Y, H = 32, 47, 0.5, 10
	S(-24, 0, Z0, 50, Y, Z1 - Z0, hex("#b5ac98"), M.Concrete); S(-24.4, H, Z0 - 0.6, 50.8, 0.6, Z1 - Z0 + 1.2, CONC_ESC, M.Concrete); V(-24.4, 8.6, Z0 - 0.7, 50.8, 1.4, 0.3, VERMELHO, M.Metal); V(-24.4, 8.3, Z0 - 0.75, 50.8, 0.3, 0.3, AMARELO, M.Metal)
	o.parede(true, -24, 26, Z0, Y, H - Y, { { -22, -12, 2, 7.4 }, { -10, -5, 0, 7.4 }, { -3, 1.6, 2, 7.4 }, { 5, 8.6, 0, 7 }, { 13, 23, 0, 7.9 } }, INTERNA, 0.6, M.Plaster); o.parede(true, -24, 26, Z1 - 0.6, Y, H - Y, { { -22, -18.2, 0, 7 }, { 15, 21, 5, 7.6 } }, INTERNA, 0.6, M.Plaster)
	for _, x in { -24, 2.6, 10.4, 25.4 } do o.parede(false, Z0 + 0.6, Z1 - 0.6, x, Y, H - Y, {}, INTERNA, 0.6, M.Plaster) end
	o.janela(true, -22, -12, Z0, Y + 2, Y + 7.4, 0.6); o.janela(true, -3, 1.6, Z0, Y + 2, Y + 7.4, 0.6); o.janela(true, 15, 21, Z1 - 0.6, Y + 5, Y + 7.6, 0.6)
	Portas.porta(AB, onde(-9.95, Y, Z0 + 0.3, 0), 4.9, 7.35, "vidro", FERRO, { dupla = true }); Portas.porta(AB, onde(5.05, Y, Z0 + 0.3, 0), 3.5, 6.95, "madeira", AZUL, { nome = "Banheiro" }); Portas.enrolar(AB, onde(13.05, Y, Z0 + 0.3, 0), 9.9, 7.85, FERRO_CL, { nome = "Troca de óleo" }); Portas.porta(AB, onde(-21.95, Y, Z1 - 0.3, 0), 3.7, 6.95, "ferro", VERDE)
	Letras.escrever(o.mod.visual, "CONVENIENCIA", -11, 9.35, Z0 - 0.74, 0.16, 0.05, -1, BRANCO); Letras.escrever(o.mod.visual, "TROCA DE OLEO", 18, 9.35, Z0 - 0.74, 0.14, 0.05, -1, BRANCO)
	for i = 0, 6 do for j = 0, 3 do if (i + j) % 2 == 0 then V(-23.4 + i * 3.7, Y, Z0 + 0.6 + j * 3.45, 3.7, 0.03, 3.45, hex("#8f887a")) end end end
	-- loja: balcão, gôndolas, geladeiras de bebida
	S(-2.4, Y, 37, 1.8, 3.3, 7, MADEIRA, M.Wood); V(-2.6, Y + 3.3, 36.8, 2.2, 0.16, 7.4, MARMORE, M.Marble); Moveis.registradora(I, onde(-1.5, Y + 3.46, 39, 90), AB); V(-2.4, Y + 3.46, 41.6, 1.2, 1.1, 1.2, VIDRO, M.Glass); Moveis.cadeira(I, onde(0.9, Y, 40, -90), PRETO, false); V(2.3, Y + 4, 36, 0.3, 3, 8, FERRO, M.Metal); for k = 0, 9 do V(2, Y + 4.2 + (k % 2) * 1.4, 36.3 + math.floor(k / 2) * 1.5, 0.3, 1, 1, ({ VERMELHO, AZUL, AMARELO, BRANCO })[k % 4 + 1]) end
	Moveis.estante(I, onde(-14.2, Y, 38, 0), "latas", r); Moveis.estante(I, onde(-14.2, Y, 40.4, 180), "agua", r); Moveis.geladeira(I, onde(-11, Y, Z1 - 1.9, 180), AB, "geladeira"); Moveis.geladeira(I, onde(-6.6, Y, Z1 - 1.9, 180), AB, "geladeira"); Moveis.refrigerador(I, onde(-15.4, Y, Z1 - 1.8, 180), AB); Moveis.papelao(I, onde(-22, Y, 35.2, 90), AB, 2.4, 1.6, 1.9, "cozinha"); Moveis.papelao(I, onde(-22, Y, 40, 80), AB, 2.4, 1.6, 1.9, "papelao")
	for _, x in { -16, -6 } do Moveis.luminaria(I, onde(x, H, 39, 0), x < -10) end; em(o.mod.luzes, -12, 8, 39); em(o.mod.suprimentos, -18.6, Y + 0.05, 43); em(o.mod.suprimentos, -7, Y + 0.05, 37); em(o.mod.armas, 0.8, Y + 0.05, 43.4); ninho(-8, Y + 0.05, 41, false)
	-- banheiro
	do local B, P = pincel(I, onde(8.6, Y, 45.2, 180)); B(0, 0.9, 0, 1.3, 1.6, 1.8, BRANCO, M.Marble); B(0, 2.2, -0.9, 1.6, 1.6, 0.6, BRANCO, M.Marble); P(0, 1.75, 0.1, 1.2, 0.1, 1.5, hex("#c9c4b4")) end; S(3.2, Y + 2.2, 38, 1.6, 0.5, 2.4, BRANCO, M.Marble); V(3.24, Y + 4, 38, 0.1, 2.4, 2.4, VIDRO, M.Glass); Moveis.caixaSocorros(I, onde(10.4, Y, 40, -90), AB); em(o.mod.curas, 6, Y + 0.05, 43)
	-- troca de óleo
	Moveis.bancadaOficina(I, onde(18, Y, Z1 - 2.2, 180)); Moveis.gaveteiro(I, onde(12, Y, 41, 90), AB, "Armário de ferramentas", "ferramentas", 2.8, 3.2, 1.8, 5, VERMELHO, M.Metal); Moveis.gaveteiro(I, onde(24.4, Y, 41, -90), AB, "Armário de ferramentas", "ferramentas", 2.8, 3.2, 1.8, 5, AZUL, M.Metal); for k = 0, 1 do Moveis.tambor(I, onde(24.2, Y, 35 + k * 2.1, 0), if k == 0 then AZUL else FERRO); S(15.4 + k * 4, Y, 35.4, 1.2, 0.8, 7, AMARELO, M.Metal) end; for k = 0, 2 do Moveis.pneu(I, onde(12.6, Y + k * 0.7, 36, k * 30), 1.1, 0.66, true) end
	em(o.mod.suprimentos, 22, Y + 0.05, 43.4); em(o.mod.luzes, 18, 8, 39); Moveis.luminaria(I, onde(18, H, 39, 0), true)
	-- fora: calibrador, gelo, lixeira, saída dos tanques
	Moveis.caixote(I, onde(28, 0.12, 36, -90), 3.4, 1.9, 2.4, false, AMARELO, AB, "pecas"); S(-28, 0, 34, 2.6, 5, 3.4, BRANCO, M.Metal); V(-28.06, 2, 34.4, 0.1, 2, 2.6, AZUL, M.Metal); V(-27.6, 4, 33.94, 1.8, 0.7, 0.1, AZUL); S(-21.6, 0, 26, 1, 4, 1, VERMELHO, M.Metal); V(-21.5, 2.6, 25.9, 0.8, 0.8, 0.1, BRANCO)
	for k = 0, 2 do local _, P = pincel(I, CFrame.new(-6 + k * 5, 0.13, 26)); cilindro(P, 0, 0.03, 0, 1, 0.06, "y", FERRO, M.Metal); cilindro(P, 0, 0.07, 0, 0.3, 0.06, "y", AMARELO, M.Metal) end; em(o.mod.suprimentos, 25, 0.18, 24); ninho(-24, 0.18, 14, false); ninho(8, 0.18, 26, false)
end

function AvenidaModelo.montar(qual: string): FabricaModelo.Modelo
	local o = FabricaModelo.obra(if qual == "praca" then 2213 else 6151)
	if qual == "praca" then praca(o); igreja(o) else posto(o) end
	Portas.limparVaos(o.mod.visual, o.mod.abrir)
	return o.mod
end

return AvenidaModelo
