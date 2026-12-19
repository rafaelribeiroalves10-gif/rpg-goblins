--!strict
-- Opções de customização + geração das caixas do visual (porte do personagem.html).
-- Coordenadas em "pixels" no estilo Minecraft: frente = +Z, cabeça 8x8x8, tronco 8x12x4, braços 4(ou 3)x12x4, pernas 4x12x4.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa
type Aparencia = Types.Aparencia

local Aparencia = {}

Aparencia.PELES = { "#f3d2b3", "#e8b98f", "#c98d62", "#a86a43", "#7a4a2c", "#4f2f1d" }
Aparencia.CORES_CABELO = { "#1c1512", "#3b2416", "#6b4426", "#a8763c", "#d8b46a", "#8a3b1e", "#8e8a85", "#dcdad4" }
Aparencia.OLHOS = { "#3b2a1f", "#7a5a2a", "#2f5a8a", "#3f6b3a", "#6b6f73" }
Aparencia.CALCAS = { "#3d5373", "#8a7a55", "#2b2b2e", "#4d5638" }
Aparencia.MOTO_CORES = { "#b3221c", "#1f1f22", "#1f4f9a", "#e6e6e0", "#5b5d5f", "#4d5638" }
Aparencia.CABELOS = {
	{ "careca", "Careca" }, { "raspado", "Raspado" }, { "curto", "Curto" }, { "baguncado", "Bagunçado" },
	{ "moicano", "Moicano" }, { "medio", "Médio" }, { "longo", "Longo" }, { "rabo", "Rabo de cavalo" }, { "coque", "Coque" },
}
Aparencia.BARBAS = {
	{ "nenhuma", "Nenhuma" }, { "rala", "Por fazer" }, { "bigode", "Bigode" },
	{ "cavanhaque", "Cavanhaque" }, { "cheia", "Cheia" }, { "lenhador", "Lenhador" },
}
Aparencia.SEXOS = { { "m", "Masculino" }, { "f", "Feminino" } }
Aparencia.DESGASTES = { { 0, "Limpo" }, { 1, "Sujo" }, { 2, "Detonado" } } :: { { any } }
Aparencia.MOTO_ESTADOS = { { 0, "Nova" }, { 1, "Rodada" }, { 2, "Enferrujada" } } :: { { any } }

Aparencia.PADRAO = {
	sexo = "m",
	pele = "#e8b98f",
	olhos = "#3b2a1f",
	cabelo = "curto",
	corCabelo = "#3b2416",
	barba = "rala",
	calca = "#3d5373",
	desgaste = 1,
	motoCor = "#b3221c",
	motoDesgaste = 1,
} :: Aparencia

local function chaves(pares: { { any } }): { any }
	local r = {}
	for _, p in pares do
		table.insert(r, p[1])
	end
	return r
end

-- Valida o que veio do cliente: só aceita valores das listas; o resto volta ao padrão.
function Aparencia.validar(bruto: any): Aparencia
	local P = Aparencia.PADRAO
	local t = if typeof(bruto) == "table" then bruto else {}
	local function pega(k: string, permitidos: { any }, padrao: any): any
		local v = t[k]
		if table.find(permitidos, v) then
			return v
		end
		return padrao
	end
	local c: Aparencia = {
		sexo = pega("sexo", chaves(Aparencia.SEXOS), P.sexo),
		pele = pega("pele", Aparencia.PELES, P.pele),
		olhos = pega("olhos", Aparencia.OLHOS, P.olhos),
		cabelo = pega("cabelo", chaves(Aparencia.CABELOS), P.cabelo),
		corCabelo = pega("corCabelo", Aparencia.CORES_CABELO, P.corCabelo),
		barba = pega("barba", chaves(Aparencia.BARBAS), P.barba),
		calca = pega("calca", Aparencia.CALCAS, P.calca),
		desgaste = pega("desgaste", chaves(Aparencia.DESGASTES), P.desgaste),
		motoCor = pega("motoCor", Aparencia.MOTO_CORES, P.motoCor),
		motoDesgaste = pega("motoDesgaste", chaves(Aparencia.MOTO_ESTADOS), P.motoDesgaste),
	}
	if c.sexo == "f" then
		c.barba = "nenhuma"
	end
	return c
end

local hex = Color3.fromHex
local PRETO = Color3.new(0, 0, 0)
local BRANCO = Color3.new(1, 1, 1)
local function mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, t)
end

