--!strict
-- O quartel no fim da RUA DO QUARTEL (mapa da escola). 1 unidade = 1 stud; origem no meio do portão, z cresce para
-- dentro da base (a rua chega por -Z); o sistema Predios gira e põe no lugar (`quadroEm`).
--   Terreno de 200 x 170 cercado de GRADE (mureta, barras, arame farpado), portão de 18 (sistema Portao), um rombo na
--   grade do lado esquerdo e 4 torres de vigia.
--   Esquerda: enfermaria + barraca da saúde, alojamento, rancho (comida e suprimentos), estande de tiro.
--   Direita: heliponto com o helicóptero caído, garagem com caminhões, arsenal de concreto.
--   Fundo: comando de 2 andares (rádio, mapas, comandante, oficiais) com terraço. Meio: pátio de formatura e blindado.
--   Loot separado por tipo: armas (leve, longa, pesada, granada), munição, curas, suprimentos e acessórios.
local Types = require(script.Parent.Types)
local Letras = require(script.Parent.Letras)
local RuasModelo = require(script.Parent.RuasModelo)

type Caixa = Types.Caixa
export type Arma = { pos: Vector3, grupo: string }
export type Modelo = {
	solido: { Caixa }, visual: { Caixa }, escadas: { Caixa },
	grade: { Caixa }, -- colisão invisível da grade: segura gente e zumbi, deixa passar tiro e visão
	armas: { Arma }, municao: { Vector3 }, curas: { Vector3 }, suprimentos: { Vector3 }, acessorios: { Vector3 },
	ninhos: { { pos: Vector3, grande: boolean } },
}

local QuartelModelo = {}

QuartelModelo.X, QuartelModelo.FUNDO = 100, 170
QuartelModelo.PORTAO = 18
QuartelModelo.Z = RuasModelo.FIM + 12 -- distância do portão ao centro do mapa
QuartelModelo.ROMBO = { 83, 89 } -- vão na grade da esquerda (z)
QuartelModelo.VIATURA = Vector3.new(24, 0, 40) -- de frente para o portão
local ALT = 10 -- altura da grade

