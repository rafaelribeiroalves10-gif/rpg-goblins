--!strict
-- Metralhadora 7,62 de reparo para a viatura 4x4, em blocos (sem marca): anel giratório sobre a carroceria, berço
-- com escudo de aço, arma de cano longo com quebra-chama, alça de transporte, manoplas duplas com gatilho borboleta
-- atrás, caixa de munição do lado esquerdo e a fita de cartuchos entrando pela bandeja.
-- Medidas em studs, no sistema do modelo da viatura (frente = +Z, +X = esquerda). Partes (cada uma mexe sozinha):
--   base:  anel e colunas, presos na carroceria (origem = CENTRO, o meio do anel);
--   giro:  berço e escudo, giram em volta do anel (origem = CENTRO, gira em Y);
--   arma:  a metralhadora, sobe e desce no munhão (origem = PIVO, relativo ao giro; gira em X);
--   tampa: tampa da bandeja, abre na recarga (origem = DOBRADICA, relativo à arma);
--   cinto: a fita com 5 cartuchos aparecendo, que anda a cada tiro (origem = arma).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa
export type Partes = { base: { Caixa }, giro: { Caixa }, arma: { Caixa }, tampa: { Caixa }, cinto: { Caixa } }

local MetralhadoraModelo = {}

local hex = Color3.fromHex
local M = Enum.Material

MetralhadoraModelo.CENTRO = Vector3.new(0, 2.5 + 3.4, -8.0) -- meio do anel (piso da carroceria = 2,5)
MetralhadoraModelo.ATIRADOR = Vector3.new(0, 2.5 + 1.4, -8.0) -- assento invisível: o atirador fica EM PÉ no meio do anel
MetralhadoraModelo.PIVO = Vector3.new(0, 0.65, 2.1) -- munhão (onde a arma sobe e desce), no giro
MetralhadoraModelo.DOBRADICA = Vector3.new(0, 0.25, 0.2) -- da tampa, na arma
MetralhadoraModelo.CANO = Vector3.new(0, 0.06, 3.8) -- boca do quebra-chama, na arma
MetralhadoraModelo.JANELA = Vector3.new(0, -0.26, -0.2) -- as cápsulas caem por baixo
MetralhadoraModelo.ELOS = Vector3.new(-0.24, -0.02, -0.25) -- os elos da fita saem pela direita
MetralhadoraModelo.MAO_D = Vector3.new(-0.3, -0.15, -1.22) -- manoplas (na arma)
MetralhadoraModelo.MAO_E = Vector3.new(0.3, -0.15, -1.22)
MetralhadoraModelo.PASSO_FITA = 0.1 -- quanto a fita anda por tiro
MetralhadoraModelo.PITCH = { -0.26, 0.6 } -- quanto abaixa e levanta (rad)

local ACO, ACO_ESC, ACO_CLARO = hex("#2a2c2a"), hex("#1c1d1c"), hex("#4a4d50")
local OLIVA, OLIVA_ESC = hex("#566038"), hex("#3e4628")
local LATAO, COBRE = hex("#c9a23a"), hex("#b0703a")

local function lista(): ({ Caixa }, (number, number, number, number, number, number, Color3, Enum.Material?) -> ())
	local L: { Caixa } = {}
	return L, function(x, y, z, sx, sy, sz, c, mat)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or M.Metal })
	end
end

