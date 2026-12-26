--!strict
-- A estrada saindo da cidade: a rodovia continua a avenida z = -55 para o leste (origem = onde a cidade acaba,
-- x = 340 no mapa; a estrada corre para +X por 680 studs, até a beira do mapa).
--   Pista de 26: 2 faixas para cada lado (o lado +Z vai para leste, saindo da cidade), faixa amarela dupla no meio,
--   faixas brancas tracejadas, acostamento, defensas metálicas em uns trechos.
--   A fuga: o ENGARRAFAMENTO de quem tentou sair (carros parados nas pistas de saída, uns batidos, queimados, de porta
--   aberta, uma ambulância e um ônibus) até a BARREIRA DO EXÉRCITO (blocos de concreto, sacos de areia, contêiner,
--   guarita, barracas e caixotes militares com loot), deixando só uma passagem na contramão.
--   VIADUTO sobre a linha de trem (rampas de 40, tabuleiro a 10 de altura, pilares, guarda-corpo): metade do lado de
--   lá desabou (vergalhões, entulho em cima dos trilhos); o trem parado embaixo, com um vagão descarrilado.
--   CAMINHÃO TOMBADO atravessado na contramão, com a carga espalhada. CRATERA de explosão. PEDÁGIO com cabines,
--   cancelas (umas quebradas) e o letreiro PEDAGIO. Pórtico verde "BR 101", placas de km, outdoor rasgado, torres de
--   transmissão com os cabos, postes de telefone, cerca de pasto e árvores secas na beira.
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

local EstradaModelo = {}

local hex = Color3.fromHex
local M = Enum.Material

-- desenhada na "base" (L = 680, meia largura 13) e escalada no fim por ESCALA (= a dos carros): no mapa fica com
-- COMPRIMENTO x 2*MEIA de verdade
EstradaModelo.ESCALA = CarroModelo.ESCALA
local L, MEIA = 680, 13
EstradaModelo.COMPRIMENTO = L * EstradaModelo.ESCALA
EstradaModelo.MEIA = MEIA * EstradaModelo.ESCALA
local VIA0, VIA1, VIA_ALT = 220, 380, 10 -- o viaduto (rampas de 220 a 260 e de 340 a 380; tabuleiro a 10)
local TREM_X = 300 -- a linha de trem passa embaixo, correndo em Z
EstradaModelo.VIADUTO = { VIA0 * EstradaModelo.ESCALA, VIA1 * EstradaModelo.ESCALA }

local ASFALTO, ACOST, AMARELO, BRANCO = hex("#3c3936"), hex("#4a4642"), hex("#c9a23a"), hex("#d8d4c8")
local CONCRETO, PRETO, METAL, FERRO = hex("#9a948a"), hex("#1c1c1e"), hex("#8d9296"), hex("#5a3a26")
local VERDE_EX, VERDE_PLACA = hex("#4f5a3a"), hex("#2f6a3a")
local CINZAS = { hex("#8d877d"), hex("#a39c90"), hex("#6f6a63"), hex("#b5ad9f") }
local TRONCO, MADEIRA = hex("#4a3a2c"), hex("#6a4e3a")

