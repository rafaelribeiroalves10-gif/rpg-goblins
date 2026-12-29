--!strict
-- O que fecha o mapa da escola: um anel de prédios altos e encostados (MargemModelo.fecha) em volta da cidade inteira.
--   O contorno passa logo atrás das ruas menores de fora e avança para dar a volta no fim de cada rua, na favela, no
--   quartel e na beira do rio; no rio, duas comportas tapam a água de lado a lado.
-- FechoModelo.dentro diz se um ponto está do lado de dentro: entulho e zumbi só nascem lá.
local FabricaModelo = require(script.Parent.FabricaModelo)
local MargemModelo = require(script.Parent.MargemModelo)
local Moveis = require(script.Parent.MoveisModelo)
local QuartelModelo = require(script.Parent.QuartelModelo)
local RuasModelo = require(script.Parent.RuasModelo)

local FechoModelo = {}

export type Pedaco = { nome: string, giro: number, mod: FabricaModelo.Modelo }

local ANEL = 552 -- distância do centro, no meio de cada fatia entre duas ruas
local RIO_X = 350 -- comportas (no eixo do rio)
-- quanto o contorno avança em cada rua: x de um lado, x do outro, até onde
local PONTAS: { { number } } = {
	{ -46, 46, 684 }, { -46, 46, 684 }, { -46, 46, 684 }, { -RIO_X, RIO_X, 700 },
	{ -184, 102, 894 }, { -QuartelModelo.X - 9, QuartelModelo.X + 9, QuartelModelo.Z + QuartelModelo.FUNDO + 13 },
}
-- os cantos, em volta; `lado` do trecho que sai de cada canto: 1 e 3 = laterais da ponta, 2 = o fim, 4 = a fatia
type Canto = { p: Vector3, rua: number, lado: number }
local cantos: { Canto } = {}
for i, f in PONTAS do
	local function z0(x: number): number return (ANEL - math.abs(x) * 0.5) / math.cos(math.pi / 6) end
	for k, q in { { f[1], z0(f[1]) }, { f[1], f[3] }, { f[2], f[3] }, { f[2], z0(f[2]) } } do
		table.insert(cantos, { p = RuasModelo.ponto(i, q[1], q[2]), rua = i, lado = k })
	end
end

