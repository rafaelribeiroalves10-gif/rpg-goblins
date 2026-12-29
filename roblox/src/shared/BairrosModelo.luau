--!strict
-- O que tem dos lados das ruas do mapa da escola (RuasModelo).
--   Cada lado de cada rua é desenhado de frente (u ao longo da rua, z = 0 no meio dela e negativo para dentro do lote,
--   frente virada para +Z) e girado inteiro. As casas, lojas e predinhos são os da cidade (CidadeModelo.montarLotes);
--   os grandes (shopping, farmácia, favela) são os do PredioModelo, montados pelo sistema Predios com o mesmo giro.
--   Rua do Mercado: farmácia, lojas com letreiro, o parque, o shopping desabado,
--     o escritório e o conjunto de apartamentos (CentroModelo, sistema Centro) e o supermercado (SupermercadoModelo).
--   Rua do Hospital: o hospital (HospitalModelo, montado pelo sistema Hospital), farmácia em frente, clínicas e predinhos.
--   Rua da Fabrica: a metalúrgica e o ferro-velho (FabricaModelo, sistema Fabrica), galpões, oficinas e vila operária.
--   Av. da Escola: casas, sobrados e lojinhas, a praça da igreja e o posto de gasolina (AvenidaModelo, sistema Avenida).
--   Rua do Quartel: vila militar, campo de evacuação e clube de tiro (VilaModelo, sistema Vila), lojas e a barreira na rua.
--   Entre elas: ruas menores, becos e vielas (TravessasModelo), nos espaços que os lotes deixam.
--   No que sobra vazio, quarteirões de prédios falsos com vielas em volta (BlocosModelo): não fica vão no mapa.
--   Rua do Morro: casas simples e botecos, e a favela no fim, com a rua de subida continuando a rua.
-- O sorteio é fixo (semente): o mapa sai sempre igual.
local Types = require(script.Parent.Types)
local CarroModelo = require(script.Parent.CarroModelo)
local Moveis = require(script.Parent.MoveisModelo)
local CidadeModelo = require(script.Parent.CidadeModelo)
local FavelaModelo = require(script.Parent.FavelaModelo)
local HospitalModelo = require(script.Parent.HospitalModelo)
local FabricaModelo = require(script.Parent.FabricaModelo)
local AvenidaModelo = require(script.Parent.AvenidaModelo)
local VilaModelo = require(script.Parent.VilaModelo)
local CentroModelo = require(script.Parent.CentroModelo)
local SupermercadoModelo = require(script.Parent.SupermercadoModelo)
local ParqueModelo = require(script.Parent.ParqueModelo)
local RioModelo = require(script.Parent.RioModelo)
local MargemModelo = require(script.Parent.MargemModelo)
local FechoModelo = require(script.Parent.FechoModelo)
local BlocosModelo = require(script.Parent.BlocosModelo)
local DrenagemModelo = require(script.Parent.DrenagemModelo)
local PlantasModelo = require(script.Parent.PlantasModelo)
local QuartelModelo = require(script.Parent.QuartelModelo)
local RuasModelo = require(script.Parent.RuasModelo)
local TravessasModelo = require(script.Parent.TravessasModelo)
local Letras = require(script.Parent.Letras)

type Caixa = Types.Caixa
export type Trecho = { nome: string, giro: number, solido: { Caixa }, visual: { Caixa }, loot: { Vector3 }, movel: Moveis.Lista?, abrir: Moveis.Abres?, escadas: { Caixa }?, achados: { Vector3 }?, vagas: { CarroModelo.Vaga }?, luzes: { Vector3 }? }
export type Predio = { tipo: string, pos: Vector3, giro: number }
type Area = { giro: number, x0: number, z0: number, x1: number, z1: number } -- retângulo ocupado, no eixo dele

local BairrosModelo = {}

local hex = Color3.fromHex
local M = Enum.Material
local ESCOLA, MERCADO, HOSPITAL, FABRICA, MORRO, QUARTEL = 1, 2, 3, 4, 5, 6 -- número da rua no RuasModelo
local FRENTE = RuasModelo.MEIA + RuasModelo.CALCADA + 0.3 -- onde o lote começa
local FAVELA_Z = 680 -- onde o morro começa (a rua acaba em RuasModelo.FIM)

BairrosModelo.PRONTAS = { [ESCOLA] = true, [MERCADO] = true, [HOSPITAL] = true, [FABRICA] = true, [MORRO] = true, [QUARTEL] = true } :: { [number]: boolean }

local LOJAS = { "PADARIA", "ACOUGUE", "MERCADINHO", "ROUPAS", "CALCADOS", "OTICA", "PIZZA", "SORVETE", "CELULAR", "FERRAGENS", "PAPELARIA", "BARBEARIA", "LOTERICA", "RESTAURANTE" }
local SAUDE = { "CLINICA", "DENTISTA", "OTICA", "LANCHES", "FLORICULTURA", "LABORATORIO", "FUNERARIA", "PADARIA", "VACINAS", "PET SHOP", "FISIOTERAPIA", "RESTAURANTE" }
local OFICINAS = { "TORNEARIA", "AUTO PECAS", "SOLDAS", "PNEUS", "FERRAGENS", "OFICINA", "PARAFUSOS", "MARMITEX", "BATERIAS", "FUNILARIA" }
local GALPOES = { "DEPOSITO", "TRANSPORTES", "MADEIREIRA", "RECICLAGEM", "TECIDOS", "GRAFICA" }
local ESCOLARES = { "PAPELARIA", "UNIFORMES", "PADARIA", "SORVETE", "LIVRARIA", "LAN HOUSE", "DOCERIA", "BRINQUEDOS", "MERCADINHO", "FOTOS", "LANCHES", "BICICLETAS" }
local MILITARES = { "FARDAS", "COTURNOS", "BARBEARIA", "BAR DO CABO", "LAVANDERIA", "MARMITEX", "PESCA E CAMPING", "PADARIA", "MEDALHAS", "ACADEMIA", "MERCADINHO", "PENSAO" }
local BOTECOS = { "BAR DO ZE", "BORRACHARIA", "MERCEARIA", "BAR", "LANCHES", "SALAO" }

