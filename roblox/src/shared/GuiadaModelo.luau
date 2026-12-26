--!strict
-- Lançador teleguiado moderno em blocos (desenho próprio, sem marca): tubo de polímero escuro que se troca inteiro,
-- com protetores nas pontas, preso num berço com o visor eletrônico do lado do rosto, dois cabos, bateria e antena.
-- Pixels, frente = +Z (vira -Z no Roblox), +X = esquerda de quem segura; o eixo do tubo é x = 0, y = 0.
-- Partes: corpo (berço, visor e cabos); tubo (sai e entra na recarga); tampa (membrana da frente: some no tiro);
--   led (luzes do visor: verde pronto, amarelo procurando, vermelho travado ou vazio).
-- GuiadaModelo.voando() = o míssil com asas.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local GuiadaModelo = {}

GuiadaModelo.ESCALA = 0.1
GuiadaModelo.PEGA = Vector3.new(0, -8.2, 2)
GuiadaModelo.CANO = Vector3.new(0, 0, 19.6)
GuiadaModelo.TRAS = Vector3.new(0, 0, -17.6)
GuiadaModelo.FUNDO_TUBO = Vector3.new(0, -2.8, 5) -- a mão esquerda segura o tubo novo por baixo, aqui
GuiadaModelo.CENTRO_VOANDO = Vector3.new(0, 0, 8)

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local PLASTICO = Enum.Material.Plastic
local POLIMERO, POLIMERO_CLARO, ACO, ACO_CLARO, PRATA = hex("#24262a"), hex("#2b2d31"), hex("#2e2f33"), hex("#4a4c52"), hex("#858990")
local AREIA, LARANJA, BORRACHA = hex("#a8946a"), hex("#c2572a"), hex("#262320")

