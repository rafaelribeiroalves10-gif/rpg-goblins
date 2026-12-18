--!strict
-- Zumbis em blocos (mesmo sistema de pixels do sobrevivente: cabeça 8x8x8, tronco 8x12x4, braços/pernas 4x12x4, frente = +Z).
-- Rosto clássico do Roblox (olhos ovais + sorriso) desenhado em pixel art, com variações de zumbi.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

export type Tipo = {
	nome: string,
	pele: string,
	camisa: string?, -- nil = sem camisa (tronco na cor da pele)
	calca: string,
	vida: number,
	velocidade: number,
	dano: number,
	escala: number,
	unico: boolean?, -- zumbi de jogador que morreu infectado (o tipo some quando ele morre)
}

local ZumbiModelo = {}

ZumbiModelo.TIPOS = {
	andarilho = { nome = "Andarilho", pele = "#7f9a62", camisa = "#4a6a8a", calca = "#5a4632", vida = 100, velocidade = 8, dano = 15, escala = 1 },
	operario = { nome = "Operário", pele = "#6d8a5a", camisa = "#8b8f93", calca = "#3d5373", vida = 130, velocidade = 7, dano = 15, escala = 1 },
	corredor = { nome = "Corredor", pele = "#8a9a70", camisa = "#9a2a24", calca = "#2b2b2e", vida = 70, velocidade = 15, dano = 10, escala = 1 },
	brutamontes = { nome = "Brutamontes", pele = "#5e7a55", camisa = nil, calca = "#4d5638", vida = 320, velocidade = 6, dano = 30, escala = 1.35 },
} :: { [string]: Tipo }
-- chance de aparecer (soma 1)
ZumbiModelo.SORTEIO = {
	{ tipo = "andarilho", chance = 0.45 },
	{ tipo = "operario", chance = 0.25 },
	{ tipo = "corredor", chance = 0.2 },
	{ tipo = "brutamontes", chance = 0.1 },
}

local hex = Color3.fromHex
local PRETO = hex("#141414")

export type Visual = { partes: Types.Partes, pele: Color3, tronco: Color3, calca: Color3 }

