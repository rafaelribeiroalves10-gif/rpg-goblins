--!strict
-- Os lugares da RUA DO QUARTEL (mapa da escola). 1 unidade = 1 stud; origem na beira da calçada, no meio do terreno; x ao
-- longo da rua, z cresce para dentro (a rua fica em -Z). Montados pelo sistema Vila (pincéis do FabricaModelo.obra).
--   VILA MILITAR (112 x 76): condomínio murado com quatro casas de sargento por dentro (uma arrumada, uma revirada, uma
--   queimada e uma onde alguém resistiu), quintais, campinho e a caixa-d'água de 22 de altura, com escada até em cima.
--   CAMPO DE EVACUAÇÃO (110 x 72): onde o povo esperou o ônibus. Muro de gabião, triagem, quarentena, barracas, refeitório
--   de lona, banheiros químicos, o ônibus (dá para entrar) e um fardo de paraquedas. Caiu pelo rombo dos fundos.
--   CLUBE DE TIRO (60 x 66): loja com painel de pistolas e estante de fuzis que FUNCIONAM (sistema Suportes), sala do
--   cofre e o estande de cinco raias, com alvos e barranco.
--   BARREIRA: o posto de controle na própria rua, antes do quartel (desenhada no eixo da rua, vai no BairrosModelo).
local Types = require(script.Parent.Types)
local Letras = require(script.Parent.Letras)
local RuasModelo = require(script.Parent.RuasModelo)
local Moveis = require(script.Parent.MoveisModelo)
local Portas = require(script.Parent.PortasModelo)
local FabricaModelo = require(script.Parent.FabricaModelo)

type Caixa = Types.Caixa
type Obra = FabricaModelo.Obra
export type Suporte = { cf: CFrame, jeito: string, nasce: boolean }

local VilaModelo = {}

VilaModelo.RUA = 6
VilaModelo.LUGARES = {
	vila = { nome = "VilaMilitar", lado = 1, centro = 290, largura = 112, fundo = 76 },
	campo = { nome = "CampoDeEvacuacao", lado = -1, centro = 430, largura = 110, fundo = 72 },
	clube = { nome = "ClubeDeTiro", lado = 1, centro = 450, largura = 60, fundo = 66 },
} :: { [string]: FabricaModelo.Lugar }

local hex = Color3.fromHex
local M = Enum.Material
local OLIVA, OLIVA_ESC, OLIVA_CL, CREME, CONCRETO, CONC_ESC, REBOCO, INTERNA = hex("#5c6339"), hex("#3f4528"), hex("#7b8052"), hex("#c9bd98"), hex("#8d877d"), hex("#635f58"), hex("#ddd3b8"), hex("#d6ccb2")
local FERRO, FERRO_CL, CROMO, PRETO, BRANCO, VERMELHO, AMARELO = hex("#3a3d41"), hex("#7d838a"), hex("#b4babf"), hex("#1c1d1f"), hex("#e2ddcf"), hex("#a83228"), hex("#d8a62a")
local MADEIRA, MAD_ESC, TELHA, AZUL, GRAMA, VIDRO, TERRA, SACO, ASFALTO, CARVAO = hex("#8a6238"), hex("#5f4328"), hex("#8a4030"), hex("#3d6e8f"), hex("#6a7340"), hex("#7fa3b0"), hex("#6e5f48"), hex("#a08f66"), hex("#3c3936"), hex("#2b2724")
local cilindro, pincel = Moveis.cilindro, Moveis.pincel

function VilaModelo.quadro(qual: string): (Vector3, number)
	local g = VilaModelo.LUGARES[qual]
	return RuasModelo.ponto(VilaModelo.RUA, g.lado * FabricaModelo.FRENTE, g.centro), RuasModelo.giro(VilaModelo.RUA) + g.lado * math.pi / 2
end

-- ===================== peças que se repetem =====================
-- parede de sacos de areia no eixo X do quadro: fiadas desencontradas por cima de um miolo que segura o corpo
local function sacos(I: Moveis.Lista, q: CFrame, comp: number, fiadas: number)
	local S, V = pincel(I, q)
	S(0, fiadas * 0.35, 0, comp - 0.3, fiadas * 0.7, 1.1, SACO:Lerp(PRETO, 0.25), M.Fabric)
	local n = math.max(1, math.floor(comp / 2 + 0.5))
	for f = 0, fiadas - 1 do
		local m = if f % 2 == 0 then n else n - 1
		for k = 0, m - 1 do V((k - (m - 1) / 2) * comp / n, 0.36 + f * 0.7, 0, comp / n - 0.08, 0.66, 1.5, SACO:Lerp(if (k + f) % 3 == 0 then OLIVA_CL else BRANCO, 0.1 + (k * 7 + f * 3) % 4 * 0.05), M.Fabric, 0, ((k * 5 + f) % 5 - 2) * 1.5, 0) end
	end
end
-- gabião: caixa de tela cheia de terra, com arame enrolado em cima
local function gabiao(o: Obra, x: number, z: number, sx: number, sz: number, h: number, arame: boolean)
	local S, V = o.S, o.V
	local emX = sx > sz
	local comp = if emX then sx else sz
	S(x, 0, z, sx, h, sz, hex("#a89a78"), M.Fabric)
	V(x + 0.2, h, z + 0.2, sx - 0.4, 0.25, sz - 0.4, TERRA, M.Ground)
	local n = math.max(1, math.floor(comp / 3.6 + 0.5))
	for k = 0, n do -- as quinas da tela
		local a = math.clamp(k * comp / n - 0.09, 0, comp - 0.18)
		if emX then V(x + a, 0, z - 0.07, 0.18, h + 0.1, sz + 0.14, FERRO_CL, M.Metal) else V(x - 0.07, 0, z + a, sx + 0.14, h + 0.1, 0.18, FERRO_CL, M.Metal) end
	end
	for _, y in { h * 0.33, h * 0.66 } do V(x - 0.05, y, z - 0.05, sx + 0.1, 0.1, sz + 0.1, FERRO_CL, M.Metal) end
	if not arame then return end
	for _, y in { 0.7, 1.6 } do if emX then V(x, h + y, z + sz / 2, sx, 0.08, 0.08, FERRO, M.Metal) else V(x + sx / 2, h + y, z, 0.08, 0.08, sz, FERRO, M.Metal) end end
	for k = 0, math.floor(comp / 3.4) - 1 do if emX then V(x + 1.2 + k * 3.4, h + 0.2, z + sz / 2 - 0.8, 0.1, 1.6, 1.6, FERRO_CL, M.Metal) else V(x + sx / 2 - 0.8, h + 0.2, z + 1.2 + k * 3.4, 1.6, 1.6, 0.1, FERRO_CL, M.Metal) end end
end
-- cancela: poste com contrapeso e a haste listrada, levantada `graus`; abre para +X do quadro
local function cancela(I: Moveis.Lista, q: CFrame, comp: number, graus: number)
	local antes = #I
	local S, V = pincel(I, q)
	S(0, 1.7, 0, 1, 3.4, 1, OLIVA, M.Metal); V(0, 3.5, 0, 1.2, 0.3, 1.2, OLIVA_ESC, M.Metal)
	local _, H = pincel(I, q * CFrame.new(0, 3.1, 0.7) * CFrame.Angles(0, 0, math.rad(graus)))
	H(-1.3, 0, 0, 1.6, 1, 0.7, FERRO, M.Metal)
	local n = math.floor(comp / 1.6)
	for k = 0, n - 1 do H(0.3 + k * comp / n, 0, 0, comp / n, 0.4, 0.26, if k % 2 == 0 then VERMELHO else BRANCO, M.Metal) end
	for i = antes + 1, #I do I[i].fixa = true end -- vista de longe: não some
end
-- torre de holofotes; as lâmpadas olham para o giro do quadro
local function holofote(I: Moveis.Lista, q: CFrame, h: number)
	local S, V = pincel(I, q)
	S(0, 0.6, 0, 3, 1.2, 2.2, AMARELO, M.Metal); S(0, h / 2, 0, 0.6, h, 0.6, FERRO, M.Metal); V(0, h, 0, 5, 0.3, 0.3, FERRO, M.Metal)
	for k = 0, 3 do V(-1.9 + k * 1.27, h + 0.5, 0.3, 1.1, 0.9, 0.5, FERRO, M.Metal, 25, 0, 0); V(-1.9 + k * 1.27, h + 0.4, 0.58, 0.9, 0.7, 0.08, hex("#fff1c4"), if k == 2 then M.Glass else M.Neon, 25, 0, 0) end
	for _, x in { -1.7, 1.7 } do V(x, 0.3, 0, 0.3, 0.3, 4.4, FERRO, M.Metal) end
