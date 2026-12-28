--!strict
-- O PARQUE DA ALEGRIA, na RUA DO MERCADO, entre o Mercadão e os apartamentos: castelinho de duas torres com ponte e
-- escorregadores, carrossel, balanços, gangorras, gira-gira, trepa-trepa, molas, barras, caixa de areia, manilhas,
-- fonte, lago com ponte e pedalinhos de cisne, árvores, mesas e bancos. É só passeio: não tem item nem zumbi.
-- 1 unidade = 1 stud; origem na beira da calçada, no meio do terreno; z cresce para dentro. Montado pelo sistema Predios.
local Letras = require(script.Parent.Letras)
local RuasModelo = require(script.Parent.RuasModelo)
local Moveis = require(script.Parent.MoveisModelo)
local FabricaModelo = require(script.Parent.FabricaModelo)

local ParqueModelo = {}

ParqueModelo.RUA = 2
ParqueModelo.LUGARES = { parque = { nome = "Parque", lado = -1, centro = 365, largura = 66, fundo = 78 } } :: { [string]: FabricaModelo.Lugar }

local hex = Color3.fromHex
local M = Enum.Material
local rad, sin, cos = math.rad, math.sin, math.cos
local PEDRA, CONCRETO, CONC_ESC, AREIA, TERRA = hex("#b3a78f"), hex("#9a948a"), hex("#6f6a62"), hex("#d3b97e"), hex("#6b5236")
local FERRO, FERRO_CL, CROMO, PRETO, BRANCO = hex("#3a3d41"), hex("#7d838a"), hex("#b4babf"), hex("#1c1d1f"), hex("#ece6d6")
local VERMELHO, AMARELO, AZUL, VERDE, LARANJA, ROXO, ROSA = hex("#c23a2e"), hex("#e0b030"), hex("#3a78a8"), hex("#4f8a4a"), hex("#d47a2c"), hex("#7a5290"), hex("#cc7a92")
local MADEIRA, MAD_ESC, TRONCO, GRAMA, SEBE, AGUA = hex("#9a6c40"), hex("#6a4a2c"), hex("#54402e"), hex("#66803e"), hex("#4a6a34"), hex("#5f9fb0")
local FOLHAS = { hex("#5f8a3a"), hex("#7a9a3e"), hex("#4f7a3a"), hex("#c9a234") }
local CORES = { VERMELHO, AMARELO, AZUL, VERDE, LARANJA, ROXO }
local cilindro, pincel = Moveis.cilindro, Moveis.pincel

function ParqueModelo.quadro(qual: string): (Vector3, number)
	local g = ParqueModelo.LUGARES[qual]
	return RuasModelo.ponto(ParqueModelo.RUA, g.lado * FabricaModelo.FRENTE, g.centro), RuasModelo.giro(ParqueModelo.RUA) + g.lado * math.pi / 2
end

type L = Moveis.Lista
type Bloco = (number, number, number, number, number, number, Color3, Enum.Material?, number?, number?, number?, boolean?) -> ()
-- cano reto de um ponto a outro
local function barra(B: Bloco, ax: number, ay: number, az: number, bx: number, by: number, bz: number, e: number, c: Color3, mat: Enum.Material?)
	local dx, dy, dz = bx - ax, by - ay, bz - az
	local plano = math.sqrt(dx * dx + dz * dz)
	B((ax + bx) / 2, (ay + by) / 2, (az + bz) / 2, e, e, math.sqrt(plano * plano + dy * dy), c, mat or M.Metal, -math.deg(math.atan2(dy, plano)), if plano < 0.01 then 0 else math.deg(math.atan2(dx, dz)), 0)
end

-- ============================== os brinquedos ==============================
local function balancos(I: L, q: CFrame)
	local S, V = pincel(I, q)
	for _, x in { -9, -3, 3, 9 } do for _, l in { -1, 1 } do barra(S, x, 0, l * 2.2, x, 9, 0, 0.36, if math.abs(x) > 5 then VERMELHO else AMARELO) end; V(x, 4.2, 0, 0.24, 0.24, 2.4, FERRO_CL, M.Metal); V(x, 9, 0, 0.8, 0.8, 0.8, AZUL, M.Metal) end
	cilindro(S, 0, 9, 0, 0.22, 18.6, "x", VERMELHO, M.Metal)
	for k, x in { -7.4, -4.7, -1.5, 1.5, 4.7, 7.4 } do -- quatro de tábua (parados em alturas diferentes do vaivém) e dois de bebê
		local a = ({ 0, 22, 0, 0, -16, 6 })[k]
		local cadeira = k == 3 or k == 4
		local _, B = pincel(I, q * CFrame.new(x, 8.8, 0) * CFrame.Angles(rad(a), 0, 0))
		local y = if cadeira then -5.6 else -6.6
		for _, l in { -0.75, 0.75 } do for n = 0, 5 do B(l, (n + 0.5) * y / 6, 0, 0.1, -y / 6 - 0.12, if n % 2 == 0 then 0.1 else 0.18, CROMO, M.Metal) end; V(x + l, 8.75, 0, 0.24, 0.3, 0.5, FERRO, M.Metal) end
		if cadeira then
			B(0, y, 0, 1.6, 0.2, 1.5, AZUL, M.Plastic); B(0, y + 0.9, -0.7, 1.6, 1.8, 0.16, AZUL, M.Plastic); for _, l in { -0.75, 0.75 } do B(l, y + 0.6, 0, 0.14, 1.1, 1.4, AZUL, M.Plastic) end; B(0, y + 1.1, 0.7, 1.6, 0.24, 0.2, AMARELO, M.Plastic)
		else
			B(0, y, 0, 1.9, 0.18, 0.9, MADEIRA, M.Wood); for _, l in { -0.5, 0.5 } do B(l, y + 0.1, 0, 0.16, 0.04, 0.92, MAD_ESC, M.Wood) end
		end
		V(x, 0.02, 0, 2.2, 0.03, 3.6, AREIA:Lerp(TERRA, 0.5), M.Sand) -- buraco gasto pelos pés
	end
end

local function gangorra(I: L, q: CFrame, cor: Color3, inclina: number)
	local S, V = pincel(I, q)
	for _, l in { -1, 1 } do barra(S, 0, 0, l * 0.9, 0, 2.2, l * 0.4, 0.3, FERRO) end; cilindro(V, 0, 2.2, 0, 0.24, 1.6, "z", CROMO, M.Metal)
	local T, P = pincel(I, q * CFrame.new(0, 2.3, 0) * CFrame.Angles(0, 0, rad(inclina)))
	T(0, 0.1, 0, 10, 0.26, 0.9, cor, M.Wood)
	for _, l in { -1, 1 } do
		P(l * 4.4, 0.34, 0, 1.3, 0.22, 1.3, AMARELO, M.Plastic); P(l * 3.3, 0.8, 0, 0.14, 1.2, 0.14, FERRO, M.Metal); P(l * 3.3, 1.4, 0, 0.16, 0.16, 1.4, VERMELHO, M.Plastic); P(l * 4.95, 0.7, 0, 0.16, 0.8, 1.2, AMARELO, M.Plastic)
		cilindro(V, l * 4.6, 0.3, 0, 0.55, 0.5, "z", PRETO, M.Plastic) -- pneu que amortece
	end
