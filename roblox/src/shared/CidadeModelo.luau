--!strict
-- Ruas e quarteirões da cidade em volta do nascimento, em blocos (1 unidade = 1 stud), no mesmo estilo dos prédios.
--   Malha de 12 ruas (6 que correm em X, 6 em Z) encaixada nos prédios que já existem: asfalto de 14 com a faixa
--   amarela no meio, buracos, rachaduras e bueiros; calçada de 3 (0,4 de altura) em volta de cada quarteirão; faixa de
--   pedestre e semáforo nos cruzamentos do centro; placa de rua em todo cruzamento; postes (uns caídos), hidrantes,
--   lixo, árvores secas, pontos de ônibus, carros abandonados (uns batidos, uns queimados), um ônibus e uma barreira
--   do exército com sacos de areia na rua dos prédios.
--   Quarteirões: lotes em volta da borda virados para a rua — casa (quintal com muro, telhado de telha ou laje),
--   loja (vitrine, toldo, placa, porta de enrolar), predinho de 3 a 5 andares, ruína (paredes quebradas, dá para
--   entrar, às vezes com loot) e terreno baldio (cerca, pneus, carcaça de carro, loot). Um posto de gasolina.
--   O quarteirão do nascimento é a praça (piso de pedra, árvores secas, bancos) e há um parque com parquinho.
--   Os prédios grandes (PredioModelo.LUGARES), as viaturas e o que mais estiver reservado ficam livres.
-- planta() só decide onde fica cada lote (é o que PredioModelo.dentro usa); montar() faz os blocos.
-- O sorteio é fixo (semente), então o jogo e a galeria montam igual.
local Types = require(script.Parent.Types)
local Moveis = require(script.Parent.MoveisModelo)
local Portas = require(script.Parent.PortasModelo)
local CarroModelo = require(script.Parent.CarroModelo)

type Caixa = Types.Caixa
type Fn = (number, number, number, number, number, number, Color3, Enum.Material?) -> ()
type Sorteio = (number?, number?) -> number
export type Ret = { x0: number, z0: number, x1: number, z1: number }
export type Lote = { x0: number, z0: number, x1: number, z1: number, frente: string, tipo: string, andares: number, sem: number }
export type Planta = { lotes: { Lote }, ocupados: { Ret }, quarteiroes: { Ret }, reservas: { Ret }, praca: Ret?, parque: Ret? }
export type Modelo = { solido: { Caixa }, visual: { Caixa }, escadas: { Caixa }, loot: { Vector3 }, movel: Moveis.Lista?, abrir: Moveis.Abres?, carros: { CarroModelo.Vaga } }

local CidadeModelo = {}

local hex = Color3.fromHex
local M = Enum.Material

CidadeModelo.RUAS_X = { -300, -130, -35, 35, 130, 310 } -- x das ruas que correm em Z
CidadeModelo.RUAS_Z = { -300, -200, -105, -55, 55, 150 } -- z das ruas que correm em X
local MEIA, CAL = 10, 3 -- meia largura do asfalto (2 faixas de 10: 3,1 m, cabe um carro), largura da calçada
local BORDA = MEIA + CAL
local XMIN, XMAX, ZMIN, ZMAX = -330, 340, -330, 180 -- até onde vão as ruas (depois é terra arrasada)

-- a rua em z existe na altura x? (a de z = -200 só começa na de x = -130: a oeste fica o shopping)
local function temRuaZ(z: number, x: number): boolean
	if z == -200 and x < -130 + MEIA then return false end
	return true
end
CidadeModelo.temRuaZ = temRuaZ

local ASFALTO, ASFALTO2, CALCADA, MEIO_FIO = hex("#3c3936"), hex("#2e2b29"), hex("#9a948a"), hex("#7d776e")
local AMARELO, BRANCO, PRETO = hex("#c9a23a"), hex("#d8d4c8"), hex("#1c1c1e")
local PAREDES = { hex("#c9b49a"), hex("#b8a07a"), hex("#a8b4a0"), hex("#c4a08a"), hex("#9aa8b0"), hex("#d0c4a8"), hex("#b89890"), hex("#a89c8c") }
local VIVAS = { hex("#b3392c"), hex("#3d6e8f"), hex("#d9a43a"), hex("#4f7a3a"), hex("#7a4a8a"), hex("#c96a2a"), hex("#2f8a7a") }
local CINZAS = { hex("#8d877d"), hex("#a39c90"), hex("#6f6a63"), hex("#b5ad9f") }
local FERRUGEM, MADEIRA, TRONCO = hex("#6e4a32"), hex("#7a5a3a"), hex("#4a3a2c")

-- ============================== ferramentas ==============================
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

local function cruza(a: Ret, b: Ret, m: number): boolean
	return a.x0 < b.x1 + m and a.x1 > b.x0 - m and a.z0 < b.z1 + m and a.z1 > b.z0 - m
end

-- ============================== planta (onde fica cada lote) ==============================
function CidadeModelo.planta(reservas: { Ret }): Planta
	local r = sorteador(101)
	local pl: Planta = { lotes = {}, ocupados = {}, quarteiroes = {}, reservas = reservas, praca = nil, parque = nil }
	local xs, zs = CidadeModelo.RUAS_X, CidadeModelo.RUAS_Z
	-- quarteirões (entre as ruas; onde falta a rua de z = -200 os dois de cima e de baixo viram um só)
	for i = 1, #xs - 1 do
		local j = 1
		while j < #zs do
			local xc = (xs[i] + xs[i + 1]) / 2
			local j2 = j + 1
			while j2 < #zs and not temRuaZ(zs[j2], xc) do j2 += 1 end
			table.insert(pl.quarteiroes, { x0 = xs[i] + BORDA, z0 = zs[j] + BORDA, x1 = xs[i + 1] - BORDA, z1 = zs[j2] - BORDA })
			j = j2
		end
	end
	local postoFeito = false
	for _, q in pl.quarteiroes do
		if q.x0 < 0 and q.x1 > 0 and q.z0 < 0 and q.z1 > 0 then
			pl.praca = q -- o quarteirão do nascimento é a praça
			continue
		end
		if q.x0 == 45 and q.z0 == 65 then
			pl.parque = q
			continue
		end
		local D = math.floor(r(13, 18))
		local soDuas = q.z1 - q.z0 < 2 * D + 4
		if soDuas then D = math.floor((q.z1 - q.z0 - 2) / 2) end
		local function lote(x0: number, z0: number, x1: number, z1: number, frente: string)
			local rt: Ret = { x0 = x0, z0 = z0, x1 = x1, z1 = z1 }
			for _, rs in reservas do
				if cruza(rt, rs, 2) then return end
			end
			local t = r()
			local centro = math.abs((x0 + x1) / 2) < 140 and math.abs((z0 + z1) / 2) < 120
			local tipo = if t < 0.28 then "casa" elseif t < (if centro then 0.62 else 0.48) then "loja"
				elseif t < (if centro then 0.82 else 0.66) then "predinho" elseif t < 0.86 then "ruina" else "baldio"
			local larg = (x1 - x0) * (z1 - z0) / D
			if not postoFeito and larg >= 18 and q.x0 > 0 and q.z1 < 0 and frente == "N" then
				tipo, postoFeito = "posto", true
			end
			local andares = if tipo == "predinho" then math.floor(r(3, 5.99)) elseif tipo == "casa" or tipo == "loja" then math.floor(r(1, 2.99)) else 1
			table.insert(pl.lotes, { x0 = x0, z0 = z0, x1 = x1, z1 = z1, frente = frente, tipo = tipo, andares = andares, sem = math.floor(r(1, 999999)) })
			if tipo == "casa" or tipo == "loja" or tipo == "predinho" then table.insert(pl.ocupados, rt) end
		end
		-- fileiras do norte e do sul (largura toda), depois leste e oeste entre elas
		local function fileira(a0: number, a1: number, f: (number, number) -> ())
			local a = a0
			while a1 - a >= 10 do
				local w = math.floor(r(12, 22.99))
				if a1 - a - w < 10 then w = a1 - a end
				f(a, a + w)
				a += w + (if r() < 0.3 then math.floor(r(2, 4.99)) else 0) -- às vezes um beco
			end
		end
		fileira(q.x0, q.x1, function(a, b) lote(a, q.z1 - D, b, q.z1, "N") end)
		fileira(q.x0, q.x1, function(a, b) lote(a, q.z0, b, q.z0 + D, "S") end)
		if not soDuas then
			fileira(q.z0 + D + 1, q.z1 - D - 1, function(a, b) lote(q.x1 - D, a, q.x1, b, "E") end)
			fileira(q.z0 + D + 1, q.z1 - D - 1, function(a, b) lote(q.x0, a, q.x0 + D, b, "W") end)
		end
	end
	return pl
