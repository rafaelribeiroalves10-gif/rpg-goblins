--!strict
-- Roupas que se acham pelo mapa e se vestem por cima do personagem (em blocos, no mesmo espaço de pixels do corpo:
-- tronco x -4..4 y 0..12 z -2..2; braços x -w/2..w/2 y -10..2; pernas x -2..2 y -12..0; frente = +Z).
-- Quatro lugares: CAMISA, JAQUETA (por cima da camisa, por baixo do colete), CALÇA e CALÇADO. Cada peça tem função:
--   calor:  protege do sol do meio-dia (negativo = esquenta: jaqueta grossa de dia dá calor);
--   frio:   protege do frio da madrugada;
--   defesa: parte das MORDIDAS e CORTES que a roupa segura (couro, lona grossa, coturno);
--   bolsos: espaços a mais no inventário;
--   vel / folego: calçados mudam a velocidade (studs/s) e quanto fôlego a corrida gasta (1 = normal).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa
export type Roupa = {
	id: string,
	nome: string,
	lugar: string, -- "camisa" | "jaqueta" | "calca" | "calcado"
	calor: number,
	frio: number,
	defesa: number,
	bolsos: number,
	vel: number,
	folego: number,
	peso: number, -- quão comum no mapa
	cor: string, -- cor principal (ícone e modelo no chão)
	cor2: string, -- detalhe
}

local RoupaModelo = {}

local hex = Color3.fromHex
local TEC, COURO = Enum.Material.Fabric, Enum.Material.Leather

RoupaModelo.LUGARES = { "camisa", "jaqueta", "calca", "calcado" }
RoupaModelo.NOME_LUGAR = { camisa = "CAMISA", jaqueta = "JAQUETA", calca = "CALÇA", calcado = "CALÇADO" } :: { [string]: string }
RoupaModelo.MAX_BOLSOS = 5 -- camisa 1 + jaqueta 2 + calça 2

local function R(id: string, nome: string, lugar: string, calor: number, frio: number, defesa: number, bolsos: number, vel: number, folego: number, peso: number, cor: string, cor2: string): Roupa
	return { id = id, nome = nome, lugar = lugar, calor = calor, frio = frio, defesa = defesa, bolsos = bolsos, vel = vel, folego = folego, peso = peso, cor = cor, cor2 = cor2 }
end

RoupaModelo.LISTA = {
	-- camisas
	R("camiseta", "Camiseta de algodão", "camisa", 1, 0, 0, 0, 0, 1, 1.2, "#5e7f9a", "#e9e4d6"),
	R("camisa_uv", "Camisa de manga longa (proteção solar)", "camisa", 2, 1, 0, 0, 0, 1, 0.8, "#d8ccaa", "#b8aa86"),
	R("camisa_tatica", "Camisa tática de combate", "camisa", 0, 1, 0.06, 1, 0, 1, 0.6, "#6b6a4a", "#4a4a32"),
	-- jaquetas
	R("moletom", "Moletom com capuz", "jaqueta", -1, 2, 0, 0, 0, 1, 1.0, "#4a4f57", "#e9e4d6"),
	R("jaqueta_couro", "Jaqueta de couro", "jaqueta", -1, 2, 0.15, 0, 0, 1, 0.6, "#3a2a20", "#b9bcc0"),
	R("parka", "Parka de inverno", "jaqueta", -2, 4, 0.05, 2, 0, 1, 0.5, "#55613f", "#d8cdb0"),
	R("jaqueta_militar", "Jaqueta de campanha camuflada", "jaqueta", -1, 2, 0.06, 2, 0, 1, 0.5, "#5a6440", "#3e4628"),
	R("capa_chuva", "Capa de chuva com capuz", "jaqueta", -1, 1, 0, 0, 0, 1, 0.6, "#d8b62a", "#9a7e18"),
	-- calças (por cima da calça do personagem, até a botina)
	R("calca_leve", "Calça leve de tactel", "calca", 1, 0, 0, 0, 0, 1, 1.0, "#a8a49a", "#7a776e"),
	R("jeans", "Calça jeans", "calca", 0, 1, 0.05, 0, 0, 1, 1.0, "#2f4a6e", "#c9a23a"),
	R("calca_cargo", "Calça cargo tática", "calca", 0, 1, 0.05, 2, 0, 1, 0.6, "#7a6648", "#5e4c36"),
	R("calca_termica", "Calça térmica de neve", "calca", -1, 2, 0, 0, 0, 1, 0.5, "#2a2e3a", "#3e4456"),
	-- calçados
	R("tenis", "Tênis de corrida", "calcado", 1, 0, 0, 0, 2, 0.85, 0.9, "#e9e4d6", "#2f6f9a"),
	R("coturno", "Coturno", "calcado", 0, 1, 0.06, 0, 0, 0.95, 0.6, "#1e1d1c", "#7a6648"),
	R("bota_neve", "Bota de neve forrada", "calcado", -1, 2, 0, 0, -1, 1.05, 0.5, "#5a3e28", "#e0d6c0"),
} :: { Roupa }