end

local function giraGira(I: L, q: CFrame)
	local S, V = pincel(I, q)
	cilindro(S, 0, 0.45, 0, 3.6, 0.5, "y", AZUL, M.Metal); cilindro(V, 0, 0.72, 0, 3.4, 0.06, "y", FERRO_CL, M.DiamondPlate); cilindro(S, 0, 1.9, 0, 0.3, 2.6, "y", FERRO, M.Metal); cilindro(V, 0, 3.3, 0, 1.3, 0.2, "y", AMARELO, M.Metal)
	for k = 0, 5 do
		local a, b = rad(k * 60), rad(k * 60 + 60)
		V(sin(a) * 1.8, 0.77, cos(a) * 1.8, 1.4, 0.04, 3, CORES[k + 1], M.Metal, 0, k * 60, 0)
		barra(V, sin(a) * 3.2, 0.7, cos(a) * 3.2, sin(a) * 3.2, 3, cos(a) * 3.2, 0.18, AMARELO); barra(V, sin(a) * 3.2, 3, cos(a) * 3.2, 0, 3, 0, 0.16, AMARELO)
		if k % 2 == 0 then barra(V, sin(a) * 3.2, 3, cos(a) * 3.2, sin(b) * 3.2, 3, cos(b) * 3.2, 0.16, VERMELHO) end
	end
end

-- trepa-trepa em meia esfera, de canos coloridos
local function cupula(I: L, q: CFrame, raio: number)
	local S, V = pincel(I, q)
	local function p(n: number, k: number): (number, number, number)
		local alto, a = rad(({ 0, 32, 62 })[n]), rad(k * 45 + n * 22.5)
		return sin(a) * cos(alto) * raio, sin(alto) * raio, cos(a) * cos(alto) * raio
	end
	for n = 1, 3 do
		for k = 0, 7 do
			local x, y, z = p(n, k)
			local x2, y2, z2 = p(n, k + 1)
			barra(if n == 2 then S else V, x, y + 0.1, z, x2, y2 + 0.1, z2, 0.2, CORES[n]); V(x, y + 0.1, z, 0.42, 0.42, 0.42, AMARELO, M.Metal)
			if n < 3 then
				for d = -1, 0 do local x3, y3, z3 = p(n + 1, k + d); barra(if n == 1 then S else V, x, y + 0.1, z, x3, y3 + 0.1, z3, 0.2, CORES[(n + k) % 2 + 3]) end
			elseif k % 2 == 0 then barra(V, x, y + 0.1, z, 0, raio + 0.1, 0, 0.2, LARANJA) end
		end
	end
	V(0, raio + 0.1, 0, 0.6, 0.6, 0.6, VERMELHO, M.Metal)
end

-- bicho de mola: 1 cavalinho, 2 pato, 3 baleia
local function mola(I: L, q: CFrame, tipo: number)
	local S, V = pincel(I, q)
	cilindro(V, 0, 0.1, 0, 0.9, 0.2, "y", FERRO, M.Metal); for k = 0, 5 do cilindro(V, 0, 0.35 + k * 0.24, 0, if k % 2 == 0 then 0.5 else 0.42, 0.12, "y", if k % 2 == 0 then CROMO else FERRO_CL, M.Metal) end
	local c = ({ MADEIRA, AMARELO, AZUL })[tipo]
	S(0, 2.4, 0, 1, 1.3, 2.8, c, M.Plastic); V(0, 3.12, -0.1, 0.9, 0.2, 1.2, VERMELHO, M.Plastic)
	V(0, 3.9, 0.9, 1.9, 0.18, 0.18, PRETO, M.Plastic); V(0, 1.75, 0.4, 2, 0.18, 0.4, PRETO, M.Plastic)
	if tipo == 1 then V(0, 3.6, 1.3, 0.7, 2, 0.8, c, M.Plastic, 18, 0, 0); V(0, 4.6, 1.95, 0.7, 0.8, 1.5, c, M.Plastic, 14, 0, 0); V(0, 4.1, 0.85, 0.24, 2, 0.4, MAD_ESC, M.Fabric, 18, 0, 0); for _, l in { -0.22, 0.22 } do V(l, 5.2, 1.5, 0.18, 0.5, 0.2, c, M.Plastic) end; V(0, 2.4, -1.6, 0.3, 1.4, 0.4, MAD_ESC, M.Fabric, -22, 0, 0)
	elseif tipo == 2 then V(0, 4, 1.2, 1.2, 1.3, 1.3, c, M.Plastic); V(0, 3.8, 2.1, 0.8, 0.26, 0.8, LARANJA, M.Plastic); V(0, 3, -1.6, 0.8, 0.7, 0.8, c, M.Plastic, 30, 0, 0); for _, l in { -1, 1 } do V(l * 0.58, 2.6, -0.2, 0.18, 0.8, 1.5, LARANJA, M.Plastic) end
	else V(0, 2.6, 1.7, 1.2, 1.5, 1, c, M.Plastic); V(0, 2, 1, 1.04, 0.6, 2.4, BRANCO, M.Plastic); V(0, 3, -1.8, 0.6, 0.5, 1, c, M.Plastic, 34, 0, 0); V(0, 3.4, -2.2, 1.8, 0.2, 0.7, c, M.Plastic, 34, 0, 0) end
	local ox, oy, oz = ({ 0.37, 0.62, 0.62 })[tipo], ({ 4.8, 4.3, 2.9 })[tipo], ({ 1.9, 1.5, 1.8 })[tipo]
	for _, l in { -1, 1 } do V(l * ox, oy, oz, 0.06, 0.26, 0.26, PRETO, M.Plastic) end
end

local function barrasAltas(I: L, q: CFrame)
	local S, V = pincel(I, q)
	for _, x in { -6, 6 } do for _, z in { -1.6, 1.6 } do S(x, 4.2, z, 0.34, 8.4, 0.34, VERDE, M.Metal) end; for k = 1, 4 do V(x, k * 1.5, 0, 0.2, 0.2, 3.2, AMARELO, M.Metal) end end
	for _, z in { -1.6, 1.6 } do S(0, 8.3, z, 12.3, 0.28, 0.28, VERDE, M.Metal) end; for k = 0, 9 do V(-5 + k * 1.11, 8.3, 0, 0.18, 0.18, 3.2, if k % 2 == 0 then AMARELO else VERMELHO, M.Metal) end
	for k, x in { -2.6, 0.6, 3.4 } do for _, z in { -0.4, 0.4 } do V(x, 7.4, z, 0.06, 1.7, 0.06, CROMO, M.Metal) end; V(x, 6.5, 0, 0.16, 0.16, 1, CORES[k], M.Plastic) end -- argolas
end

