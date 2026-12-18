--!strict
-- Mochila de lona em blocos, nas costas, no espaço de pixels do TRONCO (x -4..4, y 0..12, z -2..2, frente = +Z,
-- costas = -Z). Lona marrom gasta com remendo, aba de cima com correias de couro e fivelas, bolso de fora, bolsos
-- laterais (cantil num deles), saco de dormir enrolado em cima, caneca pendurada e alças de ombro.
-- Com colete, a mochila vai mais para trás (por cima do colete) e as alças passam por cima das alças dele.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local MochilaModelo = {}

local hex = Color3.fromHex
local LONA = Enum.Material.Fabric

function MochilaModelo.montar(comColete: boolean): Types.Partes
	local P: Types.Partes = { mochila = {} }
	local lona, lonaEsc, lonaClara = hex("#7a5f3e"), hex("#5e472d"), hex("#8f7550")
	local couro, fivela = hex("#3d2a1a"), hex("#8a8a82")
	local rolo, roloEsc = hex("#4a5a6a"), hex("#36424e")
	local L = P.mochila
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or LONA })
	end
	local zb = if comColete then -4.15 else -2 -- onde a mochila encosta (costas do tronco ou do colete)

	-- ===== corpo =====
	B(-3.6, 1, zb - 4.2, 7.2, 8.6, 4.2, lona)
	B(-3.65, 0.8, zb - 4.25, 7.3, 0.5, 4.3, lonaEsc) -- fundo reforçado
	B(-3.75, 8.3, zb - 4.45, 7.5, 2.3, 4.45, lonaEsc) -- aba de cima
	for _, x in { -2.6, 1.8 } do -- correias de couro descendo da aba, com fivela
		B(x, 5.6, zb - 4.5, 0.8, 4.6, 0.1, couro, Enum.Material.Leather)
		B(x - 0.1, 6.4, zb - 4.58, 1, 0.8, 0.1, fivela, Enum.Material.Metal)
	end
	B(1.2, 3.3, zb - 4.22, 1.6, 1.4, 0.04, lonaClara) -- remendo costurado
	for i = 0, 3 do B(1.2 + i * 0.45, 3.2, zb - 4.25, 0.2, 0.1, 0.04, couro) end -- pontos da costura

	-- ===== bolso de fora =====
	B(-2.4, 1.6, zb - 5.4, 4.8, 3.8, 1.2, lonaClara)
	B(-2.5, 4.6, zb - 5.55, 5, 1, 1.35, lonaEsc) -- aba do bolso
	B(-0.3, 4.2, zb - 5.6, 0.6, 0.6, 0.1, fivela, Enum.Material.Metal) -- fecho
	B(-1.8, 2, zb - 5.42, 1.2, 0.7, 0.04, hex("#5a4a36")) -- sujeira

	-- ===== bolsos laterais e cantil =====
	for _, x in { 3.6, -4.6 } do B(x, 1.5, zb - 3.6, 1, 4, 3, lonaClara) end
	B(3.75, 4.5, zb - 3, 0.75, 2.3, 1.8, hex("#6f7368"), Enum.Material.Metal) -- cantil saindo do bolso
	B(3.85, 6.8, zb - 2.4, 0.55, 0.5, 0.6, hex("#2a2a26"), Enum.Material.Plastic) -- tampa

	-- ===== saco de dormir enrolado em cima, preso com duas tiras =====
	B(-4.7, 10.6, zb - 3.7, 9.4, 2.2, 2.9, rolo)
	B(-4.75, 10.9, zb - 3.4, 0.1, 1.6, 2.3, roloEsc); B(4.65, 10.9, zb - 3.4, 0.1, 1.6, 2.3, roloEsc) -- pontas (espiral)
	for _, x in { -2.8, 2 } do B(x, 10.5, zb - 3.8, 0.7, 2.4, 3.1, couro, Enum.Material.Leather) end

	-- ===== caneca pendurada =====
	B(-3.4, 1.2, zb - 5.95, 1.3, 1.3, 0.55, hex("#9a9c96"), Enum.Material.Metal)
	B(-3, 2.5, zb - 5.75, 0.5, 0.4, 0.15, hex("#6f716b"), Enum.Material.Metal) -- alça

	-- ===== alças de ombro =====
	for _, x in { 1.5, -2.6 } do
		if comColete then
			-- por cima das alças do colete: passa no ombro e desce um pouco na frente
			B(x, 12.45, zb, 1.1, 0.45, 7.3, couro, Enum.Material.Leather)
			B(x, 10.6, 3.1, 1.1, 2.3, 0.3, couro, Enum.Material.Leather)
		else
			B(x, 12, -2.2, 1.1, 0.45, 4.5, couro, Enum.Material.Leather) -- em cima do ombro
			B(x, 4.5, 2, 1.1, 7.9, 0.3, couro, Enum.Material.Leather) -- descendo pela frente da camiseta
			B(x - 0.1, 5.5, 2.25, 1.3, 0.6, 0.12, fivela, Enum.Material.Metal) -- regulador
		end
	end
	return P
end

return MochilaModelo
