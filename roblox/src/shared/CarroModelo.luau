--!strict
-- Carros abandonados em blocos (1 unidade = 1 stud), no mesmo estilo dos prédios. Frente = +X, centro em x = 0 e
-- z = 0, chão em y = 0. Seis modelos:
--   seda (sedã de 4 portas), hatch (curto), picape (cabine + caçamba com tralha), kombi (alta, duas cores),
--   taxi (sedã branco com a placa TÁXI no teto) e policia (preto e branco com giroflex).
-- Quatro estados: largado (sujo, um pneu murcho), batido (frente amassada, capô levantado, para-brisa trincado, um
-- farol quebrado), queimado (carcaça preta e enferrujada, sem vidro nem pneu, fuligem no chão) e aberto (porta da
-- frente escancarada e porta-malas aberto: alguém já mexeu).
-- Detalhes: rodas com aro, para-choques, faróis e lanternas, grade, placa Mercosul, retrovisores, maçanetas, risco
-- das portas, bancos e volante (aparecem pelas janelas e pela porta aberta), ferrugem e sujeira sorteadas.
-- `colocar` gira o carro (de 90 em 90 graus) e põe no lugar; o sorteio vem de fora (mesma semente = mesmo carro).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa
export type Sorteio = (number?, number?) -> number
export type Modelo = { solido: { Caixa }, visual: { Caixa }, comprimento: number, largura: number }
-- onde ficou um carro no mapa (o servidor põe o "vasculhar" e o alarme aqui)
export type Vaga = { centro: Vector3, bau: Vector3, frente: Vector3, tras: Vector3, largura: number, eixoX: boolean,
	sentido: number, tipo: string, estado: string, cor: Color3,
	giro: number? } -- rua em diagonal: ângulo em volta de Y, em cima do eixo (os pontos já vêm girados)
-- peça que abre (porta, porta-malas, capô): gira em volta da dobradiça (eixo Y ou Z do carro) ou desliza (kombi).
-- `caixas` ficam em volta da dobradiça (coordenadas a partir dela); `vao` é o buraco escuro que aparece quando
-- abre, em coordenadas do carro. lado: -1 = lado esquerdo (z negativo), 1 = direito, 0 = no meio.
export type Peca = { nome: string, lado: number, dobradica: Vector3, eixo: string, angulo: number, desliza: Vector3?,
	caixas: { Caixa }, vao: { Caixa } }

local CarroModelo = {}

local hex = Color3.fromHex
local M = Enum.Material

-- escala do carro em relação ao jogador (R6 de 5,6 studs ≈ 1,75 m; 1 m ≈ 3,2 studs): as medidas abaixo são da
-- "base"; com 1,5 o sedã fica com 13,8 x 6,3 x 5,1 studs (4,3 x 2 x 1,6 m), do tamanho de um carro de verdade.
CarroModelo.ESCALA = 1.5

CarroModelo.TIPOS = { "seda", "hatch", "picape", "kombi", "taxi", "policia" }
CarroModelo.ESTADOS = { "largado", "batido", "queimado", "aberto" }
CarroModelo.CORES = { hex("#8a2a24"), hex("#2f5a8a"), hex("#c9c2b5"), hex("#3a3d41"), hex("#4f6a3a"), hex("#b8862a"),
	hex("#6a6e72"), hex("#5a2f4a"), hex("#a8a49a") }

local PRETO, PNEU, ARO = hex("#1c1c1e"), hex("#232325"), hex("#8a8d91")
local VIDRO, VIDRO_TRINCA = hex("#3a4650"), hex("#c8d0d4")
local FAROL, LANTERNA, PLACA, AZUL_PLACA = hex("#e8e2c8"), hex("#a8281e"), hex("#e8e6e0"), hex("#2f4f8a")
local BANCO, PLASTICO = hex("#3a3330"), hex("#2a2a2c")
local QUEIMADO, QUEIMADO2, FERRUGEM, FULIGEM = hex("#2e2824"), hex("#3a2f28"), hex("#6e4a32"), hex("#1a1716")
local POEIRA = hex("#9a8f80")

