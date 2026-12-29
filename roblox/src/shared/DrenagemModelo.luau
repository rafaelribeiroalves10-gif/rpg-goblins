--!strict
-- As BOCAS DE LOBO das ruas do mapa da escola: o rasgo no meio-fio, a laje em cima e a grelha no asfalto. São sempre duas, uma
-- de frente para a outra, e os ratos atravessam a rua de uma para a outra (Controllers/RatosMundo).
-- Os bueiros de verdade, com tampa que abre e escada, são os do EsgotoModelo.
local EsgotoModelo = require(script.Parent.EsgotoModelo)
local RuasModelo = require(script.Parent.RuasModelo)
local TexturasRegra = require(script.Parent.TexturasRegra)
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa
export type Trecho = { nome: string, giro: number, solido: { Caixa }, visual: { Caixa }, loot: { Vector3 } }

local DrenagemModelo = {}

local hex, M = Color3.fromHex, Enum.Material
local FERRO = hex("#4a4d52") -- canos
local LOBO = TexturasRegra.LOBO
local COS = math.cos(math.pi / 6)
local MEIA_MENOR = 6 -- meio asfalto da rua menor (TravessasModelo)
-- a que distância do centro nas ruas grandes: longe dos bueiros, hidrantes e esquinas
local GRANDES = { 182, 240, 275, 332, 372, 440, 480, 522 }
-- nas ruas menores, ao longo delas: longe das lombadas e da saída do beco
local MENORES = { { -62, -18, 56 }, { -235, -180, -122, -66, -28, 36, 96, 124, 180, 235 } }
local ESGOTO = { 170, 215, 250, 320, 365, 450, 495 } -- onde começa cada corrida de rato na galeria (24 studs)

local function girar(giro: number, p: Vector3): Vector3 return CFrame.Angles(0, giro, 0) * p end

function DrenagemModelo.montar(): { Trecho }
	local lista: { Trecho } = {}
	for i = 1, 6 do
		local g, fatia = RuasModelo.giro(i), RuasModelo.giro(i) + math.pi / 6
		local A: Trecho = { nome = `BOCAS DE LOBO {i}`, giro = g, solido = {}, visual = {}, loot = {} }
		local B: Trecho = { nome = `BOCAS DE LOBO MENORES {i}`, giro = fatia, solido = {}, visual = {}, loot = {} }
		-- (a, b): a ao longo da rua, b para dentro da calçada a partir do meio-fio; emZ = a rua corre em z
		local function boca(t: Trecho, emZ: boolean, meio: number, borda: number, l: number, piso: number, alto: number)
			local function P(a: number, b: number, y: number, la: number, lb: number, ly: number, c: Color3, m: Enum.Material?)
				local b0 = if l > 0 then borda + b else borda - b - lb
				table.insert(t.visual, if emZ then { o = Vector3.new(b0, y, meio + a), s = Vector3.new(lb, ly, la), c = c, mat = m } else { o = Vector3.new(meio + a, y, b0), s = Vector3.new(la, ly, lb), c = c, mat = m })
			end
			P(-2.2, -0.06, piso, 4.4, 1.7, alto - piso + 0.08, LOBO.laje, M.Concrete) -- a laje
			P(-1.6, -0.1, piso, 3.2, 0.3, alto - piso - 0.06, LOBO.fundo, M.Brick) -- o rasgo
			P(-1.6, -1.3, piso, 3.2, 1.2, 0.02, LOBO.fundo, M.Brick); for k = 0, 4 do P(-1.55 + k * 0.74, -1.3, piso, 0.16, 1.2, 0.05, LOBO.ferro, M.Metal) end -- a grelha
			P(-2.6, -0.9, piso, 0.9, 0.8, 0.03, LOBO.lodo, M.Ground)
		end
		for _, z in GRANDES do for _, l in { -1, 1 } do boca(A, true, z, l * RuasModelo.MEIA, l, 0.1, 0.45) end end
		for q, xs in MENORES do
			local R = RuasModelo.TRAVESSAS[q] * COS
			for _, x in xs do for _, l in { -1, 1 } do boca(B, false, x, R + l * MEIA_MENOR, l, 0.06, 0.4) end end
		end
		-- na galeria do esgoto: canos na parede, de onde o rato sai e onde some
		for k, z in ESGOTO do
			local l = if k % 2 == 0 then 1 else -1
			for _, zz in { z, z + 24 } do
				local x = l * EsgotoModelo.MEIA
				table.insert(A.visual, { o = Vector3.new(if l > 0 then x - 0.2 else x - 0.1, EsgotoModelo.PISO, zz - 0.7), s = Vector3.new(0.3, 1.3, 1.4), c = FERRO, mat = M.Metal })
				table.insert(A.visual, { o = Vector3.new(if l > 0 then x - 0.25 else x - 0.05, EsgotoModelo.PISO, zz - 0.45), s = Vector3.new(0.3, 0.95, 0.9), c = LOBO.fundo, mat = M.Brick })
			end
		end
		table.insert(lista, A); table.insert(lista, B)
	end
	return lista
end

-- por onde os ratos correm: cada rota é uma lista de pontos no mapa, de um buraco ao outro
function DrenagemModelo.rotas(): { { Vector3 } }
	local L: { { Vector3 } } = {}
	for i = 1, 6 do
		local g = RuasModelo.giro(i)
		for _, z in GRANDES do table.insert(L, { girar(g, Vector3.new(-RuasModelo.MEIA - 0.3, 0.1, z)), girar(g, Vector3.new(RuasModelo.MEIA + 0.3, 0.1, z)) }) end
		for q, xs in MENORES do
			local R = RuasModelo.TRAVESSAS[q] * COS
			for _, x in xs do table.insert(L, { girar(g + math.pi / 6, Vector3.new(x, 0.06, R - MEIA_MENOR - 0.3)), girar(g + math.pi / 6, Vector3.new(x, 0.06, R + MEIA_MENOR + 0.3)) }) end
		end
		for k, z in ESGOTO do
			local l, y = if k % 2 == 0 then 1 else -1, EsgotoModelo.PISO
			local x = l * (EsgotoModelo.MEIA - 0.2)
			table.insert(L, { girar(g, Vector3.new(x, y, z)), girar(g, Vector3.new(x - l * 1.6, y, z + 2)), girar(g, Vector3.new(x - l * 1.6, y, z + 22)), girar(g, Vector3.new(x, y, z + 24)) })
		end
	end
	return L
end

return DrenagemModelo
