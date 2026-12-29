--!strict
-- Viatura 4x4 do exército em blocos, no estilo das utilitárias militares brasileiras (sem marca e sem emblema):
-- cabine simples ABERTA (sem toldo, motorista + 1), para-brisa de moldura rebatível em pé, santantônio atrás dos
-- bancos, carroceria COMPRIDA com dois bancos de madeira um de frente para o outro e espaço livre atrás para ir em pé,
-- para-choque com guincho, grade de proteção nos faróis, pneus de terreno, estepe na tampa traseira, galões, pá e
-- picareta na lateral, antena e lama.
-- Medidas em studs (1 unidade = 1 stud), na escala do personagem R6. Origem no chão; frente = +Z; motorista do lado
-- esquerdo (+X). O meio do comprimento fica em CENTRO_Z (a carroceria comprida puxa para trás).
--   corpo:   caixas presas no chassi (enfeite);   solidos: paredes que colidem (piso e laterais da carroceria,
--            capô, laterais da cabine) — para dar para ficar em pé lá atrás com ela andando;
--   rodas:   FE/FD (dianteiras, viram) e TE/TD, com o centro em RODAS;
--   bancos:  6 lugares { pos = onde fica o assento (em cima da almofada), olha = para onde a pessoa olha,
--            motorista = true no volante };   volante: aro e raios, no quadro VOLANTE (gira no Z);     EM_PE = pontos do piso livre da carroceria (para subir em pé).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa
export type Banco = { pos: Vector3, olha: Vector3, motorista: boolean }
export type Modelo = { corpo: { Caixa }, solidos: { Caixa }, rodas: { [string]: { Caixa } }, volante: { Caixa }, bancos: { Banco } }

local ViaturaModelo = {}

local hex = Color3.fromHex
local M = Enum.Material

ViaturaModelo.RAIO_RODA = 1.4
ViaturaModelo.ESCAPAMENTO = Vector3.new(0.85, 1.15, -10.4) -- ponta do escapamento, de onde sai a fumaça
ViaturaModelo.LARGURA = 6.6
ViaturaModelo.COMPRIMENTO = 19.4
ViaturaModelo.CENTRO_Z = -1.4 -- meio do comprimento (de -11.1 a +8.2)
-- meio do volante, com o Z no eixo da coluna (o topo deita para a frente); as mãos no aro e os pés no assoalho
ViaturaModelo.VOLANTE = CFrame.new(1.4, 4.78, 2.3) * CFrame.Angles(math.rad(28), 0, 0)
ViaturaModelo.MAO_D, ViaturaModelo.MAO_E = Vector3.new(-0.62, 0.14, -0.06), Vector3.new(0.62, 0.14, -0.06)
ViaturaModelo.PE_D, ViaturaModelo.PE_E = Vector3.new(0.95, 2.3, 2.5), Vector3.new(1.85, 2.3, 2.5)
ViaturaModelo.PISO = 2.5 -- altura do piso da carroceria
-- pontos livres para ficar em pé atrás dos bancos (fora do anel da metralhadora, se ela estiver instalada)
ViaturaModelo.EM_PE = {
	Vector3.new(0, 0, -5.9), Vector3.new(1.6, 0, -5.9), Vector3.new(-1.6, 0, -5.9),
	Vector3.new(2.3, 0, -7.3), Vector3.new(-2.3, 0, -7.3), Vector3.new(2.3, 0, -9.0), Vector3.new(-2.3, 0, -9.0),
} :: { Vector3 }
-- centro de cada roda (o eixo gira em X)
ViaturaModelo.RODAS = {
	FE = Vector3.new(2.75, 1.4, 5.1), FD = Vector3.new(-2.75, 1.4, 5.1),
	TE = Vector3.new(2.75, 1.4, -6.8), TD = Vector3.new(-2.75, 1.4, -6.8),
} :: { [string]: Vector3 }

local OLIVA, OLIVA_ESC, OLIVA_CLARO = hex("#566038"), hex("#3e4628"), hex("#6a7448")
local PRETO, BORRACHA, METAL = hex("#1e1f1c"), hex("#242422"), hex("#6f7378")
local LAMA, LAMA_SECA, MADEIRA = hex("#5e4c36"), hex("#7a6648"), hex("#7a5a3a")

