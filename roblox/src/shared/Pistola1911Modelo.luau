--!strict
-- Pistola .40 no estilo 1911 de serviço (como a usada pelas forças brasileiras), em blocos e sem marca.
-- Aço oxidado, cão aparente, rabo de castor, trava do polegar, retém do ferrolho, talas quadriculadas com parafusos.
-- Pixels, frente = +Z, mão no cabo (PEGA). Partes: corpo, ferrolho, carregador e cão.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local Pistola1911Modelo = {}

Pistola1911Modelo.PEGA = Vector3.new(0, -4.4, -0.4) -- no alto do cabo, que fica dentro da mão: o ferrolho passa rente por cima (os dedos: PegadaModelo)
Pistola1911Modelo.CANO = Vector3.new(0, 5.6, 14.95)
Pistola1911Modelo.CENTRO_CARREGADOR = Vector3.new(0, -3.2, -1.4)
Pistola1911Modelo.CURSO_FERROLHO = 5
Pistola1911Modelo.CAO = Vector3.new(0, 5.2, -3.6) -- pivô do cão

local hex = Color3.fromHex
local METAL = Enum.Material.Metal

function Pistola1911Modelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, ferrolho = {}, carregador = {}, cao = {} }
	local aco, acoClaro, acoEsc, gasto = hex("#2a2c31"), hex("#4b4f57"), hex("#141518"), hex("#6d727a")
	local tala, talaEsc = hex("#3a2418"), hex("#24150d") -- talas de madeira escura quadriculada
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or METAL })
	end
	local C, F, M, K = P.corpo, P.ferrolho, P.carregador, P.cao

	-- ===== armação =====
	B(C, -1.2, 2, -2.5, 2.4, 2, 15.5, aco) -- até a ponta (sem trilho, como a 1911)
	B(C, -0.4, -1.6, 1.6, 0.8, 0.5, 4, aco); B(C, -0.4, -1.6, 5.3, 0.8, 3.6, 0.5, aco) -- guarda-mato
	B(C, -0.35, -0.6, 2.3, 0.7, 1.8, 0.5, hex("#9a9ea5")) -- gatilho de alumínio
	B(C, -0.36, 0.2, 2.25, 0.72, 0.3, 0.06, acoEsc); B(C, -0.36, -0.3, 2.25, 0.72, 0.3, 0.06, acoEsc) -- furos do gatilho
	B(C, -1.15, -6.5, -3.2, 2.3, 8.5, 3.6, aco) -- cabo quase reto
	B(C, -1, -6.5, -3.7, 2, 5.5, 0.5, acoEsc) -- espelho de trás (quadriculado)
	for y = -6, -1.5, 0.9 do B(C, -1.02, y, -3.72, 2.04, 0.3, 0.05, aco) end
	B(C, -0.9, 1.2, -4.6, 1.8, 1.4, 1.6, aco) -- rabo de castor
	B(C, -0.9, -0.5, -3.9, 1.8, 1.8, 0.7, aco)
	-- talas do cabo com quadriculado e parafusos, dos dois lados
	for _, s in { -1, 1 } do
		local x = if s > 0 then 1.15 else -1.3
		B(C, x, -5.8, -2.9, 0.15, 6.8, 3, tala, Enum.Material.Wood)
		for y = -5.3, -0.4, 0.8 do
			for z = -2.5, -0.4, 0.8 do B(C, x + (if s > 0 then 0.13 else -0.02), y, z, 0.04, 0.35, 0.35, talaEsc, Enum.Material.Wood) end
		end
		B(C, x + (if s > 0 then 0.12 else -0.05), -5.4, -1.6, 0.08, 0.45, 0.45, gasto); B(C, x + (if s > 0 then 0.12 else -0.05), -1.1, -1.6, 0.08, 0.45, 0.45, gasto) -- parafusos
	end
	-- comandos do lado esquerdo (+X = esquerda de quem atira)
	B(C, 1.2, 3, -2.8, 0.25, 0.6, 2.2, acoEsc); B(C, 1.2, 3.6, -1, 0.25, 0.3, 0.8, acoEsc) -- trava do polegar
	B(C, 1.2, 3.6, 3.5, 0.22, 0.55, 2.5, acoEsc); B(C, 1.2, 3.3, 5.5, 0.25, 0.85, 0.6, acoEsc) -- retém do ferrolho
	B(C, 1.18, 0.6, 0.6, 0.15, 0.6, 0.6, acoEsc) -- retém do carregador
	B(C, 1.22, 2.2, 8, 0.04, 1, 1.5, hex("#7a3e1f"), Enum.Material.CorrodedMetal) -- ferrugem

	-- ===== ferrolho =====
	B(F, -1.3, 4, -3.5, 2.6, 3.2, 15, aco); B(F, -1.3, 4, 11.5, 2.6, 3.2, 3, aco) -- ponta à parte (só ela leva a fuligem)
	for i = 0, 5 do B(F, -1.35, 4.4, -3.1 + i * 0.5, 2.7, 2.5, 0.22, acoEsc) end -- serrilha de trás
	B(F, -1.35, 5.8, 4.5, 0.9, 1.45, 3.5, hex("#0d0d0e")) -- janela de ejeção (direita)
	B(F, -0.55, 5.6, 4.8, 0.5, 0.6, 2.9, hex("#b08a3a")) -- cano dourado aparecendo
	B(F, -0.9, 4.3, 14.5, 1.8, 2.4, 0.4, acoClaro) -- bucha do cano
	B(F, -0.4, 5.2, 14.9, 0.8, 0.8, 0.05, hex("#050505")) -- boca
	B(F, -0.25, 7.2, 13.3, 0.5, 0.7, 0.8, acoEsc) -- massa de mira
	B(F, -0.9, 7.2, -2.8, 1.8, 0.7, 1, acoEsc); B(F, -0.15, 7.35, -2.81, 0.3, 0.55, 0.06, hex("#050505")) -- alça com entalhe
	B(F, 1.32, 4.1, 0, 0.03, 0.25, 12, gasto); B(F, -1.33, 4.1, 2, 0.03, 0.25, 10, gasto) -- desgaste de coldre nas quinas
	B(F, -0.6, 7.21, 8, 1.2, 0.03, 0.6, gasto)

	-- ===== carregador (só a base aparece) =====
	B(M, -0.9, -6.4, -2.9, 1.8, 6.4, 3, hex("#2c2e33"))
	B(M, -0.5, 0, -2.4, 1, 0.3, 2.2, hex("#c9a23a"))
	B(M, -1, -7.1, -3.1, 2, 0.6, 3.4, acoEsc)

	-- ===== cão aparente =====
	B(K, -0.35, 5, -4.4, 0.7, 1.5, 0.9, acoClaro)
	B(K, -0.4, 6.4, -5.1, 0.8, 0.7, 1.1, acoClaro) -- espora
	B(K, -0.42, 5.7, -4.9, 0.84, 0.45, 0.45, hex("#0d0d0e")) -- furo da espora
	return P
end

return Pistola1911Modelo
