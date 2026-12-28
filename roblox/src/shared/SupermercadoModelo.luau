--!strict
-- O MERCADÃO PEDRAVALE, na RUA DO MERCADO (mapa da escola): estacionamento com carrinhos, caixas, corredores de gôndola,
-- hortifrúti, padaria, bebidas geladas, congelados, açougue no fundo, câmara fria, vestiário, gerência com cofre e depósito
-- com doca. Tudo que está à venda é item de verdade (mod.produtos, sistema Prateleiras). Quem defende é o AÇOUGUEIRO (CHEFE), com os ajudantes dele (sistema Zumbis, ninho com chefe).
-- 1 unidade = 1 stud; origem na beira da calçada, no meio do terreno; z cresce para dentro. Montado pelo sistema Supermercado.
local Letras = require(script.Parent.Letras)
local RuasModelo = require(script.Parent.RuasModelo)
local Moveis = require(script.Parent.MoveisModelo)
local Portas = require(script.Parent.PortasModelo)
local HospitalModelo = require(script.Parent.HospitalModelo)
local Itens = require(script.Parent.Itens)
local FabricaModelo = require(script.Parent.FabricaModelo)
local CentroModelo = require(script.Parent.CentroModelo)

local SupermercadoModelo = {}

SupermercadoModelo.RUA = 2
SupermercadoModelo.LUGARES = { supermercado = { nome = "Supermercado", lado = -1, centro = 282, largura = 88, fundo = 72 } } :: { [string]: FabricaModelo.Lugar }
SupermercadoModelo.CHEFE = { id = "chefe5", pos = Vector3.new(0, 0.3, 47.6) } -- o Açougueiro (ChefesModelo), na frente do açougue

local hex = Color3.fromHex
local M = Enum.Material
local CONCRETO, CONC_ESC, PISO, ASFALTO, CREME = hex("#8d877d"), hex("#635f58"), hex("#c4beae"), hex("#3c3936"), hex("#d9cdb0")
local FERRO, FERRO_CL, CROMO, PRETO, BRANCO, VERMELHO, AMARELO = hex("#3a3d41"), hex("#7d838a"), hex("#b4babf"), hex("#1c1d1f"), hex("#e2ddcf"), hex("#a83228"), hex("#d8a62a")
local MADEIRA, MAD_ESC, AZUL, VERDE, VIDRO, SANGUE, CARNE, GELO, LARANJA = hex("#8a6238"), hex("#5f4328"), hex("#3d6e8f"), hex("#4f7a5a"), hex("#7fa3b0"), hex("#6e2620"), hex("#9a4038"), hex("#b9d3dc"), hex("#c9702a")
local cilindro, pincel = Moveis.cilindro, Moveis.pincel

function SupermercadoModelo.quadro(qual: string): (Vector3, number)
	local g = SupermercadoModelo.LUGARES[qual]
	return RuasModelo.ponto(SupermercadoModelo.RUA, g.lado * FabricaModelo.FRENTE, g.centro), RuasModelo.giro(SupermercadoModelo.RUA) + g.lado * math.pi / 2
end

type L = Moveis.Lista
type A = Moveis.Abres
type Sorteio = (number, number) -> number
type Produtos = { HospitalModelo.Produto }
-- põe à venda umas unidades de um item num pedaço de prateleira: cf no meio dele (frente = +Z), larg x prof x alt
local function vende(PR: Produtos, cf: CFrame, id: string, larg: number, prof: number, alt: number, ate: number, r: Sorteio, onde: string, porta: string?)
	local a, b = Itens.medida(id)
	local t = b - a
	local esc = math.min(0.13, alt / t.Y, larg / t.X, prof / t.Z)
	local dx, dz = t.X * esc + 0.07, t.Z * esc + 0.06
	local col, fila = math.max(1, math.floor((larg + 0.07) / dx)), math.max(1, math.floor((prof + 0.06) / dz))
	col = math.min(col, ate)
	fila = math.min(fila, math.ceil(ate / col))
	local n = math.min(ate, col * fila)
	if n > 1 and r(0, 1) < 0.3 then n -= 1 end -- alguém já levou um
	local vagas: { CFrame } = {}
	-- a primeira da lista é a última a sair: enche do fundo para a frente, e quem compra tira da frente
	for k = 0, n - 1 do table.insert(vagas, cf * CFrame.new((k % col - (col - 1) / 2) * dx, 0, (math.floor(k / col) - (fila - 1) / 2) * dz) * CFrame.Angles(0, math.rad(r(-7, 7)), 0)) end
	table.insert(PR, { cf = cf, id = id, vagas = vagas, esc = esc, onde = onde, porta = porta })
