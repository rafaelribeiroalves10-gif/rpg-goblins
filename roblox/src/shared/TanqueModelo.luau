--!strict
-- Caminhão-tanque do posto: a cabine, o chassi e as rodas do CaminhaoModelo com o tanque de gasolina no lugar do baú.
-- Anda pelo sistema Viaturas; a carga, a mangueira e a explosão são do sistema Tanque. Mesma convenção: 1 unidade = 1
-- stud, origem no chão, frente = +Z, motorista do lado esquerdo (+X). queimado(): o que sobra quando explode.
local Moveis = require(script.Parent.MoveisModelo)
local CaminhaoModelo = require(script.Parent.CaminhaoModelo)

type Lista = Moveis.Lista

local TanqueModelo = {}

TanqueModelo.RAIO_RODA = CaminhaoModelo.RAIO_RODA
TanqueModelo.LARGURA = 7.4
TanqueModelo.COMPRIMENTO = CaminhaoModelo.COMPRIMENTO
TanqueModelo.CENTRO_Z = CaminhaoModelo.CENTRO_Z
TanqueModelo.PISO = CaminhaoModelo.PISO
TanqueModelo.ESCAPAMENTO = CaminhaoModelo.ESCAPAMENTO
TanqueModelo.EM_PE = {} :: { Vector3 }
TanqueModelo.RODAS = CaminhaoModelo.RODAS
TanqueModelo.VOLANTE, TanqueModelo.MAO_D, TanqueModelo.MAO_E = CaminhaoModelo.VOLANTE, CaminhaoModelo.MAO_D, CaminhaoModelo.MAO_E
TanqueModelo.PE_D, TanqueModelo.PE_E = CaminhaoModelo.PE_D, CaminhaoModelo.PE_E
TanqueModelo.MEIO = Vector3.new(0, 6.25, -3.85) -- centro do tanque (de onde sai o estouro)
-- a caixa de válvulas, uma de cada lado: aviso, visor e por onde a mangueira sai (x é multiplicado pelo lado)
TanqueModelo.VALVULA = Vector3.new(4, 3, -1.4)
TanqueModelo.VISOR = Vector3.new(3.76, 2.85, -0.62)
TanqueModelo.VISOR_TAM = Vector3.new(1.2, 0.75, 0.05)
TanqueModelo.SAIDA = Vector3.new(3.95, 2.3, -2.2)

local hex, M = Color3.fromHex, Enum.Material
local VERMELHO, VERM_ESC, BRANCO, PRETO, BORRACHA = hex("#a83228"), hex("#7c241d"), hex("#e2ddcf"), hex("#1c1d1f"), hex("#26272a")
local FERRO, FERRO_CL, CROMO, AMARELO, FERRUGEM, QUEIMADO = hex("#3a3d41"), hex("#7d838a"), hex("#b4babf"), hex("#d8a62a"), hex("#7a4526"), hex("#2a2624")
local cilindro, pincel = Moveis.cilindro, Moveis.pincel
local C0 = CFrame.identity
local CY, CZ, RAIO, COMP = 6.25, -3.85, 2.75, 16

local function lado(l: number): CFrame return CFrame.Angles(0, l * math.pi / 2, 0) end -- +Z do pincel = para fora do lado l