local function sorteador(semente: number): (number, number) -> number
	local s = semente
	return function(a: number, b: number): number
		s = (s * 1103515245 + 12345) % 2147483648
		return a + (b - a) * s / 2147483648
	end
end
-- giro do lado `lado` (1 = x positivo da rua, -1 = o outro) da rua `i`; e u de um ponto a `z` do centro
local function giroLado(i: number, lado: number): number return RuasModelo.giro(i) - lado * math.pi / 2 end
local function girar(giro: number, x: number, y: number, z: number): Vector3
	return Vector3.new(x * math.cos(giro) + z * math.sin(giro), y, -x * math.sin(giro) + z * math.cos(giro))
end

-- ===================== os grandes =====================
-- w, d, cx, cz: o tamanho em PredioModelo.TIPOS (repetido aqui porque o PredioModelo usa este módulo)
type Grande = { tipo: string, rua: number, lado: number, z: number, w: number, d: number, cx: number, cz: number }
local GRANDES: { Grande } = {
	{ tipo = "farmacia", rua = MERCADO, lado = -1, z = 176, w = 30, d = 22, cx = 0, cz = 0 },
	{ tipo = "shopping", rua = MERCADO, lado = 1, z = 310, w = 126, d = 107, cx = 2, cz = 16 },
	{ tipo = "farmacia", rua = HOSPITAL, lado = -1, z = 400, w = 30, d = 22, cx = 0, cz = 0 }, -- em frente ao hospital
}

function BairrosModelo.predios(): { Predio }
	local L: { Predio } = {}
	for _, g in GRANDES do
		local giro = giroLado(g.rua, g.lado)
		local recuo = -(FRENTE + g.cz + g.d / 2) -- a frente encosta na calçada
		table.insert(L, { tipo = g.tipo, giro = giro, pos = girar(giro, g.lado * g.z, 0, recuo) })
	end
	local gm = RuasModelo.giro(MORRO)
	table.insert(L, { tipo = "favela", giro = gm, pos = girar(gm, -FavelaModelo.RUA_X, 0, FAVELA_Z - FavelaModelo.ENTRADA_Z) })
	return L
end

-- ===================== os lotes =====================
type Faixa = { rua: number, lado: number, de: number, ate: number }
local FAIXAS: { Faixa } = {
	{ rua = MERCADO, lado = -1, de = 194, ate = 236 }, { rua = MERCADO, lado = -1, de = 506, ate = 600 },
	{ rua = MERCADO, lado = 1, de = 152, ate = 242 }, { rua = MERCADO, lado = 1, de = 444, ate = 600 },
	{ rua = MORRO, lado = -1, de = 152, ate = 612 }, { rua = MORRO, lado = 1, de = 152, ate = 612 },
	{ rua = HOSPITAL, lado = 1, de = 152, ate = 332 }, { rua = HOSPITAL, lado = 1, de = 468, ate = 600 },
	{ rua = HOSPITAL, lado = -1, de = 152, ate = 383 }, { rua = HOSPITAL, lado = -1, de = 418, ate = 600 },
	{ rua = FABRICA, lado = 1, de = 152, ate = 322 }, { rua = FABRICA, lado = 1, de = 478, ate = 600 },
	{ rua = FABRICA, lado = -1, de = 152, ate = 352 }, { rua = FABRICA, lado = -1, de = 448, ate = 600 },
	{ rua = ESCOLA, lado = 1, de = 152, ate = 378 }, { rua = ESCOLA, lado = 1, de = 482, ate = 600 },
	{ rua = ESCOLA, lado = -1, de = 152, ate = 256 }, { rua = ESCOLA, lado = -1, de = 345, ate = 600 },
	{ rua = QUARTEL, lado = 1, de = 152, ate = 231 }, { rua = QUARTEL, lado = 1, de = 349, ate = 417 }, { rua = QUARTEL, lado = 1, de = 483, ate = 592 },
	{ rua = QUARTEL, lado = -1, de = 152, ate = 372 }, { rua = QUARTEL, lado = -1, de = 488, ate = 592 },
}

type LadoPronto = { rua: number, lado: number, giro: number, lotes: { CidadeModelo.Lote } }
local lados: { LadoPronto }? = nil
local travessas: { TravessasModelo.Pronto } = {}
local areas: { Area } = {}
local lotados: { Area } = {} -- todo lote das ruas grandes, até ruína e baldio (que não entram em `areas`)

-- dois retângulos (cada um no seu eixo) se cruzam?
-- centro, raio, cosseno e seno de cada área, guardados: esta conta é feita milhões de vezes ao planejar o mapa
type Medida = { x: number, z: number, r: number, c: number, s: number }
local medidas: { [Area]: Medida } = setmetatable({}, { __mode = "k" }) :: any
local function calcular(a: Area): Medida
	local c, s = math.cos(a.giro), math.sin(a.giro)
	local x, z, w, d = (a.x0 + a.x1) / 2, (a.z0 + a.z1) / 2, a.x1 - a.x0, a.z1 - a.z0
	return { x = x * c + z * s, z = -x * s + z * c, r = math.sqrt(w * w + d * d) / 2, c = c, s = s }