-- `p` está dentro do contorno, a pelo menos `m` studs dele?
function FechoModelo.dentro(p: Vector3, m: number): boolean
	local dentro = false
	for k, c in cantos do
		local a, b = c.p, cantos[k % #cantos + 1].p
		if (a.Z > p.Z) ~= (b.Z > p.Z) and p.X < (b.X - a.X) * (p.Z - a.Z) / (b.Z - a.Z) + a.X then dentro = not dentro end
		local dx, dz = b.X - a.X, b.Z - a.Z
		local t = math.clamp(((p.X - a.X) * dx + (p.Z - a.Z) * dz) / (dx * dx + dz * dz), 0, 1)
		if (a.X + dx * t - p.X) ^ 2 + (a.Z + dz * t - p.Z) ^ 2 < m * m then return false end
	end
	return dentro
end

-- o anel de prédios, um retângulo por trecho (para ninguém construir em cima)
function FechoModelo.areas(): { { giro: number, x0: number, z0: number, x1: number, z1: number } }
	local L = {}
	for k, c in cantos do
		local a, b = c.p, cantos[k % #cantos + 1].p
		local d = b - a
		local giro, m = math.atan2(d.X, d.Z), (a + b) / 2
		local x, z, l = m.X * math.cos(giro) - m.Z * math.sin(giro), m.X * math.sin(giro) + m.Z * math.cos(giro), d.Magnitude / 2
		table.insert(L, { giro = giro, x0 = x - 1, x1 = x + 1, z0 = z - l, z1 = z + l })
	end
	return L
end

local hex = Color3.fromHex
local M = Enum.Material
local function comportas(): Pedaco
	local o = FabricaModelo.obra(616)
	local S, V, r = o.S, o.V, o.r
	local CONC, CONC_ESC, FERRUGEM, FERRO, AMARELO = hex("#8d877d"), hex("#635f58"), hex("#7a4a2e"), hex("#3a3d41"), hex("#d8a62a")
	local de, ate = RuasModelo.RIO.de - 2, RuasModelo.RIO.ate + 4
	for _, l in { -1, 1 } do
		local x = if l > 0 then RIO_X else -RIO_X - 6 -- 6 de espessura, para fora
		local cara = if l > 0 then x - 0.3 else x + 6
		local n, w = 5, (ate - de) / 5
		S(x, 11, de, 6, 3, ate - de, CONC, M.Concrete)
		for k = 0, n do local z = math.clamp(de + k * w - 2, de, ate - 4); S(x - 1, -21, z, 8, 37, 4, CONC, M.Concrete); V(x - 1.2, 16, z - 0.2, 8.4, 0.6, 4.4, CONC_ESC, M.Concrete) end
		for k = 0, n - 1 do
			local z = de + k * w + 1.5
			S(x + 1.5, -21, z, 3, 32.5, w - 2.5, FERRUGEM:Lerp(CONC_ESC, r(0, 0.5)), M.CorrodedMetal) -- a chapa
			local fx = if l > 0 then x + 1.1 else x + 4.5
			for y = -6, 9, 3 do V(fx, y, z, 0.4, 0.5, w - 2.5, FERRO, M.Metal) end; for j = 1, 2 do V(fx, -9, z + j * (w - 2.5) / 3, 0.4, 20, 0.5, FERRO, M.Metal) end
			V(cara, 12, z + 3, 0.3, 1.2, w - 8, AMARELO, M.Metal)
			local _, T = Moveis.pincel(o.mod.inclinado, CFrame.new(x + 3, 14, z + (w - 2.5) / 2)); T(0, 1, 0, 1.6, 2, 2, FERRO, M.Metal); Moveis.cilindro(T, 0, 3, 0, 0.5, 2.6, "y", hex("#7d838a"), M.Metal); Moveis.cilindro(T, 0, 2.4, 0, 2.2, 0.3, "y", hex("#a83228"), M.Metal)
		end
	end
	return { nome = "COMPORTAS DO RIO", giro = RuasModelo.giro(RuasModelo.RIO.rua), mod = o.mod }
end

function FechoModelo.montar(): { Pedaco }
	local lista: { Pedaco } = { comportas() }
	for k, c in cantos do
		local a, b = c.p, cantos[k % #cantos + 1].p
		local rio = c.rua == RuasModelo.RIO.rua
		if rio and c.lado == 2 then continue end -- a outra margem já fecha
		local d = b - a
		-- z do trecho = para fora do mapa; x = ao longo dele
		local fora = Vector3.new(d.Z, 0, -d.X).Unit
		if fora:Dot((a + b) / 2) < 0 then fora = -fora end
		if c.lado == 1 or c.lado == 3 then -- lateral de uma ponta: para fora é o lado de lá do meio dela
			local eixo = RuasModelo.ponto(c.rua, if c.lado == 1 then -1 else 1, 0)
			if fora:Dot(eixo) < 0 then fora = -fora end
		end
		local giro = math.atan2(fora.X, fora.Z)
		local ex = Vector3.new(math.cos(giro), 0, -math.sin(giro))
		local xa, xb, z = a:Dot(ex), b:Dot(ex), a:Dot(fora)
		if rio and c.lado ~= 4 then -- a lateral do rio para na beira da água, onde começa a comporta
			local g = RuasModelo.ponto(c.rua, 0, 1)
			local alvo = if c.lado == 1 then b else a
			local corta = alvo - g * (alvo:Dot(g) - RuasModelo.RIO.de + 1)
			if c.lado == 1 then xb = corta:Dot(ex) else xa = corta:Dot(ex) end
		elseif c.lado == 2 then -- cobre as quinas do fim
			if xa < xb then xa, xb = xa - 14, xb + 14 else xa, xb = xa + 14, xb - 14 end
		end
		local x, fim = math.min(xa, xb), math.max(xa, xb)
		local o = FabricaModelo.obra(8800 + k * 57)
		local n = math.max(1, math.floor((fim - x) / 27 + 0.5))
		local antes = 0
		for q = 1, n do
			local ate = if q == n then fim else x + (fim - x) / (n - q + 1) + o.r(-3, 3)
			local h = o.r(18, 40)
			if math.abs(h - antes) < 3 then h += 5 end
			antes = h
			MargemModelo.fecha(o, x, z, ate - x, 14, h, "-Z", o.r(0, 1) < 0.3)
			x = ate
		end
		table.insert(lista, { nome = `FECHO {k}`, giro = giro, mod = o.mod })
	end
	return lista
end

return FechoModelo
