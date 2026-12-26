--!strict
-- O elevado (viaduto) da cidade: passa por cima da rua x = -130, de sul a norte (origem = o meio da rua, z = 0 no mapa).
--   Tabuleiro de 18 de largura a 14 de altura, de z = -250 a z = 100, com uma rampa em cada ponta (40 de comprimento,
--   WedgePart) descendo para a própria rua. As ruas de z = -105, -55 e 55 passam por baixo. Pilares no meio da rua com
--   a viga em T, fora dos cruzamentos (a rua de baixo continua com as duas mãos livres), pichados e manchados.
--   Em cima: faixa amarela, faixas de borda, juntas de dilatação, mureta de concreto, postes altos, carros largados,
--   o ônibus que atravessou a mureta e ficou pendurado para fora (loot) e o pórtico verde CENTRO.
--   O vão entre z = 10 e 35 DESABOU: caiu inclinado, uma ponta na rua e a outra ainda presa em cima — virou uma rampa
--   para subir no elevado pelo meio (com um carro esmagado embaixo, vergalhões e entulho). Do outro lado ficou a
--   beirada quebrada, 14 de altura.
--   Embaixo do elevado: o acampamento de quem morava ali (barracas, colchões, papelão, tambor de fogo, carrinho de
--   supermercado, varal entre os pilares) com loot.
-- O sorteio é fixo (semente), então o jogo e a galeria montam igual.
local Types = require(script.Parent.Types)
local Moveis = require(script.Parent.MoveisModelo)
local CarroModelo = require(script.Parent.CarroModelo)

type Caixa = Types.Caixa
type Cunha = Types.Cunha
type Fn = (number, number, number, number, number, number, Color3, Enum.Material?) -> ()
type Sorteio = (number?, number?) -> number
export type Modelo = { solido: { Caixa }, visual: { Caixa }, escadas: { Caixa }, loot: { Vector3 }, movel: Moveis.Lista?, abrir: Moveis.Abres?, cunhas: { Cunha }?,
	carros: { CarroModelo.Vaga }? }

local ViadutoModelo = {}

local hex = Color3.fromHex
local M = Enum.Material

local MEIA, ALT, ESP = 9, 14, 1.5 -- meia largura do tabuleiro, altura do topo, espessura
local Z0, Z1, RAMPA = -250, 100, 40 -- onde o tabuleiro começa e acaba; comprimento das rampas
local Q0, Q1 = 10, 35 -- o vão que desabou
ViadutoModelo.ALTURA = ALT
ViadutoModelo.TRECHO = { Z0 - RAMPA, Z1 + RAMPA }
local CRUZAMENTOS = { -105, -55, 55 } -- ruas que passam por baixo (nada de pilar nelas)

local ASFALTO, CONCRETO, CONCRETO2 = hex("#3c3936"), hex("#a39c90"), hex("#8d877d")
local AMARELO, BRANCO, PRETO, METAL, FERRO = hex("#c9a23a"), hex("#d8d4c8"), hex("#1c1c1e"), hex("#8d9296"), hex("#5a3a26")
local VIVAS = { hex("#b3392c"), hex("#3d6e8f"), hex("#d9a43a"), hex("#4f7a3a"), hex("#7a4a8a"), hex("#c96a2a"), hex("#2f8a7a") }
local CINZAS = { hex("#8d877d"), hex("#a39c90"), hex("#6f6a63"), hex("#b5ad9f") }

local FONTE: { [string]: { string } } = {
	C = { "111", "100", "100", "100", "111" }, E = { "111", "100", "110", "100", "111" }, N = { "110", "101", "101", "101", "101" },
	T = { "111", "010", "010", "010", "010" }, R = { "110", "101", "110", "101", "101" }, O = { "111", "101", "101", "101", "111" },
}

local function sorteador(semente: number): Sorteio
	local s = semente
	return function(a: number?, b: number?): number
		s = (s * 1103515245 + 12345) % 2147483648
		local r = s / 2147483648
		if a and b then return a + (b - a) * r end
		return r
	end