end
local function carrinho(I: L, q: CFrame, caido: boolean?)
	local S, V = pincel(I, if caido then q * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(88)) * CFrame.new(0, -1.6, 0) else q)
	S(0, 2, 0, 1.7, 0.1, 2.8, CROMO, M.Metal)
	for _, x in { -0.85, 0.85 } do for k = 0, 2 do V(x, 2.3 + k * 0.45, 0, 0.07, 0.08, 2.8, CROMO, M.Metal) end; V(x, 1.1, 0, 0.1, 1.8, 0.1, CROMO, M.Metal, 14, 0, 0); for _, z in { -1, 1 } do cilindro(V, x, 0.2, z, 0.2, 0.14, "x", PRETO, M.Plastic) end; for k = 0, 3 do V(x, 2.7, -1.3 + k * 0.87, 0.07, 1.3, 0.07, CROMO, M.Metal) end end
	for _, z in { -1.4, 1.4 } do for k = 0, 2 do V(0, 2.3 + k * 0.45, z, 1.7, 0.08, 0.07, CROMO, M.Metal) end end
	V(0, 3.6, -1.7, 1.9, 0.18, 0.18, VERMELHO, M.Plastic)
end
-- gôndola de dois lados, ao longo de Z (q no meio); em cada prateleira, 4 lugares por lado
local function gondola(I: L, PR: Produtos, q: CFrame, comp: number, r: Sorteio, nome: string, ids: { string })
	local S, V = pincel(I, q)
	S(0, 0.3, 0, 2.6, 0.6, comp, FERRO, M.Metal); S(0, 3.6, 0, 0.16, 6.2, comp, BRANCO, M.Metal)
	for _, z in { -comp / 2 + 0.1, comp / 2 - 0.1 } do V(0, 3.6, z, 0.4, 6.4, 0.2, VERMELHO, M.Metal) end
	local w = (comp - 0.6) / 4
	for p = 0, 3 do
		local y = 0.62 + p * 1.55
		for _, l in { -1, 1 } do
			if p > 0 then S(l * 0.66, y - 0.02, 0, 1.2, 0.1, comp - 0.4, FERRO_CL, M.Metal); V(l * 1.28, y - 0.02, 0, 0.06, 0.22, comp - 0.4, if (p + l) % 2 == 0 then AMARELO else BRANCO) end
			for k = 0, 3 do
				local id = ids[(p + math.floor(k / 2) + (if l > 0 then 2 else 0)) % #ids + 1]
				local z = -comp / 2 + 0.3 + (k + 0.5) * w
				vende(PR, q * CFrame.new(l * 0.7, y + 0.04, z) * CFrame.Angles(0, l * math.pi / 2, 0), id, w - 0.3, 1.05, 1.2, 3, r, nome)
				if p > 0 then V(l * 1.32, y - 0.02, z, 0.04, 0.16, 0.7, BRANCO) end -- etiqueta de preço
			end
		end
	end
end
-- banca do hortifrúti: caixotes de fruta e milho
local function banca(I: L, PR: Produtos, q: CFrame, r: Sorteio, k: number)
	local S, V = pincel(I, q)
	S(0, 1.1, 0, 4, 2.2, 3.6, MADEIRA, M.Wood)
	for _, x in { -1, 1 } do
		V(x, 2.4, 0, 1.9, 0.3, 3.5, MAD_ESC, M.Wood); for _, l in { -1, 1 } do V(x + l * 0.9, 2.7, 0, 0.12, 0.6, 3.5, MADEIRA, M.Wood); V(x, 2.7, l * 1.72, 1.9, 0.6, 0.12, MADEIRA, M.Wood) end
		for _, z in { -0.84, 0.84 } do vende(PR, q * CFrame.new(x, 2.56, z), ({ "maca", "laranja", "banana", "milho" })[(k + (if x > 0 then 1 else 0)) % 4 + 1], 1.6, 1.5, 0.8, 4, r, "Hortifrúti") end
	end
end
-- geladeira de bebida: porta de vidro que abre; 3.2 x 8 x 2.4 (frente = +Z)
local function geladeira(I: L, AB: A, PR: Produtos, q: CFrame, acesa: boolean, r: Sorteio, n: number)
	local S, V = pincel(I, q)
	S(0, 4, -1.05, 3.2, 8, 0.2, BRANCO, M.Metal); for _, x in { -1.5, 1.5 } do S(x, 4, 0, 0.2, 8, 2, BRANCO, M.Metal) end; S(0, 7.6, 0, 3, 0.8, 2, AZUL, M.Metal); S(0, 0.4, 0, 3, 0.8, 2, FERRO, M.Metal)
	V(0, 7.1, 0.5, 2.8, 0.1, 0.3, if acesa then GELO else FERRO_CL, if acesa then M.Neon else M.Plastic)
	for k = 0, 3 do V(0, 1.4 + k * 1.4, -0.1, 2.8, 0.08, 1.7, CROMO, M.Metal); for _, l in { -1, 1 } do vende(PR, q * CFrame.new(l * 0.7, 1.44 + k * 1.4, 0), ({ "refrigerante", "agua", "leite" })[(n + k + (if l > 0 then 1 else 0)) % 3 + 1], 1.25, 1.3, 1.1, 3, r, "Geladeira de bebidas", "Geladeira de bebidas") end end
	local f, _, P = Moveis.folha(q * CFrame.new(-1.6, 4, 1.05), CFrame.Angles(0, math.rad(-105), 0))
	P(1.6, 0, 0, 2.8, 5.9, 0.08, VIDRO, M.Glass); for _, x in { 0.12, 3.08 } do P(x, 0, 0, 0.24, 6.3, 0.16, FERRO, M.Metal) end; for _, y in { -3.05, 3.05 } do P(1.6, y, 0, 3.2, 0.24, 0.16, FERRO, M.Metal) end; P(2.95, 0, 0.18, 0.14, 1.4, 0.16, CROMO, M.Metal)
	Moveis.guarda(AB, q, "Geladeira de bebidas", nil, "metal", Vector3.new(0, 4, 1.2), 0.7, { f }, {}); AB[#AB].aberto = n % 3 == 0 -- umas já ficaram abertas
end
-- freezer deitado de congelados: a tampa levanta; 3.4 x 3 x 2.6
local function freezer(I: L, AB: A, PR: Produtos, q: CFrame, ids: { string }, r: Sorteio, aberto: boolean)
	local S, V = pincel(I, q)
	S(0, 0.2, 0, 3.4, 0.4, 2.6, FERRO, M.Metal); for _, z in { -1.2, 1.2 } do S(0, 1.6, z, 3.4, 2.5, 0.2, BRANCO, M.Metal) end; for _, x in { -1.6, 1.6 } do S(x, 1.6, 0, 0.2, 2.5, 2.2, BRANCO, M.Metal) end
	V(0, 1.6, 0, 3, 0.1, 2.2, GELO, M.Ice); V(0, 1.6, 1.32, 3.4, 0.5, 0.05, AZUL)
	local f, _, P = Moveis.folha(q * CFrame.new(0, 2.92, -1.3), CFrame.Angles(math.rad(-80), 0, 0))
	for _, z in { 0.2, 2.4 } do P(0, 0, z, 3.4, 0.16, 0.4, BRANCO, M.Metal) end; for _, x in { -1.5, 1.5 } do P(x, 0, 1.3, 0.4, 0.16, 1.8, BRANCO, M.Metal) end; P(0, 0, 1.3, 2.6, 0.06, 1.8, VIDRO, M.Glass); P(0, 0.05, 2.66, 1, 0.14, 0.12, CROMO, M.Metal)
	Moveis.guarda(AB, q, "Freezer", nil, "metal", Vector3.new(0, 2.8, 1.2), 0.8, { f }, {}); AB[#AB].aberto = aberto
	for k, x in { -0.75, 0.75 } do for j, z in { -0.55, 0.55 } do vende(PR, q * CFrame.new(x, 1.66, z), ids[(k + j) % #ids + 1], 1.4, 1.05, 1.1, 2, r, "Freezer", "Freezer") end end
end
-- meia carcaça pendurada no gancho (q no trilho)
local function carcaca(I: L, PR: Produtos, q: CFrame, giro: number)
	table.insert(PR, { cf = q * CFrame.new(0, -4.4, 0), id = "carne", vagas = {}, esc = 0.13, onde = "Meia carcaça", corte = 2 })
	local _, V = pincel(I, q * CFrame.Angles(0, math.rad(giro), 0))
	V(0, -0.7, 0, 0.1, 1.4, 0.1, CROMO, M.Metal); V(0, -2, 0, 0.8, 1.6, 0.7, CARNE, M.Plastic); V(0, -4, 0, 1.6, 2.8, 0.9, CARNE, M.Plastic); V(0, -5.8, 0.1, 1.1, 1, 0.7, CARNE, M.Plastic)
	for k = 0, 3 do V(0, -3.1 - k * 0.6, 0.47, 1.3, 0.16, 0.06, BRANCO, M.Plastic) end
end

function SupermercadoModelo.montar(_: string): FabricaModelo.Modelo
	local o = FabricaModelo.obra(6151)
	local r, mod = o.r, o.mod
	local I, AB = mod.inclinado, mod.abrir
	local PR: Produtos = {}
	mod.produtos = PR
	local P = CentroModelo.planta(o, function(u, b) return u, b end)
	local S, V, q, muro, porta, vidro, em = P.S, P.V, P.q, P.muro, P.porta, P.vidro, P.em
	local X, Z0, Z1, Y, H, F = 36, 22, 70, 0.3, 14, 58 -- F = parede do fundo da loja

	-- ===== estacionamento =====
	V(-44, 0, 0, 88, 0.08, Z0, ASFALTO, M.Asphalt); for _, x in { -44, X } do V(x, 0, Z0, 8, 0.07, 50, CONCRETO, M.Concrete) end; V(-X, 0, Z1, X * 2, 0.07, 2, CONCRETO, M.Concrete)
	for _, l in { -1, 1 } do for k = 0, 4 do V(l * (9 + k * 7.6) - 0.15, 0.08, 1, 0.3, 0.02, 12, BRANCO) end; S(if l < 0 then -44 else 8.6, 0, 0, 35.4, 1, 0.6, CONC_ESC, M.Concrete) end
	for k = 0, 5 do V(-6 + k * 2.2, 0.08, 15.5, 1.3, 0.02, 5, AMARELO) end
	S(-6.8, 0, Z0 - 2, 13.6, 0.18, 2, CONCRETO, M.Concrete)
	o.carro("kombi", "aberto", AZUL, 20.4, 0.08, 7.4, false, 1, true); o.carro("seda", "batido", VERMELHO, -28, 0.08, 7.6, false, -1, true)
	S(-42.6, 0, 1.4, 1, 17, 1, FERRO, M.Metal); S(-37.4, 0, 1.4, 1, 17, 1, FERRO, M.Metal); V(-43.4, 11, 1.2, 7.8, 5, 1.4, VERMELHO, M.Metal) -- totem
	for _, s in { -1, 1 } do Letras.escrever(mod.visual, "MERCADAO", -39.5, 14, if s < 0 then 1.18 else 2.62, 0.19, 0.06, s, BRANCO); Letras.escrever(mod.visual, "OFERTAS", -39.5, 12.3, if s < 0 then 1.18 else 2.62, 0.17, 0.06, s, AMARELO) end
	for _, x in { 30, 42 } do for _, z in { 13, 20 } do S(x, 0, z, 0.3, 7, 0.3, CROMO, M.Metal) end end; V(29.6, 7, 12.6, 13, 0.3, 8, VERMELHO, M.Metal) -- abrigo dos carrinhos
	for k = 0, 4 do carrinho(I, q(33 + k * 1.95, 0.08, 16.6 + r(-0.3, 0.3), 180)) end; carrinho(I, q(-13, 0.08, 9, 30)); carrinho(I, q(10.6, 0.08, 17, 70), true); carrinho(I, q(2.6, 0.08, 5, -20))
	CentroModelo.corpo(I, q(-9.4, 0.08, 16, 70), AZUL); P.suja(-40, 40, 1, 20, 0.08, 26, BRANCO)

	-- ===== casca =====
	S(-X, 0, Z0, X * 2, Y, Z1 - Z0, CONCRETO, M.Concrete); V(-X + 0.8, Y, Z0 + 0.8, X * 2 - 1.6, 0.03, F - Z0 - 0.8, PISO, M.Marble)
	local frente = { { -33, -23, 2.4, 9.4 }, { -20, -9, 2.4, 9.4 }, { -6, 6, 0, 9.4 }, { 9, 20, 2.4, 9.4 }, { 23, 33, 2.4, 9.4 } }
	muro(true, -X, X, Z0, Y, H, frente, CREME, 0.8, M.Plaster)
	for k, v in frente do if k ~= 3 then vidro(true, v[1], v[2], Z0 + 0.4, Y + 2.4, Y + 9.4, 4, FERRO, 0.5) end end
	for _, x in { -6, 5 } do vidro(true, x, x + 1, Z0 + 0.4, Y, Y + 9.4, 1, FERRO, 1) end
	porta(true, -5, 5, Z0 + 0.78, Y, 9.4, "vidro", FERRO, { correr = true, nome = "Entrada do mercado", aberta = true })
	for _, x in { -X, X - 0.8 } do muro(false, Z0 + 0.8, Z1 - 0.8, x, Y, H, if x > 0 then { { 60, 68, 0, 9 } } else { { 63, 67, 0, 7.4 } }, CREME, 0.8, M.Plaster) end
	muro(true, -X, X, Z1 - 0.8, Y, H, {}, CREME, 0.8, M.Plaster)
	S(-X, Y + H, Z0, X * 2, 0.8, Z1 - Z0, CONC_ESC, M.Concrete)
	for _, z in { Z0, Z1 - 0.6 } do S(-X, Y + H + 0.8, z, X * 2, 1.4, 0.6, CREME, M.Plaster) end; S(X - 0.6, Y + H + 0.8, Z0 + 0.6, 0.6, 1.4, Z1 - Z0 - 1.2, CREME, M.Plaster); S(-X, Y + H + 0.8, Z0 + 0.6, 0.6, 1.4, 29.4, CREME, M.Plaster); S(-X, Y + H + 0.8, 56, 0.6, 1.4, 13.4, CREME, M.Plaster)
	V(-X - 0.16, 10.6, Z0 - 0.16, X * 2 + 0.32, 1, 0.16, VERMELHO, M.Metal); V(-X - 0.16, 11.6, Z0 - 0.16, X * 2 + 0.32, 0.4, 0.16, AMARELO, M.Metal); for _, x in { -X - 0.16, X } do V(x, 10.6, Z0, 0.16, 1, Z1 - Z0, VERMELHO, M.Metal) end
	S(-21, 12.4, Z0 - 0.8, 42, 6.2, 0.8, VERMELHO, M.Metal); Letras.escrever(mod.visual, "MERCADAO", 0, 16.4, Z0 - 0.82, 0.62, 0.2, -1, BRANCO); Letras.escrever(mod.visual, "PEDRAVALE", 0, 13.5, Z0 - 0.82, 0.24, 0.16, -1, AMARELO)
	S(-9, 9.9, Z0 - 4.4, 18, 0.5, 4.4, FERRO, M.Metal); for _, x in { -8.4, 7.8 } do S(x, 0, Z0 - 4, 0.6, 9.9, 0.6, CROMO, M.Metal) end
	table.insert(mod.escadas, { o = Vector3.new(-X - 1, 0, 53), s = Vector3.new(1, 18, 2), c = FERRO, mat = M.Metal })

	-- ===== caixas =====
	for n, x in { -22, -15, -8, 8, 15 } do
		local c = if n == 2 then FERRO_CL else BRANCO
		S(x - 1.1, Y, 26, 2.2, 2.9, 6, c, M.Metal); V(x - 0.8, Y + 2.9, 26.2, 1.6, 0.06, 3, PRETO, M.Plastic); V(x - 1.2, Y + 1.8, 25.9, 2.4, 0.4, 6.2, VERMELHO, M.Plastic)
		Moveis.registradora(I, q(x, Y + 2.92, 30.6, 90), AB)
		V(x - 0.1, Y + 2.9, 26, 0.2, 5.4, 0.2, CROMO, M.Metal); V(x - 0.8, Y + 8.2, 25.7, 1.6, 1.4, 0.8, if n % 2 == 0 then VERDE else FERRO_CL, if n % 2 == 0 then M.Neon else M.Plastic); Letras.escrever(mod.visual, tostring(n), x, Y + 8.9, 25.68, 0.18, 0.04, -1, PRETO)
	end
	Moveis.papelao(I, q(-26.4, Y, 28, 90), AB, 2.2, 1.6, 1.8, "cozinha"); CentroModelo.lanches(I, AB, q(34, Y, 27.4, -90), VERMELHO); for k = 0, 1 do Moveis.armario(I, q(-33.8, Y, 26.4 + k * 3.4, 90), false, r, AB, AZUL, "roupa") end -- guarda-volumes
	carrinho(I, q(3, Y, 34, 200), true); carrinho(I, q(-11.6, Y, 34.4, 10))

	-- ===== gôndolas =====
	local nomes = { "MASSAS", "LANCHES", "LIMPEZA", "DOCES", "LATAS" }
	for n = 1, 5 do
		local x = -25.5 + n * 8.5
		gondola(I, PR, q(x, Y, 39.4, 0), 9.6, r, ({ "Massas", "Lanches", "Limpeza", "Doces", "Latas" })[n], ({
			{ "macarrao", "pao", "macarrao", "bolacha" }, { "salgadinho", "barra", "bolacha" }, { "alcool", "pano", "fita", "alcool", "lenha" }, { "chocolate", "barra", "bolacha" }, { "comida", "sardinha", "refrigerante" },
		})[n])
		V(x - 2.3, Y + 9.2, 34.6, 4.6, 1.5, 0.16, VERMELHO, M.Metal); for _, xx in { -2, 2 } do V(x + xx - 0.04, Y + 10.7, 34.64, 0.08, 3.3, 0.08, PRETO) end; Letras.escrever(mod.visual, nomes[n], x, Y + 9.95, 34.58, 0.13, 0.04, -1, BRANCO)
		Moveis.papelao(I, q(x, Y, 33.2, 180), AB, 2.2, 1.7, 1.8, "cozinha")
	end
	em(mod.suprimentos, -12.7, Y, 40); em(mod.suprimentos, 4.2, Y, 37.6); em(mod.suprimentos, 12.7, Y, 42)

	-- ===== hortifrúti e padaria (esquerda) =====
	for k = 0, 5 do banca(I, PR, q(if k % 2 == 0 then -33 else -25.6, Y, 36 + math.floor(k / 2) * 4.4, 0), r, k) end
	V(-34.9, Y + 8.6, 34, 0.14, 2, 13, VERDE, M.Metal); Moveis.texto(I, q(-34.74, Y + 9.6, 40.5, 90), "HORTIFRUTI", 0, 0, 0, 0.26, BRANCO)
	S(-31.5, Y, 50, 1.6, 3, 7, MADEIRA, M.Wood); V(-31.7, Y + 3, 49.9, 2, 0.16, 7.2, BRANCO, M.Marble); for k = 0, 3 do vende(PR, q(-30.7, Y + 3.17, 51 + k * 1.7, 90), "pao", 1.5, 1.7, 0.9, 3, r, "Padaria") end
	Moveis.fogao(I, q(-34.2, Y, 51.8, 90)); Moveis.gaveteiro(I, q(-34.2, Y, 55.4, 90), AB, "Armário da padaria", "cozinha", 3.2, 3.2, 1.8, 3, MADEIRA, M.Wood)
	V(-35.1, Y + 8.6, 49.4, 0.14, 2, 7.8, LARANJA, M.Metal); Moveis.texto(I, q(-34.94, Y + 9.6, 53.3, 90), "PADARIA", 0, 0, 0, 0.22, BRANCO)
	em(mod.suprimentos, -29, Y, 47.6)

	-- ===== bebidas e congelados (direita) =====
	for k = 0, 5 do geladeira(I, AB, PR, q(33.9, Y, 33.4 + k * 3.4, -90), k % 3 ~= 1, r, k) end
	for k = 0, 2 do freezer(I, AB, PR, q(25.4, Y, 35.6 + k * 4.4, -90), if k == 1 then { "sorvete" } else { "congelado", "carne" }, r, k == 1) end
	V(35.04, Y + 8.6, 32, 0.14, 2, 20, AZUL, M.Metal); Moveis.texto(I, q(35, Y + 9.6, 42, -90), "BEBIDAS", 0, 0, 0, 0.26, BRANCO)
	V(24, Y + 0.03, 46.6, 5, 0.02, 3, GELO, M.Glass); em(mod.suprimentos, 29.6, Y, 48.6)

	-- ===== açougue =====
	S(-12, Y, 51, 24, 1.8, 2.4, BRANCO, M.Metal); S(-12, Y + 3.7, 51.9, 24, 0.16, 1.5, CROMO, M.Metal); V(-12, Y + 1.8, 51, 24, 1.9, 0.1, VIDRO, M.Glass); for _, x in { -12, -4.1, 3.9, 11.8 } do V(x, Y + 1.8, 51, 0.2, 2, 2.4, FERRO, M.Metal) end
	for k = 0, 8 do local kx = -10.6 + k * 2.65; vende(PR, q(kx, Y + 1.81, 52.1, 180), "carne", 1.9, 1.5, 0.9, 3, r, "Balcão do açougue") end; V(-12, Y + 0.6, 50.94, 24, 0.7, 0.06, VERMELHO)
	V(-12, Y + 9, F - 0.18, 24, 2.4, 0.18, VERMELHO, M.Metal); Letras.escrever(mod.visual, "ACOUGUE", 0, Y + 10.2, F - 0.2, 0.32, 0.1, -1, BRANCO)
	V(-12, Y, F - 0.08, 24, 6, 0.08, hex("#c3d2cf"), M.Marble); V(-11, Y + 8.5, 56.4, 12, 0.16, 0.16, CROMO, M.Metal); for _, x in { -10.6, 0.6 } do V(x, Y + 8.6, 56.4, 0.12, 5.4, 0.12, FERRO, M.Metal) end; for k = 0, 2 do carcaca(I, PR, q(-9.4 + k * 3.6, Y + 8.5, 56.4, 0), k * 34 - 20) end
	S(8, Y, 55.6, 3.6, 2.8, 2, MADEIRA, M.Wood); vende(PR, q(9, Y + 2.81, 56.4, 180), "carne", 1.6, 1.4, 0.9, 2, r, "Tábua do açougueiro"); do local _, T = pincel(I, q(10.6, Y + 2.8, 56.4, 20)); T(0, 0.5, 0, 0.12, 0.9, 1.3, CROMO, M.Metal); T(0, 1.1, 0.4, 0.16, 0.3, 0.3, MAD_ESC, M.Wood, -30, 0, 0) end
	P.suja(-13, 13, 45, 50.6, Y + 0.05, 14, SANGUE); P.suja(-11, 8, 53.6, 57, Y + 0.05, 10, SANGUE); CentroModelo.corpo(I, q(-16.4, Y, 48, 30), VERDE)
	em(mod.curas, -10.6, Y, 54.6)

	-- ===== salas do fundo =====
	local function estante(x: number, nome: string, ids: { string })
		local qe = q(x, Y, Z1 - 2.1, 180)
		Moveis.estante(I, qe, "vazia", r)
		for p = 0, 3 do for k = 0, 2 do vende(PR, qe * CFrame.new(-2.2 + k * 2.2, 0.58 + p * 2.3, 0), ids[(p + k) % #ids + 1], 1.9, 1.8, 1.7, 4, r, nome) end end
	end
	muro(true, -X + 0.8, X - 0.8, F, Y, H, { { -28, -24, 0, 7.4 }, { -17.6, -14, 0, 7.4 }, { 1.4, 6, 0, 8.4 }, { 17, 25, 0, 9 } }, BRANCO, 0.6, M.Plaster)
	for _, x in { -20.6, -7.6, 13 } do muro(false, F + 0.6, Z1 - 0.8, x, Y, H, {}, BRANCO, 0.6, M.Plaster) end
	porta(true, -28, -24, F + 0.3, Y, 7.4, "madeira", MADEIRA, { nome = "Gerência" }); porta(true, -17.6, -14, F + 0.3, Y, 7.4, "madeira", BRANCO, { nome = "Vestiário" }); porta(true, 1.4, 6, F + 0.3, Y, 8.4, "aco", CROMO, { nome = "Câmara fria" }); porta(true, 17, 25, F + 0.3, Y, 9, "ferro", VERDE, { dupla = true, nome = "Depósito", aberta = true })
	porta(false, 63, 67, -X + 0.4, Y, 7.4, "ferro", FERRO, { nome = "Saída da gerência" })
	-- gerência
	V(-X + 0.8, Y, F + 0.6, 14.6, 0.03, 10.6, hex("#7a4a3a"), M.Fabric); CentroModelo.escrivaninha(I, AB, q(-27, Y, 64.6, 180), r, MADEIRA, PRETO); Moveis.cofre(I, q(-22.4, Y, 67.6, 180), AB); Moveis.gaveteiro(I, q(-33.4, Y, 60, 0), AB, "Arquivo", "arquivo", 2.2, 4.6, 1.8, 3, FERRO_CL, M.Metal); Moveis.mural(I, q(-26, Y, Z1 - 0.8, 180), r)
	-- vestiário
	for k = 0, 2 do Moveis.armario(I, q(-18.4 + k * 3.8, Y, Z1 - 2.2, 180), false, r, AB, ({ AZUL, VERDE, AZUL })[k + 1], "roupa") end; S(-15, Y, 63.4, 5, 1.6, 1.4, MADEIRA, M.Wood); Moveis.caixaSocorros(I, q(-10, Y, F + 0.6, 0), AB); em(mod.curas, -9.4, Y, 62)
	-- câmara fria: gelo no chão, carcaças e o prêmio de quem passou pelo Açougueiro
	V(-7, Y, F + 0.6, 20, 0.04, 10.6, GELO, M.Ice); for _, z in { 62.4, 66.6 } do V(-7, Y + 8.6, z, 20, 0.16, 0.16, CROMO, M.Metal) end
	for k = 0, 3 do carcaca(I, PR, q(-5 + k * 2, Y + 8.6, 66.6, 0), k * 47); if k > 1 then carcaca(I, PR, q(5 + k * 2, Y + 8.6, 62.4, 0), k * 31) end end; for k = 0, 9 do V(-6 + k * 2, Y + H - r(0.6, 1.8), r(60, 68), 0.24, 2, 0.24, GELO, M.Ice) end
	estante(-3, "Estante da câmara", { "carne", "congelado", "leite", "sorvete" }); estante(8, "Estante da câmara", { "congelado", "carne", "sorvete", "leite" }); freezer(I, AB, PR, q(-5.2, Y, 62, 90), { "carne", "congelado" }, r, false)
	em(mod.suprimentos, 0, Y, 64.4); em(mod.suprimentos, 9.6, Y, 65.4); em(mod.armas, 3.6, Y, 65.8)
	-- depósito, com a doca na lateral
	Portas.enrolar(AB, q(X - 0.4, Y, 68, 90) * CFrame.new(0.05, 0, 0), 7.9, 8.95, FERRO_CL, { nome = "Doca" })
	estante(18, "Estoque", { "comida", "agua", "macarrao", "sardinha", "refrigerante" }); estante(25.4, "Estoque", { "fita", "alcool", "pano", "lenha", "sucata" })
	Moveis.caixote(I, q(15.6, Y, 64.6, 90), 3.4, 1.9, 2.4, false, AMARELO, AB, "cozinha"); Moveis.papelao(I, q(29.4, Y, 60.6, 0), AB, 2.6, 1.8, 2, "cozinha"); Moveis.papelao(I, q(32.6, Y, 60.4, 8), AB, 2.2, 1.6, 1.8, "papelao")
	S(X + 0.1, 0, 60, 3.4, Y, 8, CONCRETO, M.Concrete); em(mod.suprimentos, 22, Y, 63.6)
	o.ninho(20.6, Y, 62.6, false)

	-- ===== telhado =====
	local T = Y + H + 0.8
	for _, x in { -18, 14 } do S(x, T, 40, 6, 3.4, 5, FERRO_CL, M.Metal); V(x + 0.6, T + 3.4, 40.6, 4.8, 0.2, 3.8, PRETO, M.Metal); V(x + 2, T + 0.6, 39.9, 2, 2, 0.1, PRETO, M.Metal) end
	do local _, B = pincel(I, q(-2, T, 60, 0)); cilindro(B, 0, 3, 0, 2.4, 6, "y", hex("#4f7f9c"), M.Plastic); S(-3.6, T, 58.4, 3.2, 6, 3.2, hex("#4f7f9c"), M.Plastic) end
	Moveis.caixote(I, q(24, T, 58, 200), 3.4, 1.9, 2.4, false, AMARELO, AB, "ferramentas"); em(mod.suprimentos, 6, T, 52)

	-- ===== luz =====
	for _, x in { -25, -8.5, 8.5, 25 } do for _, z in { 29, 46 } do Moveis.luminaria(I, q(x, Y + H, z, 0), (x + z) % 3 ~= 0); em(mod.luzes, x, Y + 10, z) end end
	for _, x in { -28, -14, 3, 24 } do Moveis.luminaria(I, q(x, Y + H, 64, 0), x ~= -14); em(mod.luzes, x, Y + 9, 64) end
	P.suja(-34, 34, 24, 57, Y + 0.04, 26, BRANCO)
	Portas.limparVaos(mod.visual, AB)
	return mod
end

return SupermercadoModelo