local function fazer(L: { Caixa })
	return function(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
end
local function cilindro(B: any, r: number, z: number, comp: number, c: Color3, mat: Enum.Material?)
	B(-r, -r * 0.62, z, 2 * r, r * 1.24, comp, c, mat)
	B(-r * 0.62, -r, z, r * 1.24, 2 * r, comp, c, mat)
end

function GuiadaModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, tubo = {}, tampa = {}, led = {} }
	-- tubo descartável: polímero, faixas areia, protetores de borracha e anéis de metal
	local U = fazer(P.tubo)
	cilindro(U, 2.5, -14, 30, POLIMERO, PLASTICO)
	cilindro(U, 2.62, 10.6, 2.2, AREIA); cilindro(U, 2.62, -10.4, 1.4, AREIA)
	cilindro(U, 2.7, 8.8, 0.8, PRATA, METAL); cilindro(U, 2.7, -7.6, 0.8, PRATA, METAL)
	for _, z in { -17.4, 15.4 } do
		cilindro(U, 3.5, z, 4, BORRACHA, Enum.Material.Rubber)
		cilindro(U, 3.6, z + 1.6, 0.7, LARANJA)
	end
	U(-2.55, -0.9, 1, 0.06, 1.8, 0.7, LARANJA); U(-2.55, -0.9, 2.4, 0.06, 1.8, 0.7, LARANJA); U(-2.55, -0.5, 4, 0.06, 1, 4, hex("#e8dfc8"))
	U(-2, -2, -17.45, 4, 4, 0.05, hex("#050505"))
	U(-2.2, -2.2, 19.3, 4.4, 4.4, 0.05, hex("#050505"))
	local M = fazer(P.tampa)
	cilindro(M, 2.4, 19.36, 0.3, LARANJA); M(-0.3, -2, 19.66, 0.6, 4, 0.08, hex("#e8dfc8"))

	-- berço por baixo, garras, ombreira e cabos
	local B = fazer(P.corpo)
	B(-1.7, -3.7, -6, 3.4, 1.1, 16, ACO, METAL)
	for _, z in { -5.4, 6.6 } do B(-3, -3.2, z, 0.5, 3.4, 1.6, PRATA, METAL); B(2.5, -3.2, z, 0.5, 3.4, 1.6, PRATA, METAL) end
	B(-1.9, -4.6, -5.6, 3.8, 1, 5, BORRACHA, Enum.Material.Rubber)
	B(-0.8, -7.6, 0.9, 1.6, 4, 2.2, POLIMERO_CLARO, PLASTICO); B(-0.85, -8.1, 0.8, 1.7, 0.6, 2.4, ACO_CLARO, METAL)
	B(-0.3, -5.6, 3, 0.6, 0.3, 2.6, ACO, METAL); B(-0.3, -5.6, 5.5, 0.6, 2, 0.3, ACO, METAL)
	B(-0.2, -4.8, 3.9, 0.4, 1.2, 0.4, LARANJA)
	B(-0.8, -7.2, 7.4, 1.6, 3.6, 2, POLIMERO_CLARO, PLASTICO)
	B(-1.4, -5.9, -3.4, 2.8, 1.4, 3.4, ACO_CLARO, METAL) -- bateria
	B(-1.42, -5.5, -2.8, 0.04, 0.6, 2, LARANJA)
	-- visor eletrônico na frente do rosto: caixa, viseira de borracha atrás, lentes na frente, alça e antena
	B(2.3, 1.2, 3.4, 1.2, 1.4, 4, PRATA, METAL) -- braço que prende no berço
	B(2.5, -2.8, 4.4, 0.8, 4.2, 1.6, PRATA, METAL)
	B(3.2, 2, 2.6, 5.4, 4.4, 6, POLIMERO, PLASTICO)
	B(3.4, 6.4, 3.4, 5, 0.6, 4.4, ACO, METAL)
	B(4.4, 2.8, 1.2, 3, 2.8, 1.4, BORRACHA, Enum.Material.Rubber)
	B(5, 3.3, 1.14, 1.8, 1.8, 0.06, hex("#3f7a4a"), Enum.Material.Glass)
	B(3.6, 2.4, 8.6, 2.6, 2.6, 0.8, ACO, METAL); B(3.9, 2.7, 9.4, 2, 2, 0.06, hex("#5a8fb0"), Enum.Material.Glass)
	B(6.7, 3.6, 8.6, 1.5, 1.5, 0.6, ACO, METAL); B(6.95, 3.85, 9.2, 1, 1, 0.06, hex("#a1302a"), Enum.Material.Glass)
	B(8.6, 2.6, 3.6, 0.5, 2.6, 0.6, ACO_CLARO, METAL); B(8.6, 2.6, 7, 0.5, 2.6, 0.6, ACO_CLARO, METAL); B(8.9, 2.6, 3.6, 0.5, 0.6, 4, ACO_CLARO, METAL)
	B(7.6, 7, 3.8, 0.4, 5, 0.4, hex("#17181a"), METAL); B(7.5, 11.8, 3.7, 0.6, 0.6, 0.6, LARANJA)
	-- desgaste: fita e ferrugem (o fim do mundo chega até na tecnologia)
	B(3.1, 1.9, 6.2, 5.6, 4.6, 0.8, hex("#8d8d88"), Enum.Material.Fabric)
	B(-1.72, -3.4, 4, 0.04, 0.7, 2.4, hex("#7a3e1f"), Enum.Material.CorrodedMetal)
	-- luzes do visor (viradas para o rosto)
	local L = fazer(P.led)
	for i = 0, 2 do L(3.5, 5.4 - i * 0.9, 2.5, 0.6, 0.6, 0.1, hex("#4fd06a"), Enum.Material.Neon) end
	return P
end

-- míssil voando: corpo fino, bico de vidro, 4 asas no meio e 4 lemes atrás
function GuiadaModelo.voando(): { Caixa }
	local L: { Caixa } = {}
	local B = fazer(L)
	cilindro(B, 1.8, 0, 15, hex("#c9c2b5"))
	cilindro(B, 1.86, 3, 1, LARANJA); cilindro(B, 1.86, 11.4, 0.8, ACO, METAL)
	cilindro(B, 1.4, 15, 1.6, ACO, METAL)
	B(-0.8, -0.8, 16.6, 1.6, 1.6, 0.8, hex("#5a8fb0"), Enum.Material.Glass)
	B(-4.6, -0.15, 6, 9.2, 0.3, 3, ACO_CLARO, METAL); B(-0.15, -4.6, 6, 0.3, 9.2, 3, ACO_CLARO, METAL)
	B(-3.4, -0.15, 0.2, 6.8, 0.3, 1.8, LARANJA); B(-0.15, -3.4, 0.2, 0.3, 6.8, 1.8, LARANJA)
	B(-1.1, -1.1, -0.4, 2.2, 2.2, 0.4, hex("#17181a"), METAL)
	return L
end

return GuiadaModelo