-- roda com pneu de terreno: miolo arredondado em blocos, garras na banda e cubo com parafusos.
-- lado = +1 (esquerda, cubo para +X) ou -1
local function roda(lado: number): { Caixa }
	local L: { Caixa } = {}
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local r, w = ViaturaModelo.RAIO_RODA, 1.15
	local x0 = -w / 2
	-- pneu: três caixas cruzadas fazem o "redondo" em blocos
	B(x0, -r, -r * 0.62, w, 2 * r, r * 1.24, BORRACHA, M.Rubber)
	B(x0, -r * 0.62, -r, w, r * 1.24, 2 * r, BORRACHA, M.Rubber)
	B(x0, -r * 0.88, -r * 0.88, w, r * 1.76, r * 1.76, BORRACHA, M.Rubber)
	-- garras da banda (8 em volta, um pouco para fora)
	for k = 0, 7 do
		local a = k * math.pi / 4
		local cy, cz = math.cos(a) * (r - 0.05), math.sin(a) * (r - 0.05)
		local alt = (k % 2) * 0.12 -- alternadas
		B(x0 - 0.04 + alt, cy - 0.22, cz - 0.22, w * 0.45, 0.44, 0.44, PRETO, M.Rubber)
		B(x0 + w * 0.55 - alt, cy - 0.22, cz - 0.22, w * 0.45, 0.44, 0.44, PRETO, M.Rubber)
	end
	-- roda de aço (verde) e cubo
	local fora = if lado > 0 then w / 2 else -w / 2 - 0.1
	B(fora, -0.75, -0.75, 0.1, 1.5, 1.5, OLIVA_ESC, M.Metal)
	B(fora + (if lado > 0 then 0.1 else -0.15), -0.35, -0.35, 0.15, 0.7, 0.7, METAL, M.Metal)
	for k = 0, 5 do
		local a = k * math.pi / 3
		B(fora + (if lado > 0 then 0.1 else -0.06), math.cos(a) * 0.55 - 0.06, math.sin(a) * 0.55 - 0.06, 0.06, 0.12, 0.12, hex("#9aa0a6"), M.Metal)
	end
	-- lama seca na parte de baixo
	B(x0 - 0.02, -r, -r * 0.5, w + 0.04, 0.35, r, LAMA_SECA, M.Sand)
	return L
end