-- castelinho: duas torres (6 studs do chão), ponte de corda, escorregador reto, tobogã com aros, escada e parede de escalar
local function castelo(o: FabricaModelo.Obra, x: number, z: number)
	local I = o.mod.inclinado
	local S, V = pincel(I, o.onde(x, 0.16, z, 0))
	local Y = 6
	for n, tx in { -7.5, 7.5 } do
		local c = if n == 1 then VERMELHO else AZUL
		for _, px in { -2.8, 2.8 } do for _, pz in { -2.8, 2.8 } do S(tx + px, 6.2, pz, 0.5, 12.4, 0.5, MADEIRA, M.Wood); V(tx + px, 0.4, pz, 0.8, 0.8, 0.8, CONCRETO, M.Concrete) end end
		S(tx, Y - 0.2, 0, 6.2, 0.4, 6.2, MAD_ESC, M.WoodPlanks); for k = 0, 4 do V(tx, Y + 0.02, -2.4 + k * 1.2, 5.6, 0.05, 1.1, MADEIRA, M.WoodPlanks) end
		for k = 0, 4 do V(tx, 12.7 + k * 0.7, 0, 7.6 - k * 1.55, 0.72, 7.6 - k * 1.55, if k % 2 == 0 then c else AMARELO, M.WoodPlanks) end
		V(tx, 17.2, 0, 0.16, 2.4, 0.16, FERRO, M.Metal); V(tx + 0.9, 17.8, 0, 1.7, 1, 0.08, if n == 1 then AZUL else VERMELHO, M.Fabric)
		for _, pz in { -2.8, 2.8 } do for k = 0, 2 do V(tx - 1.8 + k * 1.8, 11.9, pz, 1.4, 0.9, 0.16, c, M.Wood) end end -- lambrequim
		-- embaixo: painel de jogo da velha e balcão de vendinha
		for k = 0, 2 do for j = 0, 2 do V(tx - 1.2 + k * 1.2, 1.6 + j * 1.2, 2.75, 1, 1, 0.5, CORES[(k * 2 + j + n) % 6 + 1], M.Plastic, 0, (k + j) % 2 * 45, 0) end end; for j = 0, 3 do V(tx, 1 + j * 1.2, 2.75, 4.6, 0.12, 0.14, FERRO, M.Metal) end
	end
	-- guarda-corpo onde não tem saída
	local function guarda(ax: number, az: number, bx: number, bz: number, c: Color3)
		for _, h in { 1, 2.4, 3.4 } do barra(if h == 2.4 then S else V, ax, Y + h, az, bx, Y + h, bz, 0.2, c, M.Metal) end
		for k = 1, 4 do local u = k / 5; V(ax + (bx - ax) * u, Y + 1.7, az + (bz - az) * u, 0.14, 3.4, 0.14, c, M.Metal) end
	end
	guarda(-10.3, -2.8, -10.3, 2.8, AMARELO); guarda(4.7, -2.8, 10.3, -2.8, AMARELO); guarda(-6.3, 2.8, -4.7, 2.8, AMARELO); guarda(-10.3, 2.8, -8.8, 2.8, AMARELO)
	cilindro(V, 9.2, Y + 2.6, -2.5, 0.9, 0.2, "z", PRETO, M.Plastic); for k = 0, 3 do V(9.2, Y + 2.6, -2.34, 1.5, 0.14, 0.1, MADEIRA, M.Wood, 0, 0, k * 45) end -- timão
	-- ponte de corda, com barriga
	for k = 0, 8 do local u = (k + 0.5) / 9; local y = Y - 0.2 - sin(u * math.pi) * 0.9; S(-4.4 + u * 8.8, y, 0, 0.9, 0.24, 3.4, if k % 2 == 0 then MADEIRA else MAD_ESC, M.Wood) end
	for _, l in { -1.7, 1.7 } do for k = 0, 5 do local u, w = k / 6, (k + 1) / 6; local function h(t: number): number return Y + 3.2 - sin(t * math.pi) * 1.1 end; barra(S, -4.6 + u * 9.2, h(u), l, -4.6 + w * 9.2, h(w), l, 0.2, hex("#c8a868"), M.Fabric); V(-4.6 + u * 9.2 + 0.7, h(u) - 1.7, l, 0.1, 3, 0.1, hex("#c8a868"), M.Fabric) end end
	-- escorregador reto (da torre vermelha para a frente)
	local function rampa(px: number, pz: number, g: number, c: Color3, aros: boolean)
		local Q = o.onde(x, 0.16, z, 0) * CFrame.new(px, Y, pz) * CFrame.Angles(0, rad(g), 0)
		local A, B = pincel(I, Q)
		local comp, ang = 11.4, math.deg(math.atan2(5, 10.2)) -- desce 5 em 10,2 (para +Z do quadro)
		local T, P = pincel(I, Q * CFrame.new(0, -2.5, 5.2) * CFrame.Angles(rad(ang), 0, 0))
		T(0, 0, 0, 2.8, 0.2, comp, c, M.Plastic); P(0, 0.12, 0, 1, 0.04, comp, c:Lerp(BRANCO, 0.4), M.Plastic); for _, l in { -1.45, 1.45 } do T(l, 0.45, 0, 0.18, 1.1, comp, c:Lerp(PRETO, 0.14), M.Plastic) end
		A(0, -5.05, 11.2, 2.8, 0.2, 2, c, M.Plastic); for _, l in { -1.45, 1.45 } do B(l, -4.7, 11.2, 0.18, 0.9, 2, c:Lerp(PRETO, 0.14), M.Plastic); A(l, -4.1, 6.4, 0.2, 3.8, 0.2, FERRO, M.Metal); B(l, 1.8, 0, 0.2, 3.6, 0.2, AMARELO, M.Metal) end; B(0, 3.5, 0, 3.1, 0.24, 0.24, AMARELO, M.Metal)
		B(0, -5.95, 13.4, 3.6, 0.04, 2.4, AREIA:Lerp(TERRA, 0.4), M.Sand)
		if aros then for k = 0, 4 do for j = 0, 4 do local a = rad(-90 + j * 45); P(sin(a) * 1.9, 2.8 + cos(a) * 1.9, -4.4 + k * 2.2, 1.7, 0.2, 0.7, if k % 2 == 0 then AMARELO else VERMELHO, M.Plastic, 0, 0, -math.deg(a)) end; for _, l in { -1.9, 1.9 } do P(l, 1.6, -4.4 + k * 2.2, 0.2, 2.4, 0.7, if k % 2 == 0 then AMARELO else VERMELHO, M.Plastic) end end end
	end
	rampa(-7.5, -3, 180, LARANJA, false); rampa(10.5, 0, 90, VERDE, true)
	-- parede de escalar (atrás da torre vermelha) e a escada de tábua da torre azul
	local _, E = pincel(I, o.onde(x - 9.2, 0.16, z + 3.3, 0)); E(0, 3, 0, 2.4, 6, 0.2, AZUL, M.WoodPlanks); for k = 0, 8 do E(o.r(-0.9, 0.9), 0.5 + k * 0.62, 0.2, 0.34, 0.3, 0.24, CORES[k % 6 + 1], M.Plastic, 0, 0, k * 31) end
	table.insert(o.mod.escadas, { o = Vector3.new(x - 8.5, 0.16, z + 2.9), s = Vector3.new(2, 6, 1), c = VERMELHO, mat = M.Metal })
	for k = 0, 5 do S(7.5, k + 0.9, 8.9 - k * 1.1, 3.4, 0.2, 1.3, MADEIRA, M.WoodPlanks); V(7.5, k + 0.45, 8.4 - k * 1.1, 3.2, 0.8, 0.1, MAD_ESC, M.Wood) end
	for _, l in { -1.8, 1.8 } do barra(S, 7.5 + l, 0.3, 9.4, 7.5 + l, Y - 0.2, 3, 0.3, MAD_ESC, M.Wood); barra(V, 7.5 + l, 3.8, 9.2, 7.5 + l, Y + 3.4, 2.9, 0.2, AMARELO); V(7.5 + l, 2, 9.2, 0.2, 3.8, 0.2, AMARELO, M.Metal) end
