--!strict
-- Zumbis em blocos (mesmo sistema de pixels do sobrevivente: cabeça 8x8x8, tronco 8x12x4, braços/pernas 4x12x4, frente = +Z).
-- Rosto clássico do Roblox (olhos ovais + sorriso) desenhado em pixel art, com variações de zumbi.
local Types = require(script.Parent.Types)
local ChefesModelo = require(script.Parent.ChefesModelo)
local TernoModelo = require(script.Parent.TernoModelo)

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
	chefe: ChefesModelo.Chefe?, -- um dos chefes das ondas (Shared/ChefesModelo)
	exato: boolean?, -- sempre do mesmo tamanho
	unico: boolean?, -- zumbi de jogador que morreu infectado (o tipo some quando ele morre)
}

local ZumbiModelo = {}

ZumbiModelo.TIPOS = {
	andarilho = { nome = "Andarilho", pele = "#7f9a62", camisa = "#4a6a8a", calca = "#5a4632", vida = 100, velocidade = 8, dano = 15, escala = 1 },
	operario = { nome = "Operário", pele = "#6d8a5a", camisa = "#8b8f93", calca = "#3d5373", vida = 130, velocidade = 7, dano = 15, escala = 1 },
	corredor = { nome = "Corredor", pele = "#8a9a70", camisa = "#9a2a24", calca = "#2b2b2e", vida = 70, velocidade = 15, dano = 10, escala = 1 },
	brutamontes = { nome = "Brutamontes", pele = "#5e7a55", camisa = nil, calca = "#4d5638", vida = 320, velocidade = 6, dano = 30, escala = 1.35 },
	-- o homem de terno (Systems/Terno): vida da onda 5, sobe até a 100
	terno = { nome = "Homem de Terno", pele = "#8f9c7c", camisa = "#22242b", calca = "#2e313a", vida = 650, velocidade = 9, dano = 10, escala = 1, exato = true },
} :: { [string]: Tipo }
for _, c in ChefesModelo.LISTA do
	ZumbiModelo.TIPOS[ChefesModelo.id(c.onda)] = {
		nome = c.nome, pele = c.pele, camisa = c.camisa, calca = c.calca, vida = c.vida, velocidade = c.velocidade, dano = c.dano, escala = c.escala, chefe = c, exato = true,
	}
end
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

-- ===== variação: cada zumbi nasce de uma semente; a mesma semente dá sempre o mesmo zumbi =====
local PELES: { [string]: { string } } = {
	andarilho = { "#7f9a62", "#8c9a72", "#6f8c68", "#94987a", "#7a8a5a" },
	operario = { "#6d8a5a", "#7c8f63", "#5f8060", "#87906e" },
	corredor = { "#8a9a70", "#98a080", "#7b9072", "#a09a7c" },
	brutamontes = { "#5e7a55", "#6b7f52", "#56705c", "#76805c" },
}
local CAMISAS: { [string]: { string } } = {
	andarilho = { "#4a6a8a", "#7a4a42", "#6a6f52", "#8a8272", "#5a4a6a", "#b0a68e" },
	operario = { "#8b8f93", "#4f6276", "#6e6552", "#3f5a4a" },
	corredor = { "#9a2a24", "#2f5a7a", "#3a3a40", "#5a7a3a", "#8a6a2a" },
}
local CALCAS: { [string]: { string } } = {
	andarilho = { "#5a4632", "#3d4a5c", "#4a4a44", "#6b5e46" },
	operario = { "#3d5373", "#4a4438", "#2f3a4a" },
	corredor = { "#2b2b2e", "#3a3f4a", "#4a4a4e" },
	brutamontes = { "#4d5638", "#5a4a36", "#3f4650" },
}
local CABELOS = { "#2a1f18", "#4a3422", "#6e6a62", "#8a6a3a", "#1c1a1c" }
local CAPACETES = { "#e3b41f", "#d9dccf", "#d0641e", "#3d6e9a" }
local OSSO, CARNE = hex("#ded6bc"), hex("#5a1712")

