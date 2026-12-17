--!strict
-- Fuzil de assalto no estilo AK em blocos (sem marca): coronha e guarda-mão de madeira, carregador curvo de baquelite.
-- Pixels, frente = +Z (vira -Z no Roblox), mão direita no cabo (PEGA).
-- Partes: corpo, ferrolho (alavanca de manejo do lado direito: bate a cada tiro e é puxada na recarga) e carregador.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local FuzilModelo = {}

FuzilModelo.PEGA = Vector3.new(0, -1.6, -1.5) -- cabo (mão direita)
FuzilModelo.CANO = Vector3.new(0, 1.65, 25.2) -- boca do freio de boca
FuzilModelo.CURSO_FERROLHO = 5
FuzilModelo.CENTRO_CARREGADOR = Vector3.new(0, -3.8, 4.6)
FuzilModelo.JANELA = Vector3.new(-1, 2.3, 3) -- janela de ejeção (direita de quem atira)

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local MADEIRA = Enum.Material.Wood

function FuzilModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, ferrolho = {}, carregador = {} }
	local aco, acoClaro, acoEsc = hex("#2c2e32"), hex("#45484e"), hex("#151618")
	local madeira, madeiraEsc, baquelite = hex("#7a4a28"), hex("#5a3519"), hex("#8a3a1e")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local C, F, M = P.corpo, P.ferrolho, P.carregador

	-- caixa da culatra e tampa
	B(C, -1, 0, -4, 2, 3, 13, aco, METAL)
	B(C, -0.9, 3, -3.5, 1.8, 0.6, 12, acoClaro, METAL)
	for _, z in { -3, -2.2, -1.4 } do B(C, -0.95, 3.6, z, 1.9, 0.12, 0.4, acoEsc, METAL) end -- frisos da tampa
	B(C, -0.5, 3.6, 7.5, 1, 0.8, 1.5, aco, METAL) -- base da alça de mira
	B(C, -1.02, 1.8, 1.5, 0.05, 1.2, 3.5, acoEsc, METAL) -- janela de ejeção (lado direito)
	B(C, -1.05, 2.4, -2, 0.05, 0.5, 4.5, acoClaro, METAL) -- seletor
	-- coronha de madeira com soleira
	B(C, -0.9, -1.5, -13, 1.8, 3.5, 9, madeira, MADEIRA)
	B(C, -0.9, -2.2, -13, 1.8, 0.8, 5, madeira, MADEIRA)
	B(C, -0.95, -2.3, -13.6, 1.9, 4.6, 0.6, acoEsc, METAL)
	for _, lado in { -0.93, 0.9 } do B(C, lado, -0.6, -11.5, 0.03, 0.4, 5, madeiraEsc, MADEIRA) end -- veios
	-- cabo de baquelite, guarda-mato e gatilho
	B(C, -0.8, -3, -2.6, 1.6, 3, 2.2, baquelite, MADEIRA)
	B(C, -0.8, -4.8, -3.2, 1.6, 1.9, 2.2, baquelite, MADEIRA)
	B(C, -0.3, -1.6, -0.4, 0.6, 0.4, 3.2, aco, METAL); B(C, -0.3, -1.6, 2.6, 0.6, 1.6, 0.4, aco, METAL)
	B(C, -0.25, -1.2, 0.6, 0.5, 1.2, 0.4, acoEsc, METAL)
	-- guarda-mão de madeira (embaixo e em cima do tubo de gases), com ranhuras
	B(C, -1.1, 0.4, 9, 2.2, 2.4, 8, madeira, MADEIRA)
	for _, z in { 10, 11.5, 13, 14.5 } do B(C, -1.13, 0.9, z, 2.26, 1.4, 0.35, madeiraEsc, MADEIRA) end
	B(C, -0.8, 3, 9, 1.6, 1.2, 7, madeira, MADEIRA)
	-- cano, bloco de gases, massa de mira e freio de boca
	B(C, -0.45, 1.2, 17, 0.9, 0.9, 6.5, aco, METAL)
	B(C, -0.6, 1.2, 16, 1.2, 2.6, 1.2, aco, METAL)
	B(C, -0.6, 2.1, 20.5, 1.2, 2.2, 1, aco, METAL); B(C, -0.12, 4.3, 20.8, 0.24, 0.5, 0.24, acoEsc, METAL)
	B(C, -0.55, 1.15, 23.5, 1.1, 1, 1.7, acoClaro, METAL)
	B(C, -0.3, 1.35, 25.2, 0.6, 0.6, 0.05, hex("#050505"))
	-- desgaste do fim do mundo: fita no guarda-mão e ferrugem
	B(C, -1.15, 0.35, 15.6, 2.3, 2.5, 0.9, hex("#8d8d88"), Enum.Material.Fabric)
	B(C, 0.98, 0.6, 5, 0.04, 1.2, 1.6, hex("#7a3e1f"), Enum.Material.CorrodedMetal)

	-- alavanca de manejo (lado direito)
	B(F, -1.6, 1.9, 6.5, 0.6, 0.6, 1.2, acoClaro, METAL)
	B(F, -1.1, 2.1, 4, 0.12, 0.3, 3, aco, METAL)

	-- carregador curvo em degraus, com frisos
	B(M, -0.8, -3, 3, 1.6, 3, 3, baquelite, MADEIRA)
	B(M, -0.8, -5.5, 3.6, 1.6, 2.5, 3, baquelite, MADEIRA)
	B(M, -0.8, -7.6, 4.4, 1.6, 2.1, 3, baquelite, MADEIRA)
	B(M, -0.85, -8.1, 4.6, 1.7, 0.5, 3.1, acoEsc, METAL)
	for _, y in { -2, -4.5, -6.7 } do B(M, -0.83, y, 4, 1.66, 0.25, 0.3, hex("#6a2a14"), MADEIRA) end
	B(M, -0.5, 0, 3.3, 1, 0.3, 2.4, hex("#c9a23a"), METAL) -- munição no topo
	return P
end

return FuzilModelo
