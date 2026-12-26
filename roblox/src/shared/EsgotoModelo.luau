--!strict
-- O esgoto embaixo das ruas do mapa da escola: uma galeria embaixo de cada uma das 6 ruas e uma em volta, embaixo da
-- avenida, todas ligadas. Mesmo desenho das ruas (RuasModelo): cada trecho deitado no próprio eixo e girado no mapa.
--   Galeria de 22 de largura por 11 de altura livre (a câmera cabe): passarela de 6 de cada lado e, no meio, um canal
--   de 10 com água suja na altura do joelho; degraus para sair dele, pranchas para atravessar, canos nas paredes,
--   arcos, luzes de emergência, setas pintadas apontando para o bueiro mais perto. No fim de cada rua o túnel desabou.
--   Subidas: embaixo de cada bueiro, uma escada de mão até a rua. O buraco no chão do mapa é aberto pelo sistema Mapa
--   (EsgotoModelo.bueiros) e a tampa de ferro é do sistema Bueiros.
local Types = require(script.Parent.Types)
local RuasModelo = require(script.Parent.RuasModelo)
local Letras = require(script.Parent.Letras)

type Caixa = Types.Caixa
export type Trecho = {
	nome: string, giro: number, solido: { Caixa }, visual: { Caixa }, agua: { Caixa }, escadas: { Caixa },
	luzes: { Vector3 }, loot: { Vector3 }, ninhos: { Vector3 },
}
-- tampa: centro (no mapa), giro, tamanho no eixo da rua, para que lado ela corre e se já começa aberta
export type Bueiro = { pos: Vector3, giro: number, largura: number, comprimento: number, corre: Vector3, aberto: boolean, rua: string }

local EsgotoModelo = {}

local hex = Color3.fromHex
local M = Enum.Material
EsgotoModelo.TETO, EsgotoModelo.PISO, EsgotoModelo.FUNDO = -7, -18, -20.5 -- teto, passarela e fundo do canal
EsgotoModelo.FIM = 575
EsgotoModelo.MEIA, EsgotoModelo.CANAL = 11, 5 -- meia largura da galeria e do canal

local TIJOLO, TIJOLO_ESC, CONCRETO, CONCRETO_ESC = hex("#6b5a4c"), hex("#4f4238"), hex("#6f6a63"), hex("#4a4642")
local FERRO, FERRUGEM, LIMO, AGUA = hex("#3a3d41"), hex("#6e4a32"), hex("#55663a"), hex("#4a5a34")
local TINTA, LAMPADA = hex("#d8a62a"), hex("#ffd98a")

function EsgotoModelo.bueiros(): { Bueiro }
	local L: { Bueiro } = {}
	for i, rua in RuasModelo.RUAS do
		for k, b in RuasModelo.BUEIROS do
			local lado = if (k + i) % 2 == 0 then 1 else -1
			table.insert(L, {
				pos = RuasModelo.ponto(i, lado * 7.5, b), giro = RuasModelo.giro(i), largura = 5, comprimento = 6,
				corre = Vector3.new(-lado * 5.6, 0, 0), aberto = k == 2, rua = rua.nome,
			})
		end
		if i % 2 == 1 then
			table.insert(L, {
				pos = RuasModelo.ponto(i, RuasModelo.BUEIRO_AVENIDA, 132.5), giro = RuasModelo.giro(i), largura = 6, comprimento = 5,
				corre = Vector3.new(0, 0, -5.8), aberto = false, rua = "AVENIDA",
			})
		end
	end
	return L
end

