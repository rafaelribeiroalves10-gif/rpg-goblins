--!strict
-- Bomba de gasolina do posto (AvenidaModelo.BOMBAS). Origem no chão da ilha, no meio da bomba; as duas frentes olham para
-- ±Z e os bicos ficam em ±X. O sistema Combustivel monta uma por ponto, troca pela queimada quando explode e põe o visor.
--   corpo(k): a bomba inteira, menos o conjunto do bico que funciona (+X)
--   mangueira(): bico e mangueira no berço (+X), escondidos enquanto abastece; bico(): só o bico, ponta em -Z
--   queimada(k): o que sobra depois da explosão
local Moveis = require(script.Parent.MoveisModelo)

type Lista = Moveis.Lista

local BombaModelo = {}

BombaModelo.VISOR = Vector3.new(0, 5.3, 0.86) -- centro do visor em cada frente
BombaModelo.VISOR_TAM = Vector3.new(1.9, 1.05, 0.05)
BombaModelo.SAIDA = Vector3.new(1.78, 6.45, 0.5) -- de onde a mangueira sai

local hex, M = Color3.fromHex, Enum.Material
local BRANCO, PRETO, BORRACHA, CROMO, FERRO, AMARELO, CONCRETO = hex("#e2ddcf"), hex("#1c1d1f"), hex("#26272a"), hex("#b4babf"), hex("#3a3d41"), hex("#d8a62a"), hex("#8d877d")
local FERRUGEM, CINZA, QUEIMADO = hex("#7a4526"), hex("#8a8e93"), hex("#2a2624")
local CORES = { hex("#a83228"), hex("#3d6e8f"), hex("#4f7a5a"), hex("#a83228") }
local cilindro, pincel = Moveis.cilindro, Moveis.pincel

local function virado(g: number): CFrame return CFrame.Angles(0, math.rad(g), 0) end

-- mangueira num plano de x fixo, passando pelos pontos { y, z }
local function tubo(L: Lista, q: CFrame, x: number, pontos: { { number } }, esp: number)
	local _, P = pincel(L, q)
	for k = 1, #pontos - 1 do
		local a, b = pontos[k], pontos[k + 1]
		local dy, dz = b[1] - a[1], b[2] - a[2]
		P(x, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, esp, math.sqrt(dy * dy + dz * dz) + esp * 0.6, esp, BORRACHA, nil, math.deg(math.atan2(dz, dy)), 0, 0)
	end
end

-- bico: corpo, punho com gatilho e guarda, ponteira cromada para -Z
local function fazerBico(L: Lista, q: CFrame, cor: Color3)
	local _, P = pincel(L, q)
	P(0, 0, 0, 0.32, 0.42, 0.8, cor, M.Metal); P(0, 0.02, 0.5, 0.26, 0.3, 0.5, PRETO); cilindro(P, 0, 0.02, 0.8, 0.17, 0.2, "z", CROMO, M.Metal)
	cilindro(P, 0, 0.03, -0.75, 0.11, 0.8, "z", CROMO, M.Metal); P(0, -0.05, -1.2, 0.2, 0.2, 0.36, CROMO, M.Metal, -24, 0, 0)
	P(0, -0.42, 0.12, 0.1, 0.08, 0.8, PRETO); P(0, -0.3, -0.3, 0.1, 0.3, 0.08, PRETO); P(0, -0.26, 0.1, 0.12, 0.08, 0.5, CROMO, M.Metal, 14, 0, 0)
end

function BombaModelo.bico(): Lista
	local L: Lista = {}
	fazerBico(L, CFrame.identity, CORES[1])
	return L
end

local function noBerco(L: Lista, q: CFrame, cor: Color3)
	fazerBico(L, q * CFrame.new(1.78, 3.3, -0.3) * CFrame.Angles(math.rad(90), 0, 0), cor)
	tubo(L, q, 1.78, { { 6.45, 0.5 }, { 4.9, 0.95 }, { 3.1, 1.05 }, { 1.7, 0.8 }, { 1.1, 0.35 }, { 1.25, -0.1 }, { 1.8, -0.3 }, { 2.4, -0.3 } }, 0.17)
end

function BombaModelo.mangueira(): Lista
	local L: Lista = {}
	noBerco(L, CFrame.identity, CORES[1])
	return L
end

