--!strict
-- Pistola de polímero no estilo Glock, em blocos (sem marca). Pixels, frente = +Z (vira -Z no Roblox), mão em PEGA.
-- Partes: corpo (armação), ferrolho (corre para trás ao atirar) e carregador (sai na recarga).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local PistolaModelo = {}

PistolaModelo.PEGA = Vector3.new(0, -4.4, 0.6) -- no alto do cabo, que fica dentro da mão: o ferrolho passa rente por cima (os dedos: PegadaModelo)
PistolaModelo.CANO = Vector3.new(0, 5.6, 14.2) -- boca do cano
PistolaModelo.JANELA = Vector3.new(-0.9, 7, 8) -- janela de ejeção (lado direito de quem segura)
PistolaModelo.CURSO_FERROLHO = 5 -- px que o ferrolho recua
PistolaModelo.CENTRO_CARREGADOR = Vector3.new(0, -2.25, -0.7)

local hex = Color3.fromHex
local PLASTICO = Enum.Material.SmoothPlastic
local METAL = Enum.Material.Metal

function PistolaModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, ferrolho = {}, carregador = {} }
	local armacao, armacaoEsc = hex("#26272b"), hex("#1b1c1f")
	local aco, acoEsc, risco = hex("#2f3135"), hex("#151618"), hex("#5a5c62")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local C, F, M = P.corpo, P.ferrolho, P.carregador

	-- armação de polímero, trilho e guarda-mato
	B(C, -1.3, 2, -2, 2.6, 2, 15, armacao, PLASTICO)
	for _, z in { 9, 10.5, 12 } do B(C, -1.35, 2, z, 2.7, 0.4, 0.6, armacaoEsc, PLASTICO) end -- ranhuras do trilho
	B(C, -0.4, -1.8, 2, 0.8, 0.6, 3.8, armacao, PLASTICO); B(C, -0.4, -1.8, 5.2, 0.8, 3.8, 0.6, armacao, PLASTICO)
	B(C, -0.3, -0.9, 3.2, 0.6, 2.2, 0.6, acoEsc, PLASTICO) -- gatilho
	B(C, -0.15, -0.5, 3.75, 0.3, 1.2, 0.2, risco, PLASTICO) -- trava do gatilho
	-- cabo inclinado (em degraus), com textura e rabo de castor
	-- (em colunas mais altas que compridas: é assim que o TexturasMundo reconhece o cabo e dá o pontilhado)
	B(C, -1.3, -4.5, -3.2, 2.6, 4.5, 2.5, armacao, PLASTICO); B(C, -1.3, -4.5, -0.7, 2.6, 4.5, 2.5, armacao, PLASTICO)
	B(C, -1.3, -1.5, 1.8, 2.6, 1.5, 0.7, armacao, PLASTICO); B(C, -1.3, 0, -2.5, 2.6, 2, 5, armacao, PLASTICO)
	B(C, -1.3, 1, -3.5, 2.6, 1.5, 1.5, armacao, PLASTICO)
	for _, lado in { -1.33, 1.3 } do
		for _, p in { { -0.8, -1.5 }, { -2.6, -2.2 }, { -3.8, -1 }, { -1.9, 0.3 }, { -4.2, -2.6 } } do
			B(C, lado, p[1], p[2], 0.03, 0.8, 0.8, armacaoEsc, PLASTICO)
		end
	end
	B(C, -1.32, -2.9, -3.1, 2.64, 0.5, 0.5, armacaoEsc, PLASTICO) -- encaixe do dedo

	-- ferrolho
	-- em duas peças: só a ponta (onde fica a boca) ganha a fuligem do cano, o resto fica aço oxidado
	B(F, -1.4, 4, -3, 2.8, 3.5, 14, aco, METAL); B(F, -1.4, 4, 11, 2.8, 3.5, 3, aco, METAL)
	for i = 0, 3 do B(F, -1.45, 4.4, -2.6 + i * 0.9, 2.9, 2.8, 0.35, acoEsc, METAL) end -- serrilhado
	B(F, -1.45, 6.6, 6, 1.05, 0.95, 3.5, hex("#0d0d0e"), METAL) -- janela de ejeção
	B(F, -0.55, 5.6, 6.3, 0.5, 0.6, 2.8, hex("#b08a3a"), METAL) -- cano aparecendo pela janela
	B(F, -0.6, 5, 14, 1.2, 1.2, 0.05, hex("#050505")) -- boca do cano
	B(F, -0.3, 7.5, 12.5, 0.6, 0.7, 0.8, acoEsc, METAL); B(F, -0.12, 7.75, 13.25, 0.24, 0.24, 0.06, hex("#f2f2e8")) -- massa de mira
	B(F, -1, 7.5, -2.5, 0.7, 0.7, 1, acoEsc, METAL); B(F, 0.3, 7.5, -2.5, 0.7, 0.7, 1, acoEsc, METAL) -- alça de mira
	B(F, -0.1, 7.55, -2.51, 0.06, 0.24, 0.06, hex("#f2f2e8")); B(F, 0.65, 7.55, -2.51, 0.06, 0.24, 0.06, hex("#f2f2e8"))
	B(F, 1.42, 5.2, 3, 0.03, 0.4, 4, risco, METAL); B(F, -0.8, 7.52, 1, 1.2, 0.03, 0.5, risco, METAL) -- riscos de uso
	B(F, 1.42, 4.5, 10, 0.03, 1, 1.2, hex("#7a3e1f"), Enum.Material.CorrodedMetal) -- ferrugem

	-- carregador (o corpo fica escondido dentro do cabo; só a base aparece)
	B(M, -1, -4.5, -2.8, 2, 4.5, 4.2, hex("#2a2b2e"), METAL)
	B(M, -0.6, 0, -2, 1.2, 0.6, 3.2, hex("#c9a23a"), METAL) -- munição no topo
	B(M, -1.35, -5.3, -3.3, 2.7, 0.8, 5.2, armacaoEsc, PLASTICO) -- base
	return P
end

return PistolaModelo
