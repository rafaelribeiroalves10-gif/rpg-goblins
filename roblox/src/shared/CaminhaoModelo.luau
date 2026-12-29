--!strict
-- Caminhão de baú da metalúrgica, cara-chata, que anda (sistema Viaturas) e tem o baú de verdade (sistema Bau): duas
-- portas atrás, rampa que sai debaixo do piso, espaço para entrar a pé e a pilha de carga lá no fundo. O caminhão-tanque
-- do posto (TanqueModelo) usa a mesma cabine, chassi e rodas, em outra cor: base().
-- Mesma convenção da viatura: 1 unidade = 1 stud, origem no chão, frente = +Z, motorista do lado esquerdo (+X), e os
-- mesmos nomes (RODAS, bancos, PISO...). As peças são do pincel do MoveisModelo (podem ser cilindro e ficar inclinadas).
local Moveis = require(script.Parent.MoveisModelo)

type Lista = Moveis.Lista
export type Banco = { pos: Vector3, olha: Vector3, motorista: boolean }
-- folha que mexe: as peças vêm fechadas no quadro do `pivo`; `passos` = onde o pivô para, do fechado para o aberto
export type Folha = { pivo: CFrame, passos: { CFrame }, pecas: Lista }
export type Modelo = { corpo: Lista, rodas: { [string]: Lista }, volante: Lista, bancos: { Banco }, folhas: { Folha }, carga: { Lista } }

local CaminhaoModelo = {}

CaminhaoModelo.RAIO_RODA = 1.5
CaminhaoModelo.LARGURA = 7.2
CaminhaoModelo.COMPRIMENTO = 24
CaminhaoModelo.CENTRO_Z = -0.5 -- de -12.5 a +11.5
CaminhaoModelo.PISO = 3.4 -- piso do baú
-- meio do volante, com o Z no eixo da coluna (o topo deita para a frente); as mãos no aro e os pés no assoalho
CaminhaoModelo.VOLANTE = CFrame.new(1.7, 6.5, 8.75) * CFrame.Angles(math.rad(36), 0, 0)
CaminhaoModelo.MAO_D, CaminhaoModelo.MAO_E = Vector3.new(-0.7, 0.16, -0.06), Vector3.new(0.7, 0.16, -0.06)
CaminhaoModelo.PE_D, CaminhaoModelo.PE_E = Vector3.new(1.25, 3.42, 8.25), Vector3.new(2.15, 3.42, 8.25)
CaminhaoModelo.ESCAPAMENTO = Vector3.new(-3.3, 1.6, 2.6)
CaminhaoModelo.EM_PE = {} :: { Vector3 }
CaminhaoModelo.PORTAS = { Vector3.new(3.9, 4.4, 8), Vector3.new(-3.9, 4.4, 8) } -- aviso de dirigir e o do carona
CaminhaoModelo.FAROIS = { Vector3.new(2.6, 2.9, 11.5), Vector3.new(-2.6, 2.9, 11.5) }
CaminhaoModelo.TRASEIRA = Vector3.new(0, 4.6, -13) -- aviso de abrir o baú
CaminhaoModelo.PILHA = Vector3.new(0, 5.2, 1.4) -- aviso da carga, lá dentro
CaminhaoModelo.LUZ = Vector3.new(0, 9.6, -4)
CaminhaoModelo.RODAS = {
	FE = Vector3.new(2.85, 1.5, 7.6), FD = Vector3.new(-2.85, 1.5, 7.6),
	TE = Vector3.new(2.85, 1.5, -5.4), TD = Vector3.new(-2.85, 1.5, -5.4),
	T2E = Vector3.new(2.85, 1.5, -8.9), T2D = Vector3.new(-2.85, 1.5, -8.9),
} :: { [string]: Vector3 }

local hex, M = Color3.fromHex, Enum.Material
local AZUL, AZUL_ESC, BRANCO, SUJO, PRETO, BORRACHA = hex("#3d6e8f"), hex("#2c526c"), hex("#e2ddcf"), hex("#c4bda9"), hex("#1c1d1f"), hex("#26272a")
local FERRO, FERRO_CL, CROMO, VERMELHO, AMARELO = hex("#3a3d41"), hex("#7d838a"), hex("#b4babf"), hex("#a83228"), hex("#d8a62a")
local FERRUGEM, LAMA, MADEIRA, VIDRO, FAROL, PAPELAO = hex("#7a4526"), hex("#6e5a42"), hex("#8a7a5c"), hex("#8fb3bf"), hex("#fff2c8"), hex("#a88a5c")
local cilindro, pincel = Moveis.cilindro, Moveis.pincel
local C0 = CFrame.identity

