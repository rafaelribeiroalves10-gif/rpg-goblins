--!strict
-- Os dois lugares grandes da RUA DA FABRICA (mapa da escola). 1 unidade = 1 stud; origem na beira da calçada, no meio do
-- terreno; x ao longo da rua, z cresce para dentro (a rua fica em -Z). O sistema Fabrica gira e põe no lugar (`quadro`).
--   METALURGICA (150 x 112): muro com portão de caminhão e guarita, pátio de carga, galpão de 90 x 56 com telhado em
--   dentes de serra, ponte rolante, forno, prensa, esteira, tornos e solda; mezanino com a sala do encarregado e uma
--   passarela que sai no telhado da administração (escritório, vestiário, refeitório, almoxarifado); chaminé e tanques.
--   FERRO-VELHO (90 x 72, em frente): cerca de zinco, contêiner-escritório, oficina coberta, pilhas de carros,
--   guindaste com ímã e a prensa de amassar carro.
-- É onde mais tem sucata, peça e reparo. Tudo que tem porta, gaveta ou tampa abre (sistemas Portas e Vasculhar).
local Types = require(script.Parent.Types)
local Letras = require(script.Parent.Letras)
local RuasModelo = require(script.Parent.RuasModelo)
local Moveis = require(script.Parent.MoveisModelo)
local Portas = require(script.Parent.PortasModelo)
local CarroModelo = require(script.Parent.CarroModelo)
local HospitalModelo = require(script.Parent.HospitalModelo)

type Caixa = Types.Caixa
export type Modelo = HospitalModelo.Modelo
export type Lugar = { nome: string, lado: number, centro: number, largura: number, fundo: number }

local FabricaModelo = {}

FabricaModelo.RUA = 4
FabricaModelo.FRENTE = RuasModelo.MEIA + RuasModelo.CALCADA + 0.3
FabricaModelo.CAMINHAO = Vector3.new(24, 0.12, 14.6) -- o que anda (sistema Viaturas): bico no portão, traseira no galpão
FabricaModelo.LUGARES = {
	fabrica = { nome = "Metalurgica", lado = 1, centro = 400, largura = 150, fundo = 112 },
	ferrovelho = { nome = "FerroVelho", lado = -1, centro = 400, largura = 90, fundo = 72 },
} :: { [string]: Lugar }

local hex = Color3.fromHex
local M = Enum.Material
local rad = math.rad
local TIJOLO, TIJOLO_ESC, CONCRETO, CONC_ESC, PISO, INTERNA = hex("#9a5a44"), hex("#7a4434"), hex("#8d877d"), hex("#635f58"), hex("#77736a"), hex("#c9c4b0")
local FERRO, FERRO_CL, CROMO, PRETO, BRANCO, VERMELHO, AMARELO = hex("#3a3d41"), hex("#7d838a"), hex("#b4babf"), hex("#1c1d1f"), hex("#e2ddcf"), hex("#a83228"), hex("#d8a62a")
local FERRUGEM, ZINCO, VERDE, AZUL, MADEIRA, VIDRO, BRASA = hex("#6e4a32"), hex("#8a8f92"), hex("#4f7a68"), hex("#3d6e8f"), hex("#8a6238"), hex("#7fa3b0"), hex("#e0702a")

function FabricaModelo.quadro(qual: string): (Vector3, number)
	local g = FabricaModelo.LUGARES[qual]
	return RuasModelo.ponto(FabricaModelo.RUA, g.lado * FabricaModelo.FRENTE, g.centro), RuasModelo.giro(FabricaModelo.RUA) + g.lado * math.pi / 2
end

type Pino = (x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?) -> ()
export type Obra = {
	mod: Modelo, S: Pino, V: Pino, r: (number, number) -> number, onde: (number, number, number, number) -> CFrame,
	parede: (emX: boolean, a0: number, a1: number, fixo: number, y0: number, h: number, vaos: { { number } }, c: Color3, esp: number, mat: Enum.Material?) -> (),
	janela: (emX: boolean, a0: number, a1: number, fixo: number, y0: number, y1: number, esp: number) -> (),
	em: (lista: { Vector3 }, x: number, y: number, z: number) -> (), ninho: (x: number, y: number, z: number, grande: boolean) -> (),
	carro: (tipo: string, estado: string, cor: Color3, x: number, y: number, z: number, eixoX: boolean, sentido: number, vaga: boolean) -> (),
}

