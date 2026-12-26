--!strict
-- Sniper de ferrolho em blocos (sem marca): coronha de madeira com apoio de rosto em couro, cano longo com freio de
-- boca, luneta alta (para o olho alcançar), bipé dobrado e tiras de pano oliva. Pixels, frente = +Z (vira -Z no
-- Roblox), +X = esquerda de quem segura. Mesma pegada e escala da EscopetaModelo.
-- Partes: corpo (fixo); ferrolho (gira em Z em volta de FERROLHO para destravar e desliza para trás); carregador;
--   luneta (fixa no corpo, separada só para o mapa de texturas).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local SniperModelo = {}

SniperModelo.PEGA = Vector3.new(0, -3.5, -3.75) -- punho (mão direita)
SniperModelo.CANO = Vector3.new(0, 1.7, 32.1) -- boca do freio
SniperModelo.FERROLHO = Vector3.new(0, 1.8, -1) -- eixo do ferrolho
SniperModelo.BOLA = Vector3.new(-2.6, 1.2, -1.4) -- bola da alavanca, fechada (onde a mão direita pega)
SniperModelo.CURSO_FERROLHO = 3.2 -- px para trás
SniperModelo.CENTRO_CARREGADOR = Vector3.new(0, -2, 3.5)
SniperModelo.OLHO = Vector3.new(0, 5.1, -4.7) -- ocular da luneta

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local MADEIRA = Enum.Material.Wood
local PLASTICO = Enum.Material.Plastic
local PANO = Enum.Material.Fabric

function SniperModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, ferrolho = {}, carregador = {}, luneta = {} }
	local madeira, madeiraEsc, tala = hex("#6a4a2e"), hex("#4f3420"), hex("#3a2418")
	local aco, acoClaro, acoEsc, prata = hex("#2e2f33"), hex("#4a4c52"), hex("#17181a"), hex("#858990")
	local oliva, polimero, vidro = hex("#4d5a2c"), hex("#1f2023"), hex("#5a8fb0")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local C, F, M, S = P.corpo, P.ferrolho, P.carregador, P.luneta

	-- coronha com soleira de borracha, apoio de rosto e vão do polegar
	B(C, -0.95, -2.6, -14.4, 1.9, 3.6, 8, madeira, MADEIRA)
	B(C, -0.95, -3.7, -14.4, 1.9, 1.2, 4.6, madeira, MADEIRA)
	B(C, -1, -3.8, -15, 2, 4.9, 0.7, hex("#262320"), Enum.Material.Rubber)
	B(C, -1.05, 0.6, -13.4, 2.1, 1.1, 5.4, hex("#5a3d26"), Enum.Material.Leather)
	B(C, -1.1, -2.2, -9.6, 2.2, 3.4, 1.1, oliva, PANO)
	B(C, -0.85, -0.2, -6.6, 1.7, 1.2, 2.4, madeira, MADEIRA)
	B(C, -0.85, -3.6, -5.2, 1.7, 3.8, 2.2, tala, MADEIRA) -- punho quadriculado
	-- armação de madeira por baixo e ação de aço, com janela à direita
	B(C, -1.1, -0.7, -4.4, 2.2, 1.7, 21, madeira, MADEIRA)
	for _, z in { 8.5, 10.3, 12.1, 13.9 } do B(C, -1.14, -0.5, z, 2.28, 1.2, 0.4, madeiraEsc, MADEIRA) end
	B(C, -1, 1, -4.2, 2, 1.6, 9.4, aco, METAL)
	B(C, -1.04, 1.4, -0.4, 0.06, 0.9, 3.6, hex("#050505"))
	-- guarda-mato e gatilho
	B(C, -0.3, -2, -2.6, 0.6, 0.3, 3.6, aco, METAL); B(C, -0.3, -2, 0.8, 0.6, 1.4, 0.3, aco, METAL)
	B(C, -0.2, -1.6, -1, 0.4, 0.9, 0.3, acoClaro, METAL)
	-- cano longo, reforço, freio de boca com rasgos, pano enrolado
	B(C, -0.65, 1.05, 5.2, 1.3, 1.3, 4, acoClaro, METAL)
	B(C, -0.5, 1.2, 9, 1, 1, 21, aco, METAL)
	B(C, -0.75, 0.95, 29.2, 1.5, 1.5, 2.8, acoEsc, METAL)
	for _, z in { 29.8, 30.8 } do B(C, -0.8, 1.35, z, 1.6, 0.7, 0.4, hex("#050505")) end
	B(C, -0.3, 1.4, 32, 0.6, 0.6, 0.05, hex("#050505"))
	B(C, -0.7, 1, 19, 1.4, 1.4, 2.2, oliva, PANO); B(C, -0.62, -0.5, 19.4, 0.4, 1.6, 0.9, oliva, PANO) -- ponta solta
	-- bipé dobrado para a frente
	B(C, -0.9, 0.2, 16.4, 1.8, 0.9, 1.2, prata, METAL)
	for _, x in { -1, 0.55 } do B(C, x, 0.1, 17.4, 0.45, 0.5, 9, acoClaro, METAL); B(C, x - 0.08, 0, 26.2, 0.6, 0.7, 0.9, hex("#262320"), Enum.Material.Rubber) end
	B(C, 1.12, -0.4, 3, 0.04, 0.9, 2, hex("#7a3e1f"), Enum.Material.CorrodedMetal)

	-- luneta: trilho, anéis, tubo, ocular, objetiva, torres e vidros
	B(S, -0.5, 2.6, -3.4, 1, 0.35, 8.4, acoEsc, METAL)
	for _, z in { -1.8, 3.2 } do B(S, -0.7, 2.9, z, 1.4, 2.9, 0.9, prata, METAL) end
	B(S, -0.55, 4.55, -2.6, 1.1, 1.1, 8.4, polimero, PLASTICO)
	B(S, -0.85, 4.25, -4.6, 1.7, 1.7, 2.2, polimero, PLASTICO)
	B(S, -0.95, 4.15, 5.6, 1.9, 1.9, 2.8, polimero, PLASTICO)
	B(S, -0.35, 5.6, 0.9, 0.7, 0.7, 1, acoClaro, METAL); B(S, -1.15, 4.75, 0.9, 0.7, 0.7, 1, acoClaro, METAL)
	B(S, -0.7, 4.4, 8.4, 1.4, 1.4, 0.06, vidro, Enum.Material.Glass)
	B(S, -0.6, 4.5, -4.66, 1.2, 1.2, 0.06, hex("#3a5f78"), Enum.Material.Glass)

	-- ferrolho: corpo escovado dentro da ação, alavanca e bola para a direita
	B(F, -0.55, 1.45, -4.6, 1.1, 1.1, 5.4, prata, METAL)
	B(F, -2.3, 1.35, -1.7, 1.8, 0.5, 0.6, prata, METAL)
	B(F, -3, 0.8, -1.85, 0.9, 0.9, 0.9, acoEsc, METAL)

	-- carregador curto, com o 1º cartucho aparecendo em cima
	B(M, -0.75, -3.3, 1.6, 1.5, 3.4, 3.8, aco, METAL)
	B(M, -0.85, -3.6, 1.5, 1.7, 0.5, 4, acoClaro, METAL)
	B(M, -0.35, 0, 1.9, 0.7, 0.5, 2.6, hex("#c9a23a"), METAL)
	return P
end

return SniperModelo
