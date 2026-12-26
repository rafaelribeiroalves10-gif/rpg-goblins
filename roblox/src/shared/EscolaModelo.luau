--!strict
-- A escola murada no meio do mapa: onde todo mundo nasce. Em blocos, 1 unidade = 1 stud, origem no meio do terreno
-- (o ponto de nascimento), frente = +Z.
--   Terreno de 150 x 135 com muro de 11 de altura (barra azul, pilares e arame farpado) e UM portão na frente, de
--   18 de largura (as folhas que abrem são do sistema Portao), com o letreiro em cima, guarita e sacos de areia.
--   Prédio de 2 andares no fundo: corredor aberto virado para o pátio, com pilares, e uma escada em cada ponta.
--     térreo: secretaria, enfermaria (remédios) e refeitório;  1º andar: duas salas de aula, laboratório, biblioteca.
--   Pátio: quadra, parquinho, estacionamento com o ônibus escolar, mastro, árvores. O meio (|x| < 20, |z| < 22) fica
--   livre para o acampamento (fogueira, bancada, poço, caixas). Duas torres de vigia nos cantos da frente.
local Types = require(script.Parent.Types)
local Letras = require(script.Parent.Letras)
local Moveis = require(script.Parent.MoveisModelo)
local Portas = require(script.Parent.PortasModelo)

type Caixa = Types.Caixa
export type Modelo = { solido: { Caixa }, visual: { Caixa }, escadas: { Caixa }, loot: { Vector3 }, remedios: { Vector3 }, movel: Moveis.Lista, abrir: Moveis.Abres }

local EscolaModelo = {}

EscolaModelo.X, EscolaModelo.FUNDO, EscolaModelo.FRENTE = 75, -75, 60 -- terreno: x de -75 a 75, z de -75 a 60
EscolaModelo.MURO = 11
EscolaModelo.PORTAO = 18 -- largura do vão, no meio da frente
EscolaModelo.ANDAR = 13

local hex = Color3.fromHex
local M = Enum.Material
local CREME, CREME2, AZUL, AZUL_ESC, BRANCO = hex("#d8caa8"), hex("#c4b592"), hex("#3d6e8f"), hex("#2b4f68"), hex("#e8e4d8")
local PISO, LAJE, CONCRETO, GRAMA, TERRA = hex("#a39c90"), hex("#b5ad9f"), hex("#8d877d"), hex("#6a7340"), hex("#7a6648")
local FERRO, FERRO_CL, MADEIRA, MADEIRA_ESC, VERDE_QUADRO = hex("#3a3d41"), hex("#7d838a"), hex("#8a6238"), hex("#5f4328"), hex("#2f5a45")
local AMARELO, VERMELHO, VIDRO, SACO = hex("#d8a62a"), hex("#a83228"), hex("#7fa3b0"), hex("#8f7f5a")

