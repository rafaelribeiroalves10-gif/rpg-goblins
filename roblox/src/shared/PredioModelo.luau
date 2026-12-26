--!strict
-- Prédios abandonados e a farmácia, em blocos (1 unidade = 1 stud; origem no chão, no meio; frente = +Z).
--   p5  "Residencial Ipê": 5 andares de reboco bege, térreo com 2 lojas de porta de enrolar pichada (uma meio
--        aberta), sacadas com grade na frente, trepadeira subindo pela quina, caixa d'água e antenas no telhado.
--   p10 "Edifício comercial": 10 andares de concreto cinza com faixas, janelas em fita (muitas quebradas), um canto
--        queimado com fuligem saindo das janelas, escada de incêndio de ferro na lateral, casa de máquinas no telhado.
--   p15 "Torre residencial": 15 andares de tijolo com pilares de concreto, sacadas alternadas, o topo desabado de
--        um lado (lajes à mostra, ferragem enferrujada para cima) e o entulho do desabamento na base.
--   farmacia: térreo para entrar (porta aberta, vitrine com um vidro quebrado), letreiro FARMÁCIA em pixels com cruz
--        verde, toldo listrado, gôndolas com caixinhas, uma gôndola tombada, balcão com caixa registradora, prateleira
--        de remédios no fundo e coisas espalhadas no chão. `loot` = onde nascem os remédios lá dentro.
--   No comercial dá para subir pela escada de mão ao lado da escada de incêndio até o telhado (tem loot lá em cima).
-- Cada modelo devolve `solido` (paredes, lajes, entulho grande: colidem), `visual` (enfeites: não colidem),
-- `escadas` (escada de mão) e `loot` (onde nascem itens).
local Types = require(script.Parent.Types)
local Moveis = require(script.Parent.MoveisModelo)
local Portas = require(script.Parent.PortasModelo)
local RuinaModelo = require(script.Parent.RuinaModelo)
local BairrosModelo = require(script.Parent.BairrosModelo)
local EscolaModelo = require(script.Parent.EscolaModelo)
local CidadeModelo = require(script.Parent.CidadeModelo)
local FavelaModelo = require(script.Parent.FavelaModelo)
local EstradaModelo = require(script.Parent.EstradaModelo)
local ViadutoModelo = require(script.Parent.ViadutoModelo)
local CarroModelo = require(script.Parent.CarroModelo)
local Config = require(script.Parent.Config)

type Caixa = Types.Caixa
export type Modelo = {
	solido: { Caixa },
	visual: { Caixa },
	escadas: { Caixa }, -- escada de mão (TrussPart no jogo: dá para subir)
	loot: { Vector3 }, movel: Moveis.Lista?, abrir: Moveis.Abres?, -- onde nascem itens (lá dentro ou no telhado)
	cunhas: { Types.Cunha }?, -- rampas (WedgePart), só a favela usa
	carros: { CarroModelo.Vaga }?, -- carros abandonados (estrada e elevado), em coordenadas do modelo
}

local PredioModelo = {}

local hex = Color3.fromHex
local M = Enum.Material

-- tamanho de cada um (largura em X, fundo em Z, altura) — usado também para não nascer nada dentro
PredioModelo.TIPOS = {
	p5 = { nome = "Residencial (5 andares)", w = 28, d = 22, andares = 5 },
	p10 = { nome = "Comercial (10 andares)", w = 32, d = 26, andares = 10 },
	p15 = { nome = "Torre (15 andares)", w = 36, d = 28, andares = 15 },
	farmacia = { nome = "Farmácia", w = 30, d = 22, andares = 1 },
	-- ruínas grandes para entrar (Shared/RuinaModelo); cx/cz = deslocamento do meio da área (entulho de um lado só)
	hotel = { nome = "Hotel desabado", w = 114, d = 56, andares = 8, cx = 19.5, cz = 4 },
	torre = { nome = "Torre tombada", w = 188, d = 42, andares = 10, cx = -2.5, cz = -4 },
	shopping = { nome = "Shopping desabado", w = 126, d = 107, andares = 3, cx = 2, cz = 16 },
	favela = { nome = "Favela do morro", w = 284, d = 256, andares = 7, cx = 0, cz = -26 }, -- Shared/FavelaModelo
	estrada = { nome = "Rodovia BR 101", w = 1020, d = 135, andares = 1, cx = 510, cz = 0 }, -- Shared/EstradaModelo
	viaduto = { nome = "Elevado", w = 20, d = 430, andares = 1, cx = 0, cz = -75 }, -- Shared/ViadutoModelo (só a rua: os lotes do lado ficam)
} :: { [string]: { nome: string, w: number, d: number, andares: number, cx: number?, cz: number? } }

PredioModelo.ANDAR = 9 -- studs por andar

-- onde ficam no mapa (giro 0: frente virada para +Z, para o lado do nascimento)
type Lugar = { tipo: string, pos: Vector3 }
local LUGARES_CIDADE: { Lugar } = {
	{ tipo = "farmacia", pos = Vector3.new(0, 0, -79.5) }, -- cabe entre as calçadas das ruas z = -105 e -55
	{ tipo = "p5", pos = Vector3.new(-62, 0, -132) },
	{ tipo = "p10", pos = Vector3.new(0, 0, -140) },
	{ tipo = "p15", pos = Vector3.new(66, 0, -136) },
	{ tipo = "hotel", pos = Vector3.new(210, 0, -150) },
	{ tipo = "torre", pos = Vector3.new(181, 0, -25) }, -- caiu atravessada na rua de x = 130
	{ tipo = "shopping", pos = Vector3.new(-215, 0, -187.5) }, -- o estacionamento dá na rua dos prédios
	{ tipo = "favela", pos = Vector3.new(0, 0, 330) }, -- o morro ao norte; a rua de subida continua a rua x = 35
	{ tipo = "estrada", pos = Vector3.new(340, 0, -55) }, -- a rodovia continua a avenida z = -55 para o leste
	{ tipo = "viaduto", pos = Vector3.new(-130, 0, 0) }, -- o elevado em cima da rua x = -130
}
-- no mapa da escola nenhum deles está de pé (ainda)
PredioModelo.LUGARES = (if Config.MAPA_ESTILO == "escola" then {} else LUGARES_CIDADE) :: { Lugar }