end
local function medir(a: Area): Medida
	local ja = medidas[a]
	if ja then return ja end
	local m = calcular(a)
	medidas[a] = m
	return m
end
-- no eixo de `q`, a sombra de `o` passa por fora?
local function separa(q: Area, mq: Medida, o: Area, mo: Medida): boolean
	local dx, dz = mo.x - mq.x, mo.z - mq.z
	local c, s = math.abs(mq.c * mo.c + mq.s * mo.s), math.abs(mq.s * mo.c - mq.c * mo.s)
	local wq, dq, wo, dO = (q.x1 - q.x0) / 2, (q.z1 - q.z0) / 2, (o.x1 - o.x0) / 2, (o.z1 - o.z0) / 2
	return math.abs(dx * mq.c - dz * mq.s) > wq + wo * c + dO * s or math.abs(dx * mq.s + dz * mq.c) > dq + wo * s + dO * c
end
-- `q` cruza alguma da lista?
local respira: (() -> ())? = nil
local function cruzaAlguma(q: Area, lista: { Area }): boolean
	if respira then respira() end
	local mq = calcular(q)
	local x, z, r = mq.x, mq.z, mq.r
	for _, a in lista do
		local m = medidas[a] or medir(a)
		local dx, dz, alcance = m.x - x, m.z - z, m.r + r
		if dx * dx + dz * dz <= alcance * alcance and not separa(q, mq, a, m) and not separa(a, m, q, mq) then return true end
	end
	return false
end

