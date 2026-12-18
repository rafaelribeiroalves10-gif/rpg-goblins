--!strict
-- Capacete balístico em blocos, no espaço de pixels da CABEÇA do personagem (cubo x -4..4, y 0..8, z -4..4,
-- frente = +Z). Casco verde-oliva com capa de tecido e elástico, recorte das orelhas, trilhos laterais,
-- óculos de proteção na frente, jugular com queixeira e fita de identificação atrás.
-- Também os lugares das marcas de bala (MARCAS: amassados e raspões no casco).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local CapaceteModelo = {}

local hex = Color3.fromHex
local TECIDO = Enum.Material.Fabric

-- superfícies que podem levar marca: eixo da superfície ("x" ou "z") e valor nesse eixo, faixa do outro eixo
-- horizontal (h0..h1), faixa de y e sentido para fora (+1/-1)
export type Marca = { eixo: string, v: number, h0: number, h1: number, y0: number, y1: number, fora: number }
CapaceteModelo.MARCAS = {
	{ eixo = "x", v = 4.9, h0 = -3.5, h1 = 1.5, y0 = 6.6, y1 = 9, fora = 1 }, -- lado esquerdo
	{ eixo = "x", v = -4.9, h0 = -3.5, h1 = 1.5, y0 = 6.6, y1 = 9, fora = -1 }, -- lado direito
	{ eixo = "z", v = -4.9, h0 = -3.5, h1 = 3.5, y0 = 5, y1 = 9, fora = -1 }, -- nuca
	{ eixo = "z", v = 4.9, h0 = -4, h1 = 4, y0 = 8.3, y1 = 9.2, fora = 1 }, -- testa, acima dos óculos
} :: { Marca }

function CapaceteModelo.montar(): Types.Partes
	local P: Types.Partes = { capacete = {} }
	local oliva, olivaEsc, olivaClaro = hex("#4f5636"), hex("#3c4229"), hex("#66704a")
	local preto, trilho = hex("#1e1f1c"), hex("#2c2e2a")
	local C = P.capacete
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(C, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or TECIDO })
	end

	-- ===== casco (em degraus para arredondar) =====
	B(-4.9, 6.2, -4.9, 9.8, 2.9, 9.8, oliva) -- faixa principal, aba da frente logo acima das sobrancelhas
	B(-4.5, 9.1, -4.5, 9, 0.9, 9, oliva)
	B(-3.6, 10, -3.6, 7.2, 0.6, 7.2, oliva) -- topo
	B(-2.4, 10.6, -2.4, 4.8, 0.25, 4.8, olivaClaro) -- capa gasta no topo
	-- laterais e nuca descem (recorte das orelhas na frente)
	for _, x in { 4.4, -4.9 } do
		B(x, 3.8, -4.9, 0.5, 2.4, 5.6, oliva)
		B(x, 4.8, 0.7, 0.5, 1.4, 1.2, oliva) -- degrau do recorte
	end
	B(-4.9, 3.6, -4.9, 9.8, 2.6, 0.5, oliva) -- nuca
	B(-4.95, 3.5, -4.95, 9.9, 0.25, 0.6, olivaEsc) -- acabamento de borracha na borda de trás
	B(-4.95, 6.1, 4.4, 9.9, 0.3, 0.55, olivaEsc) -- borda da aba da frente

	-- ===== capa: elástico em volta com tiras de pano enfiadas =====
	B(-4.95, 7.5, -4.95, 9.9, 0.6, 9.9, olivaEsc)
	B(-3.2, 7.3, 4.92, 0.8, 1.6, 0.1, hex("#6e6249")); B(2.6, 7.4, 4.92, 0.6, 1.3, 0.1, hex("#7a6d50"))
	B(4.92, 7.2, -2.5, 0.1, 1.8, 0.7, hex("#6e6249")); B(-5.02, 7.35, 1, 0.1, 1.5, 0.6, hex("#7a6d50"))

	-- ===== trilhos laterais =====
	for _, x in { 4.9, -5.15 } do
		B(x, 6.35, -3.2, 0.25, 0.6, 5.8, trilho, Enum.Material.Plastic)
		B(x + (if x > 0 then 0.25 else -0.08), 6.45, -0.6, 0.08, 0.4, 0.4, hex("#6b6d66"), Enum.Material.Metal) -- parafuso
	end

	-- ===== óculos de proteção presos na frente (lentes cor de âmbar, armação preta) =====
	B(-4.6, 8.15, 4.9, 9.2, 0.55, 0.25, preto) -- tira
	for _, x in { -3.6, 0.4 } do
		B(x, 6.8, 4.95, 3.2, 1.9, 0.5, preto)
		B(x + 0.35, 7.05, 5.3, 2.5, 1.4, 0.2, hex("#a8762c"), Enum.Material.Glass)
		B(x + 0.5, 7.9, 5.5, 0.8, 0.35, 0.06, hex("#e0c48a"), Enum.Material.Glass) -- brilho
	end
	B(-0.4, 7.1, 5, 0.8, 0.8, 0.35, preto) -- ponte

	-- ===== jugular e queixeira =====
	for _, x in { 4.05, -4.25 } do B(x, 0.2, 1.1, 0.2, 3.7, 0.5, preto) end
	B(-1.4, -0.3, 3.6, 2.8, 0.7, 0.8, preto) -- queixeira
	B(-4.25, -0.25, 1.1, 0.2, 0.5, 2.8, preto); B(4.05, -0.25, 1.1, 0.2, 0.5, 2.8, preto)

	-- ===== atrás: fita com tipo sanguíneo e velcro =====
	B(-2, 4.4, -5, 4, 1, 0.1, hex("#c9bf9f"))
	for i = 0, 2 do B(-1.6 + i * 1.1, 4.6, -5.05, 0.6, 0.6, 0.06, hex("#7a231b")) end
	B(-1.5, 6.6, -5, 3, 1.4, 0.1, olivaEsc) -- velcro
	-- raspões e terra de uso
	B(3.5, 9.2, 4.55, 1, 0.2, 0.06, olivaClaro); B(4.96, 8.6, -3.8, 0.06, 0.3, 1.4, olivaClaro)
	B(-4.96, 5, -2, 0.06, 0.8, 1.5, hex("#6b5a44"))
	return P
end

return CapaceteModelo
