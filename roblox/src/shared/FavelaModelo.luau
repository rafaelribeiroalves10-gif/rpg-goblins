--!strict
-- Favela num morro, ao norte da cidade (origem = o meio do morro; a rua de subida continua a rua x = 35 da cidade).
--   O morro: patamares de 5 studs numa grade de células de 12 x 12, mais altos no meio (até 7 níveis = 35 studs).
--   Becos a cada 4 células (colunas e linhas): chão de cimento, escadaria de degraus de 1 stud entre os patamares,
--   poste de concreto com o emaranhado de fios ("gato") nos cruzamentos. A coluna x = 36 é a RUA DE SUBIDA: rampas
--   (WedgePart) de 5 de altura em 12 de comprimento, dá para subir de moto e de viatura.
--   O resto: casas grudadas de 1 a 3 andares (6 studs cada) — tijolo aparente ou reboco pintado, laje com caixa
--   d'água azul, antena, antena parabólica, varal com roupa, o andar de cima por terminar (colunas com vergalhão para
--   cima), escada externa até a laje, janela com grade, pichação. Umas casas estão abertas (dá para entrar; loot).
--   Lugares: campinho de terra no topo (traves e linhas), igrejinha com bancos e a cruz, bar com mesas e o letreiro
--   BAR, e na entrada a barricada de pneus, o carro queimado e "MORRO" pintado no muro. Loot nas lajes e lá dentro.
-- O sorteio é fixo (semente), então o jogo e a galeria montam igual.
local Types = require(script.Parent.Types)
local Moveis = require(script.Parent.MoveisModelo)
local Portas = require(script.Parent.PortasModelo)

type Caixa = Types.Caixa
type Cunha = Types.Cunha
type Fn = (number, number, number, number, number, number, Color3, Enum.Material?) -> ()
type Sorteio = (number?, number?) -> number
export type Modelo = { solido: { Caixa }, visual: { Caixa }, escadas: { Caixa }, loot: { Vector3 }, movel: Moveis.Lista?, abrir: Moveis.Abres?, cunhas: { Cunha }?, carros: { any }? }

local FavelaModelo = {}

local hex = Color3.fromHex
local M = Enum.Material

local CEL, NIVEL = 12, 5 -- tamanho da célula e altura de cada patamar
local ANDAR = 6
local NI, NJ = 11, 8 -- células de -NI..NI em X e -NJ..NJ em Z
local RUA_I = 3 -- coluna da rua de subida (x = 36)
FavelaModelo.RUA_X = RUA_I * CEL
FavelaModelo.ENTRADA_Z = -NJ * CEL - CEL / 2 -- onde o morro começa (lado da cidade)

local BARRO, CIMENTO, ASFALTO = hex("#8a5a3a"), hex("#a39c90"), hex("#3c3936")
local TIJOLO, LAJE, CAIXA_AGUA = hex("#b5643c"), hex("#9a948a"), hex("#3d6e9f")
local PINTURAS = { hex("#d98a9a"), hex("#8ab8d9"), hex("#e0c86a"), hex("#9ac98a"), hex("#e09a5a"), hex("#c9c2b5"), hex("#b89ad9"), hex("#7ac9c0") }
local VIVAS = { hex("#b3392c"), hex("#3d6e8f"), hex("#d9a43a"), hex("#4f7a3a"), hex("#7a4a8a"), hex("#c96a2a"), hex("#2f8a7a"), hex("#e6e0d0") }
local PRETO, BRANCO, FERRO, MADEIRA = hex("#1c1c1e"), hex("#e4e0d6"), hex("#5a3a26"), hex("#6a4e3a")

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

local function becoI(i: number): boolean return (i - RUA_I) % 4 == 0 end -- colunas (sobem o morro)
local function becoJ(j: number): boolean return (j - 1) % 4 == 0 end -- linhas (cortam o morro)
local function campo(i: number, j: number): boolean return (i == 0 or i == 1) and j >= -2 and j <= 0 end