function EscolaModelo.montar(): Modelo
	local mod: Modelo = { solido = {}, visual = {}, escadas = {}, loot = {}, remedios = {}, movel = {}, abrir = {} }
	local I, AB = mod.movel, mod.abrir -- móveis inclinados e o que abre (portas, gavetas)
	local function onde(x: number, y: number, z: number, graus: number): CFrame return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus), 0) end -- 0 = de frente para +Z
	local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function V(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local X, Z0, Z1, HM = EscolaModelo.X, EscolaModelo.FUNDO, EscolaModelo.FRENTE, EscolaModelo.MURO
	local VAO = EscolaModelo.PORTAO / 2

	-- ===================== chão =====================
	V(-X, 0, Z0, 2 * X, 0.1, Z1 - Z0, PISO, M.Concrete)
	V(-8, 0.1, -36, 16, 0.06, 96, LAJE, M.Concrete) -- caminho do portão ao prédio
	for z = -34, 56, 6 do V(-8, 0.16, z, 16, 0.03, 0.2, CONCRETO) end
	for _, g in { { -74, -46, 45, 14 }, { 24, -46, 50, 12 }, { -74, 34, 40, 25 }, { 10, 26, 14, 14 } } do V(g[1], 0.1, g[2], g[3], 0.1, g[4], GRAMA, M.Grass) end

	-- ===================== muro, arame e portão =====================
	local function muro(x: number, z: number, sx: number, sz: number)
		S(x, 0, z, sx, HM, sz, CREME, M.Plaster)
		local a = 0.08
		V(x - a, 0, z - a, sx + 2 * a, 3, sz + 2 * a, AZUL, M.Plaster) -- barra azul
		V(x - 0.3, HM, z - 0.3, sx + 0.6, 0.5, sz + 0.6, CONCRETO, M.Concrete)
		local emX = sx > sz
		local comp = if emX then sx else sz
		local n = math.max(1, math.floor(comp / 12))
		for i = 0, n do
			local t = i * (comp - 1.6) / n
			local px, pz = if emX then x + t else x - 0.4, if emX then z - 0.4 else z + t
			S(px, 0, pz, if emX then 1.6 else 2.3, HM + 0.9, if emX then 2.3 else 1.6, CREME2, M.Plaster)
			V(px + (if emX then 0.6 else 1), HM + 0.9, pz + (if emX then 1 else 0.6), 0.3, 2.2, 0.3, FERRO, M.Metal) -- haste do arame
		end
		for _, y in { 1.3, 2, 2.7 } do -- fios de arame farpado
			if emX then V(x, HM + y, z + sz / 2, sx, 0.08, 0.08, FERRO_CL, M.Metal) else V(x + sx / 2, HM + y, z, 0.08, 0.08, sz, FERRO_CL, M.Metal) end
		end
	end
	muro(-X, Z0, 2 * X, 1.5)
	muro(-X, Z0 + 1.5, 1.5, Z1 - Z0 - 3); muro(X - 1.5, Z0 + 1.5, 1.5, Z1 - Z0 - 3)
	muro(-X, Z1 - 1.5, X - VAO - 2, 1.5); muro(VAO + 2, Z1 - 1.5, X - VAO - 2, 1.5)
	-- pilares do portão e a viga com o letreiro (lido da rua)
	for _, x in { -VAO - 3, VAO } do
		S(x, 0, Z1 - 2.4, 3, 15, 3.2, AZUL, M.Plaster)
		V(x - 0.2, 15, Z1 - 2.6, 3.4, 0.7, 3.6, BRANCO, M.Concrete)
		V(x + 0.6, 15.7, Z1 - 1.7, 1.8, 1.8, 1.8, hex("#e8d9a0"), M.SmoothPlastic) -- luminária redonda (apagada)
	end
	S(-VAO, 11.4, Z1 - 1.8, 2 * VAO, 3.4, 2, AZUL_ESC, M.Metal)
	Letras.escrever(mod.visual, "ESCOLA", 0, 13.1, Z1 + 0.2, 0.52, 0.2, 1, BRANCO)
	Letras.escrever(mod.visual, "SAIDA", 0, 13.1, Z1 - 1.95, 0.45, 0.15, -1, BRANCO)
	-- avisos pintados em lençóis pendurados no muro da frente, dos dois lados do portão
	for _, a in { { -39, "ABRIGO", 0.85 }, { 41, "SEM MORDIDOS", 0.6 } } :: { { any } } do
		local w = Letras.largura(a[2]) * a[3] + 3
		V(a[1] - w / 2, 4.2, Z1 + 0.42, w, 6.2, 0.1, hex("#d8cfb8"), M.Fabric)
		V(a[1] - w / 2 + 1.4, 3.7, Z1 + 0.42, 2.2, 0.5, 0.1, hex("#d8cfb8"), M.Fabric); V(a[1] + w / 2 - 3, 3.4, Z1 + 0.42, 1.4, 0.8, 0.1, hex("#d8cfb8"), M.Fabric)
		Letras.escrever(mod.visual, a[2], a[1], 7.4, Z1 + 0.52, a[3], 0.05, 1, VERMELHO)
	end
	-- guarita do lado de dentro e a proteção de sacos de areia
	S(13, 0, 46, 8, 0.4, 8, CONCRETO, M.Concrete)
	S(13, 0.4, 46, 8, 3.4, 0.6, CREME, M.Plaster); S(13, 0.4, 53.4, 8, 3.4, 0.6, CREME, M.Plaster); S(20.4, 0.4, 46.6, 0.6, 10, 6.8, CREME, M.Plaster)
	for _, p in { { 13, 46 }, { 13, 53.4 }, { 20.4, 46 }, { 20.4, 53.4 } } do S(p[1], 3.8, p[2], 0.6, 6.6, 0.6, CREME2, M.Plaster) end
	S(12.2, 10.4, 45.2, 9.6, 0.7, 9.6, AZUL_ESC, M.Concrete)
	S(14.5, 0.4, 52, 5, 2.8, 1.4, MADEIRA, M.Wood); V(15.2, 3.2, 52.2, 1.6, 1.2, 0.9, FERRO, M.Metal)
	for _, lado in { -1, 1 } do
		for f = 0, 2 do
			for i = 0, 3 - f do
				local x = lado * (11 + i * 2.6 + f * 1.3) - 1.2
				if lado < 0 then S(x, f * 0.95, 40, 2.4, 0.95, 1.7, if (i + f) % 2 == 0 then SACO else hex("#7f7050"), M.Fabric) end
			end
		end
	end

	-- ===================== prédio =====================
	local A = EscolaModelo.ANDAR
	local BX, BZ, CZ, FZ = 60, -72, -48, -36 -- meia largura; fundo; parede das salas; beira do corredor
	-- parede ao longo de X com vãos {x0, x1, y0, y1} (porta ou janela)
	local function paredeX(x0: number, x1: number, z: number, y0: number, h: number, vaos: { { number } }, c: Color3)
		local x = x0
		for _, v in vaos do
			if v[1] > x then S(x, y0, z, v[1] - x, h, 1, c, M.Plaster) end
			if v[3] > 0 then S(v[1], y0, z, v[2] - v[1], v[3], 1, c, M.Plaster) end
			if v[4] < h then S(v[1], y0 + v[4], z, v[2] - v[1], h - v[4], 1, c, M.Plaster) end
			x = v[2]
		end
		if x < x1 then S(x, y0, z, x1 - x, h, 1, c, M.Plaster) end
	end
	local function janela(x0: number, x1: number, z: number, y0: number, y1: number, quebrada: boolean)
		local m = (x0 + x1) / 2
		for _, x in { x0, m - 0.15, x1 - 0.3 } do V(x, y0, z + 0.3, 0.3, y1 - y0, 0.4, BRANCO, M.Metal) end
		V(x0, y0, z + 0.3, x1 - x0, 0.3, 0.4, BRANCO, M.Metal); V(x0, y1 - 0.3, z + 0.3, x1 - x0, 0.3, 0.4, BRANCO, M.Metal)
		V(x0, y0, z + 0.45, m - x0, y1 - y0, 0.1, VIDRO, M.Glass)
		if not quebrada then V(m, y0, z + 0.45, x1 - m, y1 - y0, 0.1, VIDRO, M.Glass) end
		V(x0 - 0.2, y0 - 0.3, z - 0.2, x1 - x0 + 0.4, 0.3, 1.4, CONCRETO, M.Concrete)
	end
	local DIV = { -60, -44, -22, 0, 22, 44, 60 }
	for andar = 0, 1 do
		local y = if andar == 0 then 0.5 else A + 0.5
		local h = A - 0.5
		-- fundo com duas janelas por sala
		local vf: { { number } } = {}
		for i = 2, 5 do
			for _, d in { 3.5, 12.5 } do
				table.insert(vf, { DIV[i] + d, DIV[i] + d + 6, 4, 9 })
				janela(DIV[i] + d, DIV[i] + d + 6, BZ, y + 4, y + 9, (i + d + andar) % 3 < 1)
			end
		end
		paredeX(-BX, BX, BZ, y, h, vf, CREME)
		-- frente das salas: porta de 5 x 9 e janela alta em cada uma
		local vp: { { number } } = {}
		for i = 2, 5 do
			if not (andar == 0 and i == 5) then table.insert(vp, { DIV[i] + 2.5, DIV[i] + 7.5, 0, 9 }) end -- o refeitório tem uma porta só
			table.insert(vp, { DIV[i] + 11, DIV[i] + 19, 6, 9.5 })
			janela(DIV[i] + 11, DIV[i] + 19, CZ - 1, y + 6, y + 9.5, (i + andar) % 2 == 0)
			if not (andar == 0 and i == 5) then Portas.porta(AB, onde(DIV[i] + 2.55, y, CZ - 0.5, 0), 4.9, 8.95, "madeira", AZUL, { aberta = (i + andar) % 3 == 0 }) end
			if not (andar == 0 and i == 5) then V(DIV[i] + 2, y, CZ, 0.5, 9.5, 0.2, AZUL_ESC); V(DIV[i] + 7.5, y, CZ, 0.5, 9.5, 0.2, AZUL_ESC); V(DIV[i] + 2, y + 9, CZ, 6, 0.5, 0.2, AZUL_ESC) end
		end
		paredeX(DIV[2], DIV[6], CZ - 1, y, h, vp, CREME)
		-- barra azul do corredor
		for i = 2, 5 do V(DIV[i] + (if andar == 0 and i == 5 then 0 else 8), y, CZ, if andar == 0 and i == 5 then 22 else 14, 3.4, 0.08, AZUL, M.Plaster) end
		-- paredes entre as salas e as pontas do prédio
		for i, x in DIV do
			if andar == 0 and i == 5 then continue end -- refeitório: duas salas numa
			local px = if i == 1 then x elseif i == #DIV then x - 1 else x - 0.5
			S(px, y, BZ + 1, 1, h, CZ - BZ - 2 + (if i == 1 or i == #DIV then 1 else 0), CREME2, M.Plaster)
		end
		for _, x in { -BX, BX - 1 } do S(x, y, CZ, 1, 3.4, FZ - CZ, CREME, M.Plaster) end
	end
	-- pisos: térreo, 1º andar (aberto nas escadas) e telhado
	S(-BX - 0.5, 0, BZ - 0.5, 2 * BX + 1, 0.5, FZ - BZ + 1, PISO, M.Concrete)
	S(-44, A, BZ, 88, 0.5, CZ - BZ, LAJE, M.Concrete)
	S(-BX, A, CZ - 1, 2 * BX, 0.5, FZ - CZ + 1.5, LAJE, M.Concrete)
	S(-BX - 1.5, 2 * A, BZ - 1.5, 2 * BX + 3, 0.8, FZ - BZ + 3, LAJE, M.Concrete)
	V(-BX - 1.6, 2 * A + 0.8, FZ + 0.7, 2 * BX + 3.2, 1.4, 0.9, AZUL, M.Plaster); V(-BX - 1.6, 2 * A + 0.8, BZ - 1.6, 2 * BX + 3.2, 1.4, 0.9, AZUL, M.Plaster)
	-- pilares do corredor e o guarda-corpo de cima
	for x = -60, 60, 20 do
		local px = math.clamp(x - 0.8, -BX, BX - 1.6)
		S(px, 0.5, FZ - 1.6, 1.6, A - 0.5, 1.6, BRANCO, M.Plaster); S(px, A + 0.5, FZ - 1.6, 1.6, A - 0.5, 1.6, BRANCO, M.Plaster)
		V(px - 0.05, 0.5, FZ - 1.65, 1.7, 3.4, 1.7, AZUL, M.Plaster)
	end
	S(-BX, A + 0.5, FZ - 0.7, 2 * BX, 3.2, 0.5, CREME, M.Plaster); V(-BX, A + 3.7, FZ - 0.85, 2 * BX, 0.4, 0.8, AZUL_ESC, M.Metal)
	-- escadas em U nas duas pontas: sobe para o fundo, patamar, volta para a frente
	for _, x in { -59, 45 } do
		for i = 0, 6 do
			S(x, 0.5 + (i + 1) * 0.93 - 0.93, CZ - 3 - i * 2, 6.6, 0.93, 2, LAJE, M.Concrete)
			V(x, 0.5 + (i + 1) * 0.93, CZ - 1.3 - i * 2, 6.6, 0.05, 0.3, AMARELO)
			S(x + 7.4, 7 + i * 0.93, CZ - 15 + i * 2, 6.6, 0.93, 2, LAJE, M.Concrete)
		end
		S(x, 6.1, BZ + 1, 14, 0.9, 8, LAJE, M.Concrete)
		S(x + 6.7, 0.5, CZ - 15, 0.6, 5.6, 14, CREME2, M.Plaster) -- muro no meio da escada
		V(x + 0.2, 7.6, BZ + 1.1, 13, 1, 0.1, AZUL_ESC); Letras.escrever(mod.visual, "SALAS", x + 7, 10, BZ + 1.05, 0.4, 0.1, 1, AZUL_ESC)
	end
	-- letreiro e relógio em cima, para o pátio
	S(-24, 2 * A + 0.8, FZ + 0.6, 48, 8.4, 0.9, BRANCO, M.Plaster)
	V(-24.4, 2 * A + 8.8, FZ + 0.4, 48.8, 0.6, 1.3, AZUL_ESC, M.Concrete)
	Letras.escrever(mod.visual, "ESCOLA", -5, 2 * A + 5.2, FZ + 1.5, 1.15, 0.25, 1, AZUL)
	V(14, 2 * A + 2, FZ + 1.5, 6, 6, 0.3, FERRO, M.Metal); V(14.5, 2 * A + 2.5, FZ + 1.75, 5, 5, 0.15, BRANCO)
	V(16.85, 2 * A + 5, FZ + 1.95, 0.3, 2, 0.1, FERRO); V(17, 2 * A + 4.85, FZ + 1.95, 1.5, 0.3, 0.1, FERRO) -- parado às 3
	-- caixas d'água no telhado
	for _, x in { -48, 40 } do S(x, 2 * A + 0.8, -66, 8, 1.4, 8, CONCRETO, M.Concrete); S(x + 0.5, 2 * A + 2.2, -65.5, 7, 6, 7, hex("#3f7fae"), M.SmoothPlastic); V(x + 0.2, 2 * A + 8.2, -65.8, 7.6, 0.7, 7.6, hex("#2f6690")) end

	-- plaquinhas das salas (no corredor, em cima da porta)
	for _, p in { { -39, 0, "SECRETARIA" }, { -17, 0, "ENFERMARIA" }, { 5, 0, "REFEITORIO" }, { -39, 1, "SALA 1" }, { -17, 1, "SALA 2" }, { 5, 1, "LABORATORIO" }, { 27, 1, "BIBLIOTECA" } } :: { { any } } do
		local w = Letras.largura(p[3]) * 0.16 + 0.8
		V(p[1] - w / 2, 10.2 + p[2] * A, CZ + 0.05, w, 1.5, 0.15, AZUL_ESC); Letras.escrever(mod.visual, p[3], p[1], 11 + p[2] * A, CZ + 0.2, 0.16, 0.06, 1, BRANCO)
	end
	local y0, y1 = 0.5, A + 0.5
	local function mesa(x: number, y: number, z: number, w: number, d: number, h: number, c: Color3)
		S(x, y + h - 0.35, z, w, 0.35, d, c, M.Wood)
		for _, dx in { 0.15, w - 0.45 } do for _, dz in { 0.15, d - 0.45 } do V(x + dx, y, z + dz, 0.3, h - 0.35, 0.3, FERRO, M.Metal) end end
	end
	-- secretaria: balcão, arquivos, mesa com computador
	S(-43, y0, -57, 13, 3.6, 1.6, MADEIRA, M.Wood); V(-43.2, y0 + 3.6, -57.2, 13.4, 0.3, 2, MADEIRA_ESC, M.Wood)
	for i = 0, 3 do Moveis.gaveteiro(I, onde(-42.4, y0, -69.8 + i * 2.6, 90), AB, "Arquivo", "arquivo", 2.4, 5, 2, 4, FERRO_CL, M.Metal) end
	Moveis.gaveteiro(I, onde(-28.2, y0, -67.6, 0), AB, "Gaveteiro", "mesa", 1.6, 2.5, 2, 3, MADEIRA_ESC, M.Wood); Moveis.armario(I, onde(-23.4, y0, -66, -90), false, function(a: number, b: number): number return (a + b) / 2 end, AB, nil, "plantao")
	mesa(-33, y0, -69, 6, 3, 3, MADEIRA); V(-31, y0 + 3, -68.4, 2, 1.7, 0.4, FERRO); V(-30.9, y0 + 3.2, -68, 1.8, 1.3, 0.05, hex("#24404a"))
	table.insert(mod.loot, Vector3.new(-30, y0, -62))
	-- enfermaria: três macas, armário de remédios com a cruz
	for i = 0, 2 do
		local z = -70 + i * 6
		S(-8, y0 + 1.6, z, 7, 0.8, 3.2, BRANCO, M.Fabric); V(-8, y0, z + 0.2, 0.3, 1.6, 2.8, FERRO_CL, M.Metal); V(-1.3, y0, z + 0.2, 0.3, 1.6, 2.8, FERRO_CL, M.Metal)
		V(-2.8, y0 + 2.4, z + 0.4, 1.5, 0.4, 2.4, hex("#cfd8da"), M.Fabric)
	end
	V(-7, y0 + 2.42, -64.4, 3, 0.06, 2, hex("#7a2620")) -- mancha
	Moveis.armarioRemedio(I, onde(-20.6, y0, -62.4, 90), AB, "farmacia"); Moveis.caixaSocorros(I, onde(-21.5, y0, -53.4, 90), AB); Moveis.carrinhoRemedio(I, onde(-16.4, y0, -69.4, 0), AB, AZUL)
	table.insert(mod.remedios, Vector3.new(-15, y0, -66)); table.insert(mod.remedios, Vector3.new(-12, y0, -54))
	-- refeitório: mesas compridas com bancos e o balcão da cantina
	for i = 0, 3 do
		local x = 3 + i * 8
		mesa(x, y0, -66, 3.4, 13, 3, hex("#c9d0c4"))
		S(x - 1.7, y0, -66, 1.2, 1.7, 13, AZUL, M.Wood); S(x + 3.9, y0, -66, 1.2, 1.7, 13, AZUL, M.Wood)
	end
	S(37, y0, -70, 1.6, 3.8, 18, CREME2, M.Plaster); V(36.8, y0 + 3.8, -70, 2, 0.3, 18, FERRO_CL, M.Metal)
	S(41, y0, -70, 2.6, 3.4, 5, FERRO_CL, M.Metal); Moveis.geladeira(I, onde(42.1, y0, -61, -90), AB)
	Moveis.papelao(I, onde(41.6, y0, -55.4, -84), AB, 2.6, 1.7, 2, "cozinha"); Moveis.papelao(I, onde(19.6, y0, -51.2, 172), AB, 2.4, 1.6, 1.9, "papelao")
	table.insert(mod.loot, Vector3.new(20.5, y0, -52)); table.insert(mod.loot, Vector3.new(39.8, y0, -55))
	-- duas salas de aula: quadro verde, mesa do professor, carteiras (umas viradas)
	for s = 0, 1 do
		local x = -44 + s * 22
		S(x + 0.5, y1 + 3.4, -66, 0.3, 4.6, 13, VERDE_QUADRO); V(x + 0.45, y1 + 3.2, -66.2, 0.5, 0.25, 13.4, MADEIRA, M.Wood); V(x + 0.45, y1 + 8, -66.2, 0.5, 0.25, 13.4, MADEIRA, M.Wood)
		for i = 0, 3 do V(x + 0.8, y1 + 6.8 - i * 0.8, -64.5, 0.05, 0.18, 5 + (i * 7 + s) % 4, BRANCO) end -- giz
		mesa(x + 3, y1, -62, 2.6, 5, 3, MADEIRA); Moveis.gaveteiro(I, onde(x + 4.3, y1, -58.2, -90), AB, "Mesa do professor", "mesa", 1.5, 2.5, 2, 3, MADEIRA_ESC, M.Wood)
		for f = 0, 2 do
			for c = 0, 3 do
				local cx, cz = x + 8.5 + f * 4.4, -70 + c * 4.6
				if (f * 4 + c + s) % 7 == 3 then
					S(cx, y1, cz, 2.2, 1.6, 2, hex("#c2a06a"), M.Wood); V(cx + 2.2, y1 + 0.5, cz + 0.3, 1.8, 0.2, 0.2, FERRO, M.Metal) -- tombada
				else
					mesa(cx, y1, cz, 1.7, 2.4, 2.5, hex("#c2a06a"))
					V(cx + 2.4, y1 + 1.4, cz + 0.4, 1.4, 0.25, 1.6, AZUL); V(cx + 3.6, y1 + 1.6, cz + 0.4, 0.25, 1.8, 1.6, AZUL)
				end
			end
		end
	end
	table.insert(mod.loot, Vector3.new(-26, y1, -51))
	-- laboratório: bancadas com vidraria colorida
	for i = 0, 1 do
		S(4, y1, -68 + i * 8, 14, 3.3, 3, BRANCO, M.Plaster); V(3.8, y1 + 3.3, -68.2 + i * 8, 14.4, 0.25, 3.4, FERRO)
		for k = 0, 5 do V(5 + k * 2.2, y1 + 3.55, -67 + i * 8 + (k % 2) * 0.9, 0.5, 0.7 + (k % 3) * 0.3, 0.5, ({ hex("#5fae7a"), hex("#c9a23a"), hex("#7a5fae") })[k % 3 + 1], M.Glass) end
	end
	Moveis.caixaSocorros(I, onde(0.5, y1, -55, 90), AB); Moveis.armarioRemedio(I, onde(20.6, y1, -64, -90), AB, "amostras")
	-- biblioteca: estantes cheias e uma mesa de leitura
	for i = 0, 2 do
		local x = 25 + i * 6
		S(x, y1, -71, 1.6, 8, 12, MADEIRA_ESC, M.Wood)
		for p = 0, 3 do
			for k = 0, 7 do V(x - 0.12, y1 + 0.6 + p * 1.9, -70.6 + k * 1.4, 1.84, 1.2 + (k * 3 + p) % 3 * 0.15, 1, ({ VERMELHO, AZUL, AMARELO, hex("#4f7a3a"), CREME })[(k + p + i) % 5 + 1]) end
		end
	end
	mesa(28, y1, -56, 10, 4, 3, MADEIRA); Moveis.papelao(I, onde(42, y1, -51.4, -80), AB, 2.4, 1.6, 2, "papelao")
	table.insert(mod.loot, Vector3.new(41, y1, -60))

	-- ===================== pátio =====================
	-- quadra: piso, linhas, traves e tabelas
	V(-70, 0.1, -26, 44, 0.1, 58, hex("#4f7d63"), M.Concrete); V(-67, 0.2, -23, 38, 0.02, 52, hex("#a85a3c"), M.Concrete)
	local function linha(x: number, z: number, sx: number, sz: number) V(x, 0.22, z, sx, 0.02, sz, BRANCO) end
	linha(-67, -23, 38, 0.4); linha(-67, 28.6, 38, 0.4); linha(-67, -23, 0.4, 52); linha(-29.4, -23, 0.4, 52); linha(-67, 2.8, 38, 0.4)
	for _, k in { { -53, -13 }, { -53, 18.6 } } do linha(k[1], k[2], 10, 0.4) end
	linha(-53, -23, 0.4, 10); linha(-43.4, -23, 0.4, 10); linha(-53, 19, 0.4, 10); linha(-43.4, 19, 0.4, 10)
	linha(-51, 0, 6, 0.4); linha(-51, 5.6, 6, 0.4); linha(-51, 0, 0.4, 6); linha(-45.4, 0, 0.4, 6)
	for _, z in { -24, 29.6 } do
		S(-53, 0, z, 0.4, 7, 0.4, BRANCO, M.Metal); S(-43.4, 0, z, 0.4, 7, 0.4, BRANCO, M.Metal); V(-53, 6.6, z, 10, 0.4, 0.4, BRANCO, M.Metal)
		local d = if z < 0 then 1 else -1
		S(-48.3, 0, z - d * 1.4, 0.6, 12, 0.6, FERRO, M.Metal); V(-51, 10, z - d * 0.6, 6, 4, 0.3, BRANCO); V(-49, 10.6, z - d * 0.6 + d * 0.3, 2, 1.6, 0.05, VERMELHO); V(-49, 10.3, z + d * 0.2, 2, 0.2, 1.6, hex("#c96a2a"), M.Metal)
	end
	-- arquibancada entre a quadra e o muro
	for i = 0, 2 do S(-73.4 + i * 1.1, 0, -20, 1.1, 3 - i, 40, if i % 2 == 0 then AZUL else BRANCO, M.Concrete) end
	-- parquinho: escorregador, balanço, gangorra, caixa de areia
	V(28, 0.1, -30, 42, 0.08, 34, TERRA, M.Sand)
	S(34, 0, -26, 4, 7, 4, VERMELHO, M.Metal); S(33.6, 7, -26.4, 0.4, 2.6, 4.8, AMARELO, M.Metal); S(38, 7, -26.4, 0.4, 2.6, 4.8, AMARELO, M.Metal)
	for i = 0, 6 do S(34.6, 6 - i, -22 + i * 1.5, 2.8, 0.9, 1.6, AMARELO, M.Metal); S(34.4, i, -27.2 - (6 - i) * 0.7, 3.2, 0.9, 0.9, FERRO_CL, M.Metal) end
	for _, x in { 48, 64 } do V(x, 0, -24, 0.5, 9, 0.5, AZUL, M.Metal); V(x, 0, -18, 0.5, 9, 0.5, AZUL, M.Metal); V(x, 8.6, -24, 0.5, 0.5, 6.5, AZUL, M.Metal) end
	V(48, 8.8, -21.2, 16.5, 0.5, 0.5, AZUL, M.Metal)
	for i = 0, 2 do local x = 51 + i * 5; V(x, 2.4, -21, 0.1, 6.4, 0.1, FERRO_CL, M.Metal); V(x + 2, 2.4, -21, 0.1, 6.4, 0.1, FERRO_CL, M.Metal); V(x - 0.1, 2.1, -21.6, 2.3, 0.3, 1.3, if i == 1 then VERMELHO else AMARELO, M.Wood) end
	S(50, 0, -9, 1.2, 2, 1.2, FERRO, M.Metal); S(44, 2, -8.9, 13, 0.4, 1, VERMELHO, M.Wood)
	-- estacionamento: vagas e o ônibus escolar
	V(28, 0.1, 10, 45, 0.08, 46, hex("#4a4744"), M.Asphalt)
	for i = 0, 3 do V(32 + i * 11, 0.2, 34, 0.4, 0.02, 20, BRANCO) end
	do
		local x, z = 57, 12
		S(x, 2, z, 9, 8.4, 28, AMARELO, M.Metal); S(x + 0.6, 2, z + 28, 7.8, 4.2, 5, AMARELO, M.Metal)
		V(x - 0.05, 4.6, z, 9.1, 0.5, 28.05, FERRO); V(x - 0.05, 3.2, z, 9.1, 0.35, 28.05, FERRO)
		for i = 0, 5 do V(x - 0.08, 6.2, z + 1.6 + i * 4.3, 9.16, 2.6, 3.2, hex("#2c3a40"), M.Glass) end
		V(x + 1, 6.2, z + 27.95, 7, 3, 0.15, hex("#2c3a40"), M.Glass); V(x + 1, 6.2, z - 0.1, 7, 2.4, 0.15, hex("#2c3a40"), M.Glass)
		V(x + 0.4, 1.2, z - 0.6, 8.2, 1, 0.6, FERRO, M.Metal); V(x + 0.8, 1.2, z + 33, 7.4, 1.2, 0.6, FERRO, M.Metal)
		V(x + 1.4, 3, z + 33, 1, 1, 0.1, hex("#e8dfc8")); V(x + 6.6, 3, z + 33, 1, 1, 0.1, hex("#e8dfc8"))
		for _, wz in { 4, 21, 28.5 } do for _, wx in { -0.2, 7.9 } do V(x + wx, 0.1, z + wz, 1.3, 3.2, 3.2, hex("#232325"), M.Rubber) end end
		Letras.escrever(mod.visual, "ESCOLAR", x + 4.5, 9.4, z + 28.15, 0.24, 0.08, 1, FERRO)
	end
	-- mastro sem bandeira (só um pano rasgado), bancos e árvores com um resto de verde
	S(-14.4, 0, -31, 2.8, 0.8, 2.8, CONCRETO, M.Concrete); S(-13.2, 0.8, -29.8, 0.4, 20, 0.4, FERRO_CL, M.Metal); V(-12.8, 16.6, -29.7, 3.4, 2.8, 0.12, hex("#4f7a3a"), M.Fabric); V(-9.4, 17.6, -29.7, 1.2, 1.2, 0.12, hex("#4f7a3a"), M.Fabric)
	for _, b in { { -21, -30 }, { 12, -30 }, { -21, 34 }, { 22, 26 } } do S(b[1], 1.4, b[2], 5, 0.4, 1.6, MADEIRA, M.Wood); V(b[1] + 0.4, 0, b[2] + 0.2, 0.5, 1.4, 1.2, CONCRETO, M.Concrete); V(b[1] + 4.1, 0, b[2] + 0.2, 0.5, 1.4, 1.2, CONCRETO, M.Concrete) end
	for i, t in { { -66, 48 }, { -46, 50 }, { -26, 46 }, { -62, -40 }, { -36, -40 }, { 36, -40 }, { 66, -40 }, { 17, 33 } } do
		local alt = 7 + i % 3
		S(t[1] - 0.8, 0, t[2] - 0.8, 1.6, alt, 1.6, MADEIRA_ESC, M.Wood)
		local v = if i % 2 == 0 then hex("#5f7a3a") else hex("#74803f")
		V(t[1] - 3.6, alt - 1, t[2] - 3.6, 7.2, 3.4, 7.2, v, M.Grass); V(t[1] - 2.4, alt + 2.4, t[2] - 2.4, 4.8, 2.4, 4.8, v, M.Grass)
	end

	-- torres de vigia: plataforma de madeira acima do muro, com escada de mão e teto de zinco
	for _, lado in { -1, 1 } do
		local cx, cz = lado * 67, 52
		for _, dx in { -4, 3.2 } do for _, dz in { -4, 3.2 } do S(cx + dx, 0, cz + dz, 0.8, 21, 0.8, MADEIRA_ESC, M.Wood) end end
		S(cx - 4.6, 12, cz - 4.6, 9.2, 0.6, 9.2, MADEIRA, M.WoodPlanks)
		S(cx - 4.6, 12.6, cz + 4.1, 9.2, 3, 0.5, MADEIRA, M.WoodPlanks); S(cx + (if lado < 0 then -4.6 else 4.1), 12.6, cz - 4.6, 0.5, 3, 9.2, MADEIRA, M.WoodPlanks)
		S(cx - 4.6, 12.6, cz - 4.6, 5.6, 3, 0.5, MADEIRA, M.WoodPlanks)
		S(cx - 5.4, 21, cz - 5.4, 10.8, 0.5, 10.8, FERRO_CL, M.DiamondPlate)
		table.insert(mod.escadas, { o = Vector3.new(cx + 1.4, 0, cz - 6.6), s = Vector3.new(2, 14, 2), c = FERRO_CL, mat = M.Metal })
		V(cx - 3.8, 4, cz - 3.9, 7, 0.5, 0.4, MADEIRA, M.Wood); V(cx - 3.8, 8, cz + 3.4, 7, 0.5, 0.4, MADEIRA, M.Wood)
		table.insert(mod.loot, Vector3.new(cx - 2, 12.6, cz))
	end
	return mod
end

-- `p` cai dentro do terreno (ou a `m` studs dele)?
function EscolaModelo.dentro(p: Vector3, m: number): boolean
	return math.abs(p.X) < EscolaModelo.X + m and p.Z > EscolaModelo.FUNDO - m and p.Z < EscolaModelo.FRENTE + m
end

return EscolaModelo