-- quanto da chuva a peça segura (0..1): quem usa fica molhado mais devagar
RoupaModelo.IMPERMEAVEL = {
	capa_chuva = 0.85, parka = 0.55, jaqueta_militar = 0.35, jaqueta_couro = 0.3, moletom = 0.05,
	coturno = 0.08, bota_neve = 0.1, calca_termica = 0.08,
} :: { [string]: number }

RoupaModelo.POR_ID = {} :: { [string]: Roupa }
for _, r in RoupaModelo.LISTA do RoupaModelo.POR_ID[r.id] = r end

-- texto curto da função ("FRIO +2 · DEFESA 15% · BOLSOS +2")
function RoupaModelo.resumo(r: Roupa): string
	local t: { string } = {}
	if r.calor ~= 0 then table.insert(t, `CALOR {if r.calor > 0 then "+" else ""}{r.calor}`) end
	local imp = RoupaModelo.IMPERMEAVEL[r.id]
	if imp and imp >= 0.3 then table.insert(t, `CHUVA {math.floor(imp * 100 + 0.5)}%`) end
	if r.frio ~= 0 then table.insert(t, `FRIO +{r.frio}`) end
	if r.defesa > 0 then table.insert(t, `DEFESA {math.floor(r.defesa * 100 + 0.5)}%`) end
	if r.bolsos > 0 then table.insert(t, `BOLSOS +{r.bolsos}`) end
	if r.vel ~= 0 then table.insert(t, `VELOCIDADE {if r.vel > 0 then "+" else ""}{r.vel}`) end
	if r.folego < 1 then table.insert(t, `FÔLEGO -{math.floor((1 - r.folego) * 100 + 0.5)}%`)
	elseif r.folego > 1 then table.insert(t, `FÔLEGO +{math.floor((r.folego - 1) * 100 + 0.5)}%`) end
	return table.concat(t, " · ")
end

-- ===================== vestida (caixas por parte do corpo) =====================
local function mix(a: Color3, b: Color3, t: number): Color3 return a:Lerp(b, t) end

