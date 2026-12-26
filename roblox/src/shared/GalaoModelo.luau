--!strict
-- Galão de gasolina de metal (camburão) em blocos: pixels de 0,1 stud, base no chão no meio, frente = +Z.
-- Cheio: vermelho vivo, tampa amarela fechada, lacre e a gota na frente. Vazio: vermelho gasto, tampa aberta pendurada, amassado e ferrugem.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local GalaoModelo = {}

local hex, M = Color3.fromHex, Enum.Material
local AMARELO, PRETO, FERRO, CROMO, BRANCO, FERRUGEM = hex("#d8a62a"), hex("#1c1d1f"), hex("#3a3d41"), hex("#b4babf"), hex("#e2ddcf"), hex("#7a4526")

-- onde nascem no mapa, no sistema de cada lugar (o posto está em AvenidaModelo.GALOES)
GalaoModelo.FABRICA = { Vector3.new(18.5, 0.12, 21), Vector3.new(-34, 0.12, 100) }
GalaoModelo.FERRO_VELHO = { Vector3.new(29, 0.16, 21.5), Vector3.new(-34, 0.1, 48.8), Vector3.new(8, 0.1, 58) }
GalaoModelo.QUARTEL = { Vector3.new(59, 0.14, 94.5), Vector3.new(79, 0.14, 89.5), Vector3.new(50, 0.1, 104) }

function GalaoModelo.montar(cheio: boolean): { Caixa }
	local L: { Caixa } = {}
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or M.Metal })
	end
	local COR = if cheio then hex("#b0302a") else hex("#8a4a40")
	local ESC, CLARO = COR:Lerp(PRETO, 0.35), COR:Lerp(BRANCO, 0.22)
	-- corpo com os cantos chanfrados, ombro inclinado em degraus e a solda no meio
	B(-6.4, 0.5, -2.6, 12.8, 13, 5.2, COR); B(-5.9, 0, -2.2, 11.8, 0.5, 4.4, ESC); B(-6.9, 1.2, -2, 0.5, 11.6, 4, ESC); B(6.4, 1.2, -2, 0.5, 11.6, 4, ESC)
	B(-6, 13.5, -2.4, 10.6, 0.8, 4.8, COR); B(-5.6, 14.3, -2, 8.4, 0.6, 4, COR); B(-7.1, 0.3, -0.25, 14.2, 13.6, 0.5, CLARO); B(-6.1, 13.9, -0.25, 9.6, 1.2, 0.5, CLARO)
	-- chapa estampada dos dois lados: quadro e X
	for _, l in { -1, 1 } do
		local function P(x: number, y: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?) B(x, y, if l > 0 then 2.6 else -2.6 - sz, sx, sy, sz, c, mat) end
		P(-5.4, 1.6, 10.8, 0.5, 0.25, ESC); P(-5.4, 12, 10.8, 0.5, 0.25, CLARO); P(-5.4, 2.1, 0.5, 9.9, 0.25, ESC); P(4.9, 2.1, 0.5, 9.9, 0.25, ESC)
		for k = 0, 7 do
			P(-4.6 + k * 1.15, 2.5 + k * 1.15, 1.2, 1.2, 0.3, ESC)
			if k < 3 or k > 4 then P(3.4 - k * 1.15, 2.5 + k * 1.15, 1.2, 1.2, 0.3, ESC) end
		end
		-- rótulo: gota no quadrado amarelo
		P(-2.1, 4.9, 4.2, 4.4, 0.42, if cheio then AMARELO else hex("#a08648"), M.SmoothPlastic)
		P(-1.1, 5.5, 2.2, 1.6, 0.52, PRETO, M.SmoothPlastic); P(-0.7, 7.1, 1.4, 0.8, 0.52, PRETO, M.SmoothPlastic); P(-0.3, 7.9, 0.6, 0.7, 0.52, PRETO, M.SmoothPlastic); P(-0.8, 5.9, 0.5, 0.9, 0.6, BRANCO, M.SmoothPlastic)
	end
	-- três alças
	for _, z in { -1.7, -0.35, 1 } do B(-4.8, 14.9, z, 0.7, 1.7, 0.7, ESC); B(1, 14.9, z, 0.7, 1.7, 0.7, ESC); B(-4.8, 16.6, z, 6.5, 0.7, 0.7, if z == -0.35 then CLARO else ESC) end
	-- gargalo, trava e tampa
	B(3.3, 13.5, -1.4, 2.8, 1.7, 2.8, ESC); B(3.6, 15.2, -1.1, 2.2, 0.7, 2.2, CROMO)
	if cheio then
		B(3.2, 15.9, -1.5, 3, 0.9, 3, AMARELO); B(3.7, 16.8, -0.4, 2, 0.4, 0.8, FERRO); B(6.1, 13.8, -0.4, 0.4, 2.8, 0.8, FERRO); B(5.9, 14.6, 0.4, 0.5, 1.1, 0.3, BRANCO, M.SmoothPlastic)
	else
		B(3.8, 15.5, -0.9, 1.8, 0.45, 1.8, PRETO); B(6.1, 14, -0.4, 0.4, 1.6, 0.8, FERRO); B(6.4, 11.6, -1.4, 0.8, 2.6, 2.8, AMARELO:Lerp(PRETO, 0.25)) -- tampa caída de lado
		B(-6.5, 0.9, 1, 3.4, 2.2, 1.68, FERRUGEM, M.CorrodedMetal); B(2.8, 9.6, -2.72, 2.6, 3, 1, FERRUGEM, M.CorrodedMetal); B(-5, 13.2, 0.9, 2.2, 0.5, 1.58, FERRUGEM, M.CorrodedMetal)
	end
	return L
end

return GalaoModelo
