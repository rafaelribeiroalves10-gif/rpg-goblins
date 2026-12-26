--!strict
-- Fuzil 5,56 no estilo do IA2 brasileiro, em blocos e sem marca: polímero preto, trilho em cima em todo o
-- comprimento, guarda-mão curto com trilhos e furos, coronha esqueletada rebatível, alça e massa de mira rebatíveis,
-- quebra-chama, carregador curvo de 30 e a alavanca de manejo do lado esquerdo. Fita verde no guarda-mão e bandoleira
-- de paracord (fim do mundo).
-- Pixels, frente = +Z (vira -Z no Roblox), mão direita no cabo (PEGA). Mesmo encaixe de mão, carregador e curso do
-- ferrolho do fuzil AK, para usar a mesma animação de tiro e de troca de carregador.
-- Partes: corpo, ferrolho (alavanca de manejo + ferrolho visto pela janela) e carregador.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local IA2Modelo = {}

IA2Modelo.PEGA = Vector3.new(0, -4.5, -1.5)
IA2Modelo.CANO = Vector3.new(0, 1.6, 24.7) -- boca do quebra-chama
IA2Modelo.CURSO_FERROLHO = 5
IA2Modelo.CENTRO_CARREGADOR = Vector3.new(0, -3.8, 4.8)
IA2Modelo.JANELA = Vector3.new(-1, 2, 2.8) -- janela de ejeção (direita de quem atira)

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local POLIMERO = Enum.Material.SmoothPlastic