-- ===== o relevo (calculado uma vez) =====
type Grade = { nivel: { [number]: { [number]: number } }, dist: { [number]: { [number]: number } } }
local grade: Grade? = nil
local function relevo(): Grade
	local g = grade
	if g then return g end
	local nivel: { [number]: { [number]: number } } = {}
	local dist: { [number]: { [number]: number } } = {}
	local r = sorteador(313)
	for i = -NI, NI do
		nivel[i], dist[i] = {}, {}
		for j = -NJ, NJ do
			local x, z = i * CEL, j * CEL
			local d = math.sqrt((x / 128) ^ 2 + (z / 94) ^ 2) + (r() - 0.5) * 0.16
			dist[i][j] = d
			nivel[i][j] = math.clamp(math.floor((1 - d) * 8 + 0.4), 0, 7)
		end
	end
	-- becos: no máximo 1 patamar de diferença entre células vizinhas do mesmo beco (cava o beco no morro)
	for _ = 1, 12 do
		for i = -NI, NI do
			for j = -NJ, NJ do
				local viz: { { number } } = {}
				if becoI(i) then table.insert(viz, { i, j - 1 }); table.insert(viz, { i, j + 1 }) end
				if becoJ(j) then table.insert(viz, { i - 1, j }); table.insert(viz, { i + 1, j }) end
				for _, v in viz do
					local n = nivel[v[1]] and nivel[v[1]][v[2]]
					if n and nivel[i][j] > n + 1 then nivel[i][j] = n + 1 end
				end
			end
		end
	end
	-- campinho no topo: plano, 1 patamar acima do beco do lado
	local topo = nivel[0][1] + 1
	for i = 0, 1 do for j = -2, 0 do nivel[i][j] = topo end end
	local nova: Grade = { nivel = nivel, dist = dist }
	grade = nova
	return nova
end

-- altura do chão do morro no ponto (x, z) relativo ao meio do morro (para teleporte e testes)
function FavelaModelo.alturaEm(x: number, z: number): number
	local g = relevo()
	local i, j = math.floor((x + CEL / 2) / CEL), math.floor((z + CEL / 2) / CEL)
	local col = g.nivel[i]
	return (col and col[j] or 0) * NIVEL
end

-- ===== fonte 3x5 só com as letras usadas =====
local FONTE: { [string]: { string } } = {
	M = { "101", "111", "111", "101", "101" }, O = { "111", "101", "101", "101", "111" }, R = { "110", "101", "110", "101", "101" },
	B = { "110", "101", "110", "101", "110" }, A = { "010", "101", "111", "101", "101" },
}

