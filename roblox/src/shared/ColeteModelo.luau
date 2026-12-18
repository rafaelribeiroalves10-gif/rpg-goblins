--!strict
-- Colete balístico (porta-placas) em blocos, no espaço de pixels do TRONCO do personagem
-- (x -4..4, y 0..12, z -2..2, frente = +Z). Verde-oliva gasto, porta-carregadores coiote, emblema de primeiros
-- socorros, torniquete, alças de ombro, faixa lateral com fivelas e alça de arrasto nas costas.
-- Também os lugares onde aparecem os furos de bala (FUROS) e a caixa de suprimentos onde se pega o colete.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local ColeteModelo = {}

local hex = Color3.fromHex
local TECIDO = Enum.Material.Fabric

-- superfícies que podem levar furo: { x min, x max, y min, y max, z da superfície, sentido (+1 frente, -1 costas) }
ColeteModelo.FUROS = {
	{ -3.8, 3.4, 5.9, 7.7, 3.1, 1 }, -- painel da frente, entre os bolsos e o emblema
	{ -3.4, 2.6, 2.2, 4.4, 4.2, 1 }, -- frente dos porta-carregadores
	{ -3.8, 3.4, 6, 10, -3.1, -1 }, -- costas, acima da bolsa
	{ -2.2, 1.8, 3, 7.5, -4, -1 }, -- bolsa das costas
}

function ColeteModelo.montar(): Types.Partes
	local P: Types.Partes = { colete = {} }
	local oliva, olivaEsc, olivaClaro = hex("#4b5232"), hex("#3a3f27"), hex("#5d6540")
	local coiote, coioteEsc = hex("#8a7553"), hex("#6e5c40")
	local fita, preto, fivela = hex("#2f3322"), hex("#1f1f1f"), hex("#5a5a5a")
	local terra = hex("#6b5a44")
	local C = P.colete
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(C, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or TECIDO })
	end

	-- ===== painéis com as placas =====
	B(-4.3, 1.5, 2, 8.6, 9, 1.1, oliva) -- frente
	B(-3, 10.5, 2, 6, 0.8, 1, oliva) -- recorte de cima da placa
	B(-4.3, 1.5, -3.1, 8.6, 9.8, 1.1, oliva) -- costas
	B(-4.31, 1.4, 1.99, 8.62, 0.25, 1.12, olivaEsc); B(-4.31, 1.4, -3.11, 8.62, 0.25, 1.12, olivaEsc) -- barra de baixo
	-- faixa lateral (cummerbund) com fivela
	for _, x in { 4, -4.45 } do
		B(x, 1.5, -2.1, 0.45, 5, 4.2, olivaEsc)
		B(x + (if x > 0 then 0.4 else -0.05), 3.4, 1.2, 0.1, 1.2, 0.8, fivela, Enum.Material.Plastic)
	end
	-- alças de ombro passando por cima
	for _, x in { 1.3, -3.7 } do
		B(x, 10.6, 2, 2.4, 1.85, 0.9, oliva)
		B(x, 12, -2.9, 2.4, 0.45, 5.8, oliva)
		B(x, 10.6, -2.9, 2.4, 1.85, 0.9, oliva)
		B(x + 0.3, 12.44, -1.5, 1.8, 0.06, 3, olivaClaro) -- acolchoado gasto
	end

	-- ===== frente: fitas MOLLE, porta-carregadores, emblema e torniquete =====
	for _, y in { 2.3, 3.5, 4.7 } do B(-4.2, y, 3.1, 8.4, 0.45, 0.12, fita) end
	for i, x in { -3.6, -1.15, 1.3 } do
		B(x, 1.8, 3.1, 2.3, 3.6, 1.1, coiote) -- bolso
		B(x - 0.05, 4.9, 3.1, 2.4, 0.9, 1.25, coioteEsc) -- aba
		B(x + 0.8, 4.6, 4.33, 0.7, 0.5, 0.06, preto) -- puxador
		if i == 2 then B(x + 0.2, 2.2, 4.21, 0.9, 1.1, 0.04, terra) end -- barro
	end
	B(-3.4, 8.2, 3.1, 2.6, 1.7, 0.1, hex("#c8b48a")) -- emblema de primeiros socorros
	B(-2.35, 8.4, 3.2, 0.5, 1.3, 0.04, hex("#a3231a")); B(-2.85, 8.8, 3.2, 1.5, 0.5, 0.04, hex("#a3231a"))
	B(1, 8, 3.1, 2.6, 2, 0.9, preto) -- torniquete na bolsinha
	B(1.2, 9.8, 3.4, 0.5, 0.7, 0.35, hex("#b02a20")) -- ponta vermelha do torniquete
	B(-2.6, 6.3, 3.11, 1.4, 0.8, 0.04, terra); B(2.5, 7.1, 3.11, 0.9, 0.6, 0.04, olivaClaro) -- sujeira e desbotado

	-- ===== costas: alça de arrasto e bolsa de hidratação =====
	B(-1, 10.3, -3.55, 2, 0.6, 0.45, fita)
	B(-2.2, 2.8, -4, 4.4, 5.2, 0.9, coiote)
	B(-2.25, 7.6, -4.1, 4.5, 0.6, 1, coioteEsc)
	B(-1.8, 3.4, -4.04, 1.2, 0.9, 0.04, terra)
	return P
end

-- caixa de suprimentos militar (onde o jogador pega o colete). Pixels de 0.1 stud, base no chão, frente = +Z.
function ColeteModelo.caixa(): { Caixa }
	local L: { Caixa } = {}
	local madeira, madeiraEsc = hex("#4e5634"), hex("#3b4127")
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or Enum.Material.WoodPlanks })
	end
	B(-18, 0, -11, 36, 16, 22, madeira) -- caixote verde
	for _, x in { -18.2, 16.2 } do B(x, -0.1, -11.2, 2, 16.2, 22.4, madeiraEsc) end -- cantoneiras
	B(-18.2, 6.5, -11.2, 36.4, 1.5, 22.4, madeiraEsc) -- cinta do meio
	B(-6, 9, 11, 12, 4, 0.2, hex("#c9b98a"), Enum.Material.SmoothPlastic) -- etiqueta pintada
	for i = 0, 4 do B(-5 + i * 2.2, 10, 11.15, 1.4, 2, 0.1, hex("#2a2a24"), Enum.Material.SmoothPlastic) end -- letras em blocos
	-- tampa aberta encostada atrás
	B(-18, 16, -14, 36, 15, 2, madeira)
	B(-18.2, 22, -14.2, 36.4, 1.5, 2.4, madeiraEsc)
	-- colete dobrado em cima (blocos verdes e bolsos coiote)
	B(-12, 16, -8, 24, 3, 16, hex("#4b5232"), Enum.Material.Fabric)
	for _, x in { -9, -3, 3 } do B(x, 19, 4, 5, 2.4, 3.5, hex("#8a7553"), Enum.Material.Fabric) end
	B(-11, 19, -6, 9, 1, 7, hex("#3a3f27"), Enum.Material.Fabric)
	return L
end

return ColeteModelo