function ZumbiModelo.montar(id: string, semente: number?, blindado: boolean?): Visual
	if id == "terno" then return TernoModelo.montar() end
	local t = ZumbiModelo.TIPOS[id] or ZumbiModelo.TIPOS.andarilho
	local chefe = t.chefe
	if chefe then id, semente = chefe.base, chefe.onda * 7919 end -- o corpo comum (sempre o mesmo) com os enfeites dele por cima
	-- sorteio próprio (Park-Miller): igual no servidor, no cliente e na vitrine
	local s = (math.floor(semente or 1) % 2147483646) + 1
	local function sorte(): number
		s = (s * 16807) % 2147483647
		return s / 2147483647
	end
	for _ = 1, 3 do sorte() end -- sementes vizinhas ficam bem diferentes
	local function um(lista: { string }): string return lista[math.min(#lista, 1 + math.floor(sorte() * #lista))] end
	local function chance(c: number): boolean return sorte() < c end
	local function cor(tabela: { [string]: { string } }, padrao: string): Color3
		local l = tabela[id]
		return hex(if l and not t.unico and not chefe then um(l) else padrao) -- zumbi de jogador fica com as cores dele
	end

	local P: Types.Partes = { cabeca = {}, tronco = {}, bracoE = {}, bracoD = {}, pernaE = {}, pernaD = {} }
	local pele, calca = cor(PELES, t.pele), cor(CALCAS, t.calca)
	local camisa = if t.camisa then cor(CAMISAS, t.camisa) else pele
	local sangue, sangueEsc, podre = hex("#7a1f18"), hex("#4a1210"), hex("#3c4a2c")
	local boca, dente = hex("#1a0f0c"), hex("#d8cfa0")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, i: number?, mat: Enum.Material?)
		local n = i or 0
		table.insert(L, { o = Vector3.new(x - n, y - n, z - n), s = Vector3.new(sx + 2 * n, sy + 2 * n, sz + 2 * n), c = c, mat = mat })
	end
	local H, T = P.cabeca, P.tronco
	local function F(x: number, y: number, sx: number, sy: number, c: Color3, z: number?) B(H, x, y, 4, sx, sy, z or 0.1, c) end
	local function S(x: number, y: number, sx: number, sy: number, c: Color3, tras: boolean?) B(T, x, y, if tras then -2.06 else 2, sx, sy, 0.06, c) end
	local escura = pele:Lerp(PRETO, 0.3)

	-- ===== rosto: olhos ovais (1x2) em pixels, com variações =====
	local espelho = if chance(0.5) then 1 else -1 -- de que lado ficam a ferida e o olho estragado
	local function lado(x: number, sx: number): number return if espelho > 0 then x else -x - sx end
	F(-2, 3, 1, 1, escura); F(1, 3, 1, 1, escura) -- olheiras
	F(lado(-4, 1), 6, 1, 1, pele:Lerp(podre, 0.4)); F(lado(2, 1), 1, 1, 1, pele:Lerp(podre, 0.35)) -- manchas de pele podre
	local olho = if id == "corredor" then 0.2 else sorte()
	F(lado(-2, 1), 4, 1, 2, PRETO)
	if olho < 0.35 then
		F(lado(1, 1), 4, 1, 2, hex("#d6dcc4")) -- olho branco, cego
	elseif olho < 0.55 then
		F(lado(0.6, 1.8), 3.6, 1.8, 2.8, CARNE); F(lado(1, 1), 4.4, 1, 1, PRETO, 0.14) -- olho arrancado
	else
		F(lado(1, 1), 4, 1, 2, PRETO)
	end
	if id == "brutamontes" then -- bravo: sobrancelhas inclinadas
		F(-3, 7, 1, 1, PRETO); F(-2, 6, 1, 1, PRETO); F(2, 7, 1, 1, PRETO); F(1, 6, 1, 1, PRETO)
	end

	-- boca: 1 mandíbula caída, 2 dentes cerrados, 3 sorriso manchado
	local tipoBoca = sorte()
	if tipoBoca < 0.45 then
		F(-2, 0, 4, 2.4, boca)
		for _, x in { -1.8, -0.5, 0.9 } do F(x, 1.7, 0.8, 0.7, dente, 0.16) end
		B(H, -2.5, -1.5, 1.6, 5, 1.1, 3, escura) -- o queixo pendurado
		B(H, -2.1, -0.45, 3.9, 4.2, 0.5, 0.5, sangueEsc); for _, x in { -1.5, 0.7 } do B(H, x, -0.4, 4.1, 0.8, 0.8, 0.4, dente) end
	elseif tipoBoca < 0.75 then
		F(-3, 1, 6, 1.2, boca)
		for _, x in { -2.6, -1.2, 0.2, 1.6 } do F(x, 1.1, 1, 0.9, dente, 0.14) end
		F(lado(1.6, 1.8), 0.4, 1.8, 2.4, CARNE, 0.12) -- bochecha rasgada
	else
		F(-2, 1, 4, 1, boca); F(-3, 2, 1, 1, boca); F(2, 2, 1, 1, boca); F(-0.5, 1, 1, 0.6, dente, 0.13)
	end
	F(lado(0, 1.5), -0.02, 1.5, 0.9, sangue, 0.12)

	-- ferida do lado da cabeça; às vezes com o osso do crânio aparecendo
	local xf = if espelho > 0 then 4 else -4.1
	B(H, xf, 3, -1, 0.1, 2.4, 2.6, sangueEsc)
	local cranio = chance(0.35)

	-- ===== cabeça: capuz, capacete, cabelo ou careca =====
	local cab = hex(um(CABELOS))
	local function cabelo()
		local estilo = sorte()
		if estilo < 0.3 then -- curto, falhado
			B(H, -4.1, 7, -4.1, 8.2, 1.4, 8, cab); B(H, -4.15, 4, -4.15, 8.3, 3.2, 2, cab)
			B(H, lado(1, 2), 8.3, 0, 2, 0.12, 3, pele)
		elseif estilo < 0.55 then -- comprido e sujo, caindo dos lados
			B(H, -4.3, 7.3, -4.3, 8.6, 1.2, 8.2, cab); B(H, -4.3, -1, -4.4, 8.6, 8.4, 1, cab)
			B(H, -4.45, 1, -4, 0.45, 6.5, 4.5, cab); B(H, 4, 2.5, -4, 0.45, 5, 4, cab)
			B(H, lado(-3.6, 1), 4.6, 3.9, 1, 3, 0.35, cab)
		elseif estilo < 0.75 then -- só tufos
			B(H, -4.1, 6, -4.1, 3, 2.3, 4, cab); B(H, 1.5, 7.4, -3, 2.4, 1, 3, cab); B(H, -1, 5, -4.2, 4, 2, 0.4, cab)
		elseif estilo < 0.87 then -- topete
			B(H, -1, 7.8, -4.2, 2, 1.8, 8, cab); B(H, -1, 3, -4.6, 2, 5, 0.6, cab)
		else -- careca com arranhões
			F(-1, 6.6, 3, 0.35, sangueEsc); F(-0.4, 7.3, 2.6, 0.35, sangueEsc)
		end
	end
	if chefe then
		if cranio then B(H, lado(0.6, 3), 6.4, 1.6, 3, 2.05, 2.5, OSSO) end -- o que ele usa na cabeça vem do ChefesModelo
	elseif id == "corredor" and chance(0.6) then -- capuz do moletom em volta da cabeça
		B(H, -4.6, 0, -4.3, 0.3, 8.4, 7.3, camisa); B(H, 4.3, 0, -4.3, 0.3, 8.4, 7.3, camisa)
		B(H, -4.6, 8, -4.6, 9.2, 0.4, 7.6, camisa); B(H, -4.6, 0, -4.6, 9.2, 8.4, 0.3, camisa)
	elseif id == "operario" and not blindado and chance(0.75) then -- capacete de obra, às vezes rachado
		local c = hex(um(CAPACETES))
		B(H, -4.4, 7.2, -4.4, 8.8, 1.9, 8.8, c); B(H, -4.4, 7.2, 4.4, 8.8, 0.5, 1.4, c)
		B(H, -0.7, 9.1, -4, 1.4, 0.4, 8, c:Lerp(PRETO, 0.12)) -- friso
		B(H, lado(1.5, 0.4), 7.8, 4.42, 0.4, 1.4, 0.06, PRETO); B(H, lado(1.8, 1.2), 7.7, 4.42, 1.2, 0.3, 0.06, PRETO)
	else
		if id == "corredor" then -- capuz caído nas costas
			B(T, -3.2, 10, -3.6, 6.4, 2.2, 1.6, camisa:Lerp(PRETO, 0.12))
		end
		if id ~= "brutamontes" or chance(0.3) then cabelo() end
		if cranio then
			B(H, lado(0.6, 3), 6.4, 1.6, 3, 2.05, 2.5, OSSO); B(H, lado(0.4, 3.4), 6, 4, 3.4, 0.5, 0.12, CARNE)
		end
	end

	-- ===== tronco: roupa por tipo =====
	local barra = camisa:Lerp(PRETO, 0.15)
	local function costelas(x: number, y: number) -- buraco na lateral mostrando as costelas
		S(x, y, 3.4, 4.2, CARNE)
		for k = 0, 2 do B(T, x + 0.2, y + 0.5 + k * 1.25, 2.02, 3, 0.55, 0.16, OSSO) end
	end
	local estilo = sorte()
	if id == "operario" then
		local forte, faixa = hex(um({ "#e0701e", "#c9c22a" })), hex("#d9dccf")
		B(T, -4.2, 0, 2, 3, 10, 0.25, forte); B(T, 1.2, 0, 2, 3, 10, 0.25, forte) -- colete (frente aberta)
		B(T, -4.2, 0, -2.25, 8.4, 10, 0.25, forte) -- costas
		B(T, -4.25, 4, 2.05, 3.1, 1, 0.25, faixa); B(T, 1.15, 4, 2.05, 3.1, 1, 0.25, faixa); B(T, -4.25, 4, -2.3, 8.5, 1, 0.1, faixa)
		if estilo < 0.5 then -- cinto de ferramentas
			local couro = hex("#5a3d22")
			B(T, -4.15, -0.1, -2.15, 8.3, 0.9, 4.3, couro); B(T, 2.2, -1.6, 2.1, 1.8, 2, 0.8, couro); B(T, -4.7, -1.8, -0.8, 0.6, 2.2, 1.8, couro)
			B(T, 2.8, 0, 2.3, 0.5, 1.8, 0.4, hex("#9a9ea2"), nil, Enum.Material.Metal)
		end
		S(-1, 6, 2, 3, sangue)
	elseif id == "corredor" then
		if estilo < 0.55 then
			B(T, -3, 1.5, 2, 6, 3, 0.12, barra) -- bolso canguru
			B(T, -1.5, 6.5, 2, 0.4, 4, 0.1, hex("#dddddd")); B(T, 1.1, 6.5, 2, 0.4, 4, 0.1, hex("#dddddd")) -- cordões
		else -- camisa de time: listras e número nas costas
			local claro = hex("#d9d6c8")
			B(T, -4.05, 5, -2.05, 8.1, 1, 4.1, claro); B(T, -4.05, 7, -2.05, 8.1, 0.6, 4.1, claro)
			S(-1.4, 1, 0.8, 3, claro, true); S(0.4, 1, 1.6, 0.7, claro, true); S(0.4, 3.3, 1.6, 0.7, claro, true); S(1.4, 1, 0.7, 3, claro, true)
		end
		S(1, 8, 2, 2, sangueEsc); S(-3, 6, 1, 1, sangue)
	elseif id == "brutamontes" then
		if estilo < 0.5 then -- avental de açougueiro
			local av = hex("#b8ad94")
			B(T, -3, -2.5, 2.02, 6, 11, 0.22, av); B(T, -3, 8.4, 2, 0.8, 3.7, 0.2, av); B(T, 2.2, 8.4, 2, 0.8, 3.7, 0.2, av)
			B(T, -4.1, 2.5, -2.12, 8.2, 0.6, 4.24, av:Lerp(PRETO, 0.2))
			B(T, -2, 0.5, 2.26, 3, 4, 0.05, sangueEsc); B(T, 0, 4, 2.27, 2.4, 3, 0.05, sangue); B(T, -2.4, -2, 2.27, 1.2, 1.4, 0.05, sangue)
		else -- suspensórios
			for _, x in { -3, 2 } do B(T, x, 0, 2, 1, 12, 0.1, hex("#3a2a1e")); B(T, x, 0, -2.1, 1, 12, 0.1, hex("#3a2a1e")) end
			S(-1.6, 1.8, 3.4, 0.4, hex("#3c2a22")); for _, x in { -1.2, -0.1, 1 } do S(x, 1.4, 0.3, 1.2, hex("#3c2a22")) end -- cicatriz costurada
			B(T, -2, 3.2, 1.9, 4, 3, 0.5, pele:Lerp(PRETO, 0.06)) -- barriga
		end
		B(T, -4.05, 9.5, -2.7, 8.1, 2.4, 0.8, pele:Lerp(PRETO, 0.12)) -- corcunda
	else -- andarilho (e o zumbi de jogador)
		B(T, -4.15, -0.15, -2.15, 8.3, 1, 4.3, barra)
		if t.unico then
			S(-3, 2, 2, 2, pele); S(1, 7, 1, 2, pele)
		elseif estilo < 0.3 then -- escritório: gola, gravata torta e bolso
			B(T, -2, 10.8, 1.95, 4, 1.2, 0.35, camisa:Lerp(hex("#ffffff"), 0.35))
			B(T, -0.5, 4.5, 2.05, 1.1, 6.4, 0.15, hex(um({ "#7a2030", "#28344e", "#3f5a3a" }))); B(T, -0.1, 3.4, 2.05, 1.1, 1.4, 0.15, hex("#5a1a26"))
			S(1.6, 7, 1.6, 1.8, barra)
		elseif estilo < 0.6 then -- xadrez
			local risco = camisa:Lerp(PRETO, 0.35)
			for _, y in { 2.5, 5.5, 8.5 } do B(T, -4.05, y, -2.05, 8.1, 0.7, 4.1, risco) end
			S(-2.4, 0.9, 0.7, 11, risco); S(1.8, 0.9, 0.7, 11, risco)
		elseif estilo < 0.8 then -- jaqueta aberta por cima
			local jaq = hex(um({ "#4a3a2a", "#2f3a34", "#5a5e66" }))
			B(T, -4.25, 0, -2.3, 8.5, 12, 0.5, jaq); B(T, -4.25, 0, 1.9, 2.6, 12, 0.45, jaq); B(T, 1.65, 0, 1.9, 2.6, 12, 0.45, jaq)
			B(T, -4.3, 0, -2, 0.3, 12, 4, jaq); B(T, 4, 0, -2, 0.3, 12, 4, jaq)
		else -- camiseta rasgada mostrando a pele
			S(-3, 2, 2, 2, pele); S(1, 7, 1, 2, pele); S(1.4, 1, 2, 3, pele); S(-2, 4, 3, 2, pele, true)
		end
		S(-1, 9, 3, 2, sangueEsc); S(-2, 4, 3, 2, sangueEsc, true)
	end
	if chance(if id == "operario" then 0.2 else 0.5) then costelas(lado(-3.8, 3.4), if id == "brutamontes" then 6.5 else 3.5) end
	if chance(0.3) then S(-1, 0.8, 2.6, 2.2, CARNE); B(T, -0.7, -0.8, 2, 0.7, 2.6, 0.5, sangue); B(T, 0.6, -0.2, 2, 0.6, 1.8, 0.5, sangue) end -- barriga aberta
	B(T, lado(1.6, 2.2), 11, -1.2, 2.2, 1.1, 2.6, sangueEsc) -- mordida no ombro

	-- ===== braços (bracoE = braço direito) =====
	local ossoBraco = if chance(0.4) then (if chance(0.5) then "E" else "D") else ""
	local mangaCurta = chance(0.5)
	for _, l in { "E", "D" } do
		local L = P["braco" .. l]
		B(L, -2, -10, -2, 4, 1, 4, pele:Lerp(PRETO, 0.25), 0.02) -- mão escurecida
		for _, x in { -1.8, -0.4, 1 } do B(L, x, -10.7, 0.9, 0.8, 0.8, 1, escura) end -- dedos em garra
		if id == "brutamontes" then
			B(L, -2.2, -1.5, -2.2, 4.4, 3.4, 4.4, pele:Lerp(PRETO, 0.05)) -- ombro inchado
			if l == "E" then
				if estilo < 0.5 then B(L, -2, -8.5, -2, 4, 2.5, 4, hex("#b9b09a"), 0.12, Enum.Material.Fabric)
				else for _, y in { -4, -5.2 } do B(L, -2, y, -2, 4, 0.5, 4, hex("#6b6b6e"), 0.1, Enum.Material.Metal) end end -- corrente
			end
		elseif id == "corredor" and estilo < 0.55 then
			if l == "E" then B(L, -2, -8, -2, 4, 10, 4, camisa, 0.15)
			else B(L, -2, -5, -2, 4, 7, 4, camisa, 0.15); B(L, -1.5, -5.4, 2.1, 1, 0.6, 0.1, camisa) end -- manga rasgada
		elseif id == "andarilho" and not t.unico and estilo >= 0.6 and estilo < 0.8 then
			B(L, -2, -7, -2, 4, 9, 4, T[2].c, 0.2) -- manga da jaqueta
		elseif l == "E" or mangaCurta then
			B(L, -2, -2, -2, 4, 4, 4, camisa, 0.2)
		else
			B(L, -2, 0, -2, 4, 2, 4, camisa, 0.2); B(L, -1, -1, 2, 1, 1, 0.15, camisa) -- arrancada no ombro
		end
		if l == ossoBraco then -- antebraço comido: carne e os dois ossos
			B(L, -1.6, -7.5, 1.4, 3.2, 3.6, 0.72, CARNE)
			B(L, -1.1, -7.8, 1.9, 0.7, 4.2, 0.5, OSSO); B(L, 0.4, -7.8, 1.9, 0.7, 4.2, 0.5, OSSO)
		else
			B(L, -1, -6.5, 2, 2, 1.6, 0.08, if chance(0.5) then sangue else pele:Lerp(podre, 0.4))
		end
		if id == "operario" and l == "D" and chance(0.6) then B(L, -2, -10, -2, 4, 2.4, 4, hex("#a07a3a"), 0.14, Enum.Material.Fabric) end -- luva
	end

	-- ===== pernas =====
	local semSapato = if chance(0.3) then (if chance(0.5) then "E" else "D") else ""
	local joelho = if chance(0.5) then "E" else "D"
	for _, l in { "E", "D" } do
		local L = P["perna" .. l]
		if id == "brutamontes" then
			B(L, -2, -12, -2, 4, 5, 4, pele, 0.01) -- canela de fora (bermuda rasgada), descalço
			B(L, -2.1, -7.2, -2.1, 4.2, 0.4, 4.2, calca:Lerp(hex("#ffffff"), 0.2))
			B(L, -2, -12, 1.6, 4, 0.5, 0.5, hex("#2a2420"))
		elseif l == semSapato then
			B(L, -2, -12, -2, 4, 2, 4, pele, 0.02); B(L, -2, -12, 1.9, 4, 0.6, 0.6, escura) -- pé descalço
		elseif id == "corredor" then
			B(L, -2, -12, -2, 4, 2, 4, hex("#d8d8d0"), 0.12); B(L, -2, -12, -2, 4, 0.5, 4, camisa:Lerp(PRETO, 0.2), 0.16) -- tênis
		else
			B(L, -2, -12, -2, 4, if id == "operario" then 3.2 else 2.5, 4, hex(if id == "operario" then "#5a4026" else "#2a211b"), 0.12) -- botina ou sapato
		end
		if l == joelho and id ~= "brutamontes" then
			B(L, -1.2, -7, 2, 2.4, 2, 0.08, CARNE); B(L, -0.6, -6.6, 2.02, 1.2, 1.2, 0.16, OSSO) -- joelho ralado até o osso
			B(L, -1.5, -5, 2, 3, 0.5, 0.1, calca:Lerp(hex("#ffffff"), 0.3))
		else
			B(L, -1.5, -4, 2, 2, 2, 0.06, calca:Lerp(sangueEsc, 0.6))
		end
	end

	if blindado then -- colete tático e capacete por cima de tudo
		local lona, escuro = hex(um({ "#3a4230", "#2c3138", "#4a4232" })), hex("#1f2224")
		B(T, -4.3, 2, 2.05, 8.6, 9, 0.55, lona); B(T, -4.3, 2, -2.6, 8.6, 9, 0.5, lona); B(T, -4.4, 2.5, -2.1, 0.3, 5, 4.2, lona); B(T, 4.1, 2.5, -2.1, 0.3, 5, 4.2, lona)
		for _, x in { -3.4, -0.9, 1.6 } do B(T, x, 2.6, 2.6, 1.9, 2.4, 0.5, escuro) end -- porta-carregadores
		B(T, -2.6, 8.2, 2.6, 5.2, 1.2, 0.1, escuro); B(T, 1, 5.6, 2.6, 1.6, 1.4, 0.08, sangueEsc)
		B(H, -4.8, 5.6, -4.8, 9.6, 3.6, 9.4, lona); B(H, -4.8, 3, -4.8, 9.6, 2.8, 4.6, lona); B(H, -4.7, 5.2, 4.5, 9.4, 0.6, 0.5, escuro) -- capacete
		B(H, -4.6, -0.2, -1, 0.3, 5.6, 0.7, escuro); B(H, 4.3, -0.2, -1, 0.3, 5.6, 0.7, escuro) -- jugular
	end
	if chefe then ChefesModelo.enfeitar(P, chefe) end
	return { partes = P, pele = pele, tronco = camisa, calca = calca }
end

return ZumbiModelo