-- ===================== o verde dos terrenos vazios =====================
type Planta = { p: Vector3, tipo: string, arvore: boolean, e: number }
local plantas: { Planta } = {}
local ARVORES, ARBUSTOS, MATO = 95, 80, 220
local function plantar(cheio: { Area })
	local r = sorteador(20260)
	local function livre(p: Vector3, m: number): boolean
		if respira then respira() end
		if not FechoModelo.dentro(p, m) or RuasModelo.naRua(p, m * 0.6) then return false end
		for _, a in cheio do
			local c, s = math.cos(a.giro), math.sin(a.giro)
			local x, z = p.X * c - p.Z * s, p.X * s + p.Z * c
			if x > a.x0 - m and x < a.x1 + m and z > a.z0 - m and z < a.z1 + m then return false end
		end
		return true
	end
	local troncos: { Area } = {}
	local n, t = 0, 0
	while n < ARVORES and t < 6000 do
		t += 1
		local p, e = Vector3.new(r(-880, 880), 0, r(-880, 880)), r(0.85, 1.25)
		local perto = false
		for _, q in plantas do if (q.p - p).Magnitude < 17 then perto = true; break end end
		if perto or not livre(p, 6.5) then continue end
		n += 1
		table.insert(plantas, { p = p, tipo = PlantasModelo.ARVORES[n % #PlantasModelo.ARVORES + 1], arvore = true, e = e })
		table.insert(troncos, { giro = 0, x0 = p.X - 1.4, x1 = p.X + 1.4, z0 = p.Z - 1.4, z1 = p.Z + 1.4 })
	end
	n, t = 0, 0
	while n < ARBUSTOS and t < 6000 do -- arbustos: um terço perto de árvore, o resto solto
		t += 1
		local a, d = r(0, 2 * math.pi), r(5, 9)
		local p = if t % 3 == 0 and #troncos > 0 then plantas[math.floor(r(1, #troncos + 0.99))].p + Vector3.new(math.sin(a) * d, 0, math.cos(a) * d) else Vector3.new(r(-880, 880), 0, r(-880, 880))
		if livre(p, 3) then n += 1; table.insert(plantas, { p = p, tipo = "arbusto", arvore = false, e = r(0.8, 1.35) }) end
	end
	-- o mato nasce em touceiras: metade em volta das árvores, metade solto
	n, t = 0, 0
	while n < MATO and t < 6000 do
		t += 1
		local c = if t % 2 == 0 and #troncos > 0 then plantas[math.floor(r(1, #troncos + 0.99))].p else Vector3.new(r(-880, 880), 0, r(-880, 880))
		local tipo = PlantasModelo.GRAMAS[math.floor(r(1, 3.99))]
		for _ = 1, 4 do
			local a, d = r(0, 2 * math.pi), r(2.4, 8)
			local p = c + Vector3.new(math.sin(a) * d, 0, math.cos(a) * d)
			if livre(p, 1.8) then n += 1; table.insert(plantas, { p = p, tipo = tipo, arvore = false, e = r(0.8, 1.35) }) end
		end
	end
	for _, a in troncos do table.insert(areas, a) end -- entulho e zumbi não nascem dentro do tronco
end

-- ===================== quadras do miolo =====================
-- casas de quintal no meio de cada fatia, em ruazinhas de terra: duas fileiras de frente uma para a outra
type Quadra = { giro: number, lotes: { CidadeModelo.Lote }, terra: { { number } }, hortas: { { number } } }
local quadras: { Quadra } = {}
local VAO, TERRA_L, POR_FATIA = 4.6, 9, 13 -- vão livre em volta de cada casa, largura da ruazinha, casas por fatia
-- só dentro do anel de fora: entre as travessas de dentro e as de fora
local SENOS, COSSENOS = {}, {}
for i = 1, 6 do local a = RuasModelo.giro(i) + math.pi / 6; SENOS[i], COSSENOS[i] = math.sin(a), math.cos(a) end
local function noMiolo(giro: number, x0: number, z0: number, x1: number, z1: number): boolean
	local c, s = math.cos(giro), math.sin(giro)
	for k = 0, 3 do
		do
			local x, z = if k < 2 then x0 else x1, if k % 2 == 0 then z0 else z1
			local px, pz = x * c + z * s, -x * s + z * c
			local maior = 0
			for i = 1, 6 do maior = math.max(maior, px * SENOS[i] + pz * COSSENOS[i]) end
			if maior > 560 or maior < 240 then return false end
		end
	end
	return true
end
local function fazerQuadras(cabe: (giro: number, x0: number, z0: number, x1: number, z1: number) -> boolean, marca: (giro: number, x0: number, z0: number, x1: number, z1: number) -> ())
	for w = 1, 6 do
		local giro = RuasModelo.giro(w) + math.pi / 6
		local r = sorteador(6100 + w * 173)
		local Q: Quadra = { giro = giro, lotes = {}, terra = {}, hortas = {} }
		local vagas: { { x: number, z: number, frente: string, w: number, d: number } } = {}
		for zr = 262, 548, 6 do -- meio da ruazinha
			for _, l in { 1, -1 } do
				local x = -300
				while x < 300 do
					if respira then respira() end
					local lw, d = r(16.5, 19.9), r(19, 22.5)
					local z0 = if l > 0 then zr - VAO else zr - TERRA_L - d - VAO
					if noMiolo(giro, x, z0, x + lw, z0 + d + TERRA_L + VAO) and cabe(giro, x - VAO, z0, x + lw + VAO, z0 + d + TERRA_L + 2 * VAO) then
						marca(giro, x - VAO * 0.5, z0, x + lw + VAO * 0.5, z0 + d + TERRA_L + 2 * VAO)
						table.insert(vagas, { x = x, z = if l > 0 then zr + TERRA_L else zr - TERRA_L - d, frente = if l > 0 then "S" else "N", w = lw, d = d })
						x += lw + VAO
					else x += 5 end
				end
			end
		end
		if #vagas > POR_FATIA then -- fica um bairrinho: as mais perto de duas delas
			local a, b = vagas[math.floor(r(1, #vagas + 0.99))], vagas[math.floor(r(1, #vagas + 0.99))]
			local function longe(v: any): number return math.min(math.sqrt((v.x - a.x) ^ 2 + (v.z - a.z) ^ 2), math.sqrt((v.x - b.x) ^ 2 + (v.z - b.z) ^ 2)) end
			table.sort(vagas, function(p, q) local dp, dq = longe(p), longe(q); return if dp ~= dq then dp < dq else p.x < q.x end)
			while #vagas > POR_FATIA do table.remove(vagas) end
		end
		for k, v in vagas do
			if k == 1 and #vagas > 3 or k == 7 then -- horta com bomba d'água no lugar de uma casa
				table.insert(Q.hortas, { v.x + v.w / 2, v.z + v.d / 2 })
				continue
			end
			local q = r(0, 1)
			local tipo = if q < 0.78 then "casa" elseif q < 0.9 then "loja" else "ruina"
			table.insert(Q.lotes, { x0 = v.x, x1 = v.x + v.w, z0 = v.z, z1 = v.z + v.d, frente = v.frente, tipo = tipo, andares = if r(0, 1) < 0.45 then 2 else 1, sem = math.floor(r(1, 999999)) })
			table.insert(Q.terra, { v.x - 2, if v.frente == "S" then v.z - TERRA_L + 1 else v.z + v.d, v.w + 4, TERRA_L - 1 })
		end
		table.insert(quadras, Q)
	end
end

-- ===================== prédios falsos =====================
local blocos: { BlocosModelo.Quarteirao } = {}
local semChao: { Area } = {} -- onde não vai pavimento
local areaFavela: Area?, areaRio: Area? = nil, nil
local function taparVaos(cheio: { Area })
	local gr, rio = RuasModelo.giro(RioModelo.RUA), RuasModelo.RIO
	local ocupado: { Area } = {}
	for _, a in cheio do
		if a ~= areaFavela and a ~= areaRio then table.insert(ocupado, a) end
	end
	-- a favela em faixas (z de, até, x de, até, no eixo dela): o retângulo dela é bem maior que o morro
	for _, f in { { -122, -96, -60, 80 }, { -96, -72, -104, 116 }, { -72, 60, -140, 130 }, { 60, 98, -104, 104 }, { 98, 110, -80, 68 } } do
		local zc = FAVELA_Z - FavelaModelo.ENTRADA_Z
		table.insert(ocupado, { giro = RuasModelo.giro(MORRO), x0 = f[3] - FavelaModelo.RUA_X, x1 = f[4] - FavelaModelo.RUA_X, z0 = zc + f[1], z1 = zc + f[2] })
	end
	-- o rio com uma beira livre, e o que tem nas margens (ciclovia, bichos, torres, campinho): cada peça em pé, num quadriculado
	table.insert(ocupado, { giro = gr, x0 = -RioModelo.FIM, x1 = RioModelo.FIM, z0 = rio.de - 13, z1 = 1100 })
	table.insert(ocupado, { giro = RuasModelo.giro(QUARTEL), x0 = -26, x1 = 26, z0 = 582, z1 = 640 }) -- a barreira
	local margem: { Area } = {}
	local ja: { [number]: boolean } = {}
	local function coisa(x: number, y: number, z: number, hx: number, hz: number, topo: number)
		if topo < 1.6 or y > 18 or z < 400 or z > 760 or math.abs(x) > 345 or (z > rio.de and z < rio.ate) then return end
		for i = math.floor((x - hx) / 4), math.floor((x + hx) / 4) do for j = math.floor((z - hz) / 4), math.floor((z + hz) / 4) do
			local k = (i + 500) * 1000 + j
			if ja[k] then continue end
			ja[k] = true -- encolhido: perto dessas miudezas o prédio pode chegar mais
			table.insert(if z < rio.de then ocupado else margem, { giro = gr, x0 = i * 4 + 4, x1 = i * 4, z0 = j * 4 + 4, z1 = j * 4 })
		end end
	end
	if respira then respira() end
	local mr = RioModelo.montar()
	if respira then respira() end
	for _, l in { mr.solido, mr.visual } do for _, b in l do coisa(b.o.X + b.s.X / 2, b.o.Y, b.o.Z + b.s.Z / 2, b.s.X / 2, b.s.Z / 2, b.o.Y + b.s.Y) end end
	for _, b in mr.inclinado do
		local e = b.s.Magnitude / 2
		coisa(b.cf.Position.X, b.cf.Position.Y - b.s.Y / 2, b.cf.Position.Z, math.min(e, math.max(b.s.X, b.s.Z) / 2), math.min(e, math.max(b.s.X, b.s.Z) / 2), b.cf.Position.Y + b.s.Y / 2)
	end
	for _, a in FechoModelo.areas() do table.insert(ocupado, a) end
	for i = 1, 3 do table.insert(ocupado, { giro = RuasModelo.giro(i), x0 = -20, x1 = 20, z0 = 600, z1 = 684 }) end -- a ruína no fim das ruas
	local function fazer(R: BlocosModelo.Regiao, cheios: { Area })
		local Q = BlocosModelo.preencher(R, cheios)
		for _, l in { Q.blocos, Q.pracinhas } do for _, a in l do table.insert(cheios, a) end end
		for _, a in Q.blocos do table.insert(cheio, a); table.insert(areas, a) end
		for _, a in Q.pracinhas do
			local r = sorteador(math.floor(math.abs(a.x0 * 7 + a.z0 * 13)) + 5)
			local w, d = a.x1 - a.x0, a.z1 - a.z0
			for k = 0, 3 do
				local x, z = a.x0 + w * (if k % 2 == 0 then 0.25 else 0.75), a.z0 + d * (if k < 2 then 0.27 else 0.73)
				local arvore = k == 0 or k == 3
				table.insert(plantas, { p = girar(a.giro, x, 0.2, z), tipo = if arvore then PlantasModelo.ARVORES[math.floor(r(1, #PlantasModelo.ARVORES + 0.99))] else "arbusto", arvore = arvore, e = r(0.85, 1.15) })
			end
			table.insert(cheio, a); table.insert(areas, a)
		end
		table.insert(blocos, Q)
	end
	local function dentroDe(giro: number): (number, number) -> boolean
		return function(x, z) return FechoModelo.dentro(girar(giro, x, 0, z), 2) end
	end
	for i = 1, 6 do -- as pontas, no eixo de cada rua
		local g = RuasModelo.giro(i)
		if i ~= RioModelo.RUA then fazer({ nome = `PONTA {i}`, giro = g, x0 = -198, x1 = 198, z0 = 640, z1 = 900, meio = dentroDe(g) }, ocupado) end
	end
	for w = 1, 6 do
		local g = RuasModelo.giro(w) + math.pi / 6
		local d = dentroDe(g)
		fazer({ nome = `QUARTEIRAO {w}`, giro = g, x0 = -420, x1 = 420, z0 = 130, z1 = 690, meio = function(x, z) return math.abs(x) < z * 0.58 and d(x, z) end }, ocupado)
	end
	semChao = ocupado
	-- do outro lado do rio, entre a água e o bairro: longe da ponte, do campinho e das travessias
	for _, x in { { -46, 28 }, { MargemModelo.CAMPINHO[1], MargemModelo.CAMPINHO[2] }, { -260, -240 }, { 226, 246 } } do table.insert(margem, { giro = gr, x0 = x[1], x1 = x[2], z0 = rio.ate, z1 = 760 }) end
	fazer({ nome = "BEIRA DO RIO", giro = gr, x0 = -MargemModelo.X + 6, x1 = MargemModelo.X - 6, z0 = rio.ate + 14, z1 = 746 }, margem)
end

local function planejar(): { LadoPronto }
	local ja = lados
	if ja then return ja end
	local L: { LadoPronto } = {}
	for n, f in FAIXAS do
		local r = sorteador(9000 + n * 311)
		local giro = giroLado(f.rua, f.lado)
		local lotes: { CidadeModelo.Lote } = {}
		local z = f.de
		local antes = ""
		while z < f.ate - 12 do
			local morro, fabrica = f.rua == MORRO, f.rua == FABRICA
			local w = math.min(if morro then r(13, 20) else r(16, 26), f.ate - z)
			local q = r(0, 1)
			local tipo = if morro then (if q < 0.56 then "casa" elseif q < 0.72 then "loja" elseif q < 0.87 then "ruina" else "baldio")
				else (if q < 0.5 then "loja" elseif q < 0.74 then "predinho" elseif q < 0.9 then "ruina" else "baldio")
			if fabrica then tipo = if q < 0.36 then "galpao" elseif q < 0.6 then "loja" elseif q < 0.8 then "casa" elseif q < 0.91 then "ruina" else "baldio" end
			if f.rua == ESCOLA or f.rua == QUARTEL then tipo = if q < 0.5 then "casa" elseif q < 0.82 then "loja" elseif q < 0.89 then "predinho" elseif q < 0.95 then "ruina" else "baldio" end
			if tipo == "galpao" then w = math.min(w + 9, f.ate - z); if w < 24 then tipo = "loja" end elseif tipo == "casa" and not morro then w = math.min(w, 20) end
			if tipo == antes and (tipo == "ruina" or tipo == "baldio") then tipo = if morro then "casa" else "loja" end
			antes = tipo
			local d = if tipo == "galpao" then r(26, 32) elseif tipo == "predinho" then r(22, 28) else r(18, 26)
			local andares = if tipo == "predinho" then math.floor(r(3, 5.99)) elseif tipo == "loja" then (if r(0, 1) < 0.45 then 2 else 1) else (if r(0, 1) < 0.35 then 2 else 1)
			local zi, wi = z, w -- encolhe (ou some) onde sai uma rua menor ou uma viela
			for _, v in TravessasModelo.vaos(f.rua, f.lado, d) do
				if zi >= v[2] or zi + wi <= v[1] then continue end
				local antesDo, depoisDo = v[1] - zi, zi + wi - v[2]
				if antesDo >= depoisDo then wi = antesDo else zi, wi = v[2], depoisDo end
			end
			if tipo == "galpao" and wi < 24 then tipo = "loja" end
			local passo = w + (if r(0, 1) < 0.3 then r(5, 8) else r(0.6, 2)) -- de vez em quando um beco para passar
			z += passo
			if wi < 13 and wi < w then continue end
			local u0 = if f.lado > 0 then zi else -(zi + wi)
			table.insert(lotes, { x0 = u0, x1 = u0 + wi, z0 = -FRENTE - d, z1 = -FRENTE, frente = "N", tipo = tipo, andares = andares, sem = math.floor(r(1, 999999)) })
			table.insert(lotados, { giro = giro, x0 = u0, x1 = u0 + wi, z0 = -FRENTE - d, z1 = -FRENTE })
			if tipo == "casa" or tipo == "loja" or tipo == "predinho" or tipo == "galpao" then
				table.insert(areas, { giro = giro, x0 = u0, x1 = u0 + wi, z0 = -FRENTE - d, z1 = -FRENTE })
			end
		end
		table.insert(L, { rua = f.rua, lado = f.lado, giro = giro, lotes = lotes })
	end
	for _, g in GRANDES do
		local c = g.lado * g.z + g.cx
		table.insert(areas, { giro = giroLado(g.rua, g.lado), x0 = c - g.w / 2, x1 = c + g.w / 2, z0 = -FRENTE - g.d, z1 = -FRENTE })
	end
	do
		local zc = FAVELA_Z - FavelaModelo.ENTRADA_Z
		areaFavela = { giro = RuasModelo.giro(MORRO), x0 = -FavelaModelo.RUA_X - 142, x1 = -FavelaModelo.RUA_X + 142, z0 = zc - 154, z1 = zc + 102 }
		table.insert(areas, areaFavela :: Area)
	end
	do
		local c, l = HospitalModelo.LADO * HospitalModelo.CENTRO, HospitalModelo.LARGURA / 2
		table.insert(areas, { giro = giroLado(HospitalModelo.RUA, HospitalModelo.LADO), x0 = c - l, x1 = c + l, z0 = -FRENTE - HospitalModelo.FUNDO, z1 = -FRENTE })
	end
	for _, t in { { rua = FABRICA, lugares = FabricaModelo.LUGARES }, { rua = ESCOLA, lugares = AvenidaModelo.LUGARES }, { rua = QUARTEL, lugares = VilaModelo.LUGARES }, { rua = MERCADO, lugares = CentroModelo.LUGARES }, { rua = MERCADO, lugares = SupermercadoModelo.LUGARES }, { rua = MERCADO, lugares = ParqueModelo.LUGARES } } do
		local rua = t.rua
		for _, g in t.lugares do
			local c, l = g.lado * g.centro, g.largura / 2
			table.insert(areas, { giro = giroLado(rua, g.lado), x0 = c - l, x1 = c + l, z0 = -FRENTE - g.fundo, z1 = -FRENTE })
		end
	end
	table.insert(areas, { giro = RuasModelo.giro(6), x0 = -QuartelModelo.X - 8, x1 = QuartelModelo.X + 3, z0 = QuartelModelo.Z - 14, z1 = QuartelModelo.Z + QuartelModelo.FUNDO + 3 })
	areaRio = { giro = RuasModelo.giro(RioModelo.RUA), x0 = -RioModelo.FIM, x1 = RioModelo.FIM, z0 = RioModelo.Z0 - 13, z1 = 1100 }
	table.insert(areas, areaRio :: Area) -- o rio, a outra margem e o que fica atrás dela
	-- ruas menores, becos e vielas: por último, no que sobrou
	local cheio: { Area } = {}
	for _, l in { areas, lotados } do for _, a in l do table.insert(cheio, a) end end
	for i = 1, 6 do local g = RuasModelo.giro(i); table.insert(cheio, { giro = g, x0 = -15.2, x1 = 15.2, z0 = 130, z1 = 680 }); table.insert(cheio, { giro = g, x0 = -82, x1 = 82, z0 = 0, z1 = 141.4 }) end
	travessas = TravessasModelo.montar({
		cabe = function(giro, x0, z0, x1, z1)
			local q: Area = { giro = giro, x0 = x0, z0 = z0, x1 = x1, z1 = z1 }
			return not cruzaAlguma(q, cheio)
		end,
		marca = function(giro, x0, z0, x1, z1)
			local q: Area = { giro = giro, x0 = x0 + 0.05, z0 = z0 + 0.05, x1 = x1 - 0.05, z1 = z1 - 0.05 }
			table.insert(cheio, q); table.insert(areas, q)
		end,
	})
	local novas: { Area } = {}
	fazerQuadras(function(giro, x0, z0, x1, z1)
		local q: Area = { giro = giro, x0 = x0, z0 = z0, x1 = x1, z1 = z1 }
		return not cruzaAlguma(q, cheio) and not cruzaAlguma(q, novas)
	end, function(giro, x0, z0, x1, z1) table.insert(novas, { giro = giro, x0 = x0, z0 = z0, x1 = x1, z1 = z1 }) end)
	for _, Q in quadras do -- o que ficou de verdade: casa com a terra da frente; horta
		for _, l in Q.lotes do
			local a: Area = { giro = Q.giro, x0 = l.x0 - 0.4, x1 = l.x1 + 0.4, z0 = l.z0 - (if l.frente == "S" then TERRA_L - 1 else 0.4), z1 = l.z1 + (if l.frente == "N" then TERRA_L - 1 else 0.4) }
			table.insert(cheio, a); table.insert(areas, a)
		end
		for _, h in Q.hortas do
			local a: Area = { giro = Q.giro, x0 = h[1] - 8.6, x1 = h[1] + 8.6, z0 = h[2] - 8, z1 = h[2] + 8 }
			table.insert(cheio, a); table.insert(areas, a)
		end
	end
	taparVaos(cheio)
	plantar(cheio)
	lados = L
	return L
end

-- `p` cai (ou fica a `m` studs) em alguma construção das ruas prontas?
-- as áreas ficam separadas em quadrados de GRADE studs, para não olhar todas a cada conta
local GRADE, FOLGA = 64, 10
local grade: { [number]: { Area } }? = nil
local function chave(i: number, j: number): number return (i + 200) * 1000 + j + 200 end
local function perto(p: Vector3, m: number): { Area }
	planejar()
	if m > FOLGA then return areas end
	local g = grade
	if not g then
		local novo: { [number]: { Area } } = {}
		for _, a in areas do
			local c, s = math.abs(math.cos(a.giro)), math.abs(math.sin(a.giro))
			local w, d = (a.x1 - a.x0) / 2 + FOLGA, (a.z1 - a.z0) / 2 + FOLGA
			local q, ex, ez = girar(a.giro, (a.x0 + a.x1) / 2, 0, (a.z0 + a.z1) / 2), w * c + d * s, w * s + d * c
			for i = math.floor((q.X - ex) / GRADE), math.floor((q.X + ex) / GRADE) do
				for j = math.floor((q.Z - ez) / GRADE), math.floor((q.Z + ez) / GRADE) do
					local k = chave(i, j)
					local l = novo[k]
					if l then table.insert(l, a) else novo[k] = { a } end
				end
			end
		end
		grade = novo
		g = novo
	end
	return (g :: any)[chave(math.floor(p.X / GRADE), math.floor(p.Z / GRADE))] or {}
end

-- planejar demora alguns segundos: o cliente define `respirar` (espera um quadro de vez em quando) e só usa depois do pronto
function BairrosModelo.preparar(respirar: () -> ())
	respira = respirar
	BlocosModelo.respirar, FabricaModelo.respirar = respirar, respirar
	planejar()
	respira, BlocosModelo.respirar, FabricaModelo.respirar = nil, nil, nil
end
function BairrosModelo.pronto(): boolean return lados ~= nil end

function BairrosModelo.dentro(p: Vector3, m: number): boolean
	for _, a in perto(p, m) do
		local c, s = math.cos(a.giro), math.sin(a.giro)
		local x, z = p.X * c - p.Z * s, p.X * s + p.Z * c
		if x > a.x0 - m and x < a.x1 + m and z > a.z0 - m and z < a.z1 + m then return true end
	end
	return false
end

-- por onde os ratos correm nas vielas: de um buraco ao outro
function BairrosModelo.tocas(): { { Vector3 } }
	planejar()
	local L: { { Vector3 } } = {}
	for _, Q in blocos do for n, a in Q.blocos do
		if not BlocosModelo.temToca(a, n) then continue end
		local p, q = BlocosModelo.toca(a)
		table.insert(L, { girar(a.giro, p.X, p.Y, p.Z), girar(a.giro, q.X, q.Y, q.Z) })
	end end
	return L
end

function BairrosModelo.montar(): { Trecho }
	local lista: { Trecho } = {}
	for n, l in planejar() do
		local mod: CidadeModelo.Modelo = { solido = {}, visual = {}, escadas = {}, loot = {}, movel = {}, abrir = {}, carros = {} }
		CidadeModelo.montarLotes(mod, l.lotes)
		local r = sorteador(400 + n * 53)
		local nomes = if l.rua == MORRO then BOTECOS elseif l.rua == HOSPITAL then SAUDE elseif l.rua == FABRICA then OFICINAS elseif l.rua == ESCOLA then ESCOLARES elseif l.rua == QUARTEL then MILITARES else LOJAS
		local k = math.floor(r(0, #nomes - 0.01))
		for _, L in l.lotes do
			if L.tipo ~= "loja" and L.tipo ~= "galpao" then continue end
			k += 1
			local galpao = L.tipo == "galpao"
			local nome = if galpao then GALPOES[k % #GALPOES + 1] else nomes[k % #nomes + 1]
			local w = L.x1 - L.x0
			if galpao then -- pintado na parede, numa faixa escura
				local g = math.min(0.4, (w - 5) / Letras.largura(nome))
				local lw = Letras.largura(nome) * g + 1.6
				table.insert(mod.visual, { o = Vector3.new((L.x0 + L.x1 - lw) / 2, 11.05, L.z1), s = Vector3.new(lw, 2.6, 0.12), c = ({ hex("#3a4a5c"), hex("#6e2e24"), hex("#3f5a40") })[k % 3 + 1], mat = M.Metal })
				Letras.escrever(mod.visual, nome, (L.x0 + L.x1) / 2, 12.35, L.z1 + 0.13, g, 0.08, 1, hex("#e8dfc8"))
				continue
			end
			local px = math.min(0.3, (w - 3) / Letras.largura(nome))
			table.insert(mod.visual, { o = Vector3.new(L.x0 + 1, 9.2, L.z1), s = Vector3.new(w - 2, px * 5 + 1, 0.3), c = hex("#2a2c30"), mat = M.Metal })
			Letras.escrever(mod.visual, nome, (L.x0 + L.x1) / 2, 9.7 + px * 2.5, L.z1 + 0.32, px, 0.1, 1, hex("#e8dfc8"))
		end
		table.insert(lista, { nome = `LADO {l.lado} DA {RuasModelo.RUAS[l.rua].nome} ({n})`, giro = l.giro, solido = mod.solido, visual = mod.visual, loot = mod.loot, movel = mod.movel, abrir = mod.abrir })
	end
	for _, p in travessas do table.insert(lista, { nome = p.nome, giro = p.giro, solido = p.mod.solido, visual = p.mod.visual, loot = p.loot, movel = p.mod.inclinado, luzes = p.mod.luzes, abrir = p.mod.abrir, escadas = p.mod.escadas, achados = p.achados, vagas = p.mod.vagas }) end
	for n, Q in quadras do
		local mod: CidadeModelo.Modelo = { solido = {}, visual = {}, escadas = {}, loot = {}, movel = {}, abrir = {}, carros = {} }
		CidadeModelo.montarLotes(mod, Q.lotes)
		local r = sorteador(3300 + n * 41)
		for _, t in Q.terra do -- terra batida na frente, com trilha de pneu
			table.insert(mod.visual, { o = Vector3.new(t[1], 0, t[2]), s = Vector3.new(t[3], 0.06, t[4]), c = hex("#7d6b50"), mat = M.Ground })
			for _, d in { 2.4, 5.2 } do table.insert(mod.visual, { o = Vector3.new(t[1] + 0.5, 0.06, t[2] + d), s = Vector3.new(t[3] - 1, 0.03, 0.8), c = hex("#665740"), mat = M.Ground }) end
		end
		local I = mod.movel or {}
		for _, h in Q.hortas do
			table.insert(mod.visual, { o = Vector3.new(h[1] - 8, 0, h[2] - 7.4), s = Vector3.new(16, 0.06, 14.8), c = hex("#7d6b50"), mat = M.Ground })
			for _, x in { -4, 4 } do Moveis.horta(I, CFrame.new(h[1] + x, 0, h[2] - 3.6), r); Moveis.horta(I, CFrame.new(h[1] + x, 0, h[2] + 4.4), r) end
			Moveis.bomba(I, CFrame.new(h[1], 0, h[2] + 0.4) * CFrame.Angles(0, math.pi / 2, 0))
		end
		table.insert(lista, { nome = `QUADRA {n}`, giro = Q.giro, solido = mod.solido, visual = mod.visual, loot = mod.loot, movel = I, abrir = mod.abrir })
	end
	for n, Q in blocos do
		local mod = BlocosModelo.montar(Q, 5100 + n * 97, if Q.regiao.nome == "BEIRA DO RIO" then {} else BlocosModelo.pavimentar(Q.regiao, semChao))
		table.insert(lista, { nome = Q.regiao.nome, giro = Q.regiao.giro, solido = mod.solido, visual = mod.visual, loot = {}, movel = mod.inclinado, luzes = mod.luzes })
	end
	for _, t in DrenagemModelo.montar() do table.insert(lista, { nome = t.nome, giro = t.giro, solido = t.solido, visual = t.visual, loot = t.loot }) end
	local b = VilaModelo.barreira()
	table.insert(lista, { nome = "BARREIRA", giro = RuasModelo.giro(QUARTEL), solido = b.solido, visual = b.visual, loot = { Vector3.new(-18.6, 0.1, 607) }, movel = b.inclinado, abrir = b.abrir })
	local rio = RioModelo.montar()
	table.insert(lista, { nome = "RIO TIETE", giro = RuasModelo.giro(RioModelo.RUA), solido = rio.solido, visual = rio.visual, loot = {}, movel = rio.inclinado, abrir = rio.abrir, escadas = rio.escadas, achados = rio.suprimentos, vagas = rio.vagas })
	local margem, casas = MargemModelo.montar()
	table.insert(lista, { nome = "OUTRA MARGEM", giro = RuasModelo.giro(RioModelo.RUA), solido = margem.solido, visual = margem.visual, loot = casas, movel = margem.inclinado, abrir = margem.abrir, escadas = margem.escadas, vagas = margem.vagas })
	local verde: { Moveis.Lista } = { {}, {}, {}, {}, {}, {} } -- um modelo por fatia do mapa
	local r = sorteador(777)
	for _, p in plantas do
		local I = verde[math.floor(math.atan2(p.p.X, p.p.Z) / (math.pi / 3)) % 6 + 1]
		local q = CFrame.new(p.p) * CFrame.Angles(0, r(0, 2 * math.pi), 0)
		if p.arvore then PlantasModelo.arvore(I, q, p.tipo, p.e, r) elseif p.tipo == "arbusto" then PlantasModelo.arbusto(I, q, p.e, r) else PlantasModelo.grama(I, q, p.tipo, p.e, r) end
	end
	for k, I in verde do table.insert(lista, { nome = `VERDE {k}`, giro = 0, solido = {}, visual = {}, loot = {}, movel = I }) end
	for _, p in FechoModelo.montar() do table.insert(lista, { nome = p.nome, giro = p.giro, solido = p.mod.solido, visual = p.mod.visual, loot = {}, movel = p.mod.inclinado, abrir = p.mod.abrir }) end
	return lista
end

return BairrosModelo