end
local function cone(I: Moveis.Lista, q: CFrame) local _, V = pincel(I, q); V(0, 0.08, 0, 1.1, 0.16, 1.1, PRETO); cilindro(V, 0, 0.5, 0, 0.36, 0.8, "y", hex("#d9682a")); cilindro(V, 0, 1.05, 0, 0.25, 0.4, "y", BRANCO); cilindro(V, 0, 1.5, 0, 0.15, 0.5, "y", hex("#d9682a")) end
local function mala(I: Moveis.Lista, q: CFrame, cor: Color3, deitada: boolean)
	local S, V = pincel(I, if deitada then q * CFrame.new(0, 0.4, 0) * CFrame.Angles(math.rad(90), 0, 0) * CFrame.new(0, -1.1, 0) else q)
	S(0, 1.1, 0, 1.6, 2.2, 0.8, cor, M.Fabric); V(0, 1.1, 0.42, 1.2, 1.5, 0.08, cor:Lerp(PRETO, 0.2), M.Fabric); V(0, 2.4, 0, 0.7, 0.4, 0.16, PRETO); for _, x in { -0.55, 0.55 } do V(x, 1.1, 0, 0.12, 2.24, 0.86, cor:Lerp(PRETO, 0.35), M.Fabric) end
end
local function pinga(r: (number, number) -> number, V: (number, number, number, number, number, number, Color3, Enum.Material?) -> (), x0: number, x1: number, z0: number, z1: number, y: number, n: number, c: Color3)
	for _ = 1, n do V(r(x0, x1 - 1.6), y, r(z0, z1 - 1.6), r(0.5, 1.6), 0.02, r(0.5, 1.6), c:Lerp(PRETO, r(0, 0.2))) end
end