local FONTE: { [string]: { string } } = {
	A = { "010", "101", "111", "101", "101" }, B = { "110", "101", "110", "101", "110" }, C = { "111", "100", "100", "100", "111" },
	D = { "110", "101", "101", "101", "110" }, E = { "111", "100", "110", "100", "111" }, G = { "111", "100", "101", "101", "111" },
	I = { "111", "010", "010", "010", "111" }, O = { "111", "101", "101", "101", "111" }, P = { "111", "101", "111", "100", "100" },
	R = { "110", "101", "110", "101", "101" }, ["0"] = { "111", "101", "101", "101", "111" }, ["1"] = { "010", "110", "010", "010", "111" },
	["2"] = { "111", "001", "111", "100", "111" }, ["3"] = { "111", "001", "011", "001", "111" }, ["4"] = { "101", "101", "111", "001", "001" },
	["5"] = { "111", "100", "111", "001", "111" }, ["6"] = { "111", "100", "111", "101", "111" }, ["7"] = { "111", "001", "001", "010", "010" },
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

function EstradaModelo.montar(): Modelo
	local cunhas: { Cunha } = {}
	local carros: { CarroModelo.Vaga } = {}
	local mod: Modelo = { solido = {}, visual = {}, escadas = {}, loot = {}, cunhas = cunhas, carros = carros }
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local r = sorteador(919)

	-- texto numa placa virada para -X (quem vem do oeste lê: as letras correm para +Z) ou para +X (correm para -Z)
	local function texto(txt: string, x: number, olhaMenosX: boolean, zc: number, y: number, p: number, c: Color3)
		local n = #txt
		local s = if olhaMenosX then 1 else -1
		local larg = (n * 4 - 1) * p
		local fx = if olhaMenosX then x - p * 0.5 else x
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
							local off = ((k - 1) * 4 + col - 1) * p - larg / 2
							local w = (c1 - col + 1) * p
							local z = if s > 0 then zc + off else zc - off - w
							B(fx, y + (5 - lin) * p, z, p * 0.5, p, w, c, M.SmoothPlastic)
							col = c1 + 1
						else
							col += 1
						end
					end
				end
			end
		end
	end

	-- carro abandonado (Shared/CarroModelo): centro (x, z), comprido em X (eixoX) ou Z, frente para +/- (sentido).
	-- estado: "largado", "batido", "queimado" ou "aberto"; tipo sorteado se não vier (a kombi vermelha é a ambulância)
	local function carro(x: number, z: number, eixoX: boolean, sentido: number, estado: string, tipo: string?, c: Color3?)
		local tp = tipo or (function(): string
			local q = r()
			return if q < 0.34 then "seda" elseif q < 0.6 then "hatch" elseif q < 0.75 then "picape" elseif q < 0.86 then "kombi" elseif q < 0.95 then "taxi" else "policia"
		end)()
		local cc = c or cor(r, CarroModelo.CORES)
		local m = CarroModelo.montar(tp, cc, estado, r, 1) -- na base: a estrada inteira é escalada no fim
		table.insert(carros, CarroModelo.colocar(mod.solido, mod.visual, m, x, 0, z, eixoX, sentido, tp, estado, cc))
	end
	-- estado sorteado de um carro da fila: queimado, aberto (porta escancarada), batido ou largado
	local function estadoFila(pQueimado: number, pAberto: number): string
		local q = r()
		if q < pQueimado then return "queimado" end
		if q < pQueimado + pAberto then return "aberto" end
		return if r() < 0.25 then "batido" else "largado"
	end

	-- ===== pista no chão (antes e depois do viaduto) =====
	for _, tr in { { 0, VIA0 }, { VIA1, L } } do
		local a0, a1 = tr[1], tr[2]
		S(a0, -0.15, -MEIA, a1 - a0, 0.2, 2 * MEIA, ASFALTO, M.Asphalt)
		B(a0, 0.05, MEIA - 3, a1 - a0, 0.02, 3, ACOST, M.Asphalt); B(a0, 0.05, -MEIA, a1 - a0, 0.02, 3, ACOST, M.Asphalt)
		B(a0, 0.06, -0.45, a1 - a0, 0.02, 0.3, AMARELO, M.SmoothPlastic); B(a0, 0.06, 0.15, a1 - a0, 0.02, 0.3, AMARELO, M.SmoothPlastic)
		B(a0, 0.06, MEIA - 3.3, a1 - a0, 0.02, 0.3, BRANCO, M.SmoothPlastic); B(a0, 0.06, -MEIA + 3, a1 - a0, 0.02, 0.3, BRANCO, M.SmoothPlastic)
		for x = a0 + 3, a1 - 6, 14 do
			B(x, 0.06, 5.1, 5, 0.02, 0.3, BRANCO, M.SmoothPlastic); B(x, 0.06, -5.4, 5, 0.02, 0.3, BRANCO, M.SmoothPlastic)
		end
		for _ = 1, math.floor((a1 - a0) / 40) do -- buracos e rachaduras
			local x = r(a0 + 2, a1 - 6)
			if r() < 0.6 then B(x, 0.06, r(-11, 8), r(1.5, 3.5), 0.02, r(1, 2.5), hex("#2e2b29"), M.Asphalt)
			else B(x, 0.06, r(-11, 10), r(4, 9), 0.02, 0.15, PRETO, M.SmoothPlastic) end
		end
	end
	-- capim seco dos dois lados
	B(0, 0.02, MEIA, L, 0.04, 50, hex("#7a7050"), M.Grass); B(0, 0.02, -MEIA - 50, L, 0.04, 50, hex("#7a7050"), M.Grass)

	-- ===== viaduto sobre a linha de trem =====
	table.insert(cunhas, { o = Vector3.new(VIA0, 0, -MEIA), s = Vector3.new(40, VIA_ALT, 2 * MEIA), c = ASFALTO, mat = M.Asphalt, sobe = "+X" })
	table.insert(cunhas, { o = Vector3.new(VIA1 - 40, 0, -MEIA), s = Vector3.new(40, VIA_ALT, 2 * MEIA), c = ASFALTO, mat = M.Asphalt, sobe = "-X" })
	local t0, t1 = VIA0 + 40, VIA1 - 40 -- tabuleiro
	local q0, q1 = TREM_X - 10, TREM_X + 15 -- pedaço que desabou (metade -Z, a contramão)
	S(t0, VIA_ALT - 1, -MEIA, q0 - t0, 1, 2 * MEIA, ASFALTO, M.Asphalt)
	S(q0, VIA_ALT - 1, 0, q1 - q0, 1, MEIA, ASFALTO, M.Asphalt)
	S(q1, VIA_ALT - 1, -MEIA, t1 - q1, 1, 2 * MEIA, ASFALTO, M.Asphalt)
	B(t0, VIA_ALT, -0.45, t1 - t0, 0.03, 0.3, AMARELO, M.SmoothPlastic); B(t0, VIA_ALT, 0.15, t1 - t0, 0.03, 0.3, AMARELO, M.SmoothPlastic)
	B(t0 - 2, VIA_ALT - 2.2, -MEIA - 0.3, t1 - t0 + 4, 1.4, 0.3, CONCRETO, M.Concrete); B(t0 - 2, VIA_ALT - 2.2, MEIA, t1 - t0 + 4, 1.4, 0.3, CONCRETO, M.Concrete) -- vigas
	S(t0, VIA_ALT, MEIA - 0.6, t1 - t0, 1.2, 0.6, CONCRETO, M.Concrete) -- guarda-corpo
	S(t0, VIA_ALT, -MEIA, q0 - t0, 1.2, 0.6, CONCRETO, M.Concrete); S(q1, VIA_ALT, -MEIA, t1 - q1, 1.2, 0.6, CONCRETO, M.Concrete)
	S(q0, VIA_ALT, -0.6, q1 - q0, 1.2, 0.6, hex("#c9a23a"), M.SmoothPlastic) -- barreira amarela na beira do buraco
	for _, px in { t0 + 12, t1 - 15 } do -- pilares
		S(px, 0, -9, 3, VIA_ALT - 1, 3, CONCRETO, M.Concrete); S(px, 0, 6, 3, VIA_ALT - 1, 3, CONCRETO, M.Concrete)
		B(px - 0.5, VIA_ALT - 2.2, -MEIA, 4, 1.2, 2 * MEIA, CONCRETO, M.Concrete)
	end
	for _, xb in { q0, q1 } do -- vergalhões nas beiradas quebradas
		local a = -MEIA + r(0.3, 1)
		while a < 0 do
			local Lf = r(0.6, 2.4)
			B(if xb == q0 then xb else xb - Lf, VIA_ALT - 0.6 + r(-0.3, 0.3), a, Lf, 0.14, 0.14, FERRO, M.CorrodedMetal)
			a += r(0.8, 2)
		end
	end
	for _ = 1, 14 do -- o que caiu: entulho em cima dos trilhos
		local s = r(1, 4)
		local x = r(q0, q1 - s)
		if r() < 0.5 then S(x, 0, r(-MEIA, -s), s, r(0.6, 2), s, cor(r, CINZAS), M.Concrete)
		else B(x, 0, r(-MEIA, -s), s, r(0.4, 1.2), s, cor(r, CINZAS), M.Concrete) end
	end
	S(q0 + 4, 0, -11, 14, 1, 9, ASFALTO, M.Asphalt) -- placa de pista caída

	-- ===== linha de trem (correndo em Z) e o trem parado =====
	local TZ0, TZ1 = -330, 330
	for _, rx in { TREM_X - 2.2, TREM_X + 1.8 } do B(rx, 0.4, TZ0, 0.4, 0.4, TZ1 - TZ0, hex("#6a6e72"), M.Metal) end
	B(TREM_X - 4, 0, TZ0, 8, 0.15, TZ1 - TZ0, hex("#5a5248"), M.Slate) -- brita
	for z = -90, 90, 3 do B(TREM_X - 3, 0.15, z, 6, 0.25, 1, hex("#4a3a2c"), M.Wood) end -- dormentes perto da estrada
	local function vagao(z0: number, comp: number, c: Color3, loco: boolean, dx: number)
		local x0 = TREM_X - 2.6 + dx
		S(x0, 1.2, z0, 5.2, if loco then 6.2 else 5.6, comp, c, M.CorrodedMetal)
		B(x0 - 0.05, 4.2, z0 + 1, 5.3, 0.6, comp - 2, c:Lerp(PRETO, 0.3), M.Metal) -- faixa
		for k = 0, 1 do
			B(x0 + 0.4, 0.4, z0 + 1.5 + k * (comp - 4.5), 4.4, 1.2, 3, PRETO, M.Metal) -- truque das rodas
		end
		if loco then B(x0 + 0.6, 4.4, z0 - 0.1, 4, 1.6, 0.2, hex("#2a3238"), M.Glass); B(x0 + 1.6, 7.4, z0 + 3, 2, 1.2, 2, PRETO, M.Metal) end
	end
	vagao(-8, 18, hex("#c96a2a"), true, 0) -- a locomotiva embaixo do viaduto
	vagao(11, 16, hex("#6e4a32"), false, 0)
	vagao(28.5, 16, hex("#4f5a3a"), false, 0)
	vagao(45, 16, hex("#6e4a32"), false, 3.5) -- o descarrilado
	table.insert(mod.loot, Vector3.new(TREM_X + 4.5, 0, 34))

	-- ===== engarrafamento da fuga (pistas de saída, +Z) até a barreira do exército =====
	local BAR = 196
	local x = 40
	local nc = 0
	while x < BAR - 10 do
		for _, faixaZ in { 3.25, 7.75 } do
			if r() < 0.85 then
				nc += 1
				local xc = x + r(-1, 1.5)
				if nc % 11 == 5 then
					carro(xc, faixaZ, true, 1, "aberto", "kombi", hex("#b3392c")) -- ambulância (kombi vermelha e branca, de porta aberta)
				elseif r() < 0.12 then
					carro(xc + 1, faixaZ - 1, false, if r() < 0.5 then 1 else -1, if r() < 0.4 then "queimado" else "batido") -- atravessado (bateu)
				else
					carro(xc, faixaZ, true, 1, estadoFila(0.15, 0.3))
				end
				if r() < 0.12 then table.insert(mod.loot, Vector3.new(xc - 5.6, 0, faixaZ + 2.6)) end -- largado do lado do carro
			end
		end
		x += r(11, 14)
	end
	do -- ônibus no meio da fila
		local bx = 110
		S(bx, 0.6, 0.8, 24, 6.2, 5.4, hex("#2f5a8a"), M.Metal); B(bx + 1, 3.4, 0.7, 22, 1.8, 5.6, hex("#2a3238"), M.Glass)
		for _, w in { 2, 18 } do B(bx + w, 0, 0.6, 2.2, 1.8, 0.4, PRETO, M.SmoothPlastic); B(bx + w, 0, 5.9, 2.2, 1.8, 0.4, PRETO, M.SmoothPlastic) end
	end
	for _, wx in { 70, 150 } do carro(wx, -5, true, -1, if r() < 0.5 then "queimado" else "batido") end -- uns na contramão
	-- a barreira: blocos de concreto em toda a pista menos uma passagem na contramão, sacos de areia, contêiner, guarita
	for z = -MEIA, MEIA - 2, 2.2 do
		if z < -9.5 or z > -3 then S(BAR, 0, z, 1.4, 1.8, 2, hex("#b5ad9f"), M.Concrete) end
	end
	for k = 0, 2 do for n = 0, 4 do B(BAR + 3 + n * 1.8 + (k % 2) * 0.9, k * 0.8, MEIA + 2, 1.8, 0.8, 1.4, hex("#8a7a5a"), M.Fabric) end end
	S(BAR + 3, 0, MEIA + 2, 9, 2.4, 1.4, hex("#8a7a5a"), M.Fabric)
	S(BAR + 6, 0, MEIA + 8, 14, 6, 6, VERDE_EX, M.CorrodedMetal) -- contêiner
	for k = 0, 6 do B(BAR + 6.5 + k * 2, 0.5, MEIA + 7.9, 0.3, 5, 0.15, VERDE_EX:Lerp(PRETO, 0.2), M.Metal) end
	for _, g in { { 0, 0 }, { 3.4, 0 }, { 0, 3.4 }, { 3.4, 3.4 } } do B(BAR - 8 + g[1], 0, -MEIA - 8 + g[2], 0.4, 6, 0.4, MADEIRA, M.Wood) end
	S(BAR - 8.3, 6, -MEIA - 8.3, 4.4, 0.5, 4.4, hex("#6a5a3a"), M.WoodPlanks); B(BAR - 8.5, 9, -MEIA - 8.5, 4.8, 0.5, 4.8, VERDE_EX, M.Fabric) -- guarita
	for _, tz in { 24, 34 } do -- barracas
		S(BAR + 2, 0, tz, 8, 3, 6, VERDE_EX, M.Fabric); B(BAR + 2.5, 3, tz + 1, 7, 1, 4, VERDE_EX:Lerp(PRETO, 0.15), M.Fabric)
		B(BAR + 1.95, 0, tz + 2, 0.1, 2.4, 2, PRETO, M.Fabric)
	end
	for k = 0, 1 do -- caixotes militares (loot)
		S(BAR + 12 + k * 3, 0, 22, 2.4, 1.4, 1.6, VERDE_EX, M.Wood); B(BAR + 12.2 + k * 3, 1.4, 22.2, 2, 0.1, 1.2, hex("#c9c2b5"), M.SmoothPlastic)
		table.insert(mod.loot, Vector3.new(BAR + 13 + k * 3, 1.4, 22.8))
	end

	-- ===== caminhão tombado na contramão, cratera e pedágio =====
	do
		local cx = 420
		S(cx, 0, -12, 5.5, 4.5, 3.4, hex("#b3392c"), M.Metal); B(cx + 0.5, 1, -12.1, 2.5, 2.5, 0.1, hex("#2a3238"), M.Glass) -- cabine de lado
		S(cx + 6, 0, -12.5, 18, 5.5, 3.6, hex("#c9c2b5"), M.CorrodedMetal) -- baú deitado
		for _, wx in { 8, 12, 20 } do B(cx + wx, 3.6, -9, 1.6, 1.6, 0.6, PRETO, M.SmoothPlastic) end
		for _ = 1, 8 do B(r(cx + 6, cx + 26), 0, r(-8.5, -3), r(1, 2.2), r(0.8, 1.6), r(1, 2), hex("#8a6a4a"), M.Cardboard) end
		table.insert(mod.loot, Vector3.new(cx + 26, 0, -6))
	end
	do
		local kx = 560
		B(kx, 0.07, 1, 9, 0.02, 9, hex("#1e1a16"), M.Slate)
		for _ = 1, 9 do B(r(kx - 3, kx + 10), 0, r(-2, 12), r(0.8, 2.2), r(0.3, 1), r(0.8, 2.2), ASFALTO, M.Asphalt) end
	end
	do -- pedágio
		local px = 480
		B(px, 7, -MEIA - 3, 18, 1.5, 2 * MEIA + 6, BRANCO, M.Metal)
		B(px - 0.2, 7, -MEIA - 3, 0.2, 1.5, 2 * MEIA + 6, hex("#b3392c"), M.SmoothPlastic)
		texto("PEDAGIO", px - 0.2, true, 0, 7.15, 0.24, BRANCO)
		for _, iz in { -4.5, 4.5 } do
			S(px - 2, 0, iz - 1.2, 22, 0.5, 2.4, hex("#c9c2b5"), M.Concrete)
			S(px + 5, 0.5, iz - 1, 3, 4.5, 2, BRANCO, M.Metal); B(px + 4.95, 2.5, iz - 0.6, 0.1, 1.4, 1.2, hex("#2a3238"), M.Glass)
			S(px + 1, 0.5, iz - 0.4, 0.8, 6.5, 0.8, BRANCO, M.Metal) -- coluna da cobertura
		end
		for k, z0 in { -MEIA, -3.3, 5.7 } do -- cancelas: uma inteira, uma levantada, uma quebrada no chão
			local w = if k == 2 then 6.6 else 7.3
			if k == 1 then for s = 0, 3 do B(px + 9, 1.8, z0 + s * w / 4, 0.25, 0.25, w / 4, if s % 2 == 0 then hex("#b3392c") else BRANCO, M.SmoothPlastic) end
			elseif k == 2 then for s = 0, 3 do B(px + 9, 1.8 + s * 1.2, z0 + 0.3, 0.25, 1.2, 0.25, if s % 2 == 0 then hex("#b3392c") else BRANCO, M.SmoothPlastic) end
			else for s = 0, 3 do B(px + 10 + s * 0.4, 0.06, z0 + s * w / 4, 0.25, 0.2, w / 4, if s % 2 == 0 then hex("#b3392c") else BRANCO, M.SmoothPlastic) end end
		end
		carro(px - 8, -9, true, 1, "aberto"); carro(px - 10, 9, true, 1, "queimado")
		table.insert(mod.loot, Vector3.new(px + 6.5, 0.5, 6.4))
	end

	-- ===== placas, outdoor, postes, torres de transmissão, cerca e árvores =====
	do -- pórtico verde BR 101 (para quem sai) e CIDADE (para quem volta)
		for _, pt in { { x = 100, sai = true, txt = "BR 101" }, { x = 640, sai = false, txt = "CIDADE" } } do
			local gx, sai, txt = pt.x, pt.sai, pt.txt
			S(gx, 0, -MEIA - 2, 1, 12, 1, METAL, M.Metal); S(gx, 0, MEIA + 1, 1, 12, 1, METAL, M.Metal)
			B(gx, 12, -MEIA - 2, 1, 1, 2 * MEIA + 4, METAL, M.Metal)
			local fx = if sai then gx - 0.3 else gx + 1
			B(fx, 8.6, if sai then 1 else -11, 0.3, 3.4, 10, VERDE_PLACA, M.SmoothPlastic)
			texto(txt, if sai then fx else fx + 0.3, sai, if sai then 6 else -6, 9.4, 0.36, BRANCO)
		end
	end
	for km = 1, 6 do -- marcos de km
		local kx = km * 100 + 40
		if kx > VIA0 - 4 and kx < VIA1 + 4 then continue end
		B(kx, 0, MEIA + 1, 0.3, 2.6, 0.3, BRANCO, M.Metal); B(kx - 0.1, 2.6, MEIA + 0.4, 0.2, 1.6, 1.4, hex("#d9a43a"), M.SmoothPlastic)
		texto(tostring(km), kx - 0.1, true, MEIA + 1.1, 2.9, 0.2, PRETO)
	end
	do -- outdoor rasgado
		local ox, oz = 150, -MEIA - 22
		S(ox, 0, oz, 0.8, 9, 0.8, METAL, M.Metal); S(ox, 0, oz + 13.2, 0.8, 9, 0.8, METAL, M.Metal)
		B(ox - 0.4, 9, oz - 0.6, 0.4, 7, 15.2, hex("#3a3d41"), M.Metal)
		B(ox - 0.6, 9.3, oz, 0.2, 6.4, 6, hex("#d9a43a"), M.SmoothPlastic); B(ox - 0.6, 9.3, oz + 6, 0.2, 4, 4, hex("#3d6e8f"), M.SmoothPlastic)
		B(ox - 0.6, 13.3, oz + 6, 0.2, 2.4, 6, hex("#b3392c"), M.SmoothPlastic); B(ox - 0.65, 11, oz + 10.5, 0.2, 3, 3.5, hex("#e4e0d6"), M.SmoothPlastic)
	end
	for px = 20, L - 10, 45 do -- postes de telefone com o fio
		S(px, 0, -MEIA - 8, 0.7, 10, 0.7, TRONCO, M.Wood); B(px - 1, 9, -MEIA - 8, 2.7, 0.3, 0.4, TRONCO, M.Wood)
		if px + 45 < L then B(px, 9.4, -MEIA - 7.8, 45, 0.06, 0.06, PRETO, M.SmoothPlastic) end
	end
	local torres = { 60, 230, 400, 570 }
	for ti, tx in torres do -- torres de transmissão (treliça em pixel) e os cabos
		local tz = MEIA + 30
		for k = 0, 4 do
			local a = 3 - k * 0.55
			for _, d in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do B(tx + d[1] * a - 0.2, k * 5, tz + d[2] * a - 0.2, 0.4, 5, 0.4, METAL, M.Metal) end
			B(tx - a, k * 5 + 4.8, tz - a, 2 * a, 0.25, 0.25, METAL, M.Metal); B(tx - a, k * 5 + 4.8, tz + a, 2 * a, 0.25, 0.25, METAL, M.Metal)
		end
		B(tx - 0.3, 18, tz - 6, 0.6, 0.6, 12, METAL, M.Metal); B(tx - 0.3, 23, tz - 4, 0.6, 0.6, 8, METAL, M.Metal)
		if ti < #torres then
			local nx = torres[ti + 1]
			for _, cz in { -5.5, 5.5 } do B(tx, 17.4, tz + cz, nx - tx, 0.1, 0.1, PRETO, M.SmoothPlastic) end
			B(tx, 22.4, tz, nx - tx, 0.1, 0.1, PRETO, M.SmoothPlastic)
		end
	end
	for _, lado in { 1, -1 } do -- cerca de pasto (mourões e 2 fios)
		local cz = lado * (MEIA + 16)
		for fx = 400, L - 5, 10 do B(fx, 0, cz - 0.2, 0.4, 2.4, 0.4, hex("#6a4e3a"), M.Wood) end
		B(400, 1, cz - 0.05, L - 405, 0.06, 0.06, hex("#5a5d62"), M.Metal); B(400, 1.9, cz - 0.05, L - 405, 0.06, 0.06, hex("#5a5d62"), M.Metal)
	end
	for _ = 1, 18 do -- árvores secas
		local ax = r(20, L - 20)
		local az = (if r() < 0.5 then 1 else -1) * r(MEIA + 18, MEIA + 60)
		if math.abs(ax - TREM_X) > 8 then
			S(ax - 0.5, 0, az - 0.5, 1, r(7, 11), 1, TRONCO, M.Wood)
			B(ax - 3, 6, az - 0.2, 6, 0.4, 0.4, TRONCO, M.Wood); B(ax - 0.2, 7.5, az - 2.5, 0.4, 0.4, 5, TRONCO, M.Wood)
		end
	end
	-- defensas metálicas nas curvas de nível (antes da barreira e depois do pedágio)
	for _, tr in { { 20, 180 }, { 520, 660 } } do
		for _, lado in { 1, -1 } do
			local gz = lado * (MEIA + 0.4) - 0.2
			S(tr[1], 0.6, gz, tr[2] - tr[1], 0.7, 0.3, METAL, M.Metal)
			for gx = tr[1], tr[2], 8 do B(gx, 0, gz - 0.1, 0.4, 1.3, 0.4, hex("#6a6e72"), M.Metal) end
		end
	end
	-- ===== escala: a estrada foi desenhada pequena (faixas de 1,4 m); tudo junto vai para o tamanho do jogador =====
	-- (faixas de 2,1 m como numa fila parada, carros iguais aos da cidade, ônibus de 11 m, trem, pedágio, viaduto)
	local k = EstradaModelo.ESCALA
	local function esc(l: { Caixa })
		for i, b in l do l[i] = { o = b.o * k, s = b.s * k, c = b.c, mat = b.mat, carro = b.carro } end
	end
	esc(mod.solido); esc(mod.visual); esc(mod.escadas)
	for i, c in cunhas do cunhas[i] = { o = c.o * k, s = c.s * k, c = c.c, mat = c.mat, sobe = c.sobe } end
	for i, l in mod.loot do mod.loot[i] = l * k end
	for _, v in carros do
		v.centro *= k; v.bau *= k; v.frente *= k; v.tras *= k; v.largura *= k
	end
	return mod
end

return EstradaModelo