local T0, T1, FUNDO = -12.4, 4.5, 3.6 -- baú: traseira, frente e metade da largura
local TETO = 10.2

local function roda(l: number, AZUL_ESC: Color3): Lista
	local L: Lista = {}
	local _, V = pincel(L, C0)
	cilindro(V, 0, 0, 0, 1.5, 1.2, "x", BORRACHA, M.Rubber); cilindro(V, l * 0.56, 0, 0, 0.92, 0.16, "x", FERRO_CL, M.Metal); cilindro(V, l * 0.68, 0, 0, 0.42, 0.24, "x", AZUL_ESC, M.Metal)
	for k = 0, 7 do V(0, math.cos(k * math.pi / 4) * 1.44, math.sin(k * math.pi / 4) * 1.44, 1.24, 0.2, 0.42, PRETO, M.Rubber, k * 45, 0, 0) end -- garras
	for k = 0, 5 do V(l * 0.66, math.cos(k * math.pi / 3) * 0.66, math.sin(k * math.pi / 3) * 0.66, 0.12, 0.16, 0.16, CROMO, M.Metal, k * 60, 0, 0) end
	return L
end

local function cabine(L: Lista, AZUL: Color3, AZUL_ESC: Color3, nome: string)
	local S, V = pincel(L, C0)
	S(0, 3.2, 8.3, 7, 0.4, 5.8, FERRO, M.DiamondPlate) -- assoalho
	-- frente: painel baixo, grade, letreiro, faróis, para-choque
	S(0, 4.7, 11.1, 6.9, 2.8, 0.3, AZUL, M.Metal); V(0, 4.1, 11.3, 4.4, 1.5, 0.1, PRETO, M.Metal); for k = 0, 4 do V(0, 3.55 + k * 0.28, 11.37, 4.2, 0.11, 0.08, CROMO, M.Metal) end; V(0, 5.35, 11.3, 5.6, 0.7, 0.08, BRANCO, M.Metal); Moveis.texto(L, C0, nome, 0, 5.36, 11.36, 0.11, AZUL_ESC)
	S(0, 2.3, 11.2, 7.1, 1.2, 0.6, FERRO, M.Metal); V(0, 1.72, 11.25, 6.4, 0.3, 0.4, PRETO); V(0, 2.3, 11.53, 1.8, 0.55, 0.05, SUJO)
	for _, l in { -1, 1 } do
		V(l * 2.6, 2.55, 11.53, 1.2, 0.72, 0.08, PRETO, M.Metal); V(l * 2.75, 2.55, 11.58, 0.62, 0.52, 0.08, FAROL, M.Neon); V(l * 2.18, 2.55, 11.58, 0.3, 0.52, 0.08, AMARELO, M.Glass); V(l * 1.25, 1.95, 11.54, 0.34, 0.3, 0.2, VERMELHO, M.Metal)
	end
	-- colunas, para-brisa, limpadores, quebra-sol, teto com lanternas e defletor de vento
	for _, l in { -1, 1 } do V(l * 3.32, 7.5, 11.05, 0.28, 2.9, 0.36, AZUL, M.Metal); V(l * 1.3, 6.24, 11.24, 2, 0.07, 0.07, PRETO, nil, 0, 0, l * 8) end
	S(0, 7.55, 11.05, 6.4, 2.7, 0.1, VIDRO, M.Glass); V(0, 9, 11.35, 6.8, 0.1, 0.9, PRETO, M.Metal, 16, 0, 0); S(0, 9.25, 8.3, 7, 0.4, 5.9, AZUL, M.Metal); for k = 0, 4 do V(-2.6 + k * 1.3, 9.56, 10.7, 0.5, 0.24, 0.3, AMARELO, M.Glass) end
	V(0, 9.95, 6.9, 5.8, 1.1, 0.18, BRANCO, M.Metal, -36, 0, 0); for _, x in { -2.6, 2.6 } do V(x, 9.75, 6.3, 0.16, 0.8, 1, FERRO, M.Metal) end
	S(0, 6.2, 5.5, 7, 5.8, 0.3, AZUL, M.Metal); V(0, 7.6, 5.32, 3, 1.4, 0.08, VIDRO, M.Glass) -- parede de trás
	for _, l in { -1, 1 } do
		-- porta: lata, vidro, maçaneta, faixa, estribo, retrovisor
		S(l * 3.4, 4.75, 8.3, 0.24, 2.7, 5.6, AZUL, M.Metal); V(l * 3.42, 7.5, 5.9, 0.24, 3, 0.8, AZUL, M.Metal); S(l * 3.4, 7.5, 8.6, 0.1, 2.8, 4.6, VIDRO, M.Glass); V(l * 3.54, 4.2, 8.3, 0.06, 0.3, 5.6, BRANCO, M.Metal)
		for _, z in { 6.35, 10.45 } do V(l * 3.53, 5, z, 0.05, 2.3, 0.07, AZUL_ESC, M.Metal) end; V(l * 3.58, 5.5, 6.9, 0.12, 0.16, 0.6, CROMO, M.Metal)
		V(l * 3.3, 2.55, 5.65, 0.7, 0.16, 1.1, FERRO, M.DiamondPlate); V(l * 3.45, 1.9, 9.95, 0.5, 0.16, 1.3, FERRO, M.DiamondPlate); V(l * 3.62, 6.8, 6.1, 0.14, 2, 0.14, CROMO, M.Metal)
		V(l * 3.75, 8.5, 10.9, 0.8, 0.12, 0.12, PRETO, M.Metal); V(l * 4.05, 7.6, 10.9, 0.28, 1.9, 0.8, PRETO, M.Metal); V(l * 4.05, 7.6, 10.48, 0.2, 1.7, 0.05, hex("#a9c4c8"), M.Glass)
		-- para-lama em arco
		V(l * 3.3, 3.26, 7.6, 0.72, 0.16, 2.2, PRETO, M.Metal); for _, s in { -1, 1 } do V(l * 3.3, 2.75, 7.6 + s * 1.48, 0.72, 0.16, 1.2, PRETO, M.Metal, s * 48, 0, 0) end
	end
	-- por dentro: painel com relógios, volante, câmbio, bancos
	V(0, 5.5, 10.6, 6.5, 1, 0.7, FERRO, M.Metal); V(1.7, 6.05, 10.4, 1.7, 0.5, 0.4, PRETO); for _, x in { 1.35, 2.05 } do cilindro(V, x, 6.08, 10.18, 0.2, 0.06, "z", hex("#c9a23a"), M.Neon) end; V(-1.6, 5.55, 10.22, 1.3, 0.5, 0.06, PRETO)
	V(1.7, 5.92, 9.55, 0.16, 0.16, 1.4, PRETO, M.Metal, 34, 0, 0) -- coluna do volante
	V(0.1, 4.3, 8.6, 0.12, 1.9, 0.12, PRETO, M.Metal, -10, 0, 0); V(0.1, 5.3, 8.44, 0.3, 0.3, 0.3, VERMELHO)
	for _, x in { -1.7, 1.7 } do V(x, 4.05, 7.1, 1.7, 1.3, 1.8, PRETO); V(x, 4.75, 7.1, 1.9, 0.3, 2, hex("#5a4a3c"), M.Fabric); V(x, 6, 6.1, 1.9, 2.3, 0.4, hex("#5a4a3c"), M.Fabric, -6, 0, 0); V(x, 6, 6.34, 0.24, 2.2, 0.06, AMARELO, nil, -6, 0, 0) end
