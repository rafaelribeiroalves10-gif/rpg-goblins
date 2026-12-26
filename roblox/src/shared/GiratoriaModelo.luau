--!strict
-- Metralhadora giratória de mão em blocos (sem marca), no estilo improvisado do fim do mundo: carcaça de aço escuro,
-- motor elétrico atrás com aletas, 6 canos em volta de um eixo presos por 3 braçadeiras, alça de transporte em cima,
-- cabo de pistola (mão direita) e empunhadura dianteira (mão esquerda), caixa de munição verde-oliva do lado
-- esquerdo com a fita subindo por uma calha articulada, bateria presa com fita embaixo do motor.
-- Pixels, frente = +Z (vira -Z no Roblox), +X = esquerda de quem segura (lado direito = -X, onde saem as cápsulas).
-- Partes (cada uma mexe sozinha):
--   corpo: carcaça, motor, alça, cabos, bateria (fixo na mão);
--   canos: os 6 canos e as braçadeiras — GIRAM em volta do eixo Z que passa por EIXO (gira mais rápido atirando);
--   pontas: a ponta de cada cano (gira junto; fica em brasa depois de muito tiro);
--   caixa: caixa de munição (cai na recarga);
--   fita: os cartuchos (andam um passo por tiro);
--   tampa: a tampa da entrada da fita (abre na recarga, gira em Z em volta de DOBRADICA).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local GiratoriaModelo = {}

GiratoriaModelo.ESCALA = 0.1 -- stud por pixel (uniforme): 4,4 studs de comprimento, igual de "pesada" ao personagem
GiratoriaModelo.PEGA = Vector3.new(0, -7.7, -6.5) -- cabo de pistola (mão direita)
GiratoriaModelo.MAO_E = Vector3.new(0, -5, 4) -- empunhadura dianteira (mão esquerda)
GiratoriaModelo.EIXO = Vector3.new(0, 0, 0) -- eixo dos canos (giram em volta de Z)
GiratoriaModelo.CANO = Vector3.new(0, 0, 31) -- boca do feixe de canos (o tiro sai do cano que está em cima, ver RAIO_CANOS)
GiratoriaModelo.RAIO_CANOS = 2 -- distância de cada cano até o eixo
GiratoriaModelo.JANELA = Vector3.new(-3.1, -1, -2) -- cápsulas saem pela direita
GiratoriaModelo.CENTRO_CAIXA = Vector3.new(5.5, -4, -2)
GiratoriaModelo.PASSO_FITA = 0.75 -- px que a fita anda por tiro (distância entre dois cartuchos)
GiratoriaModelo.DOBRADICA = Vector3.new(3, 0.35, -4.5)
GiratoriaModelo.FUNDO_CAIXA = Vector3.new(5.5, -8, -2) -- onde a mão esquerda segura a caixa, por baixo

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local PLASTICO = Enum.Material.Plastic

function GiratoriaModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, canos = {}, pontas = {}, caixa = {}, fita = {}, tampa = {} }
	local aco, acoClaro, acoEsc, preto = hex("#2c2e32"), hex("#4a4d53"), hex("#17181a"), hex("#0c0c0e")
	local claro, cabo = hex("#858990"), hex("#1a1b1e") -- metal escovado (aletas, braçadeiras) e polímero dos cabos
	local oliva, olivaEsc, amarelo, latao = hex("#4d5a2c"), hex("#38421f"), hex("#c9a23a"), hex("#b08a3a")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local C, K, X, F, T = P.corpo, P.canos, P.caixa, P.fita, P.tampa

	-- carcaça (caixa principal com cantos chanfrados por duas caixas cruzadas)
	B(C, -3, -2.4, -8, 6, 4.8, 14, aco, METAL)
	B(C, -2.4, -3, -8, 4.8, 6, 14, aco, METAL)
	B(C, -2.5, 3, -7, 5, 0.3, 12, acoClaro, METAL) -- tampa de cima
	for _, z in { -6, -4.5, -3 } do B(C, -2.55, 3.3, z, 5.1, 0.15, 0.5, acoEsc, METAL) end -- parafusos da tampa
	B(C, -3.05, -1.6, -4, 0.1, 2, 4, preto) -- janela de ejeção (direita)
	B(C, 2.95, -2, -6, 0.1, 3, 3.5, acoEsc, METAL) -- entrada da fita (esquerda)
	-- motor elétrico atrás, com aletas de refrigeração e tampa
	B(C, -2.2, -2.2, -13.5, 4.4, 4.4, 5.5, acoEsc, METAL)
	for _, z in { -13, -12, -11, -10, -9 } do B(C, -2.6, -2.6, z, 5.2, 5.2, 0.35, claro, METAL) end
	B(C, -1.6, -1.6, -14.3, 3.2, 3.2, 0.8, aco, METAL)
	B(C, -0.5, -0.5, -14.6, 1, 1, 0.3, amarelo, METAL) -- eixo do motor pintado
	-- alça de transporte em cima
	B(C, -0.6, 3, -5, 1.2, 3, 1.2, aco, METAL); B(C, -0.6, 3, 3, 1.2, 3, 1.2, aco, METAL)
	B(C, -0.7, 6, -5.5, 1.4, 1.1, 9.8, acoEsc, METAL)
	B(C, -0.75, 6.1, -2.5, 1.5, 0.95, 4, hex("#1c1c1e"), Enum.Material.Fabric) -- fita isolante na pega
	-- cabo de pistola (mão direita) com guarda-mato e gatilho
	B(C, -0.9, -6.5, -7.5, 1.8, 3.6, 2.4, cabo, PLASTICO)
	B(C, -0.9, -8.2, -8.1, 1.8, 1.9, 2.4, cabo, PLASTICO)
	for _, y in { -5.8, -6.6, -7.4 } do B(C, -0.95, y, -5.2, 1.9, 0.25, 0.15, acoEsc, PLASTICO) end -- frisos
	B(C, -0.3, -4.2, -5.1, 0.6, 0.4, 3, aco, METAL); B(C, -0.3, -4.2, -2.4, 0.6, 1.4, 0.4, aco, METAL)
	B(C, -0.25, -3.9, -4.4, 0.5, 1.2, 0.4, acoEsc, METAL) -- gatilho
	B(C, -3.1, -0.4, -7, 0.1, 0.9, 1.6, hex("#a1302a"), METAL) -- botão vermelho do motor
	-- empunhadura dianteira (mão esquerda) presa num trilho embaixo
	B(C, -1, -3.4, 0, 2, 0.6, 6, acoEsc, METAL)
	B(C, -0.8, -7.2, 3.2, 1.6, 3.8, 1.6, cabo, PLASTICO)
	B(C, -0.9, -7.5, 3.1, 1.8, 0.4, 1.8, acoEsc, PLASTICO)
	-- bateria embaixo do motor, presa com fita prateada, e o cabo até o motor
	B(C, -2, -6.2, -14, 4, 3.4, 5, hex("#2a2e3a"), PLASTICO)
	B(C, -2.1, -5.8, -13.2, 4.2, 0.4, 0.8, hex("#8d8d88"), Enum.Material.Fabric)
	B(C, -2.1, -5.8, -10.6, 4.2, 0.4, 0.8, hex("#8d8d88"), Enum.Material.Fabric)
	B(C, 1.2, -2.8, -12, 0.5, 0.6, 0.5, hex("#a1302a"), PLASTICO); B(C, 1.2, -3.4, -12, 0.5, 0.6, 0.5, hex("#a1302a"), PLASTICO)
	-- desgaste: ferrugem e tinta descascada
	B(C, 2.42, -1.5, 1, 0.05, 1.6, 2.5, hex("#7a3e1f"), Enum.Material.CorrodedMetal)
	B(C, -2.45, 0.8, -1, 0.05, 1, 1.8, hex("#7a3e1f"), Enum.Material.CorrodedMetal)
	B(C, -2.45, 1.8, -7.5, 0.05, 0.9, 3.5, amarelo, METAL) -- faixa amarela de aviso

	-- canos: rotor na frente da carcaça, 6 canos em volta do eixo e 3 braçadeiras (meio, frente e boca)
	local function bracadeira(z: number, comp: number, r: number, c: Color3)
		B(K, -r, -r * 0.55, z, 2 * r, r * 1.1, comp, c, METAL)
		B(K, -r * 0.55, -r, z, r * 1.1, 2 * r, comp, c, METAL)
	end
	bracadeira(6, 2.2, 3.1, acoEsc) -- rotor
	B(K, -0.6, -0.6, 6, 1.2, 1.2, 24, acoEsc, METAL) -- eixo central
	local R = GiratoriaModelo.RAIO_CANOS
	for i = 0, 5 do
		local a = i * math.pi / 3 + math.pi / 2 -- o primeiro cano fica em cima
		local cx, cy = math.cos(a) * R, math.sin(a) * R
		B(K, cx - 0.5, cy - 0.5, 8, 1, 1, 22, aco, METAL)
		B(P.pontas, cx - 0.52, cy - 0.52, 29.9, 1.04, 1.04, 1.1, hex("#0d0d0e"), METAL) -- ponta escurecida pelo calor
		B(K, cx - 0.3, cy - 0.3, 31, 0.6, 0.6, 0.05, preto) -- boca escura
	end
	bracadeira(17, 1.2, 2.9, claro)
	bracadeira(28.5, 1.4, 2.9, claro)
	B(K, -0.3, 2.6, 28.6, 0.6, 0.7, 1.2, acoEsc, METAL) -- massa de mira na braçadeira da boca

	-- caixa de munição verde-oliva pendurada do lado esquerdo, com tampa, alça, trava e estêncil
	B(X, 3.2, -7.5, -6, 4.8, 6.5, 8, oliva, METAL)
	B(X, 3.1, -1.2, -6.1, 5, 0.7, 8.2, olivaEsc, METAL) -- tampa
	B(X, 4.9, -0.5, -3.5, 1.4, 0.5, 3, acoEsc, METAL) -- alça
	B(X, 8, -2.8, -2.6, 0.15, 1.2, 1.2, acoClaro, METAL) -- trava
	B(X, 8.02, -6, -5, 0.06, 0.6, 4, amarelo) -- estêncil "7,62"
	B(X, 8.02, -4.9, -5, 0.06, 0.4, 2.2, amarelo)
	B(X, 3.15, -7.6, -6.05, 4.9, 0.5, 8.1, hex("#5a3d26"), Enum.Material.Leather) -- tira de couro embaixo

	-- bocal da caixa, por onde a fita sai
	B(X, 6.3, -0.6, -6, 1.4, 0.9, 2.8, olivaEsc, METAL)
	-- fita: cartuchos deitados (ponta para a frente) passando por cima da caixa até a entrada da carcaça; andam para
	-- -X, um PASSO_FITA por tiro (o da ponta some dentro da carcaça e o de trás sai do bocal)
	for i = 0, 4 do
		local x = 3.1 + i * GiratoriaModelo.PASSO_FITA
		B(F, x, -0.45, -5.9, 0.5, 0.5, 1.7, latao, METAL)
		B(F, x + 0.08, -0.37, -4.2, 0.34, 0.34, 0.6, hex("#8a5a2a"), METAL)
	end
	-- tampa da entrada da fita: abre para cima na recarga, dobradiça encostada na carcaça
	B(T, 3, 0.2, -6.2, 1.9, 0.3, 3.4, acoClaro, METAL)
	B(T, 4.7, -0.1, -5.2, 0.25, 0.45, 1.4, hex("#a1302a"), METAL) -- trava vermelha
	return P
end

return GiratoriaModelo