-- `p` cai dentro (ou a `margem` studs) de algum prédio?
function PredioModelo.dentro(p: Vector3, margem: number?): boolean
	local m = margem or 0
	for _, l in PredioModelo.LUGARES do
		local t = PredioModelo.TIPOS[l.tipo]
		local cx, cz = l.pos.X + (t.cx or 0), l.pos.Z + (t.cz or 0)
		if math.abs(p.X - cx) < t.w / 2 + m and math.abs(p.Z - cz) < t.d / 2 + m then return true end
	end
	if Config.MAPA_ESTILO == "escola" then return EscolaModelo.dentro(p, m) or BairrosModelo.dentro(p, m) end
	return CidadeModelo.ocupado(PredioModelo.cidade(), p, m) -- casas, lojas e predinhos dos quarteirões
end

-- a planta da cidade (ruas e quarteirões em volta), deixando livre o que já tem lugar: os prédios grandes, as
-- viaturas e a metralhadora no chão (calculada uma vez só)
local planta: CidadeModelo.Planta? = nil
function PredioModelo.cidade(): CidadeModelo.Planta
	local pl = planta
	if pl then return pl end
	local reservas: { CidadeModelo.Ret } = {}
	for _, l in PredioModelo.LUGARES do
		local t = PredioModelo.TIPOS[l.tipo]
		local cx, cz = l.pos.X + (t.cx or 0), l.pos.Z + (t.cz or 0)
		table.insert(reservas, { x0 = cx - t.w / 2, z0 = cz - t.d / 2, x1 = cx + t.w / 2, z1 = cz + t.d / 2 })
	end
	for _, v in Config.VIATURAS_NO_MAPA do
		table.insert(reservas, { x0 = v.pos.X - 12, z0 = v.pos.Z - 12, x1 = v.pos.X + 12, z1 = v.pos.Z + 12 })
	end
	local mp: Vector3 = Config.METRALHADORA_POS
	table.insert(reservas, { x0 = mp.X - 4, z0 = mp.Z - 4, x1 = mp.X + 4, z1 = mp.Z + 4 })
	local nova = CidadeModelo.planta(reservas)
	planta = nova
	return nova
end

-- sorteio que dá sempre o mesmo prédio (não depende de Random, para a galeria gerar igual)
local function sorteador(semente: number): (number?, number?) -> number
	local s = semente
	return function(a: number?, b: number?): number
		s = (s * 1103515245 + 12345) % 2147483648
		local r = s / 2147483648
		if a and b then return a + (b - a) * r end
		return r
	end
end

local function novo(): (Modelo, (number, number, number, number, number, number, Color3, Enum.Material?) -> (), (number, number, number, number, number, number, Color3, Enum.Material?) -> ())
	local mod: Modelo = { solido = {}, visual = {}, escadas = {}, loot = {} }
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	return mod, B, S
end

type Opcoes = {
	semente: number,
	parede: Color3,
	paredeMat: Enum.Material,
	faixa: Color3,
	moldura: Color3,
	vidro: Color3,
	quebradas: number, -- chance de janela quebrada
	tabuas: number, -- chance de janela tapada com tábuas
	janela: number, -- largura da janela
	passo: number, -- distância entre janelas
	sacadas: boolean,
	desaba: boolean, -- topo desabado do lado direito
}