function BombaModelo.corpo(k: number): Lista
	local L: Lista = {}
	local cor = CORES[(k - 1) % #CORES + 1]
	local B, P = pincel(L, CFrame.identity)
	B(0, 0.2, 0, 3.4, 0.4, 2.3, CONCRETO, M.Concrete); B(0, 1.85, 0, 2.8, 2.9, 1.5, BRANCO, M.Metal); P(0, 0.55, 0, 2.86, 0.3, 1.56, PRETO, M.Metal)
	B(0, 3.8, 0, 2.1, 1.1, 0.9, FERRO, M.Metal); B(0, 5.2, 0, 2.9, 1.8, 1.5, BRANCO, M.Metal); B(0, 6.55, 0, 3.2, 0.95, 1.3, cor, M.Metal); P(0, 7.1, 0, 2.8, 0.18, 1, cor:Lerp(PRETO, 0.35), M.Metal)
	P(0, 3.32, 0, 2.9, 0.12, 1.6, CROMO, M.Metal); P(0, 4.3, 0, 3, 0.12, 1.6, CROMO, M.Metal); P(0, 6.08, 0, 3.26, 0.14, 1.36, AMARELO, M.Metal)
	for _, x in { -1.3, 1.3 } do for _, z in { -0.62, 0.62 } do cilindro(P, x, 3.8, z, 0.1, 1.1, "y", CROMO, M.Metal) end end
	for i, x in { -0.5, 0, 0.5 } do cilindro(P, x, 3.8, 0.46, 0.13, 1.1, "y", if i == 2 then hex("#8f5a30") else CINZA, M.Metal) end; cilindro(P, 0, 3.8, -0.5, 0.3, 0.16, "z", BRANCO, M.Metal); P(0.05, 3.86, -0.6, 0.05, 0.22, 0.04, CORES[1], nil, 0, 0, -30)
	for _, g in { 0, 180 } do
		local _, V = pincel(L, virado(g))
		-- tampa de baixo com o painel colorido, venezianas, fechadura e o losango de inflamável
		V(0, 1.95, 0.77, 2.4, 2.3, 0.06, cor, M.Metal); V(0, 2.98, 0.81, 2.4, 0.1, 0.05, BRANCO, M.Metal); for j = 0, 3 do V(0, 1 + j * 0.17, 0.81, 1.5, 0.08, 0.06, PRETO) end; cilindro(V, 1.02, 2, 0.82, 0.09, 0.08, "z", CROMO, M.Metal)
		V(0, 2.3, 0.81, 0.66, 0.66, 0.05, AMARELO, nil, 0, 0, 45); V(0, 2.38, 0.85, 0.11, 0.34, 0.04, PRETO); V(0, 2.08, 0.85, 0.11, 0.1, 0.04, PRETO); V(-0.85, 1.5, 0.81, 0.4, 0.5, 0.04, BRANCO, nil, 0, 0, 6)
		-- cabeça: moldura do visor, teclado, leitor de cartão
		V(0, 5.3, 0.78, 2.3, 1.35, 0.1, PRETO, M.Metal); for j = 0, 3 do V(-0.75 + j * 0.34, 4.48, 0.79, 0.24, 0.18, 0.08, if j == 3 then CORES[1] elseif j == 0 then CORES[3] else CINZA) end; V(0.85, 4.48, 0.79, 0.5, 0.26, 0.1, FERRO, M.Metal); V(0.85, 4.5, 0.85, 0.36, 0.04, 0.02, PRETO)
		Moveis.texto(L, virado(g), "GAS", 0, 6.6, 0.66, 0.12, BRANCO)
		-- berço do bico e braço da mangueira
		V(1.45, 3.7, -0.3, 0.14, 1.9, 0.8, FERRO, M.Metal); V(1.56, 4.35, -0.3, 0.3, 0.3, 0.7, PRETO, M.Metal); V(1.56, 2.75, -0.3, 0.3, 0.12, 0.7, CROMO, M.Metal); V(1.62, 6.5, 0.4, 0.5, 0.26, 0.4, PRETO, M.Metal)
	end
	noBerco(L, virado(180), AMARELO)
	-- sujeira e ferrugem, diferentes em cada uma
	local s = (k * 37) % 10 / 10; P(-1 + s, 0.95, 0.78, 0.7, 0.5, 0.05, FERRUGEM, M.CorrodedMetal); P(0.9 - s, 0.85, -0.78, 0.5, 0.35, 0.05, FERRUGEM, M.CorrodedMetal); P(1.42, 1.2 + s, 0.3, 0.03, 0.8, 0.5, FERRUGEM, M.CorrodedMetal); P(0.4 - s, 7.2, 0.2, 0.9, 0.05, 0.5, hex("#6e5a46"), M.Ground)
	return L
end

function BombaModelo.queimada(k: number): Lista
	local L: Lista = {}
	local q = virado((k * 53) % 40 - 20)
	local B, P = pincel(L, q)
	local cor = CORES[(k - 1) % #CORES + 1]:Lerp(QUEIMADO, 0.7)
	cilindro(P, 0, 0.03, 0, 1.9, 0.06, "y", PRETO); B(0, 0.2, 0, 3.4, 0.4, 2.3, CONCRETO:Lerp(PRETO, 0.6), M.Concrete)
	B(0, 1, 0, 2.7, 1.3, 1.4, QUEIMADO, M.CorrodedMetal, 0, 0, 5); P(-1.1, 2, 0.5, 0.7, 1.3, 0.1, QUEIMADO, M.CorrodedMetal, -14, 10, 12); P(0.9, 1.9, -0.6, 1, 1, 0.1, cor, M.CorrodedMetal, 24, 0, -16); P(1.3, 1.8, 0.3, 0.1, 0.9, 0.8, QUEIMADO, M.CorrodedMetal, 0, 0, -26)
	P(0.2, 1.75, 0.95, 2, 1.2, 0.08, cor, M.CorrodedMetal, -62, 8, 0) -- tampa pendurada
	for i, x in { -0.5, 0, 0.5 } do cilindro(P, x, 2, 0.1, 0.12, 1 + i * 0.3, "y", if i == 2 then hex("#8f5a30") else FERRO, M.CorrodedMetal) end; P(0.75, 2.8, 0.1, 0.22, 0.9, 0.22, FERRO, M.CorrodedMetal, 20, 0, -50)
	B(0.3, -0.1, 3.2, 3, 0.8, 1.2, cor, M.CorrodedMetal, 8, 24, 10); P(-0.6, 0.3, -2.4, 1.6, 0.1, 1.2, QUEIMADO, M.CorrodedMetal, 12, 40, 0) -- a testeira foi parar longe
	tubo(L, q, -1.5, { { 1.4, 0.2 }, { 0.5, 0.8 }, { 0.48, 1.8 }, { 0.5, 2.6 } }, 0.17)
	for i = 0, 5 do local a = i * 1.1 + k; P(math.sin(a) * 1.5, 0.48, math.cos(a) * 1, 0.5, 0.2, 0.35, if i % 2 == 0 then PRETO else QUEIMADO, M.CorrodedMetal, i * 20, i * 47, 0) end
	return L
end

return BombaModelo
