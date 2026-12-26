--!strict
-- O quartel no fim da RUA DO QUARTEL (mapa da escola). 1 unidade = 1 stud; origem no meio do portão, z cresce para
-- dentro da base (a rua chega por -Z); o sistema Predios gira e põe no lugar (`quadroEm`).
--   Terreno de 200 x 170 cercado de GRADE (mureta, barras, arame farpado), portão de 18 (sistema Portao), um rombo na
--   grade do lado esquerdo e 4 torres de vigia.
--   Esquerda: enfermaria + barraca da saúde, alojamento, rancho (comida e suprimentos), estande de tiro.
--   Direita: heliponto com o helicóptero caído, garagem com as viaturas, arsenal de concreto.
--   Fundo: comando de 2 andares (rádio, mapas, comandante, oficiais) com terraço. Meio: pátio de formatura e blindado.
--   Os móveis e as barracas vêm do MoveisModelo (peças inclinadas, lista `inclinado`); os suportes de arma e as
--   prateleiras de remédio funcionam (sistema Suportes). Loot separado por tipo: armas (leve, longa, pesada, granada), munição, curas, suprimentos e acessórios.
local Types = require(script.Parent.Types)
local Letras = require(script.Parent.Letras)
local RuasModelo = require(script.Parent.RuasModelo)
local Moveis = require(script.Parent.MoveisModelo)
local CarroModelo = require(script.Parent.CarroModelo)
local MetralhadoraModelo = require(script.Parent.MetralhadoraModelo)

type Caixa = Types.Caixa
export type Arma = { pos: Vector3, grupo: string }
-- lugar de pendurar arma. jeito: "pe" (fuzil em pé), "gancho" (pistola) ou "deitada" (cavalete). nasce: já vem com uma
export type Suporte = { cf: CFrame, jeito: string, nasce: boolean }
export type Modelo = {
	solido: { Caixa }, visual: { Caixa }, escadas: { Caixa },
	grade: { Caixa }, -- colisão invisível da grade: segura gente e zumbi, deixa passar tiro e visão
	armas: { Arma }, municao: { Vector3 }, curas: { Vector3 }, suprimentos: { Vector3 }, acessorios: { Vector3 },
	ninhos: { { pos: Vector3, grande: boolean } },
	inclinado: Moveis.Lista, -- peças em qualquer ângulo
	suportes: { Suporte }, remedios: { { cf: CFrame, id: string, nasce: boolean } },
	vagas: { CarroModelo.Vaga }, -- carros largados (nas coordenadas do quartel)
}

local QuartelModelo = {}

QuartelModelo.X, QuartelModelo.FUNDO = 100, 170
QuartelModelo.PORTAO = 18
QuartelModelo.Z = RuasModelo.FIM + 12 -- distância do portão ao centro do mapa
QuartelModelo.ROMBO = { 83, 89 } -- vão na grade da esquerda (z)
-- viaturas que andam: lugar e ângulo da frente (0 = virada para o portão, 90 = para -X)
QuartelModelo.VIATURAS = { { pos = Vector3.new(24, 0, 40), giro = 0 }, { pos = Vector3.new(63, 0, 67), giro = 90 }, { pos = Vector3.new(63, 0, 79.9), giro = 90 } }
QuartelModelo.MOTOS = { { pos = Vector3.new(45.5, 0, 91), giro = 70, cor = "#3f4528", desgaste = 1 }, { pos = Vector3.new(45.5, 0, 95), giro = 78, cor = "#5c6339", desgaste = 2 }, { pos = Vector3.new(17, 0.1, 20), giro = -20, cor = "#3f4528", desgaste = 0 } }
local ALT = 10 -- altura da grade

local hex = Color3.fromHex
local M = Enum.Material
local OLIVA, OLIVA_ESC, OLIVA_CL, CREME, CONCRETO, CONC_ESC = hex("#5c6339"), hex("#3f4528"), hex("#7b8052"), hex("#b8ae8c"), hex("#8d877d"), hex("#635f58")
local FERRO, FERRO_CL, PRETO, BRANCO, AMARELO, VERMELHO = hex("#3a3d41"), hex("#7d838a"), hex("#1c1d1f"), hex("#e2ddcf"), hex("#d8a62a"), hex("#a83228")
local MADEIRA, MADEIRA_ESC, SACO, VIDRO, FERRUGEM = hex("#8a6238"), hex("#5f4328"), hex("#8f7f5a"), hex("#7fa3b0"), hex("#6e4a32")
local ASFALTO, PISO = hex("#3c3936"), hex("#9a9488")

function QuartelModelo.quadro(): (Vector3, number)
	return RuasModelo.ponto(6, 0, QuartelModelo.Z), RuasModelo.giro(6)
end

-- ponto do mapa -> coordenadas do quartel
local function paraDentro(p: Vector3): (number, number)
	local o, g = QuartelModelo.quadro()
	local x, z = p.X - o.X, p.Z - o.Z
	return x * math.cos(g) - z * math.sin(g), x * math.sin(g) + z * math.cos(g)
end

-- a linha de `a` até `b` atravessa a grade? (a visão passa por ela, o corpo não: o zumbi tem que dar a volta)
function QuartelModelo.gradeNoMeio(a: Vector3, b: Vector3): boolean
	local ax, az = paraDentro(a)
	local bx, bz = paraDentro(b)
	local X, F = QuartelModelo.X, QuartelModelo.FUNDO
	if math.max(ax, bx) < -X or math.min(ax, bx) > X or math.max(az, bz) < 0 or math.min(az, bz) > F then return false end
	for _, x in { -X, X } do
		if (ax - x) * (bx - x) < 0 then
			local z = az + (bz - az) * (x - ax) / (bx - ax)
			if z > 0 and z < F and not (x < 0 and z > QuartelModelo.ROMBO[1] + 1.5 and z < QuartelModelo.ROMBO[2] - 1.5) then return true end
		end
	end
	for _, z in { 0, F } do
		if (az - z) * (bz - z) < 0 then
			local x = ax + (bx - ax) * (z - az) / (bz - az)
			if math.abs(x) < X and not (z == 0 and math.abs(x) < 7 and workspace:GetAttribute("PortaoQuartelAberto") == true) then return true end
		end
	end
	return false
end