function RoupaModelo.montar(id: string, w: number): Types.Partes
	local r = RoupaModelo.POR_ID[id]
	local P: Types.Partes = { cabeca = {}, tronco = {}, bracoE = {}, bracoD = {}, pernaE = {}, pernaD = {} }
	if not r then return P end
	local cor, cor2 = hex(r.cor), hex(r.cor2)
	local esc, claro, preto = mix(cor, hex("#000000"), 0.25), mix(cor, hex("#ffffff"), 0.18), hex("#1a1a1a")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, i: number?, mat: Enum.Material?)
		local n = i or 0
		table.insert(L, { o = Vector3.new(x - n, y - n, z - n), s = Vector3.new(sx + 2 * n, sy + 2 * n, sz + 2 * n), c = c, mat = mat or TEC })
	end
	local T = P.tronco
	local bracos = { P.bracoE, P.bracoD }
	local pernas = { P.pernaE, P.pernaD }
	-- frente do tronco na camada `i` (coisas pintadas/costuradas na frente)
	local function F(x: number, y: number, sx: number, sy: number, c: Color3, i: number, gross: number?)
		B(T, x, y, 2 + i, sx, sy, gross or 0.06, c)
	end
	local function costas(x: number, y: number, sx: number, sy: number, c: Color3, i: number, gross: number?)
		local g = gross or 0.06
		B(T, x, y, -2 - i - g, sx, sy, g, c)
	end
	local function manga(len: number, c: Color3, i: number, punho: Color3?)
		for _, A in bracos do
			B(A, -w / 2, 2 - len, -2, w, len, 4, c, i)
			if punho then B(A, -w / 2, 2 - len, -2, w, 0.8, 4, punho, i + 0.04) end
		end
	end

	if r.lugar == "camisa" then
		local i = 0.3
		B(T, -4, 0, -2, 8, 12, 4, cor, i)
		B(T, -2, 11.3, -2, 4, 0.7, 4, esc, i + 0.04) -- gola
		if id == "camiseta" then
			manga(4, cor, i, esc)
			F(-1.5, 6, 3, 3, cor2, i) -- estampa (um sol desbotado)
			F(-0.5, 7, 1, 1, hex("#d6a23a"), i + 0.02)
		elseif id == "camisa_uv" then
			manga(11, cor, i, cor2)
			F(-0.15, 0, 0.3, 11.3, cor2, i) -- carcela dos botões
			for y = 2, 10, 2 do F(-0.1, y, 0.2, 0.2, hex("#f2ede0"), i + 0.02) end
			F(-3.2, 7.5, 2.2, 2.2, cor2, i); F(1, 7.5, 2.2, 2.2, cor2, i) -- bolsos do peito
			F(-3.2, 9.4, 2.2, 0.3, esc, i + 0.02); F(1, 9.4, 2.2, 0.3, esc, i + 0.02)
		else -- camisa tática: ombros com bolso e velcro, tronco de outra cor (combat shirt)
			B(T, -4, 0, -2, 8, 12, 4, mix(cor, hex("#8a8a7a"), 0.3), i) -- tronco respirável
			manga(11, cor, i, esc)
			for _, A in bracos do
				B(A, -w / 2, -2, 2, w, 2.4, 0.5, esc, i) -- bolso no braço
				B(A, -w / 2 + 0.5, -1.4, 2.5 + i, w - 1, 1.2, 0.06, cor2) -- velcro
				B(A, -w / 2, -6.5, 2, w, 1.4, 0.35, cor2, i) -- reforço no cotovelo
			end
			B(T, -4, 9.5, -2, 8, 2.5, 4, cor, i + 0.02) -- ombros
		end
	elseif r.lugar == "jaqueta" then
		local i = 0.55
		B(T, -4, 0, -2, 8, 12, 4, cor, i)
		B(T, -4, 0, -2, 8, 0.8, 4, esc, i + 0.04) -- barra
		manga(11.5, cor, i, esc)
		if id == "moletom" then
			F(-0.12, 0, 0.24, 11.4, esc, i) -- zíper
			F(-3, 1, 6, 3, esc, i, 0.25) -- bolso canguru
			F(-1, 9.4, 0.2, 1.8, cor2, i + 0.02); F(0.8, 9.4, 0.2, 1.8, cor2, i + 0.02) -- cordões
			costas(-3.2, 9, 6.4, 3.4, cor, i, 0.9) -- capuz caído nas costas
			costas(-2.6, 9.4, 5.2, 2.6, esc, i + 0.9, 0.06)
		elseif id == "jaqueta_couro" then
			B(T, -4, 0, -2, 8, 12, 4, cor, i, COURO)
			for k = 0, 10 do F(-1.2 + k * 0.12, k * 1.05, 0.2, 1.05, cor2, i, 0.08) end -- zíper em diagonal
			F(-3.6, 9, 2.4, 3, esc, i, 0.15); F(1.2, 9, 2.4, 3, esc, i, 0.15) -- lapelas
			F(-3.4, 3, 2, 0.3, cor2, i + 0.1); F(1.6, 3, 2, 0.3, cor2, i + 0.1) -- zíperes dos bolsos
			F(-2.8, 6, 0.8, 0.8, mix(cor, hex("#ffffff"), 0.25), i + 0.02) -- arranhões
			F(2.2, 1.5, 1.2, 0.5, mix(cor, hex("#ffffff"), 0.25), i + 0.02)
			for _, A in bracos do B(A, -w / 2, -4, -2, w, 0.5, 4, claro, i + 0.03, COURO) end
		elseif id == "capa_chuva" then
			-- capa amarela de PVC: comprida (desce até a coxa), botões de pressão, capuz em volta da cabeça
			B(T, -4, 0, -2, 8, 12, 4, cor, i, Enum.Material.SmoothPlastic)
			for _, L in pernas do B(L, -2, -3.5, -2, 4, 3.5, 4, cor, i, Enum.Material.SmoothPlastic) end
			for y = 2, 10, 2.6 do F(-0.3, y, 0.6, 0.6, cor2, i + 0.02) end
			F(-0.15, 0, 0.3, 11.4, cor2, i)
			for _, A in bracos do B(A, -w / 2, -9.5, -2, w, 1, 4, cor2, i + 0.05, Enum.Material.SmoothPlastic) end
			local C = P.cabeca
			B(C, -4, 0, -4, 8, 8.6, 0.6, cor, 0.35, Enum.Material.SmoothPlastic) -- capuz: trás
			B(C, -4.6, 0, -4, 0.6, 8.6, 6.5, cor, 0.35, Enum.Material.SmoothPlastic) -- lados
			B(C, 4, 0, -4, 0.6, 8.6, 6.5, cor, 0.35, Enum.Material.SmoothPlastic)
			B(C, -4, 8, -4, 8, 0.6, 7, cor, 0.35, Enum.Material.SmoothPlastic) -- topo com aba
			B(C, -4.4, 8.3, 2.8, 8.8, 0.4, 1.6, cor2, 0.3, Enum.Material.SmoothPlastic)
			B(C, -0.2, 0, 2.6, 0.4, 1.6, 0.2, cor2) -- cordão
		elseif id == "parka" then
			for k = 0, 4 do B(T, -4, 1.5 + k * 2.2, -2, 8, 0.3, 4, esc, i + 0.05) end -- gomos acolchoados
			for _, A in bracos do for k = 0, 3 do B(A, -w / 2, -8 + k * 2.5, -2, w, 0.3, 4, esc, i + 0.05) end end
			F(-0.15, 0, 0.3, 11.4, preto, i) -- zíper
			F(-3.6, 1.2, 2.8, 2.6, esc, i, 0.35); F(0.8, 1.2, 2.8, 2.6, esc, i, 0.35) -- bolsões
			F(-3.6, 5.5, 2.4, 2, esc, i, 0.25); F(1.2, 5.5, 2.4, 2, esc, i, 0.25)
			-- gola de pelo em volta do pescoço e capuz
			B(T, -3, 11.4, -2, 6, 1.2, 4, cor2, i + 0.35)
			costas(-3.4, 8.6, 6.8, 3.4, cor, i, 1.0); costas(-3.6, 11, 7.2, 1.3, cor2, i, 1.2)
		else -- jaqueta militar camuflada
			local manchas = { hex("#3e4628"), hex("#7a6a48"), hex("#2a2c22") }
			local k = 0
			for _, p in { { -3.5, 2 }, { 0.5, 4 }, { -2, 7 }, { 1.5, 9.5 }, { -3.6, 10 }, { 2.2, 1 } } do
				k += 1
				F(p[1], p[2], 2.2, 1.6, manchas[k % 3 + 1], i)
				costas(-p[1] - 2.2, p[2] + 0.5, 2.2, 1.6, manchas[(k + 1) % 3 + 1], i)
			end
			for _, A in bracos do
				B(A, -w / 2, -6, 2, w, 1.5, 0.06, manchas[1], i)
				B(A, -w / 2, -2, -2, w, 1.2, 0.06, manchas[2], i)
				B(A, -w / 2, -1.5, 2, w, 2, 0.4, esc, i) -- bolso no braço
			end
			F(-0.15, 0, 0.3, 11.4, cor2, i) -- carcela
			F(-3.5, 7.2, 2.8, 2.6, esc, i, 0.35); F(0.7, 7.2, 2.8, 2.6, esc, i, 0.35) -- bolsos do peito
			F(-3.5, 1.2, 2.8, 2.8, esc, i, 0.35); F(0.7, 1.2, 2.8, 2.8, esc, i, 0.35) -- bolsos de baixo
			F(1, 10.3, 2.2, 0.7, hex("#2a2c22"), i + 0.1) -- tarja do nome (sem nome)
		end
	elseif r.lugar == "calca" then
		local i = 0.3
		B(T, -4, 0, -2, 8, 1.3, 4, cor, i + 0.05) -- cós por cima da camisa
		B(T, -4, 0.4, -2, 8, 0.45, 4, hex("#2a2420"), i + 0.12) -- cinto
		F(-0.5, 0.35, 1, 0.6, hex("#9aa0a6"), i + 0.12, 0.08) -- fivela
		for _, L in pernas do
			B(L, -2, -9.4, -2, 4, 9.4, 4, cor, i)
			if id == "jeans" then
				B(L, -2, -9.4, -2, 4, 0.3, 4, cor2, i + 0.03) -- barra com costura
				B(L, -1.2, -6, 2 + i, 2.4, 2, 0.06, mix(cor, hex("#ffffff"), 0.3)) -- joelho gasto
				B(L, -2, -9, 2 + i, 0.15, 9, 0.06, cor2) -- costura
			elseif id == "calca_cargo" then
				B(L, -2, -6, 2, 4, 0.8, 0.4, esc, i) -- joelheira
				B(L, -2, -9.4, -2, 4, 0.6, 4, esc, i + 0.03) -- barra presa
			elseif id == "calca_termica" then
				for k = 0, 3 do B(L, -2, -8.6 + k * 2.2, -2, 4, 0.3, 4, cor2, i + 0.05) end -- gomos
			else -- leve: barra com elástico
				B(L, -2, -9.4, -2, 4, 0.7, 4, cor2, i + 0.04)
			end
		end
		if id == "calca_cargo" then -- bolsos laterais grandes nas coxas
			B(P.pernaE, -2.5 - i, -4.5, -1.2, 0.5, 3, 2.4, esc)
			B(P.pernaD, 2 + i, -4.5, -1.2, 0.5, 3, 2.4, esc)
			B(P.pernaE, -2.55 - i, -2, -1.2, 0.55, 0.5, 2.4, cor2)
			B(P.pernaD, 2 + i, -2, -1.2, 0.55, 0.5, 2.4, cor2)
		elseif id == "jeans" then -- bolsos de trás
			costas(-3.4, 0.2, 2.6, 1.0, cor2, i + 0.05); costas(0.8, 0.2, 2.6, 1.0, cor2, i + 0.05)
		end
	else -- calçados
		local sola = hex("#2a2420")
		for _, L in pernas do
			if id == "tenis" then
				B(L, -2, -12, -2, 4, 1.8, 4, cor, 0.32)
				B(L, -2, -12, -2, 4, 0.55, 4, hex("#f2ede0"), 0.42) -- solado branco grosso
				B(L, -2, -12, 2, 4, 1.4, 0.7, cor, 0.3) -- bico
				B(L, -2.35, -11.4, -1.5, 0.1, 0.6, 3, cor2) -- faixa do lado
				B(L, 2.25, -11.4, -1.5, 0.1, 0.6, 3, cor2)
				for k = 0, 2 do B(L, -1, -11 + k * 0.4, 2.35, 2, 0.15, 0.1, cor2) end -- cadarço
			elseif id == "coturno" then
				B(L, -2, -12, -2, 4, 3.6, 4, cor, 0.34, COURO)
				B(L, -2, -12, -2, 4, 0.8, 4, sola, 0.46, Enum.Material.Rubber) -- sola grossa com cravos
				B(L, -2, -12, 2, 4, 1.6, 0.8, cor, 0.32, COURO) -- biqueira
				for k = 0, 4 do B(L, -1.2, -10.8 + k * 0.5, 2.36, 2.4, 0.15, 0.08, cor2) end -- cadarço coiote
				B(L, -2, -8.6, -2, 4, 0.35, 4, mix(cor, hex("#ffffff"), 0.1), 0.36, COURO) -- borda de cima
			else -- bota de neve
				B(L, -2, -12, -2, 4, 3.2, 4, cor, 0.36)
				B(L, -2, -12, -2, 4, 0.7, 4, preto, 0.48, Enum.Material.Rubber)
				B(L, -2, -12, 2, 4, 1.5, 0.8, cor, 0.34)
				B(L, -2, -9.1, -2, 4, 0.8, 4, cor2, 0.55, TEC) -- pelo na borda
			end
		end
	end
	return P
