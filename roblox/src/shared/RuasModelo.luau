--!strict
-- As ruas do mapa novo: uma avenida em HEXÁGONO em volta da escola e 6 ruas que saem do meio de cada lado dela, uma a
-- cada 60 graus. A primeira sai do portão. Cada trecho é desenhado deitado no próprio eixo (z = para longe do centro,
-- x = para os lados) e girado inteiro no mapa: `giro` é o ângulo em volta de Y.
--   Rua: 2 mãos de 10, faixa amarela, remendos, rachaduras, bueiros, calçada de 5, faixa de pedestre e a placa com o
--   nome no começo, postes (uns caídos), hidrantes, lixo, árvores secas. O fim está quebrado, com uma ruína (ninho).
-- O que tem dos lados é do BairrosModelo (na do MORRO a rua continua na favela; na do QUARTEL, no quartel).
local Types = require(script.Parent.Types)
local CarroModelo = require(script.Parent.CarroModelo)
local Letras = require(script.Parent.Letras)

type Caixa = Types.Caixa
export type Trecho = { nome: string, giro: number, solido: { Caixa }, visual: { Caixa }, loot: { Vector3 }, luzes: { Vector3 }? }

local RuasModelo = {}

local hex = Color3.fromHex
local M = Enum.Material

RuasModelo.DENTRO, RuasModelo.FORA = 112, 136 -- avenida: do lado de dentro ao de fora (medido no meio de cada lado)
RuasModelo.MEIA, RuasModelo.CALCADA = 10, 5
RuasModelo.TRAVESSAS = { 226, 575 } -- a que distância do centro saem as ruas menores (TravessasModelo)
RuasModelo.FIM = 640 -- onde as ruas acabam
RuasModelo.RIO = { rua = 4, de = 616, ate = 684, fim = 778 } -- o rio (RioModelo) corta esta rua entre `de` e `ate`; em `fim` ela chega na Av. Marginal (MargemModelo)
RuasModelo.CONTINUA = { [5] = true, [6] = true } :: { [number]: boolean } -- não acabam em ruína: favela e quartel (QuartelModelo)
RuasModelo.COM_BAIRRO = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true } :: { [number]: boolean } -- têm construção dos lados (sem árvore no lote)
-- bueiros que descem ao esgoto (EsgotoModelo): distância do centro em cada rua (entre os carros largados) e, na avenida,
-- quanto para o lado do meio
RuasModelo.BUEIROS = { 289, 413, 537 }
RuasModelo.BUEIRO_AVENIDA = 45
RuasModelo.RUAS = {
	{ nome = "AV. DA ESCOLA", cor = hex("#3d6e8f") }, -- sai do portão (+Z)
	{ nome = "RUA DO MERCADO", cor = hex("#c96a2a") },
	{ nome = "RUA DO HOSPITAL", cor = hex("#b3392c") },
	{ nome = "RUA DA FABRICA", cor = hex("#6b5a8a") },
	{ nome = "RUA DO MORRO", cor = hex("#4f7a3a") },
	{ nome = "RUA DO QUARTEL", cor = hex("#5c6339") },
}
local ASFALTO, REMENDO, CALCADA, MEIO_FIO = hex("#3c3936"), hex("#2e2b29"), hex("#9a948a"), hex("#7d776e")
local AMARELO, BRANCO, PRETO = hex("#c9a23a"), hex("#d8d4c8"), hex("#1c1c1e")
local FERRO, CONCRETO, TRONCO, SACO = hex("#4a4d52"), hex("#8d877d"), hex("#4a3a2c"), hex("#2a2c30")
local PASSO = math.pi / 3

function RuasModelo.giro(i: number): number return (i - 1) * PASSO end
-- ponto do mapa: na rua `i`, a `z` do centro e `x` para o lado
function RuasModelo.ponto(i: number, x: number, z: number, y: number?): Vector3
	local a = RuasModelo.giro(i)
	return Vector3.new(x * math.cos(a) + z * math.sin(a), y or 0, -x * math.sin(a) + z * math.cos(a))
end

