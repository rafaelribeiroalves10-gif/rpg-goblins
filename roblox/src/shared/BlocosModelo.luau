--!strict
-- Os PRÉDIOS FALSOS: quarteirões maciços que tapam todo espaço que sobrou no mapa da escola (miolo das fatias, atrás das ruas
-- de fora, pontas, beira do outro lado do rio). Não se entra neles; alguns são torres bem altas.
--   Em volta de cada quarteirão sempre sobra um corredor de VIELA studs, com calçada: são as vielas novas. Como todo bloco tem
--   esse anel livre, nenhum fecha passagem nem prende ninguém.
--   O chão que sobra é pavimentado (pavimentar) e as vielas têm poste na quina.
--   De vez em quando um espaço pequeno vira PRACINHA (árvores), para não ser só parede.
-- Quem diz o que está ocupado e monta é o BairrosModelo.
local FabricaModelo = require(script.Parent.FabricaModelo)
local Moveis = require(script.Parent.MoveisModelo)

type Obra = FabricaModelo.Obra
export type Area = { giro: number, x0: number, z0: number, x1: number, z1: number }
export type Regiao = { nome: string, giro: number, x0: number, z0: number, x1: number, z1: number, meio: ((x: number, z: number) -> boolean)? } -- meio: o centro do bloco pode ficar aqui?
export type Quarteirao = { regiao: Regiao, blocos: { Area }, pracinhas: { Area } }

local BlocosModelo = {}

BlocosModelo.respirar = nil :: (() -> ())? -- o cliente espera um quadro aqui (BairrosModelo.preparar)
BlocosModelo.VIELA = 6
local CEL = 3 -- quadradinho da conta do que está livre
local MAIOR = 48
local SEMENTES = { { 30, 24 }, { 24, 30 }, { 21, 15 }, { 15, 21 }, { 12, 9 }, { 9, 12 } } -- tamanhos que tenta pôr; depois cada um cresce até onde der

-- ===================== onde cabem =====================
-- quais quadradinhos da região estão a menos de `folga` de alguma coisa (1 = ocupado); quantos em x, em z e o tamanho da linha
local function quadricular(R: Regiao, cheio: { Area }, folga: number): ({ number }, number, number, number)
	local nx, nz = math.floor((R.x1 - R.x0) / CEL), math.floor((R.z1 - R.z0) / CEL)
	local L = nx + 1
	local ocup = table.create(L * (nz + 1), 0)
	local function ocupar(a: Area)
		if BlocosModelo.respirar then BlocosModelo.respirar() end
		-- eixos da área vistos na região
		local ca, sa = math.cos(a.giro - R.giro), math.sin(a.giro - R.giro)
		local mx, mz, hx, hz = (a.x0 + a.x1) / 2, (a.z0 + a.z1) / 2, (a.x1 - a.x0) / 2 + folga, (a.z1 - a.z0) / 2 + folga
		local px, pz = mx * ca + mz * sa, -mx * sa + mz * ca
		local ex, ez = hx * math.abs(ca) + hz * math.abs(sa), hx * math.abs(sa) + hz * math.abs(ca)
		local meia = CEL / 2 * (math.abs(ca) + math.abs(sa)) -- o quadradinho conta inteiro
		for j = math.max(0, math.floor((pz - ez - R.z0) / CEL)), math.min(nz - 1, math.floor((pz + ez - R.z0) / CEL)) do
			local dz = R.z0 + (j + 0.5) * CEL - pz
			for i = math.max(0, math.floor((px - ex - R.x0) / CEL)), math.min(nx - 1, math.floor((px + ex - R.x0) / CEL)) do
				local dx = R.x0 + (i + 0.5) * CEL - px
				if math.abs(dx * ca - dz * sa) < hx + meia and math.abs(dx * sa + dz * ca) < hz + meia then ocup[j * L + i + 1] = 1 end
			end
		end
	end
	for _, a in cheio do ocupar(a) end
	return ocup, nx, nz, L
end