-- prédio genérico: corpo, faixas de laje, janelas nos 4 lados, telhado com mureta; o resto cada tipo enfeita
local function corpo(w: number, d: number, andares: number, o: Opcoes): (Modelo, (number, number, number, number, number, number, Color3, Enum.Material?) -> (), (number, number, number, number, number, number, Color3, Enum.Material?) -> (), (number, number, number, number) -> number)
	local mod, B, S = novo()
	local r = sorteador(o.semente)
	local h = PredioModelo.ANDAR
	local H = andares * h
	local escuro, tabua = hex("#141414"), hex("#7a5a3a")
	-- até onde cada coluna de janelas vai (o lado direito desabado perde os 2 últimos andares, em degraus)
	local function topo(x: number): number
		if not o.desaba then return H end
		if x > w * 0.1 then return H - 2 * h end
		if x > -w * 0.15 then return H - h end
		return H
	end
	-- corpo (colide): inteiro, ou em 3 pedaços quando o topo desaba
	if o.desaba then
		S(-w / 2, 0, -d / 2, w, H - 2 * h, d, o.parede, o.paredeMat)
		S(-w / 2, H - 2 * h, -d / 2, w * 0.6, h, d, o.parede, o.paredeMat)
		S(-w / 2, H - h, -d / 2, w * 0.35, h, d, o.parede, o.paredeMat)
	else
		S(-w / 2, 0, -d / 2, w, H, d, o.parede, o.paredeMat)
	end
	-- faixas das lajes (anel em volta do corpo, um pouco para fora)
	for i = 1, andares do
		-- no topo desabado a faixa só vai até onde o corpo ainda existe
		local larg = if o.desaba and i == andares then w * 0.35 elseif o.desaba and i == andares - 1 then w * 0.6 else w
		local sobra = if larg < w then 0 else 0.3
		B(-w / 2 - 0.3, i * h - 0.5, -d / 2 - 0.3, larg + 0.3 + sobra, 0.8, d + 0.6, o.faixa, M.Concrete)
	end
	-- uma janela: vidro, quebrada (buraco escuro com caco) ou com tábuas; sempre com peitoril
	local function janela(cx: number, y: number, face: string)
		local jw, jh = o.janela, 4.6
		local t = r()
		local cor, mat = o.vidro, M.Glass
		if t < o.quebradas then
			cor, mat = escuro, M.SmoothPlastic
		end
		local function caixa(a: number, bb: number, c: number, e: number, f: number, g: number, cc: Color3, mm: Enum.Material?)
			-- a,c = posição ao longo da face; e,g = tamanho ao longo da face/para fora
			if face == "frente" then B(cx + a, y + bb, d / 2 + c, e, f, g, cc, mm)
			elseif face == "tras" then B(cx + a, y + bb, -d / 2 - c - g, e, f, g, cc, mm)
			elseif face == "dir" then B(w / 2 + c, y + bb, cx + a, g, f, e, cc, mm)
			else B(-w / 2 - c - g, y + bb, cx + a, g, f, e, cc, mm) end
		end
		caixa(-jw / 2, 0, -0.1, jw, jh, 0.25, cor, mat)
		caixa(-jw / 2 - 0.3, -0.4, -0.1, jw + 0.6, 0.4, 0.7, o.moldura, M.Concrete) -- peitoril
		caixa(-jw / 2 - 0.3, jh, -0.1, jw + 0.6, 0.3, 0.35, o.moldura, M.Concrete) -- verga
		if t < o.quebradas and r() < 0.5 then
			caixa(-jw / 2, 0, 0, jw * 0.35, jh * 0.4, 0.27, o.vidro, M.Glass) -- caco que sobrou no canto
		elseif t >= o.quebradas and t < o.quebradas + o.tabuas then
			for k = 0, 2 do caixa(-jw / 2 - 0.2, 0.6 + k * 1.4, 0.05, jw + 0.4, 0.8, 0.2, tabua:Lerp(escuro, k * 0.12), M.WoodPlanks) end
		end
	end
	-- janelas dos andares 1..N (o térreo cada tipo faz o seu)
	local function fileira(len: number, face: string)
		local n = math.max(1, math.floor((len - 3) / o.passo))
		for k = 0, n - 1 do
			local cx = (k - (n - 1) / 2) * o.passo
			for i = 1, andares - 1 do
				local y = i * h + 2
				local xw = if face == "frente" then cx elseif face == "tras" then cx else 0
				local lim = if face == "dir" then topo(w / 2) elseif face == "esq" then topo(-w / 2) else topo(xw)
				if y + 5 < lim then janela(cx, y, face) end
			end
		end
	end
	fileira(w, "frente"); fileira(w, "tras"); fileira(d, "dir"); fileira(d, "esq")
	-- mureta do telhado (onde ainda tem telhado)
	if not o.desaba then
		S(-w / 2, H, -d / 2, w, 1.4, 0.6, o.faixa, M.Concrete); S(-w / 2, H, d / 2 - 0.6, w, 1.4, 0.6, o.faixa, M.Concrete)
		S(-w / 2, H, -d / 2, 0.6, 1.4, d, o.faixa, M.Concrete); S(w / 2 - 0.6, H, -d / 2, 0.6, 1.4, d, o.faixa, M.Concrete)
	end
	return mod, B, S, function(a, b, _c, _d) return r(a, b) end
end

-- térreo de entrada: porta de vidro recuada, marquise, degraus e número
local function entrada(B: (number, number, number, number, number, number, Color3, Enum.Material?) -> (), S: (number, number, number, number, number, number, Color3, Enum.Material?) -> (), d: number, x: number, cor: Color3)
	B(x - 3.5, 0, d / 2 - 0.05, 7, 7.5, 0.2, hex("#1c1d1f")) -- vão escuro
	B(x - 3, 0.4, d / 2 + 0.1, 2.8, 6.6, 0.15, hex("#4d5c63"), M.Glass); B(x + 0.2, 0.4, d / 2 + 0.1, 2.8, 6.6, 0.15, hex("#141414")) -- uma folha quebrada
	B(x - 3.7, 0, d / 2, 0.5, 7.7, 0.4, hex("#3a3d41"), M.Metal); B(x + 3.2, 0, d / 2, 0.5, 7.7, 0.4, hex("#3a3d41"), M.Metal)
	B(x - 3.7, 7.5, d / 2, 7.4, 0.4, 0.4, hex("#3a3d41"), M.Metal)
	S(x - 6, 8, d / 2, 12, 0.6, 3.5, cor, M.Concrete) -- marquise
	B(x - 5, 0, d / 2, 10, 0.4, 2.2, hex("#8d8a82"), M.Concrete); B(x - 4, 0.4, d / 2, 8, 0.3, 1, hex("#9a978f"), M.Concrete) -- degraus
end