end

local function volante(): Lista
	local L: Lista = {}
	local _, V = pincel(L, C0)
	for k = 0, 7 do local a = k * math.pi / 4; V(math.sin(a) * 0.7, math.cos(a) * 0.7, 0, 0.62, 0.14, 0.14, if k == 0 then AMARELO else BORRACHA, nil, 0, 0, -k * 45) end -- lado amarelo no topo: dá para ver girar
	V(0, 0, 0, 1.3, 0.12, 0.08, FERRO, M.Metal); V(0, -0.35, 0, 0.12, 0.62, 0.08, FERRO, M.Metal); cilindro(V, 0, 0, -0.02, 0.2, 0.18, "z", PRETO)
	return L
end

local function chassi(L: Lista)
	local _, V = pincel(L, C0)
	for _, l in { -1, 1 } do
		V(l * 1.3, 2.3, -1, 0.4, 0.7, 23, PRETO, M.Metal)
		-- estribo de proteção, tanque de um lado e caixa de ferramentas do outro
		for _, y in { 1.5, 2.2 } do V(l * 3.35, y, -1.4, 0.14, 0.3, 4.6, BRANCO, M.Metal) end; for k = 0, 2 do V(l * 3.44, 1.85, -3 + k * 1.6, 0.06, 0.24, 0.8, VERMELHO) end
		V(l * 2.85, 3.08, -7.2, 1.4, 0.12, 6.6, PRETO, M.Metal); V(l * 2.85, 1.7, -10.9, 1.4, 1.7, 0.1, BORRACHA); V(l * 2.85, 1.4, -10.97, 0.9, 0.5, 0.04, BRANCO) -- para-barro
		V(l * 3.1, 2.55, -12.5, 0.8, 0.44, 0.14, VERMELHO, M.Neon); V(l * 2.95, 2.1, -12.5, 0.5, 0.3, 0.12, AMARELO, M.Glass)
	end
	for _, z in { 7.6, -5.4, -8.9 } do cilindro(V, 0, 1.5, z, 0.3, 4.8, "x", FERRO, M.Metal); if z < 0 then cilindro(V, 0, 1.5, z, 0.75, 1, "z", FERRO, M.Metal) end end; cilindro(V, 0, 1.75, -0.6, 0.2, 9.4, "z", FERRO_CL, M.Metal)
	cilindro(V, 2.4, 2, 2.6, 0.85, 3, "z", CROMO, M.Metal); for _, z in { 1.7, 3.5 } do cilindro(V, 2.4, 2, z, 0.9, 0.16, "z", FERRO, M.Metal) end; cilindro(V, 3.3, 2.2, 2.6, 0.24, 0.2, "x", PRETO)
	V(-2.5, 2, 0.3, 1.3, 1.3, 1.8, FERRO, M.Metal); V(-3.18, 2, 0.3, 0.08, 1, 1.5, FERRO_CL, M.Metal); cilindro(V, -2.6, 1.7, 2.6, 0.4, 1.4, "x", FERRUGEM, M.CorrodedMetal); V(0, 2.6, 5, 4, 0.8, 1, FERRO, M.Metal)
	V(0, 1.5, -12.35, 6.6, 0.5, 0.35, FERRO, M.Metal); for k = 0, 6 do V(-2.85 + k * 0.95, 1.5, -12.54, 0.5, 0.36, 0.04, if k % 2 == 0 then VERMELHO else BRANCO) end; V(0, 2.1, -12.4, 1.6, 0.5, 0.08, SUJO)
