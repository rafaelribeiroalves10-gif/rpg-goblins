--!strict
-- As ruas menores, os becos e as vielas do mapa da escola, entre as 6 ruas grandes (RuasModelo).
--   RUAS MENORES: dois anéis em volta da escola, a 226 e a 575 do centro (RuasModelo.TRAVESSAS), 6 trechos cada, com asfalto
--   de 12, calçada de 3, casas, lojinhas, ruínas, terrenos murados e carros largados.
--   BECOS: um em cada fatia entre duas ruas, em ziguezague, liga o anel de dentro ao de fora pelos fundos dos prédios.
--   VIELAS: bem apertadas (só a pé ou de moto), saem de uma rua grande e chegam num LARGO no meio do beco. No Morro têm escadaria.
-- Cada fatia `w` fica entre a rua w e a seguinte e é desenhada no próprio eixo: z = para longe da escola, x = para a rua
-- seguinte. As vielas usam o eixo delas (z = da rua para dentro). Quem monta e guarda o que está ocupado é o BairrosModelo.
local RuasModelo = require(script.Parent.RuasModelo)
local CidadeModelo = require(script.Parent.CidadeModelo)
local CarroModelo = require(script.Parent.CarroModelo)
local FabricaModelo = require(script.Parent.FabricaModelo)
local Letras = require(script.Parent.Letras)
local Moveis = require(script.Parent.MoveisModelo)
local Portas = require(script.Parent.PortasModelo)

type Obra = FabricaModelo.Obra
export type Pronto = { nome: string, giro: number, mod: FabricaModelo.Modelo, loot: { Vector3 }, achados: { Vector3 } }
-- cabe: o retângulo (no eixo `giro`) está livre?  marca: guarda como ocupado
export type Terreno = { cabe: (giro: number, x0: number, z0: number, x1: number, z1: number) -> boolean, marca: (giro: number, x0: number, z0: number, x1: number, z1: number) -> () }

local TravessasModelo = {}

local hex = Color3.fromHex
local M = Enum.Material
local TAN, COS = math.tan(math.pi / 6), math.cos(math.pi / 6)
local ASFALTO, REMENDO, CALCADA, MEIO_FIO, CONCRETO, PISO = hex("#403d39"), hex("#2e2b29"), hex("#9a948a"), hex("#7d776e"), hex("#8d877d"), hex("#77736a")
local FERRO, FERRO_CL, PRETO, BRANCO, VERMELHO, AMARELO, AZUL, VERDE = hex("#3a3d41"), hex("#7d838a"), hex("#1c1d1f"), hex("#e2ddcf"), hex("#a83228"), hex("#c9a23a"), hex("#3d6e8f"), hex("#4f7a5a")
local MADEIRA, MAD_ESC, TIJOLO, ZINCO, FERRUGEM, VIDRO, TRONCO, SACO, GRAMA = hex("#8a6238"), hex("#5f4328"), hex("#9a5a44"), hex("#8a8f92"), hex("#6e4a32"), hex("#5b6b70"), hex("#4a3a2c"), hex("#2a2c30"), hex("#6a7340")
local PAREDES = { hex("#c9b48e"), hex("#a9bdb4"), hex("#d9b98a"), hex("#b98a78"), hex("#a8a294"), hex("#c8a24a"), hex("#8fa3a8") }
local PICHOS = { "FUJA", "SEM SAIDA", "ELES OUVEM", "CADE VOCE", "NAO GRITE", "PAZ", "CORRE", "TEM AGUA", "FIM" }

local DENTRO, FORA = RuasModelo.TRAVESSAS[1] * COS, RuasModelo.TRAVESSAS[2] * COS -- os anéis, no eixo da fatia
local MEIA, BORDA = 6, 9 -- meio asfalto; até o fim da calçada
local BECO, VIELA = 3, 2.25 -- meia largura
local NOMES = {
	{ "RUA DO RECREIO", "RUA DO POSTO" }, { "RUA DAS FLORES", "RUA DOS IPES" }, { "RUA DA SAUDE", "RUA DO TREM" },
	{ "RUA DOS OPERARIOS", "RUA DA LADEIRA" }, { "RUA DO CAMPINHO", "RUA DO QUARTELZINHO" }, { "RUA DA IGREJA", "RUA DO SOLDADO" },
}
local LOJINHAS = { "BAR", "MERCEARIA", "SALAO", "XEROX", "CHAVEIRO", "PASTEL", "COSTURA", "GAS E AGUA", "BAZAR", "SEBO" }
-- de que rua sai cada viela (na fatia, lado -1 = a rua w, 1 = a seguinte) e a que distância do centro
local VIELAS = {
	{ fatia = 1, lado = -1, z = 330 }, { fatia = 3, lado = 1, z = 330 }, { fatia = 2, lado = 1, z = 330 }, { fatia = 3, lado = -1, z = 290 }, { fatia = 4, lado = -1, z = 290 },
	{ fatia = 4, lado = 1, z = 400 }, { fatia = 5, lado = -1, z = 400 }, { fatia = 5, lado = 1, z = 300 }, { fatia = 6, lado = 1, z = 360 },
}

local function giroFatia(w: number): number return RuasModelo.giro(w) + math.pi / 6 end
local function ruaDa(v: { fatia: number, lado: number, z: number }): number return if v.lado < 0 then v.fatia else v.fatia % 6 + 1 end