-- trinca escura em degraus subindo pela parede da frente
local function trinca(B: (number, number, number, number, number, number, Color3, Enum.Material?) -> (), r: (number, number, number, number) -> number, d: number, x0: number, y0: number, n: number)
	local x, y = x0, y0
	for _ = 1, n do
		local dx = r(-0.6, 0.6, 0, 0)
		B(x, y, d / 2 + 0.01, 0.18, 1.2, 0.05, hex("#2a2622"))
		x += dx
		y += 1.1
	end
end

function PredioModelo.p5(): Modelo
	local t = PredioModelo.TIPOS.p5
	local w, d, n = t.w, t.d, t.andares
	local bege, faixa = hex("#c4ad86"), hex("#9e8a68")
	local mod, B, S, r = corpo(w, d, n, {
		semente = 5, parede = bege, paredeMat = M.Concrete, faixa = faixa, moldura = hex("#d8c9a8"),
		vidro = hex("#56666d"), quebradas = 0.35, tabuas = 0.15, janela = 3.6, passo = 6, sacadas = true, desaba = false,
	})
	local h = PredioModelo.ANDAR
	-- térreo: duas lojas com porta de enrolar (uma meio aberta) e a entrada do prédio no meio
	for _, lado in { -1, 1 } do
		local x = lado * 8.5 - 4
		B(x, 0, d / 2 - 0.05, 8, 7, 0.3, hex("#6e7276"), M.CorrodedMetal) -- porta de enrolar
		for k = 0, 9 do B(x, 0.35 + k * 0.7, d / 2 + 0.2, 8, 0.12, 0.1, hex("#55595d"), M.Metal) end -- gomos
		B(x - 0.3, 7, d / 2, 8.6, 0.6, 0.6, hex("#4a4d51"), M.Metal) -- caixa do rolo
		if lado == 1 then B(x, 0, d / 2 + 0.25, 8, 2.4, 0.08, hex("#0e0e0e")) end -- meio aberta: escuro embaixo
		B(x - 0.5, 7.6, d / 2, 9, 0.9, 0.3, if lado == 1 then hex("#8a2a20") else hex("#2f5f8a")) -- letreiro desbotado
	end
	-- pichações na porta de enrolar
	B(-11, 2, d / 2 + 0.31, 3, 0.6, 0.05, hex("#c23a2e")); B(-10.4, 2.6, d / 2 + 0.31, 0.6, 1.6, 0.05, hex("#c23a2e"))
	B(-8, 3.2, d / 2 + 0.31, 2.2, 0.5, 0.05, hex("#e0c23a")); B(6, 1.6, d / 2 + 0.31, 3.4, 0.5, 0.05, hex("#3ab05a"))
	B(6.6, 2.1, d / 2 + 0.31, 0.5, 1.4, 0.05, hex("#3ab05a")); B(8.2, 2.1, d / 2 + 0.31, 0.5, 1.4, 0.05, hex("#3ab05a"))
	entrada(B, S, d, 0, faixa)
	-- sacadas na frente: laje, grade e às vezes roupa esquecida
	for i = 1, n - 1 do
		for _, x in { -9, 9 } do
			local y = i * h
			S(x - 3, y, d / 2, 6, 0.5, 2.4, faixa, M.Concrete)
			B(x - 3, y + 2.6, d / 2 + 2.2, 6, 0.2, 0.2, hex("#2f3236"), M.Metal) -- corrimão
			for k = 0, 6 do B(x - 3 + k * 0.95, y + 0.5, d / 2 + 2.25, 0.12, 2.1, 0.12, hex("#2f3236"), M.Metal) end
			B(x - 3, y + 0.5, d / 2, 0.15, 2.2, 2.4, hex("#2f3236"), M.Metal); B(x + 2.85, y + 0.5, d / 2, 0.15, 2.2, 2.4, hex("#2f3236"), M.Metal)
			if r(0, 1, 0, 0) < 0.35 then B(x - 1, y + 1.2, d / 2 + 2.35, 1.6, 1.4, 0.08, hex("#a3473a"), M.Fabric) end -- pano pendurado
			if r(0, 1, 0, 0) < 0.3 then B(x + 1, y + 0.5, d / 2 + 0.4, 1.2, 1.4, 1, hex("#8a8e93"), M.Metal) end -- ar-condicionado
		end
	end
	-- trepadeira subindo pela quina esquerda da frente
	local verdes = { hex("#4f6b35"), hex("#5d7a3a"), hex("#3e5a2b") }
	for k = 0, 22 do
		local y = k * 1.6
		local larg = 2.5 + math.sin(k * 0.7) * 1.2
		B(-w / 2 - 0.15, y, d / 2 - larg, 0.3, 1.8, larg, verdes[k % 3 + 1], M.Grass)
		B(-w / 2 + 0.2, y, d / 2 + 0.02, larg * 0.8, 1.8, 0.3, verdes[(k + 1) % 3 + 1], M.Grass)
	end
	trinca(B, r, d, 3, 10, 9)
	-- telhado: caixa d'água azul sobre a casa de máquinas, antenas e varal
	local H = n * h
	S(-5, H, -6, 9, 4, 8, faixa, M.Concrete)
	S(-4.5, H + 4, -5.5, 8, 4.5, 7, hex("#3e6f9a"), M.Plastic)
	B(-4.6, H + 8.5, -5.6, 8.2, 0.4, 7.2, hex("#2f5578"), M.Plastic)
	for _, x in { 6, 9 } do
		B(x, H, 3, 0.25, 7, 0.25, hex("#7d7f82"), M.Metal)
		for k = 0, 2 do B(x - 1.2 + k * 0.1, H + 4 + k * 1, 3, 2.4 - k * 0.3, 0.12, 0.12, hex("#7d7f82"), M.Metal) end
	end
	B(-8, H + 0.2, 5, 1.6, 1.4, 1.6, hex("#8a8e93"), M.Metal) -- exaustor
	return mod
