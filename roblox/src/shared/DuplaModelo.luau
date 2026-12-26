--!strict
-- Escopeta de cano duplo em blocos (sem marca), de quebrar no meio: canos lado a lado, telha e coronha de madeira,
-- dois cães por fora, dois gatilhos e chave de abrir em cima. Pixels, frente = +Z (vira -Z no Roblox), +X = esquerda
-- de quem segura. Mesma pegada da EscopetaModelo.
-- Partes: corpo (coronha e báscula, fixo); canos (canos e telha, giram em X em volta de DOBRADICA: a boca desce);
--   cart_d e cart_e (cartuchos; giram com os canos e deslizam para trás); cao_d e cao_e (cães, giram em X em CAO).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local DuplaModelo = {}

DuplaModelo.PEGA = Vector3.new(0, -3.5, -3.75) -- punho da coronha (mão direita)
DuplaModelo.CANO = Vector3.new(0, 1.9, 22.2) -- entre as duas bocas
DuplaModelo.LADO_CANO = 0.75 -- cada cano fica a isto do meio (direito = -X)
DuplaModelo.DOBRADICA = Vector3.new(0, -0.3, 2.2)
DuplaModelo.CAO = Vector3.new(0, 2.2, -1.8)
DuplaModelo.TELHA = Vector3.new(0.8, -3.7, 8) -- mão esquerda, por baixo da madeira da frente
DuplaModelo.CARTUCHO = Vector3.new(0, 1.9, 2.6) -- meio dos cartuchos na câmara
DuplaModelo.CURSO_CARTUCHO = 4 -- px que o cartucho anda para sair da câmara

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local MADEIRA = Enum.Material.Wood

function DuplaModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, canos = {}, cart_d = {}, cart_e = {}, cao_d = {}, cao_e = {} }
	local madeira, madeiraEsc = hex("#6e4a2c"), hex("#4f3420")
	local aco, acoClaro, acoEsc, ferrugem = hex("#2e2f33"), hex("#4a4c52"), hex("#17181a"), hex("#7a3e1f")
	local prata, latao, vermelho = hex("#8d9198"), hex("#c9a23a"), hex("#a1302a")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local C, K = P.corpo, P.canos

	-- coronha caída, com soleira, punho e tira de couro com cartuchos de reserva
	B(C, -1, -2.6, -14, 2, 3.4, 8.5, madeira, MADEIRA)
	B(C, -1, -3.8, -14, 2, 1.3, 5, madeira, MADEIRA)
	B(C, -1.05, -3.9, -14.6, 2.1, 4.8, 0.6, hex("#262320"), Enum.Material.Rubber)
	B(C, -0.9, -2.4, -5.5, 1.8, 2.9, 2.8, madeira, MADEIRA)
	B(C, -1.1, -2.7, -11.8, 2.2, 3.6, 2.8, hex("#5a3d26"), Enum.Material.Leather)
	for i = 0, 1 do
		B(C, -1.55, -2.1, -11.4 + i * 1.2, 0.5, 2, 0.8, vermelho); B(C, -1.55, -0.1, -11.4 + i * 1.2, 0.5, 0.5, 0.8, latao, METAL)
	end
	-- báscula (gravada, mais clara) com a chave de abrir em cima, e o miolo da dobradiça embaixo
	B(C, -1.55, -0.6, -3, 3.1, 3.2, 4, prata, METAL)
	B(C, -1.58, 0.2, -2.4, 3.16, 0.25, 2.8, aco, METAL); B(C, -1.58, 1.3, -2.4, 3.16, 0.25, 2.8, aco, METAL) -- gravação
	B(C, -0.25, 2.6, -1.6, 0.5, 0.3, 2.4, acoEsc, METAL)
	B(C, -0.8, -1, 0.8, 1.6, 1.3, 2, aco, METAL)
	-- guarda-mato e dois gatilhos
	B(C, -0.3, -2, -2.2, 0.6, 0.3, 3.4, aco, METAL); B(C, -0.3, -2, 1, 0.6, 1.2, 0.3, aco, METAL)
	B(C, -0.4, -1.5, -0.2, 0.35, 0.9, 0.3, acoClaro, METAL); B(C, 0.05, -1.5, -1.1, 0.35, 0.9, 0.3, acoClaro, METAL)
	B(C, 1.56, -0.2, -2, 0.04, 0.9, 1.3, ferrugem, Enum.Material.CorrodedMetal)

	-- canos lado a lado, fita de mira no meio, bocas e câmaras escuras
	for _, l in { -1, 1 } do
		local cx = l * DuplaModelo.LADO_CANO
		B(K, cx - 0.7, 1.2, 1.05, 1.4, 1.4, 21, aco, METAL)
		B(K, cx - 0.74, 1.16, 1.05, 1.48, 1.48, 2.4, acoClaro, METAL) -- câmara reforçada
		B(K, cx - 0.74, 1.16, 21.3, 1.48, 1.48, 0.8, acoClaro, METAL)
		B(K, cx - 0.42, 1.48, 22.1, 0.84, 0.84, 0.05, hex("#050505"))
		B(K, cx - 0.5, 1.4, 1, 1, 1, 0.05, hex("#050505"))
	end
	B(K, -0.25, 2.5, 1.2, 0.5, 0.3, 20.4, acoEsc, METAL)
	B(K, -0.15, 2.8, 21, 0.3, 0.3, 0.3, latao, METAL) -- massa de mira
	-- telha de madeira com ranhuras e braçadeira
	B(K, -1.35, -0.3, 4, 2.7, 1.5, 8.5, madeira, MADEIRA)
	for _, z in { 5.2, 6.8, 8.4, 10 } do B(K, -1.4, -0.35, z, 2.8, 1.3, 0.35, madeiraEsc, MADEIRA) end
	B(K, -1.42, -0.35, 12.2, 2.84, 3, 0.7, acoClaro, METAL)
	B(K, -1.5, 1.5, 15, 0.04, 0.8, 2.2, ferrugem, Enum.Material.CorrodedMetal)

	-- cartuchos (o plástico fica dentro do cano; só o latão aparece com a arma aberta)
	for lado, L in { [-1] = P.cart_d, [1] = P.cart_e } :: { [number]: { Caixa } } do
		local cx = lado * DuplaModelo.LADO_CANO
		B(L, cx - 0.45, 1.45, 1.2, 0.9, 0.9, 3.2, vermelho)
		B(L, cx - 0.55, 1.35, 0.7, 1.1, 1.1, 0.6, latao, METAL)
	end
	-- cães (armados = deitados para trás; no modelo estão batidos, em pé)
	for lado, L in { [-1] = P.cao_d, [1] = P.cao_e } :: { [number]: { Caixa } } do
		local cx = lado * 0.95
		B(L, cx - 0.3, 2.2, -2.1, 0.6, 1.3, 0.6, aco, METAL)
		B(L, cx - 0.35, 3.3, -2.8, 0.7, 0.4, 1.2, acoClaro, METAL)
	end
	return P
end

return DuplaModelo