function IA2Modelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, ferrolho = {}, carregador = {} }
	local preto, pretoFosco, trilho, escuro = hex("#1c1d1f"), hex("#26282b"), hex("#2a2c2f"), hex("#121314")
	local metal, gasto = hex("#33363a"), hex("#4a4d52")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or POLIMERO })
	end
	local C, F, M = P.corpo, P.ferrolho, P.carregador

	-- ===== caixa da culatra (superior de alumínio, inferior de polímero) =====
	B(C, -1, 0.5, -4, 2, 2.7, 13, metal, METAL)
	B(C, -0.95, -1.2, -3.5, 1.9, 1.7, 9, preto)
	B(C, -0.9, -2.2, 2.6, 1.8, 1.2, 4.4, preto) -- poço do carregador
	B(C, -1.03, 1.2, 1, 0.05, 1.5, 3.6, escuro, METAL) -- janela de ejeção (direita)
	B(C, -1.04, 2.5, 4.9, 0.08, 0.6, 0.8, gasto, METAL) -- defletor de estojo
	B(C, 0.95, 0, -1.6, 0.12, 0.6, 0.9, gasto, METAL) -- seletor (esquerda)
	B(C, 0.95, -0.9, 2.8, 0.1, 0.6, 0.6, gasto, METAL) -- retém do carregador
	-- trilho em cima, do fim da caixa até o fim do guarda-mão, com as fendas
	B(C, -0.75, 3.2, -4, 1.5, 0.5, 21, trilho, METAL)
	for z = -3.6, 16.4, 1 do B(C, -0.78, 3.55, z, 1.56, 0.17, 0.42, escuro, METAL) end
	-- alça de mira rebatível (atrás) e massa de mira (frente)
	B(C, -0.55, 3.7, -3.2, 1.1, 1.3, 0.9, pretoFosco, METAL)
	B(C, -0.18, 4.4, -3.25, 0.36, 0.36, 0.06, hex("#050505"))
	B(C, -0.3, 3.7, 16, 0.6, 1.6, 0.6, pretoFosco, METAL)

	-- ===== cabo, guarda-mato e gatilho =====
	B(C, -0.8, -3, -2.6, 1.6, 1.8, 2, preto)
	B(C, -0.8, -4.8, -3.2, 1.6, 1.9, 2.1, preto)
	for y = -4.4, -2.8, 0.55 do B(C, -0.82, y, -3.25, 1.64, 0.18, 0.12, escuro) end -- ranhuras do cabo
	B(C, -0.3, -2.2, -0.6, 0.6, 0.4, 3.1, preto); B(C, -0.3, -2.2, 2.2, 0.6, 1.1, 0.4, preto)
	B(C, -0.25, -1.8, 0.6, 0.5, 1.0, 0.4, metal, METAL)

	-- ===== guarda-mão de polímero com trilhos e furos de ventilação =====
	B(C, -1.1, -0.1, 8.5, 2.2, 3.3, 8, preto)
	B(C, -1.22, 1, 9, 0.12, 0.8, 7, trilho, METAL); B(C, 1.1, 1, 9, 0.12, 0.8, 7, trilho, METAL) -- trilhos dos lados
	B(C, -0.6, -0.22, 9, 1.2, 0.12, 7, trilho, METAL) -- trilho de baixo
	for _, z in { 9.4, 11.2, 13 } do B(C, -1.13, 1.95, z, 2.26, 0.6, 1.1, escuro) end -- furos
	B(C, -1.16, -0.15, 15.2, 2.32, 3.4, 0.9, hex("#4d5a2c"), Enum.Material.Fabric) -- fita verde

	-- ===== cano, bloco de gases e quebra-chama =====
	B(C, -0.4, 1.2, 16.5, 0.8, 0.8, 6.2, metal, METAL)
	B(C, -0.6, 1.0, 16.5, 1.2, 1.6, 1.1, pretoFosco, METAL) -- bloco de gases
	B(C, -0.5, 1.1, 22.5, 1, 1, 2.2, pretoFosco, METAL)
	for _, z in { 22.8, 23.6 } do B(C, -0.52, 1.45, z, 1.04, 0.3, 0.5, escuro, METAL) end -- fendas do quebra-chama
	B(C, -0.25, 1.35, 24.7, 0.5, 0.5, 0.05, hex("#050505"))

	-- ===== coronha esqueletada rebatível =====
	B(C, -0.9, 0.4, -4.8, 1.8, 1.8, 0.8, metal, METAL) -- dobradiça
	B(C, -0.55, 1.2, -13, 1.1, 1, 8.2, preto) -- braço de cima
	B(C, -0.55, -2.2, -12.5, 1.1, 0.8, 4.2, preto) -- braço de baixo
	B(C, -0.55, -1.6, -8.4, 1.1, 0.8, 1.8, preto); B(C, -0.55, -0.9, -6.8, 1.1, 0.8, 1.8, preto) -- subindo em degraus até a caixa
	B(C, -0.55, -0.2, -5.4, 1.1, 0.8, 0.8, preto)
	B(C, -0.9, -2.6, -13.6, 1.8, 4.9, 0.8, hex("#2e2a26"), Enum.Material.Rubber) -- soleira de borracha
	B(C, -0.4, 1.2, -9.2, 0.8, 0.12, 2.4, gasto) -- apoio de rosto gasto
	-- bandoleira de paracord presa na coronha e na frente
	B(C, -0.15, -0.4, -12.8, 0.3, 0.3, 1.4, hex("#6b5a44"), Enum.Material.Fabric)
	B(C, 0.98, 0.9, 15.4, 0.3, 0.6, 0.6, hex("#6b5a44"), Enum.Material.Fabric)
	-- desgaste
	B(C, -1.02, 2.4, -2.8, 0.04, 0.4, 2, gasto, METAL); B(C, 0.98, 2.6, 6, 0.04, 0.3, 1.6, gasto, METAL)

	-- ===== ferrolho: alavanca de manejo (esquerda) e o ferrolho que aparece pela janela =====
	B(F, 0.95, 2.1, 5.2, 0.7, 0.5, 1.1, pretoFosco, METAL)
	B(F, 0.98, 2.25, 3.2, 0.1, 0.25, 2.2, metal, METAL)
	B(F, -1.05, 1.5, 1.4, 0.06, 0.9, 2.8, hex("#5a5d62"), METAL)

	-- ===== carregador curvo de 5,56 (30 tiros) =====
	B(M, -0.8, -3, 3, 1.6, 3, 3, pretoFosco, METAL)
	B(M, -0.8, -5.4, 3.4, 1.6, 2.4, 3, pretoFosco, METAL)
	B(M, -0.8, -7.2, 3.9, 1.6, 1.8, 3, pretoFosco, METAL)
	B(M, -0.85, -7.6, 3.9, 1.7, 0.5, 3.1, escuro, METAL)
	for _, y in { -2.4, -4.8, -6.6 } do B(M, -0.82, y, 3.5, 1.64, 0.2, 2.2, hex("#34373b"), METAL) end -- frisos
	B(M, -0.4, 0, 3.3, 0.8, 0.3, 2.4, hex("#c9a23a"), METAL) -- munição no topo
	return P
end

return IA2Modelo