end

local function bau(L: Lista)
	local S, V = pincel(L, C0)
	local meio, comp, alto = (T0 + T1) / 2, T1 - T0, TETO - 3.4
	for k = 0, 6 do V(-3 + k, 3.31, meio, 0.96, 0.24, comp, if k % 2 == 0 then MADEIRA else MADEIRA:Lerp(PRETO, 0.12), M.WoodPlanks) end; V(0, 3.1, meio, 7.2, 0.18, comp, FERRO, M.Metal)
	S(0, TETO + 0.1, meio, 7.2, 0.2, comp, BRANCO, M.Metal); S(0, 3.4 + alto / 2, T1 - 0.1, 7.2, alto, 0.2, BRANCO, M.Metal)
	for _, l in { -1, 1 } do
		S(l * (FUNDO - 0.1), 3.4 + alto / 2, meio, 0.2, alto, comp, BRANCO, M.Metal)
		for k = 0, 8 do V(l * (FUNDO + 0.03), 3.4 + alto / 2, T0 + 0.5 + k * 1.98, 0.08, alto - 0.3, 0.14, SUJO, M.Metal) end
		V(l * (FUNDO + 0.03), 3.5, meio, 0.12, 0.34, comp, FERRO_CL, M.Metal); V(l * (FUNDO + 0.03), TETO, meio, 0.12, 0.34, comp, FERRO_CL, M.Metal); for k = 0, 5 do V(l * (FUNDO + 0.1), 3.5, T0 + 1.4 + k * 2.8, 0.05, 0.2, 1.2, if k % 2 == 0 then VERMELHO else AMARELO) end
		V(l * (FUNDO + 0.02), 6.7, -4, 0.1, 2.6, 11, AZUL, M.Metal); V(l * (FUNDO + 0.02), 5.2, -4, 0.1, 0.24, 11, AMARELO, M.Metal); Moveis.texto(L, CFrame.new(l * (FUNDO + 0.09), 0, -4) * CFrame.Angles(0, l * math.pi / 2, 0), "PEDRAVALE", 0, 6.75, 0, 0.22, BRANCO)
		V(l * (FUNDO + 0.05), 4.4, T0 + 3 + l, 0.06, 1, 1.6, FERRUGEM, M.CorrodedMetal); V(l * (FUNDO + 0.05), 3.9, T1 - 2, 0.07, 0.6, 2.4, LAMA, M.Ground)
		-- por dentro: ripas e trilho de amarrar
		for _, y in { 4.4, 6.2, 8 } do V(l * (FUNDO - 0.24), y, meio, 0.1, 0.4, comp - 0.8, MADEIRA, M.Wood) end
		V(l * 3.45, 3.4 + alto / 2, T0 + 0.02, 0.32, alto, 0.24, FERRO_CL, M.Metal)
	end
	V(0, TETO - 0.1, T0 + 0.02, 7.1, 0.3, 0.24, FERRO_CL, M.Metal); for _, x in { -3, 0, 3 } do V(x, TETO + 0.02, T0 - 0.12, 0.5, 0.2, 0.1, VERMELHO, M.Glass) end; V(0, TETO - 0.08, -4, 0.6, 0.12, 4, BRANCO, M.Glass)
	for _, x in { -2, 2 } do V(x, 5.4, 4.35, 0.2, 3.6, 0.06, AMARELO, M.Fabric) end -- cintas na parede da frente
	V(0, 8.7, 4.35, 2.4, 0.9, 0.06, AZUL, M.Metal); Moveis.texto(L, CFrame.new(0, 0, 4.3) * CFrame.Angles(0, math.pi, 0), "CARGA", 0, 8.7, 0, 0.1, BRANCO)