end
local function cor(r: Sorteio, lista: { Color3 }): Color3
	return lista[math.floor(r(1, #lista + 0.99))]
end

function ViadutoModelo.montar(): Modelo
	local cunhas: { Cunha } = {}
	local carros: { CarroModelo.Vaga } = {}
	local mod: Modelo = { solido = {}, visual = {}, escadas = {}, loot = {}, cunhas = cunhas, carros = carros }
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function W(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, sobe: string)
		table.insert(cunhas, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = M.Asphalt, sobe = sobe })
	end
	local r = sorteador(1313)

	-- texto numa placa que olha para -Z (quem vem do sul lê: as letras correm para -X)
	local function texto(txt: string, z: number, xc: number, y: number, p: number, c: Color3)
		local n = #txt
		local ini = xc + (n * 4 - 1) * p / 2
		for k = 1, n do
			local g = FONTE[string.sub(txt, k, k)]
			if g then
				for lin = 1, 5 do
					local t = g[lin]
					local col = 1
					while col <= 3 do
						if string.sub(t, col, col) == "1" then
							local c1 = col
							while c1 < 3 and string.sub(t, c1 + 1, c1 + 1) == "1" do c1 += 1 end
							B(ini - ((k - 1) * 4 + c1) * p, y + (5 - lin) * p, z - p * 0.5, (c1 - col + 1) * p, p, p * 0.5, c, M.SmoothPlastic)
							col = c1 + 1
						else
							col += 1
						end
					end
				end
			end
		end
	end

	-- carro abandonado (Shared/CarroModelo) apoiado em y: comprido em Z (eixoZ) ou X; frente para +/- (sentido)
	local function carro(x: number, y: number, z: number, eixoZ: boolean, sentido: number, estado: string)
		local tp = (function(): string
			local q = r()
			return if q < 0.34 then "seda" elseif q < 0.6 then "hatch" elseif q < 0.75 then "picape" elseif q < 0.86 then "kombi" elseif q < 0.95 then "taxi" else "policia"
		end)()
		local cc = cor(r, CarroModelo.CORES)
		local m = CarroModelo.montar(tp, cc, estado, r)
		table.insert(carros, CarroModelo.colocar(mod.solido, mod.visual, m, x, y, z, not eixoZ, sentido, tp, estado, cc))
	end

	local yb = ALT - ESP -- embaixo do tabuleiro
	-- ===== rampas e tabuleiro =====
	W(-MEIA, 0, Z0 - RAMPA, 2 * MEIA, ALT, RAMPA, ASFALTO, "+Z")
	W(-MEIA, 0, Z1, 2 * MEIA, ALT, RAMPA, ASFALTO, "-Z")
	for _, tr in { { Z0, Q0 }, { Q1, Z1 } } do
		local a0, a1 = tr[1], tr[2]
		S(-MEIA, yb, a0, 2 * MEIA, ESP, a1 - a0, ASFALTO, M.Asphalt)
		B(-MEIA - 0.3, yb - 0.6, a0, 0.3, ESP + 0.6, a1 - a0, CONCRETO, M.Concrete); B(MEIA, yb - 0.6, a0, 0.3, ESP + 0.6, a1 - a0, CONCRETO, M.Concrete) -- faces laterais
		B(-6.5, yb - 1.2, a0, 1.2, 1.2, a1 - a0, CONCRETO2, M.Concrete); B(5.3, yb - 1.2, a0, 1.2, 1.2, a1 - a0, CONCRETO2, M.Concrete) -- vigas
		B(-0.45, ALT, a0, 0.3, 0.03, a1 - a0, AMARELO, M.SmoothPlastic); B(0.15, ALT, a0, 0.3, 0.03, a1 - a0, AMARELO, M.SmoothPlastic)
		B(-MEIA + 1.3, ALT, a0, 0.3, 0.03, a1 - a0, BRANCO, M.SmoothPlastic); B(MEIA - 1.6, ALT, a0, 0.3, 0.03, a1 - a0, BRANCO, M.SmoothPlastic)
		for z = a0 + 12, a1 - 2, 25 do B(-MEIA, ALT, z, 2 * MEIA, 0.03, 0.25, PRETO, M.SmoothPlastic) end -- juntas
		for _ = 1, math.floor((a1 - a0) / 35) do B(r(-7, 4), ALT, r(a0 + 2, a1 - 4), r(1.2, 3), 0.03, r(1, 2.5), hex("#2e2b29"), M.Asphalt) end -- buracos
	end
	-- mureta de concreto dos dois lados (com o buraco por onde o ônibus passou)
	local ONIBUS_Z = -150
	for _, tr in { { Z0, ONIBUS_Z - 3 }, { ONIBUS_Z + 4, Q0 }, { Q1, Z1 } } do
		S(-MEIA, ALT, tr[1], 0.8, 1.1, tr[2] - tr[1], CONCRETO, M.Concrete)
	end
	for _, tr in { { Z0, Q0 }, { Q1, Z1 } } do S(MEIA - 0.8, ALT, tr[1], 0.8, 1.1, tr[2] - tr[1], CONCRETO, M.Concrete) end
	-- ===== pilares em T (fora dos cruzamentos e do vão que caiu) =====
	local z = Z0 + 10
	while z <= Z1 - 8 do
		local livre = true
		for _, cz in CRUZAMENTOS do if math.abs(z - cz) < 13 then livre = false end end
		if z >= Q0 - 2 and z <= Q1 - 3 then livre = false end -- o pilar do vão que caiu foi junto
		if livre then
			S(-1.2, 0, z - 1.2, 2.4, yb - 1.5, 2.4, CONCRETO, M.Concrete)
			S(-MEIA + 1, yb - 1.5, z - 1.5, 2 * MEIA - 2, 1.5, 3, CONCRETO2, M.Concrete) -- a viga do T
			B(-1.25, 0, z + 0.3, 0.05, r(3, 8), 0.5, hex("#5a5248"), M.SmoothPlastic) -- escorrido
			if r() < 0.6 then -- pichação
				local lado = if r() < 0.5 then -1.25 else 1.2
				B(lado, r(0.6, 1.5), z - 1, 0.05, r(1, 2), r(1.2, 2), cor(r, VIVAS), M.SmoothPlastic)
				B(lado, r(2.2, 3.2), z - 1.1, 0.06, 0.25, 2.2, PRETO, M.SmoothPlastic)
			end
		end
		z += 25
	end
	-- ===== postes altos em cima =====
	local lado = 1
	for pz = Z0 + 8, Z1 - 4, 32 do
		if pz > Q0 - 3 and pz < Q1 + 3 then continue end
		local px = lado * (MEIA - 0.4)
		B(px - 0.3, ALT + 1.1, pz, 0.6, 9, 0.6, METAL, M.Metal)
		B(if lado > 0 then px - 3 else px, ALT + 9.6, pz + 0.1, 3, 0.4, 0.4, METAL, M.Metal)
		B(if lado > 0 then px - 3.6 else px + 2.4, ALT + 9.2, pz - 0.3, 1.2, 0.5, 1.2, BRANCO, M.SmoothPlastic)
		lado = -lado
	end
	-- ===== pórtico verde CENTRO (para quem vai para o norte) =====
	do
		local gz = -205
		S(-MEIA, ALT, gz, 0.8, 9, 0.8, METAL, M.Metal); S(MEIA - 0.8, ALT, gz, 0.8, 9, 0.8, METAL, M.Metal)
		B(-MEIA, ALT + 9, gz, 2 * MEIA, 0.8, 0.8, METAL, M.Metal)
		B(-5, ALT + 5.6, gz - 0.3, 10, 3.2, 0.3, hex("#2f6a3a"), M.SmoothPlastic)
		texto("CENTRO", gz - 0.3, 0, ALT + 6.3, 0.36, BRANCO)
	end
	-- ===== carros largados em cima e o ônibus pendurado =====
	for _, c in { { 4.5, -225 }, { -4.5, -190 }, { 4.5, -120 }, { -4, -80 }, { 4.5, -20 }, { -4.5, 60 }, { 4.5, 85 } } do
		local q = r()
		carro(c[1], ALT, c[2], true, if c[1] > 0 then 1 else -1, if q < 0.25 then "queimado" elseif q < 0.45 then "batido" elseif q < 0.6 then "aberto" else "largado")
	end
	carro(-1, ALT, -45, false, 1, "batido") -- rodou e parou atravessado
	table.insert(mod.loot, Vector3.new(-1, ALT, -48.5))
	do -- o ônibus que furou a mureta: metade para fora do elevado (escalado 1,5 a partir da beirada: 10 x 2,6 m)
		local n0s, n0v = #mod.solido, #mod.visual
		local bz = ONIBUS_Z - 2.5
		S(-MEIA - 11, ALT + 0.6, bz, 22, 6.2, 5.4, hex("#c9a23a"), M.Metal)
		B(-MEIA - 10, ALT + 3.4, bz - 0.1, 20, 1.8, 5.6, hex("#2a3238"), M.Glass)
		B(-MEIA - 11, ALT + 2.6, bz - 0.05, 22, 0.4, 5.5, hex("#3d6e8f"), M.SmoothPlastic)
		for _, w in { -MEIA - 9, -MEIA + 6.5 } do B(w, ALT, bz - 0.2, 2.2, 1.8, 0.4, PRETO, M.SmoothPlastic); B(w, ALT, bz + 5.2, 2.2, 1.8, 0.4, PRETO, M.SmoothPlastic) end
		local piv = Vector3.new(-MEIA, ALT, bz + 2.7)
		local function esc(lista: { Caixa }, n0: number)
			for i = n0 + 1, #lista do
				local b = lista[i]
				lista[i] = { o = piv + (b.o - piv) * 1.5, s = b.s * 1.5, c = b.c, mat = b.mat, carro = b.carro }
			end
		end
		esc(mod.solido, n0s)
		esc(mod.visual, n0v)
		for _ = 1, 5 do B(r(-MEIA - 2, -MEIA + 1), r(0, 2), r(bz - 2, bz + 6), r(0.6, 1.6), r(0.4, 1), r(0.6, 1.6), CONCRETO, M.Concrete) end -- pedaços da mureta lá embaixo
		table.insert(mod.loot, Vector3.new(-MEIA + 2, ALT, bz + 2.7))
	end
	-- ===== o vão que desabou: virou uma rampa da rua até o elevado =====
	W(-MEIA, 0, Q0, 2 * MEIA, ALT, Q1 - Q0, ASFALTO, "+Z")
	B(-MEIA - 0.3, 0, Q0, 0.3, 1, Q1 - Q0, CONCRETO, M.Concrete); B(MEIA, 0, Q0, 0.3, 1, Q1 - Q0, CONCRETO, M.Concrete)
	for _, zb in { Q0, Q1 } do -- vergalhões nas duas beiradas
		local a = -MEIA + r(0.3, 1)
		while a < MEIA do
			local Lf = r(0.6, 2.6)
			B(a, yb + r(0.2, 1.2), if zb == Q0 then zb else zb - Lf, 0.14, 0.14, Lf, FERRO, M.CorrodedMetal)
			a += r(0.8, 2)
		end
	end
	for _ = 1, 16 do -- entulho em volta
		local s = r(0.8, 3)
		local ex = (if r() < 0.5 then -1 else 1) * r(MEIA, MEIA + 6)
		if r() < 0.4 then S(ex - s / 2, 0, r(Q0 - 6, Q1 + 4), s, r(0.5, 1.6), s, cor(r, CINZAS), M.Concrete)
		else B(ex - s / 2, 0, r(Q0 - 6, Q1 + 4), s, r(0.4, 1.2), s, cor(r, CINZAS), M.Concrete) end
	end
	-- o carro esmagado (só o pedaço que aparece para fora do lado)
	B(MEIA, 0.4, Q0 + 2, 2.4, 0.9, 8, hex("#8a2a24"), M.CorrodedMetal); B(MEIA + 0.4, 0, Q0 + 3, 1.6, 1.4, 0.4, PRETO, M.SmoothPlastic)
	table.insert(mod.loot, Vector3.new(MEIA + 3, 0, Q0 + 5))

	-- ===== embaixo do elevado: o acampamento =====
	do
		local a0 = -42 -- entre a rua z = -55 e o vão que caiu
		for k, tz in { a0 + 2, a0 + 14 } do -- barracas de lona
			local tx = if k == 1 then -6 else 2
			S(tx, 0, tz, 4.5, 2.6, 5, if k == 1 then hex("#3d6e8f") else hex("#4f7a3a"), M.Fabric)
			B(tx + 0.5, 2.6, tz + 0.5, 3.5, 0.8, 4, if k == 1 then hex("#2f5a7a") else hex("#3f6a2a"), M.Fabric)
			B(tx - 0.05, 0, tz + 1.5, 0.1, 1.8, 2, PRETO, M.Fabric)
		end
		for k = 0, 2 do B(r(-7, 5), 0, a0 + 7 + k * 2.6, 2.2, 0.5, 4.2, cor(r, { hex("#c9c2b5"), hex("#a89c8c"), hex("#8a7a5a") }), M.Fabric) end -- colchões
		for _ = 1, 6 do B(r(-7, 6), 0, r(a0, a0 + 24), r(1.5, 3), 0.15, r(1.5, 3), hex("#a8865a"), M.Cardboard) end -- papelão
		S(4, 0, a0 + 8, 1.6, 2.4, 1.6, hex("#6e4a32"), M.CorrodedMetal); B(4.2, 2.4, a0 + 8.2, 1.2, 0.3, 1.2, hex("#c96a2a"), M.Neon) -- tambor de fogo
		B(-3, 1, a0 + 20, 2, 1.8, 3, METAL, M.Metal); B(-2.8, 0, a0 + 20.2, 0.3, 1, 0.3, PRETO, M.SmoothPlastic); B(-1.3, 0, a0 + 22.5, 0.3, 1, 0.3, PRETO, M.SmoothPlastic) -- carrinho
		B(-1.2, 6, -40, 0.06, 0.06, 25, PRETO, M.SmoothPlastic) -- varal entre os pilares
		for k = 0, 4 do B(-1.25, 4.6, -38 + k * 4.5, 0.08, 1.4, 1.4, cor(r, VIVAS), M.Fabric) end
		table.insert(mod.loot, Vector3.new(-4, 0, a0 + 6)); table.insert(mod.loot, Vector3.new(5, 0, a0 + 18))
	end
	return mod
end

return ViadutoModelo