-- ===================== a vila militar =====================
-- casa de 24 x 22: `l` = lado da rua interna (a porta olha para ela), a frente fica a 14 do meio. k = estado
local function casa(o: Obra, l: number, z0: number, k: number)
	local r, I, AB, em = o.r, o.mod.inclinado, o.mod.abrir, o.em
	local Y, ALT, z1 = 0.5, 9, z0 + 22
	local queimada, cor = k == 3, ({ CREME, hex("#a9b39a"), hex("#8b7f70"), hex("#c7a98a") })[k]
	local interna = if queimada then hex("#5a524a") else INTERNA
	local function X(a: number, da: number): number return if l > 0 then a else -a - da end
	local function S(a: number, y: number, z: number, da: number, dy: number, dz: number, c: Color3, mat: Enum.Material?) o.S(X(a, da), y, z, da, dy, dz, c, mat) end
	local function V(a: number, y: number, z: number, da: number, dy: number, dz: number, c: Color3, mat: Enum.Material?) o.V(X(a, da), y, z, da, dy, dz, c, mat) end
	local function q(a: number, z: number, graus: number): CFrame return CFrame.new(l * a, Y, z) * CFrame.Angles(0, math.rad(l * graus), 0) end
	local function emZ(a: number, esp: number, a0: number, a1: number, vaos: { { number } }, c: Color3) o.parede(false, a0, a1, X(a, esp), Y, ALT, vaos, c, esp, M.Plaster) end
	local function emX(z: number, esp: number, a0: number, a1: number, vaos: { { number } }, c: Color3)
		if l > 0 then o.parede(true, a0, a1, z, Y, ALT, vaos, c, esp, M.Plaster); return end
		local v: { { number } } = {}
		for n = #vaos, 1, -1 do local w = vaos[n]; table.insert(v, { -w[2], -w[1], w[3], w[4] }) end
		o.parede(true, -a1, -a0, z, Y, ALT, v, c, esp, M.Plaster)
	end
	S(13.6, 0, z0 - 0.4, 24.8, Y, 22.8, CONCRETO, M.Concrete); S(10.6, 0, z0 + 7.9, 3, 0.28, 5, CONCRETO, M.Concrete); V(7, 0.1, z0 + 8.6, 3.6, 0.04, 3.6, CONCRETO, M.Concrete)
	V(14.6, Y, z0 + 0.6, 22.8, 0.03, 12.4, if queimada then CARVAO else hex("#9a7a58"), M.WoodPlanks); V(14.6, Y, z0 + 13.4, 22.8, 0.03, 8, if queimada then CARVAO else hex("#b9b3a4"), M.Marble)
	-- paredes
	emZ(14, 0.6, z0, z1, { { z0 + 2.4, z0 + 6.6, 3, 7 }, { z0 + 8.5, z0 + 12.3, 0, 7 }, { z0 + 15, z0 + 18.4, 3.6, 7 } }, cor)
	emZ(37.4, 0.6, z0, z1, { { z0 + 4, z0 + 8, 3, 7 }, { z0 + 15.4, z0 + 17.4, 5, 7 } }, cor)
	emX(z0, 0.6, 14.6, 37.4, { { 29, 33, 3, 7 } }, cor); emX(z1 - 0.6, 0.6, 14.6, 37.4, { { 18, 21.6, 0, 7 } }, cor)
	emZ(26, 0.4, z0 + 0.6, z1 - 0.6, { { z0 + 9, z0 + 12.5, 0, 7 }, { z0 + 16.4, z0 + 19.9, 0, 7 } }, interna)
	emX(z0 + 13, 0.4, 14.6, 26, { { 17, 22.4, 0, 7.4 } }, interna); emX(z0 + 13, 0.4, 26.4, 37.4, {}, interna)
	for _, z in { z0 - 0.06, z1 - 0.06 } do V(14, Y, z, 24, 1, 0.12, OLIVA, M.Plaster) end
	V(13.94, Y, z0, 0.12, 1, 8.5, OLIVA, M.Plaster); V(13.94, Y, z0 + 12.3, 0.12, 1, 9.7, OLIVA, M.Plaster)
	-- janelas: vidro ou tábuas pregadas (a casa de quem resistiu)
	for _, j in { { 14, z0 + 2.4, 4.2, 3, 4 }, { 14, z0 + 15, 3.4, 3.6, 3.4 }, { 37.4, z0 + 4, 4, 3, 4 }, { 37.4, z0 + 15.4, 2, 5, 2 } } do
		local a, z, w, y, h = j[1], j[2], j[3], j[4], j[5]
		V(a - 0.15, Y + y - 0.25, z - 0.2, 0.9, 0.25, w + 0.4, CONCRETO, M.Concrete)
		if k == 4 then for n = 0, math.floor(h / 1.1) - 1 do S(a + 0.05, Y + y + 0.1 + n * 1.1, z - 0.3, 0.3, 0.8, w + 0.6, MADEIRA:Lerp(MAD_ESC, n % 2 * 0.4), M.Wood) end
		elseif not queimada then V(a + 0.2, Y + y, z, 0.12, h, w, VIDRO, M.Glass); V(a + 0.12, Y + y, z + w / 2 - 0.1, 0.3, h, 0.2, BRANCO, M.Wood); V(a + 0.12, Y + y + h / 2 - 0.1, z, 0.3, 0.2, w, BRANCO, M.Wood) end
	end
	if k == 4 then for n = 0, 2 do S(28.7, Y + 3.1 + n * 1.2, z0 + 0.1, 4.6, 0.9, 0.3, MADEIRA, M.Wood) end elseif not queimada then V(29, Y + 3, z0 + 0.2, 4, 4, 0.12, VIDRO, M.Glass); V(30.9, Y + 3, z0 + 0.12, 0.2, 4, 0.3, BRANCO, M.Wood) end
	-- portas
	local function porta(a: number, z: number, ao: boolean, w: number, c: Color3, nome: string?, aberta: boolean?)
		if ao then Portas.porta(AB, CFrame.new(l * a, Y, z + w) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(0.05, 0, 0), w - 0.1, 6.95, "madeira", c, { nome = nome, aberta = aberta })
		else Portas.porta(AB, CFrame.new((if l > 0 then a else -a - w) + 0.05, Y, z), w - 0.1, 6.95, "madeira", c, { nome = nome, aberta = aberta }) end
	end
	porta(14.3, z0 + 8.5, true, 3.8, if k == 2 then AZUL else MAD_ESC, "Porta da casa", k == 3); porta(18, z1 - 0.3, false, 3.6, MADEIRA, "Porta dos fundos"); porta(26.2, z0 + 9, true, 3.5, MADEIRA, nil, k == 2); porta(26.2, z0 + 16.4, true, 3.5, MADEIRA)
	-- forro e telhado de duas águas; na queimada falta o da sala
	S(14, Y + ALT, z0 + 11, 24, 0.4, 11, interna, M.Plaster); S(26, Y + ALT, z0, 12, 0.4, 11, interna, M.Plaster); if not queimada then S(14, Y + ALT, z0, 12, 0.4, 11, interna, M.Plaster) end
	do
		local T, P = pincel(I, CFrame.new(l * 26, Y + ALT + 0.35, z0 + 11))
		for _, s in { -1, 1 } do for n = 0, 2 do if not (queimada and s == -l and n < 2) then T(s * 6.75, 2.25, -8 + n * 8, 14.6, 0.4, 7.96, (if queimada then hex("#4a332c") else TELHA):Lerp(PRETO, (n + s) % 2 * 0.12), M.Slate, 0, 0, -s * 22) end end end
		P(0, 5.1, 0, 1.1, 0.4, 24, TELHA:Lerp(PRETO, 0.3), M.Slate)
		if queimada then for n = 0, 4 do P(-l * 6.75, 1.9, -10 + n * 3.6, 14.4, 0.4, 0.4, CARVAO, M.Wood, 0, 0, l * 22 + (if n == 2 then 9 else 0)) end end
	end
	for n = 0, 6 do for _, z in { z0, z1 - 0.6 } do local h = 12 - 1.49 * (n + 1); S(26 - h, Y + ALT + 0.4 + n * 0.6, z, h * 2, 0.6, 0.6, cor, M.Plaster) end end
	-- varanda, número na parede, luz
	for _, z in { z0 + 7.9, z0 + 12.5 } do S(10.8, 0.28, z, 0.4, 7.6, 0.4, MAD_ESC, M.Wood) end; S(10.4, 7.88, z0 + 7.5, 3.7, 0.3, 5.8, TELHA, M.Slate)
	V(13.9, Y + 5, z0 + 13.1, 0.12, 1.2, 1.2, OLIVA_ESC, M.Metal); for n = 1, k do V(13.86, Y + 5.2, z0 + 13.1 + n * 0.24, 0.1, 0.8, 0.12, BRANCO) end
	if not queimada then em(o.mod.luzes, l * 20, Y + 7, z0 + 7); em(o.mod.luzes, l * 32, Y + 7, z0 + 7); em(o.mod.luzes, l * 21, Y + 7, z0 + 17) end
	-- sala
	local tecido = ({ AZUL, hex("#7a4a3a"), CARVAO, OLIVA })[k]
	Moveis.sofa(I, q(if k == 2 then 18 else 16.3, z0 + 4.4, if k == 2 then 104 else 90), tecido); V(19, Y + 0.03, z0 + 2, 5, 0.03, 5.6, if queimada then CARVAO else hex("#8a4a3c"), M.Fabric)
	Moveis.gaveteiro(I, q(25, z0 + 4.6, -90), AB, "Rack da sala", "mesa", 5, 1.8, 1.7, 2, if queimada then CARVAO else MAD_ESC, M.Wood)
	do local _, P = pincel(I, q(25, z0 + 4.6, if k == 2 then -70 else -90)); P(0, 3.1, 0, 3.6, 2.2, 0.3, PRETO); P(0, 3.1, 0.17, 3.3, 1.9, 0.04, if k == 2 then hex("#4a545c") else hex("#26303a"), M.Glass); P(0, 1.95, 0, 1.2, 0.14, 0.8, PRETO) end
	for n = 0, 2 do V(25.9, Y + 5.4, z0 + 1.6 + n * 2.1, 0.1, 1.5, 1.2, if n == 1 then AMARELO else MAD_ESC, M.Wood); V(25.84, Y + 5.6, z0 + 1.75 + n * 2.1, 0.1, 1.1, 0.9, if n == 1 then OLIVA else BRANCO) end -- retratos de farda e medalha
	if k == 2 or k == 3 then Moveis.cadeira(I, q(22, z0 + 9.6, 35), MADEIRA, true) end
	-- cozinha
	Moveis.fogao(I, q(16, z0 + 18.8, 90)); Moveis.refrigerador(I, q(24.8, z0 + 14.8, -90), AB); Moveis.mesa(I, q(21, z0 + 17.2, 0), 3, 2.2, MADEIRA); Moveis.papelao(I, q(15.6, z0 + 14.7, 90), AB, 2, 1.4, 1.5, "cozinha")
	-- quarto
	Moveis.cama(I, q(33.5, z0 + 5, -90), if k == 1 then 0 else 2, if queimada then CARVAO else tecido); Moveis.criado(I, q(36.4, z0 + 8.2, -90), false, AB, "comoda"); Moveis.armario(I, q(33, z0 + 11.9, 180), k == 2, r, AB, if queimada then CARVAO else MADEIRA, "roupa"); Moveis.bau(I, q(28, z0 + 1.8, 0), false, AB)
	-- banheiro
	do
		local B, P = pincel(I, q(35.8, z0 + 15, -90)); B(0, 0.9, 0, 1.3, 1.6, 1.8, BRANCO, M.Marble); B(0, 2.2, -0.9, 1.6, 1.6, 0.6, BRANCO, M.Marble); P(0, 1.75, 0.1, 1.2, 0.1, 1.5, hex("#c9c4b4"))
		S(32.6, Y, z1 - 4, 0.2, 6.4, 3.4, VIDRO, M.Glass); V(32.8, Y + 0.03, z1 - 4, 4.6, 0.16, 3.4, BRANCO, M.Marble); V(35, Y + 6.4, z1 - 1, 0.8, 0.2, 0.8, CROMO, M.Metal); S(30.2, Y + 2.3, z1 - 2.2, 2.2, 0.4, 1.6, BRANCO, M.Marble); V(30.3, Y + 4, z1 - 0.7, 2, 2.2, 0.1, VIDRO, M.Glass)
		Moveis.caixaSocorros(I, q(30.4, z0 + 13.4, 0), AB)
	end
	-- quintal: varal, churrasqueira ou tanque, tranqueira
	do
		local z = z0 + 6
		for _, b in { z - 4, z + 8 } do S(47, 0, b, 0.3, 6.6, 0.3, FERRO, M.Metal); V(45.6, 6.2, b, 3.1, 0.2, 0.2, FERRO, M.Metal) end; for _, a in { 45.8, 48.4 } do V(a, 6.36, z - 4, 0.05, 0.05, 12, BRANCO) end
		for n = 0, 3 do if r(0, 1) < 0.8 then V(45.76, 4 + n % 2 * 0.6, z - 3 + n * 2.7, 0.1, 2.3 - n % 2 * 0.6, 1.8, ({ OLIVA, BRANCO, AZUL, OLIVA_CL })[n + 1], M.Fabric) end end
		S(51.6, 0, z0 + 16, 3, 3, 4, hex("#9a5a44"), M.Brick); V(51.5, 3, z0 + 15.9, 3.2, 0.2, 4.2, CONCRETO, M.Concrete); S(52.8, 3, z0 + 17, 1.8, 5, 2, hex("#9a5a44"), M.Brick); V(51.4, 1.2, z0 + 16.8, 0.2, 1.3, 2.4, PRETO)
		Moveis.papelao(I, CFrame.new(l * 41, 0.12, z0 + 19) * CFrame.Angles(0, math.rad(l * 60), 0), AB, 2.4, 1.6, 1.9, if k % 2 == 0 then "ferramentas" else "papelao")
	end
	if k == 4 then -- alguém ficou aqui: barricada, munição, mapa na parede
		sacos(I, CFrame.new(l * 22, Y, z0 + 7.2) * CFrame.Angles(0, math.rad(l * 90), 0), 3.4, 3); Moveis.caixote(I, q(20.4, z0 + 1.7, 0), 2.6, 1.4, 1.8, false, AMARELO, AB, "municao"); em(o.mod.armas, l * 23.6, Y + 0.05, z0 + 3); em(o.mod.curas, l * 24, Y + 0.05, z0 + 11.4)
	elseif queimada then for _ = 1, 9 do local w = r(0.8, 2.4); V(r(15, 23), Y + 0.03, r(z0 + 1, z0 + 10), w, r(0.2, 0.7), r(0.6, 1.8), CARVAO, M.Slate) end; o.ninho(l * 21.5, Y + 0.05, z0 + 7, true)
	else em(o.mod.suprimentos, l * 22.4, Y + 0.05, z0 + 10.6) end
	em(o.mod.suprimentos, l * 29.4, Y + 0.05, z0 + 9.6); if k == 2 then o.ninho(l * 31, Y + 0.05, z0 + 17, false) end
end