-- medidas de cada modelo: comprimento, largura, altura da lataria, cabine (início, fim, altura)
type Medidas = { L: number, W: number, hb: number, c0: number, c1: number, hc: number }
local MEDIDAS: { [string]: Medidas } = {
	seda = { L = 9.2, W = 4.2, hb = 1.9, c0 = -2.4, c1 = 1.6, hc = 1.4 },
	hatch = { L = 7.6, W = 4, hb = 1.9, c0 = -3.1, c1 = 1.2, hc = 1.5 },
	picape = { L = 10, W = 4.4, hb = 2.1, c0 = -0.6, c1 = 2.4, hc = 1.5 },
	kombi = { L = 8.6, W = 4.2, hb = 2.2, c0 = -4.1, c1 = 3.7, hc = 1.7 },
	taxi = { L = 9.2, W = 4.2, hb = 1.9, c0 = -2.4, c1 = 1.6, hc = 1.4 },
	policia = { L = 9.2, W = 4.2, hb = 1.9, c0 = -2.4, c1 = 1.6, hc = 1.4 },
}

function CarroModelo.medidas(tipo: string, escala: number?): (number, number)
	local m = MEDIDAS[tipo] or MEDIDAS.seda
	local k = escala or CarroModelo.ESCALA
	return m.L * k, m.W * k
end

local function escalar(l: { Caixa }, k: number)
	for i, b in l do l[i] = { o = b.o * k, s = b.s * k, c = b.c, mat = b.mat } end
end

