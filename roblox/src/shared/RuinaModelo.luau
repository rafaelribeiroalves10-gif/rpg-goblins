--!strict
-- Prédios caídos (ruínas grandes) para ENTRAR e achar loot, em blocos (1 unidade = 1 stud; origem no chão, no meio do
-- corpo do prédio; frente = +Z). Mesmo formato do PredioModelo: solido (colide), visual (enfeite), escadas, loot.
-- Tudo com folga para a câmera de 3ª pessoa: andares de 12 a 14 studs, corredores de 8 a 20, portas de 4 x 9,
-- lances de escada de 6 de largura. Detalhes em pixel: móveis montados peça a peça, letreiros e ícones, manchas,
-- luminárias, cortinas, sacadas, vergalhões, fios pendurados.
--   hotel:    8 andares de 14 (112 de altura): corredor de carpete com luminárias, quartos de 12 x 12/16 (cama de
--             casal com travesseiros e colcha, criado-mudo com abajur, rack com TV, armário em pé ou tombado, tapete,
--             quadro, cortinas), sacada em cada quarto da frente, porta do elevador, placa de saída e o número do
--             andar pintado na escada. Saguão com recepção (quadro de chaves), sofás, colunas e o lustre caído.
--             Do 3º andar para cima a metade direita desabou em degraus (lajes quebradas com vergalhões, pedaços de
--             laje pendurados, fios) e virou um morro de entulho até o terraço do 3º (y = 28): sobe e entra pela beirada.
--   torre:    10 andares de 14 tombados e DEITADOS (140 de comprido, seção 28 x 28). As lajes viraram paredes com um
--             buraco de passagem (piso de um lado, luminária do outro), as janelas viraram claraboias e vãos deitados
--             nas laterais (a fileira de baixo dá para pular para dentro), as sacadas viraram aletas para fora. Móveis
--             caídos (cama de lado, geladeira deitada, mesa de pernas para cima...), mezaninos (sobe pelo armário),
--             canos correndo pelo teto. O toco da base ficou de pé ("SOS" pichado) com entulho em degraus até a laje;
--             um carro esmagado e o poste torto do lado.
--   shopping: 3 pisos de 12, átrio de 32 x 24 com DUAS escadas em U até o telhado, guarda-corpo, fonte seca com árvore
--             morta e a claraboia caída. Lojas de 8 a 12 de largura, cada uma com placa e ícone em pixel e o interior
--             do tipo (roupas com araras e manequim, eletrônicos, farmácia, lanchonete com cardápio, mercado com
--             gôndolas e carrinho, livraria, brinquedos, joalheria); umas fechadas, outras com a porta de enrolar meio
--             abaixada. Praça de alimentação, quiosques, caixa eletrônico, depósitos nos cantos, ar-condicionado no
--             telhado, estacionamento. O canto da frente à direita desabou "em panqueca": rampa de lajes até o 1º piso.
-- O sorteio é fixo (semente), então o jogo e a galeria montam igual.
local Types = require(script.Parent.Types)
local Moveis = require(script.Parent.MoveisModelo)
local Portas = require(script.Parent.PortasModelo)

type Caixa = Types.Caixa
export type Modelo = { solido: { Caixa }, visual: { Caixa }, escadas: { Caixa }, loot: { Vector3 }, movel: Moveis.Lista?, abrir: Moveis.Abres?, cunhas: { Types.Cunha }?, carros: { any }? }
type Fn = (number, number, number, number, number, number, Color3, Enum.Material?) -> ()
type Abertura = { a: number, l: number, b: number, h: number } -- centro ao longo da parede, largura, base, altura
type Sorteio = (number?, number?) -> number

local RuinaModelo = {}

local hex = Color3.fromHex
local M = Enum.Material
local FERRO = hex("#5a3a26")
local CINZAS = { hex("#8d877d"), hex("#a39c90"), hex("#6f6a63"), hex("#b5ad9f"), hex("#7b746a") }
local SUJEIRA = { hex("#6e655a"), hex("#5a5248"), hex("#7d7466"), hex("#4f5a44"), hex("#3e3a34") }
local VIVAS = { hex("#b3392c"), hex("#3d6e8f"), hex("#d9a43a"), hex("#4f7a3a"), hex("#7a4a8a"), hex("#c96a2a"), hex("#2f8a7a") }
local MADEIRA, MADEIRA2, MADEIRA3 = hex("#6a4e3a"), hex("#4c3b2e"), hex("#8a6a4a")
local BRANCO, PRETO, METAL = hex("#e4e0d6"), hex("#1c1c1e"), hex("#7d8288")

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

local function novo(): (Modelo, Fn, Fn, Moveis.Lista, Moveis.Abres)
	local I: Moveis.Lista, AB: Moveis.Abres = {}, {}
	local mod: Modelo = { solido = {}, visual = {}, escadas = {}, loot = {}, movel = I, abrir = AB }
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	return mod, B, S, I, AB
end

-- parede reta de a0 a a1 com aberturas. eixoX: corre em X (ocupa z = fixo .. fixo + esp); senão corre em Z
local function parede(S: Fn, eixoX: boolean, fixo: number, a0: number, a1: number, y: number, H: number, esp: number, ab: { Abertura }, c: Color3, mat: Enum.Material?)
	local function P(a: number, yy: number, len: number, h: number)
		if len <= 0.05 or h <= 0.05 then return end
		if eixoX then S(a, yy, fixo, len, h, esp, c, mat) else S(fixo, yy, a, esp, h, len, c, mat) end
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
local function laje(S: Fn, x0: number, z0: number, cel: number, y: number, esp: number, g: { { boolean } }, c: Color3, mat: Enum.Material?)
	for j, fila in g do
		local i = 1
		while i <= #fila do
			if fila[i] then
				local i1 = i
				while i1 < #fila and fila[i1 + 1] do i1 += 1 end
				S(x0 + (i - 1) * cel, y, z0 + (j - 1) * cel, (i1 - i + 1) * cel, esp, cel, c, mat)
				i = i1 + 1
			else
				i += 1
			end
		end
	end
end

-- placa fina encostada numa face de parede. eixoX: a parede corre em X e a face fica em z = face; lado: para onde a
-- face olha (+1 / -1). a/y: canto de baixo, w/h: largura e altura, e: espessura (para fora da face)
local function pinta(B: Fn, eixoX: boolean, face: number, lado: number, a: number, y: number, w: number, h: number, c: Color3, mat: Enum.Material?, e: number?)
	local esp = e or 0.06
	local f = if lado > 0 then face else face - esp
	if eixoX then B(a, y, f, w, h, esp, c, mat) else B(f, y, a, esp, h, w, c, mat) end
end

-- manchas, mofo e sujeira numa face
local function manchas(B: Fn, r: Sorteio, eixoX: boolean, face: number, lado: number, a0: number, a1: number, y0: number, y1: number, n: number)
	for _ = 1, n do
		local w, h = r(0.5, 2.2), r(0.4, 1.8)
		if a1 - a0 > w and y1 - y0 > h then
			pinta(B, eixoX, face, lado, r(a0, a1 - w), r(y0, y1 - h), w, h, cor(r, SUJEIRA), M.SmoothPlastic, 0.04)
		end
	end
end

-- quadro na parede: moldura e 2 manchas de cor (paisagem em pixel)
local function quadro(B: Fn, r: Sorteio, eixoX: boolean, face: number, lado: number, a: number, y: number)
	pinta(B, eixoX, face, lado, a, y, 2.6, 2, MADEIRA2, M.Wood, 0.1)
	pinta(B, eixoX, face + lado * 0.1, lado, a + 0.3, y + 0.9, 2, 0.8, cor(r, VIVAS), M.SmoothPlastic, 0.03)
	pinta(B, eixoX, face + lado * 0.1, lado, a + 0.3, y + 0.3, 2, 0.6, cor(r, VIVAS), M.SmoothPlastic, 0.03)
end

-- desenho em pixel (linhas de "0"/"1"), juntando os "1" seguidos de cada linha numa peça só
local function pixels(B: Fn, linhas: { string }, eixoX: boolean, face: number, lado: number, ac: number, y: number, p: number, c: Color3)
	local n = #linhas
	local larg = #linhas[1] * p
	local s = if eixoX then lado else -lado -- para onde se lê (direita de quem olha)
	for lin = 1, n do
		local t = linhas[lin]
		local col = 1
		while col <= #t do
			if string.sub(t, col, col) == "1" then
				local c1 = col
				while c1 < #t and string.sub(t, c1 + 1, c1 + 1) == "1" do c1 += 1 end
				local off = (col - 1) * p - larg / 2
				local w = (c1 - col + 1) * p
				local a = if s > 0 then ac + off else ac - off - w
				pinta(B, eixoX, face, lado, a, y + (n - lin) * p, w, p, c, M.SmoothPlastic, p * 0.5)
				col = c1 + 1
			else
				col += 1
			end
		end
	end
end

-- fonte 3x5 (letreiros e números)
local FONTE: { [string]: { string } } = {
	A = { "010", "101", "111", "101", "101" }, B = { "110", "101", "110", "101", "110" }, C = { "111", "100", "100", "100", "111" },
	D = { "110", "101", "101", "101", "110" }, E = { "111", "100", "110", "100", "111" }, F = { "111", "100", "110", "100", "100" },
	G = { "111", "100", "101", "101", "111" }, H = { "101", "101", "111", "101", "101" }, I = { "111", "010", "010", "010", "111" },
	L = { "100", "100", "100", "100", "111" }, M = { "101", "111", "111", "101", "101" }, N = { "110", "101", "101", "101", "101" },
	O = { "111", "101", "101", "101", "111" }, P = { "111", "101", "111", "100", "100" }, R = { "110", "101", "110", "101", "101" },
	S = { "111", "100", "111", "001", "111" }, T = { "111", "010", "010", "010", "010" }, U = { "101", "101", "101", "101", "111" },
	["1"] = { "010", "110", "010", "010", "111" }, ["2"] = { "111", "001", "111", "100", "111" }, ["3"] = { "111", "001", "011", "001", "111" },
	["4"] = { "101", "101", "111", "001", "001" }, ["5"] = { "111", "100", "111", "001", "111" }, ["6"] = { "111", "100", "111", "101", "111" },
	["7"] = { "111", "001", "001", "010", "010" }, ["8"] = { "111", "101", "111", "101", "111" }, ["9"] = { "111", "101", "111", "001", "111" },
}
-- texto numa face (letras de p studs, centrado em ac); faltam = letras que caíram
local function letreiro(B: Fn, txt: string, eixoX: boolean, face: number, lado: number, ac: number, y: number, p: number, c: Color3, faltam: { [number]: boolean })
	local n = #txt
	local s = if eixoX then lado else -lado
	local larg = (n * 4 - 1) * p
	for i = 1, n do
		local g = FONTE[string.sub(txt, i, i)]
		if g and not faltam[i] then
			local meio = ((i - 1) * 4 + 1.5) * p - larg / 2
			pixels(B, g, eixoX, face, lado, ac + s * meio, y, p, c)
		end
	end
