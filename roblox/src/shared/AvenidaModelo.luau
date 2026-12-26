--!strict
-- Os dois lugares da AV. DA ESCOLA (mapa da escola). 1 unidade = 1 stud; origem na beira da calçada, no meio do terreno;
-- x ao longo da rua, z cresce para dentro (a rua fica em -Z). Montados pelo sistema Avenida (peças do FabricaModelo.obra).
--   PRAÇA (84 x 68): coreto, canteiros, ipê amarelo, parquinho, banca de jornal, carrinho de pipoca e a igreja, com
--   bancos, altar, vitrais, sacristia e a torre do sino (escada de mão até em cima: dá para ver a avenida toda).
--   POSTO (100 x 76): cobertura com oito bombas que abastecem (sistema Combustivel), caminhão-tanque, conveniência,
--   escritório, banheiros, troca de óleo com dois boxes e lava-rápido (túnel: dá para atravessar com a viatura e sair pelos fundos).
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
	posto = { nome = "Posto", lado = 1, centro = 430, largura = 100, fundo = 76 },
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
-- as bombas (centro de cada uma, no chão da ilha): o sistema Combustivel põe nelas o modelo (BombaModelo), o visor, a mangueira e os avisos
AvenidaModelo.BOMBAS = {} :: { Vector3 }
local ILHAS = { -24, -8, 8, 24 }
for _, x in ILHAS do for _, z in { 17.5, 28.5 } do table.insert(AvenidaModelo.BOMBAS, Vector3.new(x, 0.6, z)) end end

-- escova do lava-rápido em pé: miolo cromado e pás de pano cruzadas, em três faixas de cor
local function escova(I: Moveis.Lista, q: CFrame, alt: number, raio: number, cor: Color3)
	local B, P = pincel(I, q)
	cilindro(B, 0, 0, 0, 0.35, alt + 0.6, "y", CROMO, M.Metal)
	for f = 0, 2 do for k = 0, 3 do P(0, -alt / 3 + f * alt / 3, 0, raio * 2 * (1 - (k % 2) * 0.12), alt / 3 - 0.05, 0.3, (if f == 1 then cor else AZUL):Lerp(PRETO, (k % 2) * 0.18), M.Fabric, 0, k * 45 + f * 14, 0) end end
end