end

-- porta de trás: chapa com friso, duas varas de trava, manoplas, dobradiças e faixa refletiva. l = lado da dobradiça
local function porta(l: number): Folha
	local L: Lista = {}
	local S, V = pincel(L, C0)
	local w, h = 3.28, TETO - 3.72
	local x = -l * w / 2
	S(x, h / 2, 0, w - 0.04, h, 0.22, BRANCO, M.Metal); V(x, h / 2, 0.13, w - 0.3, h - 0.3, 0.06, MADEIRA, M.WoodPlanks); for k = 0, 2 do V(x, h * (0.25 + k * 0.25), -0.12, w - 0.3, 0.12, 0.06, SUJO, M.Metal) end
	for k = 1, 2 do local vx = -l * w * (0.36 * k + 0.12); cilindro(V, vx, h / 2, -0.24, 0.08, h - 0.1, "y", CROMO, M.Metal); for _, y in { 0.25, h - 0.25, h * 0.62 } do V(vx, y, -0.2, 0.34, 0.26, 0.2, FERRO, M.Metal) end; V(vx + l * 0.4, 1.7, -0.3, 0.9, 0.14, 0.12, CROMO, M.Metal) end
	for k = 0, 3 do V(-l * 0.1, h * (0.1 + k * 0.265), -0.14, 0.44, 0.34, 0.14, FERRO, M.Metal) end; for k = 0, 3 do V(-l * (0.5 + k * 0.76), 0.2, -0.13, 0.7, 0.2, 0.04, if k % 2 == 0 then VERMELHO else BRANCO) end
	if l > 0 then V(x - 0.3, h * 0.83, -0.13, 1.5, 0.7, 0.05, AMARELO); V(x - 0.3, h * 0.83, -0.16, 1.2, 0.12, 0.03, PRETO) else V(x + 0.2, 1, -0.13, 1.1, 0.8, 0.04, FERRUGEM, M.CorrodedMetal) end
	return { pivo = CFrame.new(l * 3.29, 3.44, T0 - 0.14), passos = { C0, CFrame.Angles(0, -l * math.rad(55), 0), CFrame.Angles(0, -l * math.rad(97), 0) }, pecas = L }
end