end

function PredioModelo.p10(): Modelo
	local t = PredioModelo.TIPOS.p10
	local w, d, n = t.w, t.d, t.andares
	local cinza, faixa = hex("#8b8c88"), hex("#5f615e")
	local mod, B, S, r = corpo(w, d, n, {
		semente = 10, parede = cinza, paredeMat = M.Concrete, faixa = faixa, moldura = hex("#6e706c"),
		vidro = hex("#3f5560"), quebradas = 0.45, tabuas = 0.05, janela = 5, passo = 6, sacadas = false, desaba = false,
	})
	local h = PredioModelo.ANDAR
	-- térreo: fachada de vidro (quase toda estourada) com pilares
	for k = 0, 5 do
		local x = -w / 2 + 1 + k * 5
		B(x + 0.8, 0.3, d / 2 - 0.05, 4.2, 6.5, 0.2, if k % 2 == 0 then hex("#141414") else hex("#3f5560"), if k % 2 == 0 then M.SmoothPlastic else M.Glass)
		S(x, 0, d / 2 - 0.6, 0.8, 8, 1.2, faixa, M.Concrete)
	end
	S(w / 2 - 1, 0, d / 2 - 0.6, 0.8, 8, 1.2, faixa, M.Concrete)
	B(-w / 2, 7.4, d / 2, w, 1.4, 0.6, hex("#3a3d41"), M.Metal) -- faixa do letreiro
	for k = 0, 5 do B(-9 + k * 3.2, 7.65, d / 2 + 0.6, 2.2, 0.9, 0.06, hex("#b9b29a")) end -- letras apagadas
	-- canto queimado: fuligem subindo das janelas do lado direito (andares 4 a 7)
	for i = 4, 7 do
		for _, x in { 7.5, 13 } do
			local y = i * h + 2
			B(x - 3, y + 4.6, d / 2 + 0.02, 6, 4 - (i - 4) * 0.5, 0.05, hex("#1e1c1a"))
			B(x - 2, y + 8, d / 2 + 0.02, 4, 1.5, 0.05, hex("#2e2b28"))
		end
	end
	-- escada de incêndio na lateral direita: patamar em cada andar, guarda-corpo e degraus em ziguezague
	local ferro, ferroEsc = hex("#4a3a2e"), hex("#33281f")
	for i = 1, n - 1 do
		local y = i * h
		S(w / 2, y - 0.3, -6, 3, 0.3, 12, ferro, M.DiamondPlate)
		B(w / 2 + 2.85, y, -6, 0.15, 2.8, 12, ferroEsc, M.Metal); B(w / 2 + 2.85, y + 1.3, -6, 0.15, 0.15, 12, ferro, M.Metal)
		local sobe = if i % 2 == 0 then 1 else -1
		for k = 0, 8 do
			local z = sobe * (-4.5 + k * 1.1)
			B(w / 2 + 0.3, y + k * 1, z - 0.5, 2.4, 0.2, 1, ferro, M.DiamondPlate)
		end
	end
	-- escada de mão encostada na parede, do chão ao telhado (a de incêndio é só enfeite; esta dá para subir)
	local H = n * h
	table.insert(mod.escadas, { o = Vector3.new(w / 2 + 0.2, 0, -8.4), s = Vector3.new(2, H + 2, 2), c = ferro, mat = M.Metal })
	mod.loot = { Vector3.new(6, H, -8), Vector3.new(-12, H, 8), Vector3.new(10, H, 8) } -- quem sobe acha coisa
	-- telhado: casa de máquinas, antena grande e placas
	S(-8, H, -4, 12, 5, 9, faixa, M.Concrete)
	B(-3.5, H + 5, 0, 0.4, 16, 0.4, hex("#9aa0a6"), M.Metal)
	for k = 0, 3 do B(-4.5, H + 9 + k * 2, 0, 2.4, 0.15, 0.15, hex("#9aa0a6"), M.Metal) end
	B(-3.6, H + 21, -0.1, 0.6, 0.6, 0.6, hex("#c23a2e"), M.Neon) -- luz de aviso (ainda funciona)
	for k = 0, 2 do B(6 + k * 3, H, 4, 2.4, 1.6, 2.4, hex("#8a8e93"), M.Metal) end -- condensadoras
	trinca(B, r, d, -10, 20, 14)
	return mod
end