local function vila(o: Obra)
	local S, V, r, onde, em, ninho, I, AB = o.S, o.V, o.r, o.onde, o.em, o.ninho, o.mod.inclinado, o.mod.abrir
	V(-56, 0, 0, 112, 0.08, 76, hex("#77784e"), M.Grass); V(-7, 0, 0, 14, 0.12, 62, ASFALTO, M.Asphalt); for k = 0, 5 do V(-0.2, 0.12, 6 + k * 9.6, 0.4, 0.02, 4.6, AMARELO) end; for _, x in { -7.6, 7 } do V(x, 0, 1.4, 0.6, 0.34, 60, CONCRETO, M.Concrete) end
	-- muro com faixa verde, pórtico e portão de grade
	for _, w in { { -56, 0.6, 47, 0.8 }, { 9, 0.6, 47, 0.8 }, { -56, 1.4, 0.8, 73.8 }, { 55.2, 1.4, 0.8, 73.8 }, { -56, 75.2, 112, 0.8 } } do
		S(w[1], 0, w[2], w[3], 7, w[4], REBOCO, M.Plaster); V(w[1] - 0.06, 0, w[2] - 0.06, w[3] + 0.12, 1.4, w[4] + 0.12, OLIVA, M.Plaster); V(w[1] - 0.15, 7, w[2] - 0.15, w[3] + 0.3, 0.3, w[4] + 0.3, CONCRETO, M.Concrete)
	end
	for _, x in { -9, 7.2 } do S(x, 0, 0.2, 1.8, 11, 1.8, OLIVA, M.Concrete); V(x - 0.2, 11, 0, 2.2, 0.4, 2.2, CONCRETO, M.Concrete) end
	V(-9, 8.6, 0.5, 18, 2.6, 0.8, OLIVA_ESC, M.Metal); Letras.escrever(o.mod.visual, "VILA MILITAR", 0, 9.9, 0.38, 0.32, 0.12, -1, BRANCO)
	Portas.porta(AB, onde(7.15, 0.12, 1.1, 180), 14.3, 7.6, "grade", OLIVA_ESC, { dupla = true, aberta = true, nome = "Portão da vila" })
	-- guarita
	S(9.4, 0, 2.4, 7, 0.4, 7, CONCRETO, M.Concrete); o.parede(true, 9.4, 16.4, 2.4, 0.4, 7.6, {}, REBOCO, 0.4, M.Plaster); o.parede(true, 9.4, 16.4, 9, 0.4, 7.6, { { 11, 14.2, 0, 6.8 } }, REBOCO, 0.4, M.Plaster); o.parede(false, 2.8, 9, 9.4, 0.4, 7.6, { { 3.6, 7.6, 3, 6 } }, REBOCO, 0.4, M.Plaster); o.parede(false, 2.8, 9, 16, 0.4, 7.6, {}, REBOCO, 0.4, M.Plaster); S(8.9, 8, 1.9, 8, 0.4, 8, OLIVA, M.Concrete); V(9.56, 3.4, 3.6, 0.1, 3, 4, VIDRO, M.Glass)
	Portas.porta(AB, onde(11.05, 0.4, 9.2, 0), 3.1, 6.75, "ferro", OLIVA, { nome = "Porta da guarita" }); S(9.8, 3.1, 3.4, 1, 0.3, 2.6, MADEIRA, M.Wood); Moveis.gaveteiro(I, onde(14.9, 0.4, 4.6, -90), AB, "Gaveta da guarita", "arquivo", 2.4, 3.2, 1.7, 3, FERRO_CL, M.Metal); em(o.mod.suprimentos, 12.6, 0.45, 5); em(o.mod.luzes, 12.8, 6.8, 6)
	casa(o, -1, 11, 1); casa(o, 1, 13, 2); casa(o, -1, 38, 4); casa(o, 1, 40, 3)
	-- carros dos moradores, canteiros e árvores
	o.carro("seda", "aberto", hex("#7a8b94"), 4, 0.12, 33, false, -1, true); o.carro("picape", "queimado", hex("#5c6339"), -3.6, 0.12, 53, false, 1, true)
	for _, p in { { 48.6, 36.6 }, { -48, 35.4 }, { -11, 36 }, { 50, 66 } } do
		local _, T = pincel(I, onde(p[1], 0, p[2], r(0, 360))); S(p[1] - 0.6, 0, p[2] - 0.6, 1.2, 9, 1.2, hex("#4a3a2c"), M.Wood); T(1.5, 9, 0, 0.7, 4.6, 0.7, hex("#4a3a2c"), M.Wood, 0, 0, -36); T(-1.4, 9.3, 0.4, 0.7, 4.6, 0.7, hex("#4a3a2c"), M.Wood, 0, 0, 34); for k = 0, 2 do T((k - 1) * 2.6, 12 + k % 2, (k - 1) * 0.8, 4.6, 3, 4.4, GRAMA:Lerp(MAD_ESC, 0.1 + k * 0.1), M.Grass, 0, k * 27, 0) end
	end
	for _ = 1, 46 do local s = if r(0, 1) < 0.5 then -1 else 1; V(s * r(39, 54), 0.08, r(3, 72), r(0.4, 1.2), r(0.4, 1.3), r(0.4, 1.2), GRAMA, M.Grass) end
	-- caixa-d'água: plataforma a 22, escada do lado da rua interna
	do
		local cx, cz, T = 0, 68.6, 22
		for _, x in { -3.6, 3 } do for _, z in { -3.6, 3 } do S(cx + x, 0, cz + z, 0.6, T, 0.6, OLIVA, M.Metal); V(cx + x - 0.4, 0, cz + z - 0.4, 1.4, 0.7, 1.4, CONCRETO, M.Concrete) end end
		local _, P = pincel(I, CFrame.new(cx, 0, cz)); for k = 0, 2 do for _, s in { -1, 1 } do for _, z in { -3.3, 3.3 } do P(0, 4 + k * 7, z, 9, 0.2, 0.2, FERRO, M.Metal, 0, 0, s * 44) end; P(s * 3.3, 4 + k * 7, 0, 0.2, 0.2, 9, FERRO, M.Metal, s * 44, 0, 0) end end
		S(cx - 5.8, T, cz - 5.8, 11.6, 0.4, 11.6, FERRO_CL, M.DiamondPlate)
		for _, e in { { -5.8, 5.6, 11.6, 0.2 }, { -5.8, -5.6, 0.2, 11.2 }, { 5.6, -5.6, 0.2, 11.2 }, { -5.8, -5.8, 4.4, 0.2 }, { 1.4, -5.8, 4.4, 0.2 } } do for _, y in { 1.4, 2.8 } do S(cx + e[1], T + 0.4 + y, cz + e[2], e[3], 0.2, e[4], AMARELO, M.Metal) end end
		local B, D = pincel(I, CFrame.new(cx, T + 0.4, cz + 0.8)); cilindro(B, 0, 4.2, 0, 3.4, 7.4, "y", OLIVA_CL, M.Metal); cilindro(D, 0, 8.2, 0, 2.4, 0.8, "y", OLIVA, M.Metal); for _, y in { 1, 4.2, 7.4 } do cilindro(D, 0, y, 0, 3.5, 0.24, "y", OLIVA, M.Metal) end; D(0, 5.4, -3.5, 3.4, 2, 0.14, BRANCO); D(0, 5.4, -3.6, 2.2, 0.5, 0.08, VERMELHO); D(0, 5.4, -3.6, 0.5, 1.6, 0.08, VERMELHO)
		table.insert(o.mod.escadas, { o = Vector3.new(cx - 1, 0.1, cz - 7.9), s = Vector3.new(2, T + 1.4, 2), c = FERRO, mat = M.Metal }); em(o.mod.armas, 4.4, T + 0.45, cz + 4.4); em(o.mod.suprimentos, -4.4, T + 0.45, cz - 4.2); em(o.mod.luzes, 0, T - 2, cz)
	end
	-- campinho e balanço nos fundos
	V(-54, 0.08, 62.4, 40, 0.03, 12, hex("#8a7a55"), M.Ground); for _, x in { -52.6, -16 } do for _, z in { 65.4, 71.4 } do S(x, 0, z, 0.3, 4.4, 0.3, BRANCO, M.Metal) end; V(x, 4.3, 65.4, 0.3, 0.3, 6.3, BRANCO, M.Metal) end; do local _, P = pincel(I, CFrame.new(-30, 0.7, 67)); P(0, 0, 0, 1.1, 1.1, 1.1, BRANCO, nil, 30, 20, 0); P(0, 0, 0, 1.1, 1.1, 1.1, PRETO, nil, 10, 60, 40) end
	do local C, Q = pincel(I, onde(30, 0.08, 69, 0)); C(0, 7.6, 0, 9, 0.3, 0.3, AZUL, M.Metal); for _, x in { -4.4, 4.4 } do for _, s in { -1, 1 } do C(x, 3.8, s * 1.4, 0.3, 7.9, 0.3, AZUL, M.Metal, -s * 20, 0, 0) end end; for _, x in { -2, 2 } do for _, s in { -0.7, 0.7 } do Q(x + s, 4.8, 0, 0.06, 5.6, 0.06, PRETO) end; Q(x, 2, 0, 1.7, 0.16, 0.8, MADEIRA, M.Wood) end end
	em(o.mod.curas, 40, 0.14, 71); ninho(-32, 0.14, 71, true); ninho(0, 0.18, 24, false); ninho(48, 0.14, 26, false)
end

