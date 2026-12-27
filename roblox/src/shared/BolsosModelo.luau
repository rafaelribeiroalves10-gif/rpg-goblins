--!strict
-- Carregadores (ou cartuchos) aparecendo por cima dos porta-carregadores cheios do cinto e do colete, em pixels do TRONCO
-- (como CintoModelo e ColeteModelo). Um conjunto por bolso, na cor do calibre. Bolso vazio: nada.
local Types = require(script.Parent.Types)
local Bolsos = require(script.Parent.Bolsos)

local BolsosModelo = {}

local hex = Color3.fromHex
-- canto de baixo do carregador e largura, na ordem de Bolsos.LUGARES
local PONTO: { { x: number, y: number, z: number, w: number } } = {
	{ x = -3.25, y = 1.4, z = 2.45, w = 0.7 }, { x = -2.45, y = 1.4, z = 2.45, w = 0.7 }, -- cinto, pistola
	{ x = 0.95, y = 1.5, z = 2.6, w = 1.1 }, { x = 2.7, y = 1.5, z = 2.6, w = 1.1 }, -- cinto, fuzil
	{ x = -3.1, y = 5.7, z = 3.25, w = 1.3 }, { x = -0.65, y = 5.7, z = 3.25, w = 1.3 }, { x = 1.8, y = 5.7, z = 3.25, w = 1.3 }, -- colete
}
local COR = { m9 = "#1e1f1c", m40 = "#4b4d52", m38 = "#7d7f78", m762 = "#3a2f28", m556 = "#2c2f33" } :: { [string]: string }

function BolsosModelo.montar(lista: { Bolsos.Bolso }): { Types.Caixa }
	local L: { Types.Caixa } = {}
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: string, mat: Enum.Material)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = hex(c), mat = mat })
	end
	for _, b in lista do
		local p = PONTO[b.lugar]
		if b.id == "" then continue end
		if b.id == "m12" then -- dois cartuchos vermelhos com a base de latão para cima
			local w = p.w * 0.42
			for _, x in { p.x, p.x + p.w - w } do
				B(x, p.y, p.z + 0.1, w, 0.65, 0.5, "#b02a20", Enum.Material.SmoothPlastic)
				B(x, p.y + 0.65, p.z + 0.1, w, 0.2, 0.5, "#c9a23a", Enum.Material.Metal)
			end
			continue
		end
		local w = if Bolsos.CABE[b.id].tipo == "pistola" then math.min(p.w, 0.8) else p.w
		local x = p.x + (p.w - w) / 2
		B(x, p.y, p.z, w, 0.75, 0.75, COR[b.id] or COR.m9, Enum.Material.Metal)
		B(x + 0.1, p.y + 0.6, p.z + 0.12, w - 0.2, 0.28, 0.5, "#c9a23a", Enum.Material.Metal) -- a bala de cima
	end
	return L
end

return BolsosModelo