end

local function cavalo(I: L, q: CFrame, c: Color3, crina: Color3)
	local S, V = pincel(I, q)
	S(0, 0, 0, 1.1, 1.3, 3, c, M.Plastic); V(0, 1.3, 1.5, 0.8, 2, 0.9, c, M.Plastic, 24, 0, 0); V(0, 2.4, 2.2, 0.75, 0.85, 1.6, c, M.Plastic, 16, 0, 0); V(0, 1.7, 1.05, 0.3, 2, 0.5, crina, M.Fabric, 24, 0, 0); V(0, -0.1, -1.8, 0.34, 1.6, 0.4, crina, M.Fabric, -28, 0, 0)
	V(0, 0.75, -0.1, 1.2, 0.24, 1.3, VERMELHO, M.Fabric); V(0, 1.05, -0.65, 0.9, 0.5, 0.2, AMARELO, M.Plastic); V(0, 2.35, 2.5, 0.82, 0.16, 0.9, AMARELO, M.Plastic, 16, 0, 0)
	for _, l in { -0.36, 0.36 } do V(l, -1.1, 1.3, 0.36, 1.3, 0.4, c, M.Plastic, -50, 0, 0); V(l, -1.5, 1.9, 0.34, 0.9, 0.36, c, M.Plastic, 20, 0, 0); V(l, -1.2, -1.3, 0.36, 1.5, 0.4, c, M.Plastic, 34, 0, 0); V(l, 3, 1.8, 0.18, 0.4, 0.16, c, M.Plastic); V(l * 1.06, 2.55, 2.3, 0.04, 0.2, 0.2, PRETO) end
end
local function carrossel(o: FabricaModelo.Obra, x: number, z: number)
	local I = o.mod.inclinado
	local S, V = pincel(I, o.onde(x, 0.14, z, 11))
	cilindro(S, 0, 0.4, 0, 8, 0.8, "y", VERMELHO, M.Wood); cilindro(V, 0, 0.82, 0, 7.6, 0.06, "y", MADEIRA, M.WoodPlanks); cilindro(V, 0, 0.5, 0, 8.06, 0.2, "y", AMARELO, M.Metal)
	cilindro(S, 0, 5.4, 0, 1.6, 9.2, "y", BRANCO, M.Wood); for k = 0, 7 do V(sin(rad(k * 45)) * 1.6, 5.2, cos(rad(k * 45)) * 1.6, 0.9, 5, 0.1, if k % 2 == 0 then ROSA else hex("#a8d0d8"), if k % 2 == 0 then M.Wood else M.Glass, 0, k * 45, 0) end
	for _, y in { 2.3, 8.2 } do cilindro(V, 0, y, 0, 1.76, 0.4, "y", AMARELO, M.Metal) end
	-- toldo listrado: fatias inclinadas, saia e bandeirinha
	for k = 0, 15 do
		local a = rad(k * 22.5)
		local c = if k % 2 == 0 then VERMELHO else BRANCO
		V(sin(a) * 6.4, 11.1, cos(a) * 6.4, 2.75, 0.24, 4.6, c, M.Fabric, 24, k * 22.5, 0); V(sin(a) * 2.6, 12.75, cos(a) * 2.6, 1.3, 0.24, 4.4, c, M.Fabric, 24, k * 22.5, 0)
		V(sin(a) * 8.35, 9.5, cos(a) * 8.35, 3.3, 1.3, 0.2, if k % 2 == 0 then AMARELO else VERMELHO, M.Wood, 0, k * 22.5, 0); V(sin(a) * 8.5, 9.5, cos(a) * 8.5, 0.4, 0.4, 0.16, hex("#ffe2a8"), if k % 3 == 1 then M.Plastic else M.Neon, 0, k * 22.5, 45)
	end
	cilindro(V, 0, 13.7, 0, 1, 0.8, "y", AMARELO, M.Metal); V(0, 15, 0, 0.16, 2.4, 0.16, FERRO, M.Metal); V(0.9, 15.7, 0, 1.7, 0.9, 0.08, AZUL, M.Fabric); cilindro(V, 0, 9.6, 0, 7.9, 0.2, "y", MAD_ESC, M.WoodPlanks)
	for k = 0, 7 do -- cavalinhos em duas filas, uns no alto, outros embaixo; o 4 é um banco de carruagem
		local a, rr = k * 45, if k % 2 == 0 then 6 else 4.3
		local q = o.onde(x, 0.14, z, 11) * CFrame.Angles(0, rad(a), 0) * CFrame.new(rr, 0, 0)
		local B, P = pincel(I, q)
		if k == 4 then B(0, 1.6, 0, 2.2, 1.2, 3.4, AZUL, M.Wood); P(0, 3, -1.5, 2.2, 1.8, 0.24, AZUL, M.Wood); P(0, 2.9, 1.5, 2.2, 1.4, 0.24, AMARELO, M.Wood); P(0, 2.26, 0, 1.9, 0.14, 2.7, VERMELHO, M.Fabric); continue end
		cilindro(P, 0, 5.2, 0, 0.12, 8.8, "y", AMARELO, M.Metal); cavalo(I, q * CFrame.new(0, 3.3 + (k % 3) * 0.55, 0), ({ BRANCO, MADEIRA, hex("#4a4440"), hex("#d8b98a") })[k % 4 + 1], CORES[k % 6 + 1])
	end
	for k = 0, 9 do if k == 2 then continue end; local a, b = rad(k * 36), rad(k * 36 + 36); local c = 9.8; S(sin(a) * c, 1.5, cos(a) * c, 0.24, 3, 0.24, FERRO, M.Metal); if k ~= 1 then for _, y in { 1.4, 2.8 } do barra(V, sin(a) * c, y, cos(a) * c, sin(b) * c, y, cos(b) * c, 0.14, FERRO) end end end -- cerquinha, com a entrada
end

local function manilhas(I: L, q: CFrame)
	for k, p in { { -3.3, 0 }, { 3.3, 0 }, { 0, 5.6 } } do
		local S, V = pincel(I, q * CFrame.new(p[1], 3.1 + p[2], 0))
		for j = 0, 7 do local a = rad(j * 45); S(sin(a) * 2.85, cos(a) * 2.85, 0, 2.6, 0.5, 6, ({ LARANJA, VERDE, ROXO })[k], M.Concrete, 0, 0, -j * 45); for _, z in { -3, 3 } do V(sin(a) * 2.9, cos(a) * 2.9, z, 2.76, 0.66, 0.5, AMARELO, M.Concrete, 0, 0, -j * 45) end end
	end
end

