--!strict
-- A OUTRA MARGEM: o bairro do outro lado do rio (RioModelo), que fecha esse lado do mapa.
--   AV. MARGINAL paralela ao rio, no fim da ponte da Rua da Fábrica, com casas, lojas, galpões e ruínas dos dois lados.
--   Em volta, prédios altos e fechados encostados um no outro: ninguém sai por ali. Rio abaixo e rio acima, os fundos
--   dos galpões descem até a beira da água, até as comportas (FechoModelo).
-- Mesmo eixo do rio: z = para longe da escola, x = ao longo da água. Quem monta é o BairrosModelo.
local CarroModelo = require(script.Parent.CarroModelo)
local CidadeModelo = require(script.Parent.CidadeModelo)
local FabricaModelo = require(script.Parent.FabricaModelo)
local Letras = require(script.Parent.Letras)
local Moveis = require(script.Parent.MoveisModelo)
local PlantasModelo = require(script.Parent.PlantasModelo)
local RuasModelo = require(script.Parent.RuasModelo)

local MargemModelo = {}

MargemModelo.X = 312 -- até onde o bairro vai para cada lado
MargemModelo.AV0, MargemModelo.AV1 = RuasModelo.RIO.fim, RuasModelo.RIO.fim + 16 -- asfalto da avenida
MargemModelo.FUNDO = 838 -- onde começam os prédios que fecham o mapa
MargemModelo.CAMPINHO = { 52, 158 } -- sem lote aqui: é o campinho do RioModelo

local hex = Color3.fromHex
local M = Enum.Material
local ASFALTO, REMENDO, CALCADA, MEIO_FIO, CONCRETO = hex("#3c3936"), hex("#2e2b29"), hex("#9a948a"), hex("#7d776e"), hex("#8d877d")
local FERRO, PRETO, BRANCO, AMARELO, VIDRO, TIJOLO, ZINCO = hex("#3a3d41"), hex("#1c1d1f"), hex("#e2ddcf"), hex("#c9a23a"), hex("#4d5c61"), hex("#9a5a44"), hex("#8a8f92")
local PAREDES = { hex("#c9b48e"), hex("#a9bdb4"), hex("#d9b98a"), hex("#b98a78"), hex("#a8a294"), hex("#8fa3a8") }
local LOJAS = { "BAR DO RIO", "BORRACHARIA", "ISCAS E PESCA", "MERCEARIA", "AUTO PECAS", "MARMITEX", "DESMANCHE", "SALAO", "PADARIA", "MATERIAIS" }
local GALPOES = { "RECICLAGEM", "TRANSPORTES", "DEPOSITO", "AREIA E PEDRA" }