end

-- `p` cai dentro (ou a `m` studs) de alguma casa, loja ou predinho da cidade?
function CidadeModelo.ocupado(pl: Planta, p: Vector3, m: number): boolean
	for _, o in pl.ocupados do
		if p.X > o.x0 - m and p.X < o.x1 + m and p.Z > o.z0 - m and p.Z < o.z1 + m then return true end
	end
	return false
end

-- escala as caixas da lista a partir do índice n0 + 1 em volta de `piv` (o chão no meio da peça)
local function escalarDesde(l: { Caixa }, n0: number, piv: Vector3, k: number)
	for i = n0 + 1, #l do
		local b = l[i]
		l[i] = { o = piv + (b.o - piv) * k, s = b.s * k, c = b.c, mat = b.mat, carro = b.carro }
	end
end
CidadeModelo.escalarDesde = escalarDesde

-- ============================== lotes (casa, loja, predinho, ruína, baldio, posto) ==============================
-- usado aqui e nas ruas do mapa da escola (BairrosModelo)
function CidadeModelo.montarLotes(mod: Modelo, lotes: { Lote })
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local I: Moveis.Lista, AB: Moveis.Abres = mod.movel or {}, mod.abrir or {}
	-- ===== lotes =====
	for _, L in lotes do
		local rl = sorteador(L.sem)
		local N, Sul, E = L.frente == "N", L.frente == "S", L.frente == "E"
		local W = if N or Sul then L.x1 - L.x0 else L.z1 - L.z0 -- largura da frente
		local D = if N or Sul then L.z1 - L.z0 else L.x1 - L.x0 -- fundo
		-- (u ao longo da frente, v para dentro a partir da calçada)
		local function P(fn: Fn, u: number, v: number, y: number, du: number, dv: number, h: number, c: Color3, m: Enum.Material?)
			if N then fn(L.x0 + u, y, L.z1 - v - dv, du, h, dv, c, m)
			elseif Sul then fn(L.x1 - u - du, y, L.z0 + v, du, h, dv, c, m)
			elseif E then fn(L.x1 - v - dv, y, L.z1 - u - du, dv, h, du, c, m)
			else fn(L.x0 + v, y, L.z0 + u, dv, h, du, c, m) end
		end
		local function mundo(u: number, v: number, y: number): Vector3
			if N then return Vector3.new(L.x0 + u, y, L.z1 - v)
			elseif Sul then return Vector3.new(L.x1 - u, y, L.z0 + v)
			elseif E then return Vector3.new(L.x1 - v, y, L.z1 - u)
			else return Vector3.new(L.x0 + v, y, L.z0 + u) end
		end
		-- quadro de um móvel ou porta no lote: 0 = de frente para a rua; +X = ao longo da frente
		local base = math.rad(if N then 0 elseif Sul then 180 elseif E then 90 else -90)
		local function onde(u: number, v: number, y: number, graus: number): CFrame return CFrame.new(mundo(u, v, y)) * CFrame.Angles(0, base + math.rad(graus), 0) end
		local ri = sorteador(L.sem + 77) -- sorteio de dentro (separado: por fora o lote sai igual)
		local function rm(a: number, b: number): number return ri(a, b) end
		-- casca oca: o térreo com `alt` de pé-direito e vãos na frente { u0, u1, y0, y1 }; em cima continua maciço até h.
		-- fundo: até onde vai o cômodo (o resto é maciço)
		local function oco(u0: number, v0: number, u1: number, v1: number, h: number, alt: number, fundo: number, vaos: { { number } }, c: Color3, m: Enum.Material)
			local e = 0.6
			local u = u0
			for _, q in vaos do
				P(S, u, v0, 0, q[1] - u, e, alt, c, m)
				if q[3] > 0 then P(S, q[1], v0, 0, q[2] - q[1], e, q[3], c, m) end
				P(S, q[1], v0, q[4], q[2] - q[1], e, alt - q[4], c, m)
				u = q[2]
			end
			P(S, u, v0, 0, u1 - u, e, alt, c, m)
			P(S, u0, v0 + e, 0, e, v1 - v0 - e, alt, c, m); P(S, u1 - e, v0 + e, 0, e, v1 - v0 - e, alt, c, m)
			local vf = math.min(v0 + fundo, v1 - e)
			P(S, u0 + e, vf, 0, u1 - u0 - 2 * e, v1 - vf, alt, c, m)
			if h > alt then P(S, u0, v0, alt, u1 - u0, v1 - v0, h - alt, c, m) end
			P(B, u0 + e, v0, 0, u1 - u0 - 2 * e, vf - v0, 0.08, hex("#8f7f68"), M.WoodPlanks)
		end
		local parede = cor(rl, PAREDES)
		local function janela(u: number, v: number, y: number, w: number, h: number, vazada: boolean?)
			local t = rl()
			local c = if t < 0.45 then hex("#2a2826") elseif t < 0.7 then hex("#5b6b70") elseif t < 0.85 then hex("#7a5a3a") else hex("#1a1a1a")
			if not (vazada and t < 0.45) then P(B, u, v - 0.12, y, w, 0.12, h, c, if t < 0.7 and t >= 0.45 then M.Glass else M.SmoothPlastic) end -- escura e vazada: sem vidro
			P(B, u - 0.3, v - 0.2, y - 0.3, w + 0.6, 0.2, 0.3, parede:Lerp(PRETO, 0.25), M.Concrete) -- peitoril
		end
		if L.tipo == "casa" then
			local h = 8 * L.andares
			-- sobrado: escada encostada na parede da esquerda e o andar de cima oco (só cabe em lote fundo)
			local sobrado = L.andares >= 2 and D >= 18.4 and W >= 14.4
			local pu, ju, jw = W * 0.28 - 0.6, W * 0.55, math.min(3, W * 0.3)
			if sobrado then pu = math.max(pu, 5); ju = math.max(ju, pu + 5) end -- a porta aberta não bate no pé da escada
			local TOPO = 14.6 -- o pé da escada fica em v = TOPO - 8 e ela chega em cima em TOPO
			if sobrado then
				local e, cp = 0.6, parede:Lerp(PRETO, 0.12)
				oco(1, 3, W - 1, D - 1, 7.4, 7.4, 99, { { pu, pu + 3.8, 0, 6.8 }, { ju, ju + jw, 2.6, 5.2 } }, parede, M.Plaster)
				P(S, 1, 3, 7.4, W - 2, TOPO - 10.6, 0.6, cp, M.Concrete); P(S, 4.8, TOPO - 7.6, 7.4, W - 5.8, D + 6.6 - TOPO, 0.6, cp, M.Concrete); P(S, 1, TOPO, 7.4, 3.8, D - 1 - TOPO, 0.6, cp, M.Concrete) -- laje com o buraco da escada
				P(B, 1.6, 3.6, 8, W - 3.2, TOPO - 11.2, 0.06, hex("#8f7f68"), M.WoodPlanks); P(B, 4.8, TOPO - 7.6, 8, W - 6.4, D + 6 - TOPO, 0.06, hex("#8f7f68"), M.WoodPlanks)
				for k = 0, 7 do P(S, 1.6, TOPO - 8 + k, 0.08, 3, 1, k + 0.92, MADEIRA:Lerp(PRETO, 0.1 + (k % 2) * 0.08), M.Wood) end
				P(S, 4.8, TOPO - 7.6, 8, 0.16, 5.2, 2.6, MADEIRA, M.Wood); P(S, 1.6, TOPO - 7.8, 8, 3.2, 0.16, 2.6, MADEIRA, M.Wood) -- guarda-corpo
				-- paredes de cima com as duas janelas vazadas
				local j1, j2, u = W * 0.2, W * 0.6, 1
				for _, j in { j1, j2 } do P(S, u, 3, 8, j - u, e, 7.4, parede, M.Plaster); P(S, j, 3, 8, 2.4, e, 2.6, parede, M.Plaster); P(S, j, 3, 13.2, 2.4, e, 2.2, parede, M.Plaster); u = j + 2.4 end
				P(S, u, 3, 8, W - 1 - u, e, 7.4, parede, M.Plaster); P(S, 1, 3 + e, 8, e, D - 4 - e, 7.4, parede, M.Plaster); P(S, W - 1 - e, 3 + e, 8, e, D - 4 - e, 7.4, parede, M.Plaster); P(S, 1 + e, D - 1 - e, 8, W - 2 - 2 * e, e, 7.4, parede, M.Plaster)
				P(S, 1, 3, 15.4, W - 2, D - 4, 0.6, parede, M.Plaster)
			else
				oco(1, 3, W - 1, D - 1, h, 7.4, 99, { { pu, pu + 3.8, 0, 6.8 }, { ju, ju + jw, 2.6, 5.2 } }, parede, M.Plaster)
			end
			if rl() < 0.6 then -- telhado de telha em degraus
				local tel = hex("#8a3a2a"):Lerp(hex("#6a4a3a"), rl())
				for k = 0, 2 do P(B, 0.5, 2.5 + k * (D - 3) / 7, h + k, W - 1, D - 3 - k * 2 * (D - 3) / 7, 1, tel:Lerp(PRETO, k * 0.08), M.Slate) end
			else
				P(B, 1, 3, h, W - 2, D - 4, 0.8, parede:Lerp(PRETO, 0.2), M.Concrete)
				if rl() < 0.5 then P(B, W * 0.6, D * 0.5, h + 0.8, 2.4, 2.4, 2.4, hex("#4a5866"), M.Plastic) end -- caixa d'água
			end
			Portas.porta(AB, onde(pu + 0.05, 3.3, 0, 0), 3.7, 6.75, "madeira", MADEIRA:Lerp(PRETO, rl() * 0.4), { nome = "Porta da casa", tranca = true })
			janela(ju, 3, 2.6, jw, 2.6, true)
			do -- dentro: cozinha no fundo, guarda-roupa, sala com sofá ou cama
				Moveis.refrigerador(I, onde(W - 3.2, D - 2.8, 0.08, 0), AB); Moveis.bancada(I, onde(W - 7, D - 2.8, 0.08, 0), cor(ri, VIVAS):Lerp(PRETO, 0.25))
				local function comoda(u: number, v: number, y: number, g: number) Moveis.gaveteiro(I, onde(u, v, y, g), AB, "Cômoda", "comoda", 3.6, 3.2, 1.7, 3, MADEIRA, M.Wood) end
				if D >= 21.4 then comoda(W - 2.6, 12.9, 0.08, -90) end
				Moveis.lampada(I, onde(W * 0.55, 8, 7.4, 0), onde(pu + 4.5, 3.6, 3.8, 180))
				if sobrado then -- em cima: o quarto
					Moveis.cama(I, onde(W - 3.6, D - 5.6, 8.06, 0), 1, cor(ri, VIVAS):Lerp(PRETO, 0.2)); comoda(W - 2.6, D - 11.4, 8.06, -90)
					Moveis.armario(I, onde(W * 0.4 + 1.2, 4.8, 8.06, 180), false, rm, AB, MADEIRA:Lerp(PRETO, ri(0, 0.3)), "roupa"); if D >= 20.6 then Moveis.papelao(I, onde(W - 3, 4.7, 8.06, ri(-12, 12)), AB, 2.2, 1.5, 1.8, "papelao") end
					Moveis.lampada(I, onde(W * 0.6, D * 0.5, 15.4, 0), onde(5.6, D - 1.6, 11.6, 0))
					P(B, W * 0.45, D * 0.45, 8.06, W * 0.3, 4, 0.04, cor(ri, VIVAS):Lerp(PRETO, 0.3), M.Fabric)
				else Moveis.armario(I, onde(2.6, D - 4.6, 0.08, 90), false, rm, AB, MADEIRA:Lerp(PRETO, ri(0, 0.3)), "roupa") end
				if sobrado or ri() < 0.45 then Moveis.sofa(I, onde(W - 3.2, 8, 0.08, -90), cor(ri, VIVAS):Lerp(PRETO, 0.25)) else Moveis.cama(I, onde(W - 3.6, 7.5, 0.08, 180), 1, cor(ri, VIVAS):Lerp(PRETO, 0.2)) end
				P(B, W * 0.3, 6, 0.08, W * 0.35, 5, 0.04, cor(ri, VIVAS):Lerp(PRETO, 0.3), M.Fabric)
				if sobrado then elseif ri() < 0.5 then Moveis.papelao(I, onde(2.9, 9 + ri(0, 0.8), 0.08, ri(-12, 12)), AB, 2.2, 1.5, 1.8, "papelao") else Moveis.cadeira(I, onde(3.4, 8, 0.08, ri(0, 180)), MADEIRA, ri() < 0.4) end
			end
			for k = 1, L.andares - 1 do janela(W * 0.2, 3, 8 * k + 2.6, 2.4, 2.6, sobrado); janela(W * 0.6, 3, 8 * k + 2.6, 2.4, 2.6, sobrado) end
			P(S, 0, 0, 0, W * 0.2, 0.5, 1.4, parede:Lerp(PRETO, 0.15), M.Brick) -- muro do quintal com o portão aberto
			P(S, W * 0.45, 0, 0, W * 0.55, 0.5, 1.4, parede:Lerp(PRETO, 0.15), M.Brick)
			P(B, rl(1, W - 3), 2.9, rl(0.5, 3), rl(1, 2.5), 0.05, rl(1, 3), parede:Lerp(PRETO, 0.35), M.SmoothPlastic) -- mancha
		elseif L.tipo == "loja" then
			local h = if L.andares == 1 then 9 else 17
			local pa, pb = W / 2 - 2.6, W / 2 + 2.6 -- vão da porta
			oco(0, 0, W, D, h, 8.2, 13.6, { { pa, pb, 0, 6.5 } }, parede, M.Concrete)
			for _, x in { { 1, pa }, { pb, W - 1 } } do P(B, x[1], -0.12, 0, x[2] - x[1], 0.12, 6.5, hex("#1e2224"), M.SmoothPlastic) end -- vitrine escura
			local enrola = rl() < 0.5
			if enrola then local yb = 3.6 + rl(0, 2); for _, x in { { 1, pa - 0.1 }, { pb + 0.1, W - 1 } } do P(B, x[1], -0.2, yb, x[2] - x[1], 0.15, 3, hex("#7d8288"), M.CorrodedMetal) end end -- as portas de aço dos lados
			if enrola then Portas.enrolar(AB, onde(pa + 0.05, 0.3, 0, 0), 5.1, 6.45, hex("#7d8288")) else Portas.porta(AB, onde(pa + 0.05, 0.3, 0, 0), 5.1, 6.45, "vidro", hex("#3a3d41"), { dupla = true }) end
			do -- dentro: balcão com a registradora, prateleira e caixas de mercadoria
				local bw = math.min(7.6, W - 8.4)
				P(S, W / 2 - bw / 2, 9.4, 0.08, bw, 1.6, 3.2, MADEIRA, M.Wood); P(B, W / 2 - bw / 2 - 0.15, 9.2, 3.28, bw + 0.3, 2, 0.16, hex("#d8d4c8"), M.Marble)
				Moveis.registradora(I, onde(W / 2 + bw / 2 - 1.5, 10.2, 3.44, 180), AB)
				Moveis.estante(I, onde(1.8, 5.2, 0.08, 90), if ri() < 0.5 then "latas" else "caixas", rm)
				Moveis.papelao(I, onde(W - 2.2, 3.4, 0.08, -90 + ri(-12, 12)), AB, 2.6, 1.8, 2, "papelao"); Moveis.papelao(I, onde(W - 2.2, 6.6, 0.08, -90 + ri(-12, 12)), AB, 2.2, 1.5, 1.8, if ri() < 0.5 then "cozinha" else "papelao")
				Moveis.armario(I, onde(2.4, 12.6, 0.08, 0), false, rm, AB, nil, "roupa")
			end
			local cl = cor(rl, VIVAS)
			P(B, 0.5, -1.8, 6.9, W - 1, 1.8, 0.35, cl, M.Fabric) -- toldo
			P(B, 1, -0.3, 7.4, W - 2, 0.25, 1.5, cl:Lerp(BRANCO, 0.4), M.SmoothPlastic) -- placa
			P(B, 2, -0.38, 7.85, (W - 4) * rl(0.4, 0.8), 0.1, 0.6, cl:Lerp(PRETO, 0.4), M.SmoothPlastic)
			if L.andares == 2 then janela(1.5, 0, 11, W * 0.35, 3); janela(W * 0.55, 0, 11, W * 0.35, 3) end
			P(B, 0, 0, h, W, D, 0.6, parede:Lerp(PRETO, 0.2), M.Concrete)
		elseif L.tipo == "predinho" then
			local h = 9 * L.andares
			local pa = W * 0.4 - 0.7
			oco(0, 1, W, D, h, 8.4, 11, { { pa, pa + 4.4, 0, 7 } }, parede, M.Concrete)
			Portas.porta(AB, onde(pa + 0.05, 1.3, 0, 0), 4.3, 6.95, if ri() < 0.5 then "grade" else "vidro", hex("#3a3d41"), { dupla = true })
			do -- portaria: mesa com gaveta, caixas de correio, encomendas
				Moveis.mesa(I, onde(W - 4, 8.8, 0.08, 0), 4.6, 2.2, MADEIRA); Moveis.gaveteiro(I, onde(W - 5.2, 8.8, 0.08, 180), AB, "Mesa da portaria", "mesa", 1.5, 2.5, 1.8, 3, MADEIRA, M.Wood); Moveis.cadeira(I, onde(W - 3.4, 10.4, 0.08, 0), nil, ri() < 0.3)
				for k = 0, 7 do P(B, 0.6, 3 + (k % 4) * 1.3, 3.2 + math.floor(k / 4) * 1.2, 0.35, 1.2, 1.1, hex("#8a8f94"):Lerp(PRETO, (k % 3) * 0.06), M.Metal) end
				Moveis.papelao(I, onde(2.2, 9.6, 0.08, 90 + ri(-10, 10)), AB, 2.4, 1.6, 1.9, "papelao"); Moveis.sofa(I, onde(W - 2.2, 4.8, 0.08, -90), hex("#5a4a3c"))
				if ri() < 0.4 then Moveis.caixaSocorros(I, onde(0.6, 9.8, 0.08, 90), AB) end
			end
			for k = 1, L.andares - 1 do
				P(B, 1, 0.88, 9 * k + 2.5, W - 2, 0.12, 4, hex("#2a2e30"), M.Glass)
				P(B, 0.6, 0.7, 9 * k + 2.2, W - 1.2, 0.3, 0.3, parede:Lerp(PRETO, 0.2), M.Concrete)
				if rl() < 0.5 then P(B, rl(1, W - 4), 0.75, 9 * k + 2.5, rl(1.5, 3), 0.1, 4, hex("#7a5a3a"), M.WoodPlanks) end
			end
			P(B, 0, 1, h, W, D - 1, 1, parede:Lerp(PRETO, 0.25), M.Concrete)
			P(B, W * 0.3, D * 0.4, h + 1, 3, 3, 3, hex("#4a5866"), M.CorrodedMetal)
		elseif L.tipo == "galpao" then -- depósito: porta de aço larga, portinha do lado, estantes e caixas; telhado arqueado
			local h, fundo = 14, math.min(20, D - 1)
			local pa = W / 2 - 6.4
			oco(0, 0, W, D, h, 10.6, fundo, { { pa, pa + 10, 0, 9 }, { pa + 12.4, pa + 16.2, 0, 6.8 } }, parede, M.Brick)
			Portas.enrolar(AB, onde(pa + 0.05, 0.3, 0, 0), 9.9, 8.95, hex("#7d8288"), { aberta = rl() < 0.4 }); Portas.porta(AB, onde(pa + 12.45, 0.3, 0, 0), 3.7, 6.75, "ferro", hex("#4f7a68"))
			P(B, 0, -0.1, 10.4, W, 0.1, 0.5, parede:Lerp(PRETO, 0.35), M.Concrete); for _, u in { 0, W - 0.9 } do P(B, u, -0.25, 0, 0.9, 0.25, h, parede:Lerp(PRETO, 0.25), M.Brick) end
			for k = 0, 3 do P(B, k * W * 0.1, 0.2, h + k * 0.9, W * (1 - k * 0.2), D - 0.2, 0.9, hex("#8a8f92"):Lerp(FERRUGEM, 0.15 + (k % 2) * 0.2), M.CorrodedMetal) end
			P(B, pa - 0.4, -1.6, 9.5, 10.8, 1.6, 0.3, hex("#7d8288"), M.CorrodedMetal); P(B, W * 0.3, 7, 0.08, 4, 3, 0.03, hex("#3e3a35"))
			do -- dentro
				for k = 0, 1 do Moveis.estante(I, onde(1.9, 6 + k * 7.4, 0.08, 90), if k == 0 then "caixas" else "latas", rm) end; Moveis.estante(I, onde(W / 2 - 3, fundo - 1.8, 0.08, 0), "caixas", rm)
				Moveis.gaveteiro(I, onde(W - 1.7, 9.4, 0.08, -90), AB, "Armário de ferramentas", "ferramentas", 2.8, 3.2, 1.8, 5, cor(ri, VIVAS):Lerp(PRETO, 0.15), M.Metal)
				Moveis.caixote(I, onde(W - 2.4, 13.4, 0.08, -90), 3.4, 1.9, 2.4, false, hex("#d8a62a"), AB, "pecas"); Moveis.papelao(I, onde(W / 2 + 4.6, fundo - 2, 0.08, ri(-12, 12)), AB, 2.6, 1.8, 2, "pecas"); Moveis.papelao(I, onde(W / 2 + 1, 9.6, 0.08, ri(-20, 20)), AB, 2.4, 1.6, 1.9, "papelao")
				Moveis.tambor(I, onde(W - 1.8, 5.4, 0.08, 0), hex("#3d6e8f")); Moveis.luminaria(I, onde(W / 2, 9, 10.6, 0), ri() < 0.5)
			end
		elseif L.tipo == "ruina" then
			local hA, hB = rl(4, 11), rl(3, 9)
			P(S, 0, 1, 0, W * 0.35, 0.8, hA, parede, M.Brick)
			P(S, W * 0.65, 1, 0, W * 0.35, 0.8, hB, parede, M.Brick)
			P(S, 0, 1.8, 0, 0.8, D * rl(0.5, 0.9), rl(3, 8), parede:Lerp(PRETO, 0.1), M.Brick)
			P(S, 0, D - 0.8, 0, W, 0.8, rl(1, 3), parede:Lerp(PRETO, 0.1), M.Brick)
			for _ = 1, 4 do P(B, rl(1, W - 3), rl(2, D - 3), 0, rl(1, 2.6), rl(1, 2.6), rl(0.4, 1.4), cor(rl, CINZAS), M.Concrete) end
			P(S, rl(2, W - 5), rl(3, D - 5), 0, 3, 3, 1.2, cor(rl, CINZAS), M.Concrete)
			P(B, W * 0.35, 1.2, hA - 0.5, 0.12, 2, 0.12, FERRUGEM, M.CorrodedMetal)
			if rl() < 0.3 then table.insert(mod.loot, mundo(W * 0.5, D * 0.5, 0)) end
		elseif L.tipo == "baldio" then
			P(S, 0, 0.5, 0, W * 0.4, 0.2, 4, hex("#7d8288"), M.DiamondPlate)
			P(S, W * 0.7, 0.5, 0, W * 0.3, 0.2, 4, hex("#7d8288"), M.DiamondPlate)
			P(B, 0, 0, 0, W, D, 0.08, hex("#6a6048"), M.Ground)
			for _ = 1, 3 do P(B, rl(1, W - 2), rl(3, D - 2), 0, 1.4, 1.4, 0.6, PRETO, M.SmoothPlastic) end -- pneus
			P(S, rl(2, W - 6), rl(4, D - 8), 0, 4, 1.6, 7, FERRUGEM, M.CorrodedMetal) -- carcaça
			if rl() < 0.5 then
				local tv = mundo(W * 0.8, D * 0.7, 0)
				S(tv.X - 0.5, 0, tv.Z - 0.5, 1, 8, 1, TRONCO, M.Wood); B(tv.X - 2.5, 5.5, tv.Z - 0.2, 5, 0.4, 0.4, TRONCO, M.Wood)
			end
			if rl() < 0.35 then table.insert(mod.loot, mundo(W * 0.3, D * 0.4, 0.08)) end
		elseif L.tipo == "posto" then
			P(B, 0, 0, 0, W, D, 0.1, hex("#4a4744"), M.Concrete)
			for _, c in { { 3, 3 }, { W - 3.6, 3 }, { 3, D * 0.6 }, { W - 3.6, D * 0.6 } } do P(S, c[1], c[2], 0, 0.6, 0.6, 7, BRANCO, M.Metal) end
			P(B, 1.5, 1.5, 7, W - 3, D * 0.6 + 1, 1, BRANCO, M.Metal)
			P(B, 1.5, 1.4, 7.2, W - 3, 0.12, 0.6, hex("#b3392c"), M.SmoothPlastic)
			for _, bu in { W * 0.3, W * 0.65 } do
				P(S, bu - 1.5, D * 0.3, 0, 3, 1.4, 0.4, hex("#8d877d"), M.Concrete)
				P(S, bu - 0.6, D * 0.3 + 0.2, 0.4, 1.2, 1, 3, hex("#b3392c"), M.Metal)
				P(B, bu - 0.4, D * 0.3 + 0.08, 2.2, 0.8, 0.12, 0.8, PRETO, M.SmoothPlastic)
			end
			P(S, W * 0.25, D - 7, 0, W * 0.5, 6.5, 6, BRANCO, M.Concrete) -- lojinha
			P(B, W * 0.3, D - 7.12, 0, W * 0.4, 0.12, 4.5, hex("#1e2224"), M.SmoothPlastic)
			P(S, W - 2, 0.5, 0, 0.6, 0.6, 12, hex("#5d6064"), M.Metal); P(B, W - 3.6, 0.6, 9, 3.8, 0.4, 4, hex("#b3392c"), M.SmoothPlastic) -- totem de preço
			P(B, W - 3.2, 0.5, 10.4, 3, 0.12, 0.6, BRANCO, M.SmoothPlastic); P(B, W - 3.2, 0.5, 11.4, 3, 0.12, 0.6, BRANCO, M.SmoothPlastic)
			table.insert(mod.loot, mundo(W * 0.5, D - 9, 0.1))
		end
	end
	Portas.limparVaos(mod.visual, AB)