local function areiaDeBrincar(o: FabricaModelo.Obra, x: number, z: number)
	local S, V = pincel(o.mod.inclinado, o.onde(x, 0.12, z, 0))
	for k = 0, 9 do S(-4.6 + k * 1.02, 0.6, -4, 0.94, 1.2 + (k % 2) * 0.3, 0.8, CORES[k % 6 + 1], M.Wood); S(-4.6 + k * 1.02, 0.6, 4, 0.94, 1.2 + (k % 2) * 0.3, 0.8, CORES[(k + 2) % 6 + 1], M.Wood) end; for _, l in { -5, 5 } do S(l, 0.6, 0, 0.8, 1.2, 7.2, MADEIRA, M.Wood) end
	V(0, 0.3, 0, 9.4, 0.6, 7.4, AREIA, M.Sand); V(2.4, 0.7, 1.6, 2.6, 0.6, 2, AREIA, M.Sand, 0, 30, 0)
	for _, p in { { -2.6, -1.2, 1.6 }, { -1.2, -1.2, 1.1 }, { -2.6, 0.2, 1.1 }, { -1.2, 0.2, 1.4 } } do V(p[1], 0.6 + p[3] / 2, p[2], 0.8, p[3], 0.8, AREIA:Lerp(MADEIRA, 0.2), M.Sand); V(p[1], 0.7 + p[3], p[2], 0.5, 0.3, 0.5, AREIA:Lerp(MADEIRA, 0.3), M.Sand) end; V(-1.9, 0.9, -0.5, 1.8, 0.8, 1.8, AREIA:Lerp(MADEIRA, 0.1), M.Sand) -- castelo
	cilindro(V, 1, 1, -1.8, 0.45, 0.8, "y", VERMELHO, M.Plastic); cilindro(V, 3, 0.95, -2, 0.4, 0.7, "y", AZUL, M.Plastic); V(0.4, 0.66, 1.4, 0.3, 0.08, 1.4, AMARELO, M.Plastic, 0, 40, 0); V(0, 0.68, 0.9, 0.7, 0.1, 0.7, AMARELO, M.Plastic, 0, 40, 0)
	V(3.4, 0.95, -0.2, 0.9, 0.5, 1.6, AMARELO, M.Plastic, 0, 20, 0); V(3.5, 1.3, 0.3, 0.8, 0.5, 0.6, VERMELHO, M.Plastic, 0, 20, 0); for _, l in { -0.5, 0.5 } do for _, k in { -0.5, 0.5 } do cilindro(V, 3.4 + l, 0.75, -0.2 + k, 0.22, 0.14, "x", PRETO, M.Plastic) end end -- caminhãozinho
end

-- pedalinho de cisne (parado na água)
local function cisne(I: L, q: CFrame, bico: Color3)
	local S, V = pincel(I, q)
	S(0, 0.7, 0, 3.4, 1.1, 5, BRANCO, M.Plastic); V(0, 0.7, -2.9, 2.4, 0.9, 1.2, BRANCO, M.Plastic); V(0, 1.6, -3.2, 1.6, 1.2, 0.8, BRANCO, M.Plastic, 30, 0, 0); V(0, 0.8, 2.9, 2.2, 1, 1, BRANCO, M.Plastic)
	for _, l in { -1, 1 } do V(l * 1.75, 1.7, -0.3, 0.3, 1.5, 3.8, BRANCO, M.Plastic, -8, 0, 0); V(l * 1.9, 2.1, -1.6, 0.24, 1, 1.4, BRANCO, M.Plastic, -24, 0, 0); V(l * 0.75, 1.5, -0.8, 1.2, 0.3, 1.2, AZUL, M.Plastic); V(l * 0.75, 2.2, -1.4, 1.2, 1.4, 0.2, AZUL, M.Plastic); V(l * 0.42, 6.2, 3.3, 0.06, 0.24, 0.24, PRETO) end
	V(0, 2.4, 2.8, 0.9, 2.8, 0.9, BRANCO, M.Plastic, -14, 0, 0); V(0, 4.6, 2.6, 0.8, 2.4, 0.8, BRANCO, M.Plastic, 12, 0, 0); V(0, 6, 3.1, 0.85, 0.95, 1.4, BRANCO, M.Plastic); V(0, 5.8, 4.1, 0.5, 0.36, 0.9, bico, M.Plastic); V(0, 6.1, 3.8, 0.6, 0.3, 0.3, PRETO, M.Plastic)
	V(0, 1.9, 1.2, 0.14, 1.4, 0.14, FERRO, M.Metal); cilindro(V, 0, 2.6, 1.1, 0.5, 0.12, "z", PRETO, M.Plastic)
end