-- o chão que sobrou, em retângulos: vira pavimento { x0, z0, largura, fundo }
function BlocosModelo.pavimentar(R: Regiao, cheio: { Area }): { { number } }
	local ocup, nx, nz, L = quadricular(R, cheio, -1.6)
	local meio = R.meio
	local r: { { number } } = {}
	local function vago(i: number, j: number): boolean
		if ocup[j * L + i + 1] ~= 0 then return false end
		if meio and not meio(R.x0 + (i + 0.5) * CEL, R.z0 + (j + 0.5) * CEL) then ocup[j * L + i + 1] = 1; return false end
		return true
	end
	for j = 0, nz - 1 do
		for i = 0, nx - 1 do
			if not vago(i, j) then continue end
			local w, d = 1, 1
			while w < 14 and i + w < nx and vago(i + w, j) do w += 1 end
			while d < 14 and j + d < nz do
				local da = true
				for q = i, i + w - 1 do if not vago(q, j + d) then da = false; break end end
				if not da then break end
				d += 1
			end
			for b = j, j + d - 1 do for q = i, i + w - 1 do ocup[b * L + q + 1] = 1 end end
			table.insert(r, { R.x0 + i * CEL, R.z0 + j * CEL, w * CEL, d * CEL })
		end
	end
	return r
end

function BlocosModelo.preencher(R: Regiao, cheio: { Area }): Quarteirao
	local ocup, nx, nz, L = quadricular(R, cheio, BlocosModelo.VIELA)
	local soma = table.create(L * (nz + 1), 0) -- quantos ocupados do canto até aqui
	local function somar()
		for j = 1, nz do
			if BlocosModelo.respirar then BlocosModelo.respirar() end
			local linha = 0
			for i = 1, nx do
				linha += ocup[(j - 1) * L + i]
				soma[j * L + i + 1] = soma[(j - 1) * L + i + 1] + linha
			end
		end
	end
	local novos: { { number } } = {} -- i0, j0, i1, j1 (em quadradinhos)
	local G = math.ceil(BlocosModelo.VIELA / CEL)
	local function livre(i0: number, j0: number, i1: number, j1: number): boolean
		if i0 < 0 or j0 < 0 or i1 > nx or j1 > nz then return false end
		if soma[j1 * L + i1 + 1] - soma[j0 * L + i1 + 1] - soma[j1 * L + i0 + 1] + soma[j0 * L + i0 + 1] > 0 then return false end
		for _, n in novos do if i0 < n[3] + G and i1 > n[1] - G and j0 < n[4] + G and j1 > n[2] - G then return false end end
		return true
	end
	local Q: Quarteirao = { regiao = R, blocos = {}, pracinhas = {} }
	local meio = R.meio
	somar()
	local maior = math.floor(MAIOR / CEL)
	for _, s in SEMENTES do
		local w, d = s[1] // CEL, s[2] // CEL
		for j = 0, nz - d do
			if BlocosModelo.respirar then BlocosModelo.respirar() end
			local i = 0
			while i <= nx - w do
				if soma[(j + d) * L + i + w + 1] - soma[j * L + i + w + 1] - soma[(j + d) * L + i + 1] + soma[j * L + i + 1] > 0 or not livre(i, j, i + w, j + d)
					or (meio and not meio(R.x0 + (i + w / 2) * CEL, R.z0 + (j + d / 2) * CEL)) then i += 1; continue end
				local i0, j0, i1, j1 = i, j, i + w, j + d
				local cresceu = true
				while cresceu do
					cresceu = false
					if i1 - i0 < maior then
						if livre(i0, j0, i1 + 1, j1) then i1 += 1; cresceu = true elseif livre(i0 - 1, j0, i1, j1) then i0 -= 1; cresceu = true end
					end
					if j1 - j0 < maior then
						if livre(i0, j0, i1, j1 + 1) then j1 += 1; cresceu = true elseif livre(i0, j0 - 1, i1, j1) then j0 -= 1; cresceu = true end
					end
				end
				table.insert(novos, { i0, j0, i1, j1 })
				i = i1
			end
		end
	end
	for k, n in novos do
		local a: Area = { giro = R.giro, x0 = R.x0 + n[1] * CEL, z0 = R.z0 + n[2] * CEL, x1 = R.x0 + n[3] * CEL, z1 = R.z0 + n[4] * CEL }
		local w, d = a.x1 - a.x0, a.z1 - a.z0
		table.insert(if k % 7 == 3 and w >= 15 and d >= 15 and w * d < 1000 then Q.pracinhas else Q.blocos, a)
	end
	return Q