end

-- ============================== montar (os blocos) ==============================
function CidadeModelo.montar(pl: Planta): Modelo
	local mod: Modelo = { solido = {}, visual = {}, escadas = {}, loot = {}, movel = {}, abrir = {}, carros = {} }
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local r = sorteador(202)
	local xs, zs = CidadeModelo.RUAS_X, CidadeModelo.RUAS_Z
	-- ponto fora das áreas reservadas (prédios grandes, viaturas): carros, postes e árvores não entram nelas
	local function livre(x: number, z: number): boolean
		for _, rs in pl.reservas do
			if x > rs.x0 - 2 and x < rs.x1 + 2 and z > rs.z0 - 2 and z < rs.z1 + 2 then return false end
		end
		return true
	end

	-- carro abandonado (CarroModelo): centro (x, z), comprido em X (eixoX) ou Z, frente para +/- (sentido).
	-- Sem tipo/estado, sorteia: mais sedã e hatch; 1 em 5 queimado, uns batidos, uns de porta aberta.
	local function carro(x: number, z: number, eixoX: boolean, sentido: number, tipo: string?, estado: string?)
		local tp = tipo or (function(): string
			local q = r()
			return if q < 0.34 then "seda" elseif q < 0.6 then "hatch" elseif q < 0.75 then "picape" elseif q < 0.86 then "kombi" elseif q < 0.95 then "taxi" else "policia"
		end)()
		local es = estado or (function(): string
			local q = r()
			return if q < 0.2 then "queimado" elseif q < 0.4 then "batido" elseif q < 0.58 then "aberto" else "largado"
		end)()
		local c = cor(r, CarroModelo.CORES)
		local m = CarroModelo.montar(tp, c, es, r)
		table.insert(mod.carros, CarroModelo.colocar(mod.solido, mod.visual, m, x, 0, z, eixoX, sentido, tp, es, c))
	end

	-- ===== ruas: asfalto (uma peça por rua), faixa amarela, buracos, bueiros =====
	for _, z in zs do
		local a0 = if z == -200 then -130 - MEIA else XMIN
		S(a0, -0.15, z - MEIA, XMAX - a0, 0.2, 2 * MEIA, ASFALTO, M.Asphalt)
	end
	for _, x in xs do S(x - MEIA, -0.149, ZMIN, 2 * MEIA, 0.2, ZMAX - ZMIN, ASFALTO, M.Asphalt) end
	-- trechos entre cruzamentos (para a faixa, os buracos, os postes e os carros)
	type Trecho = { eixoX: boolean, fixo: number, a0: number, a1: number }
	local trechos: { Trecho } = {}
	for _, z in zs do
		local pts = { if z == -200 then -130 else XMIN - BORDA }
		for _, x in xs do if temRuaZ(z, x) and x > pts[1] then table.insert(pts, x) end end
		table.insert(pts, XMAX + BORDA)
		for k = 1, #pts - 1 do table.insert(trechos, { eixoX = true, fixo = z, a0 = pts[k] + BORDA, a1 = pts[k + 1] - BORDA }) end
	end
	for _, x in xs do
		local pts = { ZMIN - BORDA }
		for _, z in zs do if temRuaZ(z, x) then table.insert(pts, z) end end
		table.insert(pts, ZMAX + BORDA)
		for k = 1, #pts - 1 do table.insert(trechos, { eixoX = false, fixo = x, a0 = pts[k] + BORDA, a1 = pts[k + 1] - BORDA }) end
	end
	local nCarros = 0
	for ti, t in trechos do
		local len = t.a1 - t.a0
		if len < 4 then continue end
		-- (u ao longo da rua, v de lado: 0 = meio da rua)
		local function P(fn: Fn, u: number, v: number, y: number, du: number, dv: number, h: number, c: Color3, m: Enum.Material?)
			if t.eixoX then fn(u, y, t.fixo + v, du, h, dv, c, m) else fn(t.fixo + v, y, u, dv, h, du, c, m) end
		end
		P(B, t.a0, -0.25, 0.05, len, 0.5, 0.02, AMARELO, M.SmoothPlastic) -- faixa do meio
		-- lombada logo depois do cruzamento (3 degraus baixos, sólidos, com listras amarelas e pretas em cima)
		if len > 45 and r() < 0.45 then
			local ul = t.a0 + 0.4
			P(S, ul, -MEIA, 0.05, 2.6, 2 * MEIA, 0.13, ASFALTO2, M.Asphalt)
			P(S, ul + 0.45, -MEIA, 0.18, 1.7, 2 * MEIA, 0.13, ASFALTO2, M.Asphalt)
			P(S, ul + 0.85, -MEIA, 0.31, 0.9, 2 * MEIA, 0.1, ASFALTO2, M.Asphalt)
			local amarela = true
			local v0 = -MEIA
			while v0 < MEIA - 0.1 do
				local w = math.min(1.4, MEIA - v0)
				if amarela then
					P(B, ul + 0.85, v0, 0.41, 0.9, w, 0.02, AMARELO, M.SmoothPlastic)
					P(B, ul, v0, 0.18, 0.45, w, 0.02, AMARELO, M.SmoothPlastic); P(B, ul + 2.15, v0, 0.18, 0.45, w, 0.02, AMARELO, M.SmoothPlastic)
				end
				amarela = not amarela
				v0 += 1.4
			end
		end
		for _ = 1, math.floor(len / 30) do -- buracos e remendos
			local u = r(t.a0, t.a1 - 3)
			if r() < 0.6 then P(B, u, r(-6, 3), 0.05, r(1.2, 3), r(1, 2.5), 0.02, ASFALTO2, M.Asphalt)
			else P(B, u, r(-6, 5), 0.05, r(3, 7), 0.15, 0.02, PRETO, M.SmoothPlastic) end -- rachadura
		end
		if r() < 0.5 then local u = r(t.a0 + 2, t.a1 - 4); P(B, u, 2.5, 0.05, 1.6, 1.6, 0.03, hex("#4a4d52"), M.Metal); P(B, u + 0.3, 2.8, 0.08, 1, 1, 0.02, hex("#3a3d41"), M.Metal) end
		-- postes de luz (lado alterna), uns caídos atravessados
		local u = t.a0 + r(6, 20)
		local lado = if ti % 2 == 0 then 1 else -1
		while u < t.a1 - 4 do
			local v = lado * (MEIA + 0.6)
			local pm = if t.eixoX then Vector2.new(u, t.fixo) else Vector2.new(t.fixo, u)
			if not livre(pm.X, pm.Y) then u += r(38, 55); continue end
			if r() < 0.15 then
				P(S, u, if lado > 0 then MEIA - 11 else -MEIA, 0, 0.6, 11, 0.6, hex("#5d6064"), M.Metal) -- caído na rua
			else
				P(S, u, v - 0.3, 0, 0.6, 0.6, 12, hex("#5d6064"), M.Metal)
				P(B, u + 0.1, v - lado * 2.4 - (if lado > 0 then 0 else 0.4), 11.5, 0.4, 2.8, 0.4, hex("#5d6064"), M.Metal)
				P(B, u - 0.3, v - lado * 2.8 - 0.6, 11.1, 1.2, 1.2, 0.5, hex("#d8d4c8"), M.SmoothPlastic)
			end
			-- do lado oposto: lixo, hidrante ou árvore seca
			local v2 = -lado * (MEIA + 1.5)
			local q = r()
			if q < 0.3 then P(B, u + 4, v2 - 0.6, 0.4, 1.2, 1.2, 1, hex("#2a2a2a"), M.Plastic); P(B, u + 5, v2 - 0.4, 0.4, 1, 1, 0.8, hex("#2a2a2a"), M.Plastic)
			elseif q < 0.45 then P(S, u + 4, v2 - 0.35, 0.4, 0.7, 0.7, 1.4, hex("#a8281e"), M.Metal); P(B, u + 3.8, v2 - 0.15, 1, 1.1, 0.3, 0.3, hex("#a8281e"), M.Metal)
			elseif q < 0.65 then
				P(S, u + 4, v2 - 0.4, 0.4, 0.8, 0.8, 7, TRONCO, M.Wood)
				P(B, u + 2.5, v2 - 0.2, 5, 3.5, 0.4, 0.4, TRONCO, M.Wood); P(B, u + 4.2, v2 - 1.8, 6.4, 0.35, 3.4, 0.35, TRONCO, M.Wood)
			end
			u += r(38, 55)
		end
		-- carros largados (na pista, em fila ou atravessados) e de vez em quando um batido
		if len > 36 and r() < 0.75 then
			for _ = 1, math.floor(r(1, 2.99)) do
				local uc = r(t.a0 + 10, t.a1 - 10)
				local vc = (if r() < 0.5 then -5 else 5) -- meio da faixa
				local cm = if t.eixoX then Vector2.new(uc, t.fixo) else Vector2.new(t.fixo, uc)
				if not livre(cm.X, cm.Y) then continue end
				nCarros += 1
				local sentido = if vc > 0 then 1 else -1
				if t.eixoX then carro(uc, t.fixo + vc, true, sentido) else carro(t.fixo + vc, uc, false, sentido) end
				if r() < 0.22 then -- outro carro bateu de lado (atravessado, frente amassada)
					if t.eixoX then carro(uc + 10.6, t.fixo + vc * 0.2, false, -sentido, nil, "batido") else carro(t.fixo + vc * 0.2, uc + 10.6, true, -sentido, nil, "batido") end
				end
			end
		end
	end
	-- ===== cruzamentos: placa de rua, semáforo e faixa de pedestre no centro =====
	for _, x in xs do
		for _, z in zs do
			if not temRuaZ(z, x) then continue end
			local cx, cz = x + MEIA + 1.5, z + MEIA + 1.5 -- canto nordeste
			B(cx, 0.4, cz, 0.3, 8, 0.3, hex("#5d6064"), M.Metal)
			B(cx - 2.5, 7.4, cz + 0.1, 5, 1, 0.1, hex("#2f6a3a"), M.SmoothPlastic); B(cx - 2.1, 7.7, cz + 0.2, 3, 0.3, 0.05, BRANCO, M.SmoothPlastic)
			B(cx + 0.1, 6.2, cz - 2.5, 0.1, 1, 5, hex("#2f6a3a"), M.SmoothPlastic); B(cx + 0.2, 6.5, cz - 2.1, 0.05, 0.3, 3, BRANCO, M.SmoothPlastic)
			local centro = math.abs(x) <= 130 and math.abs(z) <= 105
			if centro then
				local sx, sz = x - MEIA - 1.8, z - MEIA - 1.8 -- semáforo no canto sudoeste, virado para o cruzamento
				S(sx, 0.4, sz, 0.5, 9, 0.5, hex("#3a3d41"), M.Metal)
				B(sx + 0.5, 8.6, sz, 4, 0.35, 0.35, hex("#3a3d41"), M.Metal)
				B(sx + 3.6, 6.4, sz - 0.3, 1, 2.6, 1, PRETO, M.Metal)
				for k, c in { hex("#5a1a16"), hex("#5a4a16"), hex("#1a4a22") } do B(sx + 3.7, 8.4 - k * 0.8, sz + 0.7, 0.8, 0.6, 0.06, c, M.SmoothPlastic) end
				for k = 0, 6 do -- faixas de pedestre a leste (na rua em X) e ao norte (na rua em Z)
					B(x + MEIA + 1, 0.05, z - MEIA + 0.6 + k * 2, 3, 0.02, 1.1, BRANCO, M.SmoothPlastic)
					B(x - MEIA + 0.6 + k * 2, 0.05, z + MEIA + 1, 1.1, 0.02, 3, BRANCO, M.SmoothPlastic)
				end
			end
		end
	end
	-- ===== calçadas (um anel por quarteirão) =====
	for _, q in pl.quarteiroes do
		local w, d = q.x1 - q.x0, q.z1 - q.z0
		S(q.x0 - CAL, 0, q.z1, w + 2 * CAL, 0.4, CAL, CALCADA, M.Concrete)
		S(q.x0 - CAL, 0, q.z0 - CAL, w + 2 * CAL, 0.4, CAL, CALCADA, M.Concrete)
		S(q.x0 - CAL, 0, q.z0, CAL, 0.4, d, CALCADA, M.Concrete)
		S(q.x1, 0, q.z0, CAL, 0.4, d, CALCADA, M.Concrete)
		-- meio-fio
		B(q.x0 - CAL, 0.4, q.z1 + CAL - 0.3, w + 2 * CAL, 0.03, 0.3, MEIO_FIO, M.Concrete)
		B(q.x0 - CAL, 0.4, q.z0 - CAL, w + 2 * CAL, 0.03, 0.3, MEIO_FIO, M.Concrete)
	end
	-- ===== barreira do exército na rua dos prédios (perto da viatura) e um ônibus largado =====
	for k = 0, 5 do
		B(-52, 0, -111.5 + k * 2.3, 0.6, 1.2, 2.3, if k % 2 == 0 then hex("#c9c2b5") else hex("#a8281e"), M.SmoothPlastic)
	end
	S(-52.2, 0, -112, 1, 1.4, 14, hex("#6a6e72"), M.Concrete)
	for k = 0, 2 do
		for n = 0, 3 do B(-56 + n * 1.8 + (k % 2) * 0.9, k * 0.8, -101, 1.8, 0.8, 1.4, hex("#8a7a5a"), M.Fabric) end
	end
	S(-56, 0, -101, 7.2, 2.4, 1.4, hex("#8a7a5a"), M.Fabric)
	do -- ônibus na avenida de baixo, atravessado (desenhado na base e escalado 1,5 em volta do meio: 11 x 2,6 x 2,9 m)
		local n0s, n0v = #mod.solido, #mod.visual
		local bx, bz = -80, -59
		S(bx, 0.6, bz - 2.8, 24, 6.2, 5.6, hex("#c9a23a"), M.Metal)
		B(bx + 1, 3.4, bz - 2.9, 22, 1.8, 5.8, hex("#2a3238"), M.Glass)
		B(bx, 2.6, bz - 2.85, 24, 0.4, 5.7, hex("#3d6e8f"), M.SmoothPlastic)
		for _, w in { 2, 18 } do B(bx + w, 0, bz - 3, 2.2, 1.8, 0.4, PRETO, M.SmoothPlastic); B(bx + w, 0, bz + 2.6, 2.2, 1.8, 0.4, PRETO, M.SmoothPlastic) end
		escalarDesde(mod.solido, n0s, Vector3.new(bx + 12, 0, bz), 1.5)
		escalarDesde(mod.visual, n0v, Vector3.new(bx + 12, 0, bz), 1.5)
	end
	-- pontos de ônibus
	for _, pt in { { 60, -(55 - BORDA) - 0.2, -1 }, { -90, 55 - BORDA + 0.2, 1 }, { 160, 55 - BORDA + 0.2, 1 } } do -- {x, z do fundo, lado da rua}
		local px, zf, d = pt[1], pt[2], pt[3]
		B(px, 0.4, if d > 0 then zf else zf - 0.2, 6, 4, 0.2, hex("#5a7078"), M.Glass)
		B(px - 0.2, 4.4, if d > 0 then zf else zf - 2.2, 6.4, 0.3, 2.2, hex("#3a3d41"), M.Metal)
		S(px + 0.5, 0.4, if d > 0 then zf + 0.4 else zf - 1.2, 5, 1.2, 0.8, MADEIRA, M.Wood)
		B(px, 0.4, zf + d * 2 - 0.1, 0.2, 4, 0.2, hex("#3a3d41"), M.Metal); B(px + 5.8, 0.4, zf + d * 2 - 0.1, 0.2, 4, 0.2, hex("#3a3d41"), M.Metal)
	end

	-- ===== praça (quarteirão do nascimento) =====
	if pl.praca then
		local q = pl.praca
		B(q.x0, 0, q.z0, q.x1 - q.x0, 0.12, q.z1 - q.z0, hex("#8f877a"), M.Cobblestone)
		B(q.x0, 0.12, -1.5, q.x1 - q.x0, 0.02, 3, hex("#a89f90"), M.Cobblestone) -- caminho
		for _, t in { { -20, -38 }, { 20, -38 }, { -21, 36 }, { 21, 36 }, { 21, -5 }, { -21, 2 } } do
			S(t[1] - 0.5, 0, t[2] - 0.5, 1, 9, 1, TRONCO, M.Wood)
			B(t[1] - 3, 6, t[2] - 0.2, 6, 0.4, 0.4, TRONCO, M.Wood); B(t[1] - 0.2, 7.5, t[2] - 2.5, 0.4, 0.4, 5, TRONCO, M.Wood)
			B(t[1] - 2.2, 0, t[2] - 2.2, 4.4, 0.3, 4.4, hex("#5a5244"), M.Ground)
		end
		for _, b in { { -14, -41 }, { 6, -41 }, { -14, 40 }, { 8, 40 } } do
			S(b[1], 0, b[2], 5, 1.2, 1.4, MADEIRA, M.Wood); B(b[1], 1.2, b[2] + 1.1, 5, 1.4, 0.3, MADEIRA, M.Wood)
		end
	end
	-- ===== parque: grama seca, caminhos, árvores, bancos, parquinho, lago seco e estátua =====
	if pl.parque then
		local q = pl.parque
		local mx, mz = (q.x0 + q.x1) / 2, (q.z0 + q.z1) / 2
		B(q.x0, 0, q.z0, q.x1 - q.x0, 0.1, q.z1 - q.z0, hex("#7a7050"), M.Grass)
		B(mx - 1.5, 0.1, q.z0, 3, 0.03, q.z1 - q.z0, hex("#a89f90"), M.Cobblestone); B(q.x0, 0.1, mz - 1.5, q.x1 - q.x0, 0.03, 3, hex("#a89f90"), M.Cobblestone)
		for _ = 1, 12 do
			local tx, tz = r(q.x0 + 3, q.x1 - 3), r(q.z0 + 3, q.z1 - 3)
			if math.abs(tx - mx) > 4 and math.abs(tz - mz) > 4 then
				S(tx - 0.5, 0, tz - 0.5, 1, r(7, 11), 1, TRONCO, M.Wood)
				B(tx - 3, 6, tz - 0.2, 6, 0.4, 0.4, TRONCO, M.Wood); B(tx - 0.2, 7.5, tz - 2.5, 0.4, 0.4, 5, TRONCO, M.Wood)
			end
		end
		S(mx - 3, 0, mz - 3, 6, 2, 6, hex("#8d877d"), M.Concrete); S(mx - 1, 2, mz - 1, 2, 4, 2, hex("#5a6a5a"), M.Metal); B(mx - 0.8, 6, mz - 0.8, 1.6, 1.6, 1.6, hex("#5a6a5a"), M.Metal) -- estátua
		local px, pz = q.x0 + 8, q.z1 - 18 -- parquinho: balanço e escorregador
		B(px, 0, pz, 0.4, 6, 0.4, hex("#b3392c"), M.Metal); B(px + 8, 0, pz, 0.4, 6, 0.4, hex("#b3392c"), M.Metal); B(px, 6, pz, 8.4, 0.4, 0.4, hex("#b3392c"), M.Metal)
		B(px + 2, 1.5, pz - 0.6, 1.6, 0.3, 1.6, MADEIRA, M.Wood); B(px + 2.7, 1.8, pz, 0.1, 4.2, 0.1, PRETO, M.Metal)
		S(px + 12, 0, pz - 1, 2, 5, 2, hex("#d9a43a"), M.Metal); B(px + 14, 0.5, pz - 0.6, 6, 0.3, 1.2, hex("#3d6e8f"), M.Plastic)
		B(q.x1 - 22, 0, q.z0 + 8, 14, 0.12, 10, hex("#4a4436"), M.Ground) -- lago seco
		for _, b in { { mx + 6, mz + 3 }, { mx - 11, mz - 4.5 }, { mx + 6, q.z0 + 6 } } do S(b[1], 0, b[2], 5, 1.2, 1.4, MADEIRA, M.Wood) end
	end

	CidadeModelo.montarLotes(mod, pl.lotes)
	return mod
end

return CidadeModelo