-- folha em branco com os pincéis (o AvenidaModelo também usa)
FabricaModelo.respirar = nil :: (() -> ())? -- o cliente espera um quadro aqui (BairrosModelo.preparar)
function FabricaModelo.obra(semente: number): Obra
	local mod: Modelo = { solido = {}, visual = {}, escadas = {}, inclinado = {}, abrir = {}, curas = {}, suprimentos = {}, armas = {}, luzes = {}, remedios = {}, vagas = {}, ninhos = {} }
	local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		if sx < 0.05 or sy < 0.05 or sz < 0.05 then return end
		table.insert(mod.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function V(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function r(a: number, b: number): number
		if FabricaModelo.respirar then FabricaModelo.respirar() end
		semente = (semente * 1103515245 + 12345) % 2147483648
		return a + (b - a) * semente / 2147483648
	end
	return {
		mod = mod, S = S, V = V, r = r,
		onde = function(x, y, z, graus) return CFrame.new(x, y, z) * CFrame.Angles(0, rad(graus), 0) end,
		em = function(lista, x, y, z) table.insert(lista, Vector3.new(x, y, z)) end,
		ninho = function(x, y, z, grande) table.insert(mod.ninhos, { pos = Vector3.new(x, y, z), grande = grande }) end,
		-- parede ao longo de X ou Z, com vãos { de, até, y0, y1 } em ordem
		parede = function(emX, a0, a1, fixo, y0, h, vaos, c, esp, mat)
			local function P(a: number, y: number, da: number, dy: number)
				if emX then S(a, y, fixo, da, dy, esp, c, mat or M.Brick) else S(fixo, y, a, esp, dy, da, c, mat or M.Brick) end
			end
			local a = a0
			for _, v in vaos do
				P(a, y0, v[1] - a, h); P(v[1], y0, v[2] - v[1], v[3]); P(v[1], y0 + v[4], v[2] - v[1], h - v[4])
				a = v[2]
			end
			P(a, y0, a1 - a, h)
		end,
		-- janelão de fábrica: caixilho de ferro em quadros, uns com vidro, uns sem
		janela = function(emX, a0, a1, fixo, y0, y1, esp)
			local function P(a: number, y: number, da: number, dy: number, e: number, c: Color3, mat: Enum.Material)
				if emX then V(a, y, fixo + esp / 2 - e / 2, da, dy, e, c, mat) else V(fixo + esp / 2 - e / 2, y, a, e, dy, da, c, mat) end
			end
			local n = math.max(2, math.floor((a1 - a0) / 2.6 + 0.5))
			local w, meio = (a1 - a0) / n, (y0 + y1) / 2
			P(a0 - 0.2, y0 - 0.3, a1 - a0 + 0.4, 0.3, esp + 0.5, CONC_ESC, M.Concrete); P(a0, y1 - 0.2, a1 - a0, 0.2, 0.3, FERRO, M.Metal); P(a0, meio - 0.1, a1 - a0, 0.2, 0.3, FERRO, M.Metal)
			for k = 0, n do P(math.clamp(a0 + k * w - 0.1, a0, a1 - 0.2), y0, 0.2, y1 - y0, 0.3, FERRO, M.Metal) end
			for k = 0, n - 1 do
				for l = 0, 1 do
					local q = r(0, 1)
					if q < 0.55 then P(a0 + k * w + 0.1, y0 + l * (meio - y0) + 0.1, w - 0.2, (y1 - y0) / 2 - 0.3, 0.1, if q < 0.12 then hex("#5b5346") else VIDRO, M.Glass) end
				end
			end
		end,
		carro = function(tipo, estado, cor, x, y, z, eixoX, sentido, vaga)
			local rc = function(a: number?, b: number?): number return r(a or 0, b or 1) end
			local m = CarroModelo.montar(tipo, cor, estado, rc)
			local v = CarroModelo.colocar(mod.solido, mod.visual, m, x, y, z, eixoX, sentido, tipo, estado, cor)
			if vaga then table.insert(mod.vagas, v) end
		end,
	}
end

-- ===================== máquinas =====================
local cilindro, pincel = Moveis.cilindro, Moveis.pincel
type L = Moveis.Lista

-- faixa zebrada de segurança, deitada no chão
local function zebra(I: L, q: CFrame, w: number)
	local _, V = pincel(I, q)
	V(0, 0.03, 0, w, 0.04, 0.6, AMARELO); for k = 0, math.floor(w / 1.5) - 1 do V(-w / 2 + 0.75 + k * 1.5, 0.05, 0, 0.6, 0.04, 0.58, PRETO, nil, 0, 0, 0) end
end
-- torno: 7 x 2.6
local function torno(I: L, q: CFrame, cor: Color3)
	local S, V = pincel(I, q)
	S(0, 1.1, 0, 7, 2.2, 2, cor, M.Metal); V(0, 0.15, 0, 7.4, 0.3, 2.6, FERRO, M.Metal); V(0.8, 2.35, 0, 5.2, 0.3, 1.4, CROMO, M.Metal); S(-2.5, 3, 0, 2, 1.8, 2, cor, M.Metal); cilindro(V, -1.3, 3.1, 0, 0.7, 0.5, "x", CROMO, M.Metal); for k = 0, 2 do V(-1, 3.1, 0, 0.3, 0.3, 1.2, FERRO, M.Metal, k * 60, 0, 0) end
	cilindro(V, 0.6, 3.1, 0, 0.2, 3.4, "x", FERRUGEM, M.Metal); S(2.8, 2.9, 0, 1.2, 1.2, 1.2, cor:Lerp(PRETO, 0.15), M.Metal); cilindro(V, 3.6, 3, 0, 0.6, 0.14, "x", CROMO, M.Metal); V(0.9, 2.7, 0.8, 1.2, 0.5, 0.9, FERRO, M.Metal); cilindro(V, 0.9, 2.7, 1.4, 0.4, 0.12, "z", CROMO, M.Metal)
	for k = 0, 2 do cilindro(V, -3 + k * 0.5, 3.4, 1.04, 0.13, 0.1, "z", if k == 0 then VERMELHO elseif k == 1 then hex("#4f7a3a") else AMARELO) end; V(-2.5, 4.6, -0.7, 0.14, 1.6, 0.14, FERRO, M.Metal); V(-2.1, 5.4, -0.3, 1, 0.3, 0.6, AMARELO, M.Metal, 20, 0, 0)
	for k = 0, 4 do V(-0.6 + k * 0.7, 0.33, 1.2, 0.5, 0.08, 0.14, CROMO, M.Metal, 0, k * 50, 0) end -- cavaco
end
-- prensa hidráulica: quatro colunas, martelo e chapa; 6 x 5 x 12
local function prensa(I: L, q: CFrame)
	local S, V = pincel(I, q)
	S(0, 0.9, 0, 6.4, 1.8, 5, VERDE, M.Metal); V(0, 1.95, 0, 5, 0.3, 4, CROMO, M.Metal); for _, x in { -2.7, 2.7 } do for _, z in { -2, 2 } do S(x, 6, z, 0.6, 8.6, 0.6, CROMO, M.Metal) end end
	S(0, 11, 0, 6.8, 2.2, 5.2, VERDE, M.Metal); cilindro(V, 0, 9, 0, 0.9, 2.2, "y", CROMO, M.Metal); V(0, 7.6, 0, 4.8, 0.9, 4, VERDE:Lerp(PRETO, 0.25), M.Metal); V(0, 6.95, 0, 3, 0.4, 2.6, FERRO, M.Metal); V(0.4, 2.2, 0, 3, 0.2, 2.2, FERRUGEM, M.CorrodedMetal, 0, 9, 0)
	for k = 0, 8 do V(-2.8 + k * 0.7, 11, 2.64, 0.36, 1, 0.05, if k % 2 == 0 then AMARELO else PRETO, nil, 0, 0, 24) end; S(4.4, 1.9, 1.6, 1.2, 3.8, 1, FERRO_CL, M.Metal); for k = 0, 2 do cilindro(V, 4.1 + k * 0.3, 3.2, 2.15, 0.11, 0.1, "z", if k == 0 then VERMELHO else AMARELO) end; V(4.2, 6, 1.6, 0.16, 7, 0.16, PRETO, nil, 0, 0, 4)
end
-- esteira de roletes no eixo X, com chapas e caixas em cima
local function esteira(I: L, q: CFrame, comp: number, r: (number, number) -> number)
	local S, V = pincel(I, q)
	S(0, 2.5, 0, comp, 0.5, 3, FERRO, M.Metal); V(0, 2.8, 0, comp - 0.4, 0.12, 2.3, PRETO); for _, z in { -1.4, 1.4 } do V(0, 2.95, z, comp, 0.3, 0.2, AMARELO, M.Metal) end
	for k = 0, math.floor(comp / 5) do for _, z in { -1.2, 1.2 } do S(math.min(-comp / 2 + 0.5 + k * 5, comp / 2 - 0.4), 1.15, z, 0.4, 2.3, 0.4, FERRO, M.Metal) end end
	for _, x in { -comp / 2, comp / 2 } do cilindro(V, x, 2.5, 0, 0.36, 2.5, "z", CROMO, M.Metal) end
	for k = 0, math.floor(comp / 4) - 1 do
		local x, g, t = -comp / 2 + 2 + k * 4 + r(-0.6, 0.6), r(-20, 20), r(0, 1)
		if t < 0.35 then V(x, 3.1, 0, 1.8, 0.45, 1.6, FERRO_CL, M.Metal, 0, g, 0); cilindro(V, x, 3.45, 0, 0.45, 0.4, "y", FERRUGEM, M.CorrodedMetal)
		elseif t < 0.6 then for j = 0, 2 do V(x, 2.92 + j * 0.16, 0, 2.2, 0.14, 1.7, if j == 1 then FERRUGEM else CROMO, M.Metal, 0, g + j * 7, 0) end
		elseif t < 0.8 then V(x, 3.4, 0, 1.5, 1.1, 1.4, hex("#a88a5c"), M.Cardboard, 0, g, 0) end
	end
end
-- forno de fundição, com a boca acesa e o duto que sobe até o telhado; 10 x 9 x 9, boca em +Z
local function forno(I: L, q: CFrame, teto: number)
	local S, V = pincel(I, q)
	S(0, 0.5, 0, 10.6, 1, 9, CONC_ESC, M.Concrete); S(-3.4, 4.6, 0, 3.2, 7.4, 8, TIJOLO, M.Brick); S(3.4, 4.6, 0, 3.2, 7.4, 8, TIJOLO, M.Brick); S(0, 4.6, -1.2, 3.8, 7.4, 5.6, hex("#2a1c16"), M.Brick); S(0, 7, 2.8, 3.8, 2.6, 2.4, TIJOLO, M.Brick); V(0, 2, 2.8, 3.6, 1.6, 2.2, BRASA, M.Neon); V(0, 3, 1.66, 3.6, 2, 0.1, hex("#b8481e"), M.Neon)
	for k = 0, 4 do V(-1.3 + k * 0.65, 2.9 + (k % 2) * 0.2, 3, 0.6, 0.4, 1.2, hex("#2a211c"), M.Slate, 0, k * 30, 10) end; for _, y in { 1.9, 5, 8 } do V(0, y, 0, 10.2, 0.4, 8.2, FERRO, M.Metal) end; V(0, 6, 4.2, 4.8, 0.5, 0.4, FERRO, M.Metal); V(2.9, 4.4, 5.2, 0.4, 4.4, 2.2, FERRO, M.Metal, 0, 14, 0)
	S(0, 9, 0, 6, 1.4, 5, FERRO, M.Metal); S(0, 10.6, 0, 4, 2, 3.6, FERRO, M.Metal); S(0, (11.6 + teto) / 2, 0, 2.6, teto - 11.6, 2.6, ZINCO, M.Metal); for k = 0, 3 do V(0, 13 + k * 2.4, 0, 2.9, 0.3, 2.9, FERRO, M.Metal) end
	V(4.98, 4.6, 2, 0.1, 1.4, 1.4, CROMO, M.Metal); V(5.04, 4.6, 2, 0.06, 0.8, 0.1, VERMELHO, nil, 30, 0, 0)
end
-- panela de fundição pendurada: corrente, garras e o metal frio por dentro
local function panela(V: Moveis.Bloco, x: number, y: number, z: number)
	cilindro(V, x, y, z, 1.8, 3, "y", FERRO, M.Metal); cilindro(V, x, y + 1.5, z, 1.95, 0.3, "y", FERRUGEM, M.CorrodedMetal); cilindro(V, x, y + 1.62, z, 1.5, 0.12, "y", hex("#7a6a5c"), M.Slate); for _, l in { -1, 1 } do V(x + l * 2, y + 1.9, z, 0.3, 3.4, 0.5, FERRO, M.Metal) end; V(x, y + 3.6, z, 4.4, 0.4, 0.6, FERRO, M.Metal)
end
-- bobinas de chapa: n rolos deitados
local function bobina(I: L, q: CFrame, raio: number)
	local S, V = pincel(I, q)
	cilindro(S, 0, raio + 0.15, 0, raio, 3, "x", FERRO_CL, M.Metal); for _, x in { -1.52, 1.52 } do cilindro(V, x, raio + 0.15, 0, raio * 0.42, 0.06, "x", PRETO); cilindro(V, x * 0.7, raio + 0.15, 0, raio + 0.05, 0.3, "x", FERRO, M.Metal) end; for _, z in { -raio * 0.7, raio * 0.7 } do S(0, 0.25, z, 3.4, 0.5, 0.6, MADEIRA, M.Wood) end
end
-- palete com chapas, tubos ou caixas
local function palete(I: L, q: CFrame, tipo: number)
	local S, V = pincel(I, q)
	for k = 0, 3 do V(-1.8 + k * 1.2, 0.5, 0, 0.8, 0.14, 4, MADEIRA, M.Wood) end; for _, z in { -1.7, 0, 1.7 } do V(0, 0.22, z, 4.4, 0.42, 0.4, MADEIRA:Lerp(PRETO, 0.2), M.Wood) end
	if tipo == 1 then S(0, 1.5, 0, 4, 1.9, 3.6, FERRO_CL, M.Metal); for k = 0, 3 do V(0, 0.8 + k * 0.46, 0, 4.1 - (k % 2) * 0.2, 0.1, 3.7, if k == 2 then FERRUGEM else CROMO, M.Metal) end; for _, x in { -1.1, 1.1 } do V(x, 1.5, 0, 0.16, 2, 3.74, PRETO) end
	elseif tipo == 2 then S(0, 1.5, 0, 3.4, 1.8, 6.8, FERRUGEM:Lerp(PRETO, 0.2), M.CorrodedMetal); for k = 0, 11 do local x, y = -1.3 + (k % 4) * 0.87, 0.95 + math.floor(k / 4) * 0.7; cilindro(V, x, y, 0, 0.4, 8, "z", if k % 3 == 0 then FERRUGEM else FERRO_CL, M.Metal); for _, z in { -4.02, 4.02 } do cilindro(V, x, y, z, 0.28, 0.04, "z", PRETO) end end
	else S(0, 1.7, 0, 4, 2.3, 3.6, hex("#a88a5c"), M.Cardboard); for _, x in { -0.68, 0.68 } do V(x, 1.7, 0, 0.08, 2.34, 3.66, hex("#7a623c")) end; V(0, 1.8, 0, 4.06, 0.08, 3.66, hex("#7a623c")); V(-0.9, 2.3, 1.84, 1.2, 0.8, 0.04, BRANCO) end
end
-- caminhão de baú com a rampa atrás e as portas do baú que abrem; frente para +Z, 7.4 x 25
local function caminhao(I: L, AB: Moveis.Abres, q: CFrame, cor: Color3, nome: string)
	local S, V = pincel(I, q)
	S(0, 2.2, -1, 3, 0.8, 23, FERRO, M.Metal)
	for _, z in { 8, -5, -8.6 } do for _, l in { -1, 1 } do cilindro(V, l * 2.9, 1.45, z, 1.45, 1.3, "x", PRETO); cilindro(V, l * 3.5, 1.45, z, 0.75, 0.2, "x", CROMO, M.Metal); S(l * 2.9, 1.3, z, 1.2, 2.2, 2.2, PRETO) end end
	S(0, 4.4, 8, 7, 3.6, 6, cor, M.Metal); S(0, 7.6, 7.4, 6.8, 2.8, 4.6, cor, M.Metal); V(0, 7.6, 9.78, 6.2, 2.3, 0.14, hex("#3a4650"), M.Glass, -8, 0, 0); for _, l in { -1, 1 } do V(l * 3.44, 7.5, 7.8, 0.1, 1.9, 2.8, hex("#3a4650"), M.Glass); V(l * 3.54, 5, 7.8, 0.08, 0.2, 0.8, CROMO, M.Metal); V(l * 4.2, 7.4, 9.6, 0.3, 1.6, 0.8, PRETO); V(l * 2.6, 3.6, 11.04, 1.1, 0.8, 0.12, hex("#e8e2c8"), M.Glass) end
	V(0, 4.4, 11.04, 3.6, 1.8, 0.1, PRETO, M.Metal); for k = 0, 3 do V(0, 3.8 + k * 0.4, 11.1, 3.6, 0.12, 0.08, CROMO, M.Metal) end; S(0, 2.6, 11.2, 7.2, 1, 0.7, FERRO, M.Metal); V(0, 9.3, 7.4, 5, 0.5, 3, cor:Lerp(PRETO, 0.2), M.Metal)
	-- baú oco
	local y0, h = 3.2, 7.4
	S(0, y0, -4, 7.4, 0.4, 17, hex("#8a7a5c"), M.WoodPlanks); for _, l in { -1, 1 } do S(l * 3.6, y0 + h / 2, -4, 0.2, h - 0.4, 17, BRANCO, M.Metal); for k = 0, 5 do V(l * 3.74, y0 + h / 2, -11.6 + k * 3, 0.1, h - 0.4, 0.16, FERRO_CL, M.Metal) end end
	S(0, y0 + h, -4, 7.4, 0.3, 17, BRANCO, M.Metal); S(0, y0 + h / 2, 4.4, 7, h - 0.4, 0.2, BRANCO, M.Metal)
	Portas.porta(AB, q * CFrame.new(-3.45, y0 + 0.22, -12.4), 6.9, h - 0.45, "ferro", BRANCO:Lerp(FERRUGEM, 0.2), { dupla = true, aberta = true, nome = "Baú do caminhão" })
	S(0, 1.6, -16.35, 5, 0.3, 8.6, FERRO_CL, M.DiamondPlate, -22.5, 0, 0)
	Moveis.texto(I, q * CFrame.new(3.8, 0, -4) * CFrame.Angles(0, rad(90), 0), nome, 0, 7, 0.02, 0.34, cor)
	palete(I, q * CFrame.new(-1.2, y0 + 0.2, 1.6), 3); Moveis.papelao(I, q * CFrame.new(1.9, y0 + 0.2, -3.2) * CFrame.Angles(0, rad(-90), 0), AB, 2.6, 1.8, 2, "pecas"); Moveis.caixote(I, q * CFrame.new(-2, y0 + 0.2, -5) * CFrame.Angles(0, rad(90), 0), 3.2, 1.7, 2.2, false, AZUL, AB, "ferramentas")
end
local function empilhadeira(I: L, q: CFrame) -- garfo em +Z
	local S, V = pincel(I, q)
	S(0, 1.7, -1, 3.2, 2, 4.4, AMARELO, M.Metal); S(0, 2.6, -2.7, 3, 1.4, 1.2, PRETO, M.Metal); for _, l in { -1, 1 } do cilindro(V, l * 1.6, 0.8, 0.8, 0.8, 0.7, "x", PRETO); cilindro(V, l * 1.6, 0.7, -2.4, 0.7, 0.6, "x", PRETO); for _, z in { -2.4, 0.9 } do V(l * 1.35, 4.8, z, 0.18, 4.2, 0.18, PRETO, M.Metal) end; S(l * 0.8, 4, 1.7, 0.3, 7.6, 0.4, FERRO, M.Metal); V(l * 0.8, 0.5, 3.6, 0.5, 0.2, 3.6, FERRO, M.Metal) end
	V(0, 6.95, -0.75, 3, 0.2, 3.7, PRETO, M.Metal); V(0, 3, -1.2, 1.5, 0.4, 1.4, PRETO); V(0, 3.8, -1.9, 1.5, 1.5, 0.3, PRETO); V(0, 3.6, 0.5, 0.14, 1.6, 0.14, PRETO, nil, 30, 0, 0); cilindro(V, 0, 4.2, 0.1, 0.5, 0.1, "y", PRETO); for _, y in { 1.2, 4, 7.6 } do V(0, y, 1.7, 1.9, 0.3, 0.3, FERRO, M.Metal) end
	cilindro(V, 0, 7.3, -2, 0.25, 0.5, "y", BRASA, M.Glass)
end

-- ===================== a metalúrgica =====================
local GX0, GX1, GZ0, GZ1 = -60, 30, 36, 92 -- galpão
local AX1 = 62 -- administração: de GX1 até aqui
local Y, H = 0.5, 20 -- piso e altura da parede do galpão
local MEZ = 10.6 -- piso de cima (mezanino, passarela e telhado da administração)

local function patio(o: Obra)
	local S, V, r, onde, em, ninho, I, AB = o.S, o.V, o.r, o.onde, o.em, o.ninho, o.mod.inclinado, o.mod.abrir
	V(-75, 0, 0, 150, 0.12, 112, hex("#6a645a"), M.Concrete)
	for k = 0, 34 do local w = r(2, 7); V(r(-72, 65), 0.12, r(2, 33), w, 0.03, r(1.5, 6), if k % 3 == 0 then hex("#3e3a35") else hex("#7a7266"), if k % 3 == 0 then M.SmoothPlastic else M.Concrete) end
	for k = 0, 13 do V(r(-73, 70), 0.12, r(1, 108), r(0.4, 1.2), r(0.5, 1.4), r(0.4, 1.2), hex("#6a7340"), M.Grass) end
	-- muro da frente, com o portão de caminhão e o de gente
	o.parede(true, -75, 75, 0, 0, 7.5, { { -34, -29.8, 0, 7.5 }, { 18, 38, 0, 7.5 } }, TIJOLO, 1)
	for _, v in { { -75, -34 }, { -29.8, 18 }, { 38, 75 } } do V(v[1], 7.5, -0.15, v[2] - v[1], 0.4, 1.3, CONCRETO, M.Concrete); V(v[1], 0, -0.08, v[2] - v[1], 1.2, 0.08, TIJOLO_ESC, M.Brick) end
	for _, x in { 16.6, 38 } do S(x, 0, -0.2, 1.4, 11, 1.4, CONCRETO, M.Concrete); V(x + 0.1, 11, -0.1, 1.2, 0.5, 1.2, AMARELO, M.Metal) end
	for _, x in { -34.8, -29.8 } do S(x, 0, -0.1, 0.8, 9, 1.2, CONCRETO, M.Concrete) end; S(-34.8, 8.2, -0.1, 5.8, 0.8, 1.2, CONCRETO, M.Concrete)
	V(16.6, 11.5, 0.1, 22.8, 3.4, 0.6, hex("#2f3a4a"), M.Metal); Letras.escrever(o.mod.visual, "METALURGICA", 28, 13.2, 0.04, 0.42, 0.12, -1, BRANCO)
	Portas.porta(AB, onde(18.05, 0.05, 0.5, 0), 19.9, 8.6, "grade", hex("#5a4a3c"), { dupla = true, aberta = true, nome = "Portão da fábrica" })
	Portas.porta(AB, onde(-33.95, 0.05, 0.5, 0), 4.1, 7.9, "grade", hex("#5a4a3c"), { nome = "Portão de pedestre" })
	Letras.escrever(o.mod.visual, "NAO HA VAGAS", -12, 5, -0.12, 0.3, 0.06, -1, hex("#d8d0b8"))
	Letras.escrever(o.mod.visual, "SOBROU SUCATA E MUNICAO", -53, 3.6, -0.12, 0.22, 0.05, -1, VERMELHO)
	-- muros dos lados e do fundo; um buraco do lado esquerdo
	for _, x in { -75, 74.2 } do
		for k = 0, 13 do
			local z = 1 + k * 7.86
			if x < 0 and k == 2 then S(x, 0, z, 0.8, 1.4, 2.2, CONCRETO, M.Concrete); for _ = 1, 4 do V(x + r(-2, 2), 0, z + r(1, 6), r(0.8, 2), r(0.4, 1), r(0.8, 2), CONCRETO, M.Concrete) end
			else S(x, 0, z, 0.8, 7, 7.86, if k % 2 == 0 then CONCRETO else CONCRETO:Lerp(CONC_ESC, 0.25), M.Concrete) end
			V(x - 0.2, 0, z - 0.3, 1.2, 7.4, 0.6, CONC_ESC, M.Concrete)
		end
	end
	for k = 0, 14 do S(-75 + k * 10, 0, 111, 10, 7, 0.8, if k % 2 == 0 then CONCRETO else CONCRETO:Lerp(CONC_ESC, 0.25), M.Concrete); V(-75.3 + k * 10, 0, 110.8, 0.6, 7.4, 1.2, CONC_ESC, M.Concrete) end
	-- guarita
	S(6, 0, 3, 9.4, 0.5, 8, CONCRETO, M.Concrete); o.parede(true, 6, 15.4, 3, 0.5, 8, { { 7.4, 14, 3, 6.6 } }, INTERNA, 0.5, M.Plaster); o.parede(true, 6, 15.4, 10.5, 0.5, 8, { { 8, 11.8, 0, 7 } }, INTERNA, 0.5, M.Plaster); o.parede(false, 3.5, 10.5, 6, 0.5, 8, {}, INTERNA, 0.5, M.Plaster); o.parede(false, 3.5, 10.5, 14.9, 0.5, 8, { { 4.6, 9.4, 3, 6.6 } }, INTERNA, 0.5, M.Plaster)
	o.janela(true, 7.4, 14, 3, 3.5, 7.1, 0.5); o.janela(false, 4.6, 9.4, 14.9, 3.5, 7.1, 0.5); S(5.4, 8.5, 2.4, 10.6, 0.5, 9.2, CONC_ESC, M.Concrete); Portas.porta(AB, onde(8.05, 0.5, 10.75, 0), 3.7, 6.95, "madeira", AZUL)
	Moveis.gaveteiro(I, onde(8.6, 0.5, 4.8, 0), AB, "Mesa da guarita", "mesa", 3, 2.8, 1.8, 3, FERRO_CL, M.Metal); Moveis.cadeira(I, onde(12.6, 0.5, 6, 160), PRETO, false); Moveis.extintor(I, onde(13.6, 0.5, 10.4, 180)); em(o.mod.armas, 13, 0.6, 8.6)
	-- caminhões, empilhadeira, contêiner, paletes
	palete(I, onde(46, 0.12, 12, 4), 1); palete(I, onde(46.4, 0.12, 18.4, -6), 3); palete(I, onde(52, 0.12, 13, 90), 2); caminhao(I, AB, onde(-50, 0.12, 21, 90), VERMELHO, "FERRO E ACO")
	empilhadeira(I, onde(9, 0.12, 24, -70)); palete(I, onde(-1, 0.12, 27, 8), 1); palete(I, onde(-6.6, 0.12, 27.4, -4), 3); palete(I, onde(-14, 0.12, 8, 90), 2); palete(I, onde(-3.4, 0.12, 15, 20), 3)
	palete(I, onde(-14.2, 0.12, 29.4, 90), 2); bobina(I, onde(68, 0.12, 8, 90), 2.3); bobina(I, onde(68, 0.12, 13.6, 90), 2.3); bobina(I, onde(68, 0.12, 19.2, 86), 2.3)
	for _, p in { { -26, 6 }, { -24, 7 }, { -25, 8.4 }, { 58, 32 }, { 60.2, 33 }, { 59, 30 } } do Moveis.tambor(I, onde(p[1], 0.12, p[2], p[1] * 7), if p[2] % 2 < 1 then AZUL else FERRUGEM) end
	Moveis.caixote(I, onde(-21, 0.12, 14, 12), 3.4, 1.9, 2.4, true, AMARELO, AB, "pecas"); Moveis.papelao(I, onde(-8.4, 0.12, 20, -20), AB, 2.6, 1.8, 2, "pecas")
	o.carro("picape", "largado", hex("#b8862a"), -10, 0.12, 5, true, 1, true); o.carro("hatch", "queimado", FERRUGEM, 63, 0.12, 40, false, 1, false)
	em(o.mod.suprimentos, 1.6, 0.2, 21); em(o.mod.suprimentos, 48, 0.2, 23); em(o.mod.suprimentos, -61, 0.2, 9); ninho(-24, 0.2, 26, false); ninho(64, 0.2, 28, false)
	-- fundo: chaminé, tanques, caldeira, tubos
	for k = 0, 5 do local w = 9.6 - k * 0.9; S(-68 - w / 2, k * 12, 101 - w / 2, w, 12, w, if k == 4 then BRANCO:Lerp(FERRUGEM, 0.15) elseif k == 5 or k == 3 then VERMELHO:Lerp(TIJOLO, 0.4) else TIJOLO, M.Brick); V(-68 - w / 2 - 0.2, k * 12 + 11.4, 101 - w / 2 - 0.2, w + 0.4, 0.6, w + 0.4, FERRO, M.Metal) end
	V(-70, 72, 99, 4, 0.1, 4, PRETO); for k = 0, 34 do V(-68.6, 1 + k * 1.9, 95.95 + math.floor((1 + k * 1.9) / 12) * 0.45, 1.2, 0.16, 0.2, FERRO, M.Metal) end
	local TS, TV = pincel(I, CFrame.new(0, 0.12, 102))
	for k, x in { 40, 51, 62 } do
		cilindro(TS, x, 8.2, 0, 4.6, 15, "y", if k == 2 then FERRUGEM else ZINCO, M.CorrodedMetal); TV(x, 0.4, 0, 8.4, 0.8, 8.4, CONCRETO, M.Concrete); for j = 0, 3 do cilindro(TV, x, 2.4 + j * 4, 0, 4.72, 0.3, "y", FERRO, M.Metal) end; cilindro(TV, x, 16, 0, 3.4, 0.8, "y", FERRO, M.Metal); TV(x, 9, -4.66, 3, 3, 0.1, AMARELO, nil, 0, 0, 45); TV(x, 9, -4.72, 0.4, 1.6, 0.1, PRETO)
		if k < 3 then cilindro(TV, x + 5.5, 12, 0, 0.5, 3, "x", FERRUGEM, M.CorrodedMetal) end
	end
	cilindro(TS, 10, 3.6, 0, 3.2, 14, "x", VERDE, M.Metal); for _, x in { 5, 15 } do TS(x, 0.7, 0, 1.4, 1.4, 5.4, CONCRETO, M.Concrete); cilindro(TV, x, 3.6, 0, 3.3, 0.4, "x", FERRO, M.Metal) end; cilindro(TV, 10, 8.4, 0, 0.6, 4, "y", FERRO, M.Metal); cilindro(TV, 2.9, 3.6, 0, 1, 0.3, "x", CROMO, M.Metal) -- caldeira
	for k = 0, 1 do cilindro(TV, -26, 5 + k * 1.6, 5, 0.55, 74, "x", if k == 0 then FERRUGEM else ZINCO, M.CorrodedMetal) end; for k = 0, 6 do S(-61 + k * 11.4, 0, 106.6, 0.6, 7.6, 0.8, FERRO, M.Metal) end
	Moveis.papelao(I, onde(-30, 0.12, 103, 160), AB, 2.6, 1.8, 2, "pecas"); palete(I, onde(-42, 0.12, 101, 0), 1); palete(I, onde(-48, 0.12, 101.6, 6), 3); em(o.mod.suprimentos, -36, 0.2, 100); em(o.mod.curas, 24, 0.2, 100); ninho(-14, 0.2, 101, false)
	-- botijões de gás na lateral
	for k = 0, 5 do local _, B = pincel(I, onde(-73, 0.12, 60 + k * 1.3, 0)); cilindro(B, 0, 2.6, 0, 0.55, 4.6, "y", if k % 2 == 0 then VERDE else VERMELHO, M.Metal); cilindro(B, 0, 5.1, 0, 0.25, 0.5, "y", CROMO, M.Metal) end; S(-73.8, 0, 59.2, 1.8, 5, 8.2, FERRO, M.Metal); V(-72.05, 3.4, 59.2, 0.1, 0.2, 8.2, AMARELO, M.Metal)
end

local function galpao(o: Obra)
	local S, V, r, onde, em, ninho, I, AB = o.S, o.V, o.r, o.onde, o.em, o.ninho, o.mod.inclinado, o.mod.abrir
	S(GX0, 0, GZ0, GX1 - GX0, Y, GZ1 - GZ0, PISO, M.Concrete)
	for k = 1, 5 do V(GX0 + k * 15, Y, GZ0, 0.12, 0.03, GZ1 - GZ0, CONC_ESC) end; for k = 1, 3 do V(GX0, Y, GZ0 + k * 14, GX1 - GX0, 0.03, 0.12, CONC_ESC) end
	for _ = 1, 22 do local w = r(1.4, 5); V(r(GX0 + 2, GX1 - 7), Y, r(GZ0 + 2, GZ1 - 7), w, 0.04, r(1, 4), if r(0, 1) < 0.6 then hex("#4a453e") else FERRUGEM) end
	-- paredes
	o.parede(true, GX0, GX1, GZ0, Y, H - Y, { { -57, -49, 7.5, 15 }, { -47, -42.8, 0, 7.6 }, { -38, -22, 0, 12 }, { -18, -8, 7.5, 15 }, { -4, 6, 7.5, 15 }, { 10, 26, 0, 12 } }, TIJOLO, 0.8)
	for _, w in { { -57, -49 }, { -18, -8 }, { -4, 6 } } do o.janela(true, w[1], w[2], GZ0, Y + 7.5, Y + 15, 0.8) end
	o.parede(true, GX0, GX1, GZ1 - 0.8, Y, H - Y, { { -56, -46, 12, 17 }, { -38, -28, 12, 17 }, { -19, -14.8, 0, 7.6 }, { -10, 0, 12, 17 }, { 10, 20, 12, 17 } }, TIJOLO, 0.8)
	for _, w in { { -56, -46 }, { -38, -28 }, { -10, 0 }, { 10, 20 } } do o.janela(true, w[1], w[2], GZ1 - 0.8, Y + 12, Y + 17, 0.8) end
	o.parede(false, GZ0 + 0.8, GZ1 - 0.8, GX0, Y, H - Y, { { 40, 44.2, 0, 7.6 }, { 48, 58, 8, 15.5 }, { 73, 83, 12.4, 17 } }, TIJOLO, 0.8); o.janela(false, 48, 58, GX0, Y + 8, Y + 15.5, 0.8); o.janela(false, 73, 83, GX0, Y + 12.4, Y + 17, 0.8)
	o.parede(false, GZ0 + 0.8, GZ1 - 0.8, GX1 - 0.8, Y, H - Y, { { 42, 46.2, 0, 7.6 }, { 57, 61.2, 0, 7.6 }, { 70, 74.2, 0, 7.6 }, { 79, 85, 0, 8 }, { 86.1, 89.9, MEZ - Y, MEZ - Y + 7.4 } }, TIJOLO, 0.8)
	for _, z in { GZ0 - 0.1, GZ1 } do V(GX0, Y, z, GX1 - GX0, 1.4, 0.1, CONC_ESC, M.Concrete); V(GX0, H - 1.4, z, GX1 - GX0, 0.6, 0.1, CONCRETO, M.Concrete) end
	for _, x in { -60, -40.6, -20.6, 8, 28.8 } do V(x, 0, GZ0 - 0.4, 1.2, H, 0.4, TIJOLO_ESC, M.Brick) end
	V(-15, 16, GZ0 - 0.5, 18.4, 3.2, 0.5, hex("#2f3a4a"), M.Metal); Letras.escrever(o.mod.visual, "PEDRAVALE", -5.8, 17.6, GZ0 - 0.55, 0.42, 0.12, -1, AMARELO)
	-- portas
	Portas.porta(AB, onde(-46.95, Y, GZ0 + 0.4, 0), 4.1, 7.55, "ferro", VERDE); Portas.enrolar(AB, onde(-37.95, Y, GZ0 + 0.4, 0), 15.9, 11.95, ZINCO, { aberta = true, nome = "Portão do galpão" }); Portas.enrolar(AB, onde(10.05, Y, GZ0 + 0.4, 0), 15.9, 11.95, ZINCO, { nome = "Portão do galpão" })
	Portas.porta(AB, onde(-18.95, Y, GZ1 - 0.4, 0), 4.1, 7.55, "corta_fogo", VERMELHO); Portas.porta(AB, onde(GX0 + 0.4, Y, 44.15, 90), 4.1, 7.55, "corta_fogo", VERMELHO)
	for k, z in { 46.15, 61.15, 74.15 } do Portas.porta(AB, onde(GX1 - 0.4, Y, z, 90), 4.1, 7.55, if k == 1 then "vidro" else "madeira", if k == 1 then FERRO else VERDE) end
	Portas.enrolar(AB, onde(GX1 - 0.4, Y, 84.95, 90), 5.9, 7.95, ZINCO, { nome = "Almoxarifado" }); Portas.porta(AB, onde(GX1 - 0.4, MEZ, 89.85, 90), 3.7, 7.35, "ferro", FERRO_CL)
	for _, x in { -38, 10 } do zebra(I, onde(x + 8, Y, GZ0 + 2, 0), 16.5) end
	-- rampas da rua para dentro (o piso é meio stud mais alto: só desenho)
	for _, x in { -38, 10 } do V(x, 0, GZ0 - 1.4, 16, 0.3, 1.4, CONC_ESC, M.Concrete) end
	-- pilares, tesouras e trilhos da ponte rolante
	for _, x in { -41.4, -20.8, -7, 7.2, 27.6 } do
		for _, z in { GZ0 + 0.8, GZ1 - 1.8 } do S(x, Y, z, 1, 15.5, 1, FERRO, M.Metal); V(x - 0.25, Y, z - 0.1, 1.5, 0.4, 1.2, FERRO, M.Metal); V(x - 0.02, Y + 0.4, z - 0.02, 1.04, 2.4, 1.04, AMARELO) end
		V(x + 0.2, 19.1, GZ0 + 0.8, 0.6, 0.5, GZ1 - GZ0 - 1.6, FERRO, M.Metal); V(x + 0.3, 17.6, GZ0 + 6, 0.4, 0.3, GZ1 - GZ0 - 12, FERRO, M.Metal); local _, T = pincel(I, CFrame.new(x + 0.5, 18.4, 0)); for k = 0, 7 do T(0, 0, GZ0 + 6 + k * 6, 0.24, 0.24, 6.2, FERRO, M.Metal, if k % 2 == 0 then 14 else -14, 0, 0) end
	end
	for _, z in { GZ0 + 0.9, GZ1 - 1.7 } do V(-41, 16, z, 70, 0.7, 0.8, AMARELO:Lerp(FERRUGEM, 0.35), M.Metal) end
	do -- ponte rolante parada, com uma panela de fundição pendurada
		for _, x in { -31, -28 } do V(x, 16.7, GZ0 + 0.9, 0.8, 0.86, GZ1 - GZ0 - 1.8, AMARELO, M.Metal) end; V(-31.3, 16.1, 58, 4.4, 0.6, 3.6, FERRO, M.Metal); V(-30.6, 17.56, 58.4, 3, 0.02, 2.8, FERRO, M.Metal)
		local _, P = pincel(I, CFrame.identity); for _, d in { -0.4, 0.4 } do P(-29.1 + d, 14.6, 59.8, 0.1, 3, 0.1, PRETO) end; P(-29.1, 13, 59.8, 1.2, 0.8, 0.8, AMARELO, M.Metal); panela(P, -29.1, 8.8, 59.8); P(-33.4, 11, 62.6, 0.1, 10, 0.1, PRETO); P(-33.4, 5.6, 62.6, 0.7, 1.6, 0.5, AMARELO); for k = 0, 2 do P(-33.4, 5.1 + k * 0.5, 62.9, 0.3, 0.3, 0.1, if k == 2 then VERMELHO else PRETO) end
	end
	-- telhado em dentes de serra: chapa subindo para o fundo e vidro em pé; faltam umas chapas
	local TS, TV = pincel(I, CFrame.identity)
	for d = 0, 3 do
		local z = GZ0 + d * 14
		for k = 0, 5 do
			local x, falta = GX0 + 7.5 + k * 15, (d * 5 + k * 3) % 11 == 4
			if not falta then TS(x, H + 2.6, z + 7, 15, 0.3, 14.95, if (k + d) % 3 == 0 then ZINCO:Lerp(FERRUGEM, 0.45) else ZINCO, M.CorrodedMetal, -19.65, 0, 0) else TV(x - 3, H + 1.4, z + 5, 6, 0.2, 9, ZINCO:Lerp(FERRUGEM, 0.5), M.CorrodedMetal, -6, 8, 14) end
			for j = 0, 3 do if r(0, 1) < 0.6 then V(x - 7.4 + j * 3.75, H + 0.4, z + 13.8, 3.5, 4.4, 0.1, VIDRO, M.Glass) end; V(x - 7.5 + j * 3.75, H, z + 13.7, 0.2, 5, 0.24, FERRO, M.Metal) end
		end
		V(GX0, H + 4.8, z + 13.6, GX1 - GX0, 0.4, 0.5, FERRO, M.Metal); V(GX0, H, z + 13.6, GX1 - GX0, 0.4, 0.5, FERRO, M.Metal)
		for _, x in { GX0, GX1 - 0.8 } do for k = 1, 7 do S(x, H, z + k * 1.75, 0.8, k * 0.62, 1.75, TIJOLO, M.Brick) end end
	end
	-- linha de produção: esteira, prensa, esteira
	esteira(I, onde(-24.6, Y, 64, 0), 21, r); prensa(I, onde(-9.4, Y, 64, 0)); esteira(I, onde(5.4, Y, 64, 0), 21, r); for _, z in { 60.4, 67.6 } do zebra(I, onde(-9.4, Y, z, 0), 9) end
	forno(I, onde(-33, Y, 79, 180), 21); for k = 0, 3 do Moveis.tambor(I, onde(-40.2, Y, 74 + k * 2.2, k * 40), if k % 2 == 0 then FERRUGEM else FERRO) end
	do local _, A = pincel(I, onde(-22, Y, 76, 0)); for k = 0, 8 do A(-1.6 + (k % 3) * 1.5, 0.35 + math.floor(k / 3) * 0.6, 0, 1.2, 0.5, 3, if k % 4 == 0 then BRASA:Lerp(FERRO, 0.7) else CROMO, M.Metal) end end; S(-24.4, Y, 74.4, 4.6, 1.8, 3.2, FERRO_CL, M.Metal) -- lingotes
	-- tornos na frente, entre os portões
	torno(I, onde(-14.4, Y, 41, 0), VERDE); torno(I, onde(-4.4, Y, 41, 0), hex("#5a6e82")); torno(I, onde(4, Y, 50.4, 180), VERDE); torno(I, onde(-8, Y, 50.4, 180), hex("#5a6e82"))
	Moveis.gaveteiro(I, onde(-18.9, Y, 48, 90), AB, "Armário de ferramentas", "ferramentas", 2.8, 3.2, 1.8, 5, VERMELHO, M.Metal); Moveis.gaveteiro(I, onde(5.4, Y, 38.6, 0), AB, "Armário de ferramentas", "ferramentas", 2.8, 3.2, 1.8, 5, AZUL, M.Metal)
	-- bobinas, paletes e a cabine de solda
	bobina(I, onde(0, Y, 74.6, 0), 2.5); bobina(I, onde(4.4, Y, 74.6, 0), 2.5); palete(I, onde(-7, Y, 77, 4), 1); palete(I, onde(24.2, Y, 53, 90), 2); palete(I, onde(25.6, Y, 64.4, 0), 3); Moveis.caixote(I, onde(13, Y, 56, -8), 3.4, 1.9, 2.4, false, AMARELO, AB, "pecas"); Moveis.papelao(I, onde(-52, Y, 39.4, 0), AB, 2.6, 1.8, 2, "pecas")
	do
		S(12.6, Y, 75, 0.2, 6.4, 9, hex("#7a3222"), M.Fabric); V(12.5, Y + 6.4, 74.9, 12, 0.2, 0.2, FERRO, M.Metal); V(16.4, Y + 1.2, 75, 3, 5.2, 0.12, hex("#7a3222"), M.Fabric)
		S(14, Y, 80.6, 6, 2.8, 3, FERRO, M.Metal); V(13.9, Y + 2.8, 80.5, 6.2, 0.2, 3.2, CROMO, M.Metal); V(15, Y + 3, 81.6, 2.6, 0.4, 0.4, FERRUGEM, M.Metal); V(18, Y + 3, 81.2, 1, 1.1, 1, PRETO); Moveis.gaveteiro(I, onde(23.4, Y, 78.4, -90), AB, "Armário de ferramentas", "ferramentas", 2.8, 3.2, 1.8, 5, AMARELO, M.Metal)
		local _, B = pincel(I, onde(22.4, Y, 82.6, 0)); for k = 0, 1 do cilindro(B, k * 1.2, 2.5, 0, 0.5, 4.6, "y", if k == 0 then VERDE else VERMELHO, M.Metal); cilindro(B, k * 1.2, 5, 0, 0.22, 0.5, "y", CROMO, M.Metal) end
	end
	Moveis.caixaSocorros(I, onde(GX1 - 0.8, Y, 52, -90), AB); Moveis.caixaSocorros(I, onde(-12, Y, GZ1 - 0.8, 180), AB); Moveis.extintor(I, onde(GX1 - 0.8, Y, 66, -90)); Moveis.extintor(I, onde(-24, Y, GZ1 - 0.8, 180)); empilhadeira(I, onde(18, Y, 47, 160))
	Moveis.texto(I, onde(0.6, 0, GZ1 - 0.82, 180), "SEGURANCA EM", 0, 8.4, 0.02, 0.2, BRANCO); Moveis.texto(I, onde(0.6, 0, GZ1 - 0.82, 180), "PRIMEIRO LUGAR", 0, 6.9, 0.02, 0.17, AMARELO)
	for _, l in { { -48, 52 }, { -14, 56 }, { 14, 56 }, { -20, 84 }, { 12, 82 } } do em(o.mod.luzes, l[1], 13, l[2]); V(l[1] - 1, 14.4, l[2] - 1, 2, 0.8, 2, FERRO, M.Metal); V(l[1] - 0.7, 14.2, l[2] - 0.7, 1.4, 0.2, 1.4, hex("#ffe2a8"), M.Neon); V(l[1] - 0.05, 15.2, l[2] - 0.05, 0.1, 4.2, 0.1, PRETO) end
	em(o.mod.luzes, -33, 3.4, 71)
	em(o.mod.suprimentos, -45, Y + 0.05, 50); em(o.mod.suprimentos, -14, Y + 0.05, 70); em(o.mod.suprimentos, 20, Y + 0.05, 60); em(o.mod.suprimentos, 17, Y + 0.05, 78.6); em(o.mod.curas, -2, Y + 0.05, 46); em(o.mod.suprimentos, -28, Y + 0.05, 71.6); em(o.mod.curas, 8, Y + 0.05, 87)
	ninho(-26, Y + 0.05, 52, true); ninho(10, Y + 0.05, 70, false); ninho(-48, Y + 0.05, 48, false)
end

local function emCima(o: Obra)
	local S, V, onde, em, ninho, I, AB = o.S, o.V, o.onde, o.em, o.ninho, o.mod.inclinado, o.mod.abrir
	-- mezanino do encarregado e a escada
	S(-59.2, MEZ - 0.6, 62, 17.2, 0.6, 29.2, hex("#6a6e72"), M.DiamondPlate); for _, x in { -43, -53.4 } do for _, z in { 62.4, 76 } do S(x, Y, z, 0.8, MEZ - 0.6 - Y, 0.8, FERRO, M.Metal) end end
	V(-59.2, MEZ - 0.7, 61.9, 17.3, 0.8, 0.2, AMARELO, M.Metal)
	for k = 0, 9 do S(-59.2, Y, 47 + k * 1.5, 4.6, 1 + k, 1.5, if k % 2 == 0 then FERRO else FERRO:Lerp(CROMO, 0.12), M.DiamondPlate); V(-54.7, Y + 1 + k, 47.6 + k * 1.5, 0.16, 3, 0.16, AMARELO, M.Metal) end
	do local _, C = pincel(I, CFrame.new(-54.6, 9.6, 54.6)); C(0, 0, 0, 0.2, 0.2, 18, AMARELO, M.Metal, -33.7, 0, 0) end
	local function guarda(x: number, z: number, sx: number, sz: number) S(x, MEZ, z, sx, 0.2, sz, AMARELO, M.Metal); S(x, MEZ + 1.5, z, sx, 0.2, sz, AMARELO, M.Metal); S(x, MEZ + 3, z, sx, 0.2, sz, AMARELO, M.Metal); local n = math.floor(math.max(sx, sz) / 4); for k = 0, n do S(x + (if sx > sz then k * (sx - 0.2) / n else 0), MEZ, z + (if sz > sx then k * (sz - 0.2) / n else 0), 0.2, 3.2, 0.2, AMARELO, M.Metal) end end
	guarda(-54.6, 62, 12.6, 0.2); guarda(-42.2, 62.2, 0.2, 8)
	-- sala: porta e janelão na frente (z = 70) e saída para a passarela
	o.parede(true, -59.2, -42, 70, MEZ, 8, { { -58.4, -54.6, 0, 7 }, { -52.6, -43.4, 2.8, 6.6 } }, INTERNA, 0.5, M.Plaster); o.janela(true, -52.6, -43.4, 70, MEZ + 2.8, MEZ + 6.6, 0.5); o.parede(false, 70.5, 91.2, -42.5, MEZ, 8, { { 73, 83, 2.8, 6.6 }, { 86.4, 90.2, 0, 7 } }, INTERNA, 0.5, M.Plaster); o.janela(false, 73, 83, -42.5, MEZ + 2.8, MEZ + 6.6, 0.5)
	S(-59.2, MEZ + 8, 70, 17.2, 0.3, 21.2, CONC_ESC, M.Concrete); Portas.porta(AB, onde(-58.35, MEZ, 70.25, 0), 3.7, 6.95, "madeira", VERDE); Portas.porta(AB, onde(-42.25, MEZ, 90.15, 90), 3.7, 6.95, "madeira", VERDE)
	V(-59.2, MEZ, 70.5, 16.7, 0.04, 20.7, hex("#7a6248"), M.WoodPlanks)
	Moveis.mesa(I, onde(-49, MEZ, 77, 0), 6, 2.8, MADEIRA); Moveis.gaveteiro(I, onde(-50.8, MEZ, 77, 0), AB, "Mesa do encarregado", "mesa", 1.7, 2.5, 2, 3, MADEIRA, M.Wood); Moveis.cadeira(I, onde(-48.4, MEZ, 80, 170), PRETO, false); Moveis.cofre(I, onde(-57, MEZ, 88.8, 180), AB); Moveis.gaveteiro(I, onde(-52.8, MEZ, 89.6, 180), AB, "Arquivo", "arquivo", 2.2, 4.8, 2, 4, FERRO_CL, M.Metal); Moveis.gaveteiro(I, onde(-50.2, MEZ, 89.6, 180), AB, "Arquivo", "arquivo", 2.2, 4.8, 2, 4, FERRO_CL, M.Metal)
	Moveis.sofa(I, onde(-57.4, MEZ, 79, 90), hex("#5a4a3c")); Moveis.mural(I, onde(-48, MEZ, 90.9, 180), o.r); Moveis.luminaria(I, onde(-50, MEZ + 8, 80, 0), true); em(o.mod.luzes, -50, MEZ + 6, 80); em(o.mod.armas, -52, MEZ + 0.05, 85); em(o.mod.curas, -45, MEZ + 0.05, 73); ninho(-47, MEZ + 0.05, 85, false)
	-- ferramentaria embaixo do mezanino
	Moveis.bancadaOficina(I, onde(-51, Y, 89.6, 180)); Moveis.estante(I, onde(-57.9, Y, 70, 90), "caixas", o.r); Moveis.estante(I, onde(-57.9, Y, 78, 90), "caixas", o.r); Moveis.guincho(I, onde(-48, Y, 73, 30)); Moveis.gaveteiro(I, onde(-58, Y, 85, 90), AB, "Armário de ferramentas", "ferramentas", 3, 3.4, 1.8, 5, VERMELHO, M.Metal); Moveis.caixote(I, onde(-46, Y, 82.6, 80), 3.4, 1.9, 2.4, false, AMARELO, AB, "pecas"); Moveis.luminaria(I, onde(-50, MEZ - 0.6, 80, 0), true)
	em(o.mod.suprimentos, -53, Y + 0.05, 83); em(o.mod.suprimentos, -54, Y + 0.05, 66)
	-- passarela do fundo até o telhado da administração
	S(-42, MEZ - 0.4, 86, 71.2, 0.4, 5.2, hex("#6a6e72"), M.DiamondPlate); guarda(-41.8, 86, 71, 0.2); V(-42, MEZ - 0.6, 85.9, 71.2, 0.7, 0.2, AMARELO, M.Metal)
	for k = 0, 4 do S(-24 + k * 12, Y, 86.2, 0.5, MEZ - 0.9, 0.5, FERRO, M.Metal) end; Moveis.caixote(I, onde(-4, MEZ, 89.9, 0), 3, 1.6, 2, false, AMARELO, AB, "pecas"); em(o.mod.suprimentos, 12, MEZ + 0.05, 88.8)
end

local function administracao(o: Obra)
	local S, V, r, onde, em, ninho, I, AB = o.S, o.V, o.r, o.onde, o.em, o.ninho, o.mod.inclinado, o.mod.abrir
	local X0, X1 = GX1, AX1
	S(X0, 0, GZ0, X1 - X0, Y, GZ1 - GZ0, PISO, M.Concrete)
	o.parede(true, X0, X1, GZ0, Y, 9.5, { { 34, 38.2, 0, 7.6 }, { 42, 58, 3, 7 } }, INTERNA, 0.8, M.Plaster); o.janela(true, 42, 58, GZ0, Y + 3, Y + 7, 0.8)
	o.parede(true, X0, X1, GZ1 - 0.8, Y, 9.5, { { 36, 44, 5, 8 }, { 50, 58, 5, 8 } }, INTERNA, 0.8, M.Plaster); for _, x in { 36, 50 } do o.janela(true, x, x + 8, GZ1 - 0.8, Y + 5, Y + 8, 0.8) end
	o.parede(false, GZ0 + 0.8, GZ1 - 0.8, X1 - 0.8, Y, 9.5, { { 40, 48, 3, 7 }, { 55, 62, 5.6, 8 }, { 71, 75.2, 0, 7.6 } }, INTERNA, 0.8, M.Plaster); o.janela(false, 40, 48, X1 - 0.8, Y + 3, Y + 7, 0.8); o.janela(false, 55, 62, X1 - 0.8, Y + 5.6, Y + 8, 0.8)
	for _, z in { 52, 65, 78 } do o.parede(true, X0, X1 - 0.8, z, Y, 9.5, {}, INTERNA, 0.6, M.Plaster) end
	S(X0, MEZ - 0.6, GZ0 - 0.4, X1 - X0 + 0.4, 0.6, GZ1 - GZ0 + 0.8, CONC_ESC, M.Concrete); V(X0, Y, GZ0 - 0.1, X1 - X0, 1.6, 0.1, VERDE); V(X1, Y, GZ0, 0.1, 1.6, GZ1 - GZ0, VERDE)
	Portas.porta(AB, onde(34.05, Y, GZ0 + 0.4, 0), 4.1, 7.55, "vidro", FERRO); Portas.porta(AB, onde(X1 - 0.4, Y, 75.15, 90), 4.1, 7.55, "ferro", VERDE)
	V(40.4, 8.4, GZ0 - 0.2, 19, 1.8, 0.2, AZUL, M.Metal); Letras.escrever(o.mod.visual, "ADMINISTRACAO", 49.9, 9.3, GZ0 - 0.24, 0.23, 0.06, -1, BRANCO)
	local function placa(t: string, z: number, y: number?) Moveis.texto(I, onde(GX1 - 0.8, 0, z, -90), t, 0, y or 9, 0.03, 0.17, AMARELO) end
	placa("ESCRITORIO", 44.1); placa("VESTIARIO", 59.1); placa("REFEITORIO", 72.1); placa("PECAS", 82, 9.2)
	local function piso(z0: number, z1: number, c: Color3) V(X0, Y, z0, X1 - X0 - 0.8, 0.03, z1 - z0, c, M.SmoothPlastic); for k = 1, 7 do V(X0 + k * 4, Y + 0.03, z0, 0.08, 0.01, z1 - z0, c:Lerp(PRETO, 0.25)) end end
	piso(GZ0 + 0.8, 52, hex("#8a7a64")); piso(52.6, 65, hex("#8fa39c")); piso(65.6, 78, hex("#a08a6c")); piso(78.6, GZ1 - 0.8, hex("#77736a"))
	-- escritório: balcão, mesas, arquivos, planta na parede
	S(43, Y, 41.4, 1.6, 3.4, 8.6, MADEIRA, M.Wood); V(42.8, Y + 3.4, 41.2, 2, 0.2, 9, BRANCO, M.Marble)
	for k, x in { 49.6, 56 } do Moveis.mesa(I, onde(x, Y, 42, 0), 5, 2.6, MADEIRA); Moveis.gaveteiro(I, onde(x - 1.4, Y, 42, 0), AB, "Mesa", "mesa", 1.6, 2.5, 1.9, 3, MADEIRA, M.Wood); Moveis.cadeira(I, onde(x + 0.5, Y, 44.8, 160 + k * 20), PRETO, k == 2); V(x + 0.6, Y + 3, 41, 1.8, 1.4, 0.2, PRETO); V(x + 0.9, Y + 2.7, 40.9, 1.2, 0.3, 0.8, FERRO) end
	for k = 0, 2 do Moveis.gaveteiro(I, onde(50 + k * 2.4, Y, 50.8, 180), AB, "Arquivo", "arquivo", 2.2, 4.8, 2, 4, FERRO_CL, M.Metal) end; Moveis.mural(I, onde(37, Y, 51.9, 180), r); Moveis.sofa(I, onde(35.6, Y, 50, 180), hex("#5b6876"))
	Moveis.luminaria(I, onde(46, MEZ - 0.6, 44, 0), true); em(o.mod.luzes, 46, 8, 44); em(o.mod.suprimentos, 53, Y + 0.05, 47); em(o.mod.curas, 40.4, Y + 0.05, 48)
	-- vestiário: armários de aço dos dois lados, banco no meio, chuveiro
	for k = 0, 4 do Moveis.armario(I, onde(35 + k * 4.4, Y, 63.4, 180), false, r, AB, if k % 2 == 0 then VERDE else hex("#5a6e82"), "roupa") end; for k = 0, 2 do Moveis.armario(I, onde(39.4 + k * 4.4, Y, 54.2, 0), false, r, AB, if k % 2 == 1 then VERDE else hex("#5a6e82"), "roupa") end
	S(38, Y + 1.4, 58.2, 14, 0.3, 1.4, MADEIRA, M.Wood); for _, x in { 39, 45, 50.6 } do S(x, Y, 58.5, 0.4, 1.4, 0.8, FERRO, M.Metal) end; for k = 0, 1 do V(X1 - 1, Y, 54 + k * 5, 0.2, 7.5, 0.2, CROMO, M.Metal); V(X1 - 2, Y + 7.4, 53.9 + k * 5, 1.2, 0.2, 0.5, CROMO, M.Metal); V(X1 - 4.6, Y + 0.05, 52.8 + k * 5, 3.6, 0.06, 4, hex("#6f8f94")) end; S(X1 - 4.6, Y, 57, 3.8, 6, 0.2, BRANCO, M.Plaster)
	Moveis.luminaria(I, onde(46, MEZ - 0.6, 59, 0), false); em(o.mod.luzes, 46, 8, 59); em(o.mod.suprimentos, 45, Y + 0.05, 61); ninho(56, Y + 0.05, 60, false)
	-- refeitório: mesas, cozinha
	Moveis.mesaRancho(I, onde(40, Y, 70, 90), 8, r); Moveis.mesaRancho(I, onde(48, Y, 70, 90), 8, r); Moveis.fogao(I, onde(54, Y, 67.2, 0)); Moveis.pia(I, onde(59, Y, 67.4, 0)); Moveis.geladeira(I, onde(53, Y, 76.3, 180), AB, "geladeira"); Moveis.gaveteiro(I, onde(34.4, Y, 76.8, 180), AB, "Armário da cozinha", "cozinha", 4, 3.4, 2, 2, VERDE, M.Metal)
	Moveis.luminaria(I, onde(44, MEZ - 0.6, 71.5, 0), true); em(o.mod.luzes, 44, 8, 71.5); em(o.mod.suprimentos, 44, Y + 0.05, 67); em(o.mod.curas, 58, Y + 0.05, 71); ninho(44, Y + 0.05, 75.6, false)
	-- almoxarifado: estantes cheias, caixas de peça e a jaula de ferramenta
	for k = 0, 2 do Moveis.estante(I, onde(37 + k * 7.6, Y, 89.8, 180), if k == 1 then "latas" else "caixas", r) end; for k = 0, 2 do Moveis.estante(I, onde(39 + k * 7.6, Y, 79.9, 0), "caixas", r) end
	Moveis.gaveteiro(I, onde(59.8, Y, 82, -90), AB, "Armário de ferramentas", "ferramentas", 3, 3.4, 1.8, 5, VERMELHO, M.Metal); Moveis.gaveteiro(I, onde(59.8, Y, 86, -90), AB, "Armário de ferramentas", "ferramentas", 3, 3.4, 1.8, 5, AZUL, M.Metal); for k = 0, 2 do Moveis.papelao(I, onde(45 + k * 4, Y, 84.6, k * 14 - 10), AB, 2.4, 1.6, 1.9, "pecas") end
	Moveis.luminaria(I, onde(46, MEZ - 0.6, 85, 0), true); em(o.mod.luzes, 46, 8, 85); em(o.mod.suprimentos, 41, Y + 0.05, 85); em(o.mod.suprimentos, 57, Y + 0.05, 89); em(o.mod.armas, 56, Y + 0.05, 84)
	-- telhado: parapeito, ar-condicionado, caixa d'água, o posto do vigia
	S(X0, MEZ, GZ0 - 0.4, X1 - X0 + 0.4, 2.4, 0.6, INTERNA, M.Plaster); S(X0, MEZ, GZ1 - 0.2, X1 - X0 + 0.4, 2.4, 0.6, INTERNA, M.Plaster); S(X1 - 0.2, MEZ, GZ0 + 0.2, 0.6, 2.4, GZ1 - GZ0 - 0.4, INTERNA, M.Plaster)
	for k = 0, 2 do S(36 + k * 8, MEZ, 70, 5, 3.2, 4, FERRO_CL, M.Metal); V(36.4 + k * 8, MEZ + 3.2, 70.4, 4.2, 0.2, 3.2, PRETO, M.Metal); for j = 0, 4 do V(36.4 + k * 8 + j * 0.9, MEZ + 0.6, 69.94, 0.5, 2, 0.08, FERRO, M.Metal) end end
	do local TS, TV = pincel(I, CFrame.new(54, MEZ, 84)); TV(0, 0.5, 0, 6, 1, 6, CONCRETO, M.Concrete); cilindro(TS, 0, 3.6, 0, 2.8, 5.2, "y", hex("#4f7f9c"), M.Plastic); cilindro(TV, 0, 6.4, 0, 3, 0.4, "y", hex("#3d6680"), M.Plastic) end
	Moveis.barraca(I, onde(52, MEZ, 58, 90), 1, r); Moveis.sacos(I, onde(44, MEZ, 38.2, 0), 6); Moveis.sacos(I, onde(49, MEZ, 38.2, 0), 4); Moveis.caixote(I, onde(56, MEZ, 39.4, -10), 3.2, 1.7, 2.2, false, AMARELO, AB, "municao"); Moveis.cadeira(I, onde(46.4, MEZ, 43, 180), nil, false)
	em(o.mod.armas, 47, MEZ + 0.05, 41.6); em(o.mod.suprimentos, 38, MEZ + 0.05, 50); em(o.mod.curas, 46, MEZ + 0.05, 58); ninho(38, MEZ + 0.05, 62, false)
end

-- ===================== o ferro-velho =====================
local function ferroVelho(o: Obra)
	local S, V, r, onde, em, ninho, I, AB = o.S, o.V, o.r, o.onde, o.em, o.ninho, o.mod.inclinado, o.mod.abrir
	V(-45, 0, 0, 90, 0.1, 72, hex("#5e4e3e"), M.Ground); for k = 0, 26 do V(r(-43, 36), 0.1, r(2, 66), r(2, 7), 0.03, r(2, 6), if k % 3 == 0 then hex("#2e2824") else hex("#6e5a46"), if k % 3 == 0 then M.SmoothPlastic else M.Ground) end
	-- cerca de chapas de zinco, cada uma de um jeito
	local function chapa(emX: boolean, a: number, fixo: number)
		local h, c = r(6.6, 8.2), ({ ZINCO, ZINCO:Lerp(FERRUGEM, 0.6), AZUL:Lerp(ZINCO, 0.5), FERRUGEM, VERDE:Lerp(ZINCO, 0.4) })[math.floor(r(1, 5.99))]
		if emX then S(a, 0, fixo, 4.5, h, 0.3, c, M.CorrodedMetal); for j = 0, 4 do V(a + 0.4 + j * 0.9, 0, fixo - 0.06, 0.24, h, 0.42, c:Lerp(PRETO, 0.18), M.CorrodedMetal) end else S(fixo, 0, a, 0.3, h, 4.5, c, M.CorrodedMetal); for j = 0, 4 do V(fixo - 0.06, 0, a + 0.4 + j * 0.9, 0.42, h, 0.24, c:Lerp(PRETO, 0.18), M.CorrodedMetal) end end
	end
	for k = 0, 19 do if k < 8 or k > 11 then chapa(true, -45 + k * 4.5, 0.2) end; chapa(true, -45 + k * 4.5, 71.4) end; for k = 0, 15 do chapa(false, 0.5 + k * 4.44, -45); chapa(false, 0.5 + k * 4.44, 44.7) end
	for _, x in { -9.8, 9 } do S(x, 0, 0, 0.8, 13, 0.8, FERRO, M.Metal) end; V(-11, 9.6, 0.1, 22, 3.4, 0.4, hex("#c9a23a"), M.CorrodedMetal); Letras.escrever(o.mod.visual, "FERRO VELHO", 0, 11.3, 0.06, 0.42, 0.1, -1, PRETO)
	Portas.porta(AB, onde(-8.95, 0.1, 0.4, 0), 17.9, 8, "zinco", ZINCO:Lerp(FERRUGEM, 0.4), { dupla = true, aberta = true, nome = "Portão do ferro-velho" })
	-- contêiner-escritório
	local CV = hex("#3f6a8a")
	S(-42, 0, 4, 17, 0.5, 9.4, FERRO, M.Metal); o.parede(true, -42, -25, 4, 0.5, 8, {}, CV, 0.3, M.CorrodedMetal); o.parede(true, -42, -25, 13.1, 0.5, 8, { { -39.6, -33, 2.8, 6 }, { -30.6, -26.6, 0, 7 } }, CV, 0.3, M.CorrodedMetal); for _, x in { -42, -25.3 } do o.parede(false, 4.3, 13.1, x, 0.5, 8, {}, CV, 0.3, M.CorrodedMetal) end; S(-42.2, 8.5, 3.8, 17.4, 0.4, 9.8, CV:Lerp(PRETO, 0.2), M.CorrodedMetal)
	for k = 0, 15 do V(-41.6 + k * 1.05, 0.6, 3.9, 0.4, 7.8, 0.1, CV:Lerp(PRETO, 0.22), M.CorrodedMetal) end; o.janela(true, -39.6, -33, 13.1, 3.3, 6.5, 0.3); Portas.porta(AB, onde(-30.55, 0.5, 13.25, 0), 3.9, 6.95, "ferro", FERRO_CL); V(-37.6, 7, 13.42, 5, 1.2, 0.1, BRANCO, M.Wood); Letras.escrever(o.mod.visual, "ESCRITORIO", -35.1, 7.6, 13.54, 0.09, 0.04, 1, PRETO)
	Moveis.mesa(I, onde(-37, 0.5, 7, 180), 5, 2.6, MADEIRA); Moveis.gaveteiro(I, onde(-38.6, 0.5, 7, 180), AB, "Mesa do dono", "mesa", 1.6, 2.5, 1.9, 3, MADEIRA, M.Wood); Moveis.cadeira(I, onde(-36.6, 0.5, 9.8, 190), PRETO, false); Moveis.cofre(I, onde(-40, 0.5, 11.2, 90), AB); Moveis.refrigerador(I, onde(-31.6, 0.5, 5.8, 0), AB); Moveis.gaveteiro(I, onde(-28, 0.5, 5.5, 0), AB, "Arquivo", "arquivo", 2.2, 4.8, 2, 4, FERRO_CL, M.Metal); em(o.mod.luzes, -34, 7.4, 8.6); em(o.mod.armas, -33.4, 0.55, 11.4); em(o.mod.curas, -34, 0.55, 8.6)
	S(-30.9, 0, 13.4, 4.6, 0.25, 1.6, CONCRETO, M.Concrete)
	-- oficina coberta
	for _, x in { 17, 42.6 } do for _, z in { 5, 23 } do S(x, 0, z, 0.8, 11, 0.8, FERRO, M.Metal) end end; do local T = pincel(I, CFrame.new(30.2, 11.6, 14.4)); for k = 0, 3 do T(-10.5 + k * 7, 0, 0, 6.95, 0.25, 21, if k == 2 then ZINCO:Lerp(FERRUGEM, 0.6) else ZINCO, M.CorrodedMetal, 5, 0, 0) end end
	V(16, 0.1, 4, 28, 0.06, 20.4, hex("#77736a"), M.Concrete); Moveis.bancadaOficina(I, onde(24, 0.16, 3, 0)); Moveis.gaveteiro(I, onde(31, 0.16, 2.6, 0), AB, "Armário de ferramentas", "ferramentas", 2.8, 3.2, 1.8, 5, VERMELHO, M.Metal); Moveis.gaveteiro(I, onde(42.8, 0.16, 9, -90), AB, "Armário de ferramentas", "ferramentas", 2.8, 3.2, 1.8, 5, AZUL, M.Metal); Moveis.estante(I, onde(37.4, 0.16, 2.2, 0), "latas", r)
	o.carro("seda", "aberto", hex("#2f5a8a"), 31, 0.16, 13.4, true, 1, true); Moveis.guincho(I, onde(21, 0.16, 18, 200)); for _, p in { { 41, 14.4 }, { 40.6, 16.8 } } do Moveis.tambor(I, onde(p[1], 0.16, p[2], 0), FERRUGEM) end; Moveis.caixote(I, onde(38, 0.16, 20.6, -90), 3.4, 1.9, 2.4, false, AMARELO, AB, "pecas"); em(o.mod.suprimentos, 27, 0.2, 20); em(o.mod.suprimentos, 40, 0.2, 5); em(o.mod.luzes, 30, 9.6, 14)
	-- pilhas de carros: corredores de um lado
	local ESTADOS, TIPOS, k0 = { "queimado", "batido", "largado", "batido" }, { "seda", "hatch", "picape", "kombi", "taxi" }, 0
	for col = 0, 1 do
		for lin = 0, 4 do
			local x, z = -36.6 + col * 16.4, 22 + lin * 10.6
			for a = 0, (col + lin * 2) % 3 do
				k0 += 1
				o.carro(TIPOS[k0 % 5 + 1], ESTADOS[k0 % 4 + 1], CarroModelo.CORES[k0 % #CarroModelo.CORES + 1], x + r(-0.4, 0.4), 0.1 + a * 5, z + r(-0.3, 0.3), true, if k0 % 2 == 0 then 1 else -1, false)
			end
		end
	end
	-- cubos de carro prensado e a prensa
	local function cubo(x: number, y: number, z: number, g: number) local B, P = pincel(I, onde(x, y, z, g)); local c = CarroModelo.CORES[math.floor(r(1, 8.99))]; B(0, 1.5, 0, 4.4, 3, 3.4, c:Lerp(FERRUGEM, 0.35), M.CorrodedMetal); for _ = 1, 6 do P(r(-1.9, 1.9), r(0.4, 2.6), 1.72 * (if r(0, 1) < 0.5 then -1 else 1), r(0.6, 1.8), r(0.3, 1), 0.2, ({ CROMO, PRETO, c, FERRUGEM })[math.floor(r(1, 4.99))], M.CorrodedMetal, 0, 0, r(-30, 30)) end; P(0, 3.04, 0, 3, 0.12, 1.4, PRETO, nil, 0, r(-20, 20), 0) end
	for k = 0, 2 do cubo(41, 0.1, 46 + k * 4, 90); if k < 2 then cubo(41, 3.1, 48 + k * 4, 90) end end; cubo(17, 0.1, 66.6, 6); cubo(12.2, 0.1, 67, -4); cubo(14.6, 3.1, 66.8, 10)
	do
		S(22, 0.1, 56, 14, 1, 11, FERRO, M.Metal); for _, z in { 56, 66 } do S(22, 1.1, z, 14, 6.4, 1, AMARELO, M.Metal); for k = 0, 6 do V(22.4 + k * 2, 5.6, z - 0.05, 1, 1.4, 1.1, PRETO, M.Metal) end end
		for _, x in { 23, 34 } do for _, z in { 56.2, 66.2 } do S(x, 7.5, z, 1, 6, 0.8, CROMO, M.Metal) end end; S(22, 9.4, 57, 14, 1.6, 9, FERRO, M.Metal); S(22, 13.5, 56, 14, 1.4, 11, AMARELO, M.Metal); for _, x in { 26, 32 } do V(x - 0.7, 11, 61, 1.4, 2.5, 1.4, CROMO, M.Metal) end
		V(24, 1.1, 58, 10, 1, 7, VERMELHO:Lerp(FERRUGEM, 0.4), M.CorrodedMetal); V(26, 2.1, 59.4, 4, 0.5, 4, PRETO, M.Glass); S(37.4, 0.1, 58, 1.4, 4, 2.4, FERRO_CL, M.Metal); for k = 0, 2 do V(37.3, 3.2 - k * 0.6, 58.5 + k * 0.4, 0.1, 0.3, 0.3, if k == 0 then VERMELHO else AMARELO) end
	end
	-- guindaste de esteira com o ímã segurando uma carcaça
	do
		local B, P = pincel(I, onde(12, 0.1, 44, -35))
		for _, l in { -1, 1 } do B(l * 3, 1.2, 0, 1.8, 2.4, 10, PRETO, M.Metal); for k = 0, 4 do cilindro(P, l * 3.92, 1.2, -3.8 + k * 1.9, 0.8, 0.1, "x", FERRO_CL, M.Metal) end end; B(0, 1.8, 0, 4.4, 1.4, 6, FERRO, M.Metal); cilindro(P, 0, 2.8, 0, 2, 0.8, "y", FERRO, M.Metal)
		B(0, 5, -1.4, 6.4, 3.6, 8, AMARELO, M.Metal); B(-1.9, 8.2, 1, 2.6, 3, 3.4, AMARELO, M.Metal); P(-1.9, 8.4, 2.74, 2.2, 2.2, 0.1, VIDRO, M.Glass); P(-3.24, 8.4, 1, 0.1, 2.2, 2.6, VIDRO, M.Glass); for k = 0, 5 do P(-2.6 + k * 1.05, 5, -5.44, 0.5, 2, 0.1, PRETO, M.Metal) end; P(2, 8.4, -4, 0.5, 3.2, 0.5, FERRUGEM, M.CorrodedMetal)
		P(1.4, 14.4, 7.6, 1.2, 1.4, 19, AMARELO, M.Metal, -42, 0, 0); P(1.4, 16.6, 5.6, 0.16, 0.16, 20, PRETO, nil, -48, 0, 0); P(1.4, 16, 14.4, 0.14, 10, 0.14, PRETO); cilindro(P, 1.4, 10.6, 14.4, 2.4, 0.9, "y", FERRO, M.Metal); cilindro(P, 1.4, 11.3, 14.4, 1, 0.7, "y", AMARELO, M.Metal)
		do -- a carcaça: teto grudado no ímã, sem vidro e sem uma roda
			local _, C = pincel(I, onde(12, 0.1, 44, -35) * CFrame.new(1.4, 5.1, 14.4) * CFrame.Angles(rad(5), rad(24), rad(-6))); local cor = VERMELHO:Lerp(FERRUGEM, 0.3)
			C(0, 1.7, 0, 5.8, 1.9, 13, cor, M.CorrodedMetal); C(0, 4.9, -0.8, 5, 0.3, 5.6, cor, M.CorrodedMetal); for _, l in { -1, 1 } do for _, z in { -3.4, -0.8, 1.8 } do C(l * 2.4, 3.7, z, 0.3, 2.2, 0.3, cor, M.CorrodedMetal) end; C(l * 2, 2.1, 6.54, 1, 0.6, 0.1, hex("#e8e2c8"), M.Glass) end
			C(0, 1.2, 6.6, 5.9, 0.6, 0.5, CROMO, M.Metal); C(0, 1.2, -6.6, 5.9, 0.6, 0.5, FERRUGEM, M.CorrodedMetal); C(0, 2.9, 0.4, 4.4, 0.9, 1.2, PRETO); for k, p in { { -1, 4 }, { 1, 4 }, { -1, -4 } } do cilindro(C, p[1] * 2.7, 0.7 - (k % 2) * 0.2, p[2], 1.1, 0.8, "x", PRETO) end
		end
	end
	for k = 0, 3 do Moveis.pneu(I, onde(28, 0.1 + k * 0.9, 30, k * 30), 1.4, 0.85, true); if k < 3 then Moveis.pneu(I, onde(31.4, 0.1 + k * 0.9, 31, k * 20), 1.4, 0.85, true) end end; Moveis.pneu(I, onde(35, 0.1, 30, 20), 1.4, 0.85, true); palete(I, onde(41, 0.1, 30, 0), 2)
	S(37, 0.1, 37, 4, 2.4, 3.6, MADEIRA, M.Wood); do local _, P = pincel(I, CFrame.new(39, 2.5, 38.8)); for _, l in { -1, 1 } do P(l * 1.1, 0.7, 0, 2.8, 0.2, 4.2, VERMELHO, M.Wood, 0, 0, -l * 34) end end; V(38.2, 0.3, 36.94, 1.6, 1.7, 0.1, PRETO) -- casinha do cachorro
	Moveis.papelao(I, onde(24, 0.1, 36, 24), AB, 2.6, 1.8, 2, "pecas"); Moveis.caixote(I, onde(34, 0.1, 50, -60), 3.4, 1.9, 2.4, false, AMARELO, AB, "pecas"); Moveis.papelao(I, onde(-10, 0.1, 5, 160), AB, 2.6, 1.8, 2, "pecas"); Moveis.papelao(I, onde(2, 0.1, 67, 180), AB, 2.6, 1.8, 2, "pecas")
	em(o.mod.suprimentos, -28.4, 0.2, 27.4); em(o.mod.suprimentos, -36, 0.2, 48.8); em(o.mod.suprimentos, -18, 0.2, 59.2); em(o.mod.suprimentos, 31, 0.2, 53); em(o.mod.suprimentos, 6, 0.2, 58); em(o.mod.curas, 38, 0.2, 42)
	ninho(2, 0.2, 30, true); ninho(-9, 0.2, 56, false); ninho(30, 0.2, 42, false)
end

function FabricaModelo.montar(qual: string): Modelo
	local o = FabricaModelo.obra(if qual == "fabrica" then 4177 else 9041)
	if qual == "fabrica" then patio(o); galpao(o); emCima(o); administracao(o) else ferroVelho(o) end
	Portas.limparVaos(o.mod.visual, o.mod.abrir) -- rodapé não passa na frente de porta
	return o.mod
end

return FabricaModelo