export type Visual = {
	partes: Types.Partes, -- cabeca, tronco, bracoE, bracoD, pernaE, pernaD (sem as caixas de base)
	pele: Color3,
	camisa: Color3,
	calca: Color3,
	larguraBraco: number,
}

-- Gera as caixas extras do personagem (rosto, cabelo, barba, mangas, sujeira, botina...).
function Aparencia.montar(c: Aparencia): Visual
	local P: Types.Partes = { cabeca = {}, tronco = {}, bracoE = {}, bracoD = {}, pernaE = {}, pernaD = {} }
	local f = c.sexo == "f"
	local w = if f then 3 else 4
	local pele, hc, d = hex(c.pele), hex(c.corCabelo), c.desgaste
	local calca = hex(c.calca)
	local camisa = hex(({ "#efeee8", "#e3dccb", "#d2c6aa" })[d + 1])
	local sujo, sangue = hex("#5e4a30"), hex("#6a221b")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, cor: Color3, i: number?, mat: Enum.Material?)
		local n = i or 0
		table.insert(L, { o = Vector3.new(x - n, y - n, z - n), s = Vector3.new(sx + 2 * n, sy + 2 * n, sz + 2 * n), c = cor, mat = mat })
	end
	local H, T = P.cabeca, P.tronco

	-- rosto (frente da cabeça em z=4)
	local function F(x: number, y: number, sx: number, sy: number, cor: Color3)
		B(H, x, y, 4, sx, sy, 0.1, cor)
	end
	local branco = hex("#f1ede2")
	F(-3, 4, 1, 1, branco); F(2, 4, 1, 1, branco); F(-2, 4, 1, 1, hex(c.olhos)); F(1, 4, 1, 1, hex(c.olhos))
	if f then
		local cilio = hex("#221714")
		F(-3, 5, 2, 1, cilio); F(1, 5, 2, 1, cilio); F(-4, 5, 1, 1, cilio); F(3, 5, 1, 1, cilio); F(-1, 1, 2, 1, hex("#a5534f"))
	else
		local sb = mix(hc, PRETO, 0.3)
		F(-3, 5, 2, 1, sb); F(1, 5, 2, 1, sb); F(-1, 1, 2, 1, mix(pele, hex("#3a1f14"), 0.45))
	end
	F(-1, 3, 2, 1, mix(pele, PRETO, 0.13))
	if d >= 1 then F(2, 2, 1, 1, mix(pele, sujo, 0.35)) end
	if d == 2 then F(-3, 2, 1, 1, hex("#8a3328")); F(-4, 6, 1, 1, mix(pele, sujo, 0.3)) end

	-- barba
	if not f and c.barba ~= "nenhuma" then
		local function BF(x: number, y: number, sx: number, sy: number, cor: Color3?, z: number?)
			B(H, x, y, 4, sx, sy, z or 0.2, cor or hc)
		end
		local function lado(y0: number, y1: number, z0: number, z1: number, cor: Color3?)
			B(H, -4.2, y0, z0, 0.2, y1 - y0, z1 - z0, cor or hc); B(H, 4, y0, z0, 0.2, y1 - y0, z1 - z0, cor or hc)
		end
		local function cheia()
			BF(-4, 2, 8, 1); BF(-4, 1, 3, 1); BF(1, 1, 3, 1); BF(-4, 0, 8, 1); lado(0, 4, -1, 4.2); B(H, -3, -1, 1, 6, 1, 3.2, hc)
		end
		if c.barba == "rala" then
			local sc = mix(pele, hc, 0.45)
			BF(-4, 2, 8, 1, sc, 0.13); BF(-4, 1, 3, 1, sc, 0.13); BF(1, 1, 3, 1, sc, 0.13); BF(-4, 0, 8, 1, sc, 0.13); lado(0, 3, 0, 4.13, sc)
		elseif c.barba == "bigode" then
			BF(-2, 2, 4, 1); BF(-2, 1, 1, 1); BF(1, 1, 1, 1)
		elseif c.barba == "cavanhaque" then
			BF(-2, 2, 4, 1); BF(-2, 1, 1, 1); BF(1, 1, 1, 1); BF(-2, 0, 4, 1); B(H, -1, -1, 3, 2, 1, 1.2, hc)
		elseif c.barba == "cheia" then
			cheia()
		elseif c.barba == "lenhador" then
			cheia(); B(H, -3, -4, 3, 6, 3, 1.25, hc); B(H, -2, -5.5, 3.2, 4, 1.5, 1, hc)
		end
	end

	-- cabelo
	local function HB(x: number, y: number, z: number, sx: number, sy: number, sz: number, cor: Color3?)
		B(H, x, y, z, sx, sy, sz, cor or hc)
	end
	local function base(e: number, cor: Color3, yl: number, yt: number, yf: number, zl: number?)
		local zz = zl or 2.5
		HB(-4 - e, 8, -4 - e, 8 + 2 * e, e * 2, 8 + 2 * e, cor) -- topo
		HB(-4 - e, yf, 4, 8 + 2 * e, 8 - yf, e, cor) -- franja
		HB(-4 - e, yl, -4 - e, e, 8 - yl, zz + 4 + e, cor); HB(4, yl, -4 - e, e, 8 - yl, zz + 4 + e, cor) -- laterais
		HB(-4 - e, yt, -4 - e, 8 + 2 * e, 8 - yt, e, cor) -- nuca
	end
	local function raspado() base(0.06, mix(pele, hc, 0.55), 5, 4, 7, 1.5) end
	local amarra = mix(hc, PRETO, 0.5)
	local cab = c.cabelo
	if cab == "raspado" then
		raspado()
	elseif cab == "curto" then
		base(0.3, hc, 4, 3, 6)
	elseif cab == "baguncado" then
		base(0.3, hc, 4, 2, 6); HB(-3, 8.6, -2, 2, 1, 2); HB(0, 8.6, 0, 2, 1.3, 3); HB(2, 8.6, -4, 2, 0.8, 2); HB(-1, 8.6, 2.3, 2, 0.7, 2)
		HB(-4.3, 5, 4, 1, 1, 0.3); HB(3.3, 5, 4, 1, 1, 0.3); HB(-4.6, 6, -1, 0.3, 2, 2)
	elseif cab == "moicano" then
		raspado(); HB(-1, 8, -4.4, 2, 3, 8.8); HB(-1, 6.5, 4, 2, 1.5, 0.5); HB(-1, 4, -4.6, 2, 4, 0.6)
	elseif cab == "medio" then
		base(0.3, hc, 1, 1, 6, 1.5)
	elseif cab == "longo" then
		base(0.3, hc, -2, -6, 6, 2); HB(-4.4, -3, 2, 1.1, 3, 2.3); HB(3.3, -3, 2, 1.1, 3, 2.3)
	elseif cab == "rabo" then
		base(0.3, hc, 4, 3, 6); HB(-1.5, -1, -6.3, 3, 7, 2); HB(-1.6, 5, -4.7, 3.2, 1, 0.6, amarra)
	elseif cab == "coque" then
		base(0.3, hc, 4, 3, 6); HB(-2, 8.4, -4, 4, 3, 3.2); HB(-2.1, 8.4, -4.1, 4.2, 0.6, 3.4, amarra)
	end

	-- tronco (a camiseta branca é a cor do próprio Torso)
	if f then B(T, -3.5, 6.5, 2, 7, 2.5, 0.35, camisa) end
	B(T, -1.5, 11, 2, 3, 1, 0.08, pele)
	B(T, -2, 10.5, 2, 4, 0.5, 0.1, mix(camisa, PRETO, 0.12))
	B(T, -4.15, -0.15, -2.15, 8.3, 1.2, 4.3, mix(camisa, PRETO, 0.05))
	local function S(x: number, y: number, sx: number, sy: number, cor: Color3, tras: boolean?)
		local z = if tras then -2.06 else (if f and y >= 6 and y < 9 then 2.35 else 2)
		B(T, x, y, z, sx, sy, 0.06, cor)
	end
	if d >= 1 then
		local m = mix(camisa, sujo, 0.35)
		S(1, 3, 2, 2, m); S(-3, 8, 1, 1, m); S(2, 10, 1, 1, m); S(-2, 4, 3, 2, m, true); S(-3, 1, 2, 1, m)
	end
	if d == 2 then
		local m, v = mix(camisa, sujo, 0.55), mix(camisa, sangue, 0.5)
		S(-1, 5, 2, 2, m); S(2, 6, 2, 3, v); S(3, 5, 1, 1, v); S(-3, 9, 1, 2, m); S(1, 7, 2, 3, m, true)
		S(-2, 1.2, 2, 1, pele); S(-3, 1.2, 1, 1, mix(camisa, BRANCO, 0.4)); S(-4, 0, 1, 2, m)
	end

	-- braços: manga curta branca
	for _, s in { -1, 1 } do
		local L = if s < 0 then P.bracoE else P.bracoD
		B(L, -w / 2, -2, -2, w, 4, 4, camisa, 0.2)
		B(L, -w / 2, -2, -2, w, 0.6, 4, mix(camisa, PRETO, 0.1), 0.24)
		if d >= 1 then B(L, -w / 2, -10, -2, w, 1.5, 4, mix(pele, sujo, 0.35), 0.02) end
		if d == 2 and s > 0 then
			B(L, -w / 2, -7, -2, w, 1.5, 4, hex("#d8cfb8"), 0.12, Enum.Material.Fabric)
			B(L, -w / 2, -6.8, 2.12, 1, 0.8, 0.08, mix(hex("#d8cfb8"), sangue, 0.6))
		end
		if d == 2 and s < 0 then B(L, -w / 2, -4, 2, w, 0.4, 0.06, hex("#8a3328")) end
	end

	-- pernas: botina e rasgos
	for _, s in { -1, 1 } do
		local L = if s < 0 then P.pernaE else P.pernaD
		B(L, -2, -12, -2, 4, 2.5, 4, hex("#3b2c21"), 0.12)
		B(L, -2, -12, -2, 4, 0.5, 4, hex("#1e1712"), 0.18)
		if d == 2 and s < 0 then
			B(L, -1, -7, 2, 2, 2, 0.08, pele)
			B(L, -1.5, -7.5, 2, 3, 0.5, 0.1, mix(calca, BRANCO, 0.35)); B(L, -1.5, -5, 2, 3, 0.5, 0.1, mix(calca, BRANCO, 0.35))
		elseif d >= 1 then
			B(L, -1.5, -7, 2, 3, 2, 0.06, mix(calca, sujo, 0.4))
		end
		if d >= 1 then B(L, -2, -9.5, -2, 4, 1, 4, mix(calca, sujo, 0.45), 0.04) end
	end

	return { partes = P, pele = pele, camisa = camisa, calca = calca, larguraBraco = w }