local function tanque(L: Lista)
	local S, V = pincel(L, C0)
	cilindro(S, 0, CY, CZ, RAIO, COMP, "z", CROMO, M.Metal)
	for _, s in { -1, 1 } do cilindro(V, 0, CY, CZ + s * (COMP / 2 + 0.12), 2.4, 0.3, "z", FERRO_CL, M.Metal); cilindro(V, 0, CY, CZ + s * (COMP / 2 + 0.3), 1.7, 0.2, "z", CROMO, M.Metal) end
	for k = 0, 5 do cilindro(V, 0, CY, CZ - 7.4 + k * 2.96, RAIO + 0.09, 0.26, "z", FERRO_CL, M.Metal) end
	for _, z in { -11, -7.2, -3, 1, 3.6 } do S(0, 3.35, z, 4.2, 0.9, 0.5, FERRO, M.Metal); for _, l in { -1, 1 } do V(l * 2.1, 3.9, z, 0.3, 1.3, 0.5, FERRO, M.Metal, 0, 0, -l * 34) end end
	-- em cima: passarela, corrimão, três bocas com trava, respiro
	for _, x in { -1, 1 } do S(x, CY + RAIO + 0.08, CZ, 0.75, 0.12, COMP - 1, FERRO, M.DiamondPlate) end
	for k = 0, 2 do local z = CZ - 5 + k * 5; cilindro(V, 0, CY + RAIO + 0.15, z, 0.78, 0.5, "y", FERRO, M.Metal); cilindro(V, 0, CY + RAIO + 0.46, z, 0.62, 0.18, "y", VERMELHO, M.Metal); V(0, CY + RAIO + 0.6, z, 1.5, 0.12, 0.2, CROMO, M.Metal); cilindro(V, 0, CY + RAIO + 0.3, z + 2.3, 0.2, 0.7, "y", CROMO, M.Metal) end
	for _, x in { -1.45, 1.45 } do V(x, CY + RAIO + 1, CZ, 0.1, 0.1, COMP - 1, AMARELO, M.Metal); for k = 0, 5 do V(x, CY + RAIO + 0.55, CZ - 7.4 + k * 2.96, 0.1, 0.9, 0.1, AMARELO, M.Metal) end end
	for _, l in { -1, 1 } do
		-- faixa com o aviso, filete, tubo guarda-mangueira
		local Q = CFrame.new(0, 0, CZ) * lado(l)
		local _, F = pincel(L, Q)
		F(0, CY, RAIO + 0.1, 14.4, 1.7, 0.12, VERMELHO, M.Metal); for _, y in { 0.98, -0.98 } do F(0, CY + y, RAIO - 0.02, 14.4, 0.16, 0.14, AMARELO, M.Metal) end; Moveis.texto(L, Q, "INFLAMAVEL", -l * 1.2, CY, RAIO + 0.18, 0.17, BRANCO)
		F(l * 5.7, CY, RAIO + 0.17, 0.95, 0.95, 0.06, AMARELO, nil, 0, 0, 45); F(l * 5.7, CY + 0.12, RAIO + 0.22, 0.14, 0.5, 0.05, PRETO); F(l * 5.7, CY - 0.3, RAIO + 0.22, 0.14, 0.13, 0.05, PRETO)
		cilindro(V, l * 2.9, 3.75, -6.8, 0.32, 8.4, "z", hex("#c9c4b0"), M.Plastic); for _, z in { -11, -2.6 } do cilindro(V, l * 2.9, 3.75, z, 0.38, 0.26, "z", PRETO) end
		V(l * 2.62, CY - 1.7, CZ + l * 3, 0.1, 0.9, 1.4, FERRUGEM, M.CorrodedMetal, 0, 0, l * 36)
		-- caixa de válvulas: moldura, visor, três registros, carretel com a mangueira
		local q = CFrame.new(0, 0, -1.4) * lado(l)
		local B, P = pincel(L, q)
		B(0, 2.45, 3.25, 3.7, 1.9, 0.8, FERRO, M.Metal); P(0, 3.46, 3.3, 3.9, 0.14, 1, VERMELHO, M.Metal); P(0, 1.46, 3.3, 3.9, 0.12, 1, AMARELO, M.Metal)
		P(-l * 0.78, 2.85, 3.68, 1.4, 0.95, 0.1, PRETO); for k = 0, 2 do local x = -l * (0.36 + k * 0.42); cilindro(P, x, 1.95, 3.72, 0.15, 0.24, "z", CROMO, M.Metal); P(x, 1.95, 3.88, 0.32, 0.07, 0.07, if k == 1 then AMARELO else VERMELHO, M.Metal, 0, 0, k * 35) end
		cilindro(P, l * 0.8, 2.45, 3.75, 0.82, 0.16, "z", FERRO_CL, M.Metal); for k = 0, 2 do cilindro(P, l * 0.8, 2.45, 3.84, 0.74 - k * 0.2, 0.2 + k * 0.05, "z", if k % 2 == 0 then BORRACHA else PRETO) end; cilindro(P, l * 0.8, 2.45, 4, 0.14, 0.1, "z", CROMO, M.Metal)
		-- extintor atrás da cabine
		cilindro(V, l * 3.1, 4.5, 4.85, 0.32, 1.5, "y", VERMELHO, M.Metal); cilindro(V, l * 3.1, 5.35, 4.85, 0.13, 0.26, "y", PRETO)
	end
	-- traseira: escada e losango grande
	for _, x in { 1.5, 2.3 } do V(x, 5.7, -12.62, 0.12, 7, 0.12, FERRO, M.Metal) end; for k = 0, 6 do V(1.9, 2.8 + k * 0.95, -12.62, 0.8, 0.1, 0.1, FERRO, M.Metal) end
	V(-0.4, CY, -12.3, 1.7, 1.7, 0.1, AMARELO, nil, 0, 0, 45); V(-0.4, CY + 0.2, -12.38, 0.26, 0.9, 0.06, PRETO); V(-0.4, CY - 0.6, -12.38, 0.26, 0.24, 0.06, PRETO)
