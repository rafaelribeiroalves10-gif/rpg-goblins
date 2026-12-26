--!strict
-- Machado de bombeiro em blocos: cabeça vermelha descascada com fio de aço afiado e ponta de picareta,
-- cabo comprido de madeira com fita na pegada. Pixels: o cabo corre em +Z (do pé até a cabeça),
-- o fio fica para -Y e a picareta para +Y. A mão direita segura perto do pé (PEGA).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local MachadoModelo = {}

MachadoModelo.PEGA = Vector3.new(0, 0, 3.5) -- mão direita, perto do pé do cabo
MachadoModelo.PONTA = Vector3.new(0, -8.6, 34) -- meio do fio (rastro do golpe)

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local MADEIRA = Enum.Material.Wood

function MachadoModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {} }
	local madeira, veio = hex("#8a5a32"), hex("#6b4224")
	local vermelho, vermelhoEsc = hex("#b32418"), hex("#7a1610")
	local aco, fio, bisel = hex("#8d9198"), hex("#dfe3e8"), hex("#989ca3") -- bisel perto do aço: pega o aço escovado
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(P.corpo, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end

	-- ===== cabo =====
	B(-0.7, -0.95, -1, 1.4, 1.9, 1, madeira, MADEIRA) -- pé do cabo (mais grosso)
	B(-0.6, -0.8, 0, 1.2, 1.6, 37.6, madeira, MADEIRA)
	for _, z in { 12, 17.5, 23, 27 } do B(-0.62, 0.2, z, 1.24, 0.25, 2.5, veio, MADEIRA) end -- veios
	for _, z in { 14.5, 20, 25 } do B(-0.62, -0.5, z, 1.24, 0.25, 1.8, veio, MADEIRA) end
	-- fita preta na pegada, com voltas
	B(-0.66, -0.86, 0, 1.32, 1.72, 7.5, hex("#1b1b1d"), Enum.Material.Fabric)
	for z = 0.5, 6.5, 1.5 do B(-0.7, -0.9, z, 1.4, 1.8, 0.4, hex("#242427"), Enum.Material.Fabric) end -- (perto do preto da fita: pega a textura de fita isolante)
	B(-0.66, -0.86, 9.5, 1.32, 1.72, 1.2, hex("#8d8d88"), Enum.Material.Fabric) -- fita prateada mais acima

	-- ===== cabeça =====
	B(-0.95, -1.5, 30.5, 1.9, 3, 6.5, vermelho, METAL) -- olho (em volta do cabo)
	B(-0.98, 0.4, 31, 1.96, 0.3, 5.5, vermelhoEsc, METAL)
	-- lâmina descendo e abrindo (barba), com bisel e fio afiado
	B(-0.8, -4, 31, 1.6, 2.6, 5.5, vermelho, METAL)
	B(-0.7, -6.4, 30.2, 1.4, 2.5, 7, vermelho, METAL)
	B(-0.55, -8.2, 29.4, 1.1, 1.8, 8.6, bisel, METAL)
	B(-0.35, -8.9, 29, 0.7, 0.7, 9.4, fio, METAL)
	B(-0.3, -9.1, 28.8, 0.6, 0.3, 1, fio, METAL); B(-0.3, -9.1, 37.4, 0.6, 0.3, 1, fio, METAL) -- pontas do fio
	-- picareta do outro lado
	B(-0.75, 1.5, 31.8, 1.5, 2, 4, vermelho, METAL)
	B(-0.6, 3.5, 32.6, 1.2, 2, 2.6, vermelho, METAL)
	B(-0.45, 5.5, 33.2, 0.9, 1.6, 1.4, aco, METAL)
	B(-0.3, 7.1, 33.5, 0.6, 0.6, 0.8, aco, METAL)
	B(-0.5, -0.7, 37.6, 1, 1.4, 0.5, madeira, MADEIRA) -- ponta do cabo saindo em cima
	-- desgaste: tinta descascada, ferrugem e sangue
	for _, p in { { 0.82, -3, 32 }, { -0.85, -5.5, 33.5 }, { 0.72, 2.5, 33 }, { -0.97, -0.5, 35 } } do
		B(p[1], p[2], p[3], 0.06, 0.6, 0.8, aco, METAL)
	end
	B(0.7, -6, 31, 0.06, 0.8, 1, hex("#7a3e1f"), Enum.Material.CorrodedMetal)
	B(-0.58, -8.3, 32, 1.16, 1.2, 2.5, hex("#5a1712")); B(-0.4, -8.95, 33, 0.8, 0.4, 1.6, hex("#4a1210"))
	return P
end

return MachadoModelo