function MetralhadoraModelo.montar(): Partes
	-- ===== base: anel quadrado chanfrado sobre 4 colunas =====
	local base, B = lista()
	local y0 = -3.4 -- piso da carroceria, a partir do meio do anel
	B(-1.3, -0.15, 1.3, 2.6, 0.3, 0.3, OLIVA_ESC); B(-1.3, -0.15, -1.6, 2.6, 0.3, 0.3, OLIVA_ESC) -- frente e trás
	B(1.3, -0.15, -1.3, 0.3, 0.3, 2.6, OLIVA_ESC); B(-1.6, -0.15, -1.3, 0.3, 0.3, 2.6, OLIVA_ESC) -- lados
	for _, sx in { 1, -1 } do
		for _, sz in { 1, -1 } do
			B(sx * 1.15 - 0.2, -0.15, sz * 1.15 - 0.2, 0.4, 0.3, 0.4, OLIVA_ESC) -- quinas
			B(sx * 1.1 - 0.13, y0, sz * 1.1 - 0.13, 0.26, 3.25, 0.26, OLIVA) -- colunas
			B(sx * 1.1 - 0.35, y0, sz * 1.1 - 0.35, 0.7, 0.1, 0.7, ACO_ESC) -- sapata parafusada no piso
			B(sx * 1.1 - 0.18, y0 + 1.6, sz * 1.1 - 0.18, 0.36, 0.12, 0.36, OLIVA_ESC) -- reforço
		end
	end
	B(-1.25, 0.15, 1.35, 2.5, 0.05, 0.2, ACO_CLARO); B(-1.25, 0.15, -1.55, 2.5, 0.05, 0.2, ACO_CLARO) -- trilho gasto
	B(1.35, 0.15, -1.25, 0.2, 0.05, 2.5, ACO_CLARO); B(-1.55, 0.15, -1.25, 0.2, 0.05, 2.5, ACO_CLARO)

	-- ===== giro: carrinho no anel, braço para a frente, forquilha e escudo =====
	local giro, G = lista()
	G(-0.5, 0.15, 1.2, 1.0, 0.25, 0.6, OLIVA_ESC) -- carrinho que corre no anel
	G(-0.5, -0.25, 1.25, 1.0, 0.15, 0.5, ACO_ESC) -- trava por baixo
	G(-0.2, 0.3, 1.5, 0.4, 0.2, 0.75, OLIVA) -- braço até o munhão
	G(0.18, 0.3, 1.95, 0.12, 0.55, 0.3, OLIVA); G(-0.3, 0.3, 1.95, 0.12, 0.55, 0.3, OLIVA) -- forquilha
	G(-0.5, 0.42, 1.2, 0.25, 0.25, 0.25, ACO_CLARO) -- trava do giro
	-- escudo de aço com a fresta da arma (de baixo, de cima, dos lados) e as quinas cortadas
	local zE = 2.55
	G(-1.1, -0.1, zE, 2.2, 0.55, 0.12, OLIVA)
	G(-1.1, 1.0, zE, 2.2, 0.55, 0.12, OLIVA)
	G(0.28, 0.45, zE, 0.82, 0.55, 0.12, OLIVA); G(-1.1, 0.45, zE, 0.82, 0.55, 0.12, OLIVA)
	G(-0.9, 1.55, zE, 1.8, 0.2, 0.12, OLIVA)
	G(-1.12, -0.12, zE + 0.12, 2.24, 0.08, 0.06, OLIVA_ESC); G(-1.12, 1.5, zE + 0.12, 2.24, 0.08, 0.06, OLIVA_ESC) -- dobras
	G(0.3, 0.2, zE + 0.13, 0.5, 0.06, 0.03, ACO_CLARO); G(-0.7, 1.2, zE + 0.13, 0.35, 0.05, 0.03, ACO_CLARO) -- riscos de bala
	G(-0.75, 0.05, zE + 0.13, 0.08, 0.08, 0.03, ACO_ESC); G(0.6, 1.3, zE + 0.13, 0.1, 0.1, 0.03, ACO_ESC) -- amassados
	G(-0.5, 0.1, zE - 0.4, 0.15, 0.15, 0.4, ACO_ESC); G(0.35, 0.1, zE - 0.4, 0.15, 0.15, 0.4, ACO_ESC) -- suportes

	-- ===== arma (origem no munhão; cano para +Z) =====
	local arma, A = lista()
	A(-0.2, -0.2, -0.95, 0.4, 0.45, 1.55, ACO) -- caixa da culatra
	A(-0.21, -0.05, -0.9, 0.42, 0.06, 1.4, ACO_ESC) -- friso
	A(-0.15, -0.35, -0.15, 0.3, 0.15, 0.4, ACO_ESC) -- encaixe do munhão
	A(-0.08, -0.02, 0.6, 0.16, 0.16, 2.85, ACO_ESC) -- cano
	for k = 0, 4 do A(-0.1, -0.04, 0.7 + k * 0.28, 0.2, 0.2, 0.08, ACO) end -- aletas de resfriamento
	A(-0.06, -0.17, 0.6, 0.12, 0.1, 1.9, ACO) -- cilindro de gás embaixo
	A(-0.07, -0.19, 2.45, 0.14, 0.14, 0.18, ACO_ESC) -- regulador
	A(-0.12, -0.08, 3.45, 0.24, 0.28, 0.35, ACO) -- quebra-chama
	A(-0.13, 0.0, 3.5, 0.26, 0.04, 0.2, ACO_ESC); A(-0.13, 0.08, 3.5, 0.26, 0.04, 0.2, ACO_ESC) -- fendas
	A(-0.03, 0.14, 3.15, 0.06, 0.2, 0.06, ACO_ESC) -- massa de mira
	A(-0.07, 0.25, -0.55, 0.14, 0.2, 0.16, ACO_ESC) -- alça de mira
	A(-0.04, 0.14, 1.0, 0.08, 0.38, 0.08, ACO_ESC); A(-0.04, 0.14, 1.55, 0.08, 0.38, 0.08, ACO_ESC) -- alça de transporte
	A(-0.07, 0.48, 0.92, 0.14, 0.12, 0.75, hex("#4a3527"), M.Wood)
	-- manoplas duplas e gatilho borboleta atrás da culatra
	A(-0.38, -0.42, -1.25, 0.76, 0.09, 0.32, ACO_ESC); A(-0.38, 0.04, -1.25, 0.76, 0.09, 0.32, ACO_ESC)
	A(0.22, -0.4, -1.3, 0.16, 0.48, 0.16, hex("#3a2a1e"), M.Wood); A(-0.38, -0.4, -1.3, 0.16, 0.48, 0.16, hex("#3a2a1e"), M.Wood)
	A(-0.14, -0.14, -1.24, 0.28, 0.14, 0.05, ACO_CLARO) -- gatilho borboleta
	A(-0.06, -0.35, -1.0, 0.12, 0.3, 0.08, ACO_ESC) -- placa de trás
	-- caixa de munição verde no lado esquerdo (com a faixa amarela pintada)
	A(0.22, -0.8, -0.6, 0.6, 0.8, 0.95, OLIVA)
	A(0.21, -0.02, -0.62, 0.62, 0.08, 0.99, OLIVA_ESC) -- tampa
	A(0.82, -0.5, -0.3, 0.03, 0.15, 0.4, hex("#d6b23a")) -- faixa amarela
	A(0.82, -0.25, -0.5, 0.05, 0.12, 0.12, ACO_ESC) -- trinco
	A(0.4, 0.06, -0.3, 0.25, 0.06, 0.35, ACO_ESC) -- alça da caixa
	A(0.2, 0.0, -0.4, 0.04, 0.22, 0.5, ACO) -- bandeja de alimentação
	A(-0.22, -0.12, -0.45, 0.04, 0.2, 0.45, ACO_ESC) -- saída dos elos (direita)

	-- ===== tampa da bandeja (origem na dobradiça, na frente) =====
	local tampa, T = lista()
	T(-0.21, 0, -1.08, 0.42, 0.1, 1.08, ACO)
	T(-0.22, 0.02, -1.15, 0.44, 0.07, 0.12, ACO_ESC) -- trinco
	T(-0.06, 0.1, -0.7, 0.12, 0.04, 0.5, ACO_ESC) -- nervura

	-- ===== fita: 5 cartuchos com elos indo da caixa para a bandeja =====
	local cinto, C = lista()
	for k = 0, 4 do
		local x = 0.22 + k * MetralhadoraModelo.PASSO_FITA
		C(x - 0.035, 0.0, -0.4, 0.07, 0.07, 0.28, LATAO) -- cápsula
		C(x - 0.025, 0.01, -0.12, 0.05, 0.05, 0.08, COBRE) -- projétil
		C(x - 0.05, -0.015, -0.32, 0.1, 0.1, 0.05, ACO_ESC) -- elo
		C(x - 0.05, -0.015, -0.18, 0.1, 0.1, 0.05, ACO_ESC)
	end
	return { base = base, giro = giro, arma = arma, tampa = tampa, cinto = cinto }
end

-- a metralhadora solta (item no chão): arma + tampa + fita, apoiada na caixa de munição e nas manoplas
function MetralhadoraModelo.noChao(): { Caixa }
	local P = MetralhadoraModelo.montar()
	local L: { Caixa } = {}
	local D = MetralhadoraModelo.DOBRADICA
	local function por(l: { Caixa }, desloc: Vector3)
		for _, c in l do table.insert(L, { o = c.o + desloc + Vector3.new(0, 0.82, 0), s = c.s, c = c.c, mat = c.mat }) end
	end
	por(P.arma, Vector3.zero); por(P.tampa, D); por(P.cinto, Vector3.zero)
	return L
end

return MetralhadoraModelo