end

-- Limites em pixels de cada parte (para encaixar as caixas na parte R6 de mesmo nome)
Aparencia.LIMITES = {
	cabeca = { min = Vector3.new(-4, 0, -4), max = Vector3.new(4, 8, 4) },
	tronco = { min = Vector3.new(-4, 0, -2), max = Vector3.new(4, 12, 2) },
	braco = { min = Vector3.new(-2, -10, -2), max = Vector3.new(2, 2, 2) }, -- x é ajustado pela largura do braço
	perna = { min = Vector3.new(-2, -12, -2), max = Vector3.new(2, 0, 2) },
}
-- Caricatura: a CABEÇA desenhada é maior que a peça "Head" de verdade (cabeção de desenho animado); olhos, boca,
-- cabelo, barba e capacete crescem junto. Cresce para cima, a partir do pescoço. A peça Head (colisão e tiro na
-- cabeça) continua com CABECA_STUDS.
Aparencia.CARICATURA = 1.25

-- quadro do espaço de pixels de uma parte R6 (CFrame da peça já com o giro de 180°): mn/mx = limites em pixels.
-- Na cabeça aplica a CARICATURA mantendo a base no pescoço.
function Aparencia.quadroParte(nome: string, cf: CFrame, tamanho: Vector3, mn: Vector3, mx: Vector3): (CFrame, Vector3)
	local esc = tamanho / (mx - mn)
	if nome == "cabeca" then
		local k = Aparencia.CARICATURA
		esc *= k
		cf *= CFrame.new(0, (k - 1) * tamanho.Y / 2, 0)
	end
	return cf * CFrame.new(-(mn + mx) / 2 * esc), esc
end

-- Qual parte R6 recebe cada lista (o "E" da web fica do lado direito do personagem)
Aparencia.PARTE_R6 = {
	cabeca = "Head", tronco = "Torso",
	bracoE = "Right Arm", bracoD = "Left Arm",
	pernaE = "Right Leg", pernaD = "Left Leg",
}

return Aparencia