function FavelaModelo.montar(): Modelo
	local cunhas: { Cunha } = {}
	local I: Moveis.Lista, AB: Moveis.Abres = {}, {}
	local mod: Modelo = { solido = {}, visual = {}, escadas = {}, loot = {}, movel = I, abrir = AB, cunhas = cunhas }
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function W(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, sobe: string)
		table.insert(cunhas, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = M.Asphalt, sobe = sobe })
	end
	-- letras em pé numa face que olha para -Z: quem lê está ao sul olhando para o norte, então a "direita" é -X
	local function letreiro(txt: string, xc: number, y: number, z: number, p: number, c: Color3)
		local n = #txt
		local ini = xc + (n * 4 - 1) * p / 2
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
							B(ini - ((k - 1) * 4 + c1) * p, y + (5 - lin) * p, z - p * 0.5, (c1 - col + 1) * p, p, p * 0.5, c, M.SmoothPlastic)
							col = c1 + 1
						else
							col += 1
						end
					end
				end
			end
		end
	end

	local g = relevo()
	local r = sorteador(717)
	local function nv(i: number, j: number): number
		local col = g.nivel[i]
		return if col and col[j] then col[j] else 0
	end
	local function ehBeco(i: number, j: number): boolean return becoI(i) or becoJ(j) end
	local function habitado(i: number, j: number): boolean
		local col = g.dist[i]
		return col ~= nil and col[j] ~= nil and (nv(i, j) >= 1 or col[j] < 1.15)
	end

	-- ===== o morro: blocos de terra por fileira, juntando as células de mesmo nível =====
	for j = -NJ, NJ do
		local i = -NI
		while i <= NI do
			local L = nv(i, j)
			if L > 0 then
				local i1 = i
				while i1 < NI and nv(i1 + 1, j) == L do i1 += 1 end
				S(i * CEL - CEL / 2, 0, j * CEL - CEL / 2, (i1 - i + 1) * CEL, L * NIVEL, CEL, BARRO:Lerp(hex("#6e4a32"), (L % 2) * 0.3), M.Ground)
				i = i1 + 1
			else
				i += 1
			end
		end
	end

	-- ===== becos: cimento, escadarias, a rua de subida em rampas e os postes com o gato =====
	for i = -NI, NI do
		for j = -NJ, NJ do
			if not (ehBeco(i, j) and habitado(i, j)) then continue end
			local x0, z0 = i * CEL - CEL / 2, j * CEL - CEL / 2
			local L = nv(i, j)
			local y = L * NIVEL
			local rua = i == RUA_I
			B(x0, y, z0, CEL, 0.08, CEL, if rua then ASFALTO else CIMENTO, if rua then M.Asphalt else M.Concrete)
			-- vizinhos de beco (ou o campinho) 1 patamar acima: escadaria (ou rampa na rua) subindo até eles
			local dirs: { { number } } = {}
			if becoI(i) then table.insert(dirs, { 0, 1 }); table.insert(dirs, { 0, -1 }) end
			if becoJ(j) then table.insert(dirs, { 1, 0 }); table.insert(dirs, { -1, 0 }) end
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do -- e o campinho, de qualquer lado
				if campo(i + d[1], j + d[2]) then table.insert(dirs, d) end
			end
			for _, d in dirs do
				local ni, nj = i + d[1], j + d[2]
				local alvo = ehBeco(ni, nj) or campo(ni, nj)
				if alvo and nv(ni, nj) == L + 1 then
					if rua and d[1] == 0 then
						W(x0, y, z0, CEL, NIVEL, CEL, ASFALTO, if d[2] > 0 then "+Z" else "-Z")
					else
						for k = 1, NIVEL do -- 5 degraus de 1 de altura e 2 de piso, encostados no lado do vizinho
							local a = CEL - (NIVEL - k + 1) * 2 -- distância do começo da célula até o degrau, no sentido de d
							local yy = y + k - 1
							if d[1] > 0 then S(x0 + a, yy, z0 + 1, 2, 1, CEL - 2, CIMENTO, M.Concrete)
							elseif d[1] < 0 then S(x0 + CEL - a - 2, yy, z0 + 1, 2, 1, CEL - 2, CIMENTO, M.Concrete)
							elseif d[2] > 0 then S(x0 + 1, yy, z0 + a, CEL - 2, 1, 2, CIMENTO, M.Concrete)
							else S(x0 + 1, yy, z0 + CEL - a - 2, CEL - 2, 1, 2, CIMENTO, M.Concrete) end
						end
					end
				end
			end
			-- cruzamento de becos: poste de concreto com o emaranhado de fios
			if becoI(i) and becoJ(j) and not rua then
				local px, pz = x0 + 1, z0 + 1
				S(px, y, pz, 0.8, 12, 0.8, hex("#8d877d"), M.Concrete)
				B(px - 0.4, y + 9, pz - 0.4, 1.6, 1.4, 1.2, hex("#5a5d62"), M.Metal) -- transformador
				for _ = 1, 4 do
					local h = y + r(9.5, 11.8)
					local len = r(8, 22)
					local q = r()
					local c = if r() < 0.7 then PRETO else hex("#3a3d41")
					if q < 0.25 then B(px + 0.4, h, pz + 0.4, len, 0.08, 0.08, c, M.SmoothPlastic)
					elseif q < 0.5 then B(px + 0.4 - len, h, pz + 0.4, len, 0.08, 0.08, c, M.SmoothPlastic)
					elseif q < 0.75 then B(px + 0.4, h, pz + 0.4, 0.08, 0.08, len, c, M.SmoothPlastic)
					else B(px + 0.4, h, pz + 0.4 - len, 0.08, 0.08, len, c, M.SmoothPlastic) end
				end
			end
		end
	end

	-- ===== campinho no topo =====
	do
		local x0, z0 = 0 * CEL - CEL / 2, -2 * CEL - CEL / 2
		local y = nv(0, 0) * NIVEL
		B(x0, y, z0, 2 * CEL, 0.1, 3 * CEL, hex("#9a6a44"), M.Ground)
		for _, l in { { 0.5, 0.5, 23, 0.3 }, { 0.5, 35.2, 23, 0.3 }, { 0.5, 0.5, 0.3, 35 }, { 23.2, 0.5, 0.3, 35 }, { 0.5, 17.85, 23, 0.3 } } do
			B(x0 + l[1], y + 0.1, z0 + l[2], l[3], 0.03, l[4], BRANCO, M.SmoothPlastic)
		end
		for _, gz in { z0 + 0.8, z0 + 35.2 } do -- traves
			B(x0 + 8.5, y, gz, 0.3, 3.4, 0.3, BRANCO, M.Metal); B(x0 + 15.2, y, gz, 0.3, 3.4, 0.3, BRANCO, M.Metal)
			B(x0 + 8.5, y + 3.4, gz, 7, 0.3, 0.3, BRANCO, M.Metal)
		end
		B(x0 + 11, y + 0.1, z0 + 20, 0.8, 0.8, 0.8, BRANCO, M.SmoothPlastic) -- a bola
		table.insert(mod.loot, Vector3.new(x0 + 4, y + 0.1, z0 + 6))
	end

	-- ===== casas =====
	-- o beco da célula tem degrau subindo? (na frente de um degrau não cabe porta)
	local function temDegrau(i: number, j: number): boolean
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			if (ehBeco(i + d[1], j + d[2]) or campo(i + d[1], j + d[2])) and nv(i + d[1], j + d[2]) == nv(i, j) + 1 then return true end
		end
		return false
	end
	local function onde(x: number, y: number, z: number, graus: number): CFrame return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus), 0) end
	local function casa(x0: number, z0: number, x1: number, z1: number, y: number, ci: number, cj: number)
		local w, d = x1 - x0, z1 - z0
		local n = if r() < 0.35 then 1 elseif r() < 0.6 then 2 else 3
		local h = n * ANDAR
		local tijolo = r() < 0.45
		local parede = if tijolo then TIJOLO:Lerp(hex("#9a4a2a"), r() * 0.5) else cor(r, PINTURAS)
		local mat = if tijolo then M.Brick else M.Plaster
		-- faces que aparecem: as que dão para um beco e a do sul (de frente para a cidade)
		type Face = { eixoX: boolean, fixo: number, lado: number, a0: number, a1: number, beco: boolean }
		local faces: { Face } = {}
		local function temBeco(di: number, dj: number): boolean return ehBeco(ci + di, cj + dj) end
		table.insert(faces, { eixoX = true, fixo = z0, lado = -1, a0 = x0, a1 = x1, beco = temBeco(0, -1) })
		if temBeco(0, 1) then table.insert(faces, { eixoX = true, fixo = z1, lado = 1, a0 = x0, a1 = x1, beco = true }) end
		if temBeco(1, 0) then table.insert(faces, { eixoX = false, fixo = x1, lado = 1, a0 = z0, a1 = z1, beco = true }) end
		if temBeco(-1, 0) then table.insert(faces, { eixoX = false, fixo = x0, lado = -1, a0 = z0, a1 = z1, beco = true }) end
		local function placa(f: Face, a: number, yy: number, la: number, al: number, c: Color3, m: Enum.Material?, e: number?)
			local esp = e or 0.12
			local fz = if f.lado > 0 then f.fixo else f.fixo - esp
			if f.eixoX then B(a, yy, fz, la, al, esp, c, m) else B(fz, yy, a, esp, al, la, c, m) end
		end
		-- a porta: numa face que dá mesmo para o beco, no nível dele, sem degrau na frente
		local function cabePorta(f: Face): boolean
			local di, dj = if f.eixoX then 0 else f.lado, if f.eixoX then f.lado else 0
			local beira = if f.eixoX then cj * CEL + f.lado * CEL / 2 else ci * CEL + f.lado * CEL / 2
			return f.beco and math.abs(f.fixo - beira) < 0.3 and nv(ci + di, cj + dj) == nv(ci, cj) and not temDegrau(ci + di, cj + dj)
		end
		local aberta = n <= 2 and r() < 0.1 and #faces > 1
		local corPorta: { Color3 } = {}
		local comEscada: Face? = nil
		-- porta de ferro no vão que começa em `a`
		local function porta(f: Face, a: number, w: number, alt: number, c: Color3)
			local meio = f.fixo - f.lado * 0.25
			Portas.porta(AB, if f.eixoX then onde(a + 0.04, y, meio, 0) else onde(meio, y, a + w - 0.04, 90), w - 0.08, alt - 0.05, "ferro", c)
		end
		if aberta then
			-- casa aberta: 4 paredes (a porta no primeiro beco), laje, colchão, mesa e loot
			local f1 = faces[2]
			local dePe = false -- achou uma face com chão livre na frente? (senão fica só o vão, sem porta)
			for _, f in faces do
				if cabePorta(f) then f1, dePe = f, true; break end
			end
			local function paredeLado(eixoX: boolean, fixo: number, a0: number, a1: number, porta: boolean)
				local meio = (a0 + a1) / 2
				local function P(aa: number, bb: number, yy: number, hh: number)
					if bb - aa <= 0.05 then return end
					if eixoX then S(aa, y + yy, fixo, bb - aa, hh, 0.5, parede, mat) else S(fixo, y + yy, aa, 0.5, hh, bb - aa, parede, mat) end
				end
				if porta then
					P(a0, meio - 1.65, 0, h); P(meio + 1.65, a1, 0, h); P(meio - 1.65, meio + 1.65, 5.4, h - 5.4)
				else
					P(a0, a1, 0, h)
				end
			end
			paredeLado(true, z0, x0, x1, f1.eixoX and f1.fixo == z0)
			paredeLado(true, z1 - 0.5, x0, x1, f1.eixoX and f1.fixo == z1)
			paredeLado(false, x0, z0 + 0.5, z1 - 0.5, (not f1.eixoX) and f1.fixo == x0)
			paredeLado(false, x1 - 0.5, z0 + 0.5, z1 - 0.5, (not f1.eixoX) and f1.fixo == x1)
			S(x0, y + h, z0, w, 0.5, d, LAJE, M.Concrete)
			if dePe then local ini, fim = if f1.eixoX then f1.a0 else z0 + 0.5, if f1.eixoX then f1.a1 else z1 - 0.5; porta(f1, (ini + fim) / 2 - 1.65, 3.3, 5.4, FERRO) end
			B(x0 + 1, y, z0 + 1, 2.4, 0.5, 4.5, hex("#c9c2b5"), M.Fabric) -- colchão no chão
			S(if not f1.eixoX and f1.lado > 0 then x0 + 1 else x1 - 3.5, y, if f1.eixoX and f1.lado > 0 then z0 + 1.5 else z1 - 3.5, 2.5, 2.4, 2, MADEIRA, M.Wood) -- mesa, longe da porta
			if r() < 0.6 then table.insert(mod.loot, Vector3.new((x0 + x1) / 2, y, (z0 + z1) / 2)) end
		else
			B(x0 - 0.15, y + h, z0 - 0.15, w + 0.3, 0.35, d + 0.3, LAJE, M.Concrete) -- beirada da laje
		end
		-- portas, janelas com grade, pichação
		for _, f in faces do
			local larg = f.a1 - f.a0
			for k = 0, n - 1 do
				local yy = y + k * ANDAR
				if k == 0 and f.beco and not aberta then
					table.insert(corPorta, cor(r, VIVAS):Lerp(PRETO, 0.3)) -- a porta entra no fim, quando já se sabe da escada
				end
				local jw = math.min(1.8, larg * 0.25)
				local ja = f.a0 + larg * (if k == 0 then 0.62 else r(0.15, 0.6))
				-- janela com grade (na face sul sem beco, só nos andares de cima: é o que aparece da cidade)
				if not (aberta and k == 0) and (f.beco or (k == n - 1 and k > 0)) then
					placa(f, ja, yy + 2.4, jw, 1.6, hex("#24262a"), M.SmoothPlastic)
					placa(f, ja + jw / 2 - 0.06, yy + 2.4, 0.12, 1.6, hex("#7d8288"), M.Metal, 0.2)
				end
			end
			if f.beco and r() < 0.3 then -- pichação: manchas coloridas e o traço preto
				placa(f, f.a0 + r(0.5, larg * 0.4), y + r(0.6, 2), r(1.5, 3), r(0.8, 1.6), cor(r, VIVAS), M.SmoothPlastic, 0.05)
				placa(f, f.a0 + r(0.5, larg * 0.4), y + r(2.4, 3.6), r(2, 4), 0.25, PRETO, M.SmoothPlastic, 0.06)
			end
		end
		-- em cima da laje: caixa d'água, antena, parabólica, varal ou o andar por terminar
		local yt = y + h + (if aberta then 0.5 else 0.35)
		if r() < 0.55 then
			B(x0 + w * 0.6, yt, z0 + d * 0.5, 2.4, 2.4, 2.4, CAIXA_AGUA, M.Plastic)
		end
		if r() < 0.3 then B(x0 + 1, yt, z0 + 1, 0.15, 4.5, 0.15, hex("#8d9296"), M.Metal); B(x0 + 0.2, yt + 3.8, z0 + 1, 1.8, 0.12, 0.12, hex("#8d9296"), M.Metal) end
		if r() < 0.15 then B(x1 - 2, yt + 0.8, z0 + 0.5, 1.4, 1.4, 0.2, BRANCO, M.SmoothPlastic); B(x1 - 1.4, yt, z0 + 0.6, 0.2, 0.8, 0.2, hex("#8d9296"), M.Metal) end
		local q = r()
		if q < 0.22 and n < 3 then -- andar por terminar: colunas com vergalhão para cima
			for _, c in { { x0, z0 }, { x1 - 0.6, z1 - 0.6 } } do
				B(c[1], yt, c[2], 0.6, 2.5, 0.6, LAJE, M.Concrete)
				B(c[1] + 0.25, yt + 2.5, c[2] + 0.25, 0.1, 1.2, 0.1, FERRO, M.CorrodedMetal)
			end
		elseif q < 0.4 then -- varal com roupa
			B(x0 + 1, yt, z0 + d / 2, 0.15, 2.4, 0.15, PRETO, M.Metal); B(x1 - 1.15, yt, z0 + d / 2, 0.15, 2.4, 0.15, PRETO, M.Metal)
			B(x0 + 1, yt + 2.3, z0 + d / 2, w - 2, 0.05, 0.05, PRETO, M.SmoothPlastic)
			for k = 0, 1 do B(x0 + 2 + k * (w - 4) / 2, yt + 1.1, z0 + d / 2 - 0.05, 1.2, 1.2, 0.08, cor(r, VIVAS), M.Fabric) end
		end
		-- escada externa de concreto até a laje (casa de 1 ou 2 andares virada para um beco)
		if not aberta and n <= 2 and r() < 0.18 then
			for _, f in faces do
				if f.beco then
					comEscada = f
					local passos = h
					local larg = f.a1 - f.a0
					local passo = math.min(1, larg / passos)
					for k = 1, passos do
						local a = f.a0 + (k - 1) * passo
						if f.eixoX then S(a, y + k - 1, if f.lado > 0 then f.fixo else f.fixo - 1.4, passo, 1, 1.4, LAJE, M.Concrete)
						else S(if f.lado > 0 then f.fixo else f.fixo - 1.4, y + k - 1, a, 1.4, 1, passo, LAJE, M.Concrete) end
					end
					break
				end
			end
		end
		if not aberta and r() < 0.05 then table.insert(mod.loot, Vector3.new(x0 + w * 0.3, yt, z0 + d * 0.3)) end -- loot na laje
		if aberta then return end
		-- a porta (longe da escada de fora)
		local escolhida: Face? = nil
		for _, f in faces do
			if f ~= comEscada and cabePorta(f) then
				escolhida = f
				break
			end
		end
		local f = escolhida
		if not f then
			S(x0, y, z0, w, h, d, parede, mat) -- sem lugar para porta: maciça
			return
		end
		local E, PE, PW = 0.5, 5.6, 3.2 -- parede, pé-direito, largura da porta
		local pa = math.clamp(f.a0 + (f.a1 - f.a0) * 0.25 - 0.6, f.a0 + 0.6, f.a1 - 0.6 - PW)
		local function lado(eixoX: boolean, fixo: number, a0: number, a1: number, vaza: boolean)
			local function P(a: number, b: number, yy: number, hh: number)
				if b - a > 0.05 then if eixoX then S(a, y + yy, fixo, b - a, hh, E, parede, mat) else S(fixo, y + yy, a, E, hh, b - a, parede, mat) end end
			end
			if vaza then P(a0, pa, 0, PE); P(pa + PW, a1, 0, PE); P(pa, pa + PW, 5.4, PE - 5.4) else P(a0, a1, 0, PE) end
		end
		lado(true, z0, x0, x1, f.eixoX and f.lado < 0); lado(true, z1 - E, x0, x1, f.eixoX and f.lado > 0)
		lado(false, x0, z0 + E, z1 - E, not f.eixoX and f.lado < 0); lado(false, x1 - E, z0 + E, z1 - E, not f.eixoX and f.lado > 0)
		S(x0, y + PE, z0, w, h - PE, d, parede, mat)
		porta(f, pa, PW, 5.4, corPorta[1])
		-- dentro: colchão e um móvel na parede do fundo (a de frente para a porta)
		local g = if f.eixoX then (if f.lado > 0 then 0 else 180) else (if f.lado > 0 then 90 else -90) -- olhando para a porta
		local qm = CFrame.new((x0 + x1) / 2, y, (z0 + z1) / 2) * CFrame.Angles(0, math.rad(g), 0)
		local lx, lz = (if f.eixoX then w else d) / 2 - E, (if f.eixoX then d else w) / 2 - E
		local k = (ci * 7 + cj * 3) % 3
		if k == 0 then Moveis.gaveteiro(I, qm * CFrame.new(lx - 1.5, 0, -lz + 0.85), AB, "Cômoda", "comoda", 2.6, 2.8, 1.5, 3, MADEIRA, M.Wood)
		elseif k == 1 then Moveis.papelao(I, qm * CFrame.new(lx - 1.4, 0, -lz + 1.1), AB, 2.2, 1.5, 1.8, "papelao")
		else Moveis.gaveteiro(I, qm * CFrame.new(lx - 1.4, 0, -lz + 0.85), AB, "Armário de cozinha", "cozinha", 2.4, 3.2, 1.5, 2, hex("#c9c2b5"), M.Wood) end
		do local _, V2 = Moveis.pincel(I, qm); V2(-lx + 1.3, 0.25, -lz + 2.4, 2.3, 0.5, 4.4, hex("#c9c2b5"), M.Fabric); V2(-lx + 1.3, 0.6, -lz + 0.8, 1.6, 0.3, 0.9, BRANCO, M.Fabric, 0, 8, 0) end
	end

	-- lugares especiais (célula -> o que tem)
	local function igreja(x0: number, z0: number, y: number)
		local branco = hex("#e6e0d0")
		S(x0, y, z0, 0.6, 9, CEL, branco, M.Plaster); S(x0 + CEL - 0.6, y, z0, 0.6, 9, CEL, branco, M.Plaster)
		S(x0, y, z0 + CEL - 0.6, CEL, 9, 0.6, branco, M.Plaster)
		S(x0, y, z0, 4.4, 9, 0.6, branco, M.Plaster); S(x0 + 7.6, y, z0, 4.4, 9, 0.6, branco, M.Plaster); S(x0 + 4.4, y + 6, z0, 3.2, 3, 0.6, branco, M.Plaster)
		S(x0, y + 9, z0, CEL, 0.6, CEL, hex("#8a3a2a"), M.Slate)
		B(x0 + 1, y + 9.6, z0 + 1, CEL - 2, 1.2, CEL - 2, hex("#8a3a2a"), M.Slate); B(x0 + 3, y + 10.8, z0 + 3, CEL - 6, 1, CEL - 6, hex("#7a2e22"), M.Slate)
		B(x0 + 5.8, y + 11.8, z0 + 5.8, 0.4, 3.4, 0.4, BRANCO, M.Wood); B(x0 + 4.8, y + 13.8, z0 + 5.8, 2.4, 0.4, 0.4, BRANCO, M.Wood) -- cruz
		Portas.porta(AB, onde(x0 + 4.44, y, z0 + 0.3, 0), 3.12, 5.95, "madeira", MADEIRA)
		for k, c in { hex("#3d6e8f"), hex("#d9a43a"), hex("#b3392c") } do B(x0 - 0.1, y + 3 + k * 0.9, z0 + 4 + k, 0.12, 0.8, 0.8, c, M.Glass) end -- vitrais
		for k = 0, 2 do S(x0 + 1.5, y, z0 + 3 + k * 2.6, 3.5, 1.2, 1, MADEIRA, M.Wood); S(x0 + 7, y, z0 + 3 + k * 2.6, 3.5, 1.2, 1, MADEIRA, M.Wood) end
		S(x0 + 4, y, z0 + CEL - 3, 4, 1.4, 1.6, branco, M.Marble) -- altar
		table.insert(mod.loot, Vector3.new(x0 + 6, y, z0 + 2.5))
	end
	local function bar(x0: number, z0: number, y: number)
		-- aberto para a rua (lado +X): balcão, geladeira, mesas e cadeiras de plástico, o letreiro BAR
		local parede = hex("#e0c86a")
		S(x0, y, z0, 0.6, 8, CEL, parede, M.Plaster); S(x0, y, z0, CEL, 8, 0.6, parede, M.Plaster); S(x0, y, z0 + CEL - 0.6, CEL, 8, 0.6, parede, M.Plaster)
		S(x0, y + 8, z0, CEL, 0.5, CEL, LAJE, M.Concrete)
		B(x0 + CEL, y + 6.6, z0, 2, 0.3, CEL, hex("#b3392c"), M.Fabric) -- toldo
		S(x0 + 1, y, z0 + 1, 1.2, 3.4, CEL - 2, MADEIRA, M.Wood) -- balcão
		S(x0 + 0.7, y, z0 + 1, 0.3, 6, 2.4, BRANCO, M.Metal) -- geladeira
		for _, m in { { 5, 3 }, { 8, 8 } } do
			B(x0 + m[1], y, z0 + m[2], 2, 2.2, 2, BRANCO, M.Plastic)
			for _, c in { { -1, 0.5 }, { 2.2, 0.5 } } do B(x0 + m[1] + c[1], y, z0 + m[2] + c[2], 0.8, 1.6, 1, hex("#b3392c"), M.Plastic) end
		end
		Moveis.papelao(I, onde(x0 + 9.6, y, z0 + 2, 80), AB, 2.2, 1.5, 1.8, "cozinha")
		for k = 1, 3 do B(x0 + 1.2, y + 3.4, z0 + 2 + k * 2, 0.3, 0.8, 0.3, hex("#4a7a3a"), M.Glass) end -- garrafas
		-- letreiro na frente do toldo (olhando para +X): placa e as letras em pixel
		B(x0 + CEL + 0.1, y + 7, z0 + 3, 0.2, 1.8, 6, BRANCO, M.SmoothPlastic)
		local function px(a: number, b: number, w: number) B(x0 + CEL + 0.3, y + 7.15 + b * 0.3, z0 + 3.5 + a * 0.3, 0.1, 0.3, w * 0.3, hex("#b3392c"), M.SmoothPlastic) end
		for lin, t in { "11000100110", "10101010101", "11001110110", "10101010101", "11001010101" } do -- B A R
			local col = 1
			while col <= #t do
				if string.sub(t, col, col) == "1" then
					local c1 = col
					while c1 < #t and string.sub(t, c1 + 1, c1 + 1) == "1" do c1 += 1 end
					px(#t - c1, 5 - lin, c1 - col + 1)
					col = c1 + 1
				else
					col += 1
				end
			end
		end
		table.insert(mod.loot, Vector3.new(x0 + 3, y, z0 + 6))
	end
	local ESPECIAIS: { [string]: (number, number, number) -> () } = { ["4,-6"] = igreja, ["2,-4"] = bar }

	for i = -NI, NI do
		for j = -NJ, NJ do
			if ehBeco(i, j) or campo(i, j) or not habitado(i, j) then continue end
			local x0, z0 = i * CEL - CEL / 2, j * CEL - CEL / 2
			local y = nv(i, j) * NIVEL
			local esp = ESPECIAIS[i .. "," .. j]
			if esp then
				esp(x0, z0, y)
			elseif r() < 0.4 then -- duas casas na mesma célula
				if r() < 0.5 then
					casa(x0 + 0.1, z0 + 0.1, x0 + 5.95, z0 + CEL - 0.1, y, i, j); casa(x0 + 6.05, z0 + 0.1, x0 + CEL - 0.1, z0 + CEL - 0.1, y, i, j)
				else
					casa(x0 + 0.1, z0 + 0.1, x0 + CEL - 0.1, z0 + 5.95, y, i, j); casa(x0 + 0.1, z0 + 6.05, x0 + CEL - 0.1, z0 + CEL - 0.1, y, i, j)
				end
			else
				casa(x0 + 0.1, z0 + 0.1, x0 + CEL - 0.1, z0 + CEL - 0.1, y, i, j)
			end
		end
	end

	-- ===== a entrada: asfalto até a rua da cidade, barricada de pneus, carro queimado e "MORRO" no muro =====
	local ez = FavelaModelo.ENTRADA_Z
	local rx = FavelaModelo.RUA_X - CEL / 2
	S(rx - 2, -0.15, ez - 52, CEL + 4, 0.2, 52, ASFALTO, M.Asphalt)
	B(rx + CEL / 2 - 0.25, 0.05, ez - 52, 0.5, 0.02, 52, hex("#c9a23a"), M.SmoothPlastic)
	for k = 0, 5 do
		for h = 0, (k % 3) do B(rx - 8 + (k % 3) * 1.6, h * 0.7, ez - 6 - math.floor(k / 3) * 1.8, 1.5, 0.7, 1.5, PRETO, M.SmoothPlastic) end
	end
	S(rx + CEL + 2, 0.5, ez - 14, 4.2, 1.6, 9, hex("#3a302a"), M.CorrodedMetal); S(rx + CEL + 2.2, 2.1, ez - 11.5, 3.8, 1.3, 4.5, hex("#2a2420"), M.CorrodedMetal)
	S(rx - 22, 0, ez - 1.2, 16, 5, 1, hex("#c9c2b5"), M.Concrete) -- muro com o nome
	letreiro("MORRO", rx - 14, 0.8, ez - 1.2, 0.65, hex("#b3392c"))
	B(rx - 21.5, 4.4, ez - 1.3, 15, 0.3, 0.1, hex("#3d6e8f"), M.SmoothPlastic)
	Portas.limparVaos(mod.visual, AB)
	return mod
end

return FavelaModelo