-- ===================== o campo de evacuação =====================
-- ônibus de 30 x 9 no eixo X, frente para +X; dá para entrar pela porta da frente (lado -Z) e sair por trás
local function onibus(o: Obra, x0: number, z0: number)
	local S, V, I, r = o.S, o.V, o.mod.inclinado, o.r
	local C, L, W, F, T = hex("#d8d2bd"), 30, 9, 1.5, 9.4
	S(x0, 1, z0, L, 0.5, W, FERRO, M.Metal); V(x0, 1.5, z0 + 0.3, L, 0.04, W - 0.6, hex("#55585a"), M.DiamondPlate); S(x0, T - 0.4, z0, L, 0.4, W, C, M.Metal); V(x0 + 3, T, z0 + 1.5, 6, 0.5, 6, FERRO_CL, M.Metal)
	-- lados: chapa, vidro (uns quebrados), colunas; do lado -Z a porta fica perto da frente
	for _, z in { z0, z0 + W - 0.3 } do
		local fim = if z == z0 then L - 6.4 else L
		S(x0, F, z, fim, 2.7, 0.3, C, M.Metal); S(x0, 7.6, z, L, T - 8, 0.3, C, M.Metal); V(x0, F + 1.2, z - 0.05, fim, 0.7, 0.4, OLIVA, M.Metal)
		for k = 0, 8 do local a = k * 3.55; if a < fim - 0.3 then S(x0 + a, 4.2, z, 0.35, 3.4, 0.3, C, M.Metal); if a + 3.5 <= fim and r(0, 1) < 0.72 then S(x0 + a + 0.35, 4.2, z + 0.1, 3.2, 3.4, 0.1, VIDRO, M.Glass) end end end
	end
	S(x0 + L - 6.4, F, z0, 0.4, 6.1, 0.3, C, M.Metal); S(x0 + L - 2.4, F, z0, 2.4, 6.1, 0.3, C, M.Metal); S(x0 + L - 6, 0.12, z0 - 1.7, 3.6, 0.7, 1.7, FERRO_CL, M.DiamondPlate)
	-- frente e traseira (com a porta de emergência aberta)
	S(x0 + L - 0.3, F, z0 + 0.3, 0.3, 2.7, W - 0.6, C, M.Metal); S(x0 + L - 0.3, 4.2, z0 + 0.3, 0.12, 3.4, W - 0.6, VIDRO, M.Glass); S(x0 + L - 0.3, 7.6, z0 + 0.3, 0.3, 1.4, W - 0.6, C, M.Metal); V(x0 + L, 7.8, z0 + 1.4, 0.1, 1, W - 2.8, PRETO, M.Metal); V(x0 + L, 1, z0, 0.6, 1.1, W, FERRO, M.Metal); for _, z in { z0 + 0.7, z0 + W - 2.1 } do V(x0 + L, 2.4, z, 0.14, 0.9, 1.4, hex("#efe6c0"), M.Glass) end
	S(x0, F, z0 + 0.3, 0.3, T - F - 0.4, 2.3, C, M.Metal); S(x0, F, z0 + W - 2.6, 0.3, T - F - 0.4, 2.3, C, M.Metal); V(x0 - 3.6, F + 0.1, z0 + 2.4, 3.6, 6.6, 0.24, C, M.Metal); S(x0 - 1.9, 0.12, z0 + 2.6, 1.9, 0.7, 3.8, MADEIRA, M.Wood)
	-- rodas, letreiro, bancos em duas filas com corredor no meio, volante
	local B, P = pincel(I, CFrame.new(x0, 0, z0))
	for _, a in { 5.6, 23 } do for _, z in { 0.1, W - 0.1 } do cilindro(P, a, 1.3, z, 1.3, 0.8, "z", PRETO); cilindro(P, a, 1.3, if z < 1 then z - 0.36 else z + 0.36, 0.7, 0.14, "z", CROMO, M.Metal) end end
	V(x0 + 2.4, 7.75, z0 - 0.12, 19, 1.1, 0.14, OLIVA_ESC, M.Metal); Letras.escrever(o.mod.visual, "EVACUACAO", x0 + 11.9, 8.3, z0 - 0.18, 0.17, 0.06, -1, AMARELO)
	for k = 0, 5 do for _, z in { 1.45, W - 1.45 } do if not (k == 3 and z > 4) then B(2.6 + k * 3.5, F + 1.3, z, 1.6, 0.5, 2.2, AZUL, M.Fabric); B(1.7 + k * 3.5, F + 2.7, z, 0.4, 3, 2.2, AZUL:Lerp(PRETO, 0.15), M.Fabric); P(2.6 + k * 3.5, F + 0.55, z, 0.9, 1.1, 1.4, FERRO, M.Metal) end end end
	B(26.4, F + 1.3, W - 2.2, 1.8, 0.5, 2, PRETO); B(25.4, F + 2.7, W - 2.2, 0.4, 3, 2, PRETO); P(28.6, F + 1.4, W - 2.4, 1.6, 2.6, 3.4, FERRO, M.Metal); cilindro(P, 27.6, F + 3, W - 2.2, 0.9, 0.16, "x", PRETO)
	for _, z in { 3.1, W - 3.1 } do P(12, 8.5, z, 23, 0.12, 0.12, AMARELO, M.Metal) end
	mala(I, CFrame.new(x0 + 13.4, F + 0.04, z0 + 7), VERMELHO, false); mala(I, CFrame.new(x0 + 8, F + 0.04, z0 + 4.4) * CFrame.Angles(0, 0.5, 0), hex("#7a5a3a"), true)
	Moveis.papelao(I, CFrame.new(x0 + 22.4, F + 0.04, z0 + 7.2) * CFrame.Angles(0, math.pi, 0), o.mod.abrir, 2, 1.4, 1.6, "cozinha"); o.em(o.mod.suprimentos, x0 + 18, F + 0.08, z0 + 4.5); o.em(o.mod.luzes, x0 + 15, 7.6, z0 + 4.5); o.ninho(x0 + 4.4, F + 0.05, z0 + 4.5, false)
end

