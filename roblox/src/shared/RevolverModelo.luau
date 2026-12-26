--!strict
-- Revólver de 6 tiros em blocos (aço oxidado gasto e cabo de madeira). Pixels, frente = +Z, mão em PEGA.
-- Partes: corpo (armação e cano), tambor (gira 60° a cada tiro e abre para a esquerda no guindaste),
-- balas (culotes dourados atrás do tambor, somem quando ejetadas) e cão (engatilha e cai).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local RevolverModelo = {}

RevolverModelo.PEGA = Vector3.new(0, -3.4, -2.6) -- no alto do cabo, que fica dentro da mão: o ferrolho passa rente por cima (os dedos: PegadaModelo)
RevolverModelo.CANO = Vector3.new(0, 5, 18.3) -- boca do cano
RevolverModelo.EIXO_TAMBOR = Vector3.new(0, 3.9, 2) -- centro do tambor (gira em volta do eixo Z)
RevolverModelo.FRESTA = Vector3.new(0, 4.6, 5.9) -- vão entre tambor e cano (solta fumaça no tiro)
RevolverModelo.TRAS_TAMBOR = Vector3.new(0, 3.9, -1.5) -- de onde caem as cápsulas
RevolverModelo.GUINDASTE = Vector3.new(1.7, -1.9, 0) -- eixo onde o tambor abre (relativo ao centro do tambor; +X = esquerda de quem atira)
RevolverModelo.CAO = Vector3.new(0, 5, -2.6) -- pivô do cão
RevolverModelo.RAIO_CAMARAS = 1.35

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local MADEIRA = Enum.Material.Wood

function RevolverModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, tambor = {}, balas = {}, cao = {} }
	local aco, acoClaro, acoEsc = hex("#30343c"), hex("#4b515c"), hex("#16181c")
	local madeira, veio = hex("#6e4a2c"), hex("#523520")
	local tamb = hex("#4a505b") -- tambor um pouco mais claro (aço polido pelo uso)
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local C, T, Bl, K = P.corpo, P.tambor, P.balas, P.cao

	-- armação em volta do tambor
	B(C, -1, 5.6, -2.6, 2, 0.9, 8.6, aco, METAL) -- ponte de cima
	B(C, -1, 0.9, -1.6, 2, 0.6, 7.6, aco, METAL) -- embaixo do tambor
	B(C, -1, 1.2, 5.5, 2, 4.9, 1, aco, METAL) -- frente
	B(C, -1.1, 0.9, -2.6, 2.2, 5.6, 1.2, aco, METAL) -- escudo de trás
	B(C, -0.6, 6.5, -2.4, 0.4, 0.4, 0.6, acoEsc, METAL); B(C, 0.2, 6.5, -2.4, 0.4, 0.4, 0.6, acoEsc, METAL) -- alça de mira
	-- cano com nervura, massa de mira e capa da vareta do extrator
	B(C, -0.75, 4.2, 6.5, 1.5, 1.6, 11.8, aco, METAL)
	B(C, -0.4, 5.8, 6.5, 0.8, 0.4, 11.8, acoClaro, METAL)
	B(C, -0.25, 6.2, 16.8, 0.5, 0.9, 1.2, acoEsc, METAL)
	B(C, -0.4, 4.6, 18.3, 0.8, 0.8, 0.05, hex("#050505"))
	B(C, -0.7, 2.8, 6.5, 1.4, 1.4, 9, aco, METAL)
	B(C, -0.4, 2.9, 15.5, 0.8, 1.2, 0.3, acoEsc, METAL)
	-- guarda-mato e gatilho
	B(C, -0.35, -0.6, -1.4, 0.7, 0.5, 4.4, aco, METAL); B(C, -0.35, -0.6, 2.6, 0.7, 1.8, 0.5, aco, METAL)
	B(C, -0.3, -0.1, 0.2, 0.6, 1.2, 0.6, acoClaro, METAL); B(C, -0.3, 0.3, 0.7, 0.6, 0.9, 0.5, acoClaro, METAL)
	-- cabo de madeira com veios e chapa da soleira
	B(C, -0.9, -6.6, -5.3, 1.8, 7.6, 3, aco, METAL)
	B(C, -1.15, -2.4, -5, 2.3, 3.3, 3.6, madeira, MADEIRA)
	B(C, -1.15, -6.4, -5.7, 2.3, 4, 3.7, madeira, MADEIRA)
	B(C, -1.2, -6.9, -5.9, 2.4, 0.5, 4, aco, METAL)
	B(C, -0.9, 0.9, -4.4, 1.8, 2, 1.8, aco, METAL); B(C, -0.8, 2.9, -3.6, 1.6, 1.4, 1, aco, METAL) -- dorso do cabo subindo até o cão (antes o cabo acabava reto, solto da armação)
	for _, lado in { -1.18, 1.15 } do
		for _, v in { { -1.2, -3.6 }, { -3, -4.2 }, { -4.7, -3.2 }, { -5.6, -4.8 } } do B(C, lado, v[1], v[2], 0.03, 0.35, 1.4, veio, MADEIRA) end
	end
	-- desgaste
	B(C, 0.75, 4.5, 11, 0.03, 0.9, 1.6, hex("#7a3e1f"), Enum.Material.CorrodedMetal)
	B(C, -0.4, 6.21, 9, 0.8, 0.03, 2, hex("#6b7078"), METAL)

	-- tambor (seção octogonal em blocos), estrias e câmaras
	local cy = RevolverModelo.EIXO_TAMBOR.Y
	B(T, -2.3, cy - 1, -1.4, 4.6, 2, 6.8, tamb, METAL)
	B(T, -1, cy - 2.3, -1.4, 2, 4.6, 6.8, tamb, METAL)
	B(T, -1.7, cy - 1.7, -1.4, 3.4, 3.4, 6.8, tamb, METAL)
	B(T, -0.35, cy + 2.25, 0, 0.7, 0.08, 4, acoEsc, METAL); B(T, -0.35, cy - 2.33, 0, 0.7, 0.08, 4, acoEsc, METAL) -- estrias
	B(T, 2.25, cy - 0.35, 0, 0.08, 0.7, 4, acoEsc, METAL); B(T, -2.33, cy - 0.35, 0, 0.08, 0.7, 4, acoEsc, METAL)
	B(T, -0.35, cy - 0.35, 5.4, 0.7, 0.7, 0.3, acoEsc, METAL) -- eixo
	for i = 0, 5 do
		local a = i * math.pi / 3
		local x, y = math.cos(a) * RevolverModelo.RAIO_CAMARAS, cy + math.sin(a) * RevolverModelo.RAIO_CAMARAS
		B(T, x - 0.4, y - 0.4, 5.4, 0.8, 0.8, 0.05, hex("#0c0c0e")) -- boca da câmara (gira junto: dá para ver o tambor rodar)
		B(Bl, x - 0.42, y - 0.42, -1.5, 0.84, 0.84, 0.12, hex("#c9a23a"), METAL) -- culote da bala
		B(Bl, x - 0.12, y - 0.12, -1.53, 0.24, 0.24, 0.05, hex("#8a6a2a"), METAL) -- espoleta
	end

	-- cão
	B(K, -0.35, 4.5, -3.1, 0.7, 1.5, 0.8, aco, METAL)
	B(K, -0.4, 5.8, -3.7, 0.8, 0.6, 1.3, acoClaro, METAL) -- espora (onde o dedão puxa)
	B(K, -0.42, 6.15, -3.6, 0.84, 0.08, 1.1, acoEsc, METAL)
	return P
end

return RevolverModelo
