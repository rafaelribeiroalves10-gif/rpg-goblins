--!strict
-- Moto 160 de rua em blocos (porte do personagem.html). Coordenadas em pixels, frente = +Z, chão em y=0.
-- Partes: quadro (fixo no chassi), garfo (gira na caixa de direção), rodaF/rodaT (giram no eixo), descanso.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local MotoModelo = {}

MotoModelo.PIVO_GARFO = Vector3.new(0, 17, 8)
MotoModelo.INCLINACAO_GARFO = -0.3 -- rad em X (cáster)
MotoModelo.EIXO_GARFO = -12 -- roda dianteira a 12 px abaixo da caixa de direção, no eixo do garfo
MotoModelo.PIVO_RODA_T = Vector3.new(0, 5.5, -11.5)
MotoModelo.RAIO_RODA = 5.5
MotoModelo.ESCAPAMENTO = Vector3.new(4, 6.9, -15.4) -- ponta do escapamento (pixels), de onde sai a fumaça
MotoModelo.BANCO = Vector3.new(0, 16.8, -1.4)
MotoModelo.MAO_D, MotoModelo.MAO_E = Vector3.new(-5.75, 2.5, -1), Vector3.new(5.75, 2.5, -1) -- punhos, no quadro do garfo
MotoModelo.PE_D, MotoModelo.PE_E = Vector3.new(-4.4, 6.4, 1), Vector3.new(4.4, 6.4, 1) -- pedaleiras

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local FERRUGEM_MAT = Enum.Material.CorrodedMetal