function EsgotoModelo.montar(): { Trecho }
	local lista: { Trecho } = {}
	local TAN = math.tan(math.pi / 6)
	local TETO, PISO, FUNDO, FIM, ME, CA = EsgotoModelo.TETO, EsgotoModelo.PISO, EsgotoModelo.FUNDO, EsgotoModelo.FIM, EsgotoModelo.MEIA, EsgotoModelo.CANAL
	local MEIO = (RuasModelo.DENTRO + RuasModelo.FORA) / 2 -- eixo da galeria da avenida
	local A0, A1 = MEIO - ME, MEIO + ME -- paredes dela
	local ALT = TETO - PISO
	for i, rua in RuasModelo.RUAS do
		local semente = 5000 + i * 131
		local function r(a: number, b: number): number
			semente = (semente * 1103515245 + 12345) % 2147483648
			return a + (b - a) * semente / 2147483648
		end
		local t: Trecho = { nome = "ESGOTO " .. rua.nome, giro = RuasModelo.giro(i), solido = {}, visual = {}, agua = {}, escadas = {}, luzes = {}, loot = {}, ninhos = {} }
		local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
			if sx > 0.01 and sz > 0.01 then table.insert(t.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat }) end
		end
		local function V(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
			table.insert(t.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
		end
		-- parede de tijolo em pedaços (a textura distorce em peça muito comprida)
		local function parede(x: number, z: number, sx: number, sz: number)
			local emX = sx > sz
			local comp = if emX then sx else sz
			local n = math.max(1, math.ceil(comp / 48))
			for k = 0, n - 1 do
				local w = comp / n
				if emX then S(x + k * w, FUNDO, z, w, TETO - FUNDO + 0.1, sz, TIJOLO, M.Brick) else S(x, FUNDO, z + k * w, sx, TETO - FUNDO + 0.1, w, TIJOLO, M.Brick) end
			end
		end
		local dy = (i % 2) * 0.04 -- os lados da galeria da avenida se cruzam nas quinas
		local function luz(x: number, y: number, z: number, sx: number, sz: number)
			V(x - sx / 2 - 0.1, y + 0.6, z - sz / 2 - 0.1, sx + 0.2, 0.3, sz + 0.2, FERRO, M.Metal); V(x - sx / 2, y, z - sz / 2, sx, 0.6, sz, LAMPADA, M.Neon)
			table.insert(t.luzes, Vector3.new(x, y - 0.6, z))
		end

		-- ===================== galeria da avenida =====================
		parede(-A0 * TAN, A0 - 1.5, 2 * A0 * TAN, 1.5)
		local b = A1 * TAN + 0.5
		parede(-b, A1, b - ME, 1.5); parede(ME, A1, b - ME, 1.5)
		S(-(A0 + 6) * TAN, FUNDO, A0, 2 * (A0 + 6) * TAN, PISO - FUNDO + dy, 6, CONCRETO, M.Concrete)
		S(-A1 * TAN, FUNDO, A1 - 6, A1 * TAN - CA, PISO - FUNDO + dy, 6, CONCRETO, M.Concrete); S(CA, FUNDO, A1 - 6, A1 * TAN - CA, PISO - FUNDO + dy, 6, CONCRETO, M.Concrete)
		S(-(A1 - 6) * TAN, FUNDO - 1, A0 + 6, 2 * (A1 - 6) * TAN, 1 + dy, 10, CONCRETO_ESC, M.Concrete)
		table.insert(t.agua, { o = Vector3.new(-(A1 - 6) * TAN, FUNDO, A0 + 6), s = Vector3.new(2 * (A1 - 6) * TAN, 1.7 + dy, 10), c = AGUA })
		-- teto, com o vão do bueiro da avenida (só nos lados ímpares)
		local BX = RuasModelo.BUEIRO_AVENIDA
		local c0, c1 = A0 - 1.5, A1 + 1.5
		local meia = c1 * TAN
		local altT = -4.05 - TETO
		if i % 2 == 1 then
			S(-meia, TETO, c0, meia + BX - 3, altT + dy, c1 - c0, CONCRETO_ESC, M.Concrete); S(BX + 3, TETO, c0, meia - BX - 3, altT + dy, c1 - c0, CONCRETO_ESC, M.Concrete)
			S(BX - 3, TETO, c0, 6, altT + dy, 130 - c0, CONCRETO_ESC, M.Concrete); S(BX - 3, TETO, 135, 6, altT + dy, c1 - 135, CONCRETO_ESC, M.Concrete)
			-- borda do buraco na rua (o chão do mapa é recortado em volta) e a escada
			S(BX - 6, -4, c0, 3, 4.1 + dy, RuasModelo.FORA - c0, hex("#3c3936"), M.Asphalt); S(BX + 3, -4, c0, 3, 4.1 + dy, RuasModelo.FORA - c0, hex("#3c3936"), M.Asphalt)
			S(BX - 3, -4, c0, 6, 4.1 + dy, 130 - c0, hex("#3c3936"), M.Asphalt); S(BX - 3, -4, 135, 6, 4.1 + dy, 1, hex("#3c3936"), M.Asphalt)
			S(BX - 6, -4, 136, 12, 4, 4, CONCRETO, M.Concrete)
			table.insert(t.escadas, { o = Vector3.new(BX + 1, PISO, 131.5), s = Vector3.new(2, 18, 2), c = FERRUGEM, mat = M.Metal })
			luz(BX - 7, TETO - 1, 132, 2, 0.8)
			Letras.escrever(t.visual, "SAIDA", BX - 1, PISO + 7, A1 - 0.1, 0.4, 0.08, -1, TINTA)
		else
			S(-meia, TETO, c0, 2 * meia, altT + dy, c1 - c0, CONCRETO_ESC, M.Concrete)
		end
		-- pranchas: na boca do canal da rua e duas para atravessar o canal da avenida
		V(-CA - 0.6, PISO + dy, A1 - 4, 2 * CA + 1.2, 0.05, 3.4, FERRUGEM); S(-CA - 0.6, PISO - 0.4, A1 - 4, 2 * CA + 1.2, 0.4 + dy, 3.4, FERRO, M.DiamondPlate)
		for _, x in { -34, 30 } do S(x, PISO - 0.4, A0 + 5.4, 3.6, 0.44 + dy, 11.2, hex("#7a5a3a"), M.WoodPlanks) end
		for _, x in { -52, 16 } do for k = 0, 1 do S(x, FUNDO, A0 + 6 + k * 1.6, 5, 1.7 - k * 0.85, 1.6, CONCRETO, M.Concrete) end end -- degraus do canal
		for _, x in { -46, -16, 16 } do luz(x, TETO - 0.9, A0 + 1.4, 2, 0.8) end
		V(-A0 * TAN + 1, PISO + 6.6, A0, 2 * A0 * TAN - 2, 1, 1, FERRUGEM, M.CorrodedMetal); V(-A0 * TAN + 1, PISO + 8.2, A0, 2 * A0 * TAN - 2, 0.6, 0.6, FERRO, M.Metal)
		-- nome da rua por cima da boca do túnel dela
		local pw = Letras.largura(rua.nome) * 0.3 + 1.4
		V(-pw / 2, TETO - 3, A1 - 0.25, pw, 2.6, 0.2, rua.cor, M.Metal); Letras.escrever(t.visual, rua.nome, 0, TETO - 1.7, A1 - 0.35, 0.3, 0.08, -1, hex("#e8e4d8"))

		-- ===================== galeria da rua =====================
		local comp = FIM - A1
		parede(-ME - 1.5, A1, 1.5, comp); parede(ME, A1, 1.5, comp)
		S(-ME, FUNDO - 1, A1 - 6, 2 * ME, 1, comp + 6, CONCRETO_ESC, M.Concrete)
		S(-ME, FUNDO, A1, ME - CA, PISO - FUNDO, comp, CONCRETO, M.Concrete); S(CA, FUNDO, A1, ME - CA, PISO - FUNDO, comp, CONCRETO, M.Concrete)
		table.insert(t.agua, { o = Vector3.new(-CA, FUNDO, A1 - 6), s = Vector3.new(2 * CA, 1.72, comp + 6), c = AGUA })
		for _, x in { -CA - 0.35, CA - 0.05 } do V(x, PISO - 0.5, A1, 0.4, 0.56, comp, LIMO, M.Grass) end -- limo na beira
		-- teto em pedaços, com o vão de cada bueiro; borda do buraco na rua, escada, luz e aviso
		local z = A1 + 1.5
		for k, bz in RuasModelo.BUEIROS do
			local lado = if (k + i) % 2 == 0 then 1 else -1
			local x0, x1 = lado * 7.5 - 2.5, lado * 7.5 + 2.5
			S(-ME - 1.5, TETO, z, 2 * ME + 3, altT, bz - 3 - z, CONCRETO_ESC, M.Concrete)
			S(-ME - 1.5, TETO, bz - 3, x0 + ME + 1.5, altT, 6, CONCRETO_ESC, M.Concrete); S(x1, TETO, bz - 3, ME + 1.5 - x1, altT, 6, CONCRETO_ESC, M.Concrete)
			z = bz + 3
			local W, asf = RuasModelo.MEIA, hex("#38352f")
			S(-W, -4, bz - 6, 2 * W, 4.1, 3, asf, M.Asphalt); S(-W, -4, bz + 3, 2 * W, 4.1, 3, asf, M.Asphalt)
			S(-W, -4, bz - 3, x0 + W, 4.1, 6, asf, M.Asphalt); S(x1, -4, bz - 3, W - x1, 4.1, 6, asf, M.Asphalt)
			S(if lado > 0 then W else -W - 4, -4, bz - 6, 4, 4, 12, CONCRETO, M.Concrete)
			-- moldura de ferro em volta do buraco
			V(x0 - 0.4, 0.1, bz - 3.4, 5.8, 0.05, 0.4, FERRO, M.Metal); V(x0 - 0.4, 0.1, bz + 3, 5.8, 0.05, 0.4, FERRO, M.Metal); V(x0 - 0.4, 0.1, bz - 3, 0.4, 0.05, 6, FERRO, M.Metal); V(x1, 0.1, bz - 3, 0.4, 0.05, 6, FERRO, M.Metal)
			table.insert(t.escadas, { o = Vector3.new(lado * 7.5 - 1, PISO, bz + 1), s = Vector3.new(2, 18, 2), c = FERRUGEM, mat = M.Metal })
			luz(lado * 8, TETO - 1, bz - 6, 0.8, 2)
			-- claridade que desce pelo buraco e a poça embaixo
			V(lado * 7.5 - 2, PISO, bz - 2.6, 4, 0.04, 3.4, hex("#8d877d"), M.Concrete)
			-- setas na parede do outro lado: para onde fica a escada
			for _, d in { -40, 40 } do
				if bz + d > A1 + 10 and bz + d < FIM - 20 then
					local px = -lado * (ME - 0.12) - 0.06
					local para = if d < 0 then 1 else -1
					V(px, PISO + 5.4, bz + d - 2.4, 0.12, 0.7, 4.8, TINTA)
					for q = 0, 2 do V(px, PISO + 5.4 + 0.7 * (q - 1), bz + d + para * (2.8 - math.abs(q - 1) * 1) - 0.5, 0.12, 0.7, 1, TINTA) end
				end
			end
		end
		S(-ME - 1.5, TETO, z, 2 * ME + 3, altT, FIM + 12 - z, CONCRETO_ESC, M.Concrete)
		-- arcos de concreto, canos e pingos de ferrugem
		for za = A1 + 24, FIM - 20, 40 do
			for _, l in { -1, 1 } do V(if l > 0 then ME - 0.9 else -ME, PISO, za, 0.9, ALT, 2, CONCRETO, M.Concrete); V(if l > 0 then ME - 2.4 else -ME, TETO - 1.6, za, 2.4, 1.6, 2, CONCRETO, M.Concrete) end
			V(-ME, TETO - 0.8, za, 2 * ME, 0.8, 2, CONCRETO, M.Concrete)
		end
		V(-ME, PISO + 7.4, A1 + 2, 1.2, 1.2, comp - 4, FERRUGEM, M.CorrodedMetal); V(-ME, PISO + 6.4, A1 + 2, 0.6, 0.6, comp - 4, FERRO, M.Metal); V(ME - 0.8, PISO + 8.4, A1 + 2, 0.8, 0.8, comp - 4, FERRO, M.Metal)
		for zc = A1 + 30, FIM - 30, 36 do V(-ME, PISO + 7.2, zc, 1.5, 1.6, 0.8, FERRO, M.Metal); V(ME - 0.15, PISO + r(1, 3), zc + r(4, 20), 0.16, r(2, 5), r(0.8, 2.4), if r(0, 1) < 0.5 then LIMO else FERRUGEM) end
		-- luzes de emergência: umas queimadas
		for zl = A1 + 34, FIM - 30, 56 do
			if r(0, 1) > 0.28 then luz(if r(0, 1) < 0.5 then -8 else 8, TETO - 0.9, zl, 0.8, 2) else V(-8.4, TETO - 0.9, zl - 1, 0.8, 0.6, 2, hex("#57534a")) end
		end
		-- degraus para sair do canal e pranchas
		local k = 0
		for zd = A1 + 40, FIM - 40, 64 do
			k += 1
			local l = if k % 2 == 0 then 1 else -1
			for q = 0, 1 do S(if l > 0 then CA - 1.6 - q * 1.6 else -CA + q * 1.6, FUNDO, zd, 1.6, 1.7 - q * 0.85, 5, CONCRETO, M.Concrete) end
			if k % 2 == 1 then S(-CA - 0.6, PISO - 0.4, zd + 24, 2 * CA + 1.2, 0.45, 3.6, if r(0, 1) < 0.5 then hex("#7a5a3a") else FERRO, if r(0, 1) < 0.5 then M.WoodPlanks else M.DiamondPlate) end
		end
		-- canos saindo da parede com água caindo, lixo, ossos, caixotes
		for zc = A1 + 62, FIM - 40, 110 do
			S(ME - 2.2, PISO + 1.4, zc, 2.2, 3.4, 3.4, CONCRETO_ESC, M.Concrete); V(ME - 2.25, PISO + 1.9, zc + 0.5, 0.1, 2.4, 2.4, hex("#141210")); V(ME - 5.8, PISO + 0.02, zc + 0.8, 3.6, 0.04, 1.8, AGUA, M.Glass)
		end
		for _ = 1, 22 do
			local l, zq, q = if r(0, 1) < 0.5 then -1 else 1, r(A1 + 10, FIM - 14), r(0.6, 1.5)
			V(l * 9.4 - q / 2 + r(-0.6, 0.6), PISO, zq, q, q * r(0.4, 0.9), q * r(0.8, 1.5), ({ hex("#2a2c30"), hex("#8a7553"), hex("#7a6248"), hex("#5b6876") })[math.floor(r(1, 4.99))])
		end
		for _ = 1, 4 do local zq = r(A1 + 30, FIM - 40); for q = 0, 3 do V(-9 + q * 0.5, PISO, zq + (q % 2) * 0.4, 0.3, 0.25, 1.4, hex("#d8cfb8")) end; V(-8.6, PISO, zq + 2, 0.9, 0.8, 0.9, hex("#d8cfb8")) end
		-- acampamento de quem se escondeu, com loot, e o ninho mais para o fundo
		local za = 344
		local lc = if i % 2 == 0 then 1 else -1
		V(lc * 8 - 2.6, PISO, za, 5.2, 0.4, 7, hex("#7a6f8a"), M.Fabric); V(lc * 8 - 2.2, PISO + 0.4, za + 5.2, 4, 0.5, 1.4, hex("#c9c2b5"), M.Fabric)
		S(lc * 9 - 1.4, PISO, za + 9, 2.8, 2.4, 2.8, hex("#8a6238"), M.Wood); V(lc * 9 - 0.4, PISO + 2.4, za + 10, 0.7, 1, 0.7, hex("#e8dfc8"), M.SmoothPlastic)
		table.insert(t.loot, Vector3.new(lc * 7, PISO + 0.1, za - 4)); table.insert(t.loot, Vector3.new(-lc * 8, PISO + 0.1, 500))
		table.insert(t.ninhos, Vector3.new(lc * 8, PISO + 0.1, 475))
		-- o desabamento no fim
		for _ = 1, 26 do local q = r(2.4, 5); S(r(-ME, ME - q), r(FUNDO, TETO - 5), r(FIM - 12, FIM - 1), q, r(2, 4.6), r(2, 5), if r(0, 1) < 0.6 then CONCRETO else TIJOLO_ESC, M.Concrete) end
		S(-ME - 1.5, FUNDO, FIM, 2 * ME + 3, TETO - FUNDO, 12, hex("#5b5044"), M.Ground)
		table.insert(lista, t)
	end
	return lista
end

return EsgotoModelo