-- ============================== o lugar ==============================
function ParqueModelo.montar(_: string): FabricaModelo.Modelo
	local o = FabricaModelo.obra(2024)
	local S, V, r, onde, em, mod = o.S, o.V, o.r, o.onde, o.em, o.mod
	local I = mod.inclinado
	local G = 0.12 -- altura do gramado

	-- ===== chão =====
	V(-33, 0, 0, 66, G, 78, GRAMA, M.Grass)
	V(-3.6, G, 0, 7.2, 0.05, 13, PEDRA, M.Cobblestone); V(-2.4, G, 30, 4.8, 0.05, 32, PEDRA, M.Cobblestone); V(2.4, G, 41.6, 5, 0.05, 4.8, PEDRA, M.Cobblestone); V(-31, G, 34.4, 28.6, 0.05, 3.4, PEDRA, M.Cobblestone); V(2.4, G, 34.4, 28.6, 0.05, 3.4, PEDRA, M.Cobblestone)
	V(-32, G, 19.8, 21.6, 0.04, 11, AREIA, M.Sand); V(-32, G, 40, 29, 0.04, 26, AREIA, M.Sand); V(11, G, 6, 20.6, 0.04, 26, hex("#b5653f"), M.Sand) -- areia dos balanços e do castelo; piso de borracha à direita
	for _ = 1, 90 do -- tufos, só onde é grama
		local x, z = r(-32, 31), r(1, 76)
		if (x < -2 and z > 39 and z < 67) or (x < -10 and z > 19 and z < 38) or (x < -19 and z > 66) or (x > 10 and z > 5 and z < 33) or (math.abs(x) < 10 and z > 11 and z < 32) or math.abs(x) < 4 or (z > 34 and z < 38.5) or (x > 5 and z > 60) or (x > 9 and z > 37 and z < 54) then continue end
		V(x, G, z, r(0.3, 0.6), r(0.3, 0.9), r(0.3, 0.6), GRAMA:Lerp(SEBE, r(0, 0.8)), M.Grass)
	end

	-- ===== cerca viva, grade e portão =====
	for _, l in { { -32.8, -7 }, { 7, 32.8 } } do
		S(l[1], 0, 0.3, l[2] - l[1], 1.2, 0.8, CONCRETO, M.Concrete); V(l[1], 1.2, 0.22, l[2] - l[1], 0.16, 0.96, CONC_ESC, M.Concrete); for _, y in { 1.8, 4.6 } do V(l[1], y, 0.62, l[2] - l[1], 0.16, 0.16, VERDE, M.Metal) end
		S(l[1], 3, 0.6, l[2] - l[1], 0.2, 0.2, VERDE, M.Metal)
		local n = math.floor((l[2] - l[1]) / 1.3); for k = 0, n do local x = l[1] + 0.1 + k * (l[2] - l[1] - 0.3) / n; V(x, 1.36, 0.6, 0.16, 3.8, 0.2, SEBE, M.Metal); V(x - 0.08, 5.1, 0.54, 0.32, 0.32, 0.32, AMARELO, M.Metal) end
	end
	for _, x in { -32.8, 31.6 } do S(x, 0, 1.1, 1.2, 3.4, 75.6, SEBE, M.Grass) end; S(-32.8, 0, 76.7, 65.6, 3.4, 1.2, SEBE, M.Grass)
	for k = 0, 34 do local x = r(-32, 31); V(x, 3.3, 76.6, r(1, 2.2), r(0.3, 0.8), 1.4, SEBE:Lerp(GRAMA, r(0, 0.7)), M.Grass); for _, l in { -32.9, 31.5 } do if k % 2 == 0 then V(l, 3.3, 2 + k * 2.1, 1.4, r(0.3, 0.8), r(1, 2.4), SEBE:Lerp(GRAMA, r(0, 0.7)), M.Grass) end end end
	for _, l in { -1, 1 } do S(l * 6 - 1, 0, -0.2, 2, 11, 2, BRANCO, M.Plaster); V(l * 6 - 1.2, 0, -0.4, 2.4, 1.4, 2.4, CONC_ESC, M.Concrete); V(l * 6 - 1.2, 10.9, -0.4, 2.4, 0.5, 2.4, VERDE, M.Wood); for k = 0, 2 do V(l * 6 - 0.6, 3 + k * 2.4, -0.28, 1.2, 1.2, 0.1, CORES[k + (if l > 0 then 1 else 3)], M.Plastic) end end
	V(-11.6, 11.4, 0.2, 23.2, 3.8, 1.2, VERDE, M.Wood); V(-11.9, 11.1, 0.1, 23.8, 0.4, 1.4, AMARELO, M.Wood); V(-11.9, 15.1, 0.1, 23.8, 0.4, 1.4, AMARELO, M.Wood)
	for k = 0, 8 do local _, P = pincel(I, CFrame.new(-10.4 + k * 2.6, 15.9, 0.8)); P(0, 0, 0, 1.3, 1.3, 0.3, CORES[k % 6 + 1], M.Plastic, 0, 0, 45) end -- pipas em cima do arco
	for _, s in { -1, 1 } do Letras.escrever(mod.visual, "PARQUE DA ALEGRIA", 0, 13.3, if s < 0 then 0.18 else 1.42, 0.3, 0.08, s, BRANCO) end

	-- ===== fonte =====
	do
		local B, P = pincel(I, onde(0, G, 21.6, 0))
		cilindro(P, 0, 0.05, 0, 9.6, 0.1, "y", PEDRA, M.Cobblestone)
		for k = 0, 11 do local a = rad(k * 30); B(sin(a) * 6, 0.8, cos(a) * 6, 3.3, 1.6, 0.8, PEDRA:Lerp(BRANCO, 0.3), M.Concrete, 0, k * 30, 0); P(sin(a) * 6, 1.66, cos(a) * 6, 3.6, 0.2, 1.2, BRANCO, M.Marble, 0, k * 30, 0); P(sin(a) * 6.44, 0.8, cos(a) * 6.44, 1, 0.8, 0.08, if k % 2 == 0 then AZUL else AMARELO, M.Marble, 0, k * 30, 0) end
		cilindro(P, 0, 0.6, 0, 5.8, 0.9, "y", AGUA, M.Glass); cilindro(P, 0, 0.12, 0, 5.8, 0.1, "y", hex("#3f6f7c"), M.Marble)
		cilindro(B, 0, 1.8, 0, 0.9, 3.6, "y", PEDRA, M.Concrete); cilindro(B, 0, 3.8, 0, 3, 0.5, "y", BRANCO, M.Marble); cilindro(P, 0, 4.1, 0, 2.6, 0.16, "y", AGUA, M.Glass); cilindro(P, 0, 5, 0, 0.6, 2, "y", PEDRA, M.Concrete); cilindro(P, 0, 6.1, 0, 1.6, 0.4, "y", BRANCO, M.Marble); cilindro(P, 0, 6.35, 0, 1.3, 0.12, "y", AGUA, M.Glass)
		P(0, 7, 0, 0.9, 1.4, 1.2, hex("#c8b88a"), M.Marble, -30, 0, 0); P(0, 8, 0.5, 0.7, 0.8, 1.2, hex("#c8b88a"), M.Marble); P(0, 7.4, -0.8, 1.6, 0.2, 0.9, hex("#c8b88a"), M.Marble, 50, 0, 0) -- peixe
		for k = 0, 7 do local a = rad(k * 45 + 10); P(sin(a) * 2.95, 2.5, cos(a) * 2.95, 0.12, 2.6, 0.1, hex("#a9dbe6"), M.Glass, 0, k * 45, 0) end
	end

	-- ===== brinquedos =====
	balancos(I, onde(-21.4, G, 25.4, 0))
	castelo(o, -16.2, 57)
	carrossel(o, 17.6, 45.4)
	gangorra(I, onde(16.6, G, 9, 0), VERMELHO, 13); gangorra(I, onde(16.6, G, 12.6, 0), AZUL, -13); giraGira(I, onde(26.4, G, 12, 0))
	cupula(I, onde(25.4, G, 25, 0), 5); mola(I, onde(13.4, G, 18.6, 150), 1); mola(I, onde(17.4, G, 19.4, 190), 2); mola(I, onde(13.6, G, 24.4, 120), 3); barrasAltas(I, onde(-24.6, G, 7.6, 0))
	manilhas(I, onde(-8.4, G, 71.6, 90)); areiaDeBrincar(o, -24.6, 71)
	do -- amarelinha pintada no caminho do fundo
		local c = { { 0 }, { 0 }, { -1, 1 }, { 0 }, { -1, 1 }, { 0 }, { -1, 1 } }
		for k, l in c do for _, u in l do V(u * 0.95 - 0.9, G + 0.06, 46 + k * 1.9, 1.8, 0.02, 1.8, CORES[(k + u) % 6 + 1], M.Concrete); V(u * 0.95 - 0.7, G + 0.08, 46.2 + k * 1.9, 1.4, 0.02, 1.4, PEDRA, M.Concrete) end end
		V(-1.6, G + 0.06, 61.4, 3.2, 0.02, 2, AZUL, M.Concrete)
	end

	-- ===== lago, ponte e pedalinhos =====
	do
		local cx, cz, rx, rz = 18, 68, 12.6, 6.8
		for k = -3, 3 do local w = math.sqrt(1 - (k / 3.6) ^ 2) * rx; V(cx - w, G, cz + k * 1.9 - 0.95, w * 2, 0.08, 1.9, hex("#3f6f6c"), M.Slate); V(cx - w, G + 0.08, cz + k * 1.9 - 0.95, w * 2, 0.24, 1.9, AGUA, M.Glass) end
		local B, P = pincel(I, onde(cx, G, cz, 0))
		for k = 0, 27 do local a = rad(k * 360 / 28); local x, z = sin(a) * rx, cos(a) * rz; if math.abs(x + 1) < 2.4 then continue end; B(x, 0.35, z, r(1.6, 2.8), r(0.7, 1.3), r(1.2, 1.7), PEDRA:Lerp(CONC_ESC, r(0, 0.7)), M.Slate, 0, k * 13 + r(-30, 30), 0) end
		for k = 0, 8 do local u = (k - 4) / 4; B(-1, 1.9 - u * u * 1.5, u * 7.6, 3.6, 0.24, 1.98, if k % 2 == 0 then MADEIRA else MAD_ESC, M.WoodPlanks, u * 21, 0, 0) end -- ponte em arco
		for _, l in { -2.7, 0.7 } do for k = 0, 7 do local u, w = (k - 4) / 4, (k - 3) / 4; barra(if k % 2 == 0 then B else P, l, 5 - u * u * 1.5, u * 7.6, l, 5 - w * w * 1.5, w * 7.6, 0.26, VERMELHO, M.Wood); P(l, 3.5 - u * u * 1.5, u * 7.6, 0.24, 3, 0.24, VERMELHO, M.Wood) end; P(l, 2, 7.6, 0.24, 3, 0.24, VERMELHO, M.Wood) end
		cisne(I, onde(cx + 6.4, G - 0.1, cz + 0.4, 70), LARANJA); cisne(I, onde(cx - 7, G - 0.1, cz - 0.6, -40), LARANJA)
		for k, p in { { -4.6, 3.4 }, { 3.6, -3.8 }, { 10, -1.6 }, { 4.6, 4.2 }, { -9.4, 2 } } do cilindro(P, p[1], 0.36, p[2], 0.7, 0.06, "y", VERDE, M.Grass); if k % 2 == 1 then P(p[1], 0.6, p[2], 0.5, 0.4, 0.5, ROSA, M.Plastic, 0, 45, 0) end end -- vitórias-régias
		for k = 0, 8 do P(8 + r(0, 3.6), 1.4, 4.4 + r(-0.6, 1.4), 0.12, r(1.8, 3.2), 0.12, SEBE, M.Grass, r(-8, 8), 0, r(-8, 8)) end -- taboa
	end

	-- ===== árvores =====
	local function arvore(x: number, z: number, c: Color3, e: number)
		local _, T = pincel(I, onde(x, G, z, r(0, 360)))
		S(x - 0.8 * e, 0, z - 0.8 * e, 1.6 * e, 9 * e, 1.6 * e, TRONCO, M.Wood); for k = 0, 3 do T(sin(rad(k * 90)) * e, 0.4, cos(rad(k * 90)) * e, 0.7, 0.9, 1.4 * e, TRONCO, M.Wood, 20, k * 90, 0) end
		T(1.5 * e, 9 * e, 0, 0.8, 5 * e, 0.8, TRONCO, M.Wood, 0, 0, -38); T(-1.5 * e, 9.4 * e, 0.4, 0.8, 5 * e, 0.8, TRONCO, M.Wood, 0, 0, 34)
		for k, p in { { 0, 14.6, 0, 6.4 }, { 3.6, 12.6, 0.8, 5 }, { -3.6, 13.2, -0.4, 5.2 }, { 0.4, 12.4, -3.6, 4.8 }, { -0.4, 12.2, 3.6, 4.6 }, { 1.4, 16.8, 1, 4 } } do T(p[1] * e, p[2] * e, p[3] * e, p[4] * e, p[4] * 0.72 * e, p[4] * e, c:Lerp(SEBE, (k % 3) * 0.18), M.Grass, 0, k * 23, 0) end
		for _ = 1, 7 do T(r(-5, 5) * e, 0.05, r(-5, 5) * e, 0.5, 0.05, 0.5, c:Lerp(MADEIRA, 0.3), M.Grass) end
	end
	arvore(-11.6, 10, FOLHAS[4], 1); arvore(-28.4, 15.4, FOLHAS[1], 0.86); arvore(9, 5.2, FOLHAS[2], 0.8); arvore(8.4, 31.2, FOLHAS[1], 0.9); arvore(-7.8, 40.4, FOLHAS[2], 0.8); arvore(28.8, 57.6, FOLHAS[3], 1); arvore(-29, 40.4, FOLHAS[3], 0.9); arvore(2.6, 74, FOLHAS[4], 0.9)
	do -- pneu pendurado num galho
		local _, P = pincel(I, onde(-15.4, G, 11.4, 30)); barra(P, 3.6, 10.4, 0, -0.6, 10.2, 0, 0.6, TRONCO, M.Wood); P(0, 6.9, 0, 0.12, 6.4, 0.12, hex("#c8a868"), M.Fabric); for k = 0, 7 do local a = rad(k * 45); P(sin(a) * 1.15, 2.6 + cos(a) * 1.15, 0, 1.05, 0.6, 0.9, PRETO, M.Plastic, 0, 0, -k * 45) end
	end

	-- ===== bancos, mesas, postes, lixeiras, flores =====
	local function banco(x: number, z: number, g: number)
		local B, P = pincel(I, onde(x, G, z, g)); for k = 0, 2 do P(0, 1.7, -0.5 + k * 0.5, 5, 0.16, 0.42, MADEIRA, M.Wood) end; B(0, 1.55, 0, 4.8, 0.16, 1.3, MAD_ESC, M.Wood)
		for _, l in { -2, 2 } do B(l, 0.75, 0, 0.3, 1.5, 1.4, FERRO, M.Metal); P(l, 2.5, -0.8, 0.24, 2, 0.24, FERRO, M.Metal, -10, 0, 0); P(l * 1.2, 2.4, 0, 0.2, 0.2, 1.6, FERRO, M.Metal) end; for k = 0, 1 do P(0, 2.5 + k * 0.6, -0.84 - k * 0.1, 5, 0.42, 0.14, MADEIRA, M.Wood, -10, 0, 0) end
	end
	for _, p in { { -8.6, 17, 90 }, { -8.6, 26.2, 90 }, { 8.6, 17, -90 }, { 8.6, 25.4, -90 }, { -21, 33.2, 180 }, { 22, 33.2, 180 }, { 27.2, 39.4, -60 }, { -4.4, 48, 90 } } do banco(p[1], p[2], p[3]) end
	local function mesa(x: number, z: number, g: number, xadrez: boolean)
		local B, P = pincel(I, onde(x, G, z, g))
		cilindro(B, 0, 1.4, 0, 0.5, 2.8, "y", CONCRETO, M.Concrete); B(0, 2.9, 0, 3.4, 0.3, 3.4, BRANCO, M.Marble)
		if xadrez then for a = 0, 5 do for b = 0, 5 do if (a + b) % 2 == 0 then P(-1.25 + a * 0.5, 3.07, -1.25 + b * 0.5, 0.5, 0.04, 0.5, PRETO, M.Marble) end end end; for k, p in { { -1.25, -1.25 }, { -0.25, -1.25 }, { 0.75, -0.75 }, { 0.25, 0.75 }, { -0.75, 1.25 }, { 1.25, 1.25 } } do cilindro(P, p[1], 3.3, p[2], 0.14, 0.4, "y", if k < 4 then hex("#4a3426") else BRANCO, M.Wood); P(p[1], 3.56, p[2], 0.2, 0.16, 0.2, if k < 4 then hex("#4a3426") else BRANCO, M.Wood) end end
		for k = 0, 3 do local a = rad(k * 90); cilindro(B, sin(a) * 2.9, 0.9, cos(a) * 2.9, 0.7, 1.8, "y", CONCRETO, M.Concrete); cilindro(P, sin(a) * 2.9, 1.84, cos(a) * 2.9, 0.76, 0.12, "y", if xadrez then VERMELHO else VERDE, M.Marble) end
	end
	mesa(28, 36, 20, true); mesa(-28, 34.4, 0, false); mesa(6.4, 56.6, 30, true)
	for _, p in { { -10.4, 3 }, { 10.4, 12.6 }, { -10.6, 33 }, { 5.4, 38.6 }, { 5, 63.4 }, { -29.8, 66 }, { 30, 31.6 }, { 30, 74 } } do
		local x, z = p[1], p[2]
		S(x - 0.2, 0, z - 0.2, 0.4, 9.6, 0.4, VERDE, M.Metal); V(x - 0.5, 0, z - 0.5, 1, 1, 1, VERDE, M.Metal); V(x - 0.4, 9.2, z - 0.4, 0.8, 0.4, 0.8, VERDE, M.Metal); V(x - 0.6, 9.6, z - 0.6, 1.2, 1.4, 1.2, hex("#ffe9bd"), M.Glass); V(x - 0.3, 9.8, z - 0.3, 0.6, 0.8, 0.6, hex("#ffe2a8"), M.Neon); V(x - 0.8, 11, z - 0.8, 1.6, 0.3, 1.6, VERDE, M.Metal)
	end
	for _, p in { { 0, 16 }, { -21, 31 }, { 20, 31 }, { -4, 60 } } do em(mod.luzes, p[1], 10.5, p[2]) end
	for k, p in { { -9.4, 20.6 }, { 9.6, 21 }, { -16.6, 33.2 }, { 26.6, 33.2 }, { 5.2, 60.6 } } do local B, P = pincel(I, onde(p[1], G, p[2], k * 40)); cilindro(B, 0, 1.5, 0, 0.7, 2, "y", CORES[k], M.Metal); cilindro(P, 0, 2.56, 0, 0.78, 0.16, "y", FERRO, M.Metal); P(0, 1.3, 0.98, 0.16, 2.6, 0.16, FERRO, M.Metal) end
	local function canteiro(x: number, z: number, w: number, d: number)
		S(x, 0, z, w, 0.7, 0.4, PEDRA, M.Concrete); S(x, 0, z + d - 0.4, w, 0.7, 0.4, PEDRA, M.Concrete); S(x, 0, z + 0.4, 0.4, 0.7, d - 0.8, PEDRA, M.Concrete); S(x + w - 0.4, 0, z + 0.4, 0.4, 0.7, d - 0.8, PEDRA, M.Concrete); V(x + 0.4, 0, z + 0.4, w - 0.8, 0.55, d - 0.8, TERRA, M.Ground)
		for k = 1, math.floor(w * d / 1.5) do local px, pz = r(x + 0.6, x + w - 1), r(z + 0.6, z + d - 1); local h = r(0.5, 1.1); V(px, 0.5, pz, 0.12, h, 0.12, SEBE, M.Grass); V(px - 0.16, 0.5 + h, pz - 0.16, 0.44, 0.3, 0.44, ({ ROSA, AMARELO, VERMELHO, ROXO, BRANCO })[k % 5 + 1], M.Plastic) end
	end
	canteiro(-8, 2.4, 3.6, 7); canteiro(4.6, 7.6, 2.6, 6); canteiro(-20.4, 2.4, 6, 2.6); canteiro(20, 2.4, 9, 2.6); canteiro(-4.2, 41.6, 1.6, 4.4)
	do -- bicicletário com duas bicicletas e um patinete largado
		local B, P = pincel(I, onde(14.4, G, 3.6, 0)); for k = 0, 4 do for _, z in { -0.8, 0.8 } do B(-2.6 + k * 1.3, 0.8, z, 0.12, 1.6, 0.12, CROMO, M.Metal) end; P(-2.6 + k * 1.3, 1.6, 0, 0.12, 0.12, 1.7, CROMO, M.Metal) end
		for k, x in { -2, 0.7 } do
			local c = if k == 1 then VERMELHO else AZUL
			for _, z in { -1.3, 1.5 } do for j = 0, 7 do local a = rad(j * 45); P(x, 0.95 + cos(a) * 0.8, z + sin(a) * 0.8, 0.14, 0.16, 0.7, PRETO, M.Plastic, j * 45, 0, 0) end; cilindro(P, x, 0.95, z, 0.14, 0.24, "x", CROMO, M.Metal) end
			barra(P, x, 0.95, -1.3, x, 2, -0.5, 0.14, c); barra(P, x, 2, -0.5, x, 2.1, 0.9, 0.14, c); barra(P, x, 0.9, 0, x, 2.1, 0.9, 0.14, c); barra(P, x, 0.9, 0, x, 2.5, -0.65, 0.14, c); barra(P, x, 0.95, 1.5, x, 2.9, 0.85, 0.14, c); P(x, 2.6, -0.7, 0.4, 0.16, 0.9, PRETO, M.Plastic); P(x, 2.9, 0.8, 1.4, 0.12, 0.12, FERRO, M.Metal)
		end
	end
	do -- bebedouro, placa com o mapa e a bola esquecida
		local B, P = pincel(I, onde(-5.4, G, 13.6, 40)); B(0, 1.4, 0, 1.4, 2.8, 1.4, PEDRA, M.Concrete); P(0, 2.9, 0, 1.8, 0.3, 1.8, BRANCO, M.Marble); P(0, 3.3, -0.4, 0.16, 0.6, 0.16, CROMO, M.Metal); P(0, 3.6, -0.2, 0.14, 0.14, 0.5, CROMO, M.Metal); B(0, 0.25, 1.3, 1.4, 0.5, 1.2, CONCRETO, M.Concrete)
		local C, Q = pincel(I, onde(5.6, G, 3.6, 200)); for _, l in { -1.9, 1.9 } do C(l, 2.8, 0, 0.3, 5.6, 0.3, MAD_ESC, M.Wood) end; Q(0, 4, 0, 4.2, 2.8, 0.2, GRAMA, M.Wood); Q(0, 5.7, 0, 4.8, 0.3, 1, VERMELHO, M.Wood); Q(0, 4, 0.12, 0.3, 2.4, 0.04, PEDRA); Q(1.1, 3.5, 0.12, 1.3, 0.7, 0.04, AGUA); Q(-1.2, 3.6, 0.12, 1.2, 0.9, 0.04, AREIA); Q(1.2, 4.6, 0.12, 0.8, 0.8, 0.05, VERMELHO); Q(-1.2, 4.7, 0.12, 1.4, 0.5, 0.05, LARANJA); Moveis.texto(I, onde(5.6, G, 3.6, 200), "MAPA", 0, 5.12, 0.14, 0.08, BRANCO)
		local _, W = pincel(I, onde(-5.6, G, 36, 0)); for k = 0, 2 do W(0, 0.6, 0, 1.1, 0.8, 0.8, if k == 0 then BRANCO else VERMELHO, M.Plastic, k * 60, k * 45, k * 60) end
	end
	return mod
end

return ParqueModelo