local hex = Color3.fromHex
local M = Enum.Material
local OLIVA, OLIVA_ESC, OLIVA_CL, CREME, CONCRETO, CONC_ESC = hex("#5c6339"), hex("#3f4528"), hex("#7b8052"), hex("#b8ae8c"), hex("#8d877d"), hex("#635f58")
local FERRO, FERRO_CL, PRETO, BRANCO, AMARELO, VERMELHO = hex("#3a3d41"), hex("#7d838a"), hex("#1c1d1f"), hex("#e2ddcf"), hex("#d8a62a"), hex("#a83228")
local MADEIRA, MADEIRA_ESC, SACO, LONA, VIDRO, FERRUGEM = hex("#8a6238"), hex("#5f4328"), hex("#8f7f5a"), hex("#6b6e48"), hex("#7fa3b0"), hex("#6e4a32")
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
	local mod: Modelo = { solido = {}, visual = {}, escadas = {}, grade = {}, armas = {}, municao = {}, curas = {}, suprimentos = {}, acessorios = {}, ninhos = {} }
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
	local function pneu(x: number, y: number, z: number, d: number, e: number) -- em pé, eixo em Z
		V(x + d * 0.15, y, z, d * 0.7, d, e, PRETO, M.SmoothPlastic); V(x, y + d * 0.15, z, d, d * 0.7, e, PRETO, M.SmoothPlastic)
		V(x + d * 0.32, y + d * 0.32, z - 0.06, d * 0.36, d * 0.36, e + 0.12, OLIVA_ESC, M.Metal)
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
		V(-20, 3.6, 5.6, 0.5, 1.2, 0.5, FERRO, M.Metal); V(-20.3, 4.6, 3, 1.1, 1, 4.4, PRETO, M.Metal); V(-19.95, 5, 0.6, 0.4, 0.4, 2.6, FERRO, M.Metal)
		caixote(-23, 0, 14.6, 2.6, 1.6, 1.8); em(mod.municao, -18.5, 0.12, 11); arma("granada", -21.7, 1.65, 15.5)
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
		for k = 0, 4 do -- camas de campanha dos dois lados
			local x = -89 + k * 7.2
			for _, z in { 16, 33.5 } do
				if z > 30 and k == 4 then continue end
				S(x, y + 1.5, z, 3.4, 0.6, 7, BRANCO, M.Fabric); for _, d in { 0, 6.6 } do V(x, y, z + d, 3.4, 1.5, 0.3, FERRO_CL, M.Metal) end
				V(x + 0.3, y + 2.1, if z < 20 then z + 0.2 else z + 5.2, 2.8, 0.45, 1.6, hex("#cfd8da"), M.Fabric)
				if (k + (if z < 20 then 0 else 1)) % 3 == 0 then V(x + 0.6, y + 2.12, z + 2.6, 2.2, 0.05, 2, hex("#7a2620")) end
				V(x + 3.9, y, z + 0.4, 0.2, 6, 0.2, FERRO_CL, M.Metal); V(x + 3.7, y + 5, z + 0.3, 0.7, 1.2, 0.4, hex("#cfe0e2"), M.Glass) -- suporte do soro
			end
			if k < 4 then V(x + 5.2, y + 1, 15.6, 0.15, 6.4, 7, hex("#9fb8b0"), M.Fabric) end -- cortina
		end
		-- armários de remédio, mesa de cirurgia com a luminária
		for k = 0, 1 do
			S(-91, y, 25 + k * 4, 2, 7, 3.6, hex("#d8dcd6"), M.Metal); V(-89.05, y + 3, 25.4 + k * 4, 0.1, 3.4, 2.8, VIDRO, M.Glass)
			for p = 0, 2 do V(-90, y + 3.3 + p * 1.1, 25.8 + k * 4, 0.6, 0.7, 2, ({ VERMELHO, hex("#d9782a"), hex("#3f7fb0") })[p + 1]) end
		end
		S(-73, y, 26, 3, 2.6, 5, FERRO_CL, M.Metal); V(-73.2, y + 2.6, 25.6, 3.4, 0.4, 5.8, hex("#8fb0a8"), M.Fabric); V(-72, y + 9, 28, 0.4, 1.4, 0.4, FERRO, M.Metal); V(-73.2, y + 8.4, 27, 3, 0.6, 3, hex("#e8dfc0"), M.Glass)
		mesa(-58, y, 34.5, 5, 5.5, 3, BRANCO)
		em(mod.curas, -87.6, y, 27); em(mod.curas, -68, y, 28.6); em(mod.curas, -55.5, 3.55, 37); em(mod.curas, -66, y, 24)
		ninho(-80, 28, y, false)
		-- barraca da saúde: lona em degraus, macas e caixas
		local bx, bz = -36, 14
		for _, dx in { 0, 17.4 } do for _, dz in { 0, 8, 16 } do S(bx + dx, 0, bz + dz, 0.5, 6, 0.5, MADEIRA_ESC, M.Wood) end end
		for k = 0, 3 do V(bx - 0.8 + k * 2.3, 6 + k * 1.1, bz - 1, 19.5 - k * 4.6, 1.1, 18.5, LONA:Lerp(OLIVA_ESC, k * 0.12), M.Fabric) end
		V(bx - 0.9, 1.5, bz - 0.8, 0.2, 5, 17.9, LONA, M.Fabric); V(bx + 5.6, 7.4, bz - 1.15, 7, 3, 0.2, BRANCO, M.Fabric); V(bx + 7.6, 8.5, bz - 1.25, 3, 0.8, 0.12, VERMELHO); V(bx + 8.7, 7.7, bz - 1.25, 0.8, 2.4, 0.12, VERMELHO)
		for k = 0, 1 do S(bx + 2, 1.4, bz + 2 + k * 7, 7, 0.4, 3, OLIVA_CL, M.Fabric); V(bx + 2.3, 0, bz + 2.2 + k * 7, 0.3, 1.4, 2.6, FERRO, M.Metal); V(bx + 8.4, 0, bz + 2.2 + k * 7, 0.3, 1.4, 2.6, FERRO, M.Metal) end
		caixote(bx + 13, 0, bz + 2, 3, 2, 2.2, VERMELHO); caixote(bx + 13.2, 0, bz + 11, 3, 2, 2.2, VERMELHO)
		em(mod.curas, bx + 11.5, 0.1, bz + 6); em(mod.curas, bx + 5, 0.1, bz + 14)
	end

	-- ===================== alojamento =====================
	do
		local x0, z0, x1, z1 = -92, 54, -50, 80
		casa(x0, z0, x1, z1, 11, { dir = { { 57, 61, 3.5, 7.5 }, { 64, 70, 0, 8.5 }, { 73, 77, 3.5, 7.5 } }, frente = { { -86, -80, 4.5, 8 }, { -74, -68, 4.5, 8 }, { -62, -56, 4.5, 8 } }, fundo = { { -86, -80, 4.5, 8 }, { -74, -68, 4.5, 8 }, { -62, -56, 4.5, 8 } } }, CREME)
		placa("ALOJAMENTO", -50, 14, 53.4, 0.26, OLIVA)
		local y = 0.5
		for k = 0, 4 do
			local x = -90 + k * 7.6
			for _, z in { 55.4, 71.4 } do -- beliche
				for _, dx in { 0, 3.3 } do for _, dz in { 0, 6.8 } do V(x + dx, y, z + dz, 0.3, 6.6, 0.3, OLIVA_ESC, M.Metal) end end
				for _, h in { 1.4, 5 } do
					S(x, y + h, z, 3.6, 0.5, 7.1, if h > 3 or k % 2 == 0 then OLIVA else hex("#7a7462"), M.Fabric)
					V(x + 0.4, y + h + 0.5, if z < 60 then z + 0.2 else z + 5.3, 2.8, 0.4, 1.5, BRANCO, M.Fabric)
				end
				if k < 4 then -- armário de ferro entre as camas (um aberto)
					local az = if z < 60 then 55.1 else 77
					S(x + 4.4, y, az, 2.4, 6.4, 1.9, FERRO_CL, M.Metal)
					V(x + 5.5, y + 0.3, if z < 60 then az + 1.92 else az - 0.06, 0.12, 5.8, 0.1, FERRO); V(x + 4.8, y + 5, if z < 60 then az + 1.92 else az - 0.06, 0.6, 0.6, 0.1, FERRO)
				end
				V(x + 0.6, y, if z < 60 then z + 7.4 else z - 2, 2.4, 1.3, 1.5, OLIVA_ESC, M.Wood) -- baú
			end
		end
		mesa(-74, y, 65, 6, 3.4, 2.8, MADEIRA); V(-72.6, y + 2.8, 66, 1.2, 0.05, 0.8, BRANCO); V(-71, y + 2.8, 65.8, 1, 0.05, 0.7, BRANCO); S(-76.4, y, 66, 1.4, 1.6, 1.4, MADEIRA_ESC, M.Wood) -- cartas na mesa
		V(-60, y + 0.02, 65, 5, 0.03, 2.6, hex("#6e2620"))
		arma("leve", -69.6, 3.35, 66.8); em(mod.suprimentos, -85, y, 67); em(mod.municao, -57, y, 69.5); em(mod.suprimentos, -64, y, 64)
		ninho(-78, 69, y, true)
	end

	-- ===================== rancho e suprimentos =====================
	do
		local x0, z0, x1, z1 = -92, 92, -50, 120
		casa(x0, z0, x1, z1, 12, { dir = { { 95, 99, 3.5, 7.5 }, { 103, 110, 0, 9 }, { 113, 117, 3.5, 7.5 } }, frente = { { -84, -76, 5, 8.5 }, { -66, -58, 5, 8.5 } }, fundo = { { -66, -58, 5, 8.5 } } }, CREME)
		placa("RANCHO", -50, 15, 91.4, 0.28, OLIVA)
		local y = 0.5
		parede(false, 93, 119, -74, y, 11.5, { { 103, 109, 0, 8.5 } }, CREME) -- separa o depósito
		for k = 0, 1 do -- mesas do refeitório
			local z = if k == 0 then 95 else 113
			mesa(-71, y, z, 16, 3.2, 3, FERRO_CL); S(-71, y, z - 1.8, 16, 1.7, 1.1, OLIVA, M.Wood); S(-71, y, z + 3.9, 16, 1.7, 1.1, OLIVA, M.Wood)
			for q = 0, 3 do V(-70 + q * 4, y + 3, z + 0.8, 1.7, 0.15, 1.2, hex("#b8bcc0"), M.Metal) end
		end
		em(mod.suprimentos, -58, 3.55, 96.6); em(mod.suprimentos, -66, y, 107)
		-- depósito: estantes com caixas, sacos e galões d'água
		for k = 0, 1 do
			local z = if k == 0 then 93.4 else 116
			for _, h in { 0.6, 3.4, 6.2 } do
				S(-90, y + h, z, 14, 0.3, 2.6, FERRO, M.Metal)
				for q = 0, 4 do if r(0, 1) < 0.85 then V(-89.6 + q * 2.7, y + h + 0.3, z + 0.3, r(1.6, 2.3), r(1.1, 2), 2, ({ hex("#a88a5c"), OLIVA, hex("#8f7b58"), hex("#5b6876") })[math.floor(r(1, 4.99))], M.Cardboard) end end
			end
			for q = 0, 2 do V(-90 + q * 6.9, y, z, 0.25, 8.6, 2.6, FERRO, M.Metal) end
		end
		for q = 0, 4 do S(-90.6, y + math.floor(q / 3) * 1.1, 100 + (q % 3) * 3 + math.floor(q / 3) * 1.4, 2.6, 1.1, 2.8, hex("#c2b48c"), M.Fabric) end
		for q = 0, 3 do S(-90.4 + (q % 2) * 2, y, 110 + math.floor(q / 2) * 2, 1.7, 2.4, 1.7, hex("#4a7fa8"), M.SmoothPlastic); V(-89.9 + (q % 2) * 2, y + 2.4, 110.5 + math.floor(q / 2) * 2, 0.7, 0.5, 0.7, BRANCO) end
		em(mod.suprimentos, -84, y, 99); em(mod.suprimentos, -79, y, 98); em(mod.suprimentos, -84, y, 107); em(mod.suprimentos, -79, y, 113.6)
		ninho(-62, 107, y, false)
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

	-- caminhão do exército em blocos: frente para -Z, 6.6 x 17
	local function caminhao(x: number, z: number, lona: boolean)
		local w = 6.6
		S(x + 0.3, 1.6, z + 0.4, w - 0.6, 1, 16.4, OLIVA_ESC, M.Metal) -- chassi
		S(x, 2.4, z, w, 2.4, 3, OLIVA, M.Metal); V(x + 0.9, 2.7, z - 0.1, w - 1.8, 1.6, 0.15, PRETO, M.Metal) -- capô
		for k = 0, 4 do V(x + 1.2 + k * 0.95, 2.75, z - 0.18, 0.3, 1.5, 0.1, FERRO_CL, M.Metal) end
		for _, dx in { 0.1, w - 0.9 } do V(x + dx, 3.2, z - 0.12, 0.8, 0.8, 0.15, hex("#e8dfc0"), M.Glass) end
		S(x - 0.2, 1.4, z - 0.6, w + 0.4, 0.8, 0.6, FERRO, M.Metal)
		S(x, 2.4, z + 3, w, 2.6, 3.4, OLIVA, M.Metal); S(x, 7.6, z + 3, w, 0.4, 3.6, OLIVA_ESC, M.Metal)
		for _, dx in { 0, w - 0.35 } do V(x + dx, 5, z + 3, 0.35, 2.6, 0.35, OLIVA, M.Metal); V(x + dx, 5, z + 6.05, 0.35, 2.6, 0.35, OLIVA, M.Metal) end
		V(x + 0.3, 5, z + 3.05, w - 0.6, 2.6, 0.15, VIDRO, M.Glass); V(x + 0.3, 5, z + 6.2, w - 0.6, 2.6, 0.2, OLIVA, M.Metal)
		S(x, 2.6, z + 6.8, w, 0.5, 10.2, MADEIRA_ESC, M.WoodPlanks) -- carroceria aberta atrás
		S(x, 3.1, z + 6.8, 0.35, 1.8, 10.2, OLIVA, M.Metal); S(x + w - 0.35, 3.1, z + 6.8, 0.35, 1.8, 10.2, OLIVA, M.Metal); S(x, 3.1, z + 6.8, w, 1.8, 0.35, OLIVA, M.Metal)
		if lona then
			for k = 0, 2 do V(x - 0.1 + k * 0.7, 8 + k * 0.45, z + 6.8, w + 0.2 - k * 1.4, 0.45, 10.2, LONA, M.Fabric) end
			for _, dx in { -0.1, w - 0.1 } do V(x + dx, 4.9, z + 6.8, 0.2, 3.2, 10.2, LONA, M.Fabric) end
			V(x, 4.9, z + 6.8, w, 3.2, 0.2, LONA, M.Fabric)
		else
			for k = 0, 3 do V(x, 4.9, z + 7 + k * 3.2, 0.2, 3.2, 0.2, FERRO, M.Metal); V(x + w - 0.2, 4.9, z + 7 + k * 3.2, 0.2, 3.2, 0.2, FERRO, M.Metal); V(x, 8, z + 7 + k * 3.2, w, 0.2, 0.2, FERRO, M.Metal) end
		end
		for _, dz in { 1.2, 9.4, 13 } do -- rodas (eixo em X)
			for _, dx in { -0.2, w - 1 } do V(x + dx, 0, z + dz + 0.45, 1.2, 3, 2.1, PRETO, M.SmoothPlastic); V(x + dx, 0.45, z + dz, 1.2, 2.1, 3, PRETO, M.SmoothPlastic); V(x + dx - 0.06, 1, z + dz + 1, 1.32, 1, 1, OLIVA_ESC, M.Metal) end
		end
		V(x - 0.06, 3, z + 3.8, w + 0.12, 1.2, 1.2, BRANCO:Lerp(OLIVA, 0.4)) -- insígnia apagada
	end

	-- ===================== garagem =====================
	do
		local x0, z0, x1, z1, h = 50, 60, 92, 100, 14
		S(x0 - 0.4, 0, z0 - 0.4, x1 - x0 + 0.8, 0.2, z1 - z0 + 0.8, PISO, M.Concrete)
		parede(true, x0, x1, z0, 0.2, h - 0.2, { { 60, 66, 6, 10 }, { 76, 82, 6, 10 } }, CREME); parede(true, x0, x1, z1 - 1, 0.2, h - 0.2, {}, CREME)
		parede(false, z0 + 1, z1 - 1, x1 - 1, 0.2, h - 0.2, {}, CREME)
		for _, z in { z0 + 12.6, z0 + 25.6 } do S(x0, 0.2, z, 1.6, h - 0.2, 1.6, OLIVA, M.Concrete); V(x0 - 0.06, 0.2, z - 0.06, 1.72, 3, 1.72, AMARELO) end
		S(x0 - 1.5, h, z0 - 1.2, x1 - x0 + 3, 0.8, z1 - z0 + 2.4, CONC_ESC, M.Concrete); V(x0 - 0.4, h - 2.6, z0, 0.4, 2.6, z1 - z0, OLIVA, M.Metal)
		for k = 0, 2 do V(x0 + 0.2, h - 3.4, z0 + 1.6 + k * 13, 1, 1.4, 11, FERRO_CL, M.CorrodedMetal) end -- portas de enrolar recolhidas
		placa("GARAGEM", 50, 17.4, 58.2, 0.3, OLIVA)
		caminhao(82, 63, true) -- no fundo, com a carroceria aberta para o meio
		-- vala de conserto: o carro no cavalete sem rodas, ferramentas e tambores
		S(62, 1.8, 90, 13, 1.6, 6, OLIVA, M.CorrodedMetal); S(66, 3.4, 90.4, 6, 2, 5.2, OLIVA_ESC, M.CorrodedMetal); for _, x in { 63, 73 } do for _, z in { 90.6, 94.4 } do S(x, 0.2, z, 1, 1.6, 1, FERRO, M.Metal) end end
		V(66.4, 4, 90.3, 5.2, 1.1, 5.4, PRETO)
		mesa(55, 0.2, 95.6, 6, 3, 3.2, MADEIRA); S(84, 0.2, 85, 6.6, 3.2, 3, MADEIRA, M.Wood); V(56, 3.4, 96.4, 1.6, 0.4, 0.5, VERMELHO, M.Metal); V(58.4, 3.4, 97, 1.8, 0.25, 0.3, FERRO_CL, M.Metal)
		V(62, 6, 98.7, 12, 4.4, 0.3, MADEIRA_ESC, M.Wood); for k = 0, 6 do V(63 + k * 1.5, 7 + (k % 3) * 0.6, 98.5, 0.3, 1.6, 0.2, FERRO_CL, M.Metal) end -- painel de ferramentas
		for k = 0, 3 do V(88, 0.2 + k * 0.9, 80, 3, 0.85, 3, PRETO, M.SmoothPlastic) end -- pilha de pneus
		pneu(86.4, 0.2, 98, 3, 0.9)
		for k = 0, 4 do S(87 + (k % 2) * 2, 0.2, 90 + math.floor(k / 2) * 2, 1.8, 2.8, 1.8, if k % 3 == 0 then VERMELHO else OLIVA_ESC, M.Metal) end
		V(68, 0.22, 78, 7, 0.03, 5, hex("#2c2a28")); V(58, 0.22, 88, 4, 0.03, 3, hex("#2c2a28")) -- óleo
		em(mod.suprimentos, 58, 0.25, 92.5); em(mod.suprimentos, 86, 3.45, 86.5); arma("longa", 85.3, 3.15, 77); em(mod.municao, 70, 0.25, 70)
		ninho(66, 82, 0.25, true)
		caminhao(39.4, 98, false) -- outro, largado do lado de fora
		em(mod.suprimentos, 42.6, 3.15, 109)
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
		-- estantes de fuzis nas paredes, com armas de enfeite em pé (umas faltando)
		local function estante(x: number, z: number, comp: number)
			S(x, y, z, comp, 0.8, 2, MADEIRA_ESC, M.Wood); S(x, y + 0.8, if z < 130 then z else z + 1.6, comp, 5.6, 0.4, OLIVA, M.Wood); V(x, y + 4.4, z + 0.4, comp, 0.3, 1.2, MADEIRA, M.Wood)
			for k = 0, math.floor(comp / 1.3) - 1 do
				if r(0, 1) < 0.35 then continue end
				local a = x + 0.4 + k * 1.3
				V(a, y + 0.8, z + 0.8, 0.35, 1.4, 0.7, MADEIRA, M.Wood); V(a + 0.03, y + 2.1, z + 0.8, 0.3, 1.8, 0.55, PRETO, M.Metal); V(a + 0.08, y + 3.8, z + 0.95, 0.18, 1.7, 0.2, FERRO, M.Metal)
			end
		end
		estante(54, 120.1, 15); estante(72, 120.1, 15); estante(54, 147.8, 15); estante(72, 147.8, 15)
		-- mesas do meio com armas, pilhas de caixas de munição
		mesa(59, y, 131, 5, 7.5, 3.2, MADEIRA); mesa(68, y, 131, 5, 7.5, 3.2, MADEIRA)
		for k = 0, 5 do caixote(54 + (k % 3) * 3.4, y + math.floor(k / 3) * 1.7, 125, 3, 1.6, 2) end
		for k = 0, 3 do caixote(54 + (k % 2) * 3.4, y + math.floor(k / 2) * 1.7, 143, 3, 1.6, 2, VERMELHO) end
		-- jaula no fundo com a arma pesada (a grade tem a porta arrombada)
		for z = 121, 148.4, 1.3 do if z < 131 or z > 137 then V(79, y, z, 0.25, 12, 0.25, FERRO, M.Metal) end end
		for _, yy in { 0.5, 6, 12 } do V(78.9, yy, 120, 0.45, 0.4, 11, FERRO, M.Metal); V(78.9, yy, 137, 0.45, 0.4, 13, FERRO, M.Metal) end
		table.insert(mod.grade, { o = Vector3.new(78.9, y, 120), s = Vector3.new(0.45, 12, 11), c = FERRO }); table.insert(mod.grade, { o = Vector3.new(78.9, y, 137), s = Vector3.new(0.45, 12, 13), c = FERRO })
		V(74, y + 0.05, 131.5, 5, 0.25, 5, FERRO, M.Metal)
		S(84, y, 130, 4, 2.6, 9, OLIVA_ESC, M.Metal); V(83.9, y + 2.6, 129.9, 4.2, 0.2, 9.2, VERMELHO, M.Metal)
		for k = 0, 2 do S(82 + k * 2.6, y, 122.6, 2, 5.4, 1.2, OLIVA, M.Metal); V(82.5 + k * 2.6, y + 5.4, 122.7, 1, 0.7, 1, hex("#8a3a2a"), M.Metal) end
		arma("pesada", 86, 3.35, 134.5); arma("longa", 61.5, 3.75, 133); arma("longa", 70.5, 3.75, 136); arma("leve", 61.5, 3.75, 137); arma("granada", 70.5, 3.75, 132); arma("longa", 74, y, 124.6)
		em(mod.municao, 66, y, 126); em(mod.municao, 66, y, 144); em(mod.municao, 57, y, 140.5); em(mod.municao, 82, y, 143); em(mod.acessorios, 76, y, 144); em(mod.acessorios, 82, y, 127)
		ninho(65, 141, y, true)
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
			for q = 0, 2 do V(x + 0.4 + q * 0.7, y0 + 4.3, 153.93, 0.35, 0.35, 0.1, ({ VERMELHO, AMARELO, hex("#4f9a4a") })[(k + q) % 3 + 1]) end
			V(x + 0.3, y0 + 3.4, 153.94, 2.2, 0.5, 0.1, hex("#24404a"), M.Glass)
			if k % 2 == 0 then S(x + 0.6, y0, 150, 1.6, 1.8, 1.6, PRETO, M.Fabric); V(x + 0.6, y0 + 1.8, 149.8, 1.6, 2, 0.3, PRETO, M.Fabric) end
		end
		S(-30.8, y0, 131, 2.2, 6, 8, FERRO_CL, M.Metal); em(mod.suprimentos, -14, y0, 148); em(mod.acessorios, -20, y0, 138); arma("leve", -12.6, 3.55, 153.4)
		-- mapas: mesa com a maquete do mapa (a escola no meio e as 6 ruas) e o quadro
		S(13, y0, 138, 13, 3, 11, MADEIRA_ESC, M.Wood); V(13.3, y0 + 3, 138.3, 12.4, 0.06, 10.4, hex("#a89c78"))
		V(18.9, y0 + 3.06, 142.9, 1.2, 0.5, 1.2, hex("#3d6e8f")); for k = 0, 2 do V(19.4, y0 + 3.06, 139 + k * 3.2, 0.25, 0.05, 2.6, PRETO); V(14.5 + k * 3.7, y0 + 3.06, 141.6 + k * 1.1, 2.8, 0.05, 0.25, PRETO); V(14.5 + k * 3.7, y0 + 3.06, 144.6 - k * 1.1, 2.8, 0.05, 0.25, PRETO) end
		for k = 0, 5 do V(14.6 + k * 1.9, y0 + 3.06, 139.4 + (k * 5) % 8, 0.35, 0.7, 0.35, if k % 2 == 0 then VERMELHO else AMARELO) end
		for k = 0, 3 do S(12 + k * 4, y0, 135, 1.8, 1.8, 1.8, OLIVA, M.Fabric) end
		em(mod.municao, 28, y0, 152); em(mod.suprimentos, 10, y0, 154); arma("leve", 24, 3.6, 147)
		-- coronel: mesa grande, cofre, estante, poltrona, quadro
		mesa(-24, y1, 146, 9, 4, 3, MADEIRA_ESC); S(-21, y1, 151, 2.6, 2, 2.4, VERMELHO, M.Fabric); V(-21, y1 + 2, 153, 2.6, 2.6, 0.5, VERMELHO, M.Fabric); V(-22, y1 + 3, 147, 2, 0.1, 1.4, BRANCO); V(-17.4, y1 + 3, 147.4, 0.5, 1.4, 0.5, AMARELO, M.Metal)
		S(-31, y1, 132, 2, 8, 7, MADEIRA_ESC, M.Wood); for p = 0, 3 do for q = 0, 4 do V(-29.1, y1 + 0.6 + p * 1.9, 132.4 + q * 1.3, 0.2, 1.3, 1, ({ VERMELHO, OLIVA, CREME })[(p + q) % 3 + 1]) end end
		S(-13, y1, 153.4, 3.4, 4, 3.2, FERRO, M.Metal); V(-11.7, y1 + 1.8, 153.2, 0.8, 0.8, 0.3, FERRO_CL, M.Metal)
		V(-28, y1 + 0.02, 144, 16, 0.04, 9, hex("#6e2f2a"), M.Fabric)
		arma("longa", -18, y1 + 3.05, 147.6); em(mod.curas, -12, y1, 150); em(mod.municao, -26, y1, 138)
		-- oficiais: camas, armários
		for k = 0, 2 do local z = 131 + k * 8.4; S(26, y1 + 1, z, 5, 0.8, 3.6, OLIVA, M.Fabric); V(29.4, y1 + 1.8, z + 0.3, 1.4, 0.4, 3, BRANCO, M.Fabric); V(26, y1, z + 0.2, 0.3, 1, 3.2, FERRO, M.Metal); V(30.6, y1, z + 0.2, 0.3, 2.6, 3.2, FERRO, M.Metal); S(27.6, y1, z + 4.2, 3.2, 6.4, 2, FERRO_CL, M.Metal) end
		mesa(12, y1, 151, 6, 3.4, 3, MADEIRA)
		em(mod.suprimentos, 15, y1 + 3.05, 152.6); em(mod.curas, 22, y1, 140); em(mod.acessorios, 11, y1, 132)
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
		-- blindado: casco, torre com canhão, lagartas, sacos
		local x, z = -30, 72
		S(x, 1.4, z, 9, 2.6, 17, OLIVA, M.Metal); S(x + 0.6, 4, z + 2, 7.8, 0.8, 13, OLIVA_ESC, M.Metal); S(x + 1.4, 4.8, z + 5, 6.2, 2.4, 7, OLIVA, M.Metal); S(x + 2.6, 7.2, z + 8, 2.6, 0.7, 2.6, OLIVA_ESC, M.Metal)
		S(x + 4, 5.6, z - 6, 0.9, 0.9, 11, OLIVA_ESC, M.Metal); V(x + 3.8, 5.4, z - 7, 1.3, 1.3, 1.6, FERRO, M.Metal); V(x + 3.4, 5.2, z + 4, 2.1, 1.7, 1.1, OLIVA_ESC, M.Metal)
		for _, dx in { -1.3, 8.1 } do
			S(x + dx, 0.2, z - 0.4, 2.2, 3, 17.8, PRETO, M.Metal); V(x + dx - 0.1, 3.2, z - 0.8, 2.4, 0.4, 18.6, OLIVA_ESC, M.Metal)
			for k = 0, 5 do V(x + dx - 0.12, 0.7, z + 0.4 + k * 2.9, 2.44, 2, 2, OLIVA, M.Metal) end
			for k = 0, 11 do V(x + dx - 0.05, 0.1, z + k * 1.45, 2.3, 0.2, 0.7, FERRO, M.Metal) end
		end
		V(x + 6, 7.2, z + 6, 0.12, 7, 0.12, PRETO, M.Metal); V(x + 1, 3.8, z - 0.1, 1.2, 0.9, 0.3, hex("#e8dfc0"), M.Glass); V(x + 6.8, 3.8, z - 0.1, 1.2, 0.9, 0.3, hex("#e8dfc0"), M.Glass)
		-- barracas de campanha, caixotes e tralha
		for k = 0, 2 do
			local bx, bz = 14, 64 + k * 13
			for q = 0, 3 do S(bx + q * 1.3, q * 1.7, bz, 11 - q * 2.6, 1.7, 0.3, LONA, M.Fabric); V(bx + q * 1.3, q * 1.7, bz, 1.3, 1.75, 9, LONA:Lerp(OLIVA_ESC, 0.15), M.Fabric); V(bx + 11 - (q + 1) * 1.3, q * 1.7, bz, 1.3, 1.75, 9, LONA:Lerp(OLIVA_ESC, 0.15), M.Fabric) end
			V(bx + 5.2, 6.7, bz - 0.2, 0.6, 0.4, 9.4, MADEIRA_ESC, M.Wood)
			V(bx + 2, 0.15, bz + 1.6, 3, 0.5, 6.4, OLIVA, M.Fabric)
		end
		em(mod.suprimentos, 20.5, 0.2, 69); em(mod.curas, 20.5, 0.2, 82); em(mod.municao, 20.5, 0.2, 95)
		caixote(-16, 0.14, 62, 4, 2.4, 2.6); caixote(-15.4, 2.54, 62.2, 3, 1.7, 2.2); caixote(-11, 0.14, 63, 3, 1.8, 2.2)
		arma("granada", -9.5, 2, 64.1); em(mod.suprimentos, -13, 0.2, 68)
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