-- caminhão-tanque que não chegou a descarregar (frente = -Z); 24 de comprimento
local function caminhaoTanque(I: Moveis.Lista, q: CFrame)
	local B, P = pincel(I, q)
	-- chassi, tanque com cintas, passarela e três bocas em cima
	for _, x in { -1, 1 } do B(x, 2.1, 0.8, 0.5, 0.8, 22, FERRO, M.Metal) end; cilindro(B, 0, 5.3, 3.4, 2.8, 15.4, "z", CROMO, M.Metal); for _, z in { -4.5, 11.3 } do cilindro(P, 0, 5.3, z, 2.45, 0.5, "z", FERRO_CL, M.Metal) end; for k = 0, 4 do cilindro(P, 0, 5.3, -3.6 + k * 3.5, 2.9, 0.26, "z", FERRO_CL, M.Metal) end
	for _, x in { -0.9, 0.9 } do P(x, 8.2, 3.4, 0.7, 0.1, 14.4, FERRO, M.DiamondPlate) end; for k = 0, 2 do cilindro(P, 0, 8.2, -1.2 + k * 4.6, 0.75, 0.5, "y", FERRO, M.Metal); cilindro(P, 0, 8.5, -1.2 + k * 4.6, 0.6, 0.2, "y", VERMELHO, M.Metal); P(0.7, 8.5, -1.2 + k * 4.6, 0.3, 0.3, 0.3, CROMO, M.Metal) end
	for _, x in { -1.4, 1.4 } do P(x, 8.9, 3.4, 0.1, 0.1, 14, AMARELO, M.Metal); for k = 0, 4 do P(x, 8.6, -3.4 + k * 3.4, 0.1, 0.7, 0.1, AMARELO, M.Metal) end end
	for _, g in { 0, 180 } do
		local Q = q * CFrame.new(0, 0, 3.4) * CFrame.Angles(0, math.rad(g + 90), 0); local _, V = pincel(I, Q) -- lado: +Z do pincel = para fora
		V(0, 5.3, 2.86, 14.6, 1.5, 0.12, VERMELHO, M.Metal); V(0, 4.4, 2.8, 14.6, 0.16, 0.12, AMARELO, M.Metal); Moveis.texto(I, Q, "PERIGO", 0, 5.3, 2.94, 0.2, BRANCO)
		for k = 0, 5 do V(-6.5 + k * 2.6, 2.1, 1.35, 0.5, 0.2, 0.08, if k % 2 == 0 then VERMELHO else BRANCO) end; V(-1.4, 1.5, 1.7, 5, 1.1, 0.9, FERRO_CL, M.Metal); for k = 0, 2 do cilindro(V, -2.8 + k * 1.4, 1.5, 2.2, 0.3, 0.3, "z", if k == 1 then AMARELO else CROMO, M.Metal) end
	end
	-- cabine: capô curto, para-brisa em dois vidros, grade, faróis, quebra-sol
	B(0, 2.7, -9, 5.9, 1.7, 5.2, VERMELHO, M.Metal); B(0, 5.5, -8.4, 5.6, 4, 4, VERMELHO, M.Metal); P(0, 7.65, -8.4, 5.2, 0.4, 3.6, VERMELHO:Lerp(PRETO, 0.15), M.Metal); P(0, 3.6, -9, 5.96, 0.2, 5.24, BRANCO, M.Metal)
	for _, x in { -1.28, 1.28 } do P(x, 6, -10.44, 2.3, 2, 0.12, VIDRO, M.Glass); P(x * 0.9, 5.2, -10.54, 1.5, 0.08, 0.08, PRETO, nil, 0, 0, 16) end; P(0, 7.3, -10.8, 5.4, 0.12, 0.9, PRETO, M.Metal, 14, 0, 0); for k = 0, 4 do P(-2 + k, 7.95, -9.8, 0.4, 0.24, 0.3, AMARELO, M.Glass) end
	P(0, 2.8, -11.64, 3.2, 1.3, 0.1, PRETO, M.Metal); for k = 0, 3 do P(0, 2.35 + k * 0.3, -11.72, 3, 0.1, 0.08, CROMO, M.Metal) end; B(0, 1.5, -11.7, 6.1, 0.9, 0.6, CROMO, M.Metal); P(0, 1.5, -12.04, 1.6, 0.5, 0.06, BRANCO)
	for _, x in { -2.3, 2.3 } do cilindro(P, x, 2.8, -11.66, 0.42, 0.2, "z", CROMO, M.Metal); cilindro(P, x, 2.8, -11.74, 0.32, 0.16, "z", hex("#e8dfc0"), M.Glass); P(x * 1.18, 2.8, -11.6, 0.4, 0.5, 0.2, AMARELO, M.Glass) end
	for _, l in { -1, 1 } do
		P(l * 2.84, 6, -8.8, 0.08, 1.8, 2.4, VIDRO, M.Glass); P(l * 2.84, 4.4, -8.6, 0.08, 1.2, 3, VERMELHO:Lerp(PRETO, 0.12), M.Metal); P(l * 2.9, 4.6, -7.6, 0.1, 0.14, 0.5, CROMO, M.Metal); P(l * 3.2, 6.6, -10.3, 0.7, 0.1, 0.1, PRETO); P(l * 3.5, 6, -10.3, 0.2, 1.6, 0.7, PRETO, M.Metal)
		B(l * 2.9, 1.5, -6.6, 0.8, 0.3, 1.6, FERRO, M.DiamondPlate); cilindro(P, l * 2.4, 6.4, -5.9, 0.24, 5.4, "y", CROMO, M.Metal); P(l * 2.4, 9.2, -5.7, 0.4, 0.4, 0.6, CROMO, M.Metal, 30, 0, 0)
		for _, z in { -9, 6.2, 9.6 } do -- rodas: pneu, aro, cubo e para-lama
			cilindro(P, l * 2.35, 1.4, z, 1.4, 1.1, "x", hex("#26272a")); cilindro(P, l * 2.88, 1.4, z, 0.8, 0.1, "x", FERRO_CL, M.Metal); cilindro(P, l * 2.95, 1.4, z, 0.3, 0.2, "x", VERMELHO, M.Metal); P(l * 2.35, 2.95, z, 1.2, 0.14, 2.4, PRETO, M.Metal); for _, s in { -1, 1 } do P(l * 2.35, 2.6, z + s * 1.45, 1.2, 0.14, 0.9, PRETO, M.Metal, s * 45, 0, 0) end
		end
	end
	-- traseira: para-choque, lanternas, escada, losango e a mangueira de descarga caída no chão
	P(0, 1.7, 11.9, 5.8, 0.6, 0.3, AMARELO, M.Metal); for k = 0, 5 do P(-2.4 + k * 0.96, 1.7, 12.07, 0.4, 0.62, 0.04, PRETO, nil, 0, 0, 30) end; for _, x in { -2.5, 2.5 } do P(x, 2.4, 11.9, 0.7, 0.5, 0.2, VERMELHO, M.Glass) end
	P(0, 5.6, 11.62, 1.7, 1.7, 0.1, AMARELO, nil, 0, 0, 45); P(0, 5.8, 11.7, 0.26, 0.9, 0.06, PRETO); P(0, 5, 11.7, 0.26, 0.24, 0.06, PRETO); for _, x in { 1.7, 2.5 } do P(x, 5, 11.75, 0.12, 6.6, 0.12, FERRO, M.Metal) end; for k = 0, 6 do P(2.1, 2.2 + k * 0.95, 11.75, 0.8, 0.1, 0.1, FERRO, M.Metal) end
	for k = 0, 7 do P(3.4 + k * 0.75, 0.2, 4.6 + math.sin(k * 0.8) * 0.9, 0.95, 0.34, 0.34, hex("#26272a"), nil, 0, -math.deg(math.atan(math.cos(k * 0.8) * 0.96)), 0) end; cilindro(P, 9.2, 0.22, 4.4, 0.3, 0.4, "x", CROMO, M.Metal)
