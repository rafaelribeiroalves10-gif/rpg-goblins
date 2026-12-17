--!strict
-- Faca de combate/sobrevivência em blocos. Pixels, frente = +Z (ponta), mão no cabo (PEGA).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local FacaModelo = {}

FacaModelo.PEGA = Vector3.new(0, 0, -3.5) -- meio do cabo
FacaModelo.PONTA = Vector3.new(0, 0.2, 13.3) -- ponta da lâmina (rastro do golpe)

local hex = Color3.fromHex
local METAL = Enum.Material.Metal

function FacaModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {} }
	local aco, fio, escuro = hex("#9a9ea5"), hex("#d4d8dc"), hex("#55585e")
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(P.corpo, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	-- cabo de borracha com voltas de paracord, pomo com furo para cordão
	B(-0.7, -0.9, -7, 1.4, 1.8, 7, hex("#1d1d1f"), Enum.Material.SmoothPlastic)
	for _, z in { -6.2, -4.8, -3.4, -2 } do B(-0.75, -0.95, z, 1.5, 1.9, 0.7, hex("#4d5638"), Enum.Material.Fabric) end
	B(-0.6, -1, -8, 1.2, 2, 1, aco, METAL)
	B(-0.62, -0.25, -7.8, 1.24, 0.5, 0.5, hex("#151515"), METAL)
	-- guarda
	B(-0.8, -1.6, 0, 1.6, 3.2, 0.6, escuro, METAL)
	-- lâmina em degraus até a ponta (ponta clip), fio claro embaixo
	B(-0.25, -1, 0.6, 0.5, 2.1, 8, aco, METAL)
	B(-0.25, -0.7, 8.6, 0.5, 1.8, 2.5, aco, METAL)
	B(-0.25, -0.3, 11.1, 0.5, 1, 1.4, aco, METAL)
	B(-0.2, 0, 12.5, 0.4, 0.4, 0.8, fio, METAL)
	B(-0.26, -1, 0.6, 0.52, 0.4, 8, fio, METAL)
	B(-0.26, -0.7, 8.6, 0.52, 0.35, 2.5, fio, METAL)
	B(-0.27, 0.2, 2, 0.54, 0.25, 5, escuro, METAL) -- canaleta
	for i = 0, 4 do B(-0.27, 0.95, 1.4 + i * 0.8, 0.54, 0.15, 0.35, escuro, METAL) end -- serrilha do dorso
	B(-0.27, -0.6, 9.4, 0.54, 0.6, 0.8, hex("#5a1712")) -- sangue seco
	return P
end

return FacaModelo