end

-- ===================== como são =====================
local hex = Color3.fromHex
local M = Enum.Material
local PRETO, CONCRETO, CALCADA, FERRO, VIDRO, TIJOLO, TABUA = hex("#1c1d1f"), hex("#8d877d"), hex("#9a948a"), hex("#3a3d41"), hex("#4d5c61"), hex("#9a5a44"), hex("#8a6a46")
local MEIO_FIO = hex("#7d776e")
local PAREDES = { hex("#c9b48e"), hex("#a9bdb4"), hex("#d9b98a"), hex("#b98a78"), hex("#a8a294"), hex("#8fa3a8"), hex("#c8a24a") }
local PICHOS = { "FUJA", "ELES OUVEM", "SEM SAIDA", "CORRE", "VOLTO JA", "PAZ", "AQUI NAO" }

local ALTURA = 0.25 -- da calçada
-- os ratos correm pela calçada de trás destes, de um buraco ao outro (Controllers/RatosMundo)
function BlocosModelo.temToca(a: Area, n: number): boolean return n % 3 == 1 and a.x1 - a.x0 >= 15 end
function BlocosModelo.toca(a: Area): (Vector3, Vector3) -- no eixo da região
	return Vector3.new(a.x0 + 1.2, ALTURA, a.z1 + 0.9), Vector3.new(a.x1 - 1.2, ALTURA, a.z1 + 0.9)
end

-- poste da viela, na quina da calçada; `aceso`: ainda tem luz de noite
local function poste(o: Obra, x: number, z: number, aceso: boolean)
	o.S(x - 0.3, 0, z - 0.3, 0.6, 12, 0.6, CONCRETO, M.Concrete); o.V(x - 0.45, 0, z - 0.45, 0.9, 1.1, 0.9, CONCRETO, M.Concrete)
	o.V(x - 0.15, 11.2, z - 2.4, 0.3, 0.3, 2.2, FERRO, M.Metal); o.V(x - 0.4, 10.95, z - 3, 0.8, 0.3, 1.4, if aceso then hex("#ffe2a8") else VIDRO, if aceso then M.Neon else M.Glass)
	if aceso then o.em(o.mod.luzes, x, 10.4, z - 2.3) end
end