end

local function patio(o: Obra)
	local S, V, r, onde, em, ninho, I, AB = o.S, o.V, o.r, o.onde, o.em, o.ninho, o.mod.inclinado, o.mod.abrir
	V(-50, 0, 0, 100, 0.12, 76, hex("#6a665e"), M.Concrete); for k = 0, 8 do V(-50 + k * 12.4, 0.12, 0, 0.14, 0.02, 76, CONC_ESC) end; for _ = 1, 20 do V(r(-34, 34), 0.12, r(2, 44), r(1.5, 5), 0.03, r(1.5, 4), hex("#3a3733")) end
	-- setas de entrada e saída pintadas no chão
	for _, x in { -16, 0, 16 } do V(x - 0.4, 0.13, 3, 0.8, 0.03, 5, BRANCO); local _, P = pincel(I, CFrame.new(x, 0.15, 8.2)); for _, l in { -1, 1 } do P(l * 0.8, 0, 0, 0.7, 0.03, 2.6, BRANCO, nil, 0, -l * 42, 0) end end
	-- cobertura: um pilar no meio de cada ilha
	S(-34, 13, 7, 68, 0.6, 32, BRANCO, M.Metal); for _, z in { 6.8, 38.8 } do V(-34.2, 13, z, 68.4, 2.8, 0.4, VERMELHO, M.Metal); V(-34.2, 13.05, z - 0.04, 68.4, 0.5, 0.48, AMARELO, M.Metal) end; for _, x in { -34.2, 33.8 } do V(x, 13, 7.2, 0.4, 2.8, 31.6, VERMELHO, M.Metal); V(x - 0.04, 13.05, 7.2, 0.48, 0.5, 31.6, AMARELO, M.Metal) end
	Letras.escrever(o.mod.visual, "POSTO PEDRAVALE", 0, 14.7, 6.7, 0.34, 0.08, -1, BRANCO)
	for k = 0, 9 do V(-33.6 + k * 6.7, 12.9, 7.4, 0.12, 0.1, 31.2, CONC_ESC, M.Metal) end; for k = 0, 3 do V(-33.6, 12.9, 11 + k * 7.8, 67.2, 0.1, 0.12, CONC_ESC, M.Metal) end
	for n, x in ILHAS do
		S(x - 1.5, 0, 13, 3, 0.6, 20, CONCRETO, M.Concrete); for _, z in { 12.95, 32.55 } do V(x - 1.55, 0.1, z, 3.1, 0.4, 0.5, AMARELO) end
		S(x - 0.6, 0.6, 22.4, 1.2, 12.4, 1.2, BRANCO, M.Metal); V(x - 0.7, 0.6, 22.3, 1.4, 2, 1.4, AMARELO, M.Metal); V(x - 0.75, 6, 22.2, 1.5, 1.6, 0.1, VERMELHO, M.Metal); Letras.escrever(o.mod.visual, tostring(n), x, 6.8, 22.16, 0.18, 0.04, -1, BRANCO)
		S(x - 0.5, 0.6, 24.6, 1, 2.2, 1, VERDE, M.Metal); V(x - 0.4, 0.6, 20.4, 0.8, 1.6, 0.8, AZUL, M.Metal) -- lixeira e balde do rodinho
		for _, z in { 13.6, 32.2 } do for _, l in { -1, 1 } do S(x + l * 1.1 - 0.16, 0.6, z - 0.16, 0.32, 2.6, 0.32, AMARELO, M.Metal) end; V(x - 1.26, 3.1, z - 0.16, 2.52, 0.32, 0.32, AMARELO, M.Metal); V(x - 1.28, 1.9, z - 0.18, 0.36, 0.4, 0.36, PRETO); V(x + 0.92, 1.9, z - 0.18, 0.36, 0.4, 0.36, PRETO) end
		V(x - 0.5, 2.8, 24.6, 1, 0.16, 1, PRETO); V(x - 0.1, 0.8, 20.7, 0.12, 3, 0.12, MADEIRA, M.Wood); V(x - 0.5, 3.7, 20.7, 0.9, 0.2, 0.2, PRETO); V(x + 0.62, 3.4, 22.6, 0.4, 1.3, 0.5, VERMELHO, M.Metal); V(x + 0.66, 4.7, 22.7, 0.3, 0.3, 0.3, PRETO) -- rodinho e extintor
		for _, z in { 15, 30 } do V(x + 5.9, 12.75, z - 0.3, 4.2, 0.25, 2, FERRO_CL, M.Metal); V(x + 6.2, 12.65, z, 3.6, 0.2, 1.4, hex("#fff2cf"), if n % 2 == 1 then M.Neon else M.Glass) end
	end
	em(o.mod.luzes, -16, 11, 23); em(o.mod.luzes, 16, 11, 23)
	o.carro("hatch", "aberto", hex("#4f6a3a"), 16, 0.12, 27, false, 1, true); o.carro("taxi", "batido", BRANCO, 41, 0.12, 14, false, -1, true)
	caminhaoTanque(I, CFrame.new(-43, 0.12, 27) * CFrame.Angles(0, math.rad(4), 0))
	-- totem de preço
	for _, x in { -49, -45.8 } do S(x, 0, 3.1, 0.8, 20, 0.8, FERRO_CL, M.Metal) end; S(-49.8, 0, 2.2, 5.8, 1, 2.6, CONCRETO, M.Concrete); V(-49.6, 1, 2.4, 5.4, 0.3, 2.2, GRAMA, M.Grass); V(-50.1, 20, 2.6, 6.4, 0.5, 1.8, AMARELO, M.Metal); V(-50.1, 10.7, 2.6, 6.4, 0.3, 1.8, AMARELO, M.Metal); V(-49.9, 11, 2.8, 6, 9, 1.4, VERMELHO, M.Metal); for k, t in { "GASOL", "ALCOOL", "DIESEL" } do V(-49.4, 11.4 + (3 - k) * 2, 2.7, 5, 1.6, 0.12, PRETO, M.Metal); Letras.escrever(o.mod.visual, t, -46.9, 12.2 + (3 - k) * 2, 2.66, 0.16, 0.05, -1, AMARELO) end; Letras.escrever(o.mod.visual, "POSTO", -46.9, 18.6, 2.76, 0.2, 0.05, -1, BRANCO)
	-- calibrador, gelo, extintor, tampas dos tanques
	do -- calibrador de pneu com a mangueira enrolada; máquina de gelo de duas portas
		local B, P = pincel(I, onde(38.5, 0.12, 30.5, 200)); B(0, 0.2, 0, 1.8, 0.4, 1.8, CONCRETO, M.Concrete); B(0, 2.2, 0, 1.1, 3.6, 1, VERMELHO, M.Metal); P(0, 4.15, 0, 1.3, 0.3, 1.2, VERMELHO:Lerp(PRETO, 0.3), M.Metal); cilindro(P, 0, 3.2, 0.52, 0.42, 0.12, "z", CROMO, M.Metal); cilindro(P, 0, 3.2, 0.58, 0.34, 0.1, "z", BRANCO); P(0.06, 3.28, 0.65, 0.05, 0.3, 0.03, VERMELHO, nil, 0, 0, -35); Moveis.texto(I, onde(38.5, 0.12, 30.5, 200), "AR", 0, 2.3, 0.52, 0.12, BRANCO); for k = 0, 2 do cilindro(P, 0.62 + k * 0.14, 1.9, 0, 0.7 - k * 0.08, 0.13, "x", hex("#26272a")) end; cilindro(P, 1.04, 1.9, 0, 0.2, 0.1, "x", CROMO, M.Metal)
		local C, Q = pincel(I, onde(-17.1, 0.12, 50.8, 180)); C(0, 2.6, 0, 3.4, 5, 1.8, BRANCO, M.Metal); for _, x in { -0.82, 0.82 } do Q(x, 2.2, 0.93, 1.5, 3.2, 0.08, CROMO, M.Metal); Q(x * 0.35, 2.3, 1, 0.12, 1.1, 0.14, PRETO) end; Q(0, 4.5, 0.93, 3.2, 1, 0.08, AZUL, M.Metal); Moveis.texto(I, onde(-17.1, 0.12, 50.8, 180), "GELO", 0, 4.5, 1, 0.13, BRANCO); Q(0, 0.3, 0.92, 3.2, 0.3, 0.06, PRETO); Q(1.2, 1, 0.98, 0.7, 0.6, 0.03, hex("#7a4526"), M.CorrodedMetal)
	end
	for k = 0, 3 do local _, P = pincel(I, CFrame.new(-9 + k * 6, 0.13, 43)); cilindro(P, 0, 0.03, 0, 1.1, 0.06, "y", FERRO, M.Metal); cilindro(P, 0, 0.07, 0, 0.35, 0.06, "y", if k % 2 == 0 then AMARELO else VERMELHO, M.Metal) end
	Moveis.caixote(I, onde(44, 0.12, 32, -90), 3.4, 1.9, 2.4, false, AMARELO, AB, "pecas")
	em(o.mod.suprimentos, 40, 0.18, 24); em(o.mod.suprimentos, -36, 0.18, 44); em(o.mod.suprimentos, 0, 0.18, 36); ninho(-36, 0.18, 10, false); ninho(4, 0.18, 45, true); ninho(42, 0.18, 40, false)