local function campo(o: Obra)
	local S, V, r, onde, em, ninho, I, AB = o.S, o.V, o.r, o.onde, o.em, o.ninho, o.mod.inclinado, o.mod.abrir
	V(-55, 0, 0, 110, 0.1, 72, hex("#7d7050"), M.Ground); V(-8, 0.1, 0, 16, 0.03, 21, hex("#6a5d44"), M.Ground); for _ = 1, 40 do local w = r(2, 7); V(r(-52, 45), 0.1, r(5, 62), w, 0.015 + r(0, 0.02), r(1.5, 5), (if r(0, 1) < 0.5 then GRAMA else TERRA), M.Ground) end
	for _, x in { -3.4, 2.2 } do V(x, 0.13, 0, 1.2, 0.03, 20, hex("#50452f"), M.Ground) end -- trilhos de pneu
	-- cerco de gabiões, com o rombo por onde eles entraram
	gabiao(o, -55, 0.6, 45, 3, 5.4, true); gabiao(o, 10, 0.6, 45, 3, 5.4, true); gabiao(o, -55, 3.6, 3, 68, 5.4, true); gabiao(o, 52, 3.6, 3, 68, 5.4, true); gabiao(o, -52, 68.6, 86, 3, 5.4, true); gabiao(o, 44, 68.6, 8, 3, 5.4, true)
	do local B, P = pincel(I, onde(39, 0, 70, 0)); for k, p in { { -3.4, 0.6, -1, 2.6, 1.2, 2.4, 14 }, { 3.6, 0.5, 1.4, 2.4, 1, 2.4, -20 } } do B(p[1], p[2], p[3], p[4], p[5], p[6], if k == 1 then TERRA else hex("#a89a78"), M.Ground, 0, p[7], 8) end; for k = 0, 5 do P(r(-4, 4), 0.2, r(-5, 1.6), r(0.6, 1.8), 0.4, r(0.6, 1.8), TERRA, M.Ground, 0, r(0, 90), 0) end; P(-1, 0.5, -4, 5.5, 0.08, 0.1, FERRO_CL, M.Metal, 0, 30, 8) end; ninho(39, 0.12, 63.6, true)
	-- entrada: letreiro, cancela erguida, ninhos de sacos
	for _, x in { -9.6, 8.8 } do S(x, 0, 1.4, 0.8, 12, 0.8, FERRO, M.Metal) end; V(-9.6, 9.4, 1.3, 19.2, 2.8, 0.4, OLIVA_ESC, M.Metal); Letras.escrever(o.mod.visual, "CAMPO DE EVACUACAO", 0, 10.8, 1.22, 0.26, 0.1, -1, BRANCO); cancela(I, onde(-8.6, 0.1, 5.4, 0), 15, 74)
	sacos(I, onde(-13, 0.1, 8.4, 0), 6, 4); sacos(I, onde(13, 0.1, 8.4, 0), 6, 4); sacos(I, onde(16.4, 0.1, 6.2, 90), 4, 4); Moveis.caixote(I, onde(12, 0.1, 5.2, 180), 2.8, 1.6, 1.9, false, AMARELO, AB, "municao")
	holofote(I, onde(-22, 0.1, 7, 30), 17); holofote(I, onde(27, 0.1, 7, -30), 17); em(o.mod.luzes, -20, 14, 10); em(o.mod.luzes, 25, 14, 10)
	onibus(o, -16, 22)
	-- a fila: grades de contenção, mesa da triagem, malas largadas
	for k, p in { { -9, 12.4, 0 }, { -14.4, 12.4, 0 }, { -9, 17.6, 0 }, { -14.4, 18, 14 }, { 2, 16.4, 82 } } do
		local B, P = pincel(I, onde(p[1], 0.1, p[2], p[3])); if k == 4 then continue end; for _, y in { 0.5, 2, 3.6 } do B(0, y, 0, 5.1, 0.2, 0.26, CROMO, M.Metal) end; for n = 0, 8 do P(-2.4 + n * 0.6, 2, 0, 0.12, 3.2, 0.12, FERRO_CL, M.Metal) end; for _, x in { -2.3, 2.3 } do P(x, 0.12, 0, 0.3, 0.2, 2, FERRO, M.Metal) end
	end
	Moveis.mesa(I, onde(-19.6, 0.1, 13.6, 90), 5, 2.4, OLIVA); Moveis.cadeira(I, onde(-22.4, 0.1, 14.4, 90), OLIVA, false); Moveis.cadeira(I, onde(-21.6, 0.1, 18.6, 60), OLIVA, true); for k = 0, 3 do local _, P = pincel(I, onde(-19.6, 3.08, 12 + k * 1.1, k * 23)); P(0, 0.02, 0, 0.9, 0.03, 1.2, BRANCO) end
	local CORES = { VERMELHO, AZUL, hex("#7a5a3a"), hex("#5a4a6a"), OLIVA_CL, hex("#c08a3a") }
	for k = 1, 11 do mala(I, onde(if k < 8 then r(-14, 5) else r(17, 22), 0.1, if k < 8 then r(18.6, 20) else r(22, 30), r(0, 360)), CORES[k % 6 + 1], r(0, 1) < 0.55) end; pinga(r, V, -16, 18, 6, 21, 0.14, 26, BRANCO)
	for _, p in { { -27, 9.2, "TRIAGEM", VERMELHO }, { 5.6, 20, "EMBARQUE", OLIVA } } :: { { any } } do local x, z, t = p[1] :: number, p[2] :: number, p[3] :: string; local w = Letras.largura(t) * 0.18 + 1; S(x - 0.15, 0, z, 0.3, 6.6, 0.3, FERRO, M.Metal); V(x - w / 2, 5, z - 0.14, w, 1.7, 0.14, p[4] :: Color3, M.Metal); Letras.escrever(o.mod.visual, t, x, 5.85, z - 0.2, 0.18, 0.06, -1, BRANCO) end
	-- barraca da triagem e a da quarentena (cercada de fita)
	Moveis.barracaSaude(I, onde(-38, 0.1, 22, 90), r); Moveis.carrinhoRemedio(I, onde(-26.2, 0.1, 27, 90), AB, VERMELHO); Moveis.caixote(I, onde(-29.4, 0.1, 15.6, 0), 2.6, 1.6, 1.8, false, VERMELHO, AB, "caixa_hosp"); em(o.mod.curas, -32, 0.15, 22); em(o.mod.curas, -41, 0.15, 21.6); em(o.mod.luzes, -38, 8, 22)
	Moveis.barracaSaude(I, onde(-38, 0.1, 52, 90), r); em(o.mod.curas, -40, 0.15, 52); em(o.mod.luzes, -38, 8, 52); ninho(-33, 0.15, 52, true); Moveis.caixote(I, onde(-46, 0.1, 58.4, 90), 2.6, 1.6, 1.8, false, VERMELHO, AB, "farmacia")
	for k = 0, 4 do local z = 39.5 + k * 6; S(-24.6, 0, z, 0.3, 4, 0.3, AMARELO, M.Metal); if k < 4 and k ~= 2 then for _, y in { 2, 3.6 } do V(-24.5, y, z, 0.1, 0.35, 6, AMARELO, M.Fabric) end end end; V(-24.7, 4, 47, 0.14, 2, 4.4, AMARELO, M.Metal); V(-24.8, 4.4, 48, 0.1, 1.2, 0.4, PRETO); V(-24.8, 4.4, 49.8, 0.1, 1.2, 0.4, PRETO)
	-- barracas de dormir
	for k = 0, 2 do local z = 15 + k * 14.4; Moveis.barraca(I, onde(43, 0.1, z, -90), k + 1, r); em(if k == 1 then o.mod.curas else o.mod.suprimentos, 41, 0.15, z) end; ninho(33, 0.15, 36.6, false)
	do local _, P = pincel(I, onde(31.4, 0.1, 22, 0)); for k = 0, 5 do P(math.sin(k) * 1.4, 0.2, math.cos(k) * 1.4, 0.8, 0.6, 0.8, CONC_ESC, M.Slate, 0, k * 40, 0) end; for k = 0, 2 do P(0, 0.4, 0, 0.3, 0.3, 2.2, CARVAO, M.Wood, 12, k * 60, 0) end end
	-- refeitório: lona em cima de postes, mesas do rancho e mantimentos
	do
		for _, x in { -14, -0.4, 13.2 } do for _, z in { 46, 61.6 } do S(x, 0, z, 0.5, 8.4, 0.5, MAD_ESC, M.Wood) end end
		local T = pincel(I, CFrame.new(-0.1, 9.9, 54)); for k = 0, 3 do for _, s in { -1, 1 } do T(-10.6 + k * 7.1, 0, s * 4.5, 7.06, 0.2, 9.6, if (k + s) % 2 == 0 then OLIVA else OLIVA_CL, M.Fabric, s * 17, 0, 0) end end
		Moveis.mesaRancho(I, onde(-6.6, 0.1, 51, 0), 9, r); Moveis.mesaRancho(I, onde(6.6, 0.1, 51.6, 4), 9, r); Moveis.estante(I, onde(-8, 0.1, 60, 180), "latas", r); Moveis.estante(I, onde(0, 0.1, 60, 180), "agua", r); Moveis.sacos(I, onde(10, 0.1, 60, 0), 5)
		Moveis.papelao(I, onde(5.2, 0.1, 57.6, 160), AB, 2.4, 1.6, 1.9, "cozinha"); Moveis.papelao(I, onde(-12.4, 0.1, 57, 90), AB, 2.4, 1.6, 1.9, "cozinha"); em(o.mod.suprimentos, -3, 0.15, 56.6); em(o.mod.suprimentos, 0.4, 0.15, 48); em(o.mod.luzes, 0, 8, 54)
	end
	-- fardo que caiu de paraquedas
	do
		local B, P = pincel(I, onde(-9, 0.1, 38.4, 24)); B(0, 0.25, 0, 5.6, 0.5, 4.6, MADEIRA, M.Wood); B(-0.6, 2.2, 0, 3.8, 3.4, 4, OLIVA, M.Wood); for _, z in { -1.2, 1.2 } do P(-0.6, 2.2, z, 3.9, 3.5, 0.3, BRANCO, M.Fabric) end
		for k = 0, 4 do P(6 + k * 1.3, 0.5 + (k % 2) * 0.35, -2 + k * 1.1, 3.6, 0.14, 4.4, if k % 2 == 0 then hex("#c9682e") else BRANCO, M.Fabric, 6 - k * 3, k * 16, -8 + k * 5) end; for k = 0, 3 do P(3, 1.6, -1.4 + k, 5, 0.06, 0.06, BRANCO, nil, 0, k * 6 - 8, -24) end
		Moveis.caixote(I, onde(-14.6, 0.1, 37, 40), 2.8, 1.6, 1.9, false, AMARELO, AB, "municao"); em(o.mod.armas, -5, 0.15, 42.4)
	end
	Moveis.blindado(I, onde(24, 0.1, 46.4, 200))
	-- banheiros químicos
	for k = 0, 2 do
		local x = 17 + k * 4.8; local c = if k == 1 then hex("#4f7a68") else AZUL
		S(x, 0.1, 62.4, 4.4, 0.3, 4.6, FERRO, M.Metal); S(x, 0.4, 66.7, 4.4, 7.6, 0.3, c, M.Plastic); for _, a in { x, x + 4.1 } do S(a, 0.4, 62.7, 0.3, 7.6, 4, c, M.Plastic) end; S(x, 0.4, 62.4, 0.5, 7.6, 0.3, c, M.Plastic); S(x + 3.9, 0.4, 62.4, 0.5, 7.6, 0.3, c, M.Plastic); S(x - 0.1, 8, 62.3, 4.6, 0.3, 4.8, BRANCO, M.Plastic); S(x + 0.3, 0.4, 65.4, 3.8, 1.7, 1.3, BRANCO, M.Plastic); V(x + 1.6, 2.1, 65.6, 1.2, 0.06, 0.9, PRETO)
		Portas.porta(AB, onde(x + 0.55, 0.4, 62.55, 0), 3.3, 7.3, "ferro", c:Lerp(BRANCO, 0.15), { nome = "Banheiro", aberta = k == 2 }); if k == 0 then em(o.mod.suprimentos, x + 2.2, 0.45, 64.2) end
	end
	for k = 0, 4 do cone(I, onde(9.4 + k * 1.7, 0.1, 12 + k * 1.4, 0)) end; ninho(-19, 0.15, 63, false); em(o.mod.suprimentos, 22, 0.15, 15)