function PredioModelo.p15(): Modelo
	local t = PredioModelo.TIPOS.p15
	local w, d, n = t.w, t.d, t.andares
	local tijolo, concreto = hex("#8a4a36"), hex("#a8a49c")
	local mod, B, S, r = corpo(w, d, n, {
		semente = 15, parede = tijolo, paredeMat = M.Brick, faixa = concreto, moldura = concreto,
		vidro = hex("#4a5a62"), quebradas = 0.3, tabuas = 0.12, janela = 3.6, passo = 6.5, sacadas = true, desaba = true,
	})
	local h = PredioModelo.ANDAR
	local H = n * h
	-- pilares de concreto nas quinas
	for _, x in { -w / 2 - 0.4, w / 2 - 0.8 } do
		local alto = if x > 0 then H - 2 * h else H
		B(x, 0, d / 2 - 0.8, 1.2, alto, 1.2, concreto, M.Concrete)
		B(x, 0, -d / 2 - 0.4, 1.2, alto, 1.2, concreto, M.Concrete)
	end
	entrada(B, S, d, -8, concreto)
	-- térreo: grade de ferro na frente e guarita
	for k = 0, 9 do B(-2 + k * 1.6, 0, d / 2 + 4, 0.15, 3, 0.15, hex("#2f3236"), M.Metal) end
	B(-2, 2.8, d / 2 + 4, 16, 0.2, 0.2, hex("#2f3236"), M.Metal)
	S(10, 0, d / 2 - 0.5, 5, 7, 4.5, concreto, M.Concrete); B(10.5, 3, d / 2 + 4, 4, 2.4, 0.1, hex("#3f5560"), M.Glass)
	-- sacadas alternadas (lado esquerdo nos andares pares, direito nos ímpares)
	for i = 1, n - 1 do
		local x = if i % 2 == 0 then -10 else 6
		local y = i * h
		if y + 9 < (if x > 0 then H - 2 * h else H) then
			S(x - 3.5, y, d / 2, 7, 0.6, 2.6, concreto, M.Concrete)
			B(x - 3.5, y + 0.6, d / 2 + 2.3, 7, 2.2, 0.3, concreto, M.Concrete) -- mureta cheia
			if r(0, 1, 0, 0) < 0.4 then B(x - 2, y + 0.6, d / 2 + 0.6, 1.6, 1.6, 1.2, hex("#3e5a2b"), M.Grass) end -- vaso que cresceu
		end
	end
	-- desabamento: lajes à mostra, ferragem para cima e o entulho embaixo
	local laje = hex("#9a968e")
	S(w * 0.1, H - 2 * h, -d / 2, w * 0.4, 0.8, d * 0.7, laje, M.Concrete) -- laje que ficou pendurada
	S(-w * 0.15, H - h, -d / 2, w * 0.25, 0.8, d * 0.5, laje, M.Concrete)
	local ferrugem = hex("#6e4a32")
	for k = 0, 11 do
		local x = w * 0.1 + k * 1.2
		B(x, H - 2 * h + 0.8, -d / 2 + 1 + (k % 3) * 2.5, 0.15, r(1.5, 4, 0, 0), 0.15, ferrugem, M.CorrodedMetal)
	end
	for k = 0, 6 do
		local x = -w * 0.15 + k * 1.1
		B(x, H - h + 0.8, -d / 2 + 1 + (k % 2) * 3, 0.15, r(1.2, 3, 0, 0), 0.15, ferrugem, M.CorrodedMetal)
	end
	-- borda quebrada em degraus no alto do lado que sobrou
	for k = 0, 8 do -- pedaços de parede que sobraram, cada um de uma altura e de um fundo
		local alto = r(0.6, 7, 0, 0) * (1 - k / 10)
		local fundo = d * r(0.25, 0.7, 0, 0)
		local z0 = if k % 2 == 0 then -d / 2 else d / 2 - fundo
		B(-w * 0.15 + k * w * 0.028, H - h, z0, w * 0.028, alto, fundo, tijolo:Lerp(laje, (k % 3) * 0.15), M.Brick)
	end
	-- entulho do desabamento na base, à direita (grandes colidem)
	for k = 0, 13 do
		local s = r(1.2, 4.5, 0, 0)
		local x, z = r(w / 2 - 6, w / 2 + 10, 0, 0), r(-d / 2, d / 2 + 6, 0, 0)
		local c = if k % 3 == 0 then tijolo elseif k % 3 == 1 then laje else hex("#7d7a72")
		if s > 2.5 then S(x, 0, z, s, s * 0.6, s * 0.8, c, M.Concrete) else B(x, 0, z, s, s * 0.6, s * 0.8, c, M.Concrete) end
	end
	-- telhado do lado que sobrou: caixa d'água de concreto
	S(-w / 2 + 2, H, -d / 2 + 2, 8, 6, 7, concreto, M.Concrete)
	B(-w / 2 + 1.6, H + 6, -d / 2 + 1.6, 8.8, 0.5, 7.8, laje, M.Concrete)
	return mod
end

-- letras em pixels (3x5) para o letreiro; '´' marca o acento do Á
local FONTE: { [string]: { string } } = {
	F = { "###", "#..", "##.", "#..", "#.." },
	A = { ".#.", "#.#", "###", "#.#", "#.#" },
	R = { "##.", "#.#", "##.", "#.#", "#.#" },
	M = { "#.#", "###", "#.#", "#.#", "#.#" },
	C = { ".##", "#..", "#..", "#..", ".##" },
	I = { "###", ".#.", ".#.", ".#.", "###" },
}