-- `p` cai no asfalto ou na calçada (ou a `m` studs) de alguma rua ou da avenida?
function RuasModelo.naRua(p: Vector3, m: number): boolean
	local borda = RuasModelo.MEIA + RuasModelo.CALCADA + m
	local maior = 0
	for i = 1, 6 do
		local a = RuasModelo.giro(i)
		local z = p.X * math.sin(a) + p.Z * math.cos(a)
		local x = p.X * math.cos(a) - p.Z * math.sin(a)
		maior = math.max(maior, z)
		local fim = if i == RuasModelo.RIO.rua then RuasModelo.RIO.fim else RuasModelo.FIM
		if z > 0 and z < fim + 30 + m and math.abs(x) < borda then return true end
	end
	return maior < RuasModelo.FORA + RuasModelo.CALCADA + m -- dentro do hexágono: avenida e escola
end

-- `p` está dentro do canal do rio, abaixo da ponte (ou a `m` studs das beiras)?
function RuasModelo.noRio(p: Vector3, m: number): boolean
	local a = RuasModelo.giro(RuasModelo.RIO.rua)
	local z = p.X * math.sin(a) + p.Z * math.cos(a)
	return p.Y < -1.5 and z > RuasModelo.RIO.de - m and z < RuasModelo.RIO.ate + m
end

local function sorteador(semente: number): (number, number) -> number
	local s = semente
	return function(a: number, b: number): number
		s = (s * 1103515245 + 12345) % 2147483648
		return a + (b - a) * s / 2147483648
	end
end

-- corta a calçada (e o que está em cima dela) onde sai uma rua menor: devolve os pedaços que sobram em z
local function naEsquina(z: number): number?
	for _, d in RuasModelo.TRAVESSAS do if z > d - 16 and z < d + 1.4 then return d - 16 end end
	return nil
end
local function semEsquina(x: number, z: number, sx: number, sz: number): { { number } }
	local a, b = math.min(math.abs(x), math.abs(x + sx)), math.max(math.abs(x), math.abs(x + sx))
	if x * (x + sx) < 0 or a < RuasModelo.MEIA - 0.8 or b > RuasModelo.MEIA + RuasModelo.CALCADA + 0.1 or z < RuasModelo.FORA then return { { z, sz } } end
	local L: { { number } } = {}
	local z0, z1 = z, z + sz
	for _, d in RuasModelo.TRAVESSAS do
		local c0, c1 = d - 16, d + 1.4
		if z1 <= c0 or z0 >= c1 then continue end
		if z0 < c0 then table.insert(L, { z0, c0 - z0 }) end
		z0 = c1
	end
	if z1 - z0 > 0.05 then table.insert(L, { z0, z1 - z0 }) end
	return L
end