end

-- ===================== o clube de tiro =====================
local PAINEIS = { CFrame.new(-16, 0.4, 24) * CFrame.Angles(0, math.pi, 0), CFrame.new(-6, 0.4, 24) * CFrame.Angles(0, math.pi, 0) }
local ESTANTE = CFrame.new(20.5, 0.4, 24) * CFrame.Angles(0, math.pi, 0)

-- onde pendurar arma (o sistema Vila liga no Suportes)
function VilaModelo.suportes(): { Suporte }
	local L: { Suporte } = {}
	for n, q in PAINEIS do for k, cf in Moveis.vagasPistola(q) do table.insert(L, { cf = cf, jeito = "gancho", nasce = (k + n * 3) % 6 == 0 }) end end
	for k, cf in Moveis.vagasFuzil(ESTANTE) do table.insert(L, { cf = cf, jeito = "pe", nasce = k == 2 or k == 5 }) end
	return L
end

local function clube(o: Obra)
	local S, V, r, onde, em, ninho, I, AB = o.S, o.V, o.r, o.onde, o.em, o.ninho, o.mod.inclinado, o.mod.abrir
	local Y, H, TIJ = 0.4, 10, hex("#8c5a46")
	S(-30, 0, 1, 60, Y, 24, CONCRETO, M.Concrete); V(-30, 0, 0, 60, 0.12, 1, CONCRETO, M.Concrete); S(-4, 0, 0, 8, 0.2, 1, CONCRETO, M.Concrete); V(-30, 0, 25, 60, 0.12, 41, hex("#847b62"), M.Ground)
	o.parede(true, -30, 30, 1, Y, H, { { -22, -11, 2.6, 7.4 }, { -3.2, 3.2, 0, 7.8 }, { 16, 25, 5, 7.6 } }, TIJ, 0.8); o.parede(true, -30, 30, 24.2, Y, H, { { 6.4, 10, 0, 7 } }, TIJ, 0.8)
	for _, x in { -30, 29.2 } do o.parede(false, 1.8, 24.2, x, Y, H, {}, TIJ, 0.8) end; o.parede(false, 1.8, 24.2, 12, Y, H, { { 9, 13, 0, 7.2 } }, INTERNA, 0.6, M.Plaster)
	S(-30.4, Y + H, 0.6, 60.8, 0.5, 24.8, CONC_ESC, M.Concrete); for _, e in { { -30.4, 0.6, 60.8, 0.6 }, { -30.4, 24.8, 60.8, 0.6 }, { -30.4, 1.2, 0.6, 23.6 }, { 29.8, 1.2, 0.6, 23.6 } } do S(e[1], Y + H + 0.5, e[2], e[3], 1.4, e[4], TIJ, M.Brick) end; S(16, Y + H + 0.5, 10, 6, 2.6, 5, FERRO_CL, M.Metal)
	-- fachada: vitrine com grade, letreiro e o alvo
	V(-22, Y + 2.6, 1.3, 11, 4.8, 0.12, VIDRO, M.Glass); for k = 0, 9 do V(-21.6 + k * 1.15, Y + 2.6, 0.9, 0.16, 4.8, 0.16, FERRO, M.Metal) end; for k = 0, 7 do V(16.4 + k * 1.15, Y + 5, 0.9, 0.16, 2.6, 0.16, FERRO, M.Metal) end; V(16, Y + 5, 1.3, 9, 2.6, 0.12, VIDRO, M.Glass)
	V(-26, 8.5, 0.6, 38, 2.4, 0.4, OLIVA_ESC, M.Metal); Letras.escrever(o.mod.visual, "CLUBE DE TIRO", -6, 9.7, 0.5, 0.34, 0.12, -1, BRANCO)
	do local _, P = pincel(I, CFrame.new(19, 13.6, 0.6)); for k, c in { BRANCO, VERMELHO, BRANCO, VERMELHO } do cilindro(P, 0, 0, -k * 0.07, 3.2 - k * 0.75, 0.2, "z", c, M.Metal) end end
	Portas.porta(AB, onde(-3.15, Y, 1.4, 0), 6.3, 7.75, "vidro", OLIVA_ESC, { dupla = true, nome = "Porta do clube" }); Portas.porta(AB, onde(12.3, Y, 12.95, 90), 3.9, 7.15, "blindada", FERRO, { nome = "Porta do cofre de armas" }); Portas.porta(AB, onde(6.45, Y, 24.6, 0), 3.5, 6.95, "corta_fogo", VERMELHO, { nome = "Saída para o estande" })
	-- loja: balcão de vidro, painéis com as pistolas, prateleiras
	V(-29.2, Y, 1.8, 41.2, 0.03, 22.4, hex("#6f5a42"), M.WoodPlanks); S(-24, Y, 16, 27, 2.6, 2, MAD_ESC, M.Wood); S(-24, Y + 2.6, 16, 27, 0.9, 2, VIDRO, M.Glass); V(-24.1, Y + 3.5, 15.9, 27.2, 0.14, 2.2, CROMO, M.Metal); for k = 0, 6 do V(-23 + k * 3.7, Y + 2.62, 16.5, 1.6, 0.24, 0.8, if k % 2 == 0 then FERRO else OLIVA, M.Metal) end
	for _, q in PAINEIS do Moveis.painelPistolas(I, q) end; Moveis.registradora(I, onde(-1.4 + 2.6, Y + 3.64, 17, 180), AB)
	Moveis.estante(I, onde(-26, Y, 5.6, 90), "caixas", r); Moveis.papelao(I, onde(-22.4, Y, 12, 0), AB, 2.4, 1.6, 1.9, "municao"); Moveis.sofa(I, onde(-15.6, Y, 3.6, 0), OLIVA); Moveis.mural(I, onde(11.94, Y, 5, -90), r); Moveis.armario(I, onde(10.8, Y, 20.4, -90), false, r, AB, nil, "armario"); Moveis.extintor(I, onde(5, Y, 1.9, 0))
	do local B, P = pincel(I, onde(-8.6, Y, 9.6, 0)); B(0, 1.5, 0, 3.4, 3, 3.4, MADEIRA, M.Wood); for k = 0, 4 do P(-1.1 + (k % 3) * 1.1, 3.4, -0.8 + math.floor(k / 3) * 1.4, 0.8, 0.8, 0.8, if k % 2 == 0 then AMARELO else OLIVA, M.Fabric, 0, k * 17, 0) end end
	for _, x in { -20, -4 } do Moveis.luminaria(I, onde(x, Y + H, 9, 0), true) end; em(o.mod.luzes, -18, 9, 10); em(o.mod.luzes, 2, 9, 12); em(o.mod.suprimentos, 5, Y + 0.05, 12); em(o.mod.suprimentos, -20, Y + 0.05, 21); ninho(-2, Y + 0.05, 7, false); ninho(-26, Y + 0.05, 21, false)
	-- sala do cofre
	V(12.6, Y, 1.8, 16.6, 0.03, 22.4, hex("#5a5c58"), M.Concrete); Moveis.estanteFuzis(I, ESTANTE); Moveis.bancadaArmeiro(I, onde(20.4, Y, 3.4, 0)); Moveis.cofre(I, onde(27.8, Y, 9, -90), AB); Moveis.caixote(I, onde(27.4, Y, 14.4, -90), 2.8, 1.6, 1.9, false, AMARELO, AB, "municao"); Moveis.caixote(I, onde(14.2, Y, 18.6, 90), 2.8, 1.6, 1.9, false, AMARELO, AB, "municao")
	Moveis.luminaria(I, onde(21, Y + H, 12, 0), true); em(o.mod.luzes, 21, 9, 13); em(o.mod.curas, 24.6, Y + 0.05, 18); ninho(20, Y + 0.05, 12, false)
	-- estande: cinco raias cobertas, bancada, alvos e barranco
	for _, x in { -30, 29.2 } do S(x, 0, 25, 0.8, 9, 41, CONCRETO, M.Concrete); V(x - 0.1, 9, 25, 1, 0.3, 41, CONC_ESC, M.Concrete) end; S(-29.2, 0, 65.2, 58.4, 11, 0.8, CONCRETO, M.Concrete)
	S(-29.2, 0, 25, 58.4, 0.3, 9.4, CONCRETO, M.Concrete); S(-29.2, 9.2, 25, 58.4, 0.4, 10.6, OLIVA, M.Metal)
	for k = 0, 5 do local x = -28.6 + k * 10.4; S(x, 0.3, 30.6, 0.4, 8.9, 4.6, OLIVA_CL, M.Metal); V(x - 0.1, 7.4, 30.5, 0.6, 1.2, 4.8, OLIVA_ESC, M.Metal) end
	for k = 0, 4 do
		local x = -28.2 + k * 10.4; S(x, 0.3, 33.6, 10, 2.8, 1.2, MADEIRA, M.Wood); V(x, 3.1, 33.4, 10, 0.16, 1.6, MAD_ESC, M.Wood)
		V(x + 3.9, 7.5, 34.9, 2.2, 1.5, 0.12, PRETO, M.Metal); Letras.escrever(o.mod.visual, tostring(k + 1), x + 5, 8.25, 34.85 - 4.5, 0.2, 0.08, -1, AMARELO); V(x + 3.9, 7.5, 30.45, 2.2, 1.5, 0.12, OLIVA_ESC, M.Metal)
		for _ = 1, 7 do V(r(x + 1, x + 9), 0.3, r(27, 33), 0.3, 0.1, 0.12, AMARELO, M.Metal) end -- cápsulas
		-- alvo de papelão em silhueta no poste, a distâncias diferentes; furos
		local d = ({ 46, 52, 41, 55, 49 })[k + 1]; local B, P = pincel(I, onde(x + 5, 0.12, d, if k == 3 then 14 else 0)); if k == 1 then B(0, 0.3, 1.6, 2.6, 0.3, 4.6, hex("#a88a5c"), M.Cardboard, 0, 20, 0) else
			for _, a in { -1.2, 1.2 } do B(a, 2.2, 0.2, 0.24, 4.4, 0.24, MAD_ESC, M.Wood) end; B(0, 3.9, 0, 2.6, 3, 0.14, hex("#c2a878"), M.Cardboard); B(0, 6, 0, 1.2, 1.3, 0.14, hex("#c2a878"), M.Cardboard); for n, c in { PRETO, BRANCO, VERMELHO } do cilindro(P, 0, 4, -0.06 - n * 0.02, 1.05 - n * 0.28, 0.06, "z", c) end; for _ = 1, 6 do P(r(-1, 1), r(2.8, 6.2), -0.14, 0.12, 0.12, 0.05, PRETO) end end
		V(x + 0.2, 0.12, 40 + (k % 2) * 6, 9.6, 0.02, 0.3, BRANCO)
	end
	for k = 0, 2 do S(-29.2, 0, 57.6 + k * 2.6, 58.4, 2.6 + k * 2.4, 7.6 - k * 2.6, TERRA:Lerp(GRAMA, k * 0.15), M.Ground) end; for _ = 1, 16 do V(r(-28, 26), 2.6, r(57.8, 59), r(0.5, 1.4), r(0.3, 0.9), r(0.4, 1), GRAMA, M.Grass) end; for k = 0, 2 do Moveis.pneu(I, onde(-24 + k * 21, 0.12, 56.4, 0), 1.2, 0.8, true) end
	Moveis.caixote(I, onde(-26, 0.3, 27.4, 0), 2.8, 1.6, 1.9, false, AMARELO, AB, "municao"); em(o.mod.armas, -4, 0.35, 28); em(o.mod.suprimentos, 16, 0.35, 28); em(o.mod.luzes, -14, 8, 29); em(o.mod.luzes, 14, 8, 29); ninho(0, 0.17, 50, true); em(o.mod.curas, 21, 0.17, 53)