end

-- pedaços de concreto soltos numa área (os grandes colidem)
local function entulho(B: Fn, S: Fn, r: Sorteio, x0: number, z0: number, x1: number, z1: number, y: number, n: number)
	for _ = 1, n do
		local sx, sy, sz = r(0.6, 3.4), r(0.3, 1.6), r(0.6, 3.4)
		local x, z = r(x0, math.max(x0, x1 - sx)), r(z0, math.max(z0, z1 - sz))
		local c = cor(r, CINZAS)
		if sx * sz > 5 then S(x, y, z, sx, sy, sz, c, M.Concrete) else B(x, y, z, sx, sy, sz, c, M.Concrete) end
	end
end

-- vergalhões saindo de uma beirada quebrada (eixoX: beirada correndo em X, em z = fixo; sinal: para onde saem)
local function ferros(B: Fn, r: Sorteio, eixoX: boolean, fixo: number, a0: number, a1: number, y: number, comp: number, sinal: number)
	local a = a0 + r(0.3, 1.2)
	while a < a1 do
		local L = r(0.6, comp)
		local yy = y + r(-0.4, 0.3)
		local o = if sinal > 0 then fixo else fixo - L
		if eixoX then B(a, yy, o, 0.14, 0.14, L, FERRO, M.CorrodedMetal) else B(o, yy, a, L, 0.14, 0.14, FERRO, M.CorrodedMetal) end
		a += r(0.8, 2.2)
	end
end

-- fios pendurados do teto
local function fios(B: Fn, r: Sorteio, x0: number, x1: number, z0: number, z1: number, yTeto: number, n: number)
	for _ = 1, n do
		local h = r(1.5, 4.5)
		B(r(x0, x1), yTeto - h, r(z0, z1), 0.1, h, 0.1, if r() < 0.5 then PRETO else hex("#8a3a2a"), M.SmoothPlastic)
	end
end

-- luminária de teto (às vezes caída, pendurada pelo fio)
local function lampada(B: Fn, r: Sorteio, x: number, yTeto: number, z: number)
	if r() < 0.22 then
		B(x, yTeto - 3, z, 0.1, 3, 0.1, PRETO, M.SmoothPlastic)
		B(x - 0.9, yTeto - 3.5, z - 0.4, 1.8, 0.5, 0.8, hex("#d8d4c8"), M.SmoothPlastic)
	else
		B(x - 1.1, yTeto - 0.3, z - 0.5, 2.2, 0.3, 1, hex("#bdb8ac"), M.SmoothPlastic)
		B(x - 0.9, yTeto - 0.36, z - 0.3, 1.8, 0.06, 0.6, hex("#f2ecd0"), M.SmoothPlastic)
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
	if t < 0.18 then
		P(S, a0, y + o.b, o.l, o.h, vidro, M.Glass)
		P(B, a0 + o.l / 2 - 0.1, y + o.b, 0.2, o.h, hex("#3a3d41"), M.Metal) -- caixilho do meio
	elseif t < 0.3 then
		for k = 0, 3 do P(S, a0 - 0.2, y + o.b + 0.4 + k * (o.h / 4), o.l + 0.4, o.h / 4 - 0.4, MADEIRA3:Lerp(PRETO, k * 0.08), M.WoodPlanks) end
	elseif t < 0.65 then
		P(B, a0, y + o.b, o.l * r(0.2, 0.4), o.h * r(0.25, 0.55), vidro, M.Glass)
		P(B, a0 + o.l * r(0.6, 0.8), y + o.b + o.h * r(0.6, 0.8), o.l * 0.2, o.h * 0.2, vidro, M.Glass)
	end
end

-- escada em U de 12 (X) x 16 (Z) a partir de x = sx, com a boca em z = e (onde se entra embaixo, na metade
-- sx..sx+6, e se chega em cima, na metade sx+6..sx+12) e o poço indo para o lado d (+1 / -1). Degraus de 1 de
-- altura e 1,5 de piso; H par. A laje de cima precisa de buraco no poço inteiro.
local function escada(S: Fn, B: Fn, sx: number, e: number, d: number, y: number, H: number, c: Color3)
	local n = H // 2
	local function Z(a: number, b: number): (number, number)
		local z0, z1 = e + d * a, e + d * b
		return math.min(z0, z1), math.abs(z1 - z0)
	end
	local focinho = c:Lerp(PRETO, 0.35)
	for k = 1, n do
		local z, t = Z((k - 1) * 1.5, k * 1.5)
		S(sx, y + k - 1, z, 6, 1, t, c, M.Concrete)
		B(sx, y + k - 0.04, if d > 0 then z else z + t - 0.3, 6, 0.08, 0.3, focinho, M.Concrete)
		z, t = Z((n - k) * 1.5, (n - k + 1) * 1.5)
		S(sx + 6, y + n + k - 1, z, 6, 1, t, c, M.Concrete)
		B(sx + 6, y + n + k - 0.04, if d > 0 then z + t - 0.3 else z, 6, 0.08, 0.3, focinho, M.Concrete)
	end
	local z, t = Z(n * 1.5, 16)
	S(sx, y + n - 1, z, 12, 1, t, c, M.Concrete) -- patamar
	z, t = Z(0, n * 1.5)
	S(sx + 5.8, y, z, 0.4, n + 1, t, c:Lerp(PRETO, 0.15), M.Concrete) -- mureta do meio
	B(sx + 5.7, y + n + 1, z, 0.6, 0.25, t, FERRO, M.Metal) -- corrimão
end