function PredioModelo.farmacia(): Modelo
	local t = PredioModelo.TIPOS.farmacia
	local w, d = t.w, t.d
	local mod, B, S = novo()
	local r = sorteador(77)
	local H = 12
	local parede, verde, branco = hex("#d9d4c7"), hex("#2e7d4f"), hex("#f2ede0")
	local piso, piso2 = hex("#c9c4b6"), hex("#a8a294")
	-- piso, calçada e laje
	S(-w / 2, -0.2, -d / 2, w, 0.4, d, piso, M.Marble)
	for k = 0, 17 do -- ladrilhos encardidos
		B(r(-w / 2 + 1, w / 2 - 3), 0.2, r(-d / 2 + 1, d / 2 - 3), 2, 0.02, 2, piso2, M.Marble)
	end
	S(-w / 2 - 2, -0.2, d / 2, w + 4, 0.5, 4, hex("#8d8a82"), M.Concrete) -- calçada
	S(-w / 2, H, -d / 2, w, 0.8, d, hex("#8d8a82"), M.Concrete) -- laje
	-- paredes (fundo e lados inteiros; frente com vitrine e a porta no meio)
	S(-w / 2, 0, -d / 2, w, H, 0.8, parede, M.Concrete)
	S(-w / 2, 0, -d / 2, 0.8, H, d, parede, M.Concrete)
	S(w / 2 - 0.8, 0, -d / 2, 0.8, H, d, parede, M.Concrete)
	S(-w / 2, 8, d / 2 - 0.8, w, H - 8, 0.8, verde, M.SmoothPlastic) -- faixa do letreiro (verde)
	for _, x in { -w / 2, -3.8, 3, w / 2 - 0.8 } do S(x, 0, d / 2 - 0.8, 0.8, 8, 0.8, parede, M.Concrete) end -- pilares
	for _, lado in { -1, 1 } do
		local x0 = if lado < 0 then -w / 2 + 0.8 else 3.8
		local larg = w / 2 - 0.8 - 3.8
		S(x0, 0, d / 2 - 0.8, larg, 2, 0.8, parede, M.Concrete) -- mureta da vitrine
		if lado < 0 then
			S(x0, 2, d / 2 - 0.5, larg, 6, 0.2, hex("#7fa3b0"), M.Glass) -- vitrine inteira
			B(x0 + 2, 4, d / 2 - 0.25, 4, 0.08, 0.06, branco) -- reflexo
		else
			-- vitrine estourada: só cacos nas bordas (dá para passar) e vidro no chão
			B(x0, 2, d / 2 - 0.5, 1.4, 5.2, 0.2, hex("#7fa3b0"), M.Glass); B(x0 + larg - 1.8, 4, d / 2 - 0.5, 1.8, 4, 0.2, hex("#7fa3b0"), M.Glass)
			B(x0 + 1.4, 6.8, d / 2 - 0.5, 4, 1.2, 0.2, hex("#7fa3b0"), M.Glass)
			for k = 0, 7 do B(x0 + r(0, larg), 0.2, d / 2 + r(-2, 1.5), r(0.3, 0.8), 0.06, r(0.3, 0.7), hex("#a8cbd6"), M.Glass) end
		end
	end
	local I: Moveis.Lista, AB: Moveis.Abres = {}, {}
	mod.movel, mod.abrir = I, AB
	local function onde(px: number, py: number, pz: number, graus: number): CFrame return CFrame.new(px, py, pz) * CFrame.Angles(0, math.rad(graus), 0) end
	Portas.porta(AB, onde(-2.95, 0.2, d / 2 - 0.4, 0), 5.9, 7.7, "vidro", hex("#9aa0a6"), { dupla = true })
	-- letreiro FARMÁCIA em pixels brancos e cruz verde iluminada
	local px = 0.55
	local texto = { "F", "A", "R", "M", "A", "C", "I", "A" }
	local x = -(#texto * 4 - 1) * px / 2 - 3
	for i, letra in texto do
		local L = FONTE[letra]
		for lin = 1, 5 do
			local linha = L[lin]
			local c = 1
			while c <= 3 do
				if string.sub(linha, c, c) == "#" then
					local fim = c
					while fim < 3 and string.sub(linha, fim + 1, fim + 1) == "#" do fim += 1 end
					B(x + (c - 1) * px, 8.6 + (5 - lin) * px, d / 2 + 0.02, (fim - c + 1) * px, px, 0.15, branco, M.SmoothPlastic)
					c = fim + 1
				else
					c += 1
				end
			end
		end
		if i == 5 then B(x + 1.4 * px, 8.6 + 5.4 * px, d / 2 + 0.02, px * 1.2, px * 0.6, 0.15, branco, M.SmoothPlastic) end -- acento do Á
		x += 4 * px
	end
	local cx = w / 2 - 5
	B(cx - 1.8, 8.9, d / 2 + 0.02, 3.6, 1.2, 0.2, branco); B(cx - 0.6, 7.7, d / 2 + 0.02, 1.2, 3.6, 0.2, branco)
	B(cx - 1.5, 9.05, d / 2 + 0.1, 3, 0.9, 0.2, hex("#3bd16f"), M.Neon); B(cx - 0.45, 8, d / 2 + 0.1, 0.9, 3, 0.2, hex("#3bd16f"), M.Neon)
	-- placa de cruz na quina, para fora (vista de longe pela rua)
	B(w / 2 - 0.5, 9.5, d / 2, 0.3, 0.3, 2.2, hex("#3a3d41"), M.Metal)
	B(w / 2 - 0.65, 7.9, d / 2 + 2.2, 0.6, 3.6, 3.6, branco)
	B(w / 2 - 0.75, 9.1, d / 2 + 2.4, 0.8, 1.2, 3.2, verde, M.Neon); B(w / 2 - 0.75, 8.1, d / 2 + 3.4, 0.8, 3.2, 1.2, verde, M.Neon)
	-- toldo listrado em cima da vitrine e da porta
	for k = 0, 13 do
		local xk = -w / 2 + k * (w / 14)
		B(xk, 7.6, d / 2, w / 14, 0.3, 3, if k % 2 == 0 then verde else branco, M.Fabric)
		B(xk, 6.9, d / 2 + 2.9, w / 14, 0.7, 0.15, if k % 2 == 0 then verde else branco, M.Fabric)
	end
	-- gôndolas: base, 3 prateleiras e caixinhas coloridas dos dois lados
	local caixas = { hex("#d9584e"), hex("#3f7fb0"), hex("#e9e4d6"), hex("#e88a2a"), hex("#5ec26a"), hex("#b0882e") }
	local metal = hex("#b9bcc0")
	local function gondola(gx: number, gz: number, compr: number)
		S(gx - compr / 2, 0, gz - 0.9, compr, 5, 1.8, metal, M.Metal) -- miolo (colide)
		for _, lado in { -1, 1 } do
			for nivel = 0, 2 do
				local y = 0.8 + nivel * 1.5
				B(gx - compr / 2, y, gz + lado * 0.9 - (if lado < 0 then 0.8 else 0), compr, 0.15, 0.8, metal, M.Metal)
				local xx = gx - compr / 2 + 0.2
				while xx < gx + compr / 2 - 0.6 do
					local lw = r(0.4, 0.9)
					if r() < 0.7 then -- algumas já foram levadas
						B(xx, y + 0.15, gz + lado * 1.1 - 0.3, lw, r(0.5, 1.1), 0.6, caixas[math.floor(r(1, 6.99))])
					end
					xx += lw + 0.15
				end
			end
		end
	end
	gondola(-6, 0, 9); gondola(6, 0, 9)
	-- gôndola tombada (deitada no chão) e caixinhas espalhadas
	S(-2, 0, 4.2, 8, 1.8, 1.6, metal, M.Metal)
	for k = 0, 13 do B(r(-10, 10), 0.2, r(-2, 8), r(0.4, 0.8), r(0.3, 0.6), r(0.4, 0.7), caixas[math.floor(r(1, 6.99))]) end
	-- balcão no fundo com caixa registradora e o computador
	S(-8, 0, -d / 2 + 4, 16, 3.6, 1.6, hex("#7a5a3a"), M.WoodPlanks)
	B(-8.1, 3.6, -d / 2 + 3.9, 16.2, 0.25, 1.8, hex("#e9e4d6"), M.Marble)
	Moveis.registradora(I, onde(-5.1, 3.85, -d / 2 + 4.9, 180), AB)
	B(2, 3.85, -d / 2 + 4.2, 2, 1.6, 0.2, hex("#1e1f22")); B(2.6, 3.85, -d / 2 + 4.4, 0.8, 0.3, 0.8, hex("#1e1f22"))
	-- prateleira de remédios na parede do fundo (atrás do balcão)
	for nivel = 0, 3 do
		local y = 2 + nivel * 1.8
		B(-12, y, -d / 2 + 0.8, 24, 0.2, 1.2, hex("#7a5a3a"), M.WoodPlanks)
		local xx = -11.8
		while xx < 11.5 do
			local lw = r(0.3, 0.7)
			if r() < 0.55 then B(xx, y + 0.2, -d / 2 + 1, lw, r(0.5, 1), 0.7, caixas[math.floor(r(1, 6.99))]) end
			xx += lw + 0.1
		end
	end
	-- armário e gaveteiro de remédio, caixa de estoque, socorros na parede e uma cadeira caída
	Moveis.armarioRemedio(I, onde(w / 2 - 1.75, 0.2, -3.4, -90), AB, "farmacia"); Moveis.gaveteiro(I, onde(w / 2 - 2.1, 0.2, -d / 2 + 2, 0), AB, "Gaveteiro de remédios", "farmacia", 2.2, 4.6, 2, 5, hex("#d9dcd6"), M.Metal)
	Moveis.papelao(I, onde(-w / 2 + 2.6, 0.2, -d / 2 + 5.4, 84), AB, 2.6, 1.8, 2, "caixa_hosp", verde); Moveis.caixaSocorros(I, onde(-w / 2 + 0.8, 0.2, 1, 90), AB)
	B(9, 0, -2, 1.6, 0.4, 1.6, hex("#3a3d41"), M.Metal); B(9, 0.4, -2.2, 1.6, 1.6, 0.2, hex("#3a3d41"), M.Metal)
	-- cesto de compras vermelho largado na calçada e caixas de papelão
	B(-9, 0.3, d / 2 + 1.5, 1.6, 1, 1.1, hex("#b02a20"), M.Plastic)
	B(-13, 0.3, d / 2 + 0.6, 2.2, 1.6, 1.8, hex("#8a7553"), M.Cardboard); B(-12.6, 1.9, d / 2 + 0.9, 1.6, 1.2, 1.3, hex("#7a6648"), M.Cardboard)
	-- onde nascem os remédios lá dentro (no chão, nas gôndolas e no balcão)
	mod.loot = {
		Vector3.new(-6, 0.2, 2.4), Vector3.new(6, 0.2, -2.4), Vector3.new(0, 0.2, -1), Vector3.new(-3, 3.85, -d / 2 + 4.5),
		Vector3.new(6, 3.85, -d / 2 + 4.5), Vector3.new(11, 0.2, 5), Vector3.new(-11, 0.2, 6),
	}
	return mod
end

function PredioModelo.montar(tipo: string): Modelo
	if tipo == "p5" then return PredioModelo.p5()
	elseif tipo == "p10" then return PredioModelo.p10()
	elseif tipo == "p15" then return PredioModelo.p15()
	elseif tipo == "hotel" then return RuinaModelo.hotel()
	elseif tipo == "torre" then return RuinaModelo.torre()
	elseif tipo == "shopping" then return RuinaModelo.shopping()
	elseif tipo == "favela" then return FavelaModelo.montar()
	elseif tipo == "estrada" then return EstradaModelo.montar()
	elseif tipo == "viaduto" then return ViadutoModelo.montar()
	else return PredioModelo.farmacia() end
end

return PredioModelo