function QuartelModelo.montar(): Modelo
	local mod: Modelo = { solido = {}, visual = {}, escadas = {}, grade = {}, armas = {}, municao = {}, curas = {}, suprimentos = {}, acessorios = {}, ninhos = {}, inclinado = {}, suportes = {}, remedios = {}, vagas = {} }
	local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function V(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function arma(grupo: string, x: number, y: number, z: number) table.insert(mod.armas, { pos = Vector3.new(x, y, z), grupo = grupo }) end
	local function em(lista: { Vector3 }, x: number, y: number, z: number) table.insert(lista, Vector3.new(x, y, z)) end
	local function ninho(x: number, z: number, y: number, grande: boolean) table.insert(mod.ninhos, { pos = Vector3.new(x, y, z), grande = grande }) end
	local X, F = QuartelModelo.X, QuartelModelo.FUNDO
	local semente = 6161
	local function r(a: number, b: number): number
		semente = (semente * 1103515245 + 12345) % 2147483648
		return a + (b - a) * semente / 2147483648
	end

	local I = mod.inclinado
	-- quadro de um móvel: graus = para onde a frente olha (0 = +Z, 90 = +X, 180 = -Z, -90 = -X)
	local function onde(x: number, y: number, z: number, graus: number): CFrame return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus), 0) end
	local function carro(tipo: string, estado: string, cor: Color3, x: number, y: number, z: number, eixoX: boolean, sentido: number)
		local rc = function(a: number?, b: number?): number return r(a or 0, b or 1) end
		table.insert(mod.vagas, CarroModelo.colocar(mod.solido, mod.visual, CarroModelo.montar(tipo, cor, estado, rc), x, y, z, eixoX, sentido, tipo, estado, cor))
	end

	-- ===================== ferramentas =====================
	-- parede em X ou em Z, com vãos { de, até, y0, y1 }
	local function parede(emX: boolean, a0: number, a1: number, fixo: number, y0: number, h: number, vaos: { { number } }, c: Color3, mat: Enum.Material?, esp: number?)
		local e = esp or 1
		local function P(a: number, y: number, da: number, dy: number)
			if da < 0.05 or dy < 0.05 then return end
			if emX then S(a, y, fixo, da, dy, e, c, mat or M.Plaster) else S(fixo, y, a, e, dy, da, c, mat or M.Plaster) end
		end
		local a = a0
		for _, v in vaos do
			P(a, y0, v[1] - a, h)
			P(v[1], y0, v[2] - v[1], v[3])
			P(v[1], y0 + v[4], v[2] - v[1], h - v[4])
			a = v[2]
		end
		P(a, y0, a1 - a, h)
	end
	-- janela com moldura e grade de ferro
	local function janela(emX: boolean, a0: number, a1: number, fixo: number, y0: number, y1: number)
		local function P(a: number, y: number, da: number, dy: number, esp: number, c: Color3, mat: Enum.Material)
			if emX then V(a, y, fixo + 0.5 - esp / 2, da, dy, esp, c, mat) else V(fixo + 0.5 - esp / 2, y, a, esp, dy, da, c, mat) end
		end
		P(a0, y0, a1 - a0, 0.3, 1.2, CONC_ESC, M.Concrete); P(a0, y1 - 0.2, a1 - a0, 0.2, 0.5, FERRO, M.Metal)
		if r(0, 1) < 0.6 then P(a0, y0 + 0.3, a1 - a0, y1 - y0 - 0.5, 0.1, VIDRO, M.Glass) end
		for k = 1, math.floor((a1 - a0) / 1.2) do P(a0 + k * 1.2 - 0.1, y0 + 0.3, 0.18, y1 - y0 - 0.5, 0.3, FERRO, M.Metal) end
	end
	local function mesa(x: number, y: number, z: number, w: number, d: number, h: number, c: Color3)
		S(x, y + h - 0.35, z, w, 0.35, d, c, M.Wood)
		for _, dx in { 0.15, w - 0.45 } do for _, dz in { 0.15, d - 0.45 } do V(x + dx, y, z + dz, 0.3, h - 0.35, 0.3, FERRO, M.Metal) end end
	end
	-- caixote do exército (com alças, ripas e a faixa)
	local function caixote(x: number, y: number, z: number, w: number, h: number, d: number, faixa: Color3?)
		S(x, y, z, w, h, d, OLIVA, M.Wood)
		V(x - 0.08, y + h - 0.35, z - 0.08, w + 0.16, 0.25, d + 0.16, OLIVA_ESC, M.Wood); V(x - 0.08, y + 0.1, z - 0.08, w + 0.16, 0.25, d + 0.16, OLIVA_ESC, M.Wood)
		V(x + w * 0.4, y + 0.35, z - 0.06, w * 0.2, h - 0.7, d + 0.12, faixa or AMARELO)
	end
	-- sacos de areia empilhados ao longo de X ou Z
	local function sacos(x: number, z: number, comp: number, emX: boolean, fiadas: number)
		if emX then S(x, 0, z, comp, fiadas * 0.9, 1.8, SACO, M.Fabric) else S(x, 0, z, 1.8, fiadas * 0.9, comp, SACO, M.Fabric) end
		for f = 0, fiadas - 1 do
			for a = (f % 2) * 1.1, comp - 2, 2.2 do
				local c = SACO:Lerp(if (f + math.floor(a)) % 2 == 0 then BRANCO else MADEIRA_ESC, 0.16)
				if emX then V(x + a, f * 0.9 + 0.06, z - 0.12, 2.05, 0.8, 2.04, c, M.Fabric) else V(x - 0.12, f * 0.9 + 0.06, z + a, 2.04, 0.8, 2.05, c, M.Fabric) end
			end
		end
	end
	-- prédio de um andar: vãos por lado (frente = z0, fundo = z1, esq = x0, dir = x1)
	local function casa(x0: number, z0: number, x1: number, z1: number, h: number, v: { [string]: { { number } } }, c: Color3)
		S(x0 - 0.4, 0, z0 - 0.4, x1 - x0 + 0.8, 0.5, z1 - z0 + 0.8, PISO, M.Concrete)
		parede(true, x0, x1, z0, 0.5, h - 0.5, v.frente or {}, c); parede(true, x0, x1, z1 - 1, 0.5, h - 0.5, v.fundo or {}, c)
		parede(false, z0 + 1, z1 - 1, x0, 0.5, h - 0.5, v.esq or {}, c); parede(false, z0 + 1, z1 - 1, x1 - 1, 0.5, h - 0.5, v.dir or {}, c)
		for lado, lista in v do
			for _, q in lista do
				if q[3] <= 0 then continue end
				if lado == "frente" or lado == "fundo" then janela(true, q[1], q[2], if lado == "frente" then z0 else z1 - 1, 0.5 + q[3], 0.5 + q[4]) else janela(false, q[1], q[2], if lado == "esq" then x0 else x1 - 1, 0.5 + q[3], 0.5 + q[4]) end
			end
		end
		S(x0 - 1.2, h, z0 - 1.2, x1 - x0 + 2.4, 0.8, z1 - z0 + 2.4, CONC_ESC, M.Concrete)
		V(x0 - 1.3, h - 0.5, z0 - 1.3, x1 - x0 + 2.6, 0.7, 0.3, OLIVA, M.Metal); V(x0 - 1.3, h - 0.5, z1 + 1, x1 - x0 + 2.6, 0.7, 0.3, OLIVA, M.Metal)
		V(x0 - 1.3, h - 0.5, z0 - 1.3, 0.3, 0.7, z1 - z0 + 2.6, OLIVA, M.Metal); V(x1 + 1, h - 0.5, z0 - 1.3, 0.3, 0.7, z1 - z0 + 2.6, OLIVA, M.Metal)
		-- barra verde embaixo, dos lados sem porta
		V(x0 - 0.08, 0.5, z0 - 0.08, x1 - x0 + 0.16, 3, 0.1, OLIVA, M.Plaster); V(x0 - 0.08, 0.5, z1 - 0.02, x1 - x0 + 0.16, 3, 0.1, OLIVA, M.Plaster)
	end
	-- placa na parede da direita de um prédio (lida de +X) feita de letras em Z não existe: usa uma bandeirola em X
	local function placa(txt: string, cx: number, y: number, z: number, px: number, cor: Color3)
		local w = Letras.largura(txt) * px + px * 4
		for _, x in { cx - w / 2 + 0.2, cx + w / 2 - 0.5 } do S(x, 0, z, 0.35, y + px * 4, 0.35, FERRO, M.Metal) end
		V(cx - w / 2, y - px * 4, z - 0.1, w, px * 8, 0.55, cor, M.Metal)
		Letras.escrever(mod.visual, txt, cx, y, z - 0.18, px, 0.08, -1, BRANCO); Letras.escrever(mod.visual, txt, cx, y, z + 0.52, px, 0.08, 1, BRANCO)
	end

	-- ===================== chão =====================
	V(-X, 0, 0, 2 * X, 0.1, F, hex("#7d7460"), M.Ground)
	V(-9, 0, -12, 18, 0.12, 70, ASFALTO, M.Asphalt); V(-0.25, 0.12, -10, 0.5, 0.03, 66, AMARELO)
	V(-36, 0, 58, 72, 0.14, 62, PISO, M.Concrete)
	for _, x in { -46, 38 } do V(x, 0.1, 10, 8, 0.03, 144, hex("#8c826c"), M.Pebble) end -- caminhos na frente dos prédios
	for _, z in { 48, 121 } do V(-46, 0.12, z, 92, 0.03, 8, hex("#8c826c"), M.Pebble) end
	for _ = 1, 26 do local q = r(1.5, 4); V(r(-96, 92), 0.1, r(4, 162), q, 0.05, q * r(0.6, 1.2), if r(0, 1) < 0.6 then hex("#6a7040") else hex("#5f5646"), M.Grass) end

	-- ===================== grade =====================
	do
		local function trecho(emX: boolean, a0: number, a1: number, fixo: number)
			local comp = a1 - a0
			local function P(L: boolean, a: number, y: number, da: number, dy: number, esp: number, c: Color3, mat: Enum.Material)
				local x, z, sx, sz = a, fixo - esp / 2, da, esp
				if not emX then x, z, sx, sz = z, x, sz, sx end
				if L then S(x, y, z, sx, dy, sz, c, mat) else V(x, y, z, sx, dy, sz, c, mat) end
			end
			P(true, a0, 0, comp, 1.6, 1.2, CONCRETO, M.Concrete); P(false, a0, 1.6, comp, 0.2, 1.4, CONC_ESC, M.Concrete)
			table.insert(mod.grade, if emX then { o = Vector3.new(a0, 1.6, fixo - 0.25), s = Vector3.new(comp, ALT + 1, 0.5), c = FERRO } else { o = Vector3.new(fixo - 0.25, 1.6, a0), s = Vector3.new(0.5, ALT + 1, comp), c = FERRO })
			for _, y in { 2.2, 5.8, ALT - 0.4 } do P(false, a0, y, comp, 0.3, 0.3, OLIVA_ESC, M.Metal) end
			local n = math.max(1, math.floor(comp / 1.7))
			for k = 1, n - 1 do P(false, a0 + k * comp / n - 0.09, 1.8, 0.18, ALT - 1.6, 0.18, OLIVA, M.Metal) end
			local m = math.max(1, math.floor(comp / 12 + 0.5))
			for k = 0, m do
				local a = a0 + math.clamp(k * comp / m - 0.35, 0, comp - 0.7)
				P(true, a, 0, 0.7, ALT + 0.6, 0.8, OLIVA_ESC, M.Metal); P(false, a + 0.2, ALT + 0.6, 0.3, 1.8, 0.3, FERRO, M.Metal)
			end
			for _, y in { 0.8, 1.4, 2 } do P(false, a0, ALT + y, comp, 0.09, 0.09, FERRO_CL, M.Metal) end
			for k = 0, math.floor(comp / 3) - 1 do P(false, a0 + k * 3 + 1, ALT + 0.5, 0.12, 1.7, 1.5, FERRO_CL, M.Metal) end -- voltas da concertina
		end
		local v = QuartelModelo.PORTAO / 2 + 2.4
		trecho(true, -X, -v, 0); trecho(true, v, X, 0); trecho(true, -X, X, F)
		trecho(false, 0, F, X); trecho(false, 0, QuartelModelo.ROMBO[1], -X); trecho(false, QuartelModelo.ROMBO[2], F, -X)
		-- o rombo: pedaço de grade arrancado, caído do lado de fora
		local rz = QuartelModelo.ROMBO[1]
		V(-X - 7, 0.15, rz - 1, 6.5, 0.25, 0.3, OLIVA_ESC, M.Metal); V(-X - 7, 0.15, rz + 5, 6.5, 0.25, 0.3, OLIVA_ESC, M.Metal)
		for k = 0, 4 do V(-X - 6.6 + k * 1.4, 0.2, rz - 1, 0.18, 0.18, 6.3, OLIVA, M.Metal) end
		V(-X - 0.2, 0, rz + 0.6, 0.4, 0.7, 1.4, CONCRETO, M.Concrete)
		-- avisos na grade, para quem chega
		for _, x in { -70, -36, 32, 66 } do
			V(x - 0.4, 3.4, -0.65, 9.4, 3.6, 0.3, BRANCO, M.Metal); V(x - 0.4, 6.2, -0.72, 9.4, 0.8, 0.2, VERMELHO)
			Letras.escrever(mod.visual, "AREA", x + 4.3, 5.3, -0.7, 0.18, 0.06, -1, PRETO); Letras.escrever(mod.visual, "MILITAR", x + 4.3, 4.1, -0.7, 0.18, 0.06, -1, PRETO)
		end
	end

	-- ===================== entrada =====================
	do
		for _, x in { -12.4, 9 } do
			S(x, 0, -1.8, 3.4, 15, 3.6, OLIVA, M.Plaster); V(x - 0.2, 15, -2, 3.8, 0.7, 4, CREME, M.Concrete); V(x - 0.06, 3, -1.86, 3.52, 0.6, 3.72, AMARELO)
			V(x + 0.9, 15.7, -0.8, 1.6, 1.2, 1.6, hex("#e8d9a0"), M.SmoothPlastic)
		end
		S(-9, 12, -1.1, 18, 3.6, 2, OLIVA_ESC, M.Metal)
		Letras.escrever(mod.visual, "QUARTEL", 0, 13.8, -1.2, 0.45, 0.14, -1, AMARELO); Letras.escrever(mod.visual, "SAIDA", 0, 13.8, 1.04, 0.4, 0.14, 1, BRANCO)
		-- guarita
		S(13, 0, 5, 9, 0.5, 9, CONCRETO, M.Concrete)
		parede(true, 13, 22, 5, 0.5, 9, { { 14.5, 20.5, 3.4, 7.4 } }, CREME); parede(true, 13, 22, 13, 0.5, 9, { { 15, 20, 0, 7.6 } }, CREME)
		parede(false, 6, 13, 13, 0.5, 9, { { 7, 12, 3.4, 7.4 } }, CREME); parede(false, 6, 13, 21, 0.5, 9, {}, CREME)
		S(12, 9.5, 4, 11, 0.7, 11, OLIVA_ESC, M.Concrete); V(14.5, 3.9, 5.4, 6, 4, 0.12, VIDRO, M.Glass)
		mesa(14.2, 0.5, 6.2, 6.4, 2, 3, MADEIRA); V(18, 3.5, 6.6, 1.6, 1.3, 1, FERRO); V(15, 3.5, 6.8, 1, 0.6, 0.6, OLIVA_ESC) -- monitor e telefone
		arma("leve", 16.6, 3.55, 7.2); em(mod.municao, 19.5, 0.5, 10.5)
		-- cancela quebrada, barreiras em zigue-zague e ninho de metralhadora
		S(10, 0, 16, 1.4, 3.4, 1.4, AMARELO, M.Metal); for k = 0, 4 do V(-8 + k * 3.4, 3 - k * 0.12, 16.5, 3.4, 0.45, 0.4, if k % 2 == 0 then VERMELHO else BRANCO, M.Metal) end
		for _, b in { { -9, 24 }, { 2, 32 }, { -9, -8 } } do
			S(b[1], 0, b[2], 7, 1.2, 2, CONCRETO, M.Concrete); S(b[1], 1.2, b[2] + 0.5, 7, 2, 1, CONCRETO, M.Concrete)
			for k = 0, 2 do V(b[1] + 0.5 + k * 2.2, 1.7, b[2] + 0.42, 1.2, 0.9, 1.16, if k % 2 == 0 then AMARELO else VERMELHO) end
		end
		sacos(-24, 6, 9, true, 4); sacos(-24, 7.8, 6, false, 4); sacos(-16.8, 7.8, 6, false, 3)
		do -- a metralhadora do jogo em cima dos sacos, apontada para a rua
			local _, V2 = Moveis.pincel(I, onde(-19.8, 3.6, 7, 180) * CFrame.Angles(math.rad(-3), 0, 0))
			for _, c in MetralhadoraModelo.noChao() do V2(c.o.X + c.s.X / 2, c.o.Y + c.s.Y / 2, c.o.Z + c.s.Z / 2, c.s.X, c.s.Y, c.s.Z, c.c, c.mat) end
		end
		Moveis.caixote(I, onde(-21.7, 0, 15.5, 0), 2.6, 1.45, 1.8, false, AMARELO); Moveis.caixote(I, onde(-18, 0, 15.6, 12), 2.6, 1.3, 1.6, true, AMARELO); Moveis.cadeira(I, onde(17.6, 0.5, 10.2, 200))
		; em(mod.municao, -18.5, 0.12, 11); arma("granada", -21.7, 1.65, 15.5)
	end

	-- ===================== torres de vigia =====================
	for n, t in { { -98, 2 }, { 90, 2 }, { -98, 160 }, { 90, 160 } } do
		local x, z = t[1], t[2]
		for _, dx in { 0, 7.2 } do for _, dz in { 0, 7.2 } do S(x + dx, 0, z + dz, 0.8, 25, 0.8, OLIVA_ESC, M.Metal) end end
		for _, y in { 5, 10.5 } do
			for _, d in { 0.2, 7.4 } do V(x, y, z + d, 8, 0.4, 0.4, OLIVA_ESC, M.Metal); V(x + d, y, z, 0.4, 0.4, 8, OLIVA_ESC, M.Metal) end
		end
		local dentro = if x < 0 then 1 else -1
		-- piso com o buraco da escada no canto de dentro
		local bx = if dentro > 0 then x + 5.5 else x
		S(if dentro > 0 then x else x + 2.5, 16, z, 5.5, 0.6, 8, MADEIRA, M.WoodPlanks); S(bx, 16, z + 2.5, 2.5, 0.6, 5.5, MADEIRA, M.WoodPlanks)
		table.insert(mod.escadas, { o = Vector3.new(if dentro > 0 then x + 6 else x, 0, z + 0.2), s = Vector3.new(2, 18, 2), c = FERRO, mat = M.Metal })
		for _, d in { 0, 7.6 } do S(x, 16.6, z + d, 8, 3, 0.4, OLIVA, M.Metal); S(x + d, 16.6, z, 0.4, 3, 8, OLIVA, M.Metal) end
		for k = 0, 2 do V(x - 1 + k * 0.9, 24.6 + k * 0.7, z - 1 + k * 0.9, 10 - k * 1.8, 0.7, 10 - k * 1.8, OLIVA_ESC, M.CorrodedMetal) end
		V(x + 3.2, 20, if z < 50 then z - 0.8 else z + 7.4, 1.8, 1.8, 1.4, FERRO, M.Metal); V(x + 3.4, 20.2, if z < 50 then z - 0.95 else z + 8.7, 1.4, 1.4, 0.2, hex("#e8dfc0"), M.Glass) -- holofote
		if n == 1 or n == 4 then em(mod.municao, x + (if dentro > 0 then 2 else 5.5), 16.65, z + 5.5) end
		if n == 2 then arma("longa", x + 5, 16.65, z + 4) end
		if n == 3 then em(mod.suprimentos, x + 2, 16.65, z + 5) end
	end

	-- ===================== enfermaria e barraca =====================
	do
		local x0, z0, x1, z1 = -92, 14, -50, 42
		casa(x0, z0, x1, z1, 11, { dir = { { 18, 22, 3.5, 7.5 }, { 25, 31, 0, 8.5 }, { 34, 38, 3.5, 7.5 } }, frente = { { -86, -80, 3.5, 7.5 }, { -72, -66, 3.5, 7.5 }, { -60, -54, 3.5, 7.5 } }, fundo = { { -84, -78, 3.5, 7.5 }, { -66, -60, 3.5, 7.5 } } }, BRANCO)
		-- cruz grande no telhado e nas duas paredes
		for _, z in { z0 - 0.15, z1 + 0.02 } do V(-78, 4, z, 4, 1.3, 0.13, VERMELHO); V(-76.65, 2.65, z, 1.3, 4, 0.13, VERMELHO) end
		V(-76, 11.8, 26, 12, 0.1, 4, VERMELHO); V(-72, 11.8, 22, 4, 0.12, 12, VERMELHO)
		placa("ENFERMARIA", -50, 14, 13.4, 0.26, VERMELHO)
		local y = 0.5
		for k = 0, 6 do -- quatro camas na parede da frente, três na do fundo, cada uma com soro e criado-mudo
			local atras = k > 3
			local x, z = -87.4 + (k % 4) * 8.3, if atras then 36.9 else 19.1
			local g = if atras then 180 else 0
			Moveis.camaHospital(I, onde(x, y, z, g), k % 3 == 1)
			if k % 2 == 0 then Moveis.soro(I, onde(x + 2.6, y, if atras then z + 1 else z - 1, g)) end
			Moveis.criado(I, onde(x + 4.1, y, if atras then 40 else 16, g), k % 2 == 1)
			-- cortina recolhida em pregas no trilho
			local _, V2 = Moveis.pincel(I, onde(x + 5.8, y, if atras then 41 else 15, g))
			V2(0, 8.3, 3.9, 0.12, 0.12, 7.8, FERRO_CL, M.Metal); V2(0, 9.4, 7.7, 0.1, 2.2, 0.1, FERRO_CL, M.Metal)
			for p = 0, 4 do V2(if p % 2 == 0 then 0.14 else -0.14, 4.7, 0.35 + p * 0.42, 0.1, 7, 0.55, hex("#9fb8b0"):Lerp(BRANCO, (p % 2) * 0.25), M.Fabric, 0, if p % 2 == 0 then 34 else -34, 0) end
		end
		-- armários de remédio: as prateleiras funcionam (pegar e guardar)
		local tipos = { "bandagem", "bandagem", "remedio", "antibiotico", "kit", "soro", "bandagem", "remedio", "remedio", "antibiotico", "kit", "kit" }
		local n = 0
		for _, q in { onde(-90.1, y, 28, 90), onde(-55, y, 40.1, 180) } do
			Moveis.armarioRemedio(I, q)
			for _, cf in Moveis.vagasRemedio(q) do n += 1; table.insert(mod.remedios, { cf = cf, id = tipos[n], nasce = tipos[n] ~= "soro" and n % 4 ~= 0 }) end
		end
		-- sala de cirurgia improvisada no meio: mesa, foco de luz com braço, instrumentos, biombo
		do
			local S2, V2 = Moveis.pincel(I, onde(-71, y, 28, 90))
			Moveis.cilindro(V2, 0, 1.2, 0, 0.45, 2.2, "y", FERRO_CL, M.Metal); V2(0, 0.12, 0, 2, 0.24, 3, FERRO, M.Metal); S2(0, 2.6, 0, 2.6, 0.4, 6.6, FERRO_CL, M.Metal); V2(0, 2.95, 0, 2.5, 0.3, 6.4, hex("#8fb0a8"), M.Fabric); V2(0, 3.2, -2.5, 1.6, 0.3, 1, BRANCO, M.Fabric, 0, 6, 0); V2(0.2, 3.12, 0.7, 1.5, 0.03, 2, hex("#6e2620"), nil, 0, 15, 0); V2(1.34, 2.1, 1, 0.06, 1.6, 2.4, hex("#8fb0a8"), M.Fabric, 0, 0, 5)
			V2(0, 9.9, 0, 0.3, 1.4, 0.3, FERRO_CL, M.Metal); V2(0.9, 9, 0, 2, 0.2, 0.2, FERRO_CL, M.Metal, 0, 0, -18); V2(1.7, 8.2, 0, 0.2, 1.4, 0.2, FERRO_CL, M.Metal); Moveis.cilindro(V2, 1.4, 7.5, 0, 1.4, 0.4, "y", BRANCO, M.Metal); for p = 0, 4 do V2(1.4 + math.cos(p * 1.257) * 0.8, 7.27, math.sin(p * 1.257) * 0.8, 0.5, 0.1, 0.5, hex("#fff2cf"), M.Neon) end
		end
		Moveis.mesaInstrumentos(I, onde(-63.5, y, 28, 90))
		-- mesa do médico, extintor, cartaz, luzes, pegadas
		Moveis.mesa(I, onde(-55, y, 17.2, 0), 5, 2.6, BRANCO); Moveis.cadeira(I, onde(-55.4, y, 20.2, 170), BRANCO); Moveis.extintor(I, onde(-51, y, 24, -90)); Moveis.mural(I, onde(-91, y, 36.4, 90), r)
		do
			local _, V2 = Moveis.pincel(I, onde(-55, y + 2.95, 17.2, 0))
			V2(-1.4, 0.06, 0, 1.2, 0.1, 1.5, BRANCO, nil, 0, 12, 0); V2(0, 0.05, 0.2, 1.1, 0.06, 1.4, hex("#d8c88a"), nil, 0, -9, 0); Moveis.cilindro(V2, 1.8, 0.3, -0.5, 0.25, 0.6, "y", VERMELHO, M.Metal); V2(1, 0.12, 0.4, 0.9, 0.16, 0.3, PRETO, nil, 0, 30, 0)
			local _, V3 = Moveis.pincel(I, onde(-60, y, 27, 0))
			for _ = 1, 9 do V3(r(-26, 8), 0.03, r(-3, 4), r(0.5, 1.8), 0.04, r(0.4, 1.4), if r(0, 1) < 0.6 then hex("#6e2620") else BRANCO, nil, 0, r(0, 90), 0) end
		end
		for k, x in { -83, -71, -57 } do for _, z in { 20, 36 } do if k ~= 2 or z == 20 then Moveis.luminaria(I, onde(x, 11, z, 0), (k + z) % 2 == 0) end end end
		Moveis.porta(I, onde(-50, y, 31.1, 0), 5.6, 8.4, 12, hex("#c9cfc8"))
		em(mod.curas, -84, y, 28.6); em(mod.curas, -59, y, 23.6)
		ninho(-80, 26, y, false)
		-- barraca da saúde, com a entrada virada para o portão
		Moveis.barracaSaude(I, onde(-27, 0.05, 30, 180), r)
		Moveis.caixote(I, onde(-20.6, 0.1, 30, -80), 3, 1.9, 2.2, true, VERMELHO); Moveis.caixote(I, onde(-37.6, 0, 17, 6), 3, 1.9, 2.2, false, VERMELHO)
		em(mod.curas, -28, 0.2, 28); em(mod.curas, -24.5, 0.2, 34); ninho(-28, 23.5, 0.2, false)
	end

	-- ===================== alojamento =====================
	do
		local x0, z0, x1, z1 = -92, 54, -50, 80
		casa(x0, z0, x1, z1, 11, { dir = { { 57, 61, 3.5, 7.5 }, { 64, 70, 0, 8.5 }, { 73, 77, 3.5, 7.5 } }, frente = { { -86, -80, 4.5, 8 }, { -74, -68, 4.5, 8 }, { -62, -56, 4.5, 8 } }, fundo = { { -86, -80, 4.5, 8 }, { -74, -68, 4.5, 8 }, { -62, -56, 4.5, 8 } } }, CREME)
		placa("ALOJAMENTO", -50, 14, 53.4, 0.26, OLIVA)
		local y = 0.5
		for k = 0, 4 do
			local x = -88.4 + k * 8
			Moveis.beliche(I, onde(x, y, 59.1, 0), ({ 1, 2, 3, 1, 2 })[k + 1], ({ 2, 1, 1, 3, 1 })[k + 1], r)
			if k < 4 then Moveis.armario(I, onde(x + 4.1, y, 56, 0), k % 3 == 1, r) end
			local xb = -85.2 + k * 8
			Moveis.beliche(I, onde(xb, y, 74.9, 180), ({ 2, 1, 1, 3, 1 })[k + 1], ({ 1, 1, 2, 1, 2 })[k + 1], r)
			Moveis.armario(I, onde(xb - 4.05, y, 78, 180), k == 2, r)
			if k == 0 or k == 3 then Moveis.bau(I, onde(x, y, 64, 0), k == 3) end
			if k == 0 or k == 4 then Moveis.bau(I, onde(xb, y, 70, 180), k == 0) end
		end
		-- mesinha do baralho no corredor, tapete, varal de roupa, mural e luzes
		Moveis.mesa(I, onde(-75.5, y, 67, 0), 3.6, 2.2, MADEIRA); Moveis.cadeira(I, onde(-78.6, y, 67.2, 80)); Moveis.cadeira(I, onde(-71.6, y, 67.6, -40), nil, true)
		do
			local _, V2 = Moveis.pincel(I, onde(-75.5, y, 67, 0))
			for p = 0, 7 do V2(-1.2 + (p % 4) * 0.7, 2.98, -0.5 + math.floor(p / 4) * 0.8, 0.34, 0.03, 0.5, if p % 3 == 0 then VERMELHO else BRANCO, nil, 0, p * 23, 0) end
			Moveis.cilindro(V2, 1.4, 3.3, 0.6, 0.16, 0.7, "y", hex("#5a3a1a"), M.Glass); Moveis.cilindro(V2, 0.9, 3.12, 0.7, 0.18, 0.3, "y", FERRO_CL, M.Metal); V2(0, 0.03, 0, 9, 0.05, 3.6, hex("#5b4a38"), M.Fabric, 0, 3, 0)
			local _, V3 = Moveis.pincel(I, onde(-66, y, 67, 0))
			V3(0, 9.6, 0, 0.06, 0.06, 24, BRANCO); for p = 0, 5 do V3(0, 8.75, -8 + p * 3.1, 0.1, 1.7, 1.5, ({ OLIVA_CL, BRANCO, OLIVA })[p % 3 + 1], M.Fabric, 0, 0, p * 3 - 7); V3(0, 9.5, -8 + p * 3.1, 0.16, 0.3, 0.12, MADEIRA, M.Wood) end
			V3(3, 0.03, 0.4, 5, 0.04, 2.4, hex("#6e2620"), nil, 0, 12, 0); V3(6.5, 0.03, 0.2, 2.4, 0.04, 0.9, hex("#6e2620"), nil, 0, -10, 0)
		end
		Moveis.mural(I, onde(-91, y, 67, 90), r); Moveis.extintor(I, onde(-51, y, 62.4, -90))
		for k, x in { -84, -71, -58 } do Moveis.luminaria(I, onde(x, 11, 67, 90), k ~= 2) end; for _, x in { -78, -62 } do Moveis.ventilador(I, onde(x, 11, 63, 0)) end
		Moveis.porta(I, onde(-50, y, 70.1, 0), 5.6, 8.4, 20, OLIVA)
		arma("leve", -76.6, y + 2.98, 66.4); em(mod.suprimentos, -84, y, 67.4); em(mod.municao, -55, y, 68.4); em(mod.suprimentos, -64, y, 65.5)
		ninho(-68, 66, y, true)
	end

	-- ===================== rancho e suprimentos =====================
	do
		local x0, z0, x1, z1 = -92, 92, -50, 120
		casa(x0, z0, x1, z1, 12, { dir = { { 95, 99, 3.5, 7.5 }, { 103, 110, 0, 9 }, { 113, 117, 3.5, 7.5 } }, frente = { { -84, -76, 5, 8.5 }, { -66, -58, 5, 8.5 } }, fundo = { { -66, -58, 5, 8.5 } } }, CREME)
		placa("RANCHO", -50, 15, 91.4, 0.28, OLIVA)
		local y = 0.5
		parede(false, 93, 119, -74, y, 11.5, { { 103, 109, 0, 8.5 } }, CREME) -- separa o depósito
		for k, z in { 98, 114.4 } do Moveis.mesaRancho(I, onde(-58.8, y, z, if k == 1 then 0 else 2), 13, r) end
		-- cozinha encostada na divisória
		Moveis.fogao(I, onde(-71.6, y, 97.4, 90)); Moveis.geladeira(I, onde(-71.6, y, 101.6, 90)); Moveis.pia(I, onde(-71.7, y, 112.4, 90)); Moveis.sacos(I, onde(-71.2, y, 117, 90), 2)
		do
			local _, V2 = Moveis.pincel(I, onde(-73, y, 112.4, 90)) -- prateleira de panelas e a lousa do cardápio
			V2(0, 6, 0.7, 5, 0.14, 1.2, MADEIRA, M.Wood); for p = 0, 3 do Moveis.cilindro(V2, -1.8 + p * 1.2, 6.45, 0.7, 0.42, 0.7, "y", if p % 2 == 0 then FERRO_CL else VERMELHO, M.Metal); V2(-1.8 + p * 1.2, 5.3, 1, 0.12, 1.2, 0.1, FERRO_CL, M.Metal, 0, 0, p * 4 - 6) end
			local q3 = onde(-62, y, 119, 180)
			local _, V3 = Moveis.pincel(I, q3)
			V3(-3, 6.4, 0.1, 7, 4, 0.14, hex("#2f3f36")); for _, yy in { 4.35, 8.45 } do V3(-3, yy, 0.14, 7.3, 0.2, 0.24, MADEIRA_ESC, M.Wood) end
			Moveis.texto(I, q3, "RANCHO", -3, 7.6, 0.2, 0.2, BRANCO); Moveis.texto(I, q3, "FEIJAO", -3, 6.2, 0.2, 0.15, AMARELO); Moveis.texto(I, q3, "E SO", -3, 5.1, 0.2, 0.15, BRANCO)
		end
		for k, z in { 98, 106, 114 } do Moveis.luminaria(I, onde(-59, 12, z, 0), k ~= 3); Moveis.luminaria(I, onde(-82.5, 12, z, 0), k == 2) end; Moveis.ventilador(I, onde(-63, 12, 106, 0)); Moveis.extintor(I, onde(-51, y, 101.4, -90)); Moveis.cadeira(I, onde(-66, y, 107.5, 30), nil, true)
		Moveis.porta(I, onde(-50, y, 110.1, 0), 6.4, 8.8, 15, OLIVA)
		em(mod.suprimentos, -56, y + 3.1, 98); em(mod.suprimentos, -66, y, 104)
		-- depósito cheio: estantes, sacaria, galões, caixotes
		Moveis.estante(I, onde(-87.2, y, 94.2, 0), "latas", r); Moveis.estante(I, onde(-79, y, 94.2, 0), "caixas", r); Moveis.estante(I, onde(-87.2, y, 117.8, 180), "agua", r); Moveis.estante(I, onde(-79, y, 117.8, 180), "caixas", r)
		Moveis.sacos(I, onde(-89.2, y, 99.6, 90), 6); Moveis.sacos(I, onde(-89.2, y, 104.8, 90), 4); Moveis.caixote(I, onde(-89, y, 109.6, 90), 3.2, 1.9, 2.2, false, AMARELO); Moveis.caixote(I, onde(-89, y + 2.05, 109.4, 84), 2.6, 1.5, 1.9, false, AMARELO); Moveis.caixote(I, onde(-85.6, y, 111.4, 60), 3, 1.7, 2.1, true, AMARELO)
		em(mod.suprimentos, -84, y, 99); em(mod.suprimentos, -79, y, 98.4); em(mod.suprimentos, -83, y, 106); em(mod.suprimentos, -79, y, 113.6)
		ninho(-64, 107, y, false)
	end

	-- ===================== estande de tiro =====================
	do
		local x0, z0, z1 = -86, 134, 158
		V(x0, 0, z0, 46, 0.12, z1 - z0, hex("#8f8468"), M.Sand)
		S(x0 - 3, 0, z0 - 1, 3, 9, z1 - z0 + 2, hex("#6b5d48"), M.Ground); for k = 0, 4 do V(x0, 0, z0 + k * 5, 1.4 + k % 2, 3 + (k * 3) % 4, 4.6, hex("#5f5240"), M.Ground) end -- barranco
		for _, z in { z0 - 1, z1 } do S(x0, 0, z, 34, 4, 1, CONCRETO, M.Concrete) end
		for _, z in { z0, z0 + 12, z1 - 0.7 } do S(-48, 0, z, 0.7, 9, 0.7, OLIVA_ESC, M.Metal); S(-40.7, 0, z, 0.7, 9, 0.7, OLIVA_ESC, M.Metal) end
		S(-49.5, 9, z0 - 1.5, 11, 0.6, z1 - z0 + 3, OLIVA, M.CorrodedMetal)
		S(-49, 2.6, z0 + 0.8, 1.8, 0.4, z1 - z0 - 1.6, MADEIRA, M.Wood); S(-48.6, 0, z0 + 0.8, 0.6, 2.6, z1 - z0 - 1.6, MADEIRA_ESC, M.WoodPlanks)
		for k = 0, 4 do -- alvos em silhueta, cada um numa distância, e divisórias
			local z, x = z0 + 2.4 + k * 4.7, -82 + (k * 7) % 18
			S(x, 0, z + 0.6, 0.4, 2.4, 0.3, MADEIRA, M.Wood); S(x, 0, z + 1.8, 0.4, 2.4, 0.3, MADEIRA, M.Wood)
			S(x, 2.2, z, 0.3, 3, 2.7, PRETO, M.Wood); S(x, 5.2, z + 0.7, 0.3, 1.4, 1.3, PRETO, M.Wood)
			V(x + 0.31, 3, z + 0.6, 0.05, 1.5, 1.5, BRANCO); V(x + 0.34, 3.4, z + 1, 0.05, 0.7, 0.7, VERMELHO)
			if k > 0 then V(-50, 3, z - 1.2, 3.4, 4, 0.2, OLIVA, M.WoodPlanks) end
			for _ = 1, 3 do V(r(-47, -42), 0.12, z + r(-1, 2), 0.25, 0.08, 0.12, hex("#c9a23a"), M.Metal) end -- cápsulas
		end
		arma("longa", -48.1, 3.05, z0 + 8); em(mod.municao, -44, 0.12, z0 + 4); em(mod.municao, -48.1, 3.05, z0 + 17); em(mod.acessorios, -44, 0.12, z0 + 19)
	end

	-- ===================== garagem =====================
	do
		local x0, z0, x1, z1, h = 50, 60, 92, 100, 14
		V(x0 - 0.4, 0, z0 - 0.4, x1 - x0 + 0.8, 0.14, z1 - z0 + 0.8, PISO, M.Concrete)
		parede(true, x0, x1, z0, 0, h, { { 60, 66, 6, 10 }, { 76, 82, 6, 10 } }, CREME); parede(true, x0, x1, z1 - 1, 0, h, {}, CREME)
		parede(false, z0 + 1, z1 - 1, x1 - 1, 0, h, {}, CREME)
		for _, z in { z0 + 12.6, z0 + 25.6 } do S(x0, 0, z, 1.6, h, 1.6, OLIVA, M.Concrete); V(x0 - 0.06, 0.2, z - 0.06, 1.72, 3, 1.72, AMARELO) end
		S(x0 - 1.5, h, z0 - 1.2, x1 - x0 + 3, 0.8, z1 - z0 + 2.4, CONC_ESC, M.Concrete); V(x0 - 0.4, h - 2.6, z0, 0.4, 2.6, z1 - z0, OLIVA, M.Metal)
		for k = 0, 2 do V(x0 + 0.2, h - 3.4, z0 + 1.6 + k * 13, 1, 1.4, 11, FERRO_CL, M.CorrodedMetal) end -- portas de enrolar recolhidas
		placa("GARAGEM", 50, 17.4, 58.2, 0.3, OLIVA)
		-- piso sem degrau: a viatura (caixa lisa) não sobe quina. Vagas pintadas para as viaturas do jogo (sistema Viaturas põe elas ali), oficina no último vão
		for k = 0, 2 do V(52, 0.14, 61.6 + k * 12.9, 26, 0.02, 0.4, AMARELO); V(52, 0.14, 72 + k * 12.9, 26, 0.02, 0.4, AMARELO) end
		carro("picape", "aberto", hex("#6a7448"), 68, 0.2, 91.4, true, 1)
		Moveis.bancadaOficina(I, onde(62, 0.2, 97.4, 180)); Moveis.carrinhoFerramentas(I, onde(74, 0.2, 97.4, 180)); Moveis.guincho(I, onde(83.4, 0.2, 90.6, -90))
		for k = 0, 4 do Moveis.tambor(I, onde(89.4 - (k % 2) * 2.3, 0.2, 63 + math.floor(k / 2) * 2.3, k * 40), if k % 3 == 0 then VERMELHO elseif k % 3 == 1 then OLIVA_ESC else hex("#4a7fa8")) end
		for k = 0, 3 do Moveis.pneu(I, onde(89, 0.2 + k * 0.95, 75, k * 17), 1.4, 0.92, true) end; Moveis.pneu(I, onde(90, 0.2, 79, 70) * CFrame.Angles(0, 0, math.rad(-12)), 1.4, 0.92, false); Moveis.pneu(I, onde(86, 0.2, 73.4, 20), 1.4, 0.92, true)
		Moveis.caixote(I, onde(87, 0.2, 83.6, -90), 3.4, 1.7, 2.2, false, AMARELO); Moveis.caixote(I, onde(80, 0.2, 98, 180), 3, 1.6, 2, true, AMARELO)
		do -- prateleira alta com latas, mangueira na parede, óleo no chão
			local _, V2 = Moveis.pincel(I, onde(91, 0.2, 90, -90))
			V2(0, 7, 0.8, 14, 0.2, 1.6, MADEIRA, M.Wood); for p = 0, 8 do Moveis.cilindro(V2, -6 + p * 1.5, 7.6, 0.8, 0.45, 1, "y", ({ VERMELHO, OLIVA, AMARELO, FERRO_CL })[p % 4 + 1], M.Metal) end; for _, x in { -6.6, 0, 6.6 } do V2(x, 6.3, 0.7, 0.16, 1.9, 0.16, FERRO, M.Metal, 40, 0, 0) end
			local _, V3 = Moveis.pincel(I, onde(68, 0.22, 78, 0))
			for _ = 1, 8 do Moveis.cilindro(V3, r(-14, 16), r(0, 0.02), r(-14, 14), r(0.7, 2.4), 0.03, "y", hex("#2c2a28")) end
		end
		for k = 0, 2 do for _, x in { 60, 80 } do Moveis.luminaria(I, onde(x, h, z0 + 7 + k * 13, 0), (k + x) % 2 == 0) end end; Moveis.extintor(I, onde(91, 0.2, 86.6, -90))
		em(mod.suprimentos, 57, 0.25, 94.5); em(mod.suprimentos, 79, 0.25, 87); arma("longa", 87, 2.1, 83.6); em(mod.municao, 80, 0.25, 68)
		ninho(80, 75, 0.25, true)
		-- largados do lado de fora
		carro("policia", "batido", BRANCO, 43, 0.12, 108, false, -1); em(mod.suprimentos, 48, 0.12, 104)
	end

	-- ===================== arsenal =====================
	do
		local x0, z0, x1, z1, h = 50, 118, 92, 152, 13
		S(x0 - 0.4, 0, z0 - 0.4, x1 - x0 + 0.8, 0.5, z1 - z0 + 0.8, CONCRETO, M.Concrete)
		parede(true, x0, x1, z0, 0.5, h - 0.5, {}, CONC_ESC, M.Concrete, 2); parede(true, x0, x1, z1 - 2, 0.5, h - 0.5, {}, CONC_ESC, M.Concrete, 2)
		parede(false, z0 + 2, z1 - 2, x1 - 2, 0.5, h - 0.5, {}, CONC_ESC, M.Concrete, 2); parede(false, z0 + 2, z1 - 2, x0, 0.5, h - 0.5, { { 131, 138, 0, 9 } }, CONC_ESC, M.Concrete, 2)
		S(x0 - 1.5, h, z0 - 1.5, x1 - x0 + 3, 1.6, z1 - z0 + 3, CONCRETO, M.Concrete)
		for z = z0 + 4, z1 - 6, 8.6 do if math.abs(z - 134) > 6 then S(x0 - 1.6, 0, z, 1.6, 10, 2, CONCRETO, M.Concrete) end end
		-- porta blindada escancarada, faixa zebrada e a caveirinha... de perigo
		S(x0 - 7, 0.5, 139, 7, 9, 0.9, FERRO, M.Metal); for _, y in { 2, 5, 8 } do V(x0 - 7.05, y, 138.85, 7.1, 0.5, 1.2, FERRO_CL, M.Metal) end; V(x0 - 5, 4, 138.6, 1.6, 1.6, 0.4, FERRO_CL, M.Metal)
		for k = 0, 9 do V(x0 - 0.08, 9.6, 129.5 + k, 0.1, 1.2, 1, if k % 2 == 0 then AMARELO else PRETO) end
		placa("ARSENAL", 46, 14, 116.4, 0.32, VERMELHO)
		local y = 0.5
		-- suportes que funcionam: 3 estantes de fuzil, o painel das pistolas e os cavaletes da jaula. Só arma do jogo
		local vez = 0
		local function suportes(lista: { CFrame }, jeito: string, quais: { number })
			for k, cf in lista do table.insert(mod.suportes, { cf = cf, jeito = jeito, nasce = table.find(quais, k) ~= nil }) end
		end
		for _, q in { onde(58.6, y, 120.25, 0), onde(71.4, y, 120.25, 0), onde(58.6, y, 149.75, 180) } do vez += 1; Moveis.estanteFuzis(I, q); suportes(Moveis.vagasFuzil(q), "pe", ({ { 1, 2, 4 }, { 2, 5 }, { 1, 3, 4 } })[vez]) end
		local qp = onde(71.4, y, 149.95, 180)
		Moveis.painelPistolas(I, qp); suportes(Moveis.vagasPistola(qp), "gancho", { 1, 3, 4, 6 })
		Moveis.mesa(I, onde(71.4, y, 148.4, 180), 8, 2, MADEIRA)
		for k, z in { 125, 134, 143 } do
			local q = onde(86.4, y, z, -90)
			Moveis.cavalete(I, q); suportes({ q * CFrame.new(0, 2.7, 0) }, "deitada", if k == 2 then { 1 } else {})
		end
		-- bancada do armeiro, mesa de conferência, caixotes de munição
		Moveis.bancadaArmeiro(I, onde(66, y, 141.4, 180)); Moveis.cadeira(I, onde(66.6, y, 138.4, 10)); Moveis.mesa(I, onde(69, y, 127.6, 0), 7, 2.8, MADEIRA)
		for k = 0, 2 do Moveis.caixote(I, onde(55 + k * 3.6, y, 127.4, r(-5, 5)), 3.2, 1.6, 2.1, k == 2, AMARELO) end; Moveis.caixote(I, onde(56.6, y + 1.76, 127.4, 4), 3, 1.5, 2, false, AMARELO)
		for k = 0, 1 do Moveis.caixote(I, onde(54.4, y + k * 1.86, 142.4, 90 + k * 7), 3.4, 1.7, 2.2, k == 1, VERMELHO) end; Moveis.caixote(I, onde(81.6, y, 122, 0), 3, 1.7, 2, true, VERMELHO); Moveis.caixote(I, onde(81.4, y, 147.6, 180), 3, 1.7, 2, false, VERMELHO)
		-- jaula no fundo com as armas pesadas (a porta arrombada está caída)
		for z = 121, 148.4, 1.3 do if z < 131 or z > 137 then V(79, y, z, 0.25, 12, 0.25, FERRO, M.Metal) end end
		for _, yy in { 0.5, 6, 12 } do V(78.9, yy, 120, 0.45, 0.4, 11, FERRO, M.Metal); V(78.9, yy, 137, 0.45, 0.4, 13, FERRO, M.Metal) end
		table.insert(mod.grade, { o = Vector3.new(78.9, y, 120), s = Vector3.new(0.45, 12, 11), c = FERRO }); table.insert(mod.grade, { o = Vector3.new(78.9, y, 137), s = Vector3.new(0.45, 12, 13), c = FERRO })
		do
			local _, V2 = Moveis.pincel(I, onde(75.4, y + 0.3, 139.6, 0) * CFrame.Angles(0, 0, math.rad(4)))
			for k = 0, 5 do V2(-2.5 + k, 0, 0, 0.2, 0.2, 8.4, FERRO, M.Metal) end; for _, z in { -4.2, 0, 4.2 } do V2(0, 0, z, 5.4, 0.24, 0.3, FERRO, M.Metal) end
			local qs = onde(90, y, 134, -90)
			local _, V3 = Moveis.pincel(I, qs)
			V3(0, 8, 0.08, 8, 2.4, 0.14, VERMELHO, M.Metal); Moveis.texto(I, qs, "PERIGO", 0, 8.4, 0.18, 0.26, BRANCO); for k = 0, 7 do V3(-3.5 + k, 7, 0.17, 0.5, 0.26, 0.04, AMARELO, nil, 0, 0, 30) end
			-- cápsulas e papéis no chão, faixa amarela na frente dos suportes
			local _, V4 = Moveis.pincel(I, onde(66, y, 134, 0))
			for _ = 1, 26 do V4(r(-12, 11), 0.05, r(-6, 4), 0.26, 0.08, 0.1, hex("#c9a23a"), M.Metal, 0, r(0, 180), 0) end; for _ = 1, 4 do V4(r(-12, 11), 0.03, r(-4, 3), 0.9, 0.03, 1.2, BRANCO, nil, 0, r(0, 180), 0) end
			for _, z in { -10.6, 11.6 } do V4(-0.8, 0.02, z, 24, 0.03, 0.3, AMARELO) end
		end
		for k, x in { 58, 71, 85 } do for _, z in { 125, 134, 143 } do if (k + z) % 2 == 0 or z == 134 then Moveis.luminaria(I, onde(x, h, z, 0), k ~= 2 or z ~= 134) end end end; Moveis.extintor(I, onde(52, y, 129, 90))
		arma("longa", 67.4, y + 2.98, 127.6); arma("granada", 70.8, y + 2.98, 127.6); arma("granada", 81.4, y + 1.9, 147.6)
		em(mod.municao, 63, y, 124.4); em(mod.municao, 70, y, 145); em(mod.municao, 58.6, y, 139); em(mod.municao, 82, y, 129.5); em(mod.acessorios, 63.4, y + 3.1, 141.4); em(mod.acessorios, 82, y, 139)
		ninho(65, 135, y, true)
		sacos(38, 128, 8, false, 4); sacos(38, 142, 7, false, 4)
	end

	-- ===================== heliponto =====================
	do
		local cx, cz = 68, 30
		V(cx - 21, 0.1, cz - 21, 42, 0.1, 42, ASFALTO, M.Asphalt)
		for _, d in { -20, 19 } do V(cx - 20, 0.2, cz + d, 40, 0.03, 1, AMARELO); V(cx + d, 0.2, cz - 20, 1, 0.03, 40, AMARELO) end
		for _, d in { -7, 5 } do V(cx + d, 0.2, cz - 9, 2, 0.03, 18, BRANCO) end; V(cx - 5, 0.2, cz - 1, 10, 0.03, 2, BRANCO)
		-- helicóptero caído de barriga: nariz para -X, cauda partida, pá no chão, fuligem
		V(cx - 12, 0.21, cz - 7, 26, 0.03, 16, hex("#26221f"))
		S(cx - 9, 0.3, cz - 3, 15, 1, 7, OLIVA_ESC, M.CorrodedMetal); S(cx - 2, 1.3, cz + 3.6, 8, 5.4, 0.4, OLIVA, M.CorrodedMetal) -- piso e a lateral de trás
		S(cx + 5.6, 1.3, cz - 3, 0.6, 5.4, 7, OLIVA, M.CorrodedMetal); S(cx - 3, 6.7, cz - 3, 9.2, 0.6, 7, OLIVA, M.CorrodedMetal)
		V(cx - 3, 1.3, cz - 3, 0.4, 5.4, 0.4, OLIVA, M.Metal); V(cx - 3, 1.3, cz + 3.6, 0.4, 5.4, 0.4, OLIVA, M.Metal)
		S(cx - 9.6, 1.3, cz - 2.6, 3, 2.2, 6.2, OLIVA, M.CorrodedMetal); V(cx - 8, 3.5, cz - 2.4, 5, 3, 0.2, VIDRO, M.Glass); V(cx - 8.2, 3.5, cz - 2.2, 0.2, 2.2, 5.4, VIDRO, M.Glass); V(cx - 11, 1.2, cz - 1.6, 1.6, 1.6, 4.2, OLIVA_ESC, M.CorrodedMetal)
		for _, z in { cz - 1.8, cz + 1 } do S(cx - 5.4, 1.3, z, 1.8, 1.3, 1.8, PRETO, M.Fabric); V(cx - 3.9, 2.6, z, 0.4, 2.4, 1.8, PRETO, M.Fabric) end
		S(cx - 1, 7.3, cz - 1.6, 6, 1.8, 4.2, OLIVA_ESC, M.CorrodedMetal); V(cx + 1.4, 9.1, cz, 0.8, 1.4, 0.8, FERRO, M.Metal)
		V(cx - 12, 10.2, cz - 0.2, 14, 0.25, 1.3, PRETO, M.Metal); V(cx + 1.2, 10.2, cz, 1.3, 0.25, 9, PRETO, M.Metal); V(cx + 4, 0.25, cz - 15, 1.3, 0.25, 11, PRETO, M.Metal)
		S(cx + 6.2, 3.2, cz - 1, 5, 2.2, 2.4, OLIVA, M.CorrodedMetal); S(cx + 12.6, 0.2, cz + 1, 9, 1.8, 1.8, OLIVA, M.CorrodedMetal); S(cx + 20, 0.2, cz + 1.3, 1.8, 6, 0.6, OLIVA, M.CorrodedMetal); V(cx + 20.6, 3.4, cz + 0.9, 0.4, 4.4, 0.3, PRETO, M.Metal)
		V(cx + 1, 3.2, cz + 4, 2.6, 1.8, 0.06, BRANCO:Lerp(OLIVA, 0.35))
		for _ = 1, 12 do local q = r(0.6, 1.8); V(cx + r(-15, 14), 0.2, cz + r(-14, 14), q, r(0.15, 0.7), q * r(0.5, 1), if r(0, 1) < 0.5 then OLIVA else FERRO, M.CorrodedMetal) end
		arma("longa", cx + 2.5, 1.35, cz + 1.6); em(mod.municao, cx + 0.5, 1.35, cz - 1.4); em(mod.curas, cx - 13, 0.25, cz + 6); em(mod.suprimentos, cx + 9, 0.25, cz - 9)
		ninho(cx - 6, cz - 11, 0.25, false)
		S(48, 0, 50.6, 0.4, 12, 0.4, FERRO, M.Metal); V(48.4, 10.4, 50.7, 4, 1.4, 0.2, hex("#c96a2a"), M.Fabric) -- biruta
	end

	-- ===================== comando =====================
	do
		local x0, z0, x1, z1, A = -32, 128, 32, 158, 12
		S(x0 - 0.5, 0, z0 - 0.5, x1 - x0 + 1, 0.5, z1 - z0 + 1, PISO, M.Concrete)
		for andar = 0, 1 do
			local y, h = andar * A + 0.5, A - 0.5
			local vf: { { number } } = {}
			for _, x in { -28, -17 } do table.insert(vf, { x, x + 7, 3.5, 8 }); janela(true, x, x + 7, z0, y + 3.5, y + 8) end
			if andar == 0 then table.insert(vf, { -4, 4, 0, 9 }) else table.insert(vf, { -4, 4, 3.5, 8 }); janela(true, -4, 4, z0, y + 3.5, y + 8) end
			for _, x in { 10, 21 } do table.insert(vf, { x, x + 7, 3.5, 8 }); janela(true, x, x + 7, z0, y + 3.5, y + 8) end
			parede(true, x0, x1, z0, y, h, vf, CREME)
			local vb: { { number } } = {}
			for _, x in { -24, 17 } do table.insert(vb, { x, x + 7, 3.5, 8 }); janela(true, x, x + 7, z1 - 1, y + 3.5, y + 8) end
			parede(true, x0, x1, z1 - 1, y, h, vb, CREME)
			for _, x in { x0, x1 - 1 } do parede(false, z0 + 1, z1 - 1, x, y, h, { { 140, 146, 3.5, 8 } }, CREME); janela(false, 140, 146, x, y + 3.5, y + 8) end
			-- divisórias do corredor da escada
			parede(false, z0 + 1, z1 - 1, -8, y, h, { { 129.3, 133.6, 0, 8.6 } }, BRANCO); parede(false, z0 + 1, z1 - 1, 7, y, h, { { 140, 145, 0, 8.6 } }, BRANCO)
		end
		-- 1º andar: laje com o vão da escada (x -7..-1, z 134..155)
		S(x0, A, z0, 25, 0.5, z1 - z0, CONCRETO, M.Concrete); S(-1, A, z0, x1 + 1, 0.5, z1 - z0, CONCRETO, M.Concrete)
		S(-7, A, z0, 6, 0.5, 134 - z0, CONCRETO, M.Concrete); S(-7, A, 155, 6, 0.5, z1 - 155, CONCRETO, M.Concrete)
		for k = 0, 13 do S(-7, 0.5 + k * 0.8, 134 + k * 1.5, 6, 0.8 + 0.01, 1.5, CONCRETO, M.Concrete); V(-7, 1.3 + k * 0.8, 134 + k * 1.5, 6, 0.04, 0.3, AMARELO) end
		S(-1, A + 0.5, 134, 0.3, 3, 21, OLIVA, M.Metal); S(-7, A + 0.5, 133.7, 6, 3, 0.3, OLIVA, M.Metal)
		-- terraço com mureta, caixa d'água e antenas; escada de mão na lateral direita
		S(x0 - 1, 2 * A, z0 - 1, x1 - x0 + 2, 0.8, z1 - z0 + 2, CONC_ESC, M.Concrete)
		S(x0 - 1, 2 * A + 0.8, z0 - 1, x1 - x0 + 2, 2.6, 0.8, OLIVA, M.Plaster); S(x0 - 1, 2 * A + 0.8, z1 + 0.2, x1 - x0 + 2, 2.6, 0.8, OLIVA, M.Plaster)
		S(x0 - 1, 2 * A + 0.8, z0 - 0.2, 0.8, 2.6, z1 - z0 + 0.4, OLIVA, M.Plaster); S(x1 + 0.2, 2 * A + 0.8, z0 - 0.2, 0.8, 2.6, 12.2, OLIVA, M.Plaster); S(x1 + 0.2, 2 * A + 0.8, 144, 0.8, 2.6, 14.2, OLIVA, M.Plaster)
		table.insert(mod.escadas, { o = Vector3.new(x1 + 1, 0, 141), s = Vector3.new(2, 26, 2), c = FERRO, mat = M.Metal })
		S(-26, 2 * A + 0.8, 146, 7, 6, 7, hex("#4f7f9c"), M.SmoothPlastic); V(-26.3, 2 * A + 6.8, 145.7, 7.6, 0.6, 7.6, hex("#3d6680"), M.SmoothPlastic)
		for k = 0, 5 do local q = 2.4 - k * 0.35; V(20 - q / 2, 2 * A + 0.8 + k * 5, 150 - q / 2, 0.25, 5, 0.25, FERRO, M.Metal); V(20 + q / 2, 2 * A + 0.8 + k * 5, 150 - q / 2, 0.25, 5, 0.25, FERRO, M.Metal); V(20, 2 * A + 0.8 + k * 5, 150 + q / 2, 0.25, 5, 0.25, FERRO, M.Metal); V(20 - q / 2, 2 * A + 5.4 + k * 5, 150 - q / 2, q + 0.25, 0.25, q + 0.25, VERMELHO, M.Metal) end
		V(9, 2 * A + 0.8, 150, 0.5, 3, 0.5, FERRO, M.Metal); V(6.6, 2 * A + 3, 149.4, 5.4, 4, 0.4, BRANCO, M.Metal); V(8.9, 2 * A + 4.7, 147.6, 0.3, 0.3, 2, FERRO, M.Metal) -- parabólica
		caixote(-4, 2 * A + 0.8, 131, 3, 1.7, 2)
		arma("longa", 2, 2 * A + 0.85, 132); em(mod.municao, -10, 2 * A + 0.85, 133)
		-- fachada
		V(x0 - 0.08, 0.5, z0 - 0.08, 28, 3, 0.1, OLIVA, M.Plaster); V(4, 0.5, z0 - 0.08, 28.08, 3, 0.1, OLIVA, M.Plaster)
		S(-8, 10, z0 - 6, 16, 0.6, 6, OLIVA, M.Concrete); for _, x in { -7.6, 6.6 } do S(x, 0, z0 - 5.8, 1, 10, 1, CREME, M.Plaster) end
		V(-17, 2 * A - 3.4, z0 - 0.3, 34, 3.2, 0.3, OLIVA_ESC, M.Metal); Letras.escrever(mod.visual, "COMANDO", 0, 2 * A - 1.8, z0 - 0.4, 0.46, 0.14, -1, AMARELO)
		local y0, y1 = 0.5, A + 0.5
		for _, p in { { "RADIO", -19, y0 }, { "MAPAS", 19, y0 }, { "CORONEL", -19, y1 }, { "OFICIAIS", 19, y1 } } :: { { any } } do Letras.escrever(mod.visual, p[1], p[2], p[3] + 9.6, z1 - 1.1, 0.26, 0.08, -1, OLIVA_ESC) end
		-- saguão: balcão e bandeira
		S(1.4, y0, 147, 5, 3.4, 1.4, MADEIRA, M.Wood); V(5.6, y0, 154, 0.25, 8, 0.25, AMARELO, M.Metal); V(4, y0 + 4.6, 154, 1.6, 3.2, 0.15, hex("#3f7a45"), M.Fabric); V(4.4, y0 + 5.6, 153.95, 0.9, 1.2, 0.25, AMARELO, M.Fabric)
		-- rádio: bancada com aparelhos, luzinhas, fones
		mesa(-31, y0, 152.6, 20, 3.6, 3, FERRO_CL)
		for k = 0, 5 do
			local x = -30.4 + k * 3.2
			V(x, y0 + 3, 154, 2.8, 2.2, 1.8, if k % 2 == 0 then OLIVA_ESC else FERRO, M.Metal)
			for q = 0, 2 do V(x + 0.4 + q * 0.7, y0 + 4.3, 153.93, 0.35, 0.35, 0.1, ({ VERMELHO, AMARELO, hex("#4f9a4a") })[(k + q) % 3 + 1], M.Neon) end
			V(x + 0.3, y0 + 3.4, 153.94, 2.2, 0.5, 0.1, hex("#24404a"), M.Glass)
			local _, V2 = Moveis.pincel(I, onde(x + 1.4, y0, 153.9, 180))
			for q = 0, 1 do Moveis.cilindro(V2, -0.7 + q * 0.5, 4.95, 0.1, 0.16, 0.16, "z", CREME, M.Metal) end; V2(0.5, 3.2, 1, 0.5, 0.3, 0.9, PRETO, nil, 0, k * 17, 0); V2(-0.8, 6.6, -0.6, 0.06, 2.8, 0.06, FERRO, M.Metal, k * 3 - 8, 0, 0)
			if k % 2 == 0 then Moveis.cadeira(I, onde(x + 1.4, y0, 150.6, k * 9 - 10), PRETO, k == 4) end
		end
		Moveis.armario(I, onde(-30.1, y0, 133, 90), true, r); Moveis.armario(I, onde(-30.1, y0, 136.3, 90), false, r); Moveis.mural(I, onde(-9, y0, 142, -90), r); Moveis.mesa(I, onde(-20, y0, 140, 0), 6, 3, MADEIRA); Moveis.cadeira(I, onde(-20.4, y0, 137.2, 0)); Moveis.caixote(I, onde(-11.4, y0, 137, -90), 3, 1.7, 2, true, AMARELO)
		for _, x in { -20, 0, 19.5 } do for _, z in { 135, 148 } do if x ~= 0 then Moveis.luminaria(I, onde(x, A, z, 0), z == 148); Moveis.luminaria(I, onde(x, 2 * A, z, 0), z == 135) end end end; Moveis.extintor(I, onde(7, y0, 136, -90))
		em(mod.suprimentos, -14, y0, 147); em(mod.acessorios, -20, y0 + 2.98, 140); arma("leve", -12.6, 3.55, 153.4)
		-- mapas: mesa com a maquete do mapa (a escola no meio e as 6 ruas) e o quadro
		S(13, y0, 138, 13, 3, 11, MADEIRA_ESC, M.Wood); V(13.3, y0 + 3, 138.3, 12.4, 0.06, 10.4, hex("#a89c78"))
		V(18.9, y0 + 3.06, 142.9, 1.2, 0.5, 1.2, hex("#3d6e8f")); for k = 0, 2 do V(19.4, y0 + 3.06, 139 + k * 3.2, 0.25, 0.05, 2.6, PRETO); V(14.5 + k * 3.7, y0 + 3.06, 141.6 + k * 1.1, 2.8, 0.05, 0.25, PRETO); V(14.5 + k * 3.7, y0 + 3.06, 144.6 - k * 1.1, 2.8, 0.05, 0.25, PRETO) end
		for k = 0, 5 do V(14.6 + k * 1.9, y0 + 3.06, 139.4 + (k * 5) % 8, 0.35, 0.7, 0.35, if k % 2 == 0 then VERMELHO else AMARELO) end
		for k = 0, 3 do Moveis.cadeira(I, onde(13 + k * 4, y0, 135.6, k * 8 - 12), nil, k == 2) end; Moveis.mural(I, onde(31, y0, 134, -90), r)
		em(mod.municao, 28, y0, 152); em(mod.suprimentos, 10, y0, 154); arma("leve", 24, 3.6, 147)
		-- coronel: mesa grande, cofre, estante, poltrona, quadro
		mesa(-24, y1, 146, 9, 4, 3, MADEIRA_ESC); do -- poltrona do coronel, luminária de mesa, mapa enrolado
			local S2, V2 = Moveis.pincel(I, onde(-19.6, y1, 152.4, 172))
			Moveis.cilindro(V2, 0, 0.8, 0, 0.2, 1.4, "y", FERRO, M.Metal); for k = 0, 2 do V2(0, 0.14, 0, 0.3, 0.2, 2.6, PRETO, nil, 0, k * 60, 0) end; S2(0, 1.8, 0, 2.5, 0.6, 2.4, VERMELHO, M.Fabric); V2(0, 3.7, -1.2, 2.5, 3.6, 0.5, VERMELHO, M.Fabric, -10, 0, 0); for _, x in { -1.35, 1.35 } do V2(x, 2.6, 0, 0.4, 0.3, 2, MADEIRA_ESC, M.Wood); V2(x, 2.1, 0.7, 0.3, 0.9, 0.3, MADEIRA_ESC, M.Wood) end; for k = -1, 1 do V2(k * 0.7, 4.2, -1.02, 0.12, 0.12, 0.1, AMARELO, nil, -10, 0, 0) end
			local _, V3 = Moveis.pincel(I, onde(-19.5, y1 + 3, 148, 0)); Moveis.cilindro(V3, 3, 0.15, 0.6, 0.2, 3, "z", CREME); V3(-2, 0.06, 0.4, 1.4, 0.05, 1.8, BRANCO, nil, 0, 14, 0)
		end; V(-22, y1 + 3, 147, 2, 0.1, 1.4, BRANCO); V(-17.4, y1 + 3, 147.4, 0.5, 1.4, 0.5, AMARELO, M.Metal)
		S(-31, y1, 132, 2, 8, 7, MADEIRA_ESC, M.Wood); for p = 0, 3 do for q = 0, 4 do V(-29.1, y1 + 0.6 + p * 1.9, 132.4 + q * 1.3, 0.2, 1.3, 1, ({ VERMELHO, OLIVA, CREME })[(p + q) % 3 + 1]) end end
		S(-13, y1, 153.4, 3.4, 4, 3.2, FERRO, M.Metal); V(-11.7, y1 + 1.8, 153.2, 0.8, 0.8, 0.3, FERRO_CL, M.Metal)
		V(-28, y1 + 0.02, 144, 16, 0.04, 9, hex("#6e2f2a"), M.Fabric)
		arma("longa", -18, y1 + 3.05, 147.6); em(mod.curas, -12, y1, 150); em(mod.municao, -26, y1, 138)
		-- oficiais: camas, armários
		for k = 0, 2 do local z = 132 + k * 8.6; Moveis.cama(I, onde(27.1, y1, z, -90), k % 2 + 1, OLIVA); if k < 2 then Moveis.armario(I, onde(30, y1, z + 4.3, -90), k == 1, r) end; Moveis.bau(I, onde(22, y1, z, -90), k == 1) end
		mesa(12, y1, 151, 6, 3.4, 3, MADEIRA); Moveis.cadeira(I, onde(14.6, y1, 149.6, 8)); Moveis.mural(I, onde(8, y1, 136, 90), r); Moveis.ventilador(I, onde(17, 2 * A, 142, 0))
		em(mod.suprimentos, 15, y1 + 3.05, 152.6); em(mod.curas, 19, y1, 140); em(mod.acessorios, 11, y1, 132)
		ninho(18, 133, y0, false); ninho(-20, 142, y1, false)
	end

	-- ===================== pátio de formatura =====================
	do
		for k = 0, 5 do V(-30, 0.15, 66 + k * 7, 60, 0.03, 0.3, BRANCO) end
		for k = 0, 6 do V(-30 + k * 10 - 0.15, 0.15, 64, 0.3, 0.03, 40, BRANCO) end
		-- mastros e palanque, virados para o portão
		S(-9, 0, 108, 18, 1.4, 7, CONCRETO, M.Concrete); S(-3, 0, 106.4, 6, 0.7, 1.6, CONCRETO, M.Concrete); V(-9, 1.4, 114.6, 18, 3.4, 0.3, OLIVA, M.Metal)
		S(-1, 1.4, 109, 2, 3, 1.2, MADEIRA, M.Wood)
		for k, x in { -14, 0, 13.6 } do if k ~= 2 then S(x, 0, 112, 0.5, 26, 0.5, FERRO_CL, M.Metal); V(x - 0.4, 0, 111.6, 1.3, 1, 1.3, CONCRETO, M.Concrete) end end
		V(-13.5, 20, 112.1, 8, 5, 0.15, hex("#3f7a45"), M.Fabric); V(-11.5, 21.4, 112.05, 4, 2.2, 0.25, AMARELO, M.Fabric); V(-10.2, 21.8, 112, 1.4, 1.4, 0.35, hex("#2f4a86"), M.Fabric)
		V(14.1, 14, 112.1, 5, 3.6, 0.15, OLIVA, M.Fabric) -- a outra ficou a meio mastro, rasgada
		-- blindado, kombi largada, três barracas de campanha com a entrada para o pátio
		Moveis.blindado(I, onde(-25.6, 0.14, 81, 180)); carro("kombi", "largado", hex("#7b8052"), -24, 0.14, 113, true, -1)
		for k = 0, 2 do
			local bz = 66 + k * 15.4
			Moveis.barraca(I, onde(23, 0.14, bz, -90), k + 1, r)
			em(if k == 0 then mod.suprimentos elseif k == 1 then mod.curas else mod.municao, 20.6, 0.24, bz)
		end
		Moveis.caixote(I, onde(-14, 0.14, 63.4, 4), 4, 2.2, 2.6, false, AMARELO); Moveis.caixote(I, onde(-13.8, 2.5, 63.4, -8), 3, 1.5, 2.1, false, AMARELO); Moveis.caixote(I, onde(-9.4, 0.14, 64, 14), 3, 1.7, 2.1, true, AMARELO); Moveis.cadeira(I, onde(1, 0.14, 95.6, 40)); Moveis.cadeira(I, onde(9, 0.14, 97, -60)); Moveis.caixote(I, onde(5.4, 0.14, 94, 95), 2.6, 1.3, 1.8, false, AMARELO)
		arma("granada", -13.8, 4.17, 63.4); em(mod.suprimentos, -13, 0.2, 68)
		ninho(-6, 88, 0.2, true)
		-- fogueira de tambor e postes com holofote
		S(4, 0.14, 98, 2.2, 3, 2.2, FERRUGEM, M.CorrodedMetal); V(4.3, 3.1, 98.3, 1.6, 0.1, 1.6, PRETO)
		for _, p in { { -38, 56 }, { 37, 56 }, { -38, 122 }, { 37, 122 } } do
			S(p[1], 0, p[2], 0.8, 18, 0.8, FERRO, M.Metal); V(p[1] - 1.6, 17.4, p[2] - 0.3, 4, 1.8, 1, FERRO, M.Metal); V(p[1] - 1.3, 17.7, p[2] - 0.42, 1.4, 1.2, 0.2, hex("#e8dfc0"), M.Glass); V(p[1] + 0.7, 17.7, p[2] - 0.42, 1.4, 1.2, 0.2, hex("#e8dfc0"), M.Glass)
		end
	end

	-- ===================== fundo: contêineres e caixa d'água =====================
	do
		for k, c in { hex("#5b6876"), hex("#7a3e2a"), OLIVA } do
			local x, z = 40 + (k - 1) * 9.6, 156.4
			S(x, 0, z, 8.6, 0.4, 11, FERRO, M.Metal); S(x, 0.4, z, 0.4, 7.4, 11, c, M.CorrodedMetal); S(x + 8.2, 0.4, z, 0.4, 7.4, 11, c, M.CorrodedMetal); S(x, 0.4, z + 10.6, 8.6, 7.4, 0.4, c, M.CorrodedMetal); S(x, 7.8, z, 8.6, 0.4, 11, c, M.CorrodedMetal)
			for q = 0, 6 do V(x - 0.1, 0.4, z + 0.6 + q * 1.5, 0.12, 7.4, 0.5, c:Lerp(PRETO, 0.25), M.CorrodedMetal); V(x + 8.58, 0.4, z + 0.6 + q * 1.5, 0.12, 7.4, 0.5, c:Lerp(PRETO, 0.25), M.CorrodedMetal) end
			if k == 1 then S(x, 0.4, z, 8.6, 7.4, 0.4, c, M.CorrodedMetal); for _, dx in { 2, 4.1, 6.2 } do V(x + dx, 0.8, z - 0.15, 0.2, 6.6, 0.2, FERRO_CL, M.Metal) end end
		end
		caixote(51, 0.4, 164, 3, 1.8, 2); em(mod.suprimentos, 54, 0.45, 161); caixote(60.4, 0.4, 164, 3, 1.8, 2); em(mod.municao, 63.6, 0.45, 161)
	end
	return mod
end

return QuartelModelo