end

function VilaModelo.montar(qual: string): FabricaModelo.Modelo
	local o = FabricaModelo.obra(if qual == "vila" then 4417 elseif qual == "campo" then 7321 else 1283)
	if qual == "vila" then vila(o) elseif qual == "campo" then campo(o) else clube(o) end
	Portas.limparVaos(o.mod.visual, o.mod.abrir)
	return o.mod
end

-- ===================== a barreira na rua =====================
-- no eixo da rua: x para os lados, z = distância do centro. Sempre sobra uma faixa de 12 para passar com qualquer veículo
function VilaModelo.barreira(): FabricaModelo.Modelo
	local o = FabricaModelo.obra(911)
	local S, V, r, onde, I, AB = o.S, o.V, o.r, o.onde, o.mod.inclinado, o.mod.abrir
	local Z = 604
	for _, p in { { -9.7, Z - 5 }, { -6.3, Z - 5.4 }, { 6.4, Z + 8 } } do S(p[1], 0.1, p[2], 3.2, 1, 2, CONCRETO, M.Concrete); S(p[1], 1.1, p[2] + 0.5, 3.2, 2, 1, CONCRETO, M.Concrete); for k = 0, 2 do V(p[1] + 0.2 + k * 1.05, 1.9, p[2] + 0.45, 0.6, 0.8, 1.1, if k % 2 == 0 then AMARELO else PRETO) end end
	V(-10, 0.1, Z - 1, 20, 0.03, 0.9, BRANCO); cancela(I, onde(10.8, 0.4, Z, 180), 11, 76); cancela(I, onde(-10.8, 0.4, Z, 0), 9, 70)
	-- guarita
	S(16.4, 0, Z - 3, 7, 0.4, 7, CONCRETO, M.Concrete); o.parede(true, 16.4, 23.4, Z - 3, 0.4, 7.8, { { 18, 21.8, 3, 6 } }, OLIVA_CL, 0.4, M.Plaster); o.parede(true, 16.4, 23.4, Z + 3.6, 0.4, 7.8, {}, OLIVA_CL, 0.4, M.Plaster); o.parede(false, Z - 2.6, Z + 3.6, 16.4, 0.4, 7.8, { { Z - 1.6, Z + 1.7, 0, 6.8 } }, OLIVA_CL, 0.4, M.Plaster); o.parede(false, Z - 2.6, Z + 3.6, 23, 0.4, 7.8, {}, OLIVA_CL, 0.4, M.Plaster); S(15.9, 8.2, Z - 3.5, 8, 0.4, 8, OLIVA_ESC, M.Concrete)
	V(18, 3.4, Z - 2.86, 3.8, 3, 0.1, VIDRO, M.Glass); Portas.porta(AB, onde(16.6, 0.4, Z + 1.65, 90), 3.2, 6.75, "ferro", OLIVA_ESC, { nome = "Porta da guarita" }); Moveis.gaveteiro(I, onde(22, 0.4, Z + 1, -90), AB, "Gaveta da guarita", "municao", 2.6, 3.2, 1.7, 3, OLIVA, M.Metal); V(16.8, 6.6, Z - 3.14, 6.2, 1.3, 0.12, VERMELHO, M.Metal); Letras.escrever(o.mod.visual, "PARE", 19.9, 7.25, Z - 3.2, 0.2, 0.06, -1, BRANCO)
	-- ninhos de sacos, placa, arame, tapete de pregos puxado de lado
	sacos(I, onde(-19, 0, Z - 5, 0), 7, 4); sacos(I, onde(-22.4, 0, Z - 2.2, 90), 4.4, 4); sacos(I, onde(19.6, 0, Z - 6.4, 0), 7, 4); Moveis.caixote(I, onde(-19.4, 0, Z - 1, 180), 2.8, 1.6, 1.9, false, AMARELO, AB, "municao"); holofote(I, onde(-19.6, 0, Z + 7, 160), 14)
	S(-25.2, 0, Z + 1, 0.4, 9, 0.4, FERRO, M.Metal); S(-15.4, 0, Z + 1, 0.4, 9, 0.4, FERRO, M.Metal); V(-25.4, 5.6, Z + 0.86, 10.6, 3, 0.16, OLIVA_ESC, M.Metal); Letras.escrever(o.mod.visual, "AREA", -20.1, 7.85, Z + 0.78, 0.2, 0.06, -1, AMARELO); Letras.escrever(o.mod.visual, "MILITAR", -20.1, 6.4, Z + 0.78, 0.2, 0.06, -1, BRANCO)
	do local _, P = pincel(I, onde(-7, 0.1, Z + 4, 24)); P(0, 0.06, 0, 6, 0.1, 1.2, PRETO); for k = 0, 9 do P(-2.7 + k * 0.6, 0.26, (k % 2) * 0.5 - 0.25, 0.1, 0.4, 0.1, CROMO, M.Metal) end end
	for k = 0, 5 do cone(I, onde(-9.4 + k * 0.6, 0.1, Z - 8 - k * 2.6, 0)) end; pinga(r, V, -9, 9, Z - 14, Z + 12, 0.13, 14, hex("#5a2a22"))
	return o.mod
end

return VilaModelo
