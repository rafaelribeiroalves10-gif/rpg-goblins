--!strict
-- Prédios caídos (ruínas grandes) para ENTRAR e achar loot, em blocos (1 unidade = 1 stud; origem no chão, no meio do
-- corpo do prédio; frente = +Z). Mesmo formato do PredioModelo: solido (colide), visual (enfeite), escadas, loot.
--   hotel:    "Hotel" de 10 andares com corredor e quartos (camas, armários). Do 4º andar para cima a metade direita
--             desabou em degraus (lajes quebradas, vergalhões para fora, pedaço de laje pendurado) e virou um morro de
--             entulho do lado de fora: dá para subir pelo entulho até o terraço do 3º e entrar pela beirada aberta.
--             Térreo com recepção; a escada em U vai do térreo até o telhado (caixa d'água e loot lá em cima).
--   torre:    torre de 12 andares que tombou inteira e está DEITADA no chão (120 studs). As lajes viraram paredes com
--             buracos de passagem, as janelas viraram claraboias (teto) e vãos nas laterais (o de baixo dá para pular
--             para dentro), móveis caídos no "chão" e paredes internas viraram mezaninos (sobe pelo armário em pé).
--             Sobrou o toco da base, de pé, com entulho em degraus até a laje que restou.
--   shopping: 3 pisos com átrio no meio (a claraboia desabou), escada no átrio até o telhado, lojas em volta (umas
--             fechadas, outras com a porta de enrolar meio abaixada), depósitos nos cantos e praça de alimentação. O
--             canto da frente à direita desabou "em panqueca": as lajes empilhadas viram uma rampa até o 1º piso.
-- O sorteio é fixo (semente), então o jogo e a galeria montam igual.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa
export type Modelo = { solido: { Caixa }, visual: { Caixa }, escadas: { Caixa }, loot: { Vector3 } }
type Fn = (number, number, number, number, number, number, Color3, Enum.Material?) -> ()
type Abertura = { a: number, l: number, b: number, h: number } -- centro ao longo da parede, largura, base, altura
type Sorteio = (number?, number?) -> number

local RuinaModelo = {}

local hex = Color3.fromHex
local M = Enum.Material
local FERRO = hex("#5a3a26")
local CINZAS = { hex("#8d877d"), hex("#a39c90"), hex("#6f6a63"), hex("#b5ad9f"), hex("#7b746a") }
local MADEIRA, MADEIRA2 = hex("#6a4e3a"), hex("#4c3b2e")

-- sorteio que dá sempre a mesma ruína
local function sorteador(semente: number): Sorteio
	local s = semente
	return function(a: number?, b: number?): number
		s = (s * 1103515245 + 12345) % 2147483648
		local r = s / 2147483648
		if a and b then return a + (b - a) * r end
		return r
	end
end

local function novo(): (Modelo, Fn, Fn)
	local mod: Modelo = { solido = {}, visual = {}, escadas = {}, loot = {} }
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	return mod, B, S
end

-- parede reta de a0 a a1 com aberturas (portas e janelas). eixoX: corre em X (ocupa z = fixo .. fixo + esp);
-- senão corre em Z (ocupa x = fixo .. fixo + esp)
local function parede(S: Fn, eixoX: boolean, fixo: number, a0: number, a1: number, y: number, H: number, esp: number, ab: { Abertura }, cor: Color3, mat: Enum.Material?)
	local function P(a: number, yy: number, len: number, h: number)
		if len <= 0.05 or h <= 0.05 then return end
		if eixoX then S(a, yy, fixo, len, h, esp, cor, mat) else S(fixo, yy, a, esp, h, len, cor, mat) end
	end
	table.sort(ab, function(p, q) return p.a < q.a end)
	local cur = a0
	for _, o in ab do
		local e0, e1 = math.max(cur, o.a - o.l / 2), math.min(a1, o.a + o.l / 2)
		if e1 > e0 then
			P(cur, y, e0 - cur, H)
			P(e0, y, e1 - e0, o.b)
			P(e0, y + o.b + o.h, e1 - e0, H - o.b - o.h)
			cur = e1
		end
	end
	P(cur, y, a1 - cur, H)
end

-- grade de células (fileira j em Z, coluna i em X, a partir de 1); tem(i, j) é chamado uma vez por célula, em ordem
local function grade(nx: number, nz: number, tem: (number, number) -> boolean): { { boolean } }
	local g: { { boolean } } = {}
	for j = 1, nz do
		local fila: { boolean } = {}
		for i = 1, nx do fila[i] = tem(i, j) end
		g[j] = fila
	end
	return g
end

-- laje a partir da grade, juntando as células seguidas de cada fileira num bloco só
local function laje(S: Fn, x0: number, z0: number, cel: number, y: number, esp: number, g: { { boolean } }, cor: Color3, mat: Enum.Material?)
	for j, fila in g do
		local i = 1
		while i <= #fila do
			if fila[i] then
				local i1 = i
				while i1 < #fila and fila[i1 + 1] do i1 += 1 end
				S(x0 + (i - 1) * cel, y, z0 + (j - 1) * cel, (i1 - i + 1) * cel, esp, cel, cor, mat)
				i = i1 + 1
			else
				i += 1
			end
		end
	end
end

-- escada em U num poço de 8 (X) x 12 (Z) a partir do canto (sx, sz), do andar y até y + H (H par): degraus de 1 stud.
-- Sobe-se pelo lado -Z na metade sx..sx+4 (lance indo para +Z), patamar no fundo, e chega-se em cima pela outra metade
-- (sx+4..sx+8) de volta ao lado -Z. A laje de cima precisa de um buraco em todo o poço.
local function escada(S: Fn, sx: number, sz: number, y: number, H: number, cor: Color3)
	local n = H // 2
	for k = 1, n do
		S(sx, y + k - 1, sz + (k - 1) * 1.5, 4, 1, 1.5, cor, M.Concrete)
		S(sx + 4, y + n + k - 1, sz + (n - k) * 1.5, 4, 1, 1.5, cor, M.Concrete)
	end
	S(sx, y + n - 1, sz + n * 1.5, 8, 1, 12 - n * 1.5, cor, M.Concrete) -- patamar
end

-- guarda-corpo em volta do poço da escada, na altura da laje de cima (menos no lado da chegada)
local function guardaPoco(S: Fn, sx: number, sz: number, y: number)
	S(sx - 0.3, y, sz, 0.3, 1.1, 12, FERRO, M.Metal)
	S(sx + 8, y, sz, 0.3, 1.1, 12, FERRO, M.Metal)
	S(sx - 0.3, y, sz + 12, 8.6, 1.1, 0.3, FERRO, M.Metal)
end

-- pedaços de concreto soltos numa área (os grandes colidem)
local function entulho(B: Fn, S: Fn, r: Sorteio, x0: number, z0: number, x1: number, z1: number, y: number, n: number)
	for _ = 1, n do
		local sx, sy, sz = r(0.6, 3.2), r(0.3, 1.5), r(0.6, 3.2)
		local x, z = r(x0, math.max(x0, x1 - sx)), r(z0, math.max(z0, z1 - sz))
		local c = CINZAS[math.floor(r(1, #CINZAS + 0.99))]
		if sx * sz > 4 then S(x, y, z, sx, sy, sz, c, M.Concrete) else B(x, y, z, sx, sy, sz, c, M.Concrete) end
	end
end

-- vergalhões enferrujados saindo de uma beirada quebrada. eixoX: a beirada corre em X (em z = fixo); senão corre em
-- Z (em x = fixo). sinal: para que lado saem (+1 / -1)
local function ferros(B: Fn, r: Sorteio, eixoX: boolean, fixo: number, a0: number, a1: number, y: number, comp: number, sinal: number)
	local a = a0 + r(0.3, 1.2)
	while a < a1 do
		local L = r(0.5, comp)
		local yy = y + r(-0.35, 0.25)
		local o = if sinal > 0 then fixo else fixo - L
		if eixoX then B(a, yy, o, 0.12, 0.12, L, FERRO, M.CorrodedMetal) else B(o, yy, a, L, 0.12, 0.12, FERRO, M.CorrodedMetal) end
		a += r(0.7, 2)
	end
end

-- o que fica no vão de uma janela: vidro inteiro (colide), tábuas pregadas (colide), um caco no canto ou nada
local function vidraca(B: Fn, S: Fn, r: Sorteio, eixoX: boolean, fixo: number, esp: number, o: Abertura, y: number, vidro: Color3)
	local t = r()
	local meio = fixo + esp / 2 - 0.1
	local function P(f: Fn, a: number, yy: number, len: number, h: number, c: Color3, mat: Enum.Material)
		if eixoX then f(a, yy, meio, len, h, 0.2, c, mat) else f(meio, yy, a, 0.2, h, len, c, mat) end
	end
	local a0 = o.a - o.l / 2
	if t < 0.2 then
		P(S, a0, y + o.b, o.l, o.h, vidro, M.Glass)
	elseif t < 0.32 then
		for k = 0, 2 do P(S, a0 - 0.2, y + o.b + 0.5 + k * 1.4, o.l + 0.4, 0.8, hex("#7a5a3a"), M.WoodPlanks) end
	elseif t < 0.65 then
		P(B, a0, y + o.b, o.l * r(0.25, 0.45), o.h * r(0.3, 0.6), vidro, M.Glass)
	end
end

-- letreiro em pixels (fonte 3x5) em pé na frente (z), centrado em xc; faltam = letras que caíram
local FONTE: { [string]: { string } } = {
	H = { "101", "101", "111", "101", "101" }, O = { "111", "101", "101", "101", "111" },
	T = { "111", "010", "010", "010", "010" }, E = { "111", "100", "110", "100", "111" },
	L = { "100", "100", "100", "100", "111" }, S = { "111", "100", "111", "001", "111" },
	P = { "111", "101", "111", "100", "100" }, I = { "111", "010", "010", "010", "111" },
	N = { "101", "111", "111", "101", "101" }, G = { "111", "100", "101", "101", "111" },
}
local function letreiro(B: Fn, txt: string, xc: number, y: number, z: number, p: number, cor: Color3, faltam: { [number]: boolean })
	local n = #txt
	local x0 = xc - (n * 4 - 1) * p / 2
	for i = 1, n do
		local g = FONTE[string.sub(txt, i, i)]
		if g and not faltam[i] then
			for lin = 1, 5 do
				for col = 1, 3 do
					if string.sub(g[lin], col, col) == "1" then
						B(x0 + ((i - 1) * 4 + col - 1) * p, y + (5 - lin) * p, z, p, p, p * 0.6, cor, M.SmoothPlastic)
					end
				end
			end
		end
	end
end

-- ===================================== HOTEL =====================================
function RuinaModelo.hotel(): Modelo
	local mod, B, S = novo()
	local r = sorteador(31)
	local H, N = 10, 10 -- altura do andar e andares
	local fach, faixa, interna = hex("#c9b49a"), hex("#a8957c"), hex("#b9ad98")
	local piso, carpete, vidro = hex("#8a8178"), hex("#6b3a35"), hex("#5b6b70")
	local SX, SZ = -28, -12 -- poço da escada (8 x 12), no canto de trás à esquerda
	-- até onde (x) cada andar ainda existe: do 4º para cima a metade direita desabou em degraus (a frente vai mais longe)
	local CORTE: { [number]: number } = { [0] = 28, 28, 28, 12, 12, 4, 4, -4, -12, -12 }
	local function lim(f: number, z: number): number
		local c = CORTE[f] or -28
		if f >= 3 and z > 4 then c += 4 end
		return math.min(c, 28)
	end
	-- lajes (a laje f é o teto do andar f-1: existe até onde o andar de baixo existe), com buracos
	local lajes: { [number]: { { boolean } } } = {}
	for f = 1, N do
		lajes[f] = grade(14, 8, function(i, j)
			local x1, zc = -28 + i * 4, -16 + (j - 0.5) * 4
			if x1 > lim(f - 1, zc) then return false end
			if i <= 2 and j >= 2 and j <= 4 then return false end -- poço da escada
			if f >= 2 and not (i <= 4 and j <= 5) and r() < 0.07 then return false end -- laje furada
			return true
		end)
		laje(S, -28, -16, 4, f * H - 0.8, 0.8, lajes[f], piso, M.Concrete)
	end
	local function chao(f: number, x: number, z: number): boolean
		if f == 0 then return true end
		local fila = lajes[f][math.floor((z + 16) / 4) + 1]
		return fila ~= nil and fila[math.floor((x + 28) / 4) + 1] == true
	end
	S(-28, 0, -16, 56, 0.2, 32, hex("#a49a8c"), M.Marble) -- piso do saguão

	local cand: { [number]: { Vector3 } } = {} -- onde pode nascer loot, por andar
	for f = 0, N - 1 do
		local y = f * H
		local hi = H - 0.8
		local alto = if f == N - 1 then H + 1.2 else H -- último andar: mureta do telhado
		cand[f] = {}
		-- ===== fachadas (por fora da grade) =====
		local lF, lT = lim(f, 16), lim(f, -16)
		local ab: { Abertura } = {}
		for _, cx in { -24, -16, -8, 0, 8, 16, 24 } do
			if f == 0 then
				table.insert(ab, if cx == 0 then { a = 0, l = 10, b = 0, h = 7 } else { a = cx, l = 5, b = 1, h = 6 })
			else
				table.insert(ab, { a = cx, l = 3.5, b = 3, h = 4.5 })
			end
		end
		local fimF = if lF >= 28 then 28.8 else lF
		parede(S, true, 16, -28.8, fimF, y, alto, 0.8, ab, fach, M.Concrete)
		for _, o in ab do
			if o.b > 0 and o.a + o.l / 2 < fimF then vidraca(B, S, r, true, 16, 0.8, o, y, vidro) end
		end
		ab = {}
		for _, cx in { -24, -16, -8, 0, 8, 16, 24 } do
			if f == 0 then
				table.insert(ab, if cx == 0 then { a = 0, l = 3, b = 0, h = 7 } else { a = cx, l = 5, b = 1, h = 6 })
			else
				table.insert(ab, { a = cx, l = 3.5, b = 3, h = 4.5 })
			end
		end
		local fimT = if lT >= 28 then 28.8 else lT
		parede(S, true, -16.8, -28.8, fimT, y, alto, 0.8, ab, fach, M.Concrete)
		for _, o in ab do
			if o.b > 0 and o.a + o.l / 2 < fimT then vidraca(B, S, r, true, -16.8, 0.8, o, y, vidro) end
		end
		ab = { { a = -8, l = 3.5, b = 3, h = 4.5 }, { a = 10, l = 3.5, b = 3, h = 4.5 } }
		parede(S, false, -28.8, -16, 16, y, alto, 0.8, ab, fach, M.Concrete)
		for _, o in ab do vidraca(B, S, r, false, -28.8, 0.8, o, y, vidro) end
		if lT >= 28 and lF >= 28 then S(28, y, -16, 0.8, H, 32, fach, M.Concrete) end -- lado direito (enterrado no entulho)
		-- faixa da laje por fora (só onde o andar ainda existe)
		if f >= 1 then
			B(-29.1, y - 0.6, 16.8, fimF + 29.1, 0.7, 0.3, faixa, M.Concrete)
			B(-29.1, y - 0.6, -17.1, fimT + 29.1, 0.7, 0.3, faixa, M.Concrete)
		end
		-- escada até o andar de cima (do último vai ao telhado)
		escada(S, SX, SZ, y, H, hex("#9a9286"))
		guardaPoco(S, SX, SZ, y + H)
		if f == 0 then
			-- saguão: parede da escada, recepção, sofás e colunas
			parede(S, false, -12.2, -16, -0.2, y, hi, 0.4, { { a = -8, l = 3, b = 0, h = 7 } }, interna, M.Plaster)
			parede(S, true, -0.2, -28, -12, y, hi, 0.4, {}, interna, M.Plaster)
			S(-6, 0.2, -11, 12, 3.4, 2, MADEIRA, M.Wood); B(-6, 3.6, -11, 12, 0.2, 2.4, hex("#3a2a20"), M.Wood) -- balcão
			S(6, 0.2, 6, 5, 1.6, 2.2, hex("#5a2e2a"), M.Fabric); S(-11, 0.2, 7, 2.2, 1.6, 5, hex("#5a2e2a"), M.Fabric)
			for _, c in { { -16, 2 }, { 16, 2 }, { 16, -6 } } do S(c[1] - 0.8, 0.2, c[2] - 0.8, 1.6, hi, 1.6, faixa, M.Concrete) end
			S(-7, 7.6, 16.8, 14, 0.6, 4, faixa, M.Concrete) -- marquise
			letreiro(B, "HOTEL", 0, 8.2, 19.5, 0.8, hex("#b3392c"), { [4] = true })
			B(9, 0.2, 21, 2.4, 0.5, 4, hex("#b3392c"), M.SmoothPlastic) -- o "E" caído na calçada
			table.insert(cand[0], Vector3.new(-2, 0.2, -13)); table.insert(cand[0], Vector3.new(14, 0.2, -10))
		else
			-- corredor (z 0..4) com uma porta para cada quarto, e as divisões dos quartos
			local portas: { Abertura } = {}
			for _, cx in { -16, -8, 0, 8, 16, 24 } do table.insert(portas, { a = cx, l = 2.4, b = 0, h = 7 }) end
			local lc = lim(f, 0)
			parede(S, true, -0.2, -28, lc, y, hi, 0.4, portas, interna, M.Plaster)
			portas = {}
			for _, cx in { -24, -16, -8, 0, 8, 16, 24 } do table.insert(portas, { a = cx, l = 2.4, b = 0, h = 7 }) end
			parede(S, true, 3.8, -28, lc, y, hi, 0.4, portas, interna, M.Plaster)
			B(-28, y, 0.2, lc + 28, 0.05, 3.6, carpete, M.Fabric)
			for _, bx in { -12, -4, 4, 12, 20 } do
				if bx < lim(f, -8) - 0.5 and r() > 0.1 then parede(S, false, bx - 0.2, -16, -0.2, y, hi, 0.4, {}, interna, M.Plaster) end
			end
			for _, bx in { -20, -12, -4, 4, 12, 20 } do
				if bx < lim(f, 10) - 0.5 and r() > 0.1 then parede(S, false, bx - 0.2, 4.2, 16, y, hi, 0.4, {}, interna, M.Plaster) end
			end
			-- móveis dos quartos e onde o loot pode nascer
			local quartos: { { number } } = {}
			for _, q in { { -28, -20 }, { -20, -12 }, { -12, -4 }, { -4, 4 }, { 4, 12 }, { 12, 20 }, { 20, 28 } } do
				table.insert(quartos, { q[1], q[2], 4.2, 16, 1 })
				if q[1] >= -12 then table.insert(quartos, { q[1], q[2], -16, -0.2, -1 }) end
			end
			for _, q in quartos do
				local qa, qb, z0, z1, lado = q[1], q[2], q[3], q[4], q[5]
				local zc = (z0 + z1) / 2
				if qb <= lim(f, zc) then
					local zb = if lado > 0 then z1 - 5 else z0 + 0.5 -- cama encostada na fachada
					if chao(f, qa + 2, zb + 2) then
						S(qa + 0.6, y, zb, 3.2, 1.4, 4.5, hex("#d8cfc0"), M.Fabric)
						B(qa + 0.6, y, if lado > 0 then z1 - 0.6 else z0 + 0.1, 3.2, 3, 0.5, MADEIRA, M.Wood)
					end
					if r() < 0.5 and chao(f, qb - 1, zc) then
						if r() < 0.5 then S(qb - 1.4, y, zc - 1.3, 1, 5, 2.6, MADEIRA2, M.Wood) -- armário em pé
						else S(qb - 5.6, y, zc - 1.3, 5, 1, 2.6, MADEIRA2, M.Wood) end -- tombado
					end
					local lp = Vector3.new(qa + (qb - qa) * 0.7, y, if lado > 0 then z0 + 2.5 else z1 - 2.5)
					if chao(f, lp.X, lp.Z) then table.insert(cand[f], lp) end
				end
			end
		end
	end
	-- telhado: caixa d'água, antena e loot
	S(-26, N * H, 6, 5, 4, 5, hex("#4a5866"), M.CorrodedMetal); B(-24, N * H, 7, 0.3, 7, 0.3, FERRO, M.Metal)

	-- ===== o desabamento =====
	for f = 1, N do
		local y = f * H
		for _, faixaZ in { { -16, 4 }, { 4, 16 } } do
			local za, zb = faixaZ[1], faixaZ[2]
			local beira = lim(f - 1, (za + zb) / 2)
			if beira < 28 then
				ferros(B, r, false, beira, za, zb, y - 0.4, 2.4, 1)
				if r() < 0.55 then -- pedaço de laje pendurado na beirada (dá para subir nele)
					local w = r(5, 9)
					local z = r(za, zb - w)
					for k = 1, 3 do S(beira + (k - 1) * 1.5, y - 0.8 - k, z, 1.5, 1, w, piso, M.Concrete) end
				end
			end
			-- entulho no terraço que ficou (onde o andar de cima caiu)
			local ate = lim(f, (za + zb) / 2)
			if f >= 3 and f < N and ate < beira then entulho(B, S, r, ate + 0.5, za + 0.5, beira, zb - 0.5, y, if f == 3 then 14 else 5) end
		end
	end
	-- o morro de entulho do lado direito, em degraus de 1 stud, do chão até o terraço do 3º andar (y = 30)
	local function topoMorro(x: number): number return 31 - (math.floor((x - 28.8) / 1.3) + 1) end
	for k = 1, 30 do
		local zz = 12 - k * 0.12 + r(-0.8, 0.8)
		S(28.8 + (k - 1) * 1.3, 0, -zz + r(-0.5, 0.5), 1.3, 31 - k, zz * 2, CINZAS[k % #CINZAS + 1], M.Concrete)
	end
	for _ = 1, 34 do -- pedras, placas e ferros por cima do morro
		local x = r(29, 66)
		local z = r(-10, 9)
		local s = r(0.6, 2.4)
		B(x, topoMorro(x), z, s, r(0.4, 1.2), r(0.6, 2.4), CINZAS[math.floor(r(1, 5.99))], M.Concrete)
	end
	for _ = 1, 10 do
		local x = r(30, 60)
		B(x, topoMorro(x), r(-9, 9), r(1.5, 3.5), 0.12, 0.12, FERRO, M.CorrodedMetal)
	end
	B(40, topoMorro(40), -13, 7, 0.7, 4.5, piso, M.Concrete); B(50, topoMorro(50), 9, 5, 0.7, 6, fach, M.Concrete) -- placas soltas
	entulho(B, S, r, 30, -20, 64, -13, 0, 12); entulho(B, S, r, 30, 13, 64, 20, 0, 12) -- espalhado no chão

	-- loot: 2 por andar, 2 no saguão, 1 no telhado e 1 no terraço do entulho
	for f = 0, N - 1 do
		local c = cand[f]
		for _ = 1, math.min(2, #c) do
			local i = math.floor(r(1, #c + 0.99))
			table.insert(mod.loot, table.remove(c, i) :: Vector3)
		end
	end
	if chao(N, -19, 10) then table.insert(mod.loot, Vector3.new(-19, N * H, 10)) end
	if chao(3, 22, -2) then table.insert(mod.loot, Vector3.new(22, 3 * H, -2)) end
	return mod
end

-- ===================================== TORRE TOMBADA =====================================
function RuinaModelo.torre(): Modelo
	local mod, B, S = novo()
	local r = sorteador(53)
	local XI, L = -50, 120 -- ponta quebrada (onde era a base) e comprimento (12 andares de 10 studs)
	local conc, conc2, vidro, interna = hex("#9a978f"), hex("#7f7c75"), hex("#58707a"), hex("#c2bcb0")
	-- chão = a fachada que ficou embaixo (janelas estouradas viradas para o chão)
	S(XI, 0, -10, L, 0.8, 20, conc2, M.Concrete)
	for k = 0, 11 do
		for _, zc in { -6, 0, 6 } do
			if r() < 0.6 then B(XI + 10 * k + 2.75, 0.8, zc - 1.75, 4.5, 0.05, 3.5, if r() < 0.5 then vidro else hex("#2a2826"), M.Glass) end
		end
	end
	-- teto = a outra fachada: as janelas viraram claraboias; em dois andares o meio afundou
	for k = 0, 11 do
		local x = XI + 10 * k
		S(x, 19.2, -10, 2.75, 0.8, 20, conc, M.Concrete)
		S(x + 7.25, 19.2, -10, 2.75, 0.8, 20, conc, M.Concrete)
		if k == 4 or k == 9 then
			S(x + 3, 0.8, -6, 4, 0.8, 11, conc, M.Concrete) -- o pedaço que caiu lá dentro
			ferros(B, r, true, -10, x + 2.75, x + 7.25, 19.6, 1.5, 1)
		else
			for _, zz in { { -10, -7.75 }, { -4.25, -1.75 }, { 1.75, 4.25 }, { 7.75, 10 } } do
				S(x + 2.75, 19.2, zz[1], 4.5, 0.8, zz[2] - zz[1], conc, M.Concrete)
			end
			for _, z in { -7.75, -1.75, 4.25 } do
				if r() < 0.3 then S(x + 2.75, 19.5, z, 4.5, 0.2, 3.5, vidro, M.Glass) end
			end
		end
	end
	-- laterais: as janelas viraram vãos deitados em 3 fileiras (a de baixo dá para pular para dentro)
	local CHEIO_Y = { { 0.8, 1.45 }, { 5.75, 2.9 }, { 12.15, 2.9 }, { 18.55, 0.65 } } -- {base, altura} entre os vãos
	for _, zf in { -10, 9.2 } do
		S(XI, 0.8, zf, 2.75, 18.4, 0.8, conc, M.Concrete)
		for k = 0, 11 do
			local x = XI + 10 * k
			for _, f in CHEIO_Y do S(x + 2.75, f[1], zf, 4.5, f[2], 0.8, conc, M.Concrete) end
			S(x + 7.25, 0.8, zf, if k == 11 then 2.75 else 5.5, 18.4, 0.8, conc, M.Concrete)
			for _, yb in { 2.25, 8.65, 15.05 } do
				local t = r()
				if t < 0.2 then S(x + 2.75, yb, zf + 0.3, 4.5, 3.5, 0.2, vidro, M.Glass)
				elseif t < 0.5 then B(x + 2.75, yb, zf + 0.3, r(1, 2), r(1, 2.5), 0.2, vidro, M.Glass) end
			end
		end
	end
	-- as lajes viraram paredes, com o buraco de passagem embaixo (às vezes rasgado até o teto)
	for k = 1, 11 do
		local zc = r(-5.5, 5.5)
		local alto = if r() < 0.3 then 18.4 else 8
		parede(S, false, XI + 10 * k - 0.4, -9.2, 9.2, 0.8, 18.4, 0.8, { { a = zc, l = 6, b = 0, h = alto } }, conc2, M.Concrete)
		ferros(B, r, false, XI + 10 * k - 0.4, zc - 3, zc + 3, 0.8 + alto, 1.2, if r() < 0.5 then 1 else -1)
	end
	S(XI + L - 0.8, 0.8, -9.2, 0.8, 18.4, 18.4, conc, M.Concrete) -- o antigo telhado fecha a outra ponta
	-- ponta quebrada (a antiga base): beirada irregular e vergalhões
	for _ = 1, 14 do
		local z = r(-10, 9)
		B(XI - r(0.5, 2), r(0, 18), z, r(0.5, 2), r(0.6, 2), r(0.8, 2.5), conc2, M.Concrete)
	end
	ferros(B, r, false, XI, -10, 10, 0.5, 2.5, -1); ferros(B, r, false, XI, -10, 10, 19.5, 2.5, -1)
	-- dentro: móveis caídos no "chão" e paredes internas que viraram mezanino
	type Movel = { c: Color3, x: number, y: number, z: number } -- cama, armário deitado, geladeira, sofá
	local moveis: { Movel } = {
		{ c = hex("#6a4e3a"), x = 4.5, y = 1.4, z = 3 }, { c = MADEIRA2, x = 2.6, y = 1.1, z = 4.5 },
		{ c = hex("#d9d6cf"), x = 2, y = 2, z = 2.2 }, { c = hex("#5a6a4a"), x = 3.5, y = 1, z = 2 },
	}
	for k = 0, 11 do
		local x = XI + 10 * k
		for _ = 1, math.floor(r(1, 3.99)) do
			local m = moveis[math.floor(r(1, 4.99))]
			S(r(x + 1, x + 4), 0.8, r(-8.5, 4), m.x, m.y, m.z, m.c, M.Wood)
		end
		if k ~= 4 and k ~= 9 and r() < 0.55 then
			local z0 = if r() < 0.5 then -9.2 else 0.4
			S(x + 0.4, 6, z0, 9.2, 0.4, 8.8, interna, M.Plaster)
			S(x + 1, 0.8, if z0 < 0 then 0.6 else -2.8, 2, 2.6, 2.2, MADEIRA2, M.Wood) -- armário em pé para subir
			table.insert(mod.loot, Vector3.new(x + 7, 6.4, z0 + 4.4))
		end
		if r() < 0.75 then table.insert(mod.loot, Vector3.new(x + 9.1, 0.8, r(-7, 7))) end
	end
	-- casa de máquinas e caixa d'água que rolaram do telhado
	S(XI + L + 1.5, 0, -4, 7, 6, 8, conc, M.Concrete); B(XI + L + 8.5, 0.5, -1.5, 0.2, 4.5, 3, hex("#4b4f52"), M.Metal)
	S(XI + L + 3, 0, 6, 6, 4, 4, hex("#4a5866"), M.CorrodedMetal)
	-- o toco da base que ficou de pé (2 andares, paredes rasgadas)
	local X0 = -80
	S(X0, 0, -10, 20, 0.2, 20, conc2, M.Concrete)
	for c = 0, 9 do
		local h = r(9, 20)
		if c == 4 or c == 5 then S(X0 + 2 * c, 7, 9.2, 2, h - 7, 0.8, conc, M.Concrete) -- porta
		else S(X0 + 2 * c, 0, 9.2, 2, h, 0.8, conc, M.Concrete) end
		S(X0 + 2 * c, 0, -10, 2, r(6, 18), 0.8, conc, M.Concrete)
		S(X0, 0, -10 + 2 * c, 0.8, r(9, 20), 2, conc, M.Concrete)
		S(-60.8, 0, -10 + 2 * c, 0.8, if c >= 3 and c <= 5 then 1 else r(2, 7), 2, conc, M.Concrete) -- o lado que rasgou
	end
	S(X0 + 0.8, 9.2, -9.2, 10, 0.8, 18.4, conc, M.Concrete) -- metade da laje do 1º andar
	ferros(B, r, false, X0 + 10.8, -9.2, 9.2, 9.6, 2.5, 1)
	for k = 1, 8 do S(-69.2 + (8 - k) * 1.4, 0, -4 + r(-0.5, 0.5), 1.4, 1.25 * k, 6, CINZAS[k % #CINZAS + 1], M.Concrete) end
	table.insert(mod.loot, Vector3.new(-76, 10, 5))
	table.insert(mod.loot, Vector3.new(-74, 0.2, -6))
	-- entre o toco e o corpo: entulho e marca no chão
	B(-62, 0, -14, 16, 0.05, 28, hex("#4a443e"), M.Ground)
	entulho(B, S, r, -60, -12, -50, 12, 0, 24)
	return mod
end

-- ===================================== SHOPPING =====================================
function RuinaModelo.shopping(): Modelo
	local mod, B, S = novo()
	local r = sorteador(77)
	local H = 8 -- altura do piso (térreo, 1º, 2º e o telhado em 24)
	local fach, faixa, interna, piso = hex("#d8d2c4"), hex("#3d5a6b"), hex("#e4ddd0"), hex("#bfb8aa")
	local vidro, metal = hex("#6a8088"), hex("#7d8288")
	local SX, SZ = -12, -8 -- escada no átrio
	local function desabou(x: number, z: number): boolean return x >= 16 and z >= 4 end -- canto da frente à direita
	local lajes: { [number]: { { boolean } } } = {}
	for f = 1, 3 do
		lajes[f] = grade(20, 14, function(i, j)
			local xc, zc = -40 + (i - 0.5) * 4, -28 + (j - 0.5) * 4
			if xc > -12 and xc < 12 and zc > -8 and zc < 8 then return false end -- átrio
			if desabou(xc, zc) then return false end
			local perto = xc > -16 and xc < 0 and zc < -4 and zc > -16 -- chegada da escada
			if not perto and r() < (if f == 3 then 0.12 else 0.04) then return false end
			return true
		end)
		laje(S, -40, -28, 4, f * H - 0.8, 0.8, lajes[f], piso, M.Concrete)
	end
	local function chao(f: number, x: number, z: number): boolean
		if f == 0 then return not desabou(x, z) end
		local fila = lajes[f][math.floor((z + 28) / 4) + 1]
		return fila ~= nil and fila[math.floor((x + 40) / 4) + 1] == true
	end
	S(-40, 0, -28, 80, 0.2, 56, piso, M.Marble) -- piso do térreo
	local cand: { Vector3 } = {}

	-- uma loja: parede da vitrine com o vão (aberto, porta de enrolar meio abaixada ou fechada), prateleiras e loot
	local function loja(f: number, eixoX: boolean, fixo: number, a: number, fundo: number, ab: { Abertura })
		local y = f * H
		local t = r()
		table.insert(ab, { a = a, l = 6, b = 0, h = 6.5 })
		local function P(f2: Fn, aa: number, yy: number, len: number, h: number, c: Color3, m: Enum.Material)
			if eixoX then f2(aa, yy, fixo + 0.1, len, h, 0.25, c, m) else f2(fixo + 0.1, yy, aa, 0.25, h, len, c, m) end
		end
		if t < 0.18 then
			P(S, a - 3, y, 6, 6.5, metal, M.CorrodedMetal) -- fechada
			return
		elseif t < 0.45 then
			P(S, a - 3, y + 5.2, 6, 1.3, metal, M.CorrodedMetal) -- meio abaixada (passa por baixo)
		else
			P(B, a - 3, y, r(0.8, 1.6), r(1, 3), vidro, M.Glass) -- caco da vitrine
		end
		-- prateleira no fundo e o loot no meio
		local dentro = fixo + (fundo - fixo) * 0.5
		local fundoP = if fundo > fixo then fundo - 1.4 else fundo + 0.2
		if eixoX then
			S(a - 3.4, y, fundoP, 6.8, 4.2, 1.2, hex("#8f8a80"), M.Metal)
			if chao(f, a, dentro) then table.insert(cand, Vector3.new(a, y + (if f == 0 then 0.2 else 0), dentro)) end
		else
			S(fundoP, y, a - 3.4, 1.2, 4.2, 6.8, hex("#8f8a80"), M.Metal)
			if chao(f, dentro, a) then table.insert(cand, Vector3.new(dentro, y + (if f == 0 then 0.2 else 0), a)) end
		end
	end

	for f = 0, 2 do
		local y = f * H
		local hi = H - 0.8
		local alto = if f == 2 then H + 1.2 else H
		-- ===== fachadas =====
		local ab: { Abertura } = {}
		if f == 0 then
			table.insert(ab, { a = 0, l = 8, b = 0, h = 6.5 })
			for _, cx in { -24, -16, -8, 8 } do table.insert(ab, { a = cx, l = 5, b = 1, h = 4.5 }) end
		else
			for _, cx in { -32, -16, 0, 8 } do table.insert(ab, { a = cx, l = 3, b = 2, h = 3 }) end
		end
		parede(S, true, 28, -40.8, 16, y, alto, 0.8, ab, fach, M.Concrete) -- até o canto que desabou
		for _, o in ab do if o.b > 0 then vidraca(B, S, r, true, 28, 0.8, o, y, vidro) end end
		ab = if f == 0 then { { a = 0, l = 3, b = 0, h = 6.5 } } else {}
		parede(S, true, -28.8, -40.8, 40.8, y, alto, 0.8, ab, fach, M.Concrete)
		parede(S, false, -40.8, -28, 28, y, alto, 0.8, {}, fach, M.Concrete)
		parede(S, false, 40, -28, 4, y, alto, 0.8, {}, fach, M.Concrete)
		B(-40.9, y + H - 1.2, 28.8, 56.9, 0.9, 0.3, faixa, M.Concrete) -- faixa azul por fora
		-- ===== lojas da frente e do fundo (8 de largura) =====
		for _, fila in { { 16, 28, 1 }, { -16, -28, -1 } } do
			local fixo, fundo, lado = fila[1], fila[2], fila[3]
			local fixoP = fixo - 0.2
			ab = {}
			local fim = 28
			for _, cx in { -24, -16, -8, 0, 8, 16, 24 } do
				if lado > 0 and desabou(cx, 20) then
					fim = math.min(fim, 12)
				elseif lado > 0 and f == 0 and cx == 0 then
					table.insert(ab, { a = 0, l = 8, b = 0, h = hi }) -- corredor da entrada
				else
					loja(f, true, fixoP, cx, fundo, ab)
				end
			end
			parede(S, true, fixoP, -28, fim, y, hi, 0.4, ab, interna, M.Plaster)
			local z0, z1 = math.min(fixo, fundo), math.max(fixo, fundo)
			for _, bx in { -28, -20, -12, -4, 4, 12, 20, 28 } do
				if not (lado > 0 and bx > 12) then parede(S, false, bx - 0.2, z0, z1, y, hi, 0.4, {}, interna, M.Plaster) end
			end
		end
		-- ===== lojas dos lados (x -40..-28 e 28..40) e os depósitos dos cantos =====
		for _, fila in { { -28, -40, 1 }, { 28, 40, -1 } } do
			local fixo, fundo = fila[1], fila[2]
			ab = {}
			local fim = 16
			for _, cz in { -12, -4, 4, 12 } do
				if fundo > 0 and desabou(34, cz) then fim = math.min(fim, 0) else loja(f, false, fixo - 0.2, cz, fundo, ab) end
			end
			parede(S, false, fixo - 0.2, -16, fim, y, hi, 0.4, ab, interna, M.Plaster)
			local x0, x1 = math.min(fixo, fundo), math.max(fixo, fundo)
			for _, bz in { -16, -8, 0, 8, 16 } do
				if not (fundo > 0 and bz > 0) then
					local porta: { Abertura } = if bz == 16 or bz == -16 then { { a = (x0 + x1) / 2, l = 2.4, b = 0, h = 7 } } else {}
					parede(S, true, bz - 0.2, x0, x1, y, hi, 0.4, porta, interna, M.Plaster)
				end
			end
			for _, cz in { 22, -22 } do -- depósito do canto (entra pela loja do lado)
				if not (fundo > 0 and cz > 0) then
					table.insert(cand, Vector3.new((x0 + x1) / 2, y + (if f == 0 then 0.2 else 0), cz))
					S(x0 + 1, y, cz - 1, 3, 3, 2, hex("#8a6a4a"), M.WoodPlanks) -- caixas
				end
			end
		end
		-- escada no átrio (do 2º vai ao telhado) e guarda-corpo em volta do vão
		escada(S, SX, SZ, y, H, hex("#c9c2b5"))
		local yc = y + H
		S(-4, yc, -8.3, 16, 1.1, 0.3, metal, M.Metal); S(-12, yc, 8, 24, 1.1, 0.3, metal, M.Metal)
		S(-12.3, yc, -8, 0.3, 1.1, 16, metal, M.Metal); S(12, yc, -8, 0.3, 1.1, 16, metal, M.Metal)
	end
	-- átrio: fonte seca, árvore morta, a claraboia caída e entulho
	for _, p in { { -1.5, -1.5, 3, 0.3 }, { -1.5, 1.2, 3, 0.3 }, { -1.5, -1.5, 0.3, 3 }, { 1.2, -1.5, 0.3, 3 } } do
		S(4 + p[1], 0.2, 2 + p[2], p[3], 1, p[4], hex("#9d968a"), M.Concrete)
	end
	B(3.8, 0.2, 1.8, 0.4, 6, 0.4, hex("#4a3a2c"), M.Wood); B(2.5, 5, 0.5, 3, 0.3, 0.3, hex("#4a3a2c"), M.Wood)
	for _, z in { -6, -1, 5 } do B(-1, 0.2, z, r(9, 12), 0.5, 0.5, metal, M.Metal) end
	entulho(B, S, r, -2, -6, 10, 7, 0.2, 16)
	for _ = 1, 20 do B(r(-3, 10), 0.25, r(-7, 7), r(0.4, 1.4), 0.05, r(0.4, 1.4), vidro, M.Glass) end
	for _, z in { -4, 4 } do B(-12, 3 * H - 0.6, z, 24, 0.5, 0.5, metal, M.Metal) end -- vigas que sobraram da claraboia
	-- praça de alimentação nos corredores dos lados do átrio
	for _, x in { -24, -18, 16, 22 } do
		for _, z in { -4, 3 } do
			S(x, 0.2, z, 2.4, 1.2, 2.4, hex("#8a6a4a"), M.Wood)
			B(x - 1, 0.2, z + 0.7, 0.8, 0.9, 0.8, hex("#a33a2e"), M.SmoothPlastic)
		end
	end
	-- entrada: marquise, letreiro (uma letra caiu) e colunas
	S(-8, 6.8, 28.8, 16, 0.6, 5, faixa, M.Concrete)
	S(-7.5, 0, 32.8, 0.8, 6.8, 0.8, faixa, M.Concrete); S(6.7, 0, 32.8, 0.8, 6.8, 0.8, faixa, M.Concrete)
	letreiro(B, "SHOPPING", 0, 17, 28.8, 0.9, hex("#d9a43a"), { [3] = true })
	B(-4, 0, 34, 3.2, 0.6, 4.5, hex("#d9a43a"), M.SmoothPlastic) -- o "O" no chão
	-- o canto que desabou: lajes empilhadas em degraus do lado de fora até a beirada do 1º piso (x = 16)
	for k = 1, 8 do
		S(48 - k * 4, 0, 6 + r(0, 1.5), 4, k, 18 + r(-1.5, 1.5), CINZAS[k % #CINZAS + 1], M.Concrete)
		B(48 - k * 4 + r(0, 1), k, r(6, 20), r(1.5, 3), 0.4, r(1.5, 4), CINZAS[(k + 2) % #CINZAS + 1], M.Concrete)
	end
	for f = 1, 3 do
		ferros(B, r, false, 16, 4, 28, f * H - 0.4, 2.4, 1)
		ferros(B, r, true, 4, 16, 40, f * H - 0.4, 2.4, 1)
	end
	entulho(B, S, r, 16, 4, 40, 6, 0.2, 8); entulho(B, S, r, 36, 24, 50, 34, 0, 14)
	-- loot: 45% dos lugares que sobraram, mais o telhado e o átrio
	for _, p in cand do
		if r() < 0.45 then table.insert(mod.loot, p) end
	end
	table.insert(mod.loot, Vector3.new(-30, 3 * H, -20))
	table.insert(mod.loot, Vector3.new(8, 0.2, -4))
	return mod
end

return RuinaModelo
