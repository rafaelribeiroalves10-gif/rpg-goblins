--!strict
-- Faca de combate em blocos, no estilo clássico de faca militar (sem marca).
-- Pixels, frente = +Z (ponta), mão no meio do cabo (PEGA).
--   Lâmina: revestimento preto fosco, fio afiado brilhando em chanfro (mais fino que o corpo), barriga curva subindo até
--           a ponta "clip", contra-fio claro no dorso, canaleta, serrilha em dente de serra, desgaste, ferrugem e sangue seco.
--   Guarda de aço com as duas pontas, cabo de anéis de couro empilhados com espaçadores, encaixe dos dedos,
--   pomo com quebra-vidro e cordão laranja.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local FacaModelo = {}

FacaModelo.PEGA = Vector3.new(0, 0, -7.7) -- meio do cabo
FacaModelo.PONTA = Vector3.new(0, 0.15, 14.6) -- ponta da lâmina (rastro do golpe)

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local COURO = Enum.Material.Leather

-- perfil da lâmina visto de lado: { z0, z1, base (fio), topo (dorso) }
local PERFIL = {
	{ 0.7, 8.5, -1.1, 1.1 },
	{ 8.5, 10, -1.0, 1.1 },
	{ 10, 11, -0.85, 0.9 },
	{ 11, 12, -0.6, 0.7 },
	{ 12, 13, -0.35, 0.5 },
	{ 13, 13.8, -0.1, 0.35 },
	{ 13.8, 14.6, 0.05, 0.25 },
}

function FacaModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {} }
	local preto, gasto = hex("#26282c"), hex("#5c6066")
	local fio, chanfro, contraFio = hex("#e4e8ec"), hex("#aeb3ba"), hex("#9aa0a8")
	local aco, acoEsc = hex("#8d9198"), hex("#4a4d52")
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(P.corpo, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end

	-- ===== lâmina =====
	for _, seg in PERFIL do
		local z0, z1, baixo, alto = seg[1], seg[2], seg[3], seg[4]
		local alt = alto - baixo
		local fioAlt = math.min(0.35, alt * 0.35)
		B(-0.25, baixo + fioAlt, z0, 0.5, alt - fioAlt, z1 - z0, preto, METAL) -- corpo revestido
		B(-0.17, baixo, z0, 0.34, fioAlt, z1 - z0, fio, METAL) -- fio afiado (chanfro mais fino)
		if alt > 0.8 then
			B(-0.21, baixo + fioAlt, z0, 0.42, 0.3, z1 - z0, chanfro, METAL) -- faixa do chanfro (tinta gasta pela afiação)
		end
		if z0 >= 10 then
			B(-0.2, alto - 0.22, z0, 0.4, 0.22, z1 - z0, contraFio, METAL) -- contra-fio da ponta clip
		end
	end
	B(-0.27, 0.25, 1.5, 0.54, 0.3, 6, hex("#121315"), METAL) -- canaleta
	for i = 0, 5 do B(-0.22, 1.1, 1.1 + i * 0.6, 0.44, 0.25, 0.3, acoEsc, METAL) end -- serrilha em dente de serra
	B(-0.26, 0.6, 9, 0.52, 0.3, 0.9, gasto, METAL); B(-0.26, -0.2, 5.5, 0.52, 0.25, 1.4, gasto, METAL) -- tinta gasta
	B(-0.27, 0.3, 10.5, 0.54, 0.25, 0.3, hex("#7a3e1f"), Enum.Material.CorrodedMetal) -- ferrugem
	B(-0.27, -0.6, 11, 0.54, 0.6, 1.2, hex("#5a1712")); B(-0.19, -0.75, 12, 0.38, 0.3, 0.8, hex("#4a1210")) -- sangue seco

	-- ===== guarda de aço (duas pontas, a de baixo curvada para a frente) =====
	B(-0.8, -1.5, 0, 1.6, 3, 0.7, aco, METAL)
	B(-0.5, 1.5, 0.1, 1, 0.7, 0.5, aco, METAL)
	B(-0.5, -2.2, 0.1, 1, 0.7, 0.5, aco, METAL)
	B(-0.5, -2.4, 0.6, 1, 0.45, 0.45, aco, METAL)

	-- ===== cabo: anéis de couro empilhados, encaixe dos dedos, espaçadores =====
	B(-0.78, -1.05, -0.45, 1.56, 2.1, 0.45, hex("#7a1f18"), METAL) -- espaçador vermelho
	B(-0.78, -1.05, -0.65, 1.56, 2.1, 0.2, hex("#151515"), METAL) -- espaçador preto
	local couro, couroEsc = hex("#6b4a2e"), hex("#553820")
	local z, i = -0.65, 0
	while z > -7.9 do
		local z0 = z - 0.55
		-- três encaixes de dedo: o cabo afina um pouco
		local dedo = (z0 > -2.2 and z0 < -1.4) or (z0 > -3.8 and z0 < -3) or (z0 > -5.4 and z0 < -4.6)
		local ry, rx = if dedo then 0.85 else 1, if dedo then 0.68 else 0.75
		B(-rx, -ry, z0, rx * 2, ry * 2, 0.55, if i % 2 == 0 then couro else couroEsc, COURO)
		z, i = z0, i + 1
	end
	B(-0.82, -1.08, -8.2, 1.64, 2.16, 0.3, hex("#151515"), METAL) -- espaçador do pomo

	-- ===== pomo com quebra-vidro e cordão =====
	B(-0.8, -1.15, -9.3, 1.6, 2.3, 1.1, aco, METAL)
	B(-0.82, -0.7, -9.32, 1.64, 0.5, 0.6, acoEsc, METAL) -- porca
	B(-0.35, -0.35, -9.7, 0.7, 0.7, 0.4, acoEsc, METAL) -- quebra-vidro
	B(-0.84, -0.95, -8.95, 1.68, 0.4, 0.4, hex("#0c0c0c"), METAL) -- furo do cordão
	local laranja = hex("#d0621e")
	B(-0.15, -2.6, -9, 0.3, 1.7, 0.3, laranja, Enum.Material.Fabric)
	B(-0.15, -2.9, -9.7, 0.3, 0.3, 1, laranja, Enum.Material.Fabric)
	B(-0.15, -2.6, -9.7, 0.3, 0.6, 0.3, laranja, Enum.Material.Fabric)
	B(-0.2, -2.95, -9.4, 0.4, 0.4, 0.4, hex("#a54a14"), Enum.Material.Fabric) -- nó
	return P
end

return FacaModelo