local function rampa(): Folha
	local L: Lista = {}
	local S, V = pincel(L, C0)
	local comp = 9
	S(0, -0.09, -comp / 2, 5, 0.18, comp, FERRO_CL, M.DiamondPlate)
	for _, x in { -2.42, 2.42 } do V(x, 0.02, -comp / 2, 0.16, 0.12, comp, AMARELO, M.Metal) end; for k = 0, 8 do V(0, 0.02, -0.7 - k * 0.95, 4.4, 0.05, 0.12, FERRO, M.Metal) end
	local guardada = CFrame.new(0, -0.48, comp - 0.15) -- embaixo do piso, entre ele e o chassi
	return { pivo = CFrame.new(0, 3.42, T0 - 0.02), passos = { guardada, CFrame.new(0, -0.48, 0), CFrame.Angles(math.rad(-21), 0, 0) }, pecas = L }
end

-- pilha de carga: 8 montes que aparecem conforme o baú enche (caixote, papelão, saco, tambor)
local function carga(): { Lista }
	local r: { Lista } = {}
	local function monte(x: number, y: number, z: number, tipo: number)
		local L: Lista = {}
		local S, V = pincel(L, CFrame.new(x, y, z) * CFrame.Angles(0, math.rad((x * 3 + z * 5) % 8 - 4), 0))
		if tipo == 1 then S(0, 0.95, 0, 2, 1.9, 1.9, MADEIRA, M.WoodPlanks); for _, a in { 0.14, 1.76 } do V(0, a, -0.98, 2.04, 0.26, 0.08, MADEIRA:Lerp(PRETO, 0.3), M.Wood) end; V(0, 0.95, -0.98, 0.24, 1.9, 0.07, MADEIRA:Lerp(PRETO, 0.3), M.Wood, 0, 0, 42)
		elseif tipo == 2 then S(0, 0.95, 0, 2, 1.9, 1.8, PAPELAO, M.Cardboard); V(0, 0.95, 0, 0.3, 1.94, 1.84, hex("#c9b07c")); V(0.55, 1.3, -0.93, 0.6, 0.5, 0.03, BRANCO)
		elseif tipo == 3 then for k = 0, 2 do S(0, 0.32 + k * 0.6, 0, 2.05 - k * 0.12, 0.6, 1.5, if k == 1 then hex("#a89a78") else hex("#94875f"), M.Fabric, 0, k * 5 - 5, 0) end
		else cilindro(S, 0, 1, 0, 0.92, 2, "y", AZUL, M.Metal); for _, a in { 0.5, 1, 1.5 } do cilindro(V, 0, a, 0, 0.97, 0.12, "y", AZUL_ESC, M.Metal) end; cilindro(V, 0.4, 2.02, 0, 0.14, 0.1, "y", PRETO) end
		table.insert(r, L)
	end
	monte(-2.2, 3.43, 3.2, 1); monte(0, 3.43, 3.2, 2); monte(2.2, 3.43, 3.2, 1); monte(-2.2, 3.43, 1, 4); monte(2.2, 3.43, 1, 3); monte(0, 5.33, 3.2, 3); monte(-2.2, 5.33, 3.2, 2); monte(2.2, 5.33, 3.2, 2)
	return r
end

-- cabine, chassi, rodas e bancos; `cor`, a mesma mais escura e o letreiro da frente
function CaminhaoModelo.base(cor: Color3, escura: Color3, nome: string): Modelo
	local L: Lista = {}
	chassi(L); cabine(L, cor, escura, nome)
	local rodas: { [string]: Lista } = {}
	for n, p in CaminhaoModelo.RODAS do rodas[n] = roda(math.sign(p.X), escura) end
	return {
		corpo = L, rodas = rodas, volante = volante(), folhas = {}, carga = {},
		bancos = {
			{ pos = Vector3.new(1.7, 5, 7.3), olha = Vector3.zAxis, motorista = true },
			{ pos = Vector3.new(-1.7, 5, 7.3), olha = Vector3.zAxis, motorista = false },
		},
	}
end

function CaminhaoModelo.montar(): Modelo
	local m = CaminhaoModelo.base(AZUL, AZUL_ESC, "PEDRAVALE")
	bau(m.corpo)
	m.folhas, m.carga = { porta(1), porta(-1), rampa() }, carga()
	return m
end

return CaminhaoModelo
