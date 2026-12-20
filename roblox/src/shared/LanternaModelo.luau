--!strict
-- Lanterna de mão em blocos (item), sem marca: tubo de alumínio escuro de seção octogonal, cabeça mais larga com
-- coroa serrilhada, lente com refletor e LED, anéis de borracha na pegada, botão de borracha vermelho em cima com
-- duas orelhas de proteção, tampa de trás com argola e cordão de paracord verde pendurado. Fim do mundo: tinta
-- descascada mostrando o alumínio, remendo de fita isolante e etiqueta de fita prateada.
-- Pixels, frente = +Z (para onde a luz vai), eixo do tubo no eixo Z (x = y = 0); "cima" = +Y (onde fica o botão).
-- ESCALA = 0,05 stud por px: corpo + cabeça ~18,6 px = 0,93 stud de comprimento (1,03 com o cordão encolhido),
-- cabeça de 5,6 px = 0,28 stud de diâmetro, tubo de 4 px = 0,2 stud (cabe na mão do R6, que tem 1 stud de largura).
-- Partes: corpo, lente (separada: dá para trocar por Neon quando acender), botao (afunda ao clicar) e cordao.
-- Pontos: LUZ = meio da lente (onde vai o Attachment da SpotLight, apontando para DIRECAO_LUZ), PEGA = onde a mão
-- segura, BOTAO = em cima do botão (dedão), CENTRO = meio do volume (item solto no chão).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local LanternaModelo = {}

LanternaModelo.ESCALA = 0.05
LanternaModelo.LUZ = Vector3.new(0, 0, 17.1)
LanternaModelo.DIRECAO_LUZ = Vector3.new(0, 0, 1)
LanternaModelo.PEGA = Vector3.new(0, 0, 5.5)
LanternaModelo.BOTAO = Vector3.new(0, 2.4, 9.3)
LanternaModelo.CURSO_BOTAO = 0.25 -- px que o botão afunda
LanternaModelo.CENTRO = Vector3.new(0, 0, 7.5)

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local BORRACHA = Enum.Material.Rubber
local TECIDO = Enum.Material.Fabric

function LanternaModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, lente = {}, botao = {}, cordao = {} }
	local aluminio, aluminioEsc, gasto = hex("#2b2d30"), hex("#1b1c1e"), hex("#8d9198")
	local borracha, paracord = hex("#1e1e1f"), hex("#4d5a2c")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or METAL })
	end
	-- seção octogonal em três caixas (igual ao tambor do revólver): r = meia largura, de z0 a z0 + l
	local function oito(L: { Caixa }, r: number, z0: number, l: number, c: Color3, mat: Enum.Material?)
		B(L, -r, -r * 0.6, z0, 2 * r, r * 1.2, l, c, mat); B(L, -r * 0.6, -r, z0, r * 1.2, 2 * r, l, c, mat)
		B(L, -r * 0.85, -r * 0.85, z0, r * 1.7, r * 1.7, l, c, mat)
	end
	local C, Le, Bt, Co = P.corpo, P.lente, P.botao, P.cordao

	-- ===== corpo =====
	oito(C, 2.1, -1.5, 1.5, aluminioEsc) -- tampa de trás (rosqueada, mais grossa)
	oito(C, 2, 0, 11.5, aluminio) -- tubo
	oito(C, 2.4, 11, 1, aluminio) -- começo da cabeça (degrau)
	oito(C, 2.8, 12, 5, aluminio) -- cabeça
	for z = 2.5, 8.5, 1.5 do oito(C, 2.08, z, 0.6, borracha, BORRACHA) end -- anéis de borracha da pegada
	for _, p in { { -2.8, 1 }, { 2.3, 1 }, { -2.8, -1.5 }, { 2.3, -1.5 } } do -- coroa serrilhada da cabeça
		B(C, p[1], p[2], 16.9, 0.5, 0.5, 0.5, aluminioEsc)
	end
	B(C, -2.82, -0.3, 13.2, 0.06, 0.6, 3, aluminioEsc); B(C, 2.76, -0.3, 13.2, 0.06, 0.6, 3, aluminioEsc) -- aletas de calor
	B(C, -1.1, 1.95, 8.3, 0.4, 0.8, 2.2, aluminio); B(C, 0.7, 1.95, 8.3, 0.4, 0.8, 2.2, aluminio) -- orelhas do botão
	-- fim do mundo
	B(C, -2.12, -1.4, 0.6, 4.24, 2.8, 1.4, hex("#1c1c1e"), TECIDO) -- remendo de fita isolante na tampa
	B(C, 1.72, -0.9, 9.6, 0.32, 1.8, 1.3, hex("#8d8d88"), TECIDO) -- etiqueta de fita prateada (lado esquerdo)
	B(C, 1.86, -0.5, 10.1, 0.18, 0.5, 0.3, hex("#7a2a20"), TECIDO) -- marca de caneta na etiqueta
	B(C, -2.03, 0.4, 5.2, 0.05, 0.8, 1.2, gasto); B(C, -1.2, 2.02, 1, 1.5, 0.05, 0.9, gasto) -- tinta descascada
	B(C, 2.81, 0.6, 14.3, 0.05, 0.9, 1.4, gasto); B(C, -0.8, 2.82, 15.4, 1.3, 0.05, 1, gasto)
	B(C, -0.4, -0.4, -2.3, 0.8, 0.8, 0.8, aluminioEsc) -- argola da tampa (base)

	-- ===== lente: vidro, refletor e LED (a peça que acende) =====
	B(Le, -2.3, -2.3, 16.9, 4.6, 4.6, 0.12, hex("#c8ccd2")) -- refletor por trás do vidro
	B(Le, -1.9, -1.9, 17, 3.8, 3.8, 0.08, hex("#d9e4ea"), Enum.Material.Glass)
	B(Le, -0.5, -0.5, 17.02, 1, 1, 0.08, hex("#fff6d8"), Enum.Material.SmoothPlastic) -- LED

	-- ===== botão de borracha =====
	B(Bt, -0.7, 1.95, 8.5, 1.4, 0.45, 1.6, hex("#8a2a24"), BORRACHA)

	-- ===== cordão de paracord: sai da argola de trás e pendura em laço =====
	B(Co, -0.2, -0.2, -3.1, 0.4, 0.4, 0.9, paracord, TECIDO)
	B(Co, -0.2, -5.6, -3.4, 0.4, 5.6, 0.4, paracord, TECIDO); B(Co, -0.2, -5.6, -1.8, 0.4, 4.2, 0.4, paracord, TECIDO)
	B(Co, -0.2, -6, -3.4, 0.4, 0.4, 2, paracord, TECIDO) -- fundo do laço
	B(Co, -0.3, -2, -3.5, 0.6, 0.7, 0.6, hex("#2a2a2a")) -- trava de plástico do cordão
	return P
end

return LanternaModelo