end

-- ===================== dobrada no chão (pixels de 0,1 stud) e ícone 16x16 =====================
function RoupaModelo.noChao(id: string): { Caixa }
	local r = RoupaModelo.POR_ID[id]
	local L: { Caixa } = {}
	if not r then return L end
	local cor, cor2 = hex(r.cor), hex(r.cor2)
	local esc = cor:Lerp(hex("#000000"), 0.25)
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or TEC })
	end
	if r.lugar == "camisa" or r.lugar == "jaqueta" then
		local g = if r.lugar == "jaqueta" then 1.6 else 0.9
		B(-4, 0, -3.5, 8, g, 7, cor) -- dobrada
		B(-4.05, g * 0.45, -3.55, 8.1, 0.15, 7.1, esc) -- dobra
		B(-2, g, 2.5, 4, 0.3, 1, esc) -- gola
		B(-4, g, -3.5, 1.2, 0.08, 6, cor2); B(2.8, g, -3.5, 1.2, 0.08, 6, cor2) -- mangas dobradas por cima
		if r.lugar == "jaqueta" then B(-0.1, g, -3.5, 0.2, 0.1, 6, cor2) end -- zíper
	elseif r.lugar == "calca" then
		B(-2.5, 0, -4.5, 5, 1.1, 9, cor) -- dobrada no meio
		B(-2.5, 1.1, 3, 5, 0.3, 1.5, esc) -- cós
		B(-0.3, 1.1, 3.1, 0.6, 0.32, 0.5, hex("#9aa0a6")) -- botão/fivela
		B(-2.55, 0.5, -4.55, 5.1, 0.1, 9.1, cor2) -- costura
	else -- par de calçados
		local alto = if r.id == "tenis" then 1.8 elseif r.id == "coturno" then 3.6 else 3.2
		for _, x in { -2.8, 0.6 } do
			B(x, 0, -2.4, 2.2, 0.5, 4.8, hex("#2a2420"), Enum.Material.Rubber)
			B(x, 0.5, -2.2, 2.2, alto - 0.5, 2.6, cor)
			B(x, 0.5, 0.4, 2.2, 1.2, 2, cor) -- frente do pé
			B(x + 0.5, 1.2, 1.2, 1.2, 0.12, 1.0, cor2) -- cadarço/detalhe
			if r.id == "bota_neve" then B(x - 0.1, alto - 0.6, -2.3, 2.4, 0.7, 2.8, cor2) end
		end
	end
	return L