end

local function predioDoPosto(o: Obra)
	local S, V, r, onde, em, ninho, I, AB = o.S, o.V, o.r, o.onde, o.em, o.ninho, o.mod.inclinado, o.mod.abrir
	local Z0, Z1, Y, H = 52, 70, 0.5, 10.5
	S(-46, 0, Z0, 74, Y, Z1 - Z0, hex("#b5ac98"), M.Concrete); S(-46.4, H, Z0 - 0.6, 74.8, 0.6, Z1 - Z0 + 1.2, CONC_ESC, M.Concrete); V(-46.4, 8.7, Z0 - 0.7, 74.8, 1.8, 0.3, VERMELHO, M.Metal); V(-46.4, 8.4, Z0 - 0.75, 74.8, 0.3, 0.3, AMARELO, M.Metal)
	o.parede(true, -46, 28, Z0, Y, H - Y, { { -44, -36, 2, 7.4 }, { -34, -26, 2, 7.4 }, { -24.5, -19.5, 0, 7.4 }, { -13, -9, 3, 6.4 }, { -4.6, -1.1, 0, 7 }, { 1.7, 5.2, 0, 7 }, { 7.4, 16.4, 0, 7.8 }, { 17.8, 26.8, 0, 7.8 } }, INTERNA, 0.6, M.Plaster)
	o.parede(true, -46, 28, Z1 - 0.6, Y, H - Y, { { -13, -9.2, 0, 7 }, { 12, 22, 5, 7.6 } }, INTERNA, 0.6, M.Plaster)
	for _, x in { -46, -6, 0, 6, 27.4 } do o.parede(false, Z0 + 0.6, Z1 - 0.6, x, Y, H - Y, {}, INTERNA, 0.6, M.Plaster) end; o.parede(false, Z0 + 0.6, Z1 - 0.6, -16, Y, H - Y, { { 61, 64.6, 0, 7 } }, INTERNA, 0.6, M.Plaster)
	o.janela(true, -44, -36, Z0, Y + 2, Y + 7.4, 0.6); o.janela(true, -34, -26, Z0, Y + 2, Y + 7.4, 0.6); o.janela(true, -13, -9, Z0, Y + 3, Y + 6.4, 0.6); o.janela(true, 12, 22, Z1 - 0.6, Y + 5, Y + 7.6, 0.6)
	Portas.porta(AB, onde(-24.45, Y, Z0 + 0.3, 0), 4.9, 7.35, "vidro", FERRO, { dupla = true }); Portas.porta(AB, onde(-15.7, Y, 64.55, 90), 3.5, 6.95, "madeira", MADEIRA, { nome = "Escritório do posto" }); Portas.porta(AB, onde(-12.95, Y, Z1 - 0.3, 0), 3.7, 6.95, "ferro", VERDE)
	Portas.porta(AB, onde(-4.55, Y, Z0 + 0.3, 0), 3.4, 6.95, "madeira", AZUL, { nome = "Banheiro" }); Portas.porta(AB, onde(1.75, Y, Z0 + 0.3, 0), 3.4, 6.95, "madeira", VERMELHO, { nome = "Banheiro" })
	for _, x in { 7.45, 17.85 } do Portas.enrolar(AB, onde(x, Y, Z0 + 0.3, 0), 8.9, 7.75, FERRO_CL, { nome = "Troca de óleo" }) end
	Letras.escrever(o.mod.visual, "CONVENIENCIA", -31, 9.6, Z0 - 0.74, 0.2, 0.05, -1, BRANCO); Letras.escrever(o.mod.visual, "BANHEIRO", 0, 9.6, Z0 - 0.74, 0.13, 0.05, -1, BRANCO); Letras.escrever(o.mod.visual, "TROCA DE OLEO", 17.2, 9.6, Z0 - 0.74, 0.18, 0.05, -1, BRANCO)
	for i = 0, 5 do for j = 0, 3 do if (i + j) % 2 == 0 then V(-45.4 + i * 4.9, Y, Z0 + 0.6 + j * 4.2, 4.9, 0.03, 4.2, hex("#8f887a")) end end end
	-- loja: balcão no fundo à esquerda, gôndolas no meio, geladeiras na parede
	S(-41.4, Y, 57, 1.8, 3.3, 8, MADEIRA, M.Wood); V(-41.6, Y + 3.3, 56.8, 2.2, 0.16, 8.4, MARMORE, M.Marble); Moveis.registradora(I, onde(-40.5, Y + 3.46, 59, 90), AB); V(-41.3, Y + 3.46, 62, 1.2, 1.1, 1.6, VIDRO, M.Glass); Moveis.cadeira(I, onde(-43.4, Y, 60, 90), PRETO, false); V(-45.4, Y + 4, 56, 0.3, 3.2, 10, FERRO, M.Metal); for k = 0, 11 do V(-45.1, Y + 4.2 + (k % 2) * 1.5, 56.3 + math.floor(k / 2) * 1.6, 0.3, 1, 1, ({ VERMELHO, AZUL, AMARELO, BRANCO })[k % 4 + 1]) end
	Moveis.estante(I, onde(-33.6, Y, 58.6, 180), "latas", r); Moveis.estante(I, onde(-33.6, Y, 60.8, 0), "agua", r); Moveis.estante(I, onde(-24.6, Y, 60.8, 0), "caixas", r)
	for k = 0, 2 do Moveis.geladeira(I, onde(-38 + k * 4.4, Y, Z1 - 1.9, 180), AB, "geladeira") end; Moveis.refrigerador(I, onde(-24, Y, Z1 - 1.8, 180), AB); Moveis.papelao(I, onde(-18, Y, 55, -90), AB, 2.4, 1.6, 1.9, "cozinha"); Moveis.papelao(I, onde(-18, Y, 58.4, -80), AB, 2.4, 1.6, 1.9, "papelao")
	for _, x in { -36, -22 } do Moveis.luminaria(I, onde(x, H, 57, 0), x < -30) end; em(o.mod.luzes, -32, 8.4, 58); em(o.mod.suprimentos, -37.6, Y + 0.05, 65); em(o.mod.suprimentos, -21, Y + 0.05, 65); em(o.mod.armas, -43.4, Y + 0.05, 63.4); ninho(-28, Y + 0.05, 64.6, false)
	-- escritório
	Moveis.mesa(I, onde(-8, Y, 57, 90), 4.6, 2.4, MADEIRA); Moveis.cadeira(I, onde(-10.6, Y, 57, 90), PRETO, false); Moveis.cofre(I, onde(-7.4, Y, 64, -90), AB); Moveis.gaveteiro(I, onde(-14.4, Y, 57, 90), AB, "Arquivo do posto", "arquivo", 2.6, 4.4, 1.8, 4, FERRO_CL, M.Metal); em(o.mod.curas, -11, Y + 0.05, 62); em(o.mod.luzes, -11, 8.4, 60)
	-- banheiros
	for k, x in { -3, 3 } do
		local B, P = pincel(I, onde(x + 1.4, Y, 67.8, 180)); B(0, 0.9, 0, 1.3, 1.6, 1.8, BRANCO, M.Marble); B(0, 2.2, -0.9, 1.6, 1.6, 0.6, BRANCO, M.Marble); P(0, 1.75, 0.1, 1.2, 0.1, 1.5, hex("#c9c4b4"))
		S(x - 0.1, Y, 65, 0.2, 6, 4.4, if k == 1 then AZUL else VERMELHO, M.Metal); S(x - 2.4, Y + 2.2, 59, 1.5, 0.5, 4, BRANCO, M.Marble); V(x - 2.38, Y + 4, 59, 0.1, 2.4, 4, VIDRO, M.Glass)
	end
	Moveis.caixaSocorros(I, onde(-0.1, Y, 60, -90), AB); em(o.mod.curas, -2.6, Y + 0.05, 62); em(o.mod.curas, 3.6, Y + 0.05, 63); em(o.mod.luzes, -3, 8.4, 59); ninho(3.4, Y + 0.05, 60, false)
	-- troca de óleo: dois boxes
	Moveis.bancadaOficina(I, onde(17, Y, Z1 - 2.2, 180)); Moveis.gaveteiro(I, onde(7.8, Y, 65, 90), AB, "Armário de ferramentas", "ferramentas", 2.8, 3.2, 1.8, 5, VERMELHO, M.Metal); Moveis.gaveteiro(I, onde(26.2, Y, 65, -90), AB, "Armário de ferramentas", "ferramentas", 2.8, 3.2, 1.8, 5, AZUL, M.Metal)
	for k = 0, 3 do S(9.6 + (k % 2) * 3.4 + math.floor(k / 2) * 10.4, Y, 55.6, 1.2, 0.8, 8, AMARELO, M.Metal) end; for k = 0, 1 do Moveis.tambor(I, onde(26, Y, 59 + k * 2.1, 0), if k == 0 then AZUL else FERRO) end; for k = 0, 2 do Moveis.pneu(I, onde(17.1, Y + k * 0.7, 58, k * 30), 1.1, 0.66, true) end
	em(o.mod.suprimentos, 22.6, Y + 0.05, 66); em(o.mod.suprimentos, 12, Y + 0.05, 65); em(o.mod.luzes, 17, 8.4, 60); for _, x in { 12, 22 } do Moveis.luminaria(I, onde(x, H, 59, 0), x < 15) end
	-- lava-rápido: túnel aberto nas duas pontas, dá para atravessar com a viatura
	do
		local X0, X1 = 33, 47.6
		V(X0, 0.12, 46, X1 - X0, 0.04, 24, hex("#4c5558"), M.DiamondPlate); for _, x in { X0, X1 - 0.8 } do o.parede(false, 46, 70, x, 0, 10, { { 50, 55, 4, 7.4 }, { 60, 65, 4, 7.4 } }, AZUL, 0.8, M.Metal) end; S(X0 - 0.4, 10, 45.6, X1 - X0 + 0.8, 0.6, 24.8, BRANCO, M.Metal); V(X0 - 0.4, 8.6, 45.3, X1 - X0 + 0.8, 2, 0.4, AZUL, M.Metal); Letras.escrever(o.mod.visual, "LAVA RAPIDO", 40.3, 9.6, 45.24, 0.19, 0.05, -1, BRANCO)
		for _, z in { 51, 62 } do for _, x in { 35, 45.6 } do escova(I, CFrame.new(x, 4.6, z), 7, 1.05, if z < 55 then VERMELHO else AMARELO); V(x - 0.5, 0.16, z - 0.5, 1, 0.5, 1, FERRO, M.Metal); V(x - 0.1, 8, z - 0.1, 0.2, 2, 0.2, CROMO, M.Metal) end end
		escova(I, CFrame.new(40.3, 8.6, 56.5) * CFrame.Angles(0, 0, math.pi / 2), 9, 0.95, AMARELO); for _, x in { 35.6, 44.8 } do V(x, 8.4, 56.3, 0.4, 1.6, 0.4, FERRO, M.Metal) end
		-- arcos de água, trilhos, ralo, semáforo e placa
		for _, z in { 47.6, 68 } do for _, x in { 34, 46.3 } do V(x, 0.12, z, 0.3, 9.2, 0.3, CROMO, M.Metal); for k = 0, 3 do V(if x < 40 then x + 0.3 else x - 0.3, 1.6 + k * 2, z, 0.3, 0.24, 0.24, PRETO) end end; V(34, 9.2, z, 12.6, 0.3, 0.3, CROMO, M.Metal); for k = 0, 3 do V(36.6 + k * 2.4, 8.9, z, 0.24, 0.3, 0.24, PRETO) end end
		for _, x in { 37, 43.2 } do V(x, 0.16, 46, 0.4, 0.4, 24, AMARELO, M.Metal) end; for k = 0, 7 do V(38.6, 0.16, 48 + k * 2.6, 3.4, 0.03, 0.4, PRETO, M.Metal) end
		V(32.4, 5, 45.2, 1.2, 2.8, 0.5, PRETO, M.Metal); for k, c in { VERMELHO, AMARELO, VERDE } do V(32.65, 7.05 - (k - 1) * 0.85, 45.1, 0.7, 0.6, 0.12, c, if k == 1 then M.Neon else M.Glass) end
		em(o.mod.suprimentos, 40, 0.18, 58); em(o.mod.luzes, 40, 7.4, 66)
	end
	-- fundos: muro, caçamba e tranqueira
	for _, x in { -50, 49.4 } do S(x, 0, 48, 0.6, 5, 28, hex("#b0a68e"), M.Concrete) end; S(-49.4, 0, 75.4, 81.4, 5, 0.6, hex("#b0a68e"), M.Concrete); V(-50.1, 5, 75.3, 82.2, 0.3, 0.8, CONC_ESC, M.Concrete)
	S(-34, 0.12, 72.3, 6, 2.8, 3, VERDE, M.Metal); V(-34.1, 2.9, 72.2, 6.2, 0.3, 3.2, VERDE:Lerp(PRETO, 0.3), M.Metal); Moveis.papelao(I, onde(-22, 0.12, 73.2, 180), AB, 2.4, 1.6, 1.9, "papelao"); Moveis.papelao(I, onde(20, 0.12, 73.2, 170), AB, 2.4, 1.6, 1.9, "pecas"); for k = 0, 3 do Moveis.pneu(I, onde(10, 0.12 + k * 0.7, 73, k * 30), 1.1, 0.66, true) end; em(o.mod.suprimentos, 0, 0.18, 72.6); ninho(-40, 0.18, 72.6, false)
end

function AvenidaModelo.montar(qual: string): FabricaModelo.Modelo
	local o = FabricaModelo.obra(if qual == "praca" then 2213 else 6151)
	if qual == "praca" then praca(o); igreja(o) else patio(o); predioDoPosto(o) end
	Portas.limparVaos(o.mod.visual, o.mod.abrir)
	return o.mod
end

return AvenidaModelo
