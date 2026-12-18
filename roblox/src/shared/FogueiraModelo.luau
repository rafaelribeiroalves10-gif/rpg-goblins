--!strict
-- Fogueira em blocos (pixels de ESCALA = 0,18 stud: uns 3,2 studs de pedra a pedra; origem no chão, no meio): anel de pedras, toras cruzadas em pirâmide,
-- cinza e brasas no meio. As chamas, as fagulhas e a fumaça são do cliente (Controllers/Fogueiras), que liga e
-- apaga pelo atributo "Fogo" (0..1). Também os itens: lenha (material) e o kit de fogueira (lenha amarrada com pano).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local FogueiraModelo = {}

FogueiraModelo.ESCALA = 0.18

local hex = Color3.fromHex
local M = Enum.Material

-- chamas (para o cliente): altura, largura, cor, deslocamento x/z em studs, a partir do meio da fogueira.
-- Cada chama é desenhada em 3 andares que afinam para cima: embaixo mais clara (quase branca), em cima mais vermelha.
export type Chama = { a: number, l: number, c: Color3, x: number, z: number }
FogueiraModelo.CHAMAS = {
	{ a = 2.88, l = 1.05, c = hex("#ff8a2a"), x = 0, z = 0 },
	{ a = 2.16, l = 0.82, c = hex("#ffb83a"), x = 0.45, z = 0.27 },
	{ a = 1.98, l = 0.7, c = hex("#ff6a1a"), x = -0.45, z = -0.18 },
	{ a = 1.62, l = 0.59, c = hex("#ffd86a"), x = 0.09, z = -0.45 },
	{ a = 1.44, l = 0.53, c = hex("#ff7a22"), x = -0.18, z = 0.54 },
	{ a = 1.08, l = 0.41, c = hex("#fff0a0"), x = 0, z = 0 },
} :: { Chama }

function FogueiraModelo.montar(): { Caixa }
	local L: { Caixa } = {}
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	-- terra queimada e cinza
	B(-9, 0, -9, 18, 0.2, 18, hex("#2e2722"), M.Ground)
	B(-6, 0.2, -6, 12, 0.3, 12, hex("#5a5550"), M.Sand)
	-- anel de pedras (10 pedras de tamanhos diferentes)
	local cores = { hex("#7d7a72"), hex("#6a675f"), hex("#8d8a82"), hex("#5f5c55") }
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		local r = 7.2
		local t = 2.2 + (k % 3) * 0.6
		local h = 1.6 + (k % 2) * 0.8
		B(math.cos(a) * r - t / 2, 0, math.sin(a) * r - t / 2, t, h, t, cores[k % 4 + 1], M.Slate)
		B(math.cos(a) * r - t / 2 + 0.2, h, math.sin(a) * r - t / 2 + 0.2, t - 0.4, 0.4, t - 0.4, hex("#3a3632"), M.Slate) -- fuligem
	end
	-- toras em pirâmide (cruzadas)
	local tora, toraEsc, cerne = hex("#6b4a2e"), hex("#4a3220"), hex("#c9a46a")
	B(-5, 0.5, -0.8, 10, 1.6, 1.6, tora, M.Wood); B(-0.8, 0.5, -5, 1.6, 1.6, 10, toraEsc, M.Wood)
	B(-5.05, 0.5, -0.7, 0.1, 1.4, 1.4, cerne, M.Wood); B(4.95, 0.5, -0.7, 0.1, 1.4, 1.4, cerne, M.Wood)
	B(-3.5, 2.1, -3.5, 1.4, 1.4, 7, tora, M.Wood); B(2.1, 2.1, -3.5, 1.4, 1.4, 7, toraEsc, M.Wood)
	B(-3.5, 3.5, -0.7, 7, 1.2, 1.4, tora, M.Wood)
	B(-0.6, 4.7, -0.6, 1.2, 2.4, 1.2, toraEsc, M.Wood) -- graveto em pé no meio
	-- brasas e carvão no meio
	for _, p in { { -2, -1.5 }, { 1.2, 1.6 }, { 2.4, -2.2 }, { -1.4, 2.4 }, { 0.2, -0.2 } } do
		B(p[1], 0.5, p[2], 1.2, 0.5, 1.2, hex("#d2501e"), M.Neon)
	end
	B(-3, 0.5, 2, 1.8, 0.4, 1.2, hex("#1e1a16"), M.Slate); B(1.8, 0.5, -3.2, 1.4, 0.4, 1.6, hex("#1e1a16"), M.Slate)
	return L
end

-- ===================== itens =====================
function FogueiraModelo.lenhaNoChao(): { Caixa }
	local L: { Caixa } = {}
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or M.Wood })
	end
	-- três toras empilhadas
	B(-4, 0, -1.6, 8, 1.4, 1.4, hex("#6b4a2e")); B(-4, 0, 0.2, 8, 1.4, 1.4, hex("#5e4128"))
	B(-3.6, 1.4, -0.7, 7.2, 1.3, 1.3, hex("#74512f"))
	for _, z in { -1.5, 0.3 } do B(-4.05, 0.1, z, 0.1, 1.2, 1.2, hex("#c9a46a")); B(3.95, 0.1, z, 0.1, 1.2, 1.2, hex("#c9a46a")) end
	B(-3.65, 1.5, -0.6, 0.1, 1.1, 1.1, hex("#c9a46a"))
	B(-1, 0.6, -1.65, 1.6, 0.3, 0.1, hex("#3e2a1a")) -- casca
	return L
end

function FogueiraModelo.kitNoChao(): { Caixa }
	local L = FogueiraModelo.lenhaNoChao()
	-- amarrado com um pano vermelho e umas pedras do lado
	table.insert(L, { o = Vector3.new(-1.2, -0.05, -1.75), s = Vector3.new(0.6, 2.9, 3.4), c = hex("#a3473a"), mat = M.Fabric })
	table.insert(L, { o = Vector3.new(1.4, -0.05, -1.75), s = Vector3.new(0.6, 2.9, 3.4), c = hex("#a3473a"), mat = M.Fabric })
	for k = 0, 2 do
		table.insert(L, { o = Vector3.new(-3 + k * 2.4, 0, 2.2), s = Vector3.new(1.4, 1, 1.2), c = hex("#7d7a72"), mat = M.Slate })
	end
	return L
end

FogueiraModelo.ICONE_LENHA = {
	{ 1, 9, 14, 3, hex("#6b4a2e") }, { 1, 12, 14, 3, hex("#5e4128") }, { 2, 6, 12, 3, hex("#74512f") },
	{ 1, 9, 1, 3, hex("#c9a46a") }, { 14, 12, 1, 3, hex("#c9a46a") }, { 2, 6, 1, 3, hex("#c9a46a") },
} :: { { number | Color3 } }

FogueiraModelo.ICONE_KIT = {
	{ 2, 10, 12, 3, hex("#6b4a2e") }, { 4, 7, 8, 3, hex("#5e4128") }, { 6, 5, 4, 2, hex("#74512f") },
	{ 7, 1, 2, 4, hex("#ff8a2a") }, { 6, 3, 1, 2, hex("#ffb83a") }, { 9, 3, 1, 2, hex("#ffb83a") },
	{ 1, 13, 3, 2, hex("#7d7a72") }, { 12, 13, 3, 2, hex("#7d7a72") }, { 6, 13, 4, 2, hex("#6a675f") },
} :: { { number | Color3 } }

return FogueiraModelo