-- escala: nil = CarroModelo.ESCALA (a estrada monta na base, 1, e escala o modelo inteiro junto)
function CarroModelo.montar(tipo: string, cor: Color3, estado: string, r: Sorteio, escala: number?): Modelo
	local md = MEDIDAS[tipo] or MEDIDAS.seda
	local L, W, hb = md.L, md.W, md.hb
	local hl, hw = L / 2, W / 2
	local mod: Modelo = { solido = {}, visual = {}, comprimento = L, largura = W }
	local queimado = estado == "queimado"
	local batido = estado == "batido"
	local aberto = estado == "aberto"
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	-- cores: o polícia é preto embaixo e branco em cima; o táxi é branco; a kombi tem o teto branco
	local corpo = if queimado then QUEIMADO elseif tipo == "policia" then hex("#1e2024") elseif tipo == "taxi" then hex("#e2ded4") else cor
	local cima = if queimado then QUEIMADO2 elseif tipo == "policia" or tipo == "kombi" then hex("#e2ded4") else corpo
	local metal = if queimado then M.CorrodedMetal else M.Metal
	local base = if queimado then 0.2 else 0.5 -- sem pneu, a carcaça senta no chão

	-- ===== rodas (pneu, aro e o miolo); queimado: só o aro torto no chão =====
	local murcho = if estado == "largado" then math.floor(r(1, 4.99)) else 0
	local rodas = { { hl - 1.9, -hw - 0.05 }, { hl - 1.9, hw - 0.45 }, { -hl + 1.7, -hw - 0.05 }, { -hl + 1.7, hw - 0.45 } }
	for k, w in rodas do
		local fora = if w[2] < 0 then w[2] else w[2] + 0.5 -- face de fora da roda
		if queimado then
			B(w[1] - 0.55, 0, w[2] + 0.05, 1.1, 0.5, 0.4, FERRUGEM, M.CorrodedMetal)
		else
			local h = if k == murcho then 1.05 else 1.4
			B(w[1] - 0.7, 0, w[2], 1.4, h, 0.5, PNEU, M.Fabric)
			B(w[1] - 0.38, h / 2 - 0.32, if w[2] < 0 then fora - 0.04 else fora - 0.02, 0.76, 0.64, 0.06, ARO, M.Metal)
			B(w[1] - 0.12, h / 2 - 0.08, if w[2] < 0 then fora - 0.06 else fora, 0.24, 0.16, 0.06, PRETO, M.Metal)
		end
		-- caixa de roda (o arco escuro em cima do pneu)
		B(w[1] - 0.85, base + 0.9, if w[2] < 0 then -hw - 0.02 else hw - 0.03, 1.7, 0.18, 0.05, PRETO, M.SmoothPlastic)
	end

	-- ===== lataria (a parte sólida) e cabine =====
	local frente0 = if batido then hl - 0.9 else hl -- frente amassada: o carro fica mais curto na frente
	local baixo = hb - base
	if tipo == "kombi" then
		S(-hl, base, -hw, frente0 + hl, baixo + md.hc + 0.2, W, corpo, metal) -- a caixa inteira
		B(-hl - 0.01, base + baixo, -hw - 0.01, frente0 + hl + 0.02, md.hc + 0.21, W + 0.02, cima, metal) -- metade de cima branca
		B(frente0 - 0.05, base + 1.3, -1.2, 0.12, 0.12, 2.4, cima, metal) -- o "V" da frente
	else
		S(-hl, base, -hw, frente0 + hl, baixo, W, corpo, metal)
		local caca = tipo == "picape"
		local c0 = if caca then md.c0 else md.c0
		S(c0, hb, -hw + 0.25, md.c1 - c0, md.hc, W - 0.5, cima, metal) -- cabine
		B(c0 - 0.05, hb + md.hc, -hw + 0.2, md.c1 - c0 + 0.1, 0.12, W - 0.4, cima, metal) -- teto
		if caca then -- caçamba aberta com paredes
			B(-hl, hb, -hw, md.c0 + hl - 0.1, 0.9, 0.2, corpo, metal); B(-hl, hb, hw - 0.2, md.c0 + hl - 0.1, 0.9, 0.2, corpo, metal)
			B(-hl, hb, -hw, 0.2, 0.9, W, corpo, metal); B(md.c0 - 0.3, hb, -hw, 0.2, 1.2, W, corpo, metal)
			B(-hl + 0.2, hb, -hw + 0.2, md.c0 + hl - 0.5, 0.05, W - 0.4, PRETO, M.Metal) -- fundo da caçamba
			if not queimado then -- tralha: pneu velho, galão e caixote
				B(-hl + 0.6, hb + 0.05, -hw + 0.5, 1.4, 0.5, 1.4, PNEU, M.Fabric)
				B(-hl + 2.4, hb + 0.05, hw - 1.3, 0.7, 1.1, 0.9, hex("#b3392c"), M.Plastic)
				B(-hl + 3.4, hb + 0.05, -hw + 0.6, 1.2, 0.8, 1.1, hex("#7a5a3a"), M.WoodPlanks)
			end
		end
	end

	-- ===== vidros (queimado: só a moldura vazia; batido: para-brisa trincado) =====
	local cTopo = if tipo == "kombi" then base + baixo + 0.25 else hb + 0.2
	local hv = if tipo == "kombi" then md.hc - 0.5 else md.hc - 0.4
	local c0v, c1v = md.c0 + 0.25, md.c1 - 0.25
	if not queimado then
		-- para-brisa e vidro de trás
		B(c1v + 0.2, cTopo, -hw + 0.45, 0.06, hv, W - 0.9, VIDRO, M.Glass)
		if tipo ~= "picape" then B(c0v - 0.26, cTopo, -hw + 0.45, 0.06, hv, W - 0.9, VIDRO, M.Glass)
		else B(md.c0 - 0.03, cTopo, -hw + 0.6, 0.06, hv - 0.2, W - 1.2, VIDRO, M.Glass) end
		-- janelas dos lados: duas (kombi: quatro), com a coluna do meio
		local nj = if tipo == "kombi" then 4 elseif tipo == "picape" or tipo == "hatch" then 1 else 2
		local larg = (c1v - c0v) / nj
		for j = 0, nj - 1 do
			local x0 = c0v + j * larg + 0.12
			for _, z in { -hw + 0.22, hw - 0.28 } do
				local zz = if tipo == "kombi" then (if z < 0 then -hw - 0.03 else hw - 0.03) else z
				B(x0, cTopo + 0.05, zz, larg - 0.24, hv - 0.1, 0.06, VIDRO, M.Glass)
			end
		end
		if batido then -- trinca branca em estrela no para-brisa
			B(c1v + 0.27, cTopo + 0.3, -0.9, 0.02, 0.06, 1.6, VIDRO_TRINCA, M.SmoothPlastic)
			B(c1v + 0.27, cTopo + 0.05, -0.2, 0.02, hv - 0.2, 0.06, VIDRO_TRINCA, M.SmoothPlastic)
			B(c1v + 0.27, cTopo + 0.6, 0.1, 0.02, 0.06, 0.9, VIDRO_TRINCA, M.SmoothPlastic)
		end
	end

	-- ===== interior: bancos, volante e painel (vistos pelas janelas) =====
	if tipo ~= "kombi" or not queimado then
		local cor_b = if queimado then FULIGEM else BANCO
		local bx = md.c1 - 1.6
		B(bx, hb - 0.3, -hw + 0.6, 0.9, 0.5, 1.3, cor_b, M.Fabric); B(bx - 0.25, hb + 0.2, -hw + 0.6, 0.25, 0.9, 1.3, cor_b, M.Fabric)
		B(bx, hb - 0.3, hw - 1.9, 0.9, 0.5, 1.3, cor_b, M.Fabric); B(bx - 0.25, hb + 0.2, hw - 1.9, 0.25, 0.9, 1.3, cor_b, M.Fabric)
		B(md.c1 - 0.55, hb + 0.05, -hw + 0.5, 0.4, 0.3, W - 1, PLASTICO, M.SmoothPlastic) -- painel
		if not queimado then B(md.c1 - 0.8, hb + 0.2, -hw + 0.95, 0.12, 0.55, 0.55, PRETO, M.SmoothPlastic) end -- volante
	end

	-- ===== frente e traseira: para-choques, faróis, lanternas, grade, placa =====
	local pc = if queimado then FERRUGEM else hex("#2a2a2c")
	B(frente0 - 0.1, base + 0.05, -hw + 0.1, 0.35, 0.5, W - 0.2, pc, M.Metal) -- para-choque da frente
	B(-hl - 0.25, base + 0.05, -hw + 0.1, 0.35, 0.5, W - 0.2, pc, M.Metal) -- de trás
	if not queimado then
		B(frente0, base + 0.75, -hw + 0.3, 0.08, 0.38, 0.8, FAROL, M.SmoothPlastic)
		if not batido then B(frente0, base + 0.75, hw - 1.1, 0.08, 0.38, 0.8, FAROL, M.SmoothPlastic)
		else B(frente0, base + 0.75, hw - 1.1, 0.08, 0.38, 0.8, PRETO, M.SmoothPlastic) end -- farol quebrado (buraco)
		B(-hl - 0.03, base + 0.8, -hw + 0.3, 0.08, 0.36, 0.7, LANTERNA, M.SmoothPlastic)
		B(-hl - 0.03, base + 0.8, hw - 1, 0.08, 0.36, 0.7, LANTERNA, M.SmoothPlastic)
		B(frente0 + 0.01, base + 0.6, -0.8, 0.06, 0.4, 1.6, PRETO, M.SmoothPlastic) -- grade
		for _, xp in { frente0 + 0.26, -hl - 0.29 } do -- placa Mercosul (branca com a faixa azul em cima)
			B(xp, base + 0.12, -0.55, 0.04, 0.34, 1.1, PLACA, M.SmoothPlastic)
			B(xp - 0.005, base + 0.4, -0.55, 0.05, 0.07, 1.1, AZUL_PLACA, M.SmoothPlastic)
			B(xp - 0.005, base + 0.2, -0.4, 0.05, 0.1, 0.8, PRETO, M.SmoothPlastic) -- letras
		end
	end

	-- ===== portas: risco, maçanetas, retrovisores =====
	if tipo ~= "kombi" then
		local meio = (md.c0 + md.c1) / 2
		for _, z in { -hw - 0.02, hw - 0.03 } do
			B(md.c1 - 0.05, base + 0.15, z, 0.05, hb - base + md.hc - 0.4, 0.05, PRETO, M.SmoothPlastic) -- risco da frente
			if tipo == "seda" or tipo == "taxi" or tipo == "policia" then B(meio, base + 0.15, z, 0.05, hb - base - 0.1, 0.05, PRETO, M.SmoothPlastic) end
			B(md.c1 - 0.7, hb - 0.45, z, 0.35, 0.08, 0.05, PRETO, M.SmoothPlastic) -- maçaneta
			if not queimado then
				B(md.c1 + 0.05, hb + 0.05, if z < 0 then -hw - 0.35 else hw, 0.35, 0.3, 0.35, PRETO, M.SmoothPlastic) -- retrovisor
			end
		end
	else
		for _, z in { -hw - 0.02, hw - 0.03 } do B(-0.5, base + 0.1, z, 0.05, baixo + md.hc - 0.2, 0.05, PRETO, M.SmoothPlastic) end -- porta de correr
	end

	-- ===== o que muda com o estado =====
	if batido then
		-- capô amassado levantado (de pé contra o para-brisa) e lataria torta na frente
		if tipo ~= "kombi" then B(md.c1 + 0.4, hb - 0.1, -hw + 0.7, 0.15, 0.95, W - 1.4, corpo:Lerp(PRETO, 0.15), metal) end
		B(frente0 - 0.3, base + 0.6, -hw - 0.1, 0.6, 0.7, 0.3, corpo:Lerp(PRETO, 0.3), metal) -- paralama dobrado para fora
		B(frente0 + 0.2, base, -hw + 0.6, 0.4, 0.3, 1.6, hex("#5a5d61"), M.Metal) -- peças caídas no chão
		B(frente0 + 0.9, 0, -0.4, 0.8, 0.06, 1.4, hex("#2a2420"), M.SmoothPlastic) -- óleo no chão
	end
	if aberto then
		-- porta do motorista escancarada (para fora, perpendicular) e porta-malas aberto de pé
		local px = md.c1 - 0.1
		B(px - 0.1, base + 0.2, -hw - 2, 0.15, hb - base + 0.7, 2, corpo, metal)
		B(px - 0.12, hb + 0.25, -hw - 1.85, 0.06, 0.65, 1.7, VIDRO, M.Glass)
		if tipo ~= "picape" and tipo ~= "kombi" then
			B(-hl + 0.1, hb, -hw + 0.3, 0.15, 1.3, W - 0.6, corpo, metal)
			B(-hl + 0.3, hb - 0.4, -hw + 0.5, 1.4, 0.4, W - 1, PRETO, M.SmoothPlastic) -- o vão do porta-malas
		end
		B(md.c1 - 1, 0, -hw - 1.4, 0.8, 0.12, 0.6, hex("#b8a07a"), M.Fabric) -- papel/tralha jogada no chão
	end
	if queimado then
		-- fuligem no chão em volta e manchas de ferrugem na carcaça
		B(-hl - 0.6, 0.01, -hw - 0.6, L + 1.2, 0.02, W + 1.2, FULIGEM, M.SmoothPlastic)
		for _ = 1, 4 do
			B(r(-hl, hl - 1.2), r(base + 0.2, hb - 0.4), if r() < 0.5 then -hw - 0.03 else hw - 0.02, r(0.6, 1.4), r(0.3, 0.7), 0.05, FERRUGEM, M.CorrodedMetal)
		end
		B(md.c0, hb + md.hc + 0.12, -0.6, md.c1 - md.c0 - 0.5, 0.05, 1.4, FERRUGEM, M.CorrodedMetal) -- teto afundado
	else
		-- sujeira e ferrugem sorteadas
		for _ = 1, math.floor(r(1, 3.99)) do
			B(r(-hl + 0.3, hl - 1.5), r(base + 0.1, hb - 0.6), if r() < 0.5 then -hw - 0.03 else hw - 0.02, r(0.4, 1.2), r(0.2, 0.5), 0.05,
				if r() < 0.5 then FERRUGEM else corpo:Lerp(POEIRA, 0.6), M.CorrodedMetal)
		end
		if tipo ~= "kombi" then B(md.c0 + 0.3, hb + md.hc + 0.12, -hw + 0.6, md.c1 - md.c0 - 0.6, 0.02, W - 1.2, corpo:Lerp(POEIRA, 0.55), M.Sand) end -- poeira no teto
	end

	-- ===== extras por modelo =====
	if tipo == "taxi" and not queimado then
		B(-0.6, hb + md.hc + 0.12, -0.6, 1.2, 0.45, 1.2, hex("#d9a43a"), M.SmoothPlastic) -- placa TÁXI
		B(-0.62, hb + md.hc + 0.25, -0.4, 0.02, 0.2, 0.8, PRETO, M.SmoothPlastic); B(0.6, hb + md.hc + 0.25, -0.4, 0.02, 0.2, 0.8, PRETO, M.SmoothPlastic)
		B(-hl + 0.4, base + 0.6, -hw - 0.04, L - 1.2, 0.15, 0.05, hex("#d9a43a"), M.SmoothPlastic) -- faixa amarela
		B(-hl + 0.4, base + 0.6, hw - 0.01, L - 1.2, 0.15, 0.05, hex("#d9a43a"), M.SmoothPlastic)
	elseif tipo == "policia" then
		if not queimado then
			B(-0.9, hb + md.hc + 0.12, -1.2, 1.8, 0.35, 1.2, hex("#a8281e"), M.SmoothPlastic) -- giroflex vermelho e azul
			B(-0.9, hb + md.hc + 0.12, 0, 1.8, 0.35, 1.2, hex("#2f5a8a"), M.SmoothPlastic)
			for _, z in { -hw - 0.04, hw - 0.01 } do
				B(md.c0 + 0.2, base + 0.35, z, md.c1 - md.c0 - 0.4, 0.45, 0.05, hex("#e2ded4"), M.SmoothPlastic) -- faixa branca na porta
				B(md.c0 + 0.6, base + 0.45, z + (if z < 0 then -0.01 else 0.01), 1.6, 0.25, 0.05, PRETO, M.SmoothPlastic) -- "POLÍCIA"
			end
		end
	elseif tipo == "kombi" and not queimado then
		B(-hl - 0.05, base + baixo + 0.3, -1.4, 0.06, 0.5, 2.8, VIDRO, M.Glass) -- vidro de trás
		B(-1.3, base + baixo + md.hc + 0.21, -hw + 0.4, 2.6, 0.15, W - 0.8, hex("#5a5d61"), M.Metal) -- bagageiro
		B(-1, base + baixo + md.hc + 0.36, -hw + 0.6, 1.8, 0.6, 1.4, hex("#7a6d50"), M.Fabric) -- trouxa amarrada
	end
	local k = escala or CarroModelo.ESCALA
	if k ~= 1 then
		escalar(mod.solido, k)
		escalar(mod.visual, k)
		mod.comprimento *= k
		mod.largura *= k
	end
	return mod
