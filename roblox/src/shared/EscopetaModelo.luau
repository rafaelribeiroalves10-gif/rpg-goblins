--!strict
-- Escopeta de bomba em blocos. Pixels, frente = +Z (vira -Z no Roblox), mão no ponto PEGA.
-- Partes: corpo (fixo) e bomba (desliza para trás ao engatilhar).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local EscopetaModelo = {}

EscopetaModelo.PEGA = Vector3.new(0, -3.5, -3.75) -- onde a mão segura (cabo)
EscopetaModelo.CANO = Vector3.new(0, 2, 24.3) -- boca do cano
EscopetaModelo.CURSO_BOMBA = 3 -- px que a bomba anda para trás

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local MADEIRA = Enum.Material.Wood

function EscopetaModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, bomba = {} }
	local madeira, madeiraEsc = hex("#6e4a2c"), hex("#4f3420")
	local aco, acoClaro, ferrugem = hex("#2e2f33"), hex("#4a4c52"), hex("#7a3e1f")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local C, M = P.corpo, P.bomba

	-- coronha e cabo
	B(C, -1, -2.5, -14, 2, 3.5, 9.5, madeira, MADEIRA)
	B(C, -1, -3.5, -14, 2, 1.2, 4, madeira, MADEIRA)
	B(C, -1.05, -3.6, -14.6, 2.1, 5.2, 0.6, hex("#1c1c1e"))
	B(C, -0.9, -3, -5, 1.8, 3.5, 2.5, madeira, MADEIRA)
	B(C, -1.08, -2.6, -9.2, 2.16, 3.72, 1.4, hex("#8d8d88"), Enum.Material.Fabric) -- fita adesiva
	B(C, -1.08, -2.6, -11.6, 2.16, 3.72, 0.5, hex("#8d8d88"), Enum.Material.Fabric)
	-- receptor, gatilho
	B(C, -1.1, -0.5, -3, 2.2, 3, 8, aco, METAL)
	B(C, -1.15, 1, 0, 0.05, 1, 3, hex("#111111")) -- janela de ejeção (lado direito de quem segura)
	B(C, -0.3, -1.8, -1.2, 0.6, 0.3, 2.8, aco, METAL); B(C, -0.3, -1.8, 1.3, 0.6, 1.3, 0.3, aco, METAL)
	B(C, -0.2, -1.4, 0.3, 0.4, 0.9, 0.3, acoClaro, METAL)
	-- cano, tubo de cartuchos, mira
	B(C, -0.7, 1.3, 5, 1.4, 1.4, 19.3, aco, METAL)
	B(C, -0.75, 1.25, 23.8, 1.5, 1.5, 0.5, acoClaro, METAL)
	B(C, -0.2, 2.7, 23.4, 0.4, 0.4, 0.4, hex("#c9a23a"), METAL)
	B(C, -0.6, -0.1, 5, 1.2, 1.4, 16, aco, METAL)
	B(C, -0.65, -0.15, 21, 1.3, 1.5, 0.6, acoClaro, METAL)
	B(C, -0.75, -0.2, 19, 1.5, 2.95, 0.6, acoClaro, METAL)
	-- ferrugem
	B(C, -0.74, 1.5, 14, 0.04, 0.8, 2, ferrugem, Enum.Material.CorrodedMetal)
	B(C, 0.7, 1.6, 7, 0.04, 0.6, 1.5, ferrugem, Enum.Material.CorrodedMetal)
	B(C, -1.12, 0.2, 2, 0.04, 1, 1.2, ferrugem, Enum.Material.CorrodedMetal)

	-- bomba (guarda-mão que desliza)
	B(M, -1.05, -0.6, 8, 2.1, 2.2, 7, madeira, MADEIRA)
	for _, z in { 9, 10.5, 12, 13.5 } do B(M, -1.1, -0.65, z, 2.2, 2.3, 0.35, madeiraEsc, MADEIRA) end
	B(M, -1.05, 0.2, 4.6, 0.15, 0.6, 3.5, acoClaro, METAL); B(M, 0.9, 0.2, 4.6, 0.15, 0.6, 3.5, acoClaro, METAL)
	return P
end

return EscopetaModelo