function RuasModelo.montar(): ({ Trecho }, { CarroModelo.Vaga })
	local trechos: { Trecho } = {}
	local vagas: { CarroModelo.Vaga } = {}
	local TAN = math.tan(math.pi / 6)
	for i, rua in RuasModelo.RUAS do
		local r = sorteador(1000 + i * 77)
		local t: Trecho = { nome = rua.nome, giro = RuasModelo.giro(i), solido = {}, visual = {}, loot = {} }
		local luzes: { Vector3 } = {} -- dos postes que ainda acendem
		t.luzes = luzes
		local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
			for _, p in semEsquina(x, z, sx, sz) do table.insert(t.solido, { o = Vector3.new(x, y, p[1]), s = Vector3.new(sx, sy, p[2]), c = c, mat = mat }) end
		end
		local function V(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
			-- pintura e remendo não passam por cima dos bueiros
			if y < 0.2 and (sy < 0.1 or mat == M.Grass) then
				for _, b in RuasModelo.BUEIROS do
					if z < b + 6.1 and z + sz > b - 6.1 and math.abs(x + sx / 2) < 12 and sx < 19 then return end
				end
			end
			for _, p in semEsquina(x, z, sx, sz) do table.insert(t.visual, { o = Vector3.new(x, y, p[1]), s = Vector3.new(sx, sy, p[2]), c = c, mat = mat }) end
		end
		local D, F, W, CAL, FIM = RuasModelo.DENTRO, RuasModelo.FORA, RuasModelo.MEIA, RuasModelo.CALCADA, RuasModelo.FIM
		local dy = (i % 2) * 0.03 -- os lados da avenida se cruzam nas quinas: alturas diferentes para não piscar

		-- ===== lado da avenida =====
		if i % 2 == 1 then -- vão do bueiro da avenida (a borda é do EsgotoModelo)
			local b = RuasModelo.BUEIRO_AVENIDA
			V(-F * TAN, 0, D, F * TAN + b - 6, 0.1 + dy, F - D, ASFALTO, M.Asphalt); V(b + 6, 0, D, F * TAN - b - 6, 0.1 + dy, F - D, ASFALTO, M.Asphalt)
		else
			V(-F * TAN, 0, D, 2 * F * TAN, 0.1 + dy, F - D, ASFALTO, M.Asphalt)
		end
		local meio = (D + F) / 2
		for x = -math.floor(meio * TAN / 14) * 14, meio * TAN - 8, 14 do V(x - 3.5, 0.1 + dy, meio - 0.25, 7, 0.03, 0.5, AMARELO) end
		S(-(D - CAL) * TAN, 0, D - CAL, 2 * (D - CAL) * TAN, 0.4 + dy, CAL, CALCADA, M.Concrete)
		V(-(D - 0.5) * TAN, 0, D - 0.5, 2 * (D - 0.5) * TAN, 0.45 + dy, 0.5, MEIO_FIO, M.Concrete)
		for _, l in { -1, 1 } do
			local a, b = W + CAL, (F + CAL) * TAN
			S(if l > 0 then a else -b, 0, F, b - a, 0.4 + dy, CAL, CALCADA, M.Concrete)
			V(if l > 0 then a else -b, 0, F, b - a, 0.45 + dy, 0.5, MEIO_FIO, M.Concrete)
		end
		-- entrada da escola: liga a avenida ao portão, só no lado da frente
		if i == 1 then
			V(-9, 0, 59, 18, 0.12, D - 59, ASFALTO, M.Asphalt); V(-9, 0.4, D - CAL, 18, 0.09, CAL, hex("#6f6a63"), M.Concrete)
			for _, x in { -9.8, 9 } do V(x, 0, 60, 0.8, 0.4, D - CAL - 60, MEIO_FIO, M.Concrete) end
			for z = 66, 100, 10 do for _, x in { -13, 11.6 } do S(x, 0, z, 1.4, 2.6, 1.4, CONCRETO, M.Concrete); V(x - 0.05, 1.6, z - 0.05, 1.5, 0.5, 1.5, AMARELO) end end
		end

		-- ===== a rua =====
		do
			local z = F
			for _, b in RuasModelo.BUEIROS do -- a borda de cada bueiro é do EsgotoModelo
				V(-W, 0, z, 2 * W, 0.1, b - 6 - z, ASFALTO, M.Asphalt)
				z = b + 6
			end
			if i == RuasModelo.RIO.rua then -- para na ponte e continua do outro lado
				V(-W, 0, z, 2 * W, 0.1, RuasModelo.RIO.de - z, ASFALTO, M.Asphalt); V(-W, 0, RuasModelo.RIO.ate, 2 * W, 0.1, RuasModelo.RIO.fim - RuasModelo.RIO.ate, ASFALTO, M.Asphalt)
			else V(-W, 0, z, 2 * W, 0.1, FIM - z, ASFALTO, M.Asphalt) end
		end
		for _, l in { -1, 1 } do -- asfalto na boca das ruas menores
			for _, d in RuasModelo.TRAVESSAS do table.insert(t.visual, { o = Vector3.new(if l > 0 then W else -W - CAL, 0, d - 16), s = Vector3.new(CAL, 0.1, 17.4), c = ASFALTO, mat = M.Asphalt }) end
			local x = if l > 0 then W else -W - CAL
			S(x, 0, F, CAL, 0.4, FIM - F - (if RuasModelo.CONTINUA[i] then 0 else 30), CALCADA, M.Concrete)
			V(if l > 0 then W else -W - 0.5, 0, F, 0.5, 0.45, FIM - F - 30, MEIO_FIO, M.Concrete)
			for z = F + 12, FIM - 40, 12 do V(x, 0.4, z, CAL, 0.02, 0.15, MEIO_FIO) end -- juntas da calçada
		end
		for z = F + 22, FIM - 40, 14 do if r(0, 1) > 0.12 then V(-0.25, 0.1, z, 0.5, 0.03, 7, AMARELO) end end
		for k = 0, 6 do V(-W + 0.8 + k * 2.8, 0.1, F + 6, 1.6, 0.03, 8, BRANCO) end -- faixa de pedestre
		V(-W, 0.1, F + 16, W - 0.6, 0.03, 0.8, BRANCO)
		-- remendos, rachaduras e bueiros
		for _ = 1, 34 do
			local z, x = r(F + 20, FIM - 20), r(-W + 1, W - 5)
			V(x, 0.1, z, r(2, 5), 0.02, r(2, 8), REMENDO, M.Asphalt)
		end
		for _ = 1, 26 do
			local z, x = r(F + 20, FIM - 10), r(-W + 1, W - 4)
			for k = 0, 3 do V(x + k * r(0.5, 0.9), 0.1, z + k * 1.3, 0.18, 0.025, 1.6, PRETO) end
		end
		for z = F + 40, FIM - 60, 90 do V(-W + 0.1, 0.1, z + 20, 1, 0.05, 3, PRETO) end
		-- mato nas juntas e poeira de terra avançando pelas beiras
		for _ = 1, 30 do local l = if r(0, 1) < 0.5 then -1 else 1; V(l * (W + 0.4) - 0.5, 0.1, r(F + 10, FIM - 40), 1, r(0.4, 1.1), r(0.6, 2.4), hex("#6a7340"), M.Grass) end

		-- postes a cada 48, alternando o lado
		local n = 0
		for z0 = F + 30, FIM - 50, 48 do
			local esq = naEsquina(z0)
			local z = if esq then esq - 2 else z0
			n += 1
			local l = if n % 2 == 0 then 1 else -1
			local x = l * (W + 3.6)
			if r(0, 1) < 0.22 then
				S(x - 0.5, 0, z - 0.5, 1, 1.6, 1, CONCRETO, M.Concrete) -- toco, e o poste caído ao longo da calçada
				S(x - 0.45, 0.4, z + 1, 0.9, 0.9, 16, CONCRETO, M.Concrete); V(x - 0.3, 1.2, z + 15, 0.5, 0.4, 4, FERRO, M.Metal)
			else
				S(x - 0.5, 0, z - 0.5, 1, 18, 1, CONCRETO, M.Concrete)
				V(if l > 0 then x - 6 else x, 17, z - 0.2, 6, 0.4, 0.4, FERRO, M.Metal); V(if l > 0 then x - 7.4 else x + 5, 16.6, z - 0.5, 2.4, 0.6, 1, hex("#c9c2a8"))
				if n % 4 ~= 0 then V(if l > 0 then x - 7.2 else x + 5.2, 16.52, z - 0.3, 2, 0.1, 0.6, hex("#ffe2a8"), M.Neon); table.insert(luzes, Vector3.new(x - l * 6.2, 16, z)) end
				V(x - 1.8, 14.6, z - 0.2, 3.6, 0.35, 0.35, TRONCO, M.Wood)
			end
		end
		-- hidrantes, lixo e árvores secas
		for z = F + 55, FIM - 60, 130 do local l = if r(0, 1) < 0.5 then -1 else 1; local x = l * (W + 2) - 0.6; S(x, 0.4, z, 1.2, 2.2, 1.2, hex("#a83228"), M.Metal); V(x - 0.4, 1.6, z + 0.3, 2, 0.6, 0.6, hex("#c9a23a"), M.Metal) end
		for _ = 1, 9 do
			local l, z = if r(0, 1) < 0.5 then -1 else 1, r(F + 20, FIM - 50)
			for _ = 1, 3 do local q = r(1.2, 2); V(l * (W + 3) - 1 + r(-1, 1), 0.4, z + r(-1.6, 1.6), q, q * 0.8, q, SACO, M.SmoothPlastic) end
		end
		for _ = 1, if RuasModelo.COM_BAIRRO[i] then 0 else 10 do
			local l, z, h = if r(0, 1) < 0.5 then -1 else 1, r(F + 24, FIM - 50), r(8, 13)
			local x = l * (W + CAL + r(3, 7))
			S(x, 0, z, 1.2, h, 1.2, TRONCO, M.Wood)
			V(x - 3, h * 0.62, z + 0.3, 3, 0.6, 0.6, TRONCO, M.Wood); V(x + 1.2, h * 0.76, z + 0.3, 3.4, 0.5, 0.5, TRONCO, M.Wood); V(x + 0.4, h * 0.5, z + 1.2, 0.5, 0.5, 3.4, TRONCO, M.Wood); V(x + 4, h * 0.76, z + 0.3, 0.5, 2.4, 0.5, TRONCO, M.Wood)
		end

		-- placa com o nome na esquina, lida de quem vem do centro (e o verso de quem volta)
		local pw = Letras.largura(rua.nome) * 0.32 + 1.6
		for _, l in { -1, 1 } do
			local x = l * (W + CAL + 1)
			S(x - 0.3, 0, F + 5, 0.6, 11, 0.6, FERRO, M.Metal)
			local px = if l > 0 then x - 1 else x + 1 - pw
			V(px, 8.2, F + 4.8, pw, 2.8, 0.2, rua.cor, M.Metal); V(px - 0.15, 8.05, F + 4.85, pw + 0.3, 3.1, 0.12, BRANCO, M.Metal)
			Letras.escrever(t.visual, rua.nome, px + pw / 2, 9.6, F + 4.7, 0.32, 0.1, -1, BRANCO)
			Letras.escrever(t.visual, "ESCOLA", px + pw / 2, 9.6, F + 5, 0.32, 0.1, 1, PRETO)
		end
		-- barreira meio aberta uns metros à frente
		if i ~= 1 then
			for _, k in { -8.6, -5, 5.6 } do S(k, 0, F + 27 + r(-1.5, 1.5), 3.2, 3, 1.6, BRANCO, M.Concrete); V(k - 0.05, 1.4, F + 25.4, 3.3, 0.7, 0.1, hex("#c96a2a")) end
		end

		-- ===== o fim: asfalto quebrado, blocos caídos e uma ruína para entrar (ninho) =====
		if not RuasModelo.CONTINUA[i] and i ~= RuasModelo.RIO.rua then
			for _ = 1, 26 do local q = r(2, 6); V(r(-W, W - q), 0.1, r(FIM - 38, FIM - 6), q, 0.06, r(2, 6), hex("#5b5044"), M.Ground) end
			for _ = 1, 10 do local q = r(1.6, 4); S(r(-W - 4, W + 2), 0, r(FIM - 26, FIM - 2), q, r(0.6, 1.8), r(1.6, 4), CONCRETO, M.Concrete) end
			local rz = FIM + 6
			for k = 0, 8 do
				local x = -18 + k * 4
				if k ~= 4 then S(x, 0, rz, 4, r(4, 12), 1.2, hex("#a89c8c"), M.Plaster) end -- frente, com a porta
				S(x, 0, rz + 26, 4, r(6, 14), 1.2, hex("#a89c8c"), M.Plaster)
			end
			for k = 0, 5 do S(-18, 0, rz + 1.2 + k * 4.1, 1.2, r(3, 13), 4.1, hex("#a89c8c"), M.Plaster); S(16.8, 0, rz + 1.2 + k * 4.1, 1.2, r(3, 13), 4.1, hex("#a89c8c"), M.Plaster) end
			V(-18, 0, rz, 36, 0.12, 27, hex("#7f776b"), M.Concrete)
			for _ = 1, 6 do local q = r(1.5, 3.4); S(r(-15, 12), 0, r(rz + 8, rz + 21), q, r(0.8, 2.4), q, CONCRETO, M.Concrete) end
			table.insert(t.loot, Vector3.new(-9, 0.2, rz + 6)); table.insert(t.loot, Vector3.new(9, 0.2, rz + 5))
		end

		-- carros abandonados (o sistema Carros usa o `giro` da vaga nas ruas em diagonal)
		do
			local tipos, estados = { "seda", "picape", "kombi", "policia" }, { "largado", "batido", "aberto", "queimado", "largado" }
			local a = t.giro
			local function gira(p: Vector3): Vector3
				return Vector3.new(p.X * math.cos(a) + p.Z * math.sin(a), p.Y, -p.X * math.sin(a) + p.Z * math.cos(a))
			end
			local k = 0
			for z = F + 60, FIM - 70, 62 do
				k += 1
				local tipo, estado = tipos[(k + i) % 4 + 1], estados[(k + i) % 5 + 1]
				local lado = if k % 2 == 0 then 1 else -1
				local cor = CarroModelo.CORES[(k * 3 + i) % #CarroModelo.CORES + 1]
				local rc = function(x: number?, y: number?): number return r(x or 0, y or 1) end
				local v = CarroModelo.colocar(t.solido, t.visual, CarroModelo.montar(tipo, cor, estado, rc), lado * 5, 0, z + r(-8, 8), false, lado, tipo, estado, cor)
				table.insert(vagas, {
					centro = gira(v.centro), bau = gira(v.bau), frente = gira(v.frente), tras = gira(v.tras), largura = v.largura,
					eixoX = v.eixoX, sentido = v.sentido, tipo = tipo, estado = estado, cor = cor, giro = a,
				})
			end
		end
		table.insert(trechos, t)
	end
	return trechos, vagas
end

return RuasModelo