end

-- põe as caixas de um carro no lugar: centro (cx, cz) com o chão em y0; eixoX = comprido em X; sentido = +1 ou -1
-- (para onde a frente aponta no eixo). Devolve a vaga (centro, ponto do porta-malas e as duas pontas).
function CarroModelo.colocar(solido: { Caixa }, visual: { Caixa }, m: Modelo, cx: number, y0: number, cz: number,
	eixoX: boolean, sentido: number, tipo: string, estado: string, cor: Color3?): Vaga
	local function T(b: Caixa): Caixa
		local o, s = b.o, b.s
		local nx, nz, sx, sz
		if eixoX then
			if sentido > 0 then nx, nz, sx, sz = cx + o.X, cz + o.Z, s.X, s.Z
			else nx, nz, sx, sz = cx - (o.X + s.X), cz - (o.Z + s.Z), s.X, s.Z end
		else
			if sentido > 0 then nx, nz, sx, sz = cx - (o.Z + s.Z), cz + o.X, s.Z, s.X
			else nx, nz, sx, sz = cx + o.Z, cz - (o.X + s.X), s.Z, s.X end
		end
		return { o = Vector3.new(nx, y0 + o.Y, nz), s = Vector3.new(sx, s.Y, sz), c = b.c, mat = b.mat, carro = true }
	end
	for _, b in m.solido do table.insert(solido, T(b)) end
	for _, b in m.visual do table.insert(visual, T(b)) end
	local function ponto(u: number): Vector3 -- u ao longo do carro (local X) no meio da largura
		if eixoX then return Vector3.new(cx + u * sentido, y0, cz) end
		return Vector3.new(cx, y0, cz + u * sentido)
	end
	local hl = m.comprimento / 2
	return {
		centro = ponto(0), bau = ponto(-hl - 1.2), frente = ponto(hl), tras = ponto(-hl), largura = m.largura,
		eixoX = eixoX, sentido = sentido, tipo = tipo, estado = estado, cor = cor or CarroModelo.CORES[1],
	}