-- quanto da frente da rua `rua`, do lado `lado`, um lote de `fundo` studs precisa deixar livre (de, até)
function TravessasModelo.vaos(rua: number, lado: number, fundo: number): { { number } }
	local L: { { number } } = {}
	for _, d in RuasModelo.TRAVESSAS do table.insert(L, { d - (16 + fundo) * TAN - (BORDA + 0.6) / COS, d - 15 * TAN + (BORDA + 0.6) / COS }) end
	for _, v in VIELAS do if ruaDa(v) == rua and -v.lado == lado then table.insert(L, { v.z - VIELA - 1.4, v.z + VIELA + 1.4 }) end end
	return L
end

-- ===================== corredor (beco e viela) =====================
type Trechinho = { z0: number, z1: number, cx: number }
local function picho(I: Moveis.Lista, r: (number, number) -> number, x: number, y: number, z: number, l: number) -- escrito na parede do lado `l`
	local t = PICHOS[math.floor(r(1, #PICHOS + 0.99))]
	Moveis.texto(I, CFrame.new(x - l * 0.04, y, z) * CFrame.Angles(0, -l * math.pi / 2, 0), t, 0, 0, 0, r(0.16, 0.26), ({ VERMELHO, PRETO, AZUL, BRANCO })[math.floor(r(1, 4.99))])
end
-- os dois lados de um pedaço reto: fundos de prédio, muro, tapume de zinco e quintal com portão
local function paredes(o: Obra, giro: number, terreno: Terreno, p: Trechinho, meia: number, achados: { Vector3 }, loot: { Vector3 }, y0: number, soMuro: boolean?): { { number } }
	local portoes: { { number } } = {} -- { lado, z do meio }: a tralha não fica na frente
	local S, V, r, I, AB = o.S, o.V, o.r, o.mod.inclinado, o.mod.abrir
	for _, l in { -1, 1 } do
		local x = p.cx + l * meia
		local function lado(d0: number, d1: number): (number, number) return if l > 0 then x + d0 else x - d1, d1 - d0 end -- de d0 a d1 para fora do corredor
		local function P(B: typeof(S), d0: number, d1: number, y: number, h: number, z: number, dz: number, c: Color3, mat: Enum.Material?) local a, w = lado(d0, d1); B(a, y, z, w, h, dz, c, mat) end
		local z, antes = p.z0, ""
		while z < p.z1 - 0.1 do
			local w = r(8, 15)
			if p.z1 - z - w < 6 then w = p.z1 - z end
			local fundo = r(6.5, 9)
			local a, da = lado(0.9, fundo + 0.6)
			local livre = terreno.cabe(giro, a, z, a + da, z + w)
			local q = r(0, 1)
			local tipo = if not livre then (if q < 0.65 then "muro" else "zinco") elseif q < 0.5 then "fundos" elseif q < 0.66 and w > 8.5 and w < 17 then "quintal" elseif q < 0.86 then "muro" else "zinco"
			if (tipo == antes or y0 > 0) and tipo == "quintal" then tipo = "fundos" end
			if soMuro then tipo = "muro" end -- do lado da escadaria
			antes = tipo
			if tipo == "fundos" then
				local c, h, mat = PAREDES[math.floor(r(1, #PAREDES + 0.99))], math.floor(r(1, 2.99)) * 5 + 4 + y0 + r(0, 0.6), if r(0, 1) < 0.3 then M.Brick else M.Plaster
				P(S, 0, fundo, 0, h, z, w, if mat == M.Brick then TIJOLO else c, mat); P(V, -0.15, fundo + 0.15, h, 0.5, z - 0.1, w + 0.2, CONCRETO, M.Concrete); P(V, -0.06, 0, y0, 1.1, z, w, c:Lerp(PRETO, 0.35), M.Plaster)
				terreno.marca(giro, a, z, a + da, z + w)
				local pz = z + r(0.8, w - 4.4) -- porta dos fundos (só enfeite, com degrau) e janelas gradeadas
				P(V, -0.12, 0, y0 + 0.2, 6.6, pz, 3.4, ({ MAD_ESC, FERRO, VERDE, AZUL })[math.floor(r(1, 4.99))], M.Metal); P(V, -0.7, 0, y0 + 6.9, 0.2, pz - 0.4, 4.2, ZINCO, M.CorrodedMetal); P(V, -0.22, 0, y0 + 3.2, 0.2, pz + 2.8, 0.3, FERRO_CL, M.Metal)
				for k = 0, math.floor((h - y0) / 6) - 1 do
					local jz, jy = if pz - z > w / 2 then z + 1 else z + w - 3.8, y0 + 4.2 + k * 5
					P(V, -0.08, 0, jy, 2.4, jz, 2.8, VIDRO, M.Glass); P(V, -0.3, 0, jy - 0.3, 0.3, jz - 0.2, 3.2, CONCRETO, M.Concrete); if k == 0 then for n = 0, 3 do P(V, -0.2, -0.1, jy, 2.4, jz + 0.2 + n * 0.75, 0.12, FERRO, M.Metal) end end
				end
				P(V, -0.3, 0, 0, h, z + w - 0.5, 0.3, FERRO_CL, M.Metal) -- cano da calha
				if h - y0 > 11 and r(0, 1) < 0.6 then P(V, -1.1, 0, y0 + 9.4, 1.5, z + w * 0.4, 2.2, BRANCO, M.Metal); P(V, -1.16, -1.1, y0 + 9.6, 1.1, z + w * 0.4 + 0.5, 1.2, FERRO, M.Metal) end -- ar-condicionado
				if h < 11 and meia > 2.5 and r(0, 1) < 0.6 then -- escada de mão até a laje, com alguma coisa lá em cima
					local ex = if l > 0 then x - 1 else x
					local ez = if pz - z > w / 2 then z + 0.2 else z + w - 2.8
					table.insert(o.mod.escadas, { o = Vector3.new(ex, 0, ez), s = Vector3.new(1, math.floor(h / 2) * 2 + 2, 2), c = FERRUGEM, mat = M.Metal })
					o.em(achados, x + l * fundo * 0.6, h + 0.5, z + w / 2)
				elseif r(0, 1) < 0.35 then local _, T = Moveis.pincel(I, CFrame.new(x + l * fundo * 0.6, h + 0.5, z + w / 2)); Moveis.cilindro(T, 0, 1.6, 0, 1.6, 3, "y", hex("#4f7f9c"), M.Plastic); Moveis.cilindro(T, 0, 3.2, 0, 1.75, 0.3, "y", hex("#3d6680"), M.Plastic) end
				if r(0, 1) < 0.25 then picho(I, r, x, y0 + 3, if pz - z > w / 2 then z + 2.6 else z + w - 3, l) end
			elseif tipo == "quintal" then -- muro com portão e um quintal atrás
				local c = PAREDES[math.floor(r(1, #PAREDES + 0.99))]
				local pz = z + w / 2 - 1.8
				table.insert(portoes, { l, pz + 1.8 })
				o.parede(false, z, z + w, if l > 0 then x else x - 0.6, 0, 7.6, { { pz, pz + 3.6, 0, 7 } }, c, 0.6, M.Plaster)
				P(S, fundo, fundo + 0.6, 0, 7.6, z, w, c, M.Plaster); for _, zz in { z, z + w - 0.6 } do P(S, 0.6, fundo, 0, 7.6, zz, 0.6, c, M.Plaster) end; P(V, 0.6, fundo, 0, 0.06, z + 0.6, w - 1.2, if r(0, 1) < 0.5 then GRAMA else PISO, M.Concrete)
				Portas.porta(AB, CFrame.new(x + l * 0.3, 0.05, pz + 3.6) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(0.05, 0, 0), 3.5, 6.9, if r(0, 1) < 0.5 then "grade" else "ferro", ({ FERRO, VERDE, AZUL })[math.floor(r(1, 3.99))], { nome = "Portão do quintal", aberta = r(0, 1) < 0.4 })
				terreno.marca(giro, a, z, a + da, z + w)
				local fz = z + w - 2.2
				if r(0, 1) < 0.5 then Moveis.papelao(I, CFrame.new(x + l * (fundo - 1.6), 0.06, fz) * CFrame.Angles(0, -l * math.pi / 2, 0), AB, 2.2, 1.6, 1.8, if r(0, 1) < 0.5 then "ferramentas" else "papelao") else Moveis.caixote(I, CFrame.new(x + l * (fundo - 1.6), 0.06, fz) * CFrame.Angles(0, -l * math.pi / 2, 0), 2.6, 1.6, 2, false, AMARELO, AB, "pecas") end
				if r(0, 1) < 0.5 then local _, T = Moveis.pincel(I, CFrame.new(x + l * (fundo - 1.4), 0.06, z + 2)); Moveis.cilindro(T, 0, 1.5, 0, 0.9, 3, "y", AZUL, M.Plastic) end
				o.em(if r(0, 1) < 0.6 then loot else achados, x + l * (fundo * 0.55), 0.1, z + w / 2)
			elseif tipo == "muro" then
				local h, tij = y0 + r(6, 8.5), r(0, 1) < 0.5
				P(S, 0, 0.8, 0, h, z, w, if tij then TIJOLO else PAREDES[math.floor(r(1, #PAREDES + 0.99))], if tij then M.Brick else M.Plaster); P(V, -0.1, 0.9, h, 0.25, z, w, CONCRETO, M.Concrete)
				if r(0, 1) < 0.35 then for k = 0, math.floor(w / 1.1) - 1 do P(V, 0.3, 0.4, h + 0.25, r(0.3, 0.7), z + 0.3 + k * 1.1, 0.5, hex("#7a9a7a"), M.Glass) end end -- cacos de garrafa em cima
				if w > 8 and r(0, 1) < 0.55 then picho(I, r, x, y0 + r(3, 4.4), z + w / 2, l) end
			else
				local n = math.max(2, math.floor(w / 2.6 + 0.5))
				P(S, 0.2, 0.5, 0, y0 + 6.2, z, w, ZINCO:Lerp(PRETO, 0.1), M.CorrodedMetal); for k = 0, n - 1 do P(V, 0, 0.2, 0, y0 + r(6.2, 7.2), z + k * w / n + 0.04, w / n - 0.08, ZINCO:Lerp(FERRUGEM, r(0, 0.7)), M.CorrodedMetal) end; for _, y in { y0 + 1.4, y0 + 4.8 } do P(V, -0.12, 0, y, 0.3, z, w, MAD_ESC, M.Wood) end
			end
			z += w
		end
	end
	return portoes
end
-- chão, tralha encostada, fios e varais por cima
local function miolo(o: Obra, p: Trechinho, meia: number, y0: number, portoes: { { number } })
	local S, V, r, I, AB = o.S, o.V, o.r, o.mod.inclinado, o.mod.abrir
	local L = p.z1 - p.z0
	if y0 < 0.1 then V(p.cx - meia, 0, p.z0, meia * 2, 0.07, L, PISO, if meia > 2.5 then M.Concrete else M.Cobblestone) end
	V(p.cx - 0.25, y0 + 0.07, p.z0, 0.5, 0.02, L, PRETO)
	for _ = 1, math.floor(L / 7) do V(p.cx + r(-meia, meia - 1.6), y0 + 0.08, p.z0 + r(0, L - 2), r(0.6, 1.6), 0.015, r(0.6, 2), if r(0, 1) < 0.4 then hex("#4a5a5c") elseif r(0, 1) < 0.5 then hex("#b5a888") else REMENDO) end
	local z = p.z0 + 4
	while z < p.z1 - 5 do
		local l, q = if r(0, 1) < 0.5 then -1 else 1, r(0, 1)
		local x = p.cx + l * (meia - 1.2)
		for _, g in portoes do if g[1] == l and math.abs(g[2] - z - 1.4) < 6.4 then q = 1 end end
		if meia > 2.5 and q < 0.24 then -- caçamba de lixo
			S(x - 1, 0, z, 2, 2.9, 4, ({ VERDE, AZUL, FERRO })[math.floor(r(1, 3.99))], M.Metal); V(x - 1.1, 2.9, z - 0.1, 2.2, 0.2, 4.2, PRETO, M.Plastic); for _ = 1, 3 do local s = r(0.9, 1.5); V(x - l * r(0.2, 0.8) - s / 2, 0.07, z + r(4.2, 5.6), s, s * 0.7, s, SACO) end
		elseif meia > 2.5 and q < 0.42 then Moveis.papelao(I, CFrame.new(x + l * 0.1, 0.07, z + 1) * CFrame.Angles(0, -l * math.pi / 2, 0), AB, 2, 1.5, 1.7, "papelao")
		elseif q < 0.7 then for _ = 1, 3 do local s = r(0.8, 1.4); V(p.cx + l * (meia - 0.75) - s / 2, y0 + 0.07, z + r(-1.2, 1.6), s, s * 0.7, s, SACO) end
		elseif q < 0.85 then local _, T = Moveis.pincel(I, CFrame.new(p.cx + l * (meia - 0.7), y0 + 0.07, z)); Moveis.cilindro(T, 0, 0.45, 0, 0.5, 0.9, "y", hex("#a8603c"), M.Slate); for k = 0, 2 do T(0, 1.3, 0, 0.3, 1, 1.3, GRAMA, M.Grass, 18, k * 60, 0) end end
		z += r(8, 15)
	end
	z = p.z0 + 5
	while z < p.z1 - 3 do
		if r(0, 1) < 0.4 then -- varal
			V(p.cx - meia, y0 + 8.8, z, meia * 2, 0.06, 0.06, PRETO); for k = 0, math.floor(meia * 2 / 1.7) - 1 do V(p.cx - meia + 0.4 + k * 1.7, y0 + 7, z, 1.2, 1.8, 0.07, ({ VERMELHO, BRANCO, AZUL, AMARELO, VERDE })[math.floor(r(1, 5.99))], M.Fabric) end
		else for _ = 1, 2 do local a = r(-14, 14); local _, T = Moveis.pincel(I, CFrame.new(p.cx, y0 + r(10, 12.4), z)); T(0, 0, 0, meia * 2 + 1.4, 0.07, 0.07, PRETO, nil, 0, a, r(-6, 6)) end end
		z += r(9, 16)
	end
end
-- alargamento entre dois pedaços: x de xa a xb, com parede em volta; `vao` = onde a viela chega { lado, z0, z1 }
local function alargar(o: Obra, z0: number, z1: number, xa: number, xb: number, antes: number, depois: number, vaos: { { number } })
	local c = PAREDES[math.floor(o.r(1, #PAREDES + 0.99))]
	o.V(xa, 0, z0, xb - xa, 0.07, z1 - z0, PISO, M.Cobblestone)
	for _, l in { -1, 1 } do
		local v: { { number } } = {}
		for _, q in vaos do if q[1] == l then table.insert(v, { q[2], q[3], 0, 7.4 }) end end
		o.parede(false, z0 - 0.4, z1 + 0.4, if l < 0 then xa - 0.8 else xb, 0, 7.4, v, c, 0.8, M.Plaster)
	end
	for k, z in { z0, z1 } do
		local cx = if k == 1 then antes else depois
		o.S(xa, 0, z - 0.4, cx - BECO - xa, 7.2, 0.8, c, M.Plaster); o.S(cx + BECO, 0, z - 0.4, xb - cx - BECO, 7.2, 0.8, c, M.Plaster)
	end
end
-- largo: a pracinha onde a viela encontra o beco
local function largo(o: Obra, z: number, k: number, loot: { Vector3 }, achados: { Vector3 })
	local S, V, r, I = o.S, o.V, o.r, o.mod.inclinado
	local q = CFrame.new(0, 0.07, z)
	local B, D = Moveis.pincel(I, q)
	if k % 3 == 0 then -- árvore com banco em volta
		S(-2, 0, z - 2, 4, 1.6, 4, CONCRETO, M.Concrete); V(-1.8, 1.6, z - 1.8, 3.6, 0.1, 3.6, hex("#6e5f48"), M.Ground); B(0, 5.4, 0, 0.9, 8, 0.9, TRONCO, M.Wood); for n = 0, 4 do D(math.sin(n * 1.26) * 1.6, 9 + n % 2, math.cos(n * 1.26) * 1.6, 0.4, 4, 0.4, TRONCO, M.Wood, 44, n * 72, 0) end; for n = 0, 4 do D(math.sin(n) * 2.2, 11 + n % 3 * 0.7, math.cos(n) * 2.2, 3.4, 1.8, 3.2, GRAMA:Lerp(hex("#8a7440"), n % 3 * 0.3), M.Grass, 0, n * 40, 0) end
	elseif k % 3 == 1 then -- bica d'água, com balde
		S(-1.4, 0, z - 1.4, 2.8, 2, 2.8, CONCRETO, M.Concrete); V(-1, 2, z - 1, 2, 0.06, 2, hex("#5d8a9c"), M.Glass); S(-0.4, 2, z - 1.4, 0.8, 3.4, 0.8, CONCRETO, M.Concrete); D(0, 4.4, 0, 0.24, 0.24, 1.6, FERRO_CL, M.Metal); Moveis.cilindro(D, 2.4, 0.6, 0.6, 0.6, 1.1, "y", FERRO_CL, M.Metal)
	else -- acampamento: tambor de fogo, colchões
		Moveis.cilindro(B, 0, 1.3, 0, 0.95, 2.6, "y", FERRUGEM, M.CorrodedMetal); D(0, 2.64, 0, 1.2, 0.1, 1.2, hex("#e0702a"), M.Neon); for n = 0, 2 do D(math.sin(n * 2.1) * 0.3, 3, math.cos(n * 2.1) * 0.3, 0.3, 0.9, 0.3, hex("#f0a030"), M.Neon, 12, n * 70, 0) end
		for _, x in { -6.4, 6.4 } do D(x, 0.3, -2.5, 2.8, 0.5, 5.4, hex("#a9a288"), M.Fabric, 0, r(-12, 12), 0); D(x, 0.62, -1.4, 2.7, 0.16, 3, if x < 0 then VERMELHO else AZUL, M.Fabric, 0, r(-12, 12), 0) end
	end
	for n = 0, 1 do Moveis.cadeira(I, CFrame.new(-3.4 + n * 6.6, 0.07, z + 4.2) * CFrame.Angles(0, math.rad(r(120, 240)), 0), if n == 0 then VERMELHO else BRANCO, r(0, 1) < 0.5) end
	o.em(loot, 5.4, 0.1, z + 1.6); o.em(achados, -5.4, 0.1, z + 1.4)
end

-- ===================== rua menor =====================
local function rua(o: Obra, giro: number, R: number, w: number, qual: number, terreno: Terreno, loot: { Vector3 })
	local S, V, r, I = o.S, o.V, o.r, o.mod.inclinado
	local fim = R * TAN - 15 / COS -- até a calçada da rua grande, no eixo
	local dentro = qual == 1
	V(-fim - 7, 0, R - MEIA, fim * 2 + 14, 0.06, MEIA * 2, ASFALTO, M.Asphalt)
	for _, l in { -1, 1 } do
		local z = if l > 0 then R + MEIA else R - BORDA
		local ate = fim + l * 7.5 * TAN + 1.6
		S(-ate, 0, z, ate * 2, 0.36, BORDA - MEIA, CALCADA, M.Concrete); V(-ate, 0, if l > 0 then z else R - MEIA - 0.4, ate * 2, 0.4, 0.4, MEIO_FIO, M.Concrete)
	end
	for x = -fim + 10, fim - 10, 12 do if r(0, 1) < 0.75 then V(x + r(-4, 4), 0.06, R + r(-MEIA + 0.4, MEIA - 3), r(1.6, 4), 0.02, r(1, 2.6), REMENDO, M.Asphalt) end end
	for x = -fim + 14, fim - 14, 26 do local l = if r(0, 1) < 0.5 then -1 else 1; V(x, 0.06, R + l * (MEIA + 0.1) - 0.4, r(1, 2.6), r(0.4, 1), 0.8, GRAMA, M.Grass) end
	for k = 0, 4 do for _, l in { -1, 1 } do V(l * (fim - 6) - 1.6, 0.06, R - 5.2 + k * 2.3, 3.2, 0.03, 1.2, BRANCO) end end
	local lombadas: { number }, carros: { number } = if dentro then { 30 } else { -150, 0, 150 }, if dentro then { -26, 44 } else { -205, -95, 62, 190 }
	for _, x in lombadas do S(x, 0, R - MEIA + 0.4, 2.4, 0.3, MEIA * 2 - 0.8, ASFALTO, M.Asphalt); for k = 0, 3 do V(x + 0.1, 0.3, R - 5 + k * 2.8, 2.2, 0.03, 1.2, AMARELO) end end -- lombada
	-- placa com o nome nas duas pontas
	local nome = NOMES[w][qual]
	for _, l in { -1, 1 } do
		local x, z = l * (fim - 4.8), R - MEIA - 1.6
		local lw = Letras.largura(nome) * 0.15 + 1
		S(x - 0.2, 0, z - 0.2, 0.4, 9.6, 0.4, FERRO, M.Metal); V(x - 0.12, 7.9, z - lw / 2, 0.24, 1.5, lw, AZUL, M.Metal)
		for _, s in { -1, 1 } do Moveis.texto(I, CFrame.new(x + s * 0.14, 8.65, z) * CFrame.Angles(0, s * math.pi / 2, 0), nome, 0, 0, 0, 0.15, BRANCO) end
	end
	-- carros largados
	for n, x in carros do
		local t = CarroModelo.TIPOS[(n * 3 + w + qual) % 5 + 1]
		o.carro(t, ({ "largado", "queimado", "aberto", "batido", "largado" })[(n + w) % 5 + 1], CarroModelo.CORES[(n * 5 + w) % #CarroModelo.CORES + 1], x + r(-6, 6), 0, R + (if n % 2 == 0 then 3 else -3), true, if n % 2 == 0 then -1 else 1, true)
	end
	-- os lados
	local lotes: { CidadeModelo.Lote } = {}
	local letreiros: { { lote: CidadeModelo.Lote, nome: string } } = {}
	local divisas: { number } = {}
	local kn = w * 3 + qual
	for _, l in { -1, 1 } do
		local x = -fim - 6
		while x < fim - 8 do
			local lw, d = if dentro then r(15, 20) else r(17, 26), r(17, 21)
			local pos = false
			for _, enc in { 1, 0.86, 0.74 } do -- não coube: tenta menor
				local a, b, dd = x, x + math.max(13, lw * enc), if enc < 0.8 then 15 else d
				local z0, z1 = if l > 0 then R + BORDA + 0.3 else R - BORDA - 0.3 - dd, if l > 0 then R + BORDA + 0.3 + dd else R - BORDA - 0.3
				if not terreno.cabe(giro, a, z0, b, z1) then continue end
				local q = r(0, 1)
				local tipo = if dentro then (if q < 0.5 then "casa" elseif q < 0.68 then "loja" elseif q < 0.78 then "predinho" elseif q < 0.9 then "ruina" else "baldio") else (if q < 0.17 then "casa" elseif q < 0.23 then "loja" elseif q < 0.4 then "ruina" elseif q < 0.6 then "baldio" else "murado")
				if tipo == "casa" and dd < 16.6 then tipo = "ruina" end -- a cama e a geladeira não cabem em lote raso
				if tipo == "casa" then b = math.min(b, a + 19) end
				terreno.marca(giro, a, z0, b, z1)
				if l < 0 then table.insert(divisas, b + 0.3) end
				if tipo == "murado" then -- terreno fechado: muro na frente, às vezes pichado, mato aparecendo
					local z, c = if l > 0 then z0 else z1 - 0.7, PAREDES[math.floor(r(1, #PAREDES + 0.99))]
					S(a, 0, z, b - a, 5.6, 0.7, c, M.Plaster); V(a, 5.6, z - 0.1, b - a, 0.25, 0.9, CONCRETO, M.Concrete)
					for _, xx in { a, b - 0.7 } do S(xx, 0, if l > 0 then z0 + 0.7 else z0, 0.7, 5.6, z1 - z0 - 0.7, c, M.Plaster) end
					if r(0, 1) < 0.6 then Letras.escrever(o.mod.visual, PICHOS[math.floor(r(1, #PICHOS + 0.99))], (a + b) / 2, 3.2, if l > 0 then z - 0.03 else z + 0.73, 0.26, 0.04, -l, ({ VERMELHO, PRETO, AZUL })[math.floor(r(1, 3.99))]) end
					local tx, tz = r(a + 4, b - 4), (z0 + z1) / 2
					S(tx - 0.6, 0, tz - 0.6, 1.2, 10, 1.2, TRONCO, M.Wood); local _, T = Moveis.pincel(I, CFrame.new(tx, 0, tz)); for n = 0, 3 do T(math.sin(n * 1.6) * 1.8, 10.6 + n % 2 * 1.2, math.cos(n * 1.6) * 1.8, 4, 2.2, 3.8, GRAMA:Lerp(hex("#8a7440"), n * 0.15), M.Grass, 0, n * 35, 0) end
				else
					local lote = { x0 = a, z0 = z0, x1 = b, z1 = z1, frente = if l > 0 then "S" else "N", tipo = tipo, andares = if tipo == "predinho" then math.floor(r(2, 3.99)) else (if r(0, 1) < 0.3 then 2 else 1), sem = math.floor(r(1, 999999)) }
					table.insert(lotes, lote)
					if tipo == "loja" then kn += 1; table.insert(letreiros, { lote = lote, nome = LOJINHAS[kn % #LOJINHAS + 1] }) end
				end
				x = b + (if dentro then r(0.6, 2.4) else r(3, 14))
				pos = true
				break
			end
			if not pos then x += 2 end
		end
	end
	-- postes de madeira na divisa dos lotes (fora das portas), com o fio de um ao outro
	local ant: number? = nil
	for x0 = -fim + 16, fim - 16, 38 do
		local x, longe = x0, 14
		for _, d in divisas do if math.abs(d - x0) < longe then x, longe = d, math.abs(d - x0) end end
		if ant and x - ant < 12 then continue end
		local z = R - BORDA + 0.9
		S(x - 0.35, 0, z - 0.35, 0.7, 15, 0.7, TRONCO, M.Wood); V(x - 0.15, 13.6, z - 1.6, 0.3, 0.3, 3.2, TRONCO, M.Wood); V(x - 0.4, 12, z + 0.35, 0.8, 0.4, 2.4, FERRO, M.Metal)
		if math.floor(x * 7 + R) % 4 ~= 0 then V(x - 0.3, 11.92, z + 1.4, 0.6, 0.1, 1.1, hex("#ffe2a8"), M.Neon); o.em(o.mod.luzes, x, 11.4, z + 2) end -- um em cada quatro queimou
		if ant then for _, dz in { -1.4, 1.4 } do V(ant, 13.9, z + dz, x - ant, 0.07, 0.07, PRETO) end end
		ant = x
	end
	local m: CidadeModelo.Modelo = { solido = o.mod.solido, visual = o.mod.visual, escadas = o.mod.escadas, loot = loot, movel = I, abrir = o.mod.abrir, carros = {} }
	CidadeModelo.montarLotes(m, lotes)
	for _, q in letreiros do
		local L = q.lote
		local sul, lw = L.frente == "S", L.x1 - L.x0
		local px = math.min(0.28, (lw - 3) / Letras.largura(q.nome))
		V(L.x0 + 1, 9.2, if sul then L.z0 - 0.3 else L.z1, lw - 2, px * 5 + 1, 0.3, hex("#2a2c30"), M.Metal)
		Letras.escrever(o.mod.visual, q.nome, (L.x0 + L.x1) / 2, 9.7 + px * 2.5, if sul then L.z0 - 0.32 else L.z1 + 0.32, px, 0.1, if sul then -1 else 1, BRANCO)
	end
end

-- desenha tudo; `terreno` já sabe das ruas grandes, dos lotes e dos lugares prontos
function TravessasModelo.montar(terreno: Terreno): { Pronto }
	local prontos: { Pronto } = {}
	local function novo(nome: string, giro: number, semente: number): (Obra, Pronto)
		local o = FabricaModelo.obra(semente)
		local p: Pronto = { nome = nome, giro = giro, mod = o.mod, loot = {}, achados = {} }
		table.insert(prontos, p)
		return o, p
	end
	-- primeiro reserva o chão de todas as passagens
	local caminhos: { { Trechinho } } = {}
	local largos: { { { z: number, vaos: { { number } } } } } = {}
	for w = 1, 6 do
		local g = giroFatia(w)
		for _, R in { DENTRO, FORA } do local f = R * TAN; terreno.marca(g, -f, R - BORDA - 0.2, f, R + BORDA + 0.2) end
		local L: { { z: number, vaos: { { number } } } } = {}
		for _, v in VIELAS do
			if v.fatia ~= w then continue end
			local z = v.z / COS
			local c, m = z - 12 * TAN, (VIELA + 0.2) / COS -- por onde ela entra na parede do largo
			table.insert(L, { z = z, vaos = { { v.lado, c - m, c + m } } })
			terreno.marca(RuasModelo.giro(ruaDa(v)) - v.lado * math.pi / 2, v.lado * v.z - VIELA - 0.85, 15.3, v.lado * v.z + VIELA + 0.85, v.z * TAN - 12)
		end
		table.sort(L, function(a, b) return a.z < b.z end)
		largos[w] = L
		local T: { Trechinho } = {}
		local z, cx, k = DENTRO + BORDA + 0.1, 0, w
		local function reto(ate: number) -- de z até `ate`, quebrando em ziguezague
			local n = math.max(1, math.floor((ate - z) / 42 + 0.5))
			local comp = (ate - z - (n - 1) * 7) / n
			for i = 1, n do
				table.insert(T, { z0 = z, z1 = z + comp, cx = cx })
				z += comp
				if i < n then z += 7; k += 1; cx = ({ 0, 5, -5, 5, 0, -5 })[k % 6 + 1] end
			end
		end
		for _, q in L do reto(q.z - 12); z = q.z + 8; k += 1; cx = ({ 5, 0, -5 })[k % 3 + 1] end
		reto(FORA - BORDA - 0.1)
		caminhos[w] = T
		for _, p in T do terreno.marca(g, p.cx - BECO - 0.8, p.z0, p.cx + BECO + 0.8, p.z1) end
		for i = 1, #T - 1 do terreno.marca(g, math.min(T[i].cx, T[i + 1].cx) - BECO - 0.8, T[i].z1, math.max(T[i].cx, T[i + 1].cx) + BECO + 0.8, T[i + 1].z0) end
		for _, q in L do terreno.marca(g, -12.8, q.z - 12.4, 12.8, q.z + 8.4) end
	end
	-- depois desenha: ruas, becos e vielas
	for w = 1, 6 do
		local g = giroFatia(w)
		for qual, R in { DENTRO, FORA } do local o, p = novo(`TRAVESSA {NOMES[w][qual]}`, g, 5000 + w * 97 + qual * 13); rua(o, g, R, w, qual, terreno, p.loot) end
	end
	for w = 1, 6 do
		local g, T = giroFatia(w), caminhos[w]
		local o, p = novo(`BECO {w}`, g, 7000 + w * 131)
		for i, t in T do
			miolo(o, t, BECO, 0, paredes(o, g, terreno, t, BECO, p.achados, p.loot, 0))
			local s = T[i + 1]
			if not s then continue end
			local L: { z: number, vaos: { { number } } }? = nil
			for _, q in largos[w] do if q.z > t.z1 and q.z < s.z0 then L = q end end
			if L then alargar(o, t.z1, s.z0, -12, 12, t.cx, s.cx, L.vaos); largo(o, L.z, w + i, p.loot, p.achados)
			else alargar(o, t.z1, s.z0, math.min(t.cx, s.cx) - BECO, math.max(t.cx, s.cx) + BECO, t.cx, s.cx, {}) end
		end
		Portas.limparVaos(o.mod.visual, o.mod.abrir)
	end
	for n, v in VIELAS do
		local i = ruaDa(v)
		local g = RuasModelo.giro(i) - v.lado * math.pi / 2
		local o, p = novo(`VIELA {n} DA {RuasModelo.RUAS[i].nome}`, g, 8000 + n * 149)
		local cx, fim = v.lado * v.z, v.z * TAN - 12 / COS
		local morro = RuasModelo.RUAS[i].nome == "RUA DO MORRO"
		local t = { z0 = 15.3, z1 = fim, cx = cx }
		local a, b = 34, fim - 24 -- onde a escadaria do Morro sobe e onde desce
		local portoes: { { number } } = {}
		local partes: { { number } } = if morro then { { t.z0, a, 0, 0 }, { a, a + 9.6, 4, 1 }, { a + 9.6, b, 4, 0 }, { b, b + 9.6, 4, 1 }, { b + 9.6, fim, 0, 0 } } else { { t.z0, fim, 0, 0 } }
		for _, q in partes do
			for _, k in paredes(o, g, terreno, { z0 = q[1], z1 = q[2], cx = cx }, VIELA, p.achados, p.loot, q[3], q[4] == 1) do table.insert(portoes, k) end
		end
		if morro then -- escadaria: sobe, segue por cima e desce
			for k = 0, 7 do
				o.S(cx - VIELA, 0, a + k * 1.2, VIELA * 2, (k + 1) * 0.5, 1.2, CONCRETO, M.Concrete); o.S(cx - VIELA, 0, b + k * 1.2, VIELA * 2, (8 - k) * 0.5, 1.2, CONCRETO, M.Concrete)
				o.V(cx - VIELA, (k + 1) * 0.5, a + k * 1.2, VIELA * 2, 0.03, 0.2, ({ AMARELO, AZUL, VERMELHO, VERDE })[k % 4 + 1]); o.V(cx - VIELA, (8 - k) * 0.5, b + k * 1.2 + 1, VIELA * 2, 0.03, 0.2, ({ AMARELO, AZUL, VERMELHO, VERDE })[k % 4 + 1])
			end
			o.S(cx - VIELA, 0, a + 9.6, VIELA * 2, 4, b - a - 9.6, CONCRETO, M.Concrete)
			miolo(o, { z0 = 15.3, z1 = a, cx = cx }, VIELA, 0, portoes); miolo(o, { z0 = a + 9.6, z1 = b, cx = cx }, VIELA, 4, portoes); miolo(o, { z0 = b + 9.6, z1 = fim, cx = cx }, VIELA, 0, portoes)
			o.em(p.achados, cx, 4.1, (a + b) / 2 + 5)
		else miolo(o, t, VIELA, 0, portoes); o.em(p.achados, cx, 0.1, fim * 0.55) end
		-- pórtico na entrada, com o nome
		for _, l in { -1, 1 } do o.S(cx + l * (VIELA + 0.4) - 0.4, 0, 15, 0.8, 10, 0.8, MADEIRA, M.Wood) end
		o.V(cx - VIELA - 1.4, 8.6, 14.9, VIELA * 2 + 2.8, 1.7, 0.3, AZUL, M.Metal); Letras.escrever(o.mod.visual, `VIELA {n}`, cx, 9.45, 14.86, 0.17, 0.05, -1, BRANCO)
		Portas.limparVaos(o.mod.visual, o.mod.abrir)
	end
	return prontos
end

-- pontos para teleportar no teste
function TravessasModelo.ponto(nome: string): Vector3?
	local tipo, n = string.match(nome, "^(%a+)(%d)$")
	local k = tonumber(n)
	if not k then return nil end
	local v = VIELAS[k]
	if tipo == "viela" and v then return RuasModelo.ponto(ruaDa(v), -v.lado * 12, v.z, 4) end
	if k < 1 or k > 6 then return nil end
	local z = ({ travessa = DENTRO, travessaFora = FORA, beco = DENTRO + 5 } :: { [string]: number })[tipo or ""]
	if not z then return nil end
	return CFrame.Angles(0, giroFatia(k), 0) * Vector3.new(0, 4, z)
end

return TravessasModelo