type Obra = FabricaModelo.Obra
-- prédio maciço que fecha o mapa; `olha`: para que lado ficam as janelas ("-Z", "+X", "-X")
function MargemModelo.fecha(o: Obra, x: number, z: number, sx: number, sz: number, h: number, olha: string, simples: boolean)
	local S, V, r = o.S, o.V, o.r
	local q = r(0, 1)
	local mat = if q < 0.3 then M.Brick elseif simples and q < 0.6 then M.CorrodedMetal else M.Plaster
	local c = if mat == M.Brick then TIJOLO elseif mat == M.CorrodedMetal then ZINCO:Lerp(TIJOLO, r(0, 0.4)) else PAREDES[math.floor(r(1, #PAREDES + 0.99))]
	S(x, 0, z, sx, h, sz, c, mat)
	local emZ = olha == "-Z"
	local L = if emZ then sx else sz
	-- peça na fachada: a ao longo dela, e para fora
	local function F(a: number, y: number, la: number, ly: number, e: number, cor: Color3, m: Enum.Material?)
		if emZ then V(x + a, y, z - e, la, ly, e, cor, m) elseif olha == "+X" then V(x + sx, y, z + a, e, ly, la, cor, m) else V(x - e, y, z + a, e, ly, la, cor, m) end
	end
	F(0, h - 0.7, L, 0.9, 0.4, CONCRETO, M.Concrete); F(0, 0, L, 1.6, 0.12, c:Lerp(PRETO, 0.35), M.Concrete)
	if simples then -- fundos de galpão: vitrôs lá no alto e uma mancha
		for k = 0, 1 do F(L * (0.12 + k * 0.46), h - 5, L * 0.3, 2.2, 0.1, VIDRO, M.Glass) end
		F(r(1, L - 5), 1.6, r(2, 4), h * 0.6, 0.05, c:Lerp(PRETO, 0.25), M.Concrete)
		return
	end
	for y = 8, h - 6, 7 do for k = 0, 2 do -- janelas: vidro, tijolo ou tábua
		if r(0, 1) < 0.14 then continue end
		local a = L * (0.1 + k * 0.3)
		F(a, y, L * 0.2, 3.4, 0.14, if r(0, 1) < 0.72 then VIDRO elseif r(0, 1) < 0.5 then TIJOLO else hex("#6e5236"), if r(0, 1) < 0.72 then M.Glass else M.Wood); F(a - 0.2, y - 0.3, L * 0.2 + 0.4, 0.3, 0.4, CONCRETO, M.Concrete)
	end end
	F(L * 0.3, 0, L * 0.4, 6.6, 0.2, FERRO, M.Metal) -- porta de enrolar soldada, com tábuas em cruz
	F(L * 0.27, 2, L * 0.46, 0.5, 0.34, hex("#8a6a46"), M.Wood); F(L * 0.27, 4.4, L * 0.46, 0.5, 0.34, hex("#8a6a46"), M.Wood)
	if r(0, 1) < 0.5 then local _, T = Moveis.pincel(o.mod.inclinado, CFrame.new(x + sx / 2, h, z + sz / 2)); Moveis.cilindro(T, 0, 2, 0, 2.4, 4, "y", hex("#4f7f9c"), M.Plastic) end
end

function MargemModelo.montar(): (FabricaModelo.Modelo, { Vector3 })
	local o = FabricaModelo.obra(4242)
	local S, V, r, mod = o.S, o.V, o.r, o.mod
	local X, A0, A1, FU = MargemModelo.X, MargemModelo.AV0, MargemModelo.AV1, MargemModelo.FUNDO
	local BEIRA = RuasModelo.RIO.ate + 3.2

	-- ===== o que fecha =====
	do
		local x = -X - 16
		while x < X + 16 - 0.1 do -- atrás do bairro
			local w = r(18, 27); if X + 16 - x - w < 14 then w = X + 16 - x end
			MargemModelo.fecha(o, x, FU, w, 14, r(20, 42), "-Z", false); x += w
		end
		for _, l in { -1, 1 } do
			local z = BEIRA
			while z < FU - 0.1 do -- as duas pontas da avenida
				local w = r(18, 26); if FU - z - w < 14 then w = FU - z end
				MargemModelo.fecha(o, if l > 0 then X else -X - 16, z, 16, w, r(18, 36), if l > 0 then "-X" else "+X", false); z += w
			end
			local a = X + 16
			while a < 380 - 0.1 do -- fundos de galpão até passar da comporta (FechoModelo)
				local w = r(26, 40); if 380 - a - w < 20 then w = 380 - a end
				MargemModelo.fecha(o, if l > 0 then a else -a - w, BEIRA, w, 12, r(13, 21), "-Z", true); a += w
			end
		end
	end

	-- ===== a avenida =====
	for x = -X, X - 24, 24 do V(x, 0, A0, 24, 0.1, A1 - A0, ASFALTO, M.Asphalt); V(x + 4, 0.1, (A0 + A1) / 2 - 0.25, 8, 0.03, 0.5, AMARELO) end
	for _, p in { { -X, -15 }, { 15, X } } do S(p[1], 0, A0 - 4, p[2] - p[1], 0.36, 4, CALCADA, M.Concrete); V(p[1], 0, A0 - 0.4, p[2] - p[1], 0.41, 0.4, MEIO_FIO, M.Concrete) end
	S(-X, 0, A1, 2 * X, 0.36, 4, CALCADA, M.Concrete); V(-X, 0, A1, 2 * X, 0.41, 0.4, MEIO_FIO, M.Concrete)
	for k = 0, 5 do for _, x in { -22, 18 } do V(x, 0.1, A0 + 1 + k * 2.5, 4, 0.03, 1.3, BRANCO) end end
	for _ = 1, 40 do V(r(-X, X - 5), 0.1, r(A0 + 0.5, A1 - 4), r(1.6, 5), 0.02, r(1, 3), REMENDO, M.Asphalt) end
	for _ = 1, 30 do local l = if r(0, 1) < 0.5 then A0 - 0.4 else A1 - 0.4; local x = r(-X, X - 3); if math.abs(x) > 20 then V(x, 0.1, l, r(1, 2.6), r(0.4, 1.2), 0.8, hex("#6a7340"), M.Grass) end end
	for _, x in { -20, 19.4 } do -- placa com o nome nas esquinas
		local lw = Letras.largura("AV. MARGINAL") * 0.2 + 1.2
		S(x, 0, A1 + 1, 0.5, 10, 0.5, FERRO, M.Metal); V(x + 0.25 - lw / 2, 8, A1 + 0.8, lw, 2, 0.2, hex("#3d6e8f"), M.Metal); Letras.escrever(mod.visual, "AV. MARGINAL", x + 0.25, 9, A1 + 0.76, 0.2, 0.06, -1, BRANCO)
	end
	for n, x in { -268, -196, -118, -52, 44, 122, 190, 262 } do
		o.carro(CarroModelo.TIPOS[n % 5 + 1], ({ "largado", "queimado", "aberto", "batido" })[n % 4 + 1], CarroModelo.CORES[(n * 3) % #CarroModelo.CORES + 1], x + r(-6, 6), 0, (A0 + A1) / 2 + (if n % 2 == 0 then 4 else -4), true, if n % 2 == 0 then -1 else 1, true)
	end
	local function poste(x: number, z: number, l: number)
		S(x - 0.4, 0, z - 0.4, 0.8, 16, 0.8, CONCRETO, M.Concrete); V(x - 0.2, 15, if l > 0 then z else z - 5, 0.4, 0.3, 5, FERRO, M.Metal); V(x - 0.5, 14.6, if l > 0 then z + 4 else z - 6, 1, 0.5, 2, hex("#ffe2a8"), if r(0, 1) < 0.3 then M.Neon else M.Glass)
	end

	-- ===== os lotes =====
	local lotes: { CidadeModelo.Lote } = {}
	local nomes: { { lote: CidadeModelo.Lote, nome: string } } = {}
	local kn, kg = 0, 0
	for _, l in { -1, 1 } do -- -1: de costas para o rio; 1: do lado de lá
		local x, antes, np = -X + 2, "", 0
		while x < X - 14 do
			if l < 0 and x < 17 and x > -40 then x = 17 elseif l < 0 and x < MargemModelo.CAMPINHO[2] and x > MargemModelo.CAMPINHO[1] - 14 then x = MargemModelo.CAMPINHO[2] end
			local lim = if l > 0 then X - 2 elseif x < 0 then -17 elseif x < MargemModelo.CAMPINHO[1] then MargemModelo.CAMPINHO[1] else X - 2
			local w, q = r(17, 25), r(0, 1)
			local tipo = if q < 0.3 then "loja" elseif q < 0.55 then "casa" elseif q < 0.75 then "galpao" elseif q < 0.84 then "predinho" elseif q < 0.93 then "ruina" else "baldio"
			if tipo == antes and (tipo == "ruina" or tipo == "baldio") then tipo = "loja" end
			if tipo == "galpao" then w += 9 elseif tipo == "casa" then w = math.min(w, 20) end
			if lim - x - w < 15 then w = lim - x end
			if tipo == "galpao" and (w < 24 or l < 0) then tipo = "loja" elseif tipo == "casa" and w > 24 then tipo = "loja" end
			if w < 13 then x = lim + 0.1; if l < 0 and lim < X - 2 then continue end; break end
			antes = tipo
			local d = if tipo == "galpao" then r(26, 31) elseif l > 0 then r(20, 28) else r(18, 22)
			local L: CidadeModelo.Lote = { x0 = x, x1 = x + w, z0 = if l > 0 then A1 + 4.3 else A0 - 4.3 - d, z1 = if l > 0 then A1 + 4.3 + d else A0 - 4.3, frente = if l > 0 then "S" else "N", tipo = tipo, andares = if tipo == "predinho" then math.floor(r(2, 4.99)) else (if r(0, 1) < 0.35 then 2 else 1), sem = math.floor(r(1, 999999)) }
			table.insert(lotes, L)
			if tipo == "loja" then kn += 1; table.insert(nomes, { lote = L, nome = LOJAS[kn % #LOJAS + 1] }) elseif tipo == "galpao" then kg += 1; table.insert(nomes, { lote = L, nome = GALPOES[kg % #GALPOES + 1] }) end
			np += 1; if np % 2 == 0 then poste(x + w + 0.5, if l > 0 then A1 + 1 else A0 - 1, -l) end
			x += w + (if r(0, 1) < 0.25 then r(5, 8) else 1)
		end
	end
	local loot: { Vector3 } = {}
	CidadeModelo.montarLotes({ solido = mod.solido, visual = mod.visual, escadas = mod.escadas, loot = loot, movel = mod.inclinado, abrir = mod.abrir, carros = {} }, lotes)
	for _, q in nomes do
		local L = q.lote
		local sul, lw, galpao = L.frente == "S", L.x1 - L.x0, L.tipo == "galpao"
		local px = math.min(0.3, (lw - 4) / Letras.largura(q.nome))
		local y = if galpao then 11.2 else 9.2
		V(L.x0 + 1, y, if sul then L.z0 - 0.3 else L.z1, lw - 2, px * 5 + 1, 0.3, if galpao then hex("#3a4a5c") else hex("#2a2c30"), M.Metal)
		Letras.escrever(mod.visual, q.nome, (L.x0 + L.x1) / 2, y + 0.5 + px * 2.5, if sul then L.z0 - 0.32 else L.z1 + 0.32, px, 0.1, if sul then -1 else 1, BRANCO)
	end
	-- fundos: coqueiros e mato entre os lotes e os prédios que fecham
	for k = 0, 12 do
		local x = -X + 24 + k * 47 + r(-8, 8)
		local z = FU - 3.4
		if k % 2 == 0 then PlantasModelo.arvore(mod.inclinado, CFrame.new(x, 0, z), "coqueiro", r(0.8, 1), r) end
		for _ = 1, 3 do PlantasModelo.grama(mod.inclinado, CFrame.new(x + r(-12, 12), 0, z + r(-1, 2)), PlantasModelo.GRAMAS[math.floor(r(1, 3.99))], r(0.8, 1.2), r) end
	end
	-- barricada na chegada da ponte, com passagem no meio
	for _, x in { -14, -10.4, 7, 10.6 } do S(x, 0, A0 - 16 + r(-1, 1), 3.4, 3, 1.6, BRANCO, M.Concrete); V(x + 0.3, 3, A0 - 15.8, 2.8, 1, 1.2, hex("#8a7a58"), M.Fabric) end
	return mod, loot
end

return MargemModelo