end

function TanqueModelo.montar(): CaminhaoModelo.Modelo
	local m = CaminhaoModelo.base(VERMELHO, VERM_ESC, "POSTO")
	tanque(m.corpo)
	return m
end

function TanqueModelo.queimado(): Lista
	local L: Lista = {}
	local S, V = pincel(L, C0)
	local LATA = VERMELHO:Lerp(QUEIMADO, 0.75)
	cilindro(V, 0, 0.04, -2.5, 6.6, 0.06, "y", PRETO); cilindro(V, 1.6, 0.03, 5, 4.6, 0.05, "y", QUEIMADO)
	for _, l in { -1, 1 } do S(l * 1.3, 1.5, -1, 0.4, 0.7, 22, QUEIMADO, M.CorrodedMetal, l * 1.4, 0, 0) end
	-- tanque rasgado: o fundo ficou, os lados abriram para fora
	for k = -2, 2 do local a = math.rad(k * 30); S(math.sin(a) * 2.6, 4.6 - math.cos(a) * 2.6, CZ, 1.5, 0.16, COMP - math.abs(k) * 1.6, if k % 2 == 0 then QUEIMADO else FERRUGEM:Lerp(QUEIMADO, 0.5), M.CorrodedMetal, 0, 0, k * 30) end
	for _, l in { -1, 1 } do for k = 0, 3 do V(l * (2.9 + (k % 2) * 0.5), 4.9 + (k % 3) * 0.4, CZ - 5.6 + k * 3.8, 0.14, 2.6 + (k % 2) * 0.9, 3.4, if k == 1 then LATA else QUEIMADO, M.CorrodedMetal, k * 9 - 12, k * 6 - 8, -l * (24 + k * 11)) end end
	cilindro(S, 0.3, 3.9, 4, 2.3, 0.3, "z", QUEIMADO, M.CorrodedMetal); S(4.6, 0.5, -11.5, 4, 0.2, 3, LATA, M.CorrodedMetal, 10, 30, 6); V(-6, 0.4, -4, 3, 0.16, 2.2, QUEIMADO, M.CorrodedMetal, -8, 50, 4)
	-- cabine só na armação
	S(0, 2.6, 8.4, 6.8, 1.6, 5.8, LATA, M.CorrodedMetal, 0, 0, 3); for _, x in { -3.2, 3.2 } do for _, z in { 5.8, 11 } do V(x, 5.4, z, 0.3, 4.4, 0.3, QUEIMADO, M.CorrodedMetal, if z > 8 then -9 else 4, 0, 3) end end
	S(0.3, 7.5, 7.7, 6.8, 0.2, 5.4, QUEIMADO, M.CorrodedMetal, 7, 0, -4); S(0, 4.4, 5.5, 6.6, 2.4, 0.2, LATA, M.CorrodedMetal, 0, 0, 3); for _, x in { -1.7, 1.7 } do V(x, 4.3, 7, 1.6, 1.9, 0.2, FERRO, M.CorrodedMetal, -14, 0, 0) end; V(4.8, 0.9, 7.5, 0.2, 2.6, 4.4, LATA, M.CorrodedMetal, 0, 14, 68)
	for nome, p in CaminhaoModelo.RODAS do if nome ~= "FE" then cilindro(V, p.X, 1.1, p.Z, 1.05, 0.9, "x", PRETO, M.CorrodedMetal); cilindro(V, p.X, 1.1, p.Z, 0.6, 1, "x", FERRUGEM, M.CorrodedMetal) end end
	for k = 0, 9 do local a = k * 2.4; V(math.sin(a) * (4 + k % 4), 0.2, math.cos(a) * (5 + k % 5) - 2, 0.7, 0.24, 0.5, if k % 2 == 0 then QUEIMADO else FERRO, M.CorrodedMetal, k * 13, k * 40, 0) end
	return L
end

return TanqueModelo
