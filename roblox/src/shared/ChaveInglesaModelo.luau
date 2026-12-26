--!strict
-- Chave inglesa grande, de aço gasto, com a rosca de regular e sangue seco: a arma de mão do Paciente Zero (Systems/Terno).
-- Pixels: o cabo corre em +Z (do pé até a boca), a boca abre para -Y. A mão segura em PEGA.
local Types = require(script.Parent.Types)
type Caixa = Types.Caixa
local ChaveInglesaModelo = {}

ChaveInglesaModelo.PEGA = Vector3.new(0, 0, 3)
ChaveInglesaModelo.ESCALA = Vector3.new(0.08, 0.07, 0.07)

local hex = Color3.fromHex
local METAL = Enum.Material.Metal

function ChaveInglesaModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {} }
	local aco, claro, escuro = hex("#7d828a"), hex("#a9aeb6"), hex("#4a4e55")
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(P.corpo, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or METAL })
	end
	-- cabo com rebaixo no meio e furo de pendurar
	B(-0.8, -1.4, -1.5, 1.6, 2.8, 3, aco); B(-0.82, -0.5, -0.8, 1.64, 1, 1, hex("#16171a"))
	B(-0.7, -1.2, 1.5, 1.4, 2.4, 19, aco); B(-0.72, -0.6, 7, 1.44, 1.2, 12, escuro)
	B(-0.75, -1.25, 1.6, 1.5, 2.5, 4.6, hex("#8e2620"), Enum.Material.Rubber) -- borracha na pegada
	-- cabeça: mandíbula fixa em cima e a móvel embaixo, com a rosca
	B(-1.1, -2.4, 20.5, 2.2, 5.6, 4, aco); B(-1.15, 0.6, 24.5, 2.3, 2.6, 5.5, claro); B(-1.15, -0.4, 28.6, 2.3, 1, 1.4, claro)
	B(-1, -5, 22.5, 2, 3, 3, aco); B(-1.05, -5, 25.5, 2.1, 2, 4, claro); B(-1.05, -3, 28.2, 2.1, 0.8, 1.3, claro)
	B(-1.3, -2, 21.4, 2.6, 1.6, 1.8, hex("#b08a3a")); B(-1.32, -1.6, 21.4, 2.64, 0.25, 1.8, escuro); B(-1.32, -0.95, 21.4, 2.64, 0.25, 1.8, escuro)
	-- uso: ferrugem e sangue seco
	B(0.71, -0.9, 14, 0.04, 1.2, 2.4, hex("#7a3e1f"), Enum.Material.CorrodedMetal); B(-0.74, 0.2, 9, 0.04, 0.8, 2, hex("#7a3e1f"), Enum.Material.CorrodedMetal)
	B(-1.17, 1.4, 26.4, 2.34, 1.85, 3.7, hex("#5a1712")); B(-1.12, -4.4, 27.4, 2.24, 1.2, 2.15, hex("#4a1210"))
	return P
end

return ChaveInglesaModelo