function ViaturaModelo.montar(): Modelo
	local C: { Caixa } = {}
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(C, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	-- simétrico nos dois lados (x0 = começo do lado esquerdo, +X)
	local function par(x0: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		B(x0, y, z, sx, sy, sz, c, mat)
		B(-x0 - sx, y, z, sx, sy, sz, c, mat)
	end

	-- ===== chassi, eixos e suspensão =====
	par(1.2, 1.1, -10.4, 0.6, 0.7, 17.8, PRETO, M.Metal) -- longarinas
	B(-2.3, 1.15, 4.8, 4.6, 0.5, 0.6, PRETO, M.Metal); B(-2.3, 1.15, -7.1, 4.6, 0.5, 0.6, PRETO, M.Metal) -- eixos
	B(-0.7, 1.0, 4.2, 1.4, 0.8, 1.2, hex("#2e2f2c"), M.Metal); B(-0.7, 1.0, -7.7, 1.4, 0.8, 1.2, hex("#2e2f2c"), M.Metal) -- diferenciais
	par(2.0, 1.6, 3.9, 0.4, 0.9, 2.4, hex("#2e2f2c"), M.Metal); par(2.0, 1.6, -8.0, 0.4, 0.9, 2.4, hex("#2e2f2c"), M.Metal) -- feixes de mola
	B(0.6, 0.9, -10.3, 0.5, 0.5, 3.0, METAL, M.Metal) -- escapamento
	B(0.65, 0.95, -10.4, 0.4, 0.4, 0.2, PRETO, M.Metal)

	-- ===== frente: para-choque, guincho, grade, capô =====
	B(-3.2, 1.5, 7.6, 6.4, 0.8, 0.6, OLIVA_ESC, M.Metal) -- para-choque
	B(-0.9, 1.6, 7.9, 1.8, 0.7, 0.6, PRETO, M.Metal) -- guincho
	B(-0.7, 1.75, 8.45, 1.4, 0.4, 0.1, hex("#8a8e93"), M.Metal) -- cabo enrolado
	par(1.9, 1.3, 8.0, 0.4, 0.5, 0.4, hex("#b02a20"), M.Metal) -- ganchos de reboque (vermelhos)
	B(-2.8, 2.3, 7.3, 5.6, 2.0, 0.4, OLIVA, M.Metal) -- frente do capô
	for k = 0, 6 do B(-1.5 + k * 0.45, 2.55, 7.68, 0.22, 1.5, 0.08, PRETO, M.Metal) end -- grade de ventilação
	par(1.7, 3.1, 7.7, 0.9, 0.8, 0.12, hex("#fff2c8"), M.Neon) -- faróis
	par(1.6, 3.0, 7.75, 1.1, 1.0, 0.06, PRETO, M.Metal) -- aro do farol
	for k = 0, 2 do par(1.65 + k * 0.32, 2.95, 7.95, 0.08, 1.1, 0.08, PRETO, M.Metal) end -- grade de proteção do farol
	par(2.05, 2.55, 7.72, 0.5, 0.3, 0.06, hex("#e88a2a"), M.Neon) -- piscas
	B(-2.8, 2.3, 3.4, 5.6, 1.9, 3.9, OLIVA, M.Metal) -- capô (corpo do motor)
	B(-2.7, 4.2, 3.6, 5.4, 0.2, 3.7, OLIVA_CLARO, M.Metal) -- tampa do capô
	B(-0.8, 4.4, 5.0, 1.6, 0.15, 1.6, OLIVA_ESC, M.Metal) -- entrada de ar
	par(0.5, 4.4, 6.4, 0.15, 0.12, 0.9, PRETO, M.Metal) -- travas do capô
	B(-1.9, 4.4, 6.8, 1.1, 0.06, 0.5, hex("#d8d4c4")) -- número tático pintado (branco gasto)
	B(0.8, 4.4, 6.8, 1.1, 0.06, 0.5, hex("#d8d4c4"))
	-- para-lamas dianteiros largos (por cima das rodas)
	par(2.6, 3.45, 3.6, 0.9, 0.25, 3.3, OLIVA_ESC, M.Metal)
	par(3.3, 2.6, 3.6, 0.2, 0.9, 3.3, OLIVA_ESC, M.Metal)
	par(3.3, 2.45, 3.6, 0.22, 0.3, 3.3, LAMA, M.Sand) -- lama na borda

	-- ===== cabine simples aberta (motorista + 1) =====
	B(-3.1, 1.8, -0.3, 6.2, 0.45, 3.7, OLIVA_ESC, M.DiamondPlate) -- assoalho
	par(2.85, 2.2, -0.3, 0.3, 1.9, 3.7, OLIVA, M.Metal) -- laterais (portas baixas)
	par(3.12, 3.5, 1.4, 0.12, 0.2, 0.6, PRETO, M.Metal) -- maçanetas
	par(2.86, 4.05, -0.3, 0.3, 0.15, 3.7, OLIVA_ESC, M.Metal) -- borda de cima
	par(3.1, 2.25, -0.2, 0.2, 0.5, 3.5, LAMA, M.Sand) -- lama nas portas
	B(-2.85, 2.2, 3.1, 5.7, 2.2, 0.3, OLIVA, M.Metal) -- painel / parede corta-fogo
	B(-2.6, 3.6, 2.7, 5.2, 0.6, 0.6, hex("#2a2c28"), M.Plastic) -- painel de instrumentos
	B(1.0, 3.75, 2.65, 0.9, 0.4, 0.06, hex("#c9a23a"), M.Neon) -- mostradores (acesos)
	B(-0.6, 3.65, 2.6, 0.6, 0.3, 0.1, hex("#141414"))
	-- volante (esquerda) e coluna
	for k = 0, 2 do B(1.3, 4.1 + k * 0.19, 2.72 - k * 0.12, 0.2, 0.24, 0.3, PRETO, M.Metal) end -- coluna
	local W: { Caixa } = {} -- o volante: aro de oito lados em blocos, três raios e o miolo
	local function A(x: number, y: number, sx: number, sy: number, sz: number, c: Color3, m: Enum.Material) table.insert(W, { o = Vector3.new(x - sx / 2, y - sy / 2, -sz / 2), s = Vector3.new(sx, sy, sz), c = c, mat = m }) end
	for _, l in { -1, 1 } do
		A(0, l * 0.6, 0.6, 0.14, 0.14, PRETO, M.Rubber); A(l * 0.6, 0, 0.14, 0.6, 0.14, PRETO, M.Rubber)
		for _, h in { -1, 1 } do A(l * 0.4, h * 0.51, 0.24, 0.14, 0.14, PRETO, M.Rubber); A(l * 0.51, h * 0.38, 0.14, 0.24, 0.14, PRETO, M.Rubber) end
	end
	A(0, 0, 1.1, 0.12, 0.08, hex("#3a3d41"), M.Metal); A(0, -0.3, 0.12, 0.5, 0.08, hex("#3a3d41"), M.Metal); A(0, 0, 0.32, 0.32, 0.18, PRETO, M.Rubber); A(0, 0.6, 0.16, 0.16, 0.16, hex("#c9a23a"), M.SmoothPlastic) -- risco amarelo no topo: dá para ver girar
	B(0.1, 2.25, 1.0, 0.3, 1.0, 0.3, PRETO, M.Metal) -- alavanca de câmbio
	B(0.05, 3.25, 0.95, 0.4, 0.3, 0.4, hex("#3a3d41"), M.Plastic)
	-- para-brisa de moldura em pé (sem toldo)
	par(2.75, 4.0, 3.1, 0.3, 2.4, 0.3, OLIVA_ESC, M.Metal) -- colunas
	B(-3.05, 6.35, 3.1, 6.1, 0.3, 0.3, OLIVA_ESC, M.Metal) -- barra de cima
	B(-2.75, 4.0, 3.15, 5.5, 0.25, 0.25, OLIVA_ESC, M.Metal) -- barra de baixo
	B(-2.7, 4.25, 3.2, 5.4, 2.1, 0.08, hex("#8fb3bf"), M.Glass) -- vidro
	B(-0.1, 4.25, 3.15, 0.2, 2.1, 0.2, OLIVA_ESC, M.Metal) -- divisão do meio
	B(1.4, 6.1, 3.28, 0.15, 0.08, 1.1, PRETO, M.Metal) -- limpador
	par(3.2, 4.4, 3.0, 0.5, 0.4, 0.2, PRETO, M.Metal) -- retrovisores
	par(3.6, 4.2, 2.9, 0.15, 0.2, 0.15, PRETO, M.Metal)
	-- bancos: almofada e encosto (verde-escuro, lona)
	local lona = hex("#4a5034")
	local function banco(x: number, z: number)
		B(x - 1.0, 2.6, z - 0.85, 2.0, 0.5, 1.7, lona, M.Fabric)
		B(x - 1.0, 3.1, z - 1.05, 2.0, 1.9, 0.35, lona, M.Fabric)
		B(x - 0.9, 3.15, z - 0.75, 1.8, 0.04, 1.4, hex("#3e432c"), M.Fabric) -- costura
	end
	banco(1.4, 1.1); banco(-1.4, 1.1)
	-- parede de trás da cabine e santantônio (arco) por cima dela
	B(-2.85, 2.2, -0.6, 5.7, 2.0, 0.3, OLIVA, M.Metal)
	par(2.7, 4.0, -0.65, 0.35, 3.0, 0.35, OLIVA_ESC, M.Metal)
	B(-3.05, 6.9, -0.65, 6.1, 0.35, 0.35, OLIVA_ESC, M.Metal)
	B(-3.05, 5.2, -0.65, 6.1, 0.25, 0.25, OLIVA_ESC, M.Metal)
	par(0.9, 4.0, -0.65, 0.25, 2.9, 0.25, OLIVA_ESC, M.Metal) -- travessas (quem vai em pé segura aqui)
	par(2.9, 4.2, 0.3, 0.12, 0.12, 1.2, PRETO, M.Metal) -- alças

	-- ===== carroceria comprida: bancos na frente, espaço para ir em pé atrás =====
	B(-3.1, 2.1, -10.4, 6.2, 0.4, 9.8, OLIVA_ESC, M.DiamondPlate) -- piso
	par(2.85, 2.5, -10.4, 0.3, 1.7, 9.8, OLIVA, M.Metal) -- laterais
	par(2.86, 4.2, -10.4, 0.3, 0.15, 9.8, OLIVA_ESC, M.Metal) -- borda
	for k = 0, 4 do par(2.83, 2.6, -10.0 + k * 2.0, 0.34, 1.5, 0.12, OLIVA_ESC, M.Metal) end -- reforços
	par(2.95, 4.35, -10.3, 0.12, 0.12, 9.5, PRETO, M.Metal) -- corrimão para quem vai em pé
	for k = 0, 3 do par(2.95, 4.2, -9.9 + k * 3.0, 0.12, 0.3, 0.12, PRETO, M.Metal) end
	B(-2.85, 2.5, -10.4, 5.7, 1.7, 0.3, OLIVA, M.Metal) -- tampa traseira
	B(-2.85, 4.2, -10.42, 5.7, 0.15, 0.32, OLIVA_ESC, M.Metal)
	par(1.6, 3.0, -10.75, 0.5, 0.15, 0.4, PRETO, M.Metal) -- correntes da tampa
	-- bancos de madeira ao longo das laterais, logo atrás da cabine (almofada, ripas e pés)
	for _, lado in { 1, -1 } do
		local x0 = if lado > 0 then 1.75 else -2.85
		B(x0, 3.0, -5.4, 1.1, 0.3, 4.5, MADEIRA, M.WoodPlanks)
		for k = 0, 3 do B(x0 + 0.05, 3.3, -5.3 + k * 1.15, 1.0, 0.03, 0.08, hex("#5e432a"), M.Wood) end -- vãos das ripas
		B(x0 + 0.2, 2.5, -5.2, 0.25, 0.5, 0.25, PRETO, M.Metal); B(x0 + 0.2, 2.5, -1.4, 0.25, 0.5, 0.25, PRETO, M.Metal)
		B(if lado > 0 then 2.55 else -2.85, 3.3, -5.4, 0.3, 0.9, 4.5, lona, M.Fabric) -- encosto de lona
	end
	-- piso livre atrás: faixas antiderrapantes amarelas gastas
	for k = 0, 2 do B(-2.2, 2.51, -9.4 + k * 1.3, 4.4, 0.02, 0.25, hex("#a8902e"), M.SmoothPlastic) end
	-- estepe na tampa traseira, galões e caixa de munição
	local cx, cy, cz = 0, 3.6, -11.0
	B(cx - 1.25, cy - 1.25, cz - 0.3, 2.5, 2.5, 0.6, BORRACHA, M.Rubber)
	B(cx - 0.85, cy - 1.45, cz - 0.3, 1.7, 2.9, 0.6, BORRACHA, M.Rubber)
	B(cx - 1.45, cy - 0.85, cz - 0.3, 2.9, 1.7, 0.6, BORRACHA, M.Rubber)
	B(cx - 0.6, cy - 0.6, cz - 0.4, 1.2, 1.2, 0.15, OLIVA_ESC, M.Metal)
	B(cx - 0.2, cy - 0.2, cz - 0.5, 0.4, 0.4, 0.15, METAL, M.Metal)
	par(2.3, 2.4, -11.1, 0.7, 1.2, 0.5, OLIVA_ESC, M.Metal) -- galões nas quinas
	par(2.45, 3.6, -11.0, 0.4, 0.25, 0.3, PRETO, M.Metal) -- tampas dos galões
	B(-2.4, 2.5, -10.0, 0.9, 0.6, 0.6, hex("#4d5a2c"), M.Metal) -- caixa de munição no piso
	-- pá e picareta presas na lateral esquerda
	B(3.17, 2.9, -9.8, 0.08, 0.2, 4.0, MADEIRA, M.Wood); B(3.17, 2.75, -6.0, 0.08, 0.6, 0.7, METAL, M.Metal)
	B(3.17, 3.4, -9.4, 0.08, 0.15, 3.4, MADEIRA, M.Wood); B(3.17, 3.1, -9.65, 0.08, 0.8, 0.3, METAL, M.Metal)
	-- para-lamas traseiros
	par(2.6, 3.45, -8.45, 0.9, 0.25, 3.3, OLIVA_ESC, M.Metal)
	par(3.3, 2.6, -8.45, 0.2, 0.9, 3.3, OLIVA_ESC, M.Metal)
	par(3.3, 2.45, -8.45, 0.22, 0.3, 3.3, LAMA, M.Sand)
	-- lanternas, para-choque traseiro, placa sem número e antena
	par(2.3, 2.6, -10.45, 0.5, 0.4, 0.08, hex("#c23a2e"), M.Neon)
	B(-3.0, 1.5, -10.8, 6.0, 0.6, 0.4, OLIVA_ESC, M.Metal)
	B(-0.8, 1.55, -10.85, 1.6, 0.5, 0.06, hex("#d8d4c4"))
	B(2.9, 4.3, -10.3, 0.12, 6.5, 0.12, PRETO, M.Metal) -- antena (chicote)
	B(2.85, 4.2, -10.35, 0.25, 0.3, 0.25, hex("#2e2f2c"), M.Metal)
	-- lama espirrada embaixo da lataria
	for _, z in { 6.8, 1.0, -3.6, -9.6 } do par(3.12, 1.9, z, 0.1, 0.5, 1.2, LAMA, M.Sand) end

	-- paredes que colidem (invisíveis no jogo: o enfeite já mostra), para ficar em pé na carroceria sem cair
	local S: { Caixa } = {}
	local function sol(x: number, y: number, z: number, sx: number, sy: number, sz: number)
		table.insert(S, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = OLIVA })
	end
	sol(2.85, 2.5, -10.4, 0.3, 2.0, 9.8); sol(-3.15, 2.5, -10.4, 0.3, 2.0, 9.8) -- laterais da carroceria
	sol(-2.85, 2.5, -10.4, 5.7, 2.0, 0.3) -- tampa
	sol(-2.85, 2.5, -0.6, 5.7, 1.7, 0.3) -- parede de trás da cabine
	sol(2.85, 2.5, -0.3, 0.3, 1.7, 3.7); sol(-3.15, 2.5, -0.3, 0.3, 1.7, 3.7) -- laterais da cabine
	sol(-2.8, 2.5, 3.4, 5.6, 1.9, 4.2) -- capô

	local rodas = { FE = roda(1), FD = roda(-1), TE = roda(1), TD = roda(-1) }
	local bancos: { Banco } = {
		{ pos = Vector3.new(1.4, 3.1, 1.1), olha = Vector3.zAxis, motorista = true },
		{ pos = Vector3.new(-1.4, 3.1, 1.1), olha = Vector3.zAxis, motorista = false },
		-- carroceria: dois de cada lado, olhando para o meio
		{ pos = Vector3.new(2.05, 3.3, -2.1), olha = -Vector3.xAxis, motorista = false },
		{ pos = Vector3.new(2.05, 3.3, -4.3), olha = -Vector3.xAxis, motorista = false },
		{ pos = Vector3.new(-2.05, 3.3, -2.1), olha = Vector3.xAxis, motorista = false },
		{ pos = Vector3.new(-2.05, 3.3, -4.3), olha = Vector3.xAxis, motorista = false },
	}
	return { corpo = C, solidos = S, rodas = rodas, volante = W, bancos = bancos }
end

return ViaturaModelo