end

-- CFrame do carro no mundo: origem no centro, no chão; X do carro = para onde a frente aponta, Z = lado direito
function CarroModelo.quadro(v: Vaga): CFrame
	local frente = if v.eixoX then Vector3.new(v.sentido, 0, 0) else Vector3.new(0, 0, v.sentido)
	local a = v.giro
	if a then frente = Vector3.new(frente.X * math.cos(a) + frente.Z * math.sin(a), 0, -frente.X * math.sin(a) + frente.Z * math.cos(a)) end
	return CFrame.fromMatrix(v.centro, frente, Vector3.yAxis)
end

-- as peças que abrem de cada carro (só nos fechados: largado e batido; o aberto já está aberto, o queimado não tem)
function CarroModelo.portas(tipo: string, estado: string, cor: Color3, escala: number?): { Peca }
	if estado ~= "largado" and estado ~= "batido" then return {} end
	local md = MEDIDAS[tipo] or MEDIDAS.seda
	local L, W, hb = md.L, md.W, md.hb
	local hl, hw = L / 2, W / 2
	local base = 0.5
	local frente0 = if estado == "batido" then hl - 0.9 else hl
	local corpo = if tipo == "policia" then hex("#1e2024") elseif tipo == "taxi" then hex("#e2ded4") else cor
	local escuro, motor = hex("#1a1716"), hex("#4a4d52")
	local pecas: { Peca } = {}
	local function cx(o: Vector3, s: Vector3, c: Color3, mat: Enum.Material?): Caixa
		return { o = o, s = s, c = c, mat = mat }
	end
	if tipo == "kombi" then
		-- porta de correr do lado direito: desliza para trás
		local x0, x1 = -0.4, 1.8
		local h = hb - base + md.hc - 0.2
		table.insert(pecas, {
			nome = "correr", lado = 1, dobradica = Vector3.new(x0, base + 0.1, hw), eixo = "Y", angulo = 0, desliza = Vector3.new(-2.4, 0, 0.18),
			caixas = { cx(Vector3.new(0, 0, 0.01), Vector3.new(x1 - x0, h, 0.12), corpo, M.Metal),
				cx(Vector3.new(0, h * 0.55, 0.01), Vector3.new(x1 - x0, h * 0.45, 0.13), hex("#e2ded4"), M.Metal),
				cx(Vector3.new(0.25, h * 0.6, 0.02), Vector3.new(x1 - x0 - 0.5, h * 0.3, 0.13), VIDRO, M.Glass),
				cx(Vector3.new(0.15, h * 0.45, 0.13), Vector3.new(0.35, 0.08, 0.05), PRETO, M.SmoothPlastic) },
			vao = { cx(Vector3.new(x0, base + 0.1, hw + 0.005), Vector3.new(x1 - x0, h, 0.02), escuro, M.SmoothPlastic) },
		})
	else
		-- portas da frente (as duas): dobradiça na frente da porta, abrem para fora
		local px1 = md.c1 - 0.05
		local px0 = if tipo == "seda" or tipo == "taxi" or tipo == "policia" then (md.c0 + md.c1) / 2 else md.c0 + 0.2
		local hBaixo = hb - base - 0.1
		for _, lado in { -1, 1 } do
			local zf = if lado < 0 then -hw - 0.13 else hw + 0.01 -- face de fora da lataria
			local zLocal = if lado < 0 then 0 else 0 -- a porta fica colada na lataria, do lado de fora
			local caixas = {
				cx(Vector3.new(-(px1 - px0), 0, zLocal), Vector3.new(px1 - px0, hBaixo, 0.12), corpo, M.Metal),
				cx(Vector3.new(-0.8, hBaixo - 0.35, if lado < 0 then -0.04 else 0.12), Vector3.new(0.35, 0.08, 0.04), PRETO, M.SmoothPlastic), -- maçaneta
				cx(Vector3.new(-(px1 - px0) + 0.15, hBaixo, if lado < 0 then 0.28 else -0.16), Vector3.new(px1 - px0 - 0.3, md.hc - 0.45, 0.06), VIDRO, M.Glass), -- vidro
			}
			if tipo == "policia" then
				table.insert(caixas, cx(Vector3.new(-(px1 - px0) + 0.1, 0.25, if lado < 0 then -0.02 else 0.12), Vector3.new(px1 - px0 - 0.2, 0.45, 0.03), hex("#e2ded4"), M.SmoothPlastic))
			end
			table.insert(pecas, {
				nome = if lado < 0 then "portaE" else "portaD", lado = lado,
				dobradica = Vector3.new(px1, base + 0.1, zf), eixo = "Y", angulo = if lado < 0 then -math.rad(68) else math.rad(68),
				caixas = caixas,
				vao = { cx(Vector3.new(px0, base + 0.1, if lado < 0 then -hw - 0.02 else hw + 0.005), Vector3.new(px1 - px0, hBaixo, 0.015), escuro, M.SmoothPlastic),
					cx(Vector3.new(px0 + 0.2, base + 0.1, if lado < 0 then -hw - 0.03 else hw + 0.01), Vector3.new(px1 - px0 - 0.4, 0.3, 0.02), hex("#3a3330"), M.Fabric) }, -- soleira
			})
		end
		-- capô: dobradiça no pé do para-brisa, a frente sobe
		local cap0 = md.c1 + 0.15
		table.insert(pecas, {
			nome = "capo", lado = 0, dobradica = Vector3.new(cap0, hb + 0.005, 0), eixo = "Z", angulo = math.rad(55),
			caixas = { cx(Vector3.new(0, 0, -hw + 0.15), Vector3.new(frente0 - cap0 - 0.1, 0.1, W - 0.3), corpo, M.Metal),
				cx(Vector3.new((frente0 - cap0) * 0.5, 0.1, -0.4), Vector3.new(0.6, 0.02, 0.8), corpo:Lerp(PRETO, 0.2), M.Metal) },
			vao = { cx(Vector3.new(cap0 + 0.1, hb - 0.01, -hw + 0.3), Vector3.new(frente0 - cap0 - 0.3, 0.02, W - 0.6), escuro, M.SmoothPlastic),
				cx(Vector3.new(cap0 + 0.6, hb - 0.005, -0.9), Vector3.new(1.2, 0.03, 1.8), motor, M.Metal), -- o motor lá embaixo
				cx(Vector3.new(cap0 + 0.3, hb - 0.004, 0.9), Vector3.new(0.5, 0.03, 0.6), hex("#2a2a2c"), M.SmoothPlastic) }, -- bateria
		})
		-- porta-malas (sedã, táxi, polícia: tampa em cima; hatch: a porta de trás inteira; picape: nada, é caçamba)
		if tipo == "hatch" then
			local topo = hb + md.hc - 0.05
			table.insert(pecas, {
				nome = "portaMalas", lado = 0, dobradica = Vector3.new(-hl - 0.13, topo, 0), eixo = "Z", angulo = -math.rad(80),
				caixas = { cx(Vector3.new(0, -(topo - base - 0.7), -hw + 0.3), Vector3.new(0.12, topo - base - 0.7, W - 0.6), corpo, M.Metal),
					cx(Vector3.new(-0.01, -md.hc + 0.3, -hw + 0.6), Vector3.new(0.06, md.hc - 0.5, W - 1.2), VIDRO, M.Glass),
					cx(Vector3.new(-0.04, -(topo - base - 0.7) + 0.3, -0.55), Vector3.new(0.05, 0.34, 1.1), PLACA, M.SmoothPlastic) },
				vao = { cx(Vector3.new(-hl - 0.02, base + 0.7, -hw + 0.4), Vector3.new(0.02, topo - base - 0.8, W - 0.8), escuro, M.SmoothPlastic) },
			})
		elseif tipo ~= "picape" then
			local m0 = md.c0 - 0.15
			table.insert(pecas, {
				nome = "portaMalas", lado = 0, dobradica = Vector3.new(m0, hb + 0.005, 0), eixo = "Z", angulo = -math.rad(75),
				caixas = { cx(Vector3.new(-(m0 + hl) + 0.05, 0, -hw + 0.15), Vector3.new(m0 + hl - 0.05, 0.1, W - 0.3), corpo, M.Metal) },
				vao = { cx(Vector3.new(-hl + 0.15, hb - 0.01, -hw + 0.3), Vector3.new(m0 + hl - 0.3, 0.02, W - 0.6), escuro, M.SmoothPlastic),
					cx(Vector3.new(-hl + 0.4, hb - 0.005, -hw + 0.6), Vector3.new(1, 0.03, 1.2), hex("#7a6d50"), M.Fabric) }, -- uma bolsa lá dentro
			})
		end
	end
	local k = escala or CarroModelo.ESCALA
	if k ~= 1 then
		for _, pc in pecas do
			pc.dobradica *= k
			if pc.desliza then pc.desliza *= k end
			escalar(pc.caixas, k)
			escalar(pc.vao, k)
		end
	end
	return pecas
end

return CarroModelo