end

function RoupaModelo.icone(id: string): { { number | Color3 } }
	local r = RoupaModelo.POR_ID[id]
	if not r then return {} end
	local cor, cor2 = hex(r.cor), hex(r.cor2)
	local esc = cor:Lerp(hex("#000000"), 0.3)
	if r.lugar == "camisa" or r.lugar == "jaqueta" then
		local mangaLonga = r.lugar == "jaqueta" or r.id ~= "camiseta"
		return {
			{ 4, 3, 8, 12, cor }, { 1, 3, 3, if mangaLonga then 10 else 4, cor }, { 12, 3, 3, if mangaLonga then 10 else 4, cor },
			{ 6, 2, 4, 2, esc }, { 7, 4, 2, 10, if r.lugar == "jaqueta" then cor2 else cor },
			{ 5, 10, 2, 2, esc }, { 9, 10, 2, 2, esc },
		}
	elseif r.lugar == "calca" then
		return { { 4, 2, 8, 3, cor }, { 4, 5, 3, 10, cor }, { 9, 5, 3, 10, cor }, { 4, 2, 8, 1, esc }, { 7, 3, 2, 1, cor2 }, { 4, 13, 3, 2, esc }, { 9, 13, 3, 2, esc } }
	else
		local alto = if r.id == "tenis" then 3 else 7
		return {
			{ 2, 13 - alto, 5, alto, cor }, { 2, 12, 7, 3, cor }, { 2, 15, 7, 1, esc },
			{ 9, 13 - alto, 5, alto, cor }, { 9, 12, 6, 3, cor }, { 9, 15, 6, 1, esc },
			{ 3, 12, 2, 1, cor2 }, { 10, 12, 2, 1, cor2 },
		}
	end
end

return RoupaModelo