-- `faces`: quais lados aparecem inteiros (-X, +X, -Z, +Z); nos outros encosta o vizinho e a parede é cega
local function predio(o: Obra, x: number, z: number, w: number, d: number, h: number, faces: { boolean })
	local S, V, r = o.S, o.V, o.r
	local tijolo = r(0, 1) < 0.28
	local c = if tijolo then TIJOLO:Lerp(PAREDES[1], r(0, 0.3)) else PAREDES[math.floor(r(1, #PAREDES + 0.99))]
	S(x, 0, z, w, h, d, c, if tijolo then M.Brick else M.Plaster)
	V(x - 0.4, h, z - 0.4, w + 0.8, 0.9, d + 0.8, CONCRETO, M.Concrete) -- platibanda
	V(x - 0.1, 0, z - 0.1, w + 0.2, 1.5, d + 0.2, c:Lerp(PRETO, 0.4), M.Concrete) -- rodapé
	local passo = math.max(7, (h - 9) / 7) -- torre alta: faixas maiores, para não gastar peça
	local tipo = r(0, 1)
	for f, sim in faces do
		if not sim then continue end
		local emX = f >= 3
		local la = if emX then w else d
		-- a: ao longo da fachada; e: o quanto sai dela
		local function F(a: number, y: number, l: number, ly: number, e: number, cor: Color3, m: Enum.Material?)
			if f == 1 then V(x - e, y, z + a, e, ly, l, cor, m) elseif f == 2 then V(x + w, y, z + a, e, ly, l, cor, m)
			elseif f == 3 then V(x + a, y, z - e, l, ly, e, cor, m) else V(x + a, y, z + d, l, ly, e, cor, m) end
		end
		for y = 8.5, h - 5, passo do F(1.2, y, la - 2.4, math.min(passo * 0.55, 5), 0.12, VIDRO, M.Glass) end
		local n = math.max(2, math.floor(la / 7)) -- pilares cortam a faixa de vidro em janelas
		if h > 14 then for k = 1, n - 1 do F(k * la / n - 0.7, 7.5, 1.4, h - 8, if tipo < 0.5 then 0.5 else 0.2, if tipo < 0.5 then CONCRETO else c, M.Concrete) end end
		if tipo > 0.7 and h > 16 then F(0.6, 7, la - 1.2, 0.5, 1.4, CONCRETO, M.Concrete) end -- marquise
		if la >= 11 and r(0, 1) < 0.6 then -- porta de enrolar com tábuas pregadas
			local a = r(1.5, la - 8.5)
			F(a, 0, 7, 6, 0.2, FERRO, M.Metal); F(a - 0.5, 2, 8, 0.5, 0.34, TABUA, M.Wood); F(a - 0.5, 4.2, 8, 0.5, 0.34, TABUA, M.Wood)
		elseif la >= 14 and r(0, 1) < 0.35 then
			local q = CFrame.new(if emX then x + la / 2 elseif f == 1 then x - 0.06 else x + w + 0.06, 4, if not emX then z + la / 2 elseif f == 3 then z - 0.06 else z + d + 0.06)
			Moveis.texto(o.mod.inclinado, q * CFrame.Angles(0, ({ -math.pi / 2, math.pi / 2, math.pi, 0 })[f], 0), PICHOS[math.floor(r(1, #PICHOS + 0.99))], 0, 0, 0, 0.22, if r(0, 1) < 0.5 then hex("#a83228") else PRETO)
		end
	end
	local _, T = Moveis.pincel(o.mod.inclinado, CFrame.new(x + w / 2, h + 0.9, z + d / 2))
	if h > 52 then -- torre: casa de máquinas, antena e a luz vermelha para avião
		V(x + w * 0.25, h + 0.9, z + d * 0.25, w * 0.5, 5, d * 0.5, CONCRETO, M.Concrete)
		T(0, 10, 0, 0.4, 12, 0.4, FERRO, M.Metal); T(0, 16.2, 0, 0.8, 0.8, 0.8, hex("#ff4030"), M.Neon)
	elseif r(0, 1) < 0.45 then Moveis.cilindro(T, 0, 2, 0, 2.2, 4, "y", hex("#4f7f9c"), M.Plastic) end
end

-- um quarteirão: um ou mais prédios encostados, cada um de uma altura, com a calçada em volta
local function bloco(o: Obra, a: Area, n: number)
	local V, r = o.V, o.r
	local w, d = a.x1 - a.x0, a.z1 - a.z0
	o.S(a.x0 - 1.8, 0, a.z0 - 1.8, w + 3.6, ALTURA, d + 3.6, CALCADA, M.Concrete) -- calçada, com o meio-fio
	V(a.x0 - 2.1, 0, a.z0 - 2.1, w + 4.2, ALTURA - 0.05, d + 4.2, MEIO_FIO, M.Concrete)
	local emX = w >= d
	local comp = if emX then w else d
	local partes = math.max(1, math.floor(comp / 17 + 0.5))
	local torre = if n % 4 == 0 and math.min(w, d) >= 15 then math.floor(r(1, partes + 0.99)) else 0
	local u, antes = 0, 0
	for k = 1, partes do
		local ate = if k == partes then comp else comp * k / partes + r(-2, 2)
		local h = if k == torre then r(62, 105) elseif math.min(w, d) < 12 then r(11, 20) else r(16, 42)
		if math.abs(h - antes) < 3 then h += 5 end
		antes = h
		if emX then predio(o, a.x0 + u, a.z0, ate - u, d, h, { k == 1, k == partes, true, true })
		else predio(o, a.x0, a.z0 + u, w, ate - u, h, { true, true, k == 1, k == partes }) end
		u = ate
	end
	if n % 2 == 0 then poste(o, a.x0 - 1.1, a.z0 - 1.1, r(0, 1) < 0.75) end
	if BlocosModelo.temToca(a, n) then -- buraco de rato no pé da parede, um em cada ponta
		for _, x in { a.x0 + 1.2, a.x1 - 1.2 } do V(x - 0.5, ALTURA, a.z1, 1, 0.9, 0.4, CONCRETO, M.Concrete); V(x - 0.34, ALTURA, a.z1 + 0.02, 0.68, 0.66, 0.42, PRETO) end
	end
	-- na viela: sacos de lixo encostados e, de vez em quando, uma luminária que ainda acende
	if r(0, 1) < 0.5 then
		local _, T = Moveis.pincel(o.mod.inclinado, CFrame.new(a.x0 + r(2, w - 2), ALTURA, a.z0 - 0.9))
		for k = 0, 2 do T(k * 1.1 - 1.1, 0.5 - k % 2 * 0.1, 0, 1.1, 1 - k % 2 * 0.2, 1, hex("#2a2c30"), M.Plastic, 0, k * 34, 8) end
	end
	if n % 3 == 0 then
		local x, z = a.x0 + w / 2, a.z1
		V(x - 0.1, 7.2, z, 0.2, 0.2, 1.4, FERRO, M.Metal); V(x - 0.5, 6.9, z + 0.8, 1, 0.3, 0.8, hex("#ffe2a8"), M.Neon)
	end
end

function BlocosModelo.montar(Q: Quarteirao, semente: number, chao: { { number } }): FabricaModelo.Modelo
	local o = FabricaModelo.obra(semente)
	local alto = if string.sub(Q.regiao.nome, 1, 5) == "PONTA" then 0.05 else 0.04 -- onde duas regiões se cruzam, não pisca
	for k, c in chao do
		o.V(c[1], 0, c[2], c[3], alto, c[4], if k % 5 == 0 then hex("#6f6a62") else hex("#77736a"), M.Cobblestone)
		if c[3] * c[4] > 150 and k % 3 == 0 then -- tampa redonda no chão, só enfeite
			local _, T = Moveis.pincel(o.mod.inclinado, CFrame.new(c[1] + c[3] / 2, 0.06, c[2] + c[4] / 2))
			Moveis.cilindro(T, 0, 0, 0, 1.3, 0.08, "y", FERRO, M.DiamondPlate); Moveis.cilindro(T, 0, 0.03, 0, 1, 0.06, "y", hex("#26282b"), M.Metal)
		end
	end
	for n, a in Q.blocos do bloco(o, a, n) end
	for _, a in Q.pracinhas do -- canteiro com meio-fio; as árvores vêm com o verde do mapa
		local w, d = a.x1 - a.x0, a.z1 - a.z0
		o.V(a.x0 - 2, 0, a.z0 - 2, w + 4, 0.12, d + 4, CALCADA, M.Concrete)
		o.V(a.x0 + 1, 0.12, a.z0 + 1, w - 2, 0.14, d - 2, hex("#6a7340"), M.Grass)
		local _, T = Moveis.pincel(o.mod.inclinado, CFrame.new(a.x0 + w / 2, 0.12, a.z0 - 0.4)) -- banco
		T(0, 1.4, 0, 5, 0.25, 1.4, TABUA, M.Wood); for _, l in { -2, 2 } do T(l, 0.65, 0, 0.5, 1.3, 1.2, CONCRETO, M.Concrete) end
	end
	return o.mod
end

return BlocosModelo
