--!strict
-- Cinto de guarnição com suspensório (estilo do exército), em blocos, no espaço de pixels do TRONCO
-- (x -4..4, y 0..12, z -2..2, frente = +Z; +X do pixel = lado ESQUERDO do personagem).
-- No cinto: coldre de perna no lado direito (a pistola fica dentro), porta-carregador de pistola com dois
-- carregadores, porta-carregador duplo de fuzil, bainha de perna no lado esquerdo (a faca fica dentro) e cantil atrás.
-- Suspensório em H na frente e em Y nas costas (sai quando tem colete: o colete faz esse papel).
-- COLDRE e BAINHA: onde a pistola e a faca guardadas ficam, no espaço LOCAL do Torso em studs (frente = -Z,
-- +X = direita do personagem): o ponto `ancora` do modelo da arma vai em `pos`; o cano/lâmina (+Z do modelo)
-- aponta para baixo e o topo da arma (+Y do modelo) para a frente.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local CintoModelo = {}

local hex = Color3.fromHex
local TECIDO = Enum.Material.Fabric

-- eixos do modelo da arma no espaço do Torso: +X do modelo, +Y do modelo (o +Z sai do produto: para baixo)
CintoModelo.EIXO_X = Vector3.new(-1, 0, 0)
CintoModelo.EIXO_Y = Vector3.new(0, 0, -1)
CintoModelo.COLDRE = Vector3.new(1.17, -1.25, 0) -- quadril direito, abaixo da mão
CintoModelo.BAINHA = Vector3.new(-1.15, -1.6, 0.03) -- quadril esquerdo

function CintoModelo.montar(comColete: boolean): Types.Partes
	local P: Types.Partes = { cinto = {} }
	local fita, fitaEsc, oliva, olivaEsc = hex("#4a4f35"), hex("#363a26"), hex("#555c3a"), hex("#3c4129")
	local preto, couro, metal = hex("#1e1f1c"), hex("#2a2420"), hex("#7d7f78")
	local L = P.cinto
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or TECIDO })
	end

	-- ===== cinto de guarnição =====
	B(-4.35, 0, -2.35, 8.7, 1.4, 4.7, fita)
	for _, y in { 0.35, 0.95 } do B(-4.37, y, 2.33, 8.74, 0.08, 0.04, fitaEsc) end -- costura
	B(-1.1, 0.05, 2.35, 2.2, 1.3, 0.35, metal, Enum.Material.Metal) -- fivela
	B(-0.5, 0.35, 2.7, 1, 0.7, 0.06, hex("#4b4d48"), Enum.Material.Metal)

	-- ===== suspensório (só sem colete) =====
	if not comColete then
		for _, x in { 2.7, -3.5 } do
			B(x, 1.4, 2.0, 0.8, 10.6, 0.3, fita) -- frente (H)
			B(x - 0.1, 7, 2.25, 1, 0.8, 0.12, metal, Enum.Material.Metal) -- regulador
			B(x, 12, -2.35, 0.8, 0.45, 4.7, fita) -- por cima do ombro
			B(x, 9, -2.3, 0.8, 3, 0.3, fita) -- costas, descendo
		end
		B(1.5, 7, -2.3, 1.4, 2.2, 0.3, fita); B(-2.9, 7, -2.3, 1.4, 2.2, 0.3, fita) -- Y fechando
		B(-1.5, 5, -2.3, 3, 2.2, 0.3, fita)
		B(-0.45, 1.4, -2.3, 0.9, 3.8, 0.3, fita)
		B(-0.7, 5.6, -2.45, 1.4, 1, 0.12, metal, Enum.Material.Metal) -- argola do Y
	end

	-- ===== coldre de perna (direita = -X do pixel); a pistola entra por cima =====
	B(-5.0, -1.5, -0.3, 0.6, 1.6, 0.6, fitaEsc) -- tira descendo do cinto
	B(-5.26, -6.9, -0.84, 1.16, 5.4, 1.68, preto, Enum.Material.Plastic) -- concha
	B(-5.3, -2.2, -0.88, 1.24, 0.7, 1.76, hex("#2b2d29"), Enum.Material.Plastic) -- boca reforçada
	B(-5.32, -1.75, 0.6, 1.28, 0.5, 1.1, preto) -- tira de retenção por cima do cabo
	B(-5.34, -1.7, 1.5, 0.2, 0.4, 0.4, metal, Enum.Material.Metal) -- botão de pressão
	B(-5.3, -5.6, -1.1, 0.2, 0.9, 2.2, fitaEsc) -- presilha da perna

	-- ===== porta-carregador de pistola (frente direita), dois carregadores aparecendo =====
	B(-3.4, -1.6, 2.3, 1.8, 3, 1.1, oliva)
	B(-3.25, 1.4, 2.45, 0.7, 0.75, 0.75, preto, Enum.Material.Plastic); B(-2.45, 1.4, 2.45, 0.7, 0.75, 0.75, preto, Enum.Material.Plastic)
	B(-3.15, 1.98, 2.55, 0.5, 0.2, 0.5, hex("#c9a23a"), Enum.Material.Metal); B(-2.35, 1.98, 2.55, 0.5, 0.2, 0.5, hex("#c9a23a"), Enum.Material.Metal)

	-- ===== porta-carregador duplo de fuzil (frente esquerda) =====
	B(0.6, -2.4, 2.3, 3.6, 3.8, 1.5, oliva)
	B(0.55, 1.0, 2.3, 3.7, 0.55, 1.65, olivaEsc) -- aba
	B(2.35, -2.3, 3.82, 0.1, 3.3, 0.05, olivaEsc) -- divisória
	for _, x in { 1.3, 3.1 } do B(x, 0.55, 3.92, 0.5, 0.45, 0.12, preto, Enum.Material.Plastic) end -- fechos
	B(0.9, -1.4, 3.81, 1.0, 0.6, 0.04, hex("#6b5a44")) -- barro

	-- ===== bainha de perna (esquerda = +X do pixel); a faca entra por cima =====
	B(4.3, -3.6, -0.3, 0.6, 3.6, 0.6, fitaEsc)
	B(4.12, -8.7, -0.8, 0.96, 5.1, 1.4, couro, Enum.Material.Leather)
	B(4.08, -4.2, -0.84, 1.04, 0.6, 1.48, preto, Enum.Material.Leather) -- boca
	B(4.1, -8.9, -0.4, 0.9, 0.3, 0.6, metal, Enum.Material.Metal) -- ponteira

	-- ===== cantil nas costas (direita) =====
	B(-3.9, -2.6, -3.95, 2.8, 3.6, 1.6, oliva)
	B(-3.95, 0.6, -4.05, 2.9, 0.6, 1.7, olivaEsc)
	B(-2.85, 1.2, -3.6, 0.8, 0.5, 0.8, preto, Enum.Material.Plastic) -- tampa
	return P
end

return CintoModelo