-- ===================================== HOTEL =====================================
function RuinaModelo.hotel(): Modelo
	local mod, B, S, _, AB = novo()
	local r = sorteador(31)
	local H, N = 14, 8 -- altura do andar e andares
	local fach, faixa, interna = hex("#cdb79c"), hex("#a8957c"), hex("#c4b8a2")
	local piso, carpete, vidro = hex("#8a8178"), hex("#6b3a35"), hex("#5b6b70")
	local papel = hex("#9c7f62") -- faixa do papel de parede
	-- até onde (x) cada andar existe; do 3º para cima a metade direita caiu em degraus (a frente vai mais longe)
	local CORTE: { [number]: number } = { [0] = 36, 36, 12, 12, 0, -12, -12, -12 }
	local function lim(f: number, z: number): number
		local c = CORTE[f] or -36
		if f >= 2 and z > 2 then c += 8 end
		return math.min(c, 36)
	end
	-- lajes: a laje f é o teto do andar f-1 (existe até onde ele existe), com o poço da escada e uns buracos
	local lajes: { [number]: { { boolean } } } = {}
	for f = 1, N do
		lajes[f] = grade(18, 9, function(i, j)
			local x1, zc = -36 + i * 4, -18 + (j - 0.5) * 4
			if x1 > lim(f - 1, zc) then return false end
			if i <= 3 and j <= 4 then return false end -- poço da escada
			if f >= 2 and not (i <= 4 and j <= 6) and r() < 0.06 then return false end
			return true
		end)
		laje(S, -36, -18, 4, f * H - 1, 1, lajes[f], piso, M.Concrete)
	end
	local function chao(f: number, x: number, z: number): boolean
		if f == 0 then return true end
		local fila = lajes[f][math.floor((z + 18) / 4) + 1]
		return fila ~= nil and fila[math.floor((x + 36) / 4) + 1] == true
	end
	-- piso do saguão em xadrez
	S(-36, 0, -18, 72, 0.2, 36, hex("#b8ad9c"), M.Marble)
	for i = 0, 17 do
		for j = 0, 8 do
			if (i + j) % 2 == 0 and not (i < 3 and j < 4) then B(-36 + i * 4, 0.2, -18 + j * 4, 4, 0.03, 4, hex("#8f8676"), M.Marble) end
		end
	end

	local cand: { [number]: { Vector3 } } = {}
	for f = 0, N - 1 do
		local y = f * H
		local hi = H - 1
		local alto = if f == N - 1 then H + 1.5 else H
		cand[f] = {}
		local lF, lT = lim(f, 18), lim(f, -18)
		local fimF = if lF >= 36 then 37 else lF
		local fimT = if lT >= 36 then 37 else lT
		-- ===== fachadas =====
		local ab: { Abertura } = {}
		for _, cx in { -30, -18, -6, 6, 18, 30 } do
			if f == 0 then
				if cx == -6 then table.insert(ab, { a = 0, l = 12, b = 0, h = 10 })
				elseif cx ~= 6 then table.insert(ab, { a = cx, l = 7, b = 1.5, h = 8 }) end
			elseif cx == -30 then
				table.insert(ab, { a = cx, l = 4, b = 3, h = 6 })
			else
				table.insert(ab, { a = cx - 2.5, l = 4, b = 0, h = 9 }) -- porta da sacada
				table.insert(ab, { a = cx + 3, l = 4, b = 3, h = 6 })
			end
		end
		parede(S, true, 18, -37, fimF, y, alto, 1, ab, fach, M.Concrete)
		for _, o in ab do
			if o.b > 0 and o.a + o.l / 2 < fimF then vidraca(B, S, r, true, 18, 1, o, y, vidro) end
		end
		ab = {}
		for _, cx in { -18, -6, 6, 18, 30 } do
			if f == 0 then table.insert(ab, { a = cx, l = 6, b = 2, h = 7 })
			else table.insert(ab, { a = cx - 3, l = 4, b = 3, h = 6 }); table.insert(ab, { a = cx + 3, l = 4, b = 3, h = 6 }) end
		end
		table.insert(ab, { a = -30, l = 4, b = 7.5, h = 4 }) -- janelinha da escada
		parede(S, true, -19, -37, fimT, y, alto, 1, ab, fach, M.Concrete)
		for _, o in ab do
			if o.a + o.l / 2 < fimT then vidraca(B, S, r, true, -19, 1, o, y, vidro) end
		end
		ab = { { a = -10, l = 4, b = 7.5, h = 4 }, { a = 12, l = 5, b = 3, h = 6 } }
		parede(S, false, -37, -18, 18, y, alto, 1, ab, fach, M.Concrete)
		for _, o in ab do vidraca(B, S, r, false, -37, 1, o, y, vidro) end
		if lT >= 36 and lF >= 36 then S(36, y, -18, 1, H, 36, fach, M.Concrete) end -- lado direito (enterrado no entulho)
		-- faixa na altura da laje, manchas e escorridos na fachada
		if f >= 1 then
			B(-37.3, y - 0.8, 19, fimF + 37.3, 0.8, 0.35, faixa, M.Concrete)
			B(-37.3, y - 0.8, -19.35, fimT + 37.3, 0.8, 0.35, faixa, M.Concrete)
		end
		manchas(B, r, true, 19, 1, -36, fimF - 1, y + 0.5, y + H - 1, 4)
		manchas(B, r, true, -19, -1, -36, fimT - 1, y + 0.5, y + H - 1, 3)
		-- ===== escada (do último andar vai ao telhado), com o número do andar pintado =====
		escada(S, B, -36, -2, -1, y, H, hex("#9a9286"))
		parede(S, false, -24, -18, -2, y, hi, 0.4, {}, interna, M.Plaster) -- parede do poço
		letreiro(B, tostring(f + 1), false, -24, -1, -12, y + 7, 0.6, hex("#b3392c"), {})
		pinta(B, false, -36, 1, 0.5, y + 9.5, 2.2, 1, hex("#2f8a4a"), M.SmoothPlastic, 0.15) -- placa SAÍDA
		pinta(B, false, -35.85, 1, 1.2, y + 9.7, 0.8, 0.6, BRANCO, M.SmoothPlastic, 0.05)
		-- ===== elevador (o quarto da frente à esquerda é o poço dele) =====
		parede(S, false, -24.2, 6.2, 18, y, hi, 0.4, {}, interna, M.Plaster)
		pinta(B, true, 5.8, -1, -33, y, 6, 9.6, hex("#3a3d41"), M.Metal, 0.15) -- batente
		pinta(B, true, 5.65, -1, -32.4, y, 2.4, 9, hex("#8d9296"), M.Metal, 0.1)
		pinta(B, true, 5.65, -1, -29.4, y, 1.8, 9, hex("#8d9296"), M.Metal, 0.1) -- uma folha forçada (vão escuro)
		pinta(B, true, 5.65, -1, -30, y, 0.6, 9, PRETO, M.SmoothPlastic, 0.12)
		if f == 0 then
			-- ===== saguão =====
			parede(S, true, 5.8, -36, -24, y, hi, 0.4, {}, interna, M.Plaster)
			S(-10, 0.2, -13, 14, 3.6, 2.4, MADEIRA, M.Wood) -- balcão da recepção
			B(-10.2, 3.8, -13.2, 14.4, 0.25, 2.8, hex("#3a2a20"), M.Wood)
			for k = 0, 3 do B(-9.5 + k * 3.4, 0.6, -10.62, 2.6, 2.6, 0.06, MADEIRA3, M.Wood) end
			B(-6, 4.05, -12.6, 1.6, 1.2, 0.2, PRETO, M.SmoothPlastic); B(-5.6, 4.3, -12.45, 0.8, 0.6, 0.05, hex("#3d6e8f"), M.SmoothPlastic)
			B(0, 4.05, -12.2, 0.5, 0.3, 0.5, hex("#d9a43a"), M.Metal) -- campainha
			pinta(B, true, -18, 1, -10, 4, 9, 3.4, MADEIRA2, M.Wood, 0.15) -- quadro de chaves
			for k = 0, 7 do pinta(B, true, -17.85, 1, -9.3 + k * 1.05, 5.6 + (k % 2) * 0.9, 0.3, 0.6, hex("#d9a43a"), M.Metal, 0.08) end
			for _, sf in { { 10, 8, 0 }, { 10, -4, 1 } } do -- sofás com almofadas, de frente um para o outro
				local sx, sz, vira = sf[1], sf[2], sf[3]
				S(sx, 0.2, sz, 8, 1.6, 3, hex("#5a2e2a"), M.Fabric)
				S(sx, 1.8, if vira == 1 then sz else sz + 2.2, 8, 2, 0.8, hex("#4a2522"), M.Fabric)
				for k = 0, 2 do B(sx + 0.4 + k * 2.6, 1.8, sz + 0.4, 2.2, 0.4, 2, hex("#6e3a34"), M.Fabric) end
			end
			S(12, 0.2, 3.2, 4, 1.4, 2, MADEIRA3, M.Wood); B(9, 0.2, 1, 10, 0.05, 6, hex("#6b5a3a"), M.Fabric) -- mesinha e tapete
			for _, c in { { -16, 8 }, { 16, 8 }, { -16, -6 }, { 24, -6 } } do -- colunas com capitel
				S(c[1] - 1, 0.2, c[2] - 1, 2, hi - 0.2, 2, faixa, M.Concrete)
				B(c[1] - 1.3, hi - 1, c[2] - 1.3, 2.6, 1, 2.6, fach, M.Concrete)
				B(c[1] - 1.3, 0.2, c[2] - 1.3, 2.6, 0.8, 2.6, fach, M.Concrete)
			end
			for _, v in { { 30, 14 }, { -20, 14 }, { 30, -14 } } do -- vasos com planta seca
				S(v[1] - 0.9, 0.2, v[2] - 0.9, 1.8, 2, 1.8, hex("#7a4a32"), M.Concrete)
				B(v[1] - 0.2, 2.2, v[2] - 0.2, 0.4, 2.4, 0.4, hex("#5a4a2a"), M.Wood); B(v[1] - 1, 3.8, v[2] - 0.2, 2, 0.3, 0.4, hex("#6a5a30"), M.Wood)
			end
			-- lustre caído no meio do saguão
			for k = 0, 9 do
				B(r(-3, 3), 0.2, r(0, 6), r(0.3, 0.9), r(0.2, 0.6), r(0.3, 0.9), if k % 3 == 0 then hex("#c9a23a") else hex("#cfe0e6"), if k % 3 == 0 then M.Metal else M.Glass)
			end
			B(-1, 0.2, 2, 2, 0.5, 2, hex("#c9a23a"), M.Metal); B(-0.05, 0.7, 2.95, 0.1, hi - 0.9, 0.1, PRETO, M.SmoothPlastic)
			-- marquise e letreiro (o E caiu na calçada)
			S(-10, 10.5, 19, 20, 0.8, 6, faixa, M.Concrete)
			B(-10, 10.3, 24.6, 20, 0.2, 0.4, hex("#3a3d41"), M.Metal)
			letreiro(B, "HOTEL", true, 24.6, 1, 0, 11.3, 1, hex("#b3392c"), { [4] = true })
			B(8, 0, 27, 3.4, 0.6, 5, hex("#b3392c"), M.SmoothPlastic)
			-- porta giratória quebrada
			for k = 0, 3 do B(-2.5 + k * 1.6, 0.2, 18.2 + (k % 2) * 0.8, 0.15, 9.5, 1.2, hex("#3a3d41"), M.Metal) end
			for _, lp in { { -2, -15 }, { 14, 12 }, { 28, -10 } } do table.insert(cand[0], Vector3.new(lp[1], 0.2, lp[2])) end
			for _, lx in { -12, 0, 12, 24 } do for _, lz in { -8, 8 } do lampada(B, r, lx, hi, lz) end end
		else
			-- ===== corredor (z -2..6): carpete, faixa de papel de parede, rodapé, luminárias =====
			local lc = lim(f, 0)
			local portas: { Abertura } = {}
			for _, cx in { -18, -6, 6, 18, 30 } do table.insert(portas, { a = cx, l = 4, b = 0, h = 9 }) end
			parede(S, true, -2.2, -24, lc, y, hi, 0.4, portas, interna, M.Plaster)
			for k, cx in { -18, -6, 6, 18, 30 } do if cx + 2.2 < lc then Portas.porta(AB, CFrame.new(cx - 1.95, y, -2), 3.9, 8.95, "madeira", MADEIRA, { aberta = (k + f) % 4 == 0 }) end end
			portas = {}
			for _, cx in { -18, -6, 6, 18, 30 } do table.insert(portas, { a = cx, l = 4, b = 0, h = 9 }) end
			local lcf = lim(f, 4)
			parede(S, true, 5.8, -36, lcf, y, hi, 0.4, portas, interna, M.Plaster)
			for k, cx in { -18, -6, 6, 18, 30 } do if cx + 2.2 < lcf then Portas.porta(AB, CFrame.new(cx - 1.95, y, 6), 3.9, 8.95, "madeira", MADEIRA, { aberta = (k + f) % 4 == 2 }) end end
			if lc > -24 then
				B(-36, y, -1.8, lc + 36, 0.06, 7.6, carpete, M.Fabric)
				for x = -32, lc - 2, 4 do B(x, y + 0.06, 1.6, 0.8, 0.03, 0.8, hex("#c9a23a"), M.Fabric) end -- losangos do carpete
				for _, fc in { { -1.8, 1 }, { 5.8, -1 } } do
					local ini = if fc[2] > 0 then -24 else -24.2
					local fim = if fc[2] > 0 then lc else lcf
					if fim > ini then
						pinta(B, true, fc[1], fc[2], ini, y, fim - ini, 0.5, MADEIRA2, M.Wood, 0.08) -- rodapé
						pinta(B, true, fc[1], fc[2], ini, y + 3.2, fim - ini, 0.35, papel, M.Plaster, 0.05)
						manchas(B, r, true, fc[1], fc[2], ini, fim, y + 0.6, y + hi - 0.5, 3)
					end
				end
				for x = -18, lc - 2, 8 do lampada(B, r, x, y + hi, 2) end
				if lc > 4 then -- extintor numa caixa vermelha
					pinta(B, true, -1.8, 1, 0, y + 3, 1.2, 2.4, hex("#a8281e"), M.SmoothPlastic, 0.3)
					pinta(B, true, -1.5, 1, 0.2, y + 3.2, 0.8, 1.4, hex("#d84a3a"), M.SmoothPlastic, 0.2)
				end
				entulho(B, S, r, -20, -1.5, lc - 1, 5.5, y, 3)
			end
			-- divisões dos quartos
			for _, bx in { -12, 0, 12, 24 } do
				if bx < lim(f, -8) - 0.5 and r() > 0.08 then parede(S, false, bx - 0.2, -18, -2.2, y, hi, 0.4, {}, interna, M.Plaster) end
				if bx < lim(f, 12) - 0.5 and r() > 0.08 then parede(S, false, bx - 0.2, 6.2, 18, y, hi, 0.4, {}, interna, M.Plaster) end
			end
			-- ===== quartos =====
			local quartos: { { number } } = {}
			for _, q in { { -24, -12 }, { -12, 0 }, { 0, 12 }, { 12, 24 }, { 24, 36 } } do
				table.insert(quartos, { q[1], q[2], 6.2, 18, 1 })
				table.insert(quartos, { q[1], q[2], -18, -2.2, -1 })
			end
			local colchas = { hex("#7a2e2a"), hex("#2e4a6a"), hex("#5a6a3a"), hex("#8a6a2a"), hex("#6a3a5a") }
			for _, q in quartos do
				local x0, x1, z0, z1, s = q[1], q[2], q[3], q[4], q[5]
				local zc = (z0 + z1) / 2
				local ins = if s > 0 then z0 else z1 -- lado do corredor
				local ext = if s > 0 then z1 else z0 -- lado da fachada
				if x1 <= lim(f, zc) and chao(f, x0 + 4, zc) then
					-- cama de casal encostada na parede da esquerda
					local cc = cor(r, colchas)
					S(x0 + 0.6, y, zc - 2.6, 6.6, 1.2, 5.2, MADEIRA, M.Wood)
					B(x0 + 0.7, y + 1.2, zc - 2.4, 6.3, 0.6, 4.8, BRANCO, M.Fabric)
					B(x0 + 3, y + 1.8, zc - 2.55, 3.9, 0.15, 5.1, cc, M.Fabric)
					B(x0 + 6.8, y + 0.6, zc - 2.55, 0.15, 1.35, 5.1, cc, M.Fabric) -- a colcha caindo no pé da cama
					B(x0 + 0.9, y + 1.8, zc - 2.2, 1.3, 0.45, 2, BRANCO, M.Fabric); B(x0 + 0.9, y + 1.8, zc + 0.2, 1.3, 0.45, 2, BRANCO, M.Fabric)
					B(x0 + 0.2, y, zc - 2.9, 0.4, 3.6, 5.8, MADEIRA2, M.Wood) -- cabeceira
					-- criado-mudo com abajur
					S(x0 + 0.3, y, zc + 3, 1.6, 2, 1.6, MADEIRA2, M.Wood)
					B(x0 + 0.8, y + 2, zc + 3.5, 0.6, 0.7, 0.6, hex("#c9a23a"), M.Metal); B(x0 + 0.5, y + 2.7, zc + 3.2, 1.2, 0.9, 1.2, hex("#e6dcc2"), M.Fabric)
					-- rack com a TV (tela trincada)
					S(x1 - 1.8, y, zc - 2, 1.5, 2.6, 4, MADEIRA3, M.Wood)
					B(x1 - 1.3, y + 2.6, zc - 1.7, 0.3, 2.1, 3.4, PRETO, M.SmoothPlastic)
					B(x1 - 1.36, y + 3.3, zc - 1.2, 0.06, 0.8, 1.6, hex("#4a5866"), M.Glass)
					-- armário perto do corredor (em pé ou tombado)
					local zw = if s > 0 then ins + 0.2 else ins - 1.8
					if r() < 0.6 then
						S(x1 - 3.6, y, zw, 3.2, 7, 1.6, MADEIRA2, M.Wood)
						B(x1 - 2.05, y + 0.5, zw + (if s > 0 then 1.6 else -0.05), 0.1, 6, 0.05, PRETO, M.Wood)
					else
						S(x1 - 4.4, y, zw + (if s > 0 then 2 else -1.6), 3.2, 1.6, 7 * 0.5, MADEIRA2, M.Wood)
					end
					B(x0 + 7.6, y, zc - 2, 3, 0.05, 4, cor(r, colchas):Lerp(BRANCO, 0.3), M.Fabric) -- tapete
					quadro(B, r, false, if x1 >= 36 then 36 else x1 - 0.2, -1, zc + 1, y + 5.6)
					-- cortinas na janela da fachada
					local cxq = (x0 + x1) / 2
					local fz = if s > 0 then ext else ext
					pinta(B, true, fz, -s, cxq + 0.4, y + 2.4, 1, 7.2, cc:Lerp(BRANCO, 0.4), M.Fabric, 0.2)
					pinta(B, true, fz, -s, cxq + 5.6, y + 2.4, 1, 7.2, cc:Lerp(BRANCO, 0.4), M.Fabric, 0.2)
					manchas(B, r, true, fz, -s, x0 + 0.5, x1 - 0.5, y + 0.5, y + hi - 0.5, 2)
					lampada(B, r, x0 + 6, y + hi, zc)
					table.insert(cand[f], Vector3.new(x0 + 3, y, ins + s * 2))
				end
			end
			-- sacadas dos quartos da frente (piso, grade e um vaso)
			for _, cx in { -18, -6, 6, 18, 30 } do
				if cx + 1 < lim(f, 12) then
					S(cx - 5, y - 0.6, 19, 5.5, 0.6, 2.8, faixa, M.Concrete)
					S(cx - 5, y, 21.6, 5.5, 0.25, 0.2, METAL, M.Metal); S(cx - 5, y + 1.1, 21.6, 5.5, 0.2, 0.2, METAL, M.Metal)
					for k = 0, 5 do B(cx - 4.9 + k * 1.05, y, 21.62, 0.12, 1.2, 0.12, METAL, M.Metal) end
					if r() < 0.4 then B(cx - 1.4, y, 20, 1, 1, 1, hex("#7a4a32"), M.Concrete) end
				end
			end
		end
	end
	-- telhado: caixa d'água, antena, laje do topo da escada e loot
	local yT = N * H
	S(-34, yT, 9, 6, 5, 6, hex("#4a5866"), M.CorrodedMetal); B(-34.3, yT + 5, 8.7, 6.6, 0.4, 6.6, hex("#3a4652"), M.Metal)
	B(-20, yT, 12, 0.3, 9, 0.3, METAL, M.Metal); B(-21, yT + 7, 12, 2.3, 0.2, 0.2, METAL, M.Metal)

	-- ===== o desabamento =====
	for f = 1, N do
		local y = f * H
		for _, fz in { { -18, 2 }, { 2, 18 } } do
			local za, zb = fz[1], fz[2]
			local beira = lim(f - 1, (za + zb) / 2)
			if beira < 36 then
				ferros(B, r, false, beira, za, zb, y - 0.5, 2.6, 1)
				fios(B, r, beira - 4, beira - 0.5, za + 1, zb - 1, y - 1, 3)
				if r() < 0.6 then -- pedaço de laje pendurado (degraus para subir)
					local w = r(5, 9)
					local z = r(za + 0.5, zb - w)
					for k = 1, 3 do S(beira + (k - 1) * 1.6, y - 1 - k, z, 1.6, 1, w, piso, M.Concrete) end
					ferros(B, r, true, z, beira + 3, beira + 4.8, y - 3.5, 1, -1)
				end
			end
			local ate = lim(f, (za + zb) / 2)
			if f >= 2 and f < N and ate < beira then
				entulho(B, S, r, ate + 0.5, za + 0.5, beira, zb - 0.5, y, if f == 2 then 18 else 6)
				if r() < 0.5 then -- móvel que caiu de cima
					local mx = r(ate + 1, beira - 7)
					S(mx, y, r(za + 1, zb - 6), 6.6, 1.2, 5.2, MADEIRA, M.Wood)
				end
			end
		end
	end
	-- o morro de entulho do lado direito: degraus de 1 stud do chão até o terraço do 3º andar (y = 28)
	local TOPO = 2 * H
	local function topoMorro(x: number): number return TOPO + 1 - (math.floor((x - 37) / 1.3) + 1) end
	for k = 1, TOPO do
		local zz = 15 - k * 0.15 + r(-0.8, 0.8)
		S(37 + (k - 1) * 1.3, 0, -zz + r(-0.5, 0.5), 1.3, TOPO + 1 - k, zz * 2, CINZAS[k % #CINZAS + 1], M.Concrete)
	end
	for _ = 1, 40 do
		local x = r(37.5, 72)
		local s = r(0.6, 2.6)
		B(x, topoMorro(x), r(-12, 11), s, r(0.4, 1.4), r(0.6, 2.6), cor(r, CINZAS), M.Concrete)
	end
	for _ = 1, 14 do
		local x = r(38, 70)
		B(x, topoMorro(x), r(-11, 11), r(1.5, 4), 0.14, 0.14, FERRO, M.CorrodedMetal)
	end
	B(45, topoMorro(45), -16, 8, 0.8, 5, piso, M.Concrete); B(56, topoMorro(56), 11, 6, 0.8, 7, fach, M.Concrete)
	B(50, topoMorro(50), -6, 5, 0.6, 3.2, BRANCO, M.Fabric); B(50.5, topoMorro(50) + 0.6, -5.5, 4, 0.2, 2.2, hex("#7a2e2a"), M.Fabric) -- colchão
	B(62, topoMorro(62), 4, 3, 1.2, 1.6, BRANCO, M.Marble) -- banheira
	entulho(B, S, r, 38, -24, 76, -16, 0, 16); entulho(B, S, r, 38, 16, 76, 24, 0, 16)

	-- loot: 2 por andar, 3 no saguão, no telhado e no terraço do entulho
	for f = 0, N - 1 do
		local c = cand[f]
		for _ = 1, math.min(if f == 0 then 3 else 2, #c) do
			table.insert(mod.loot, table.remove(c, math.floor(r(1, #c + 0.99))) :: Vector3)
		end
	end
	if chao(N, -26, 0) then table.insert(mod.loot, Vector3.new(-26, yT, 0)) end
	if chao(2, 26, -10) then table.insert(mod.loot, Vector3.new(26, 2 * H, -10)) end
	Portas.limparVaos(mod.visual, AB)
	return mod
end

-- ===================================== TORRE TOMBADA =====================================
function RuinaModelo.torre(): Modelo
	local mod, B, S = novo()
	local r = sorteador(53)
	local A, C, NC = 28, 14, 10 -- seção (altura e fundo), comprimento de cada andar, andares
	local XI = -60 -- ponta quebrada (era a base)
	local L = C * NC
	local XF = XI + L
	local conc, conc2, vidro, interna = hex("#a19d94"), hex("#827e76"), hex("#58707a"), hex("#c8c2b6")
	local ladrilho = { hex("#b8a888"), hex("#8f8676"), hex("#a8b0a8") }
	-- chão = a fachada que ficou embaixo (as janelas dela estouradas no chão)
	S(XI, 0, -14, L, 1, 28, conc2, M.Concrete)
	for k = 0, NC - 1 do
		for _, zc in { -9, 0, 9 } do
			if r() < 0.6 then B(XI + C * k + 4, 1, zc - 2.5, 6, 0.05, 5, if r() < 0.5 then vidro else hex("#2a2826"), M.Glass) end
		end
	end
	-- teto = a outra fachada: as janelas viraram claraboias; em dois andares o meio afundou
	for k = 0, NC - 1 do
		local x = XI + C * k
		S(x, A - 1, -14, 4, 1, 28, conc, M.Concrete)
		S(x + 10, A - 1, -14, 4, 1, 28, conc, M.Concrete)
		if k == 3 or k == 7 then
			S(x + 3.5, 1, -8, 7, 1, 15, conc, M.Concrete) -- o pedaço que caiu lá dentro
			ferros(B, r, true, -14, x + 4, x + 10, A - 0.5, 2, 1); ferros(B, r, true, 14, x + 4, x + 10, A - 0.5, 2, -1)
		else
			for _, zz in { { -14, -11.5 }, { -6.5, -2.5 }, { 2.5, 6.5 }, { 11.5, 14 } } do
				S(x + 4, A - 1, zz[1], 6, 1, zz[2] - zz[1], conc, M.Concrete)
			end
			for _, z in { -11.5, -2.5, 6.5 } do
				if r() < 0.3 then S(x + 4, A - 0.6, z, 6, 0.2, 5, vidro, M.Glass) end
			end
		end
	end
	-- laterais: janelas deitadas em 3 fileiras; as sacadas da antiga frente (+Z) viraram aletas para fora
	local CHEIO = { { 1, 1.5 }, { 7.5, 4 }, { 16.5, 4 }, { 25.5, 1.5 } } -- {base, altura} entre os vãos
	for _, zf in { -14, 13 } do
		S(XI, 1, zf, 4, A - 2, 1, conc, M.Concrete)
		for k = 0, NC - 1 do
			local x = XI + C * k
			for _, f in CHEIO do S(x + 4, f[1], zf, 6, f[2], 1, conc, M.Concrete) end
			S(x + 10, 1, zf, if k == NC - 1 then 4 else 8, A - 2, 1, conc, M.Concrete)
			for _, yb in { 2.5, 11.5, 20.5 } do
				local t = r()
				if t < 0.18 then S(x + 4, yb, zf + 0.4, 6, 5, 0.2, vidro, M.Glass)
				elseif t < 0.5 then B(x + 4, yb, zf + 0.4, r(1, 2.5), r(1, 3), 0.2, vidro, M.Glass) end
			end
			B(x + 3.8, 7.2, if zf > 0 then 14 else -14.3, 6.4, 0.3, 0.3, conc2, M.Concrete) -- peitoril (agora em pé)
			manchas(B, r, true, if zf > 0 then 14 else -14, if zf > 0 then 1 else -1, x, x + C, 1, A - 1, 3)
			if zf > 0 then
				S(x + 10.5, 10, 14, 0.6, 8, 2.8, conc, M.Concrete)
				for kk = 0, 4 do B(x + 9.3, 10 + kk * 1.9, 16.5, 1.2, 0.15, 0.15, METAL, M.Metal) end
				B(x + 9.3, 10, 16.5, 0.15, 8, 0.15, METAL, M.Metal)
			end
		end
	end
	-- as lajes viraram paredes: buraco de passagem embaixo, o piso de um lado e a luminária do outro
	for k = 1, NC - 1 do
		local x = XI + C * k
		local zc = r(-6, 6)
		local alto = if r() < 0.3 then A - 2 else 10
		parede(S, false, x - 0.5, -13, 13, 1, A - 2, 1, { { a = zc, l = 10, b = 0, h = alto } }, conc2, M.Concrete)
		ferros(B, r, false, x - 0.5, zc - 5, zc + 5, 1 + alto, 1.4, if r() < 0.5 then 1 else -1)
		for _ = 1, 6 do -- ladrilhos que sobraram do piso
			local za = r(-12.5, 10.5)
			local ya = r(1.5, A - 4)
			if not (za > zc - 5.5 and za < zc + 5.5 and ya < 1 + alto) then pinta(B, false, x + 0.5, 1, za, ya, 2, 2, cor(r, ladrilho), M.Slate, 0.05) end
		end
		local zl = if zc > 0 then zc - 9 else zc + 6
		pinta(B, false, x - 0.5, -1, zl, 16, 2.4, 1.2, hex("#bdb8ac"), M.SmoothPlastic, 0.35)
	end
	S(XF - 1, 1, -13, 1, A - 2, 26, conc, M.Concrete) -- o antigo telhado fecha a outra ponta
	B(XI, A - 4, -12, L, 0.7, 0.7, hex("#5a6a6e"), M.Metal); B(XI, A - 5, 10.5, L, 0.5, 0.5, hex("#8a3a2a"), M.Metal) -- canos
	-- ponta quebrada: beirada irregular e vergalhões
	for _ = 1, 18 do B(XI - r(0.5, 2.5), r(0, A - 2), r(-14, 12), r(0.5, 2.5), r(0.6, 2.4), r(0.8, 3), conc2, M.Concrete) end
	ferros(B, r, false, XI, -14, 14, 0.5, 3, -1); ferros(B, r, false, XI, -14, 14, A - 0.5, 3, -1)
	-- dentro de cada andar: móveis caídos, mezanino, loot
	for k = 0, NC - 1 do
		local x = XI + C * k
		local mezanino = k ~= 3 and k ~= 7 and r() < 0.55
		local zm = if r() < 0.5 then -13 else 0.5
		for m = 1, math.floor(r(2, 3.99)) do
			local px, pz = r(x + 1, x + 5), r(-12, 4)
			local t = (k * 3 + m) % 6
			if t == 0 then -- cama de lado
				S(px, 1, pz, 7, 5, 1.2, MADEIRA, M.Wood); B(px + 0.2, 1.2, pz + 1.2, 6.6, 4.6, 0.6, BRANCO, M.Fabric)
				B(px + 0.3, 3.5, pz + 1.8, 2, 1.6, 0.4, hex("#7a2e2a"), M.Fabric)
			elseif t == 1 then -- geladeira deitada
				S(px, 1, pz, 5, 2.4, 2.6, BRANCO, M.Metal); B(px + 1, 3.4, pz + 0.3, 2.4, 0.15, 0.2, METAL, M.Metal)
				B(px + 3.2, 1, pz - 0.05, 0.05, 2.4, 2.7, hex("#b8b4aa"), M.Metal)
			elseif t == 2 then -- mesa de pernas para cima
				S(px, 1, pz, 4.4, 0.4, 3, MADEIRA3, M.Wood)
				for _, lg in { { 0.2, 0.2 }, { 3.9, 0.2 }, { 0.2, 2.5 }, { 3.9, 2.5 } } do B(px + lg[1], 1.4, pz + lg[2], 0.3, 2.6, 0.3, MADEIRA3, M.Wood) end
			elseif t == 3 then -- sofá virado
				S(px, 1, pz, 6, 1.4, 3, hex("#4f6a4a"), M.Fabric); S(px, 2.4, pz + 2.2, 6, 1.6, 0.8, hex("#435a3e"), M.Fabric)
				for _, lg in { 0.3, 5.4 } do B(px + lg, 0.6 + 1.8, pz + 0.3, 0.3, 0.6, 0.3, MADEIRA2, M.Wood) end
			elseif t == 4 then -- armário deitado com as portas
				S(px, 1, pz, 7, 1.8, 3.4, MADEIRA2, M.Wood); B(px + 3.45, 2.8, pz + 0.2, 0.1, 0.05, 3, PRETO, M.Wood)
			else -- TV e rack tombados, cacos
				S(px, 1, pz, 4, 1.4, 1.6, MADEIRA3, M.Wood); B(px + 0.5, 1, pz + 2, 3.4, 0.3, 2.2, PRETO, M.SmoothPlastic)
				B(px + 1, 1.3, pz + 2.3, 1.5, 0.05, 1, hex("#4a5866"), M.Glass)
			end
		end
		if mezanino then -- a parede interna antiga virou mezanino; sobe pelo armário em pé
			S(x + 0.5, 9, zm, 13, 0.5, 12.5, interna, M.Plaster)
			B(x + 0.5, 8.6, if zm < 0 then -0.6 else 0.5, 13, 0.4, 0.1, MADEIRA2, M.Wood) -- rodapé (agora na beirada)
			S(x + 1.5, 1, if zm < 0 then 1 else -3.6, 2.6, 4, 2.6, MADEIRA2, M.Wood)
			table.insert(mod.loot, Vector3.new(x + 9, 9.5, zm + 6))
		end
		if r() < 0.75 then table.insert(mod.loot, Vector3.new(x + 12, 1, r(-10, 10))) end
		entulho(B, S, r, x + 1, -12, x + 13, 12, 1, 3)
		fios(B, r, x + 1, x + 13, -12, 12, A - 1, 2)
	end
	-- casa de máquinas e caixa d'água que rolaram do telhado
	S(XF + 2, 0, -5, 9, 7, 10, conc, M.Concrete); B(XF + 11, 0.5, -2, 0.2, 5.5, 3.4, hex("#4b4f52"), M.Metal)
	S(XF + 3, 0, 8, 7, 5, 5, hex("#4a5866"), M.CorrodedMetal); B(XF + 2.8, 5, 7.8, 7.4, 0.4, 5.4, hex("#3a4652"), M.Metal)
	-- o toco da base (2 andares, paredes rasgadas, "SOS" pichado) e o entulho em degraus até a laje
	local X0 = -96
	S(X0, 0, -14, 28, 0.2, 28, conc2, M.Concrete)
	for c = 0, 13 do
		local h = r(12, 27)
		if c >= 6 and c <= 7 then S(X0 + 2 * c, 9, 13, 2, h - 9, 1, conc, M.Concrete) -- porta
		else S(X0 + 2 * c, 0, 13, 2, h, 1, conc, M.Concrete) end
		S(X0 + 2 * c, 0, -14, 2, r(8, 24), 1, conc, M.Concrete)
		S(X0, 0, -14 + 2 * c, 1, r(12, 27), 2, conc, M.Concrete)
		S(-69, 0, -14 + 2 * c, 1, if c >= 5 and c <= 8 then 1 else r(2, 9), 2, conc, M.Concrete) -- o lado que rasgou
	end
	letreiro(B, "SOS", true, 14, 1, -89.5, 2, 0.8, hex("#b3392c"), {})
	S(X0 + 1, 13, -13, 13, 1, 26, conc, M.Concrete) -- metade da laje do 1º andar
	ferros(B, r, false, X0 + 14, -13, 13, 13.5, 3, 1)
	fios(B, r, X0 + 2, X0 + 13, -12, 12, 13, 4)
	for k = 1, 14 do
		S(-82 + (14 - k) * 1.3, 0, -5 + r(-0.5, 0.5), 1.3, k, 8, CINZAS[k % #CINZAS + 1], M.Concrete)
	end
	table.insert(mod.loot, Vector3.new(-90, 14, 6))
	table.insert(mod.loot, Vector3.new(-86, 0.2, -9))
	-- entre o toco e o corpo: entulho e a marca no chão; um carro esmagado e o poste torto do lado
	B(-69, 0, -18, 10, 0.05, 36, hex("#4a443e"), M.Ground)
	entulho(B, S, r, -68, -16, -60, 16, 0, 26)
	B(-60, 0, -18, L, 0.04, 3.5, hex("#4a443e"), M.Ground) -- arrasto
	local cx, cz = 20, -24
	S(cx, 0, cz, 9, 2.2, 4.2, hex("#2f5a8a"), M.Metal); B(cx + 2, 2.2, cz + 0.2, 4.4, 0.6, 3.8, hex("#24486e"), M.Metal) -- capô e teto amassado
	B(cx + 2.2, 2.2, cz + 0.15, 4, 0.5, 0.05, hex("#2a3238"), M.Glass); B(cx + 2.2, 2.2, cz + 4.05, 4, 0.5, 0.05, hex("#2a3238"), M.Glass)
	for _, w in { { 1, -0.2 }, { 6.6, -0.2 }, { 1, 3.8 }, { 6.6, 3.8 } } do B(cx + w[1], 0, cz + w[2], 1.6, 1.6, 0.6, PRETO, M.SmoothPlastic) end
	B(cx - 0.1, 0.8, cz + 0.6, 0.15, 0.6, 1, hex("#e6dcc2"), M.Glass); B(cx - 0.1, 0.8, cz + 2.6, 0.15, 0.6, 1, hex("#e6dcc2"), M.Glass)
	S(cx + 3, 2.8, cz - 0.5, 3, 1.5, 4, conc2, M.Concrete) -- o pedaço que caiu em cima
	S(40, 0, -22, 0.6, 9, 0.6, METAL, M.Metal); B(40, 9, -22, 4, 0.5, 0.6, METAL, M.Metal); B(43.5, 8.4, -22.1, 1.4, 0.6, 0.8, hex("#d8d4c8"), M.SmoothPlastic)
	return mod
end

-- ===================================== SHOPPING =====================================
-- ícones 5x5 das placas das lojas
local ICONES: { [string]: { string } } = {
	MODA = { "11011", "11111", "01110", "01110", "01110" }, TECH = { "01110", "01010", "01010", "01110", "01110" },
	FARMA = { "00100", "00100", "11111", "00100", "00100" }, LANCHE = { "01110", "11111", "00000", "11111", "01110" },
	MERCADO = { "10000", "11111", "11111", "01110", "01010" }, LIVROS = { "11011", "11011", "11011", "11011", "11111" },
	BRINQ = { "01110", "11011", "10101", "11011", "01110" }, JOIAS = { "01110", "11111", "01110", "00100", "00000" },
}
local TIPOS_LOJA = { "MODA", "TECH", "FARMA", "LANCHE", "MERCADO", "LIVROS", "BRINQ", "JOIAS" }
local COR_LOJA: { [string]: Color3 } = {
	MODA = hex("#7a4a8a"), TECH = hex("#2f5a8a"), FARMA = hex("#2f8a4a"), LANCHE = hex("#c96a2a"),
	MERCADO = hex("#b3392c"), LIVROS = hex("#6a4e3a"), BRINQ = hex("#d9a43a"), JOIAS = hex("#2f2f3a"),
}

function RuinaModelo.shopping(): Modelo
	local mod, B, S, I, AB = novo()
	local r = sorteador(77)
	local H = 12 -- altura do piso (térreo, 1º, 2º e o telhado em 36)
	local fach, faixa, interna, piso = hex("#d8d2c4"), hex("#3d5a6b"), hex("#e4ddd0"), hex("#c4bdaf")
	local vidro, metal = hex("#6a8088"), hex("#7d8288")
	local function desabou(x: number, z: number): boolean return x >= 24 and z >= 8 end -- canto da frente à direita
	local lajes: { [number]: { { boolean } } } = {}
	for f = 1, 3 do
		lajes[f] = grade(24, 18, function(i, j)
			local xc, zc = -48 + (i - 0.5) * 4, -36 + (j - 0.5) * 4
			if xc > -16 and xc < 16 and zc > -12 and zc < 12 then return false end -- átrio
			if desabou(xc, zc) then return false end
			local perto = (xc > -20 and xc < 0 and zc < -10 and zc > -20) or (xc > 0 and xc < 20 and zc > 10 and zc < 20) -- chegadas
			if not perto and r() < (if f == 3 then 0.1 else 0.03) then return false end
			return true
		end)
		laje(S, -48, -36, 4, f * H - 1, 1, lajes[f], piso, M.Concrete)
	end
	local function chao(f: number, x: number, z: number): boolean
		if f == 0 then return not desabou(x, z) end
		local fila = lajes[f][math.floor((z + 36) / 4) + 1]
		return fila ~= nil and fila[math.floor((x + 48) / 4) + 1] == true
	end
	S(-48, 0, -36, 96, 0.2, 72, piso, M.Marble) -- piso do térreo
	for _ = 1, 60 do -- ladrilhos de outra cor espalhados
		local x, z = math.floor(r(-12, 11.99)) * 4, math.floor(r(-9, 8.99)) * 4
		if not desabou(x, z) then B(x, 0.2, z, 4, 0.03, 4, hex("#aaa294"), M.Marble) end
	end
	local cand: { Vector3 } = {}

	-- ===== uma loja =====
	-- eixoX: a vitrine corre em X (frente / fundo) com a face em z = fixo; sv: para onde a loja vai a partir da
	-- vitrine (+1 / -1). u0..u1: largura; V: fundo da loja
	local function loja(f: number, eixoX: boolean, fixo: number, sv: number, u0: number, u1: number, V: number, ab: { Abertura })
		local y = f * H
		local yp = y + (if f == 0 then 0.2 else 0)
		local U = u1 - u0
		local tipo = TIPOS_LOJA[math.floor(r(1, #TIPOS_LOJA + 0.99))]
		local cl = COR_LOJA[tipo]
		-- (u, v) da loja para o mundo
		local function P(fn: Fn, u: number, v: number, yy: number, du: number, dv: number, h: number, c: Color3, m: Enum.Material?)
			if eixoX then fn(u, yy, if sv > 0 then fixo + v else fixo - v - dv, du, h, dv, c, m)
			else fn(if sv > 0 then fixo + v else fixo - v - dv, yy, u, dv, h, du, c, m) end
		end
		local face = fixo -- face da vitrine que dá para o corredor
		-- vão da vitrine com a porta de enrolar (fechada, meio abaixada ou aberta)
		local t = r()
		local va = U - 2
		table.insert(ab, { a = (u0 + u1) / 2, l = va, b = 0, h = 9 })
		local a0 = u0 + 1
		-- porta de aço de loja: umas começam fechadas
		Portas.enrolar(AB, if eixoX then CFrame.new(a0 + 0.03, y, fixo) else CFrame.new(fixo, y, a0 + va - 0.03) * CFrame.Angles(0, math.pi / 2, 0), va - 0.06, 8.95, metal, { aberta = t >= 0.35 })
		if t < 0.15 then
			cor(r, VIVAS)
		elseif t >= 0.45 then
			if eixoX then B(a0 + r(0, va - 2), y, fixo - 0.1, r(0.8, 1.8), r(1, 3), 0.2, vidro, M.Glass)
			else B(fixo - 0.1, y, a0 + r(0, va - 2), 0.2, r(1, 3), r(0.8, 1.8), vidro, M.Glass) end
		end
		-- placa com o ícone
		pinta(B, eixoX, face, -sv, u0 + 0.5, y + 9.2, U - 1, 1.9, cl, M.SmoothPlastic, 0.25)
		pixels(B, ICONES[tipo], eixoX, face - sv * 0.25, -sv, (u0 + u1) / 2, y + 9.3, 0.34, BRANCO)
		if t < 0.15 then return end
		-- interior
		local fundo = V - 1.4
		if tipo == "MODA" then
			for _, v in { 4.5, 9 } do
				P(B, u0 + 1.5, v, y, 0.2, 0.2, 4.6, metal, M.Metal); P(B, u1 - 1.7, v, y, 0.2, 0.2, 4.6, metal, M.Metal)
				P(B, u0 + 1.5, v, y + 4.4, U - 3, 0.2, 0.2, metal, M.Metal)
				local n = math.floor((U - 3.6) / 1.2)
				for i = 0, n - 1 do if r() < 0.7 then P(B, u0 + 1.9 + i * 1.2, v - 0.6, y + 1.9, 0.3, 1.4, 2.5, cor(r, VIVAS), M.Fabric) end end
			end
			local mu = u0 + U * 0.7 -- manequim (às vezes caído)
			if r() < 0.5 then
				P(B, mu, 2.2, yp, 0.8, 0.8, 0.3, PRETO, M.SmoothPlastic); P(B, mu + 0.15, 2.35, yp + 0.3, 0.5, 0.5, 2.6, BRANCO, M.SmoothPlastic)
				P(B, mu - 0.1, 2.2, yp + 2.9, 1, 0.8, 1.8, cor(r, VIVAS), M.Fabric); P(B, mu + 0.15, 2.35, yp + 4.7, 0.5, 0.5, 0.7, BRANCO, M.SmoothPlastic)
			else
				P(B, mu - 2, 2, yp, 4, 0.8, 0.8, BRANCO, M.SmoothPlastic); P(B, mu - 1, 2, yp + 0.8, 1.8, 1, 0.9, cor(r, VIVAS), M.Fabric)
			end
			P(S, u0 + 1, fundo - 1, y, U - 2, 1.6, 3.2, MADEIRA3, M.Wood) -- balcão
		elseif tipo == "TECH" then
			P(S, u0 + 1.5, 6, y, U - 3, 1.6, 3, hex("#3a3d41"), M.Metal)
			P(B, u0 + 1.5, 6, y + 3, U - 3, 1.6, 0.1, vidro, M.Glass)
			for i = 0, 3 do P(B, u0 + 2 + i * (U - 4) / 4, 6.4, y + 3.1, 0.5, 0.9, 0.1, if i % 2 == 0 then PRETO else hex("#3d6e8f"), M.SmoothPlastic) end
			for i = 0, 2 do
				local u = u0 + 1.5 + i * (U - 3) / 3
				P(B, u, fundo + 1.1, y + 4, (U - 3) / 3 - 0.5, 0.2, 2.4, PRETO, M.SmoothPlastic)
				P(B, u + 0.4, fundo + 1, y + 4.4, 1, 0.1, 0.8, cor(r, VIVAS), M.SmoothPlastic)
			end
			P(S, u1 - 3, 2, y, 2, 2, 1.6, hex("#8a6a4a"), M.Cardboard); P(B, u1 - 2.8, 2.2, y + 1.6, 1.6, 1.6, 1.2, hex("#9a7a5a"), M.Cardboard)
		elseif tipo == "FARMA" then
			P(S, u0 + 0.5, fundo, y, U - 1, 1.2, 5.5, BRANCO, M.SmoothPlastic)
			for row = 0, 2 do
				for i = 0, math.floor((U - 2) / 1.3) - 1 do
					if r() < 0.6 then P(B, u0 + 1 + i * 1.3, fundo - 0.1, y + 0.6 + row * 1.8, 0.9, 0.1, 1, cor(r, VIVAS), M.SmoothPlastic) end
				end
			end
			P(S, u0 + 1.5, 4, y, U - 3, 1.4, 3.2, BRANCO, M.SmoothPlastic)
			P(B, u0 + 1.4, 4, y + 3.2, U - 2.8, 1.6, 0.15, hex("#2f8a4a"), M.SmoothPlastic)
		elseif tipo == "LANCHE" then
			P(S, u0 + 1, 7, y, U - 2, 1.6, 3.4, hex("#c9c2b5"), M.SmoothPlastic)
			P(B, u0 + 0.9, 7, y + 3.4, U - 1.8, 1.8, 0.2, hex("#8a3a2a"), M.SmoothPlastic)
			P(B, u0 + 1.5, V - 0.25, y + 5.5, U - 3, 0.15, 2.4, PRETO, M.SmoothPlastic) -- cardápio
			for row = 0, 2 do P(B, u0 + 2, V - 0.35, y + 6 + row * 0.6, (U - 4) * r(0.5, 1), 0.1, 0.25, hex("#e6dcc2"), M.SmoothPlastic) end
			for i = 0, 2 do P(B, u0 + 2 + i * 2.2, 5, y, 0.8, 0.8, 2.6, metal, M.Metal); P(B, u0 + 1.7 + i * 2.2, 4.7, y + 2.6, 1.4, 1.4, 0.3, hex("#b3392c"), M.SmoothPlastic) end
			P(S, u1 - 2.6, fundo - 1.2, y, 2.2, 2, 6, BRANCO, M.Metal); P(B, u1 - 2.5, fundo - 1.25, y + 0.5, 2, 0.05, 5, vidro, M.Glass) -- geladeira de bebidas
		elseif tipo == "MERCADO" then
			for _, u in { u0 + 2.5, u1 - 3.7 } do
				P(S, u, 3, y, 1.2, V - 5, 5, metal, M.Metal)
				for row = 0, 2 do
					for i = 0, math.floor((V - 6) / 1.1) - 1 do
						if r() < 0.6 then P(B, u - 0.1, 3.4 + i * 1.1, y + 0.8 + row * 1.5, 1.4, 0.8, 0.9, cor(r, VIVAS), M.SmoothPlastic) end
					end
				end
			end
			local cu = (u0 + u1) / 2 - 1 -- carrinho
			P(B, cu, 3, yp + 1, 2, 3, 1.8, metal, M.Metal); P(B, cu + 0.2, 3.2, yp, 0.3, 0.3, 1, PRETO, M.SmoothPlastic); P(B, cu + 1.5, 5.5, yp, 0.3, 0.3, 1, PRETO, M.SmoothPlastic)
		elseif tipo == "LIVROS" then
			P(S, u0 + 0.5, fundo, y, U - 1, 1.2, 7, MADEIRA, M.Wood)
			for row = 0, 3 do
				local u = u0 + 0.9
				while u < u1 - 1.5 do
					local w = r(0.6, 1.6)
					P(B, u, fundo - 0.1, y + 0.5 + row * 1.7, w, 0.1, r(0.9, 1.3), cor(r, VIVAS), M.SmoothPlastic)
					u += w + 0.15
				end
			end
			P(S, u0 + U * 0.3, 5, y, U * 0.4, 2.4, 2.8, MADEIRA3, M.Wood)
			for _ = 1, 4 do P(B, r(u0 + 1, u1 - 2), r(1.5, 4), yp, 1, 1.4, 0.3, cor(r, VIVAS), M.SmoothPlastic) end
		elseif tipo == "BRINQ" then
			for _ = 1, 6 do
				local s = r(1.2, 2.6)
				P(S, r(u0 + 0.8, u1 - s - 0.8), r(V * 0.5, fundo - s + 1), yp, s, s, s * r(0.7, 1.2), cor(r, VIVAS), M.Cardboard)
			end
			local bu = u0 + 2.5
			P(B, bu, 3, yp, 1.4, 1.4, 1.4, hex("#b3392c"), M.SmoothPlastic); P(B, bu + 0.3, 2.95, yp + 0.4, 0.8, 0.05, 0.5, BRANCO, M.SmoothPlastic) -- bola
			P(B, bu + 3, 3, yp, 1.6, 1.2, 1.8, hex("#8a6a4a"), M.Fabric); P(B, bu + 3.2, 3.1, yp + 1.8, 1.2, 1, 1.1, hex("#8a6a4a"), M.Fabric) -- ursinho
			P(B, bu + 3.1, 3.2, yp + 2.9, 0.4, 0.5, 0.4, hex("#6a4e3a"), M.Fabric); P(B, bu + 4, 3.2, yp + 2.9, 0.4, 0.5, 0.4, hex("#6a4e3a"), M.Fabric)
		else -- JOIAS
			for _, v in { 3.5, 8 } do
				P(S, u0 + 1.5, v, y, U - 3, 1.6, 3, PRETO, M.SmoothPlastic)
				P(B, u0 + 1.5, v, y + 3, U - 3, 1.6, 1, vidro, M.Glass)
				for i = 0, 3 do P(B, u0 + 2 + i * (U - 4) / 4, v + 0.6, y + 3.05, 0.4, 0.4, 0.15, hex("#d9b83a"), M.Metal) end
			end
			P(S, u1 - 3, fundo - 1, y, 2.4, 2.4, 3.6, hex("#4a4d52"), M.Metal); P(B, u1 - 3.3, fundo - 1.2, y + 0.3, 0.3, 0.2, 3, hex("#5a5d62"), M.Metal) -- cofre aberto
		end
		do -- mercadoria encaixotada no fundo
			for k = 0, 9 do -- no primeiro canto em que não bate em nada
				local u, v = if k % 2 == 0 then u0 + 2.2 else u1 - 2.2, V - 2.4 - math.floor(k / 2) * 1.8
				local x, z = if eixoX then u else fixo + sv * v, if eixoX then fixo + sv * v else u
				local livre = true
				for _, b in mod.solido do
					if math.abs(b.o.X + b.s.X / 2 - x) < b.s.X / 2 + 1.2 and math.abs(b.o.Z + b.s.Z / 2 - z) < b.s.Z / 2 + 1.2 and b.o.Y < y + 2 and b.o.Y + b.s.Y > y + 0.3 then livre = false; break end
				end
				if livre then
					Moveis.papelao(I, CFrame.new(x, yp, z) * CFrame.Angles(0, if eixoX then (if sv > 0 then math.pi else 0) else -sv * math.pi / 2, 0), AB, 2.2, 1.5, 1.8, if t < 0.6 then "papelao" else "roupa")
					break
				end
			end
		end
		local uc, vc = (u0 + u1) / 2, fixo + sv * V / 2
		if eixoX then lampada(B, r, uc, y + H - 1, vc) else lampada(B, r, vc, y + H - 1, uc) end
		if r() < 0.55 then
			local lu, lv = u0 + U * 0.3, 2.4
			if eixoX then table.insert(cand, Vector3.new(lu, yp, if sv > 0 then fixo + lv else fixo - lv))
			else table.insert(cand, Vector3.new(if sv > 0 then fixo + lv else fixo - lv, yp, lu)) end
		end
	end

	-- ===== os 3 pisos =====
	local SLOTS = { { -36, -24 }, { -24, -12 }, { -12, -4 }, { -4, 4 }, { 4, 12 }, { 12, 24 }, { 24, 36 } }
	local SLOTS_LADO = { { -22, -11 }, { -11, 0 }, { 0, 11 }, { 11, 22 } }
	for f = 0, 2 do
		local y = f * H
		local hi = H - 1
		local alto = if f == 2 then H + 1.5 else H
		-- fachadas
		local ab: { Abertura } = {}
		for _, sl in SLOTS do
			local c = (sl[1] + sl[2]) / 2
			if sl[2] <= 24 then
				if f == 0 then
					table.insert(ab, if c == 0 then { a = 0, l = 8, b = 0, h = 10 } else { a = c, l = sl[2] - sl[1] - 3, b = 1.5, h = 7 })
				elseif c ~= 0 and (f < 2 or math.abs(c) > 20) then -- no 2º piso o meio é do letreiro
					table.insert(ab, { a = c, l = 3, b = 3, h = 4 })
				end
			end
		end
		parede(S, true, 36, -49, 24, y, alto, 1, ab, fach, M.Concrete)
		if f == 0 then Portas.porta(AB, CFrame.new(-3.6, y + 0.2, 36.5), 7.2, 9.7, "vidro", METAL, { dupla = true, aberta = true }) end
		for _, o in ab do if o.b > 0 then vidraca(B, S, r, true, 36, 1, o, y, vidro) end end
		ab = if f == 0 then { { a = -42, l = 4, b = 0, h = 9 } } else {} -- saída de serviço, pelo depósito
		parede(S, true, -37, -49, 49, y, alto, 1, ab, fach, M.Concrete)
		if f == 0 then Portas.porta(AB, CFrame.new(-43.95, y + 0.2, -36.5), 3.9, 8.7, "corta_fogo", hex("#8a3328")) end
		parede(S, false, -49, -36, 36, y, alto, 1, {}, fach, M.Concrete)
		parede(S, false, 48, -36, 8, y, alto, 1, {}, fach, M.Concrete)
		B(-49.3, y + H - 2, 37, 73.3, 1.2, 0.35, faixa, M.Concrete); B(-49.3, y + H - 2, -37.35, 98.6, 1.2, 0.35, faixa, M.Concrete)
		manchas(B, r, true, 37, 1, -48, 23, y + 0.5, y + H - 2.5, 4)
		-- lojas da frente e do fundo
		for _, fila in { { 22, 1 }, { -22, -1 } } do
			local fixo, sv = fila[1], fila[2]
			ab = {}
			local fim = 36
			for _, sl in SLOTS do
				if sv > 0 and sl[1] >= 24 then
					fim = math.min(fim, 24)
				elseif sv > 0 and f == 0 and sl[1] == -4 then
					table.insert(ab, { a = 0, l = 8, b = 0, h = hi }) -- corredor da entrada
				else
					loja(f, true, fixo - (if sv > 0 then 0.2 else -0.2), sv, sl[1], sl[2], 14, ab)
				end
			end
			parede(S, true, fixo - 0.2, -36, fim, y, hi, 0.4, ab, interna, M.Plaster)
			for _, bx in { -36, -24, -12, -4, 4, 12, 24, 36 } do
				if not (sv > 0 and bx > 24) then parede(S, false, bx - 0.2, math.min(fixo, fixo + sv * 14), math.max(fixo, fixo + sv * 14), y, hi, 0.4, {}, interna, M.Plaster) end
			end
		end
		-- lojas dos lados e depósitos dos cantos
		for _, fila in { { -36, -1 }, { 36, 1 } } do
			local fixo, sv = fila[1], fila[2]
			ab = {}
			local fim = 22
			for _, sl in SLOTS_LADO do
				if sv > 0 and sl[2] > 8 then fim = math.min(fim, 0)
				else loja(f, false, fixo - (if sv > 0 then 0.2 else -0.2), sv, sl[1], sl[2], 12, ab) end
			end
			parede(S, false, fixo - 0.2, -22, fim, y, hi, 0.4, ab, interna, M.Plaster)
			local x0, x1 = math.min(fixo, fixo + sv * 12), math.max(fixo, fixo + sv * 12)
			for _, bz in { -22, -11, 0, 11, 22 } do
				if not (sv > 0 and bz > 0) then
					local porta: { Abertura } = if bz == 22 or bz == -22 then { { a = (x0 + x1) / 2, l = 4, b = 0, h = 9 } } else {}
					parede(S, true, bz - 0.2, x0, x1, y, hi, 0.4, porta, interna, M.Plaster)
					if #porta > 0 then Portas.porta(AB, CFrame.new((x0 + x1) / 2 - 1.95, y + (if f == 0 then 0.2 else 0), bz), 3.9, 8.7, "ferro", METAL) end
				end
			end
			for _, cz in { 29, -29 } do -- depósito do canto: caixas, palete e loot
				if not (sv > 0 and cz > 0) then
					table.insert(cand, Vector3.new((x0 + x1) / 2, y + (if f == 0 then 0.2 else 0), cz))
					S(x0 + 0.4, y, cz + 1, 3, 3, 3, hex("#8a6a4a"), M.Cardboard); S(x0 + 0.8, y + 3, cz + 1.4, 2.2, 2.2, 2.2, hex("#9a7a5a"), M.Cardboard)
					B(x1 - 4, y, cz - 4, 3.2, 0.4, 3.2, MADEIRA3, M.WoodPlanks)
				end
			end
		end
		-- escadas no átrio (da 2º vão ao telhado), guarda-corpo em volta do vão e luminárias dos corredores
		escada(S, B, -16, -12, 1, y, H, hex("#c9c2b5"))
		escada(S, B, 4, 12, -1, y, H, hex("#c9c2b5"))
		local yc = y + H
		for _, g in { { -4, -12.3, 20, 0.3 }, { -16, 12, 20, 0.3 }, { -16.3, -12, 0.3, 24 }, { 16, -12, 0.3, 24 } } do
			S(g[1], yc, g[2], g[3], 1.2, g[4], metal, M.Metal)
			B(g[1], yc + 1.2, g[2], g[3], 0.15, g[4], hex("#9aa0a6"), M.Metal)
		end
		for _, lp in { { -26, -17 }, { -10, -17 }, { 10, -17 }, { 26, -17 }, { -26, 17 }, { -10, 17 }, { 10, 17 }, { -26, 0 }, { 26, 0 }, { 26, -8 } } do
			if chao(f + 1, lp[1], lp[2]) or f == 2 then lampada(B, r, lp[1], y + hi, lp[2]) end
		end
		-- bancos, lixeiras e plantas nas galerias
		for _, bc in { { -30, -16 }, { 20, -16 }, { -30, 15 } } do
			if chao(f, bc[1], bc[2]) then
				S(bc[1], y, bc[2], 5, 1.4, 1.6, MADEIRA3, M.Wood); B(bc[1] + 0.3, y, bc[2] + 0.3, 0.4, 1.4, 1, metal, M.Metal); B(bc[1] + 4.3, y, bc[2] + 0.3, 0.4, 1.4, 1, metal, M.Metal)
				S(bc[1] + 6, y, bc[2], 1.2, 1.8, 1.2, hex("#4a5a4a"), M.Metal)
			end
		end
	end
	-- ===== átrio: fonte seca com árvore morta, a claraboia caída e entulho =====
	for _, p in { { -3, -3, 6, 0.6 }, { -3, 2.4, 6, 0.6 }, { -3, -3, 0.6, 6 }, { 2.4, -3, 0.6, 6 } } do
		S(p[1], 0.2, p[2], p[3], 1.3, p[4], hex("#9d968a"), M.Concrete)
	end
	B(-2.4, 0.2, -2.4, 4.8, 0.1, 4.8, hex("#4a4a3a"), M.Ground)
	B(-0.4, 0.3, -0.4, 0.8, 8, 0.8, hex("#4a3a2c"), M.Wood)
	for _, g in { { -3, 6, 0, 3, 0.4, 0.4 }, { 0, 7, -2, 0.4, 0.4, 2.6 }, { 0.2, 5, 0, 2.8, 0.35, 0.35 }, { -0.2, 8, -0.2, 0.4, 1.8, 0.4 } } do
		B(g[1], g[2], g[3], g[4], g[5], g[6], hex("#4a3a2c"), M.Wood)
	end
	for _, z in { -8, 0, 8 } do B(-16, 3 * H - 1.6, z, 32, 0.6, 0.6, metal, M.Metal) end -- vigas que sobraram
	B(-2, 0.2, -10, 12, 0.6, 0.6, metal, M.Metal); B(-10, 0.2, 5, 0.6, 0.6, 6, metal, M.Metal) -- vigas caídas
	entulho(B, S, r, -3, -11.5, 15, -5, 0.2, 12); entulho(B, S, r, -15, 5, 3, 11.5, 0.2, 12)
	for _ = 1, 30 do B(r(-15, 15), 0.25, r(-11, 11), r(0.4, 1.4), 0.05, r(0.4, 1.4), vidro, M.Glass) end
	-- praça de alimentação (térreo, à esquerda) e quiosques (à direita)
	for _, x in { -34, -27, -20 } do
		for _, z in { -8, -1, 6 } do
			S(x, 0.2, z, 3, 1.4, 3, MADEIRA3, M.Wood); B(x + 1.3, 1.6, z + 1.3, 0.4, 3, 0.4, metal, M.Metal)
			B(x - 0.4, 4.6, z - 0.4, 3.8, 0.3, 3.8, if (x + z) % 2 == 0 then hex("#b3392c") else hex("#d9a43a"), M.Fabric) -- guarda-sol
			for _, c in { { -1.3, 0.8 }, { 3.4, 0.8 } } do B(x + c[1], 0.2, z + c[2], 0.9, 1, 1.4, hex("#a33a2e"), M.SmoothPlastic) end
		end
	end
	for _, q in { { 20, -6 }, { 28, 3 } } do
		S(q[1], 0.2, q[2], 5, 3.4, 3, hex("#3d5a6b"), M.Wood); B(q[1] - 0.5, 7, q[2] - 0.5, 6, 0.4, 4, hex("#b3392c"), M.Fabric)
		for _, c in { { 0, 0 }, { 4.7, 0 }, { 0, 2.7 }, { 4.7, 2.7 } } do B(q[1] + c[1], 3.6, q[2] + c[2], 0.3, 3.4, 0.3, metal, M.Metal) end
	end
	-- caixa eletrônico e o mapa do shopping
	S(-35.6, 0.2, -18, 1.4, 5, 2.6, hex("#3a3d41"), M.Metal); B(-34.25, 3.2, -17.4, 0.1, 1.2, 1.4, hex("#3d6e8f"), M.SmoothPlastic)
	S(-6, 0.2, 19.5, 2.4, 6, 0.6, faixa, M.Metal); B(-5.8, 2, 19.4, 2, 3.4, 0.1, BRANCO, M.SmoothPlastic)
	for i = 0, 3 do B(-5.6 + (i % 2) * 0.9, 2.4 + math.floor(i / 2) * 1.4, 19.35, 0.7, 1, 0.05, cor(r, VIVAS), M.SmoothPlastic) end
	-- telhado: ar-condicionado e caixa d'água
	for _, ac in { { -40, -30 }, { -30, -30 }, { 30, -30 }, { -40, 20 } } do
		S(ac[1], 3 * H, ac[2], 6, 3, 4, hex("#b8b4aa"), M.Metal); B(ac[1] + 1, 3 * H + 3, ac[2] + 0.8, 2.4, 0.1, 2.4, PRETO, M.Metal)
	end
	S(38, 3 * H, -30, 6, 6, 6, hex("#4a5866"), M.CorrodedMetal)
	-- entrada: marquise, colunas, letreiro grande (o O caiu) e a sacola do logo
	S(-10, 10.5, 37, 20, 0.8, 6, faixa, M.Concrete)
	S(-9.5, 0, 42, 1, 10.5, 1, faixa, M.Concrete); S(8.5, 0, 42, 1, 10.5, 1, faixa, M.Concrete)
	letreiro(B, "SHOPPING", true, 37, 1, 0, 26, 1.2, hex("#d9a43a"), { [3] = true })
	pixels(B, { "01110", "10001", "11111", "11111", "11111" }, true, 37, 1, -25, 26.5, 1, hex("#d9a43a"))
	B(-4, 0, 44, 4, 0.8, 6, hex("#d9a43a"), M.SmoothPlastic)
	-- estacionamento: asfalto, faixas, postes e carrinhos largados
	B(-60, 0, 37.5, 124, 0.06, 32, hex("#45403b"), M.Asphalt)
	for x = -56, 56, 6 do if math.abs(x) > 12 then B(x, 0.06, 48, 0.3, 0.03, 10, hex("#c9c0a0"), M.SmoothPlastic) end end
	for _, px in { -36, 36 } do S(px, 0, 60, 0.6, 12, 0.6, metal, M.Metal); B(px - 2, 12, 59.8, 4.6, 0.6, 1, metal, M.Metal) end
	for _, cr in { { -20, 52 }, { 18, 47 }, { 30, 58 } } do
		B(cr[1], 1, cr[2], 2, 1.8, 3, metal, M.Metal); B(cr[1] + 0.2, 0, cr[2] + 0.2, 0.3, 1, 0.3, PRETO, M.SmoothPlastic); B(cr[1] + 1.5, 0, cr[2] + 2.5, 0.3, 1, 0.3, PRETO, M.SmoothPlastic)
	end
	-- o canto que desabou: lajes empilhadas em degraus de fora até a beirada do 1º piso (x = 24)
	for k = 1, H do
		S(60 - k * 3, 0, 10 + r(0, 1.5), 3, k, 24 + r(-1.5, 1.5), CINZAS[k % #CINZAS + 1], M.Concrete)
		B(60 - k * 3 + r(0, 1), k, r(10, 30), r(1.5, 3), 0.4, r(1.5, 4), cor(r, CINZAS), M.Concrete)
		if k % 3 == 0 then B(60 - k * 3, k, r(12, 28), 3, 0.05, 2.5, hex("#aaa294"), M.Marble) end
	end
	for f = 1, 3 do
		ferros(B, r, false, 24, 8, 36, f * H - 0.5, 2.6, 1)
		ferros(B, r, true, 8, 24, 48, f * H - 0.5, 2.6, 1)
		fios(B, r, 20, 24, 9, 35, f * H - 1, 3)
	end
	entulho(B, S, r, 24, 8, 48, 10, 0.2, 10); entulho(B, S, r, 46, 30, 62, 44, 0, 16)
	B(40, 6, 22, 5, 0.6, 1.6, MADEIRA3, M.Wood); B(33, 9, 15, 0.8, 4, 0.8, BRANCO, M.SmoothPlastic) -- prateleira e manequim no entulho
	-- loot: 45% dos lugares que sobraram, mais o telhado e o átrio
	for _, p in cand do
		if r() < 0.45 then table.insert(mod.loot, p) end
	end
	table.insert(mod.loot, Vector3.new(-34, 3 * H, -16))
	table.insert(mod.loot, Vector3.new(10, 0.2, -2))
	Portas.limparVaos(mod.visual, AB)
	return mod
end

return RuinaModelo