function ZumbiModelo.montar(id: string): Visual
	local t = ZumbiModelo.TIPOS[id] or ZumbiModelo.TIPOS.andarilho
	local P: Types.Partes = { cabeca = {}, tronco = {}, bracoE = {}, bracoD = {}, pernaE = {}, pernaD = {} }
	local pele, calca = hex(t.pele), hex(t.calca)
	local camisa = if t.camisa then hex(t.camisa) else pele
	local sangue, sangueEsc, podre = hex("#7a1f18"), hex("#4a1210"), hex("#3c4a2c")
	local boca, dente = hex("#1a0f0c"), hex("#d8cfa0")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, i: number?, mat: Enum.Material?)
		local n = i or 0
		table.insert(L, { o = Vector3.new(x - n, y - n, z - n), s = Vector3.new(sx + 2 * n, sy + 2 * n, sz + 2 * n), c = c, mat = mat })
	end
	local H, T = P.cabeca, P.tronco
	local function F(x: number, y: number, sx: number, sy: number, c: Color3, z: number?) B(H, x, y, 4, sx, sy, z or 0.1, c) end
	local function S(x: number, y: number, sx: number, sy: number, c: Color3, tras: boolean?) B(T, x, y, if tras then -2.06 else 2, sx, sy, 0.06, c) end

	-- ===== rosto: olhos ovais (1x2) e sorriso, em pixels =====
	local olheira = pele:Lerp(PRETO, 0.35)
	F(-2, 3, 1, 1, olheira); F(1, 3, 1, 1, olheira)
	F(-4, 6, 1, 1, pele:Lerp(podre, 0.4)); F(2, 1, 1, 1, pele:Lerp(podre, 0.35)) -- manchas de pele podre
	B(H, 4, 3, -1, 0.1, 2, 2, sangueEsc) -- ferida do lado da cabeça
	if id == "operario" then -- boca aberta com dentes
		F(-2, 4, 1, 2, PRETO); F(1, 4, 1, 2, PRETO)
		F(-2, 0, 4, 2, boca); F(-1, 1, 1, 1, dente, 0.12); F(1, 1, 1, 1, dente, 0.12); F(-3, 0, 1, 1, sangue)
	elseif id == "corredor" then -- caolho, sorriso torto
		F(-2, 4, 1, 2, PRETO); F(1, 4, 1, 2, hex("#d6dcc4"))
		F(1, 6, 1, 1, sangue); F(2, 7, 1, 1, sangue)
		F(-2, 1, 3, 1, boca); F(-3, 2, 1, 1, boca); F(0, 0, 1, 1, sangue)
	elseif id == "brutamontes" then -- bravo: sobrancelhas inclinadas e dentes cerrados
		F(-2, 4, 1, 2, PRETO); F(1, 4, 1, 2, PRETO)
		F(-3, 7, 1, 1, PRETO); F(-2, 6, 1, 1, PRETO); F(2, 7, 1, 1, PRETO); F(1, 6, 1, 1, PRETO)
		F(-3, 1, 6, 1, boca); F(-2, 1, 1, 1, dente, 0.12); F(0, 1, 1, 1, dente, 0.12); F(2, 1, 1, 1, dente, 0.12)
		F(-1, -0.01, 2, 0.5, sangue)
	else -- andarilho: sorriso clássico manchado de sangue
		F(-2, 4, 1, 2, PRETO); F(1, 4, 1, 2, PRETO)
		F(-2, 1, 4, 1, boca); F(-3, 2, 1, 1, boca); F(2, 2, 1, 1, boca); F(1, 0, 1, 1, sangue)
	end

	if id == "corredor" then -- capuz do moletom em volta da cabeça
		B(H, -4.6, 0, -4.3, 0.3, 8.4, 7.3, camisa); B(H, 4.3, 0, -4.3, 0.3, 8.4, 7.3, camisa)
		B(H, -4.6, 8, -4.6, 9.2, 0.4, 7.6, camisa); B(H, -4.6, 0, -4.6, 9.2, 8.4, 0.3, camisa)
	elseif id == "operario" then -- capacete amarelo amassado
		local amarelo = hex("#e3b41f")
		B(H, -4.4, 7.5, -4.4, 8.8, 1.6, 8.8, amarelo); B(H, -4.4, 7.5, 4.4, 8.8, 0.5, 1.4, amarelo)
		B(H, -2, 9.1, -1, 3, 0.1, 2, amarelo:Lerp(PRETO, 0.35))
	end

	-- ===== tronco =====
	if id == "andarilho" then
		S(-3, 2, 2, 2, pele); S(1, 7, 1, 2, pele) -- rasgos mostrando a pele
		S(-1, 9, 3, 2, sangueEsc); S(2, 3, 1, 3, sangue); S(-2, 4, 3, 2, sangueEsc, true)
		B(T, -4.15, -0.15, -2.15, 8.3, 1, 4.3, camisa:Lerp(PRETO, 0.15))
	elseif id == "operario" then
		local laranja, faixa = hex("#e0701e"), hex("#d9dccf")
		B(T, -4.2, 0, 2, 3, 10, 0.25, laranja); B(T, 1.2, 0, 2, 3, 10, 0.25, laranja) -- colete (frente aberta)
		B(T, -4.2, 0, -2.25, 8.4, 10, 0.25, laranja) -- costas
		B(T, -4.25, 4, 2.05, 3.1, 1, 0.25, faixa); B(T, 1.15, 4, 2.05, 3.1, 1, 0.25, faixa); B(T, -4.25, 4, -2.3, 8.5, 1, 0.1, faixa)
		S(-1, 6, 2, 3, sangue); B(T, 1.4, 1, 2.25, 2, 2, 0.06, laranja:Lerp(sangueEsc, 0.6))
	elseif id == "corredor" then
		B(T, -3, 1.5, 2, 6, 3, 0.12, camisa:Lerp(PRETO, 0.15)) -- bolso canguru
		B(T, -1.5, 6.5, 2, 0.4, 4, 0.1, hex("#dddddd")); B(T, 1.1, 6.5, 2, 0.4, 4, 0.1, hex("#dddddd")) -- cordões
		S(1, 8, 2, 2, sangueEsc); S(-3, 6, 1, 1, sangue)
	else -- brutamontes: sem camisa, costelas expostas, suspensórios
		S(-3.5, 6, 3, 4, hex("#5a1712"))
		for _, y in { 6.5, 7.7, 8.9 } do B(T, -3.5, y, 2.03, 3, 0.5, 0.06, hex("#e3dcc4")) end
		S(0.5, 2, 3, 0.4, hex("#3c2a22")); for _, x in { 0.8, 1.8, 2.8 } do S(x, 1.6, 0.3, 1.2, hex("#3c2a22")) end -- cicatriz costurada
		for _, x in { -3, 2 } do B(T, x, 0, 2, 1, 12, 0.1, hex("#3a2a1e")); B(T, x, 0, -2.1, 1, 12, 0.1, hex("#3a2a1e")) end
	end

	-- ===== braços (bracoE = direito do R6) =====
	for _, lado in { "E", "D" } do
		local L = P["braco" .. lado]
		B(L, -1, -8, 2, 2, 1, 0.06, pele:Lerp(podre, 0.4)) -- mancha podre
		B(L, -2, -10, -2, 4, 1, 4, pele:Lerp(PRETO, 0.25), 0.02) -- mão escurecida
		if id == "andarilho" then
			if lado == "E" then B(L, -2, -2, -2, 4, 4, 4, camisa, 0.2)
			else B(L, -2, 0, -2, 4, 2, 4, camisa, 0.2); B(L, -1, -6, 2, 2, 2, 0.08, sangue) end -- manga rasgada e mordida
		elseif id == "operario" then
			B(L, -2, -2, -2, 4, 4, 4, camisa, 0.2)
			if lado == "D" then B(L, -2, -7, -2, 4, 1.5, 4, hex("#b9b09a"), 0.12, Enum.Material.Fabric) end
		elseif id == "corredor" then
			if lado == "E" then B(L, -2, -8, -2, 4, 10, 4, camisa, 0.15)
			else B(L, -2, -5, -2, 4, 7, 4, camisa, 0.15); B(L, -1.5, -5.4, 2.1, 1, 0.6, 0.1, camisa) end -- manga rasgada
		else
			if lado == "E" then for _, y in { -4, -5.2 } do B(L, -2, y, -2, 4, 0.5, 4, hex("#6b6b6e"), 0.1, Enum.Material.Metal) end end -- corrente
			B(L, -1.5, -10.3, 1.5, 3, 0.4, 0.6, hex("#2a2420")) -- garras
		end
	end

	-- ===== pernas =====
	for _, lado in { "E", "D" } do
		local L = P["perna" .. lado]
		if id == "brutamontes" then
			B(L, -2, -12, -2, 4, 5, 4, pele, 0.01) -- canela de fora (bermuda rasgada), descalço
			B(L, -2.1, -7.2, -2.1, 4.2, 0.4, 4.2, calca:Lerp(hex("#ffffff"), 0.2))
			B(L, -2, -12, 1.6, 4, 0.5, 0.5, hex("#2a2420"))
		elseif id == "corredor" then
			B(L, -2, -12, -2, 4, 2, 4, hex("#d8d8d0"), 0.12); B(L, -2, -12, -2, 4, 0.5, 4, hex("#8a2a24"), 0.16) -- tênis
		else
			B(L, -2, -12, -2, 4, 2.5, 4, hex("#2a211b"), 0.12) -- sapato/botina
		end
		if lado == "E" and id ~= "brutamontes" then
			B(L, -1, -7, 2, 2, 2, 0.08, pele); B(L, -1.5, -5.5, 2, 3, 0.5, 0.1, calca:Lerp(hex("#ffffff"), 0.3)) -- joelho rasgado
		end
		if lado == "D" then B(L, -1.5, -4, 2, 2, 2, 0.06, calca:Lerp(sangueEsc, 0.6)) end
	end

	return { partes = P, pele = pele, tronco = camisa, calca = calca }
end

return ZumbiModelo