function MotoModelo.montar(cor: string, desgaste: number): Types.Partes
	local P: Types.Partes = { quadro = {}, garfo = {}, rodaF = {}, rodaT = {}, descanso = {} }
	local d = desgaste
	local base = hex(cor)
	local fer, sujo, preto, pneu = hex("#7a3e1f"), hex("#5e4a30"), hex("#1c1c1e"), hex("#19191a")
	local alu, alu2 = hex("#9c9c97"), hex("#b8b8b2")
	local cromo = if d == 2 then hex("#8f877b") else hex("#cdd0d4")
	local pint = if d == 2 then base:Lerp(fer, 0.22) elseif d == 1 then base:Lerp(hex("#6b5a45"), 0.1) else base
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?, i: number?)
		local n = i or 0
		table.insert(L, { o = Vector3.new(x - n, y - n, z - n), s = Vector3.new(sx + 2 * n, sy + 2 * n, sz + 2 * n), c = c, mat = mat })
	end
	local Q, G = P.quadro, P.garfo

	-- rodas (centro na origem da parte; giram em X)
	for _, L in { P.rodaF, P.rodaT } do
		B(L, -1, -5.5, -2.5, 2, 11, 5, pneu); B(L, -1, -2.5, -5.5, 2, 5, 11, pneu); B(L, -1, -4.5, -4.5, 2, 9, 9, pneu)
		for _, x in { -1.15, 1 } do
			local function A(y: number, z: number, sy: number, sz: number, c: Color3?)
				B(L, x, y, z, 0.15, sy, sz, c or cromo, METAL)
			end
			A(-3.8, -3.8, 7.6, 0.7); A(-3.8, 3.1, 7.6, 0.7); A(-3.8, -3.8, 0.7, 7.6); A(3.1, -3.8, 0.7, 7.6) -- aro
			A(-3.8, -0.3, 7.6, 0.6, alu); A(-0.3, -3.8, 0.6, 7.6, alu); A(-1, -1, 2, 2, hex("#55555a")) -- raios e cubo
		end
		B(L, 1.15, -1.8, -1.8, 0.3, 3.6, 3.6, alu, METAL) -- tambor
	end
	B(P.rodaT, -1.45, -2.6, -2.6, 0.3, 5.2, 5.2, hex("#3a3a3c"), METAL) -- coroa

	-- garfo, farol, painel, guidão (eixo da roda em y=-12)
	for _, s in { -1, 1 } do
		B(G, s * 1.6 - 0.45, -12, -0.45, 0.9, 7, 0.9, alu, METAL); B(G, s * 1.6 - 0.4, -5.2, -0.4, 0.8, 5, 0.8, cromo, METAL)
	end
	B(G, -2.3, -0.6, -1, 4.6, 1, 2, preto)
	B(G, -1.3, -6.2, -3.5, 2.6, 0.5, 7, pint); B(G, -1.3, -8.6, 3.5, 2.6, 2.9, 0.5, pint) -- paralama
	if d >= 1 then B(G, -1.35, -8.6, 3.6, 2.7, 1.2, 0.5, pint:Lerp(sujo, 0.5)) end
	B(G, -2, -3, 0.8, 4, 4, 2.6, preto); B(G, -2.15, -3.15, 3.2, 4.3, 4.3, 0.25, cromo, METAL)
	B(G, -1.6, -2.6, 3.4, 3.2, 3.2, 0.15, if d == 2 then hex("#a9a083") else hex("#f4e8ad"), if d == 2 then Enum.Material.SmoothPlastic else Enum.Material.Neon) -- farol
	for _, s in { -1, 1 } do
		B(G, if s > 0 then 2 else -3, -1.6, 1.4, 1, 0.4, 0.4, preto); B(G, if s > 0 then 3 else -4, -1.8, 1.1, 1, 0.8, 1.2, hex("#e08a1e"))
	end
	B(G, -1.6, 0.4, -0.4, 3.2, 1.6, 1.8, preto); B(G, -1.1, 2, -0.1, 2.2, 0.12, 1.2, hex("#d6dacb")) -- painel
	B(G, -1.9, 0.4, -1.1, 0.6, 1.8, 0.6, preto); B(G, 1.3, 0.4, -1.1, 0.6, 1.8, 0.6, preto)
	B(G, -6.5, 2, -1.2, 13, 0.6, 0.6, cromo, METAL) -- guidão
	for _, s in { -1, 1 } do
		B(G, if s > 0 then 4.6 else -6.9, 1.85, -1.35, 2.3, 0.9, 0.9, hex("#111111"))
		B(G, if s > 0 then 3.1 else -5.3, 2.15, -0.3, 2.2, 0.3, 0.35, alu, METAL)
		B(G, s * 4 - 0.15, 2.4, -1, 0.3, 4, 0.3, preto); B(G, s * 4 - 1.1, 6.2, -1.3, 2.2, 1.5, 0.5, preto)
	end

	-- tanque, banco, laterais, rabeta
	B(Q, -3, 15, 1, 6, 4, 7, pint); B(Q, -2.5, 19, 2, 5, 0.6, 5, pint); B(Q, -0.8, 19.5, 4.2, 1.6, 0.35, 1.6, cromo, METAL)
	local faixa = if cor == "#e6e6e0" then hex("#2a2a2c") else hex("#ecebe4")
	for _, s in { -1, 1 } do
		local x = if s > 0 then 3 else -3.06
		B(Q, x, 16.4, 2, 0.06, 0.7, 5.5, faixa); B(Q, x, 17.3, 4.5, 0.06, 0.4, 3, faixa)
	end
	B(Q, -2.6, 15, -9.5, 5.2, 1.8, 10.5, hex("#151515"), Enum.Material.Fabric); B(Q, -2.4, 16.8, -9.3, 4.8, 0.4, 4.5, hex("#151515"), Enum.Material.Fabric)
	if d == 2 then B(Q, -1, 16.81, -5, 2, 0.06, 2.2, hex("#c9b89a")) end
	B(Q, -3, 11, -6, 6, 4, 6, pint)
	B(Q, -2.5, 14, -14, 5, 2, 5, pint); B(Q, -1.5, 14.3, -14.6, 3, 1.3, 0.6, hex("#c4261c"), Enum.Material.Neon)
	B(Q, -1.3, 11.4, -17, 2.6, 0.5, 9, preto)
	B(Q, -0.3, 12, -15.6, 0.6, 2.4, 0.6, preto)
	B(Q, -2.2, 11, -16, 4.4, 2.6, 0.2, if d >= 1 then hex("#dcdcd4"):Lerp(sujo, 0.3) else hex("#dcdcd4"))
	B(Q, -2.2, 13, -16.06, 4.4, 0.6, 0.1, hex("#1f4f9a")); B(Q, -1.8, 11.5, -16.08, 3.6, 0.9, 0.05, hex("#2a2a2a")) -- placa
	for _, s in { -1, 1 } do B(Q, if s > 0 then 2.5 else -3.5, 14.6, -13.6, 1, 0.8, 1, hex("#e08a1e")) end
	for _, s in { -1, 1 } do
		local x = if s > 0 then 2.4 else -2.8
		B(Q, x, 16.2, -14, 0.4, 0.4, 4.6, preto); B(Q, x, 15, -13.8, 0.4, 1.2, 0.4, preto)
	end
	for _, z in { -13.8, -11.8, -9.8 } do B(Q, -2.8, 16.2, z, 5.6, 0.4, 0.4, preto) end -- bagageiro

	-- chassi e motor
	B(Q, -1, 15.5, 7, 2, 3, 2, preto); B(Q, -0.8, 13, 5, 1.6, 4, 2.5, preto); B(Q, -0.8, 10, 4, 1.6, 3, 2, preto)
	B(Q, -2.5, 5, -2, 5, 5.5, 7, alu, METAL)
	B(Q, -1.6, 7, 3, 3.2, 5.5, 2, hex("#5d5d5a"), METAL)
	for i = 0, 4 do B(Q, -2.2, 7 + i * 1.1, 2.5, 4.4, 0.6, 3, hex("#7c7c78"), METAL) end
	B(Q, -2, 12, 2.5, 4, 1.2, 3, alu, METAL); B(Q, 2.5, 5.8, -1, 0.5, 3.5, 4.5, alu2, METAL); B(Q, -3, 6, 0, 0.5, 3, 3, alu2, METAL)
	B(Q, -1.5, 10.5, -2, 3, 2, 2.5, preto)
	if d >= 1 then B(Q, -2.55, 5, -2, 5.1, 1.2, 7.1, alu:Lerp(sujo, 0.5)) end
	-- escapamento (lado direito da moto)
	B(Q, 1.2, 5, 4.5, 1.2, 4, 1.2, cromo, METAL); B(Q, 1.2, 5, 4.5, 2.6, 1.2, 1.2, cromo, METAL); B(Q, 2.6, 5, -6, 1.2, 1.2, 11.7, cromo, METAL)
	B(Q, 2.8, 5.5, -15, 2.4, 2.8, 9.5, if d == 2 then hex("#4a3a30") else hex("#2a2a2c"), METAL)
	B(Q, 3, 5.8, -15.4, 2, 2.2, 0.4, cromo, METAL); B(Q, 5.2, 5.7, -13, 0.3, 2.4, 6, cromo, METAL)
	-- balança, amortecedores, pedaleiras, corrente
	for _, s in { -1, 1 } do
		local x = if s > 0 then 1.5 else -2.3
		B(Q, x, 5, -11.5, 0.8, 1.3, 11.5, preto)
		B(Q, x, 6.5, -9.5, 0.8, 8.5, 0.8, hex("#b02a20")); B(Q, x + 0.15, 6.5, -9.35, 0.5, 8.5, 0.5, cromo, METAL, 0.05)
		B(Q, if s > 0 then 2.5 else -4.5, 5.8, 0.5, 2, 0.5, 1, preto); B(Q, if s > 0 then 2.3 else -4.3, 7, -7, 2, 0.5, 0.8, preto)
	end
	B(Q, -2.7, 5.8, -11, 0.4, 1.6, 10.5, preto)
	if d == 2 then
		B(Q, -3.06, 16, 5, 0.06, 1.2, 1.5, fer, FERRUGEM_MAT); B(Q, 0.5, 19.61, 3, 1.5, 0.06, 1.2, fer, FERRUGEM_MAT)
		B(Q, 3, 12, -4, 0.06, 1.5, 2, fer, FERRUGEM_MAT); B(Q, -2.55, 14.5, -12, 0.06, 1, 2, fer, FERRUGEM_MAT)
	end
	B(P.descanso, -4.4, 0, -1, 0.6, 6.5, 0.6, preto)
	return P
end

return MotoModelo
