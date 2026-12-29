--!strict
-- Os dois prédios da RUA DO MERCADO (mapa da escola). 1 unidade = 1 stud; origem na beira da calçada, no meio do terreno;
-- x ao longo da rua, z cresce para dentro (a rua fica em -Z). Montados pelo sistema Centro (pincéis do FabricaModelo.obra).
--   ESCRITÓRIO, o Edifício Atlas (60 x 56): praça na frente, quatro andares e telhado. Térreo com recepção, catracas, café,
--   segurança e almoxarifado; 1º com as baias, copa e arquivo; 2º com reunião, RH e servidores; 3º com a presidência, a
--   biblioteca do cofre e o acampamento de quem ficou. Escada até o telhado e o poço do elevador (escada de mão).
--   CONJUNTO DE APARTAMENTOS, o Residencial Ipê (98 x 84): muro, portão e guarita, estacionamento, parquinho, lavanderia
--   e dois blocos frente a frente (A com quatro andares, B com três), dois apartamentos por andar, com sala, varanda,
--   cozinha, dois quartos e banheiro. Cada um num estado: arrumado, revirado, queimado, barricado, de mudança ou ninho.
-- Tudo que tem porta, gaveta ou tampa abre (sistemas Portas e Vasculhar).
local Types = require(script.Parent.Types)
local Letras = require(script.Parent.Letras)
local RuasModelo = require(script.Parent.RuasModelo)
local Moveis = require(script.Parent.MoveisModelo)
local Portas = require(script.Parent.PortasModelo)
local FabricaModelo = require(script.Parent.FabricaModelo)

type Caixa = Types.Caixa
type Obra = FabricaModelo.Obra
type Vaos = { { number } }

local CentroModelo = {}

CentroModelo.RUA = 2
CentroModelo.LUGARES = {
	escritorio = { nome = "Escritorio", lado = 1, centro = 412, largura = 60, fundo = 56 },
	apartamentos = { nome = "Apartamentos", lado = -1, centro = 455, largura = 98, fundo = 84 },
} :: { [string]: FabricaModelo.Lugar }

local hex = Color3.fromHex
local M = Enum.Material
local CONCRETO, CONC_ESC, PISO, INTERNA, CARPETE = hex("#8d877d"), hex("#635f58"), hex("#b9b3a4"), hex("#d6ccb2"), hex("#5a6472")
local FERRO, FERRO_CL, CROMO, PRETO, BRANCO, VERMELHO, AMARELO = hex("#3a3d41"), hex("#7d838a"), hex("#b4babf"), hex("#1c1d1f"), hex("#e2ddcf"), hex("#a83228"), hex("#d8a62a")
local MADEIRA, MAD_ESC, AZUL, VERDE, GRAMA, VIDRO, TERRA, ASFALTO, CARVAO = hex("#8a6238"), hex("#5f4328"), hex("#3d6e8f"), hex("#4f7a5a"), hex("#6a7340"), hex("#7fa3b0"), hex("#6e5f48"), hex("#3c3936"), hex("#2b2724")
local SANGUE, TELA, AZULEJO = hex("#6e2620"), hex("#15241c"), hex("#c3d2cf")
local cilindro, pincel = Moveis.cilindro, Moveis.pincel

function CentroModelo.quadro(qual: string): (Vector3, number)
	local g = CentroModelo.LUGARES[qual]
	return RuasModelo.ponto(CentroModelo.RUA, g.lado * FabricaModelo.FRENTE, g.centro), RuasModelo.giro(CentroModelo.RUA) + g.lado * math.pi / 2
end

-- ===================== planta =====================
-- desenha numa planta (u, b) que pode estar espelhada ou virada no terreno: `mapa` leva da planta para (x, z).
-- graus: para onde olha a frente do móvel (0 = +b, 90 = +u, 180 = -b, -90 = -u)
type Pino = (u: number, y: number, b: number, du: number, dy: number, db: number, c: Color3, mat: Enum.Material?) -> ()
type OpPorta = { dupla: boolean?, aberta: boolean?, nome: string?, correr: boolean? }
type Planta = {
	S: Pino, V: Pino, q: (u: number, y: number, b: number, graus: number) -> CFrame,
	muro: (emU: boolean, a0: number, a1: number, fixo: number, y: number, h: number, vaos: Vaos, c: Color3, esp: number, mat: Enum.Material?) -> (),
	porta: (emU: boolean, a0: number, a1: number, fixo: number, y: number, h: number, estilo: string, c: Color3, op: OpPorta?) -> (),
	vidro: (emU: boolean, a0: number, a1: number, fixo: number, y0: number, y1: number, n: number, caixilho: Color3, inteiro: number) -> (),
	trave: (u0: number, y0: number, b0: number, u1: number, y1: number, b1: number, esp: number, c: Color3) -> (),
	em: (lista: { Vector3 }, u: number, y: number, b: number) -> (), ninho: (u: number, y: number, b: number, grande: boolean) -> (),
	suja: (u0: number, u1: number, b0: number, b1: number, y: number, n: number, c: Color3) -> (),
}
local function planta(o: Obra, mapa: (u: number, b: number) -> (number, number)): Planta
	local I, AB = o.mod.inclinado, o.mod.abrir
	local function caixa(P: Pino): Pino
		return function(u, y, b, du, dy, db, c, mat)
			local x0, z0 = mapa(u, b)
			local x1, z1 = mapa(u + du, b + db)
			P(math.min(x0, x1), y, math.min(z0, z1), math.abs(x1 - x0), dy, math.abs(z1 - z0), c, mat)
		end
	end
	local S, V = caixa(o.S), caixa(o.V)
	local function q(u: number, y: number, b: number, graus: number): CFrame
		local x, z = mapa(u, b)
		local x1, z1 = mapa(u + math.sin(math.rad(graus)), b + math.cos(math.rad(graus)))
		return CFrame.new(x, y, z) * CFrame.Angles(0, math.atan2(x1 - x, z1 - z), 0)
	end
	return {
		S = S, V = V, q = q,
		muro = function(emU, a0, a1, fixo, y, h, vaos, c, esp, mat)
			local function P(a: number, dy: number, da: number, hh: number)
				if da < 0.05 or hh < 0.05 then return end
				if emU then S(a, y + dy, fixo, da, hh, esp, c, mat or M.Plaster) else S(fixo, y + dy, a, esp, hh, da, c, mat or M.Plaster) end
			end
			local a = a0
			for _, v in vaos do P(a, 0, v[1] - a, h); P(v[1], 0, v[2] - v[1], v[3]); P(v[1], v[4], v[2] - v[1], h - v[4]); a = v[2] end
			P(a, 0, a1 - a, h)
		end,
		porta = function(emU, a0, a1, fixo, y, h, estilo, c, op)
			local x0, z0 = mapa(if emU then a0 else fixo, if emU then fixo else a0)
			local x1, z1 = mapa(if emU then a1 else fixo, if emU then fixo else a1)
			local cf = CFrame.new(x0, y, z0) * CFrame.Angles(0, math.atan2(-(z1 - z0), x1 - x0), 0) * CFrame.new(0.05, 0, 0)
			local p: OpPorta = op or {}
			if p.correr then Portas.correr(AB, cf, math.abs(a1 - a0) - 0.1, h - 0.05, estilo, c, { nome = p.nome, aberta = p.aberta })
			else Portas.porta(AB, cf, math.abs(a1 - a0) - 0.1, h - 0.05, estilo, c, { dupla = p.dupla, nome = p.nome, aberta = p.aberta }) end
		end,
		-- janela com caixilho em `n` folhas; `inteiro` = chance de cada vidro estar inteiro (o inteiro segura o corpo)
		vidro = function(emU, a0, a1, fixo, y0, y1, n, caixilho, inteiro)
			local function P(B: Pino, a: number, y: number, da: number, dy: number, e: number, c: Color3, mat: Enum.Material)
				if emU then B(a, y, fixo - e / 2, da, dy, e, c, mat) else B(fixo - e / 2, y, a, e, dy, da, c, mat) end
			end
			local w = (a1 - a0) / n
			for k = 0, n do P(V, math.clamp(a0 + k * w - 0.1, a0, a1 - 0.2), y0, 0.2, y1 - y0, 0.34, caixilho, M.Metal) end
			P(V, a0, y0, a1 - a0, 0.2, 0.36, caixilho, M.Metal); P(V, a0, y1 - 0.2, a1 - a0, 0.2, 0.36, caixilho, M.Metal)
			for k = 0, n - 1 do
				if o.r(0, 1) < inteiro then P(S, a0 + k * w + 0.1, y0 + 0.2, w - 0.2, y1 - y0 - 0.4, 0.12, VIDRO, M.Glass)
				else P(V, a0 + k * w + 0.1, y0 + 0.2, w * 0.4, 0.7, 0.1, VIDRO, M.Glass); P(V, a0 + k * w + w * 0.6, y1 - 1.1, w * 0.3, 0.9, 0.1, VIDRO, M.Glass) end -- cacos que sobraram
			end
		end,
		trave = function(u0, y0, b0, u1, y1, b1, esp, c)
			local x0, z0 = mapa(u0, b0)
			local x1, z1 = mapa(u1, b1)
			local v = Vector3.new(x1 - x0, y1 - y0, z1 - z0)
			local cf = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2) * CFrame.Angles(0, math.atan2(-v.X, -v.Z), 0) * CFrame.Angles(math.asin(v.Y / v.Magnitude), 0, 0)
			table.insert(I, { cf = cf, s = Vector3.new(esp, esp, v.Magnitude), c = c, mat = M.Metal, solido = false })
		end,
		em = function(lista, u, y, b) local x, z = mapa(u, b); o.em(lista, x, y, z) end,
		ninho = function(u, y, b, grande) local x, z = mapa(u, b); o.ninho(x, y, z, grande) end,
		suja = function(u0, u1, b0, b1, y, n, c)
			for k = 1, n do V(o.r(u0, u1 - 1.6), y + 0.01 + k * 0.001, o.r(b0, b1 - 1.6), o.r(0.5, 1.6), 0.02, o.r(0.5, 1.6), c:Lerp(PRETO, o.r(0, 0.2))) end
		end,
	}
end
-- laje com furos { u0, b0, u1, b1 }; `y` = topo
local function laje(P: Planta, u0: number, b0: number, u1: number, b1: number, y: number, e: number, furos: Vaos, c: Color3, n: number?)
	if u1 - u0 < 0.05 or b1 - b0 < 0.05 then return end
	local k = n or 1
	local f = furos[k]
	if not f then P.S(u0, y - e, b0, u1 - u0, e, b1 - b0, c, M.Concrete); return end
	local a0, a1, c0, c1 = math.clamp(f[1], u0, u1), math.clamp(f[3], u0, u1), math.clamp(f[2], b0, b1), math.clamp(f[4], b0, b1)
	if a1 <= a0 or c1 <= c0 then laje(P, u0, b0, u1, b1, y, e, furos, c, k + 1); return end
	laje(P, u0, b0, a0, b1, y, e, furos, c, k + 1); laje(P, a1, b0, u1, b1, y, e, furos, c, k + 1); laje(P, a0, b0, a1, c0, y, e, furos, c, k + 1); laje(P, a0, c1, a1, b1, y, e, furos, c, k + 1)
end
-- escada em dois lances (12 x 16): sobe para o fundo em u0, volta para a frente do outro lado e chega em b0
local function escada(P: Planta, u0: number, b0: number, y: number, h: number)
	local d = h / 16
	for s = 0, 7 do
		P.S(u0, y + s * d - 0.25, b0 + s * 1.2, 5.75, d + 0.25, 1.2, CONCRETO, M.Concrete); P.V(u0, y + (s + 1) * d, b0 + s * 1.2, 5.75, 0.03, 0.24, AMARELO)
		P.S(u0 + 6.25, y + h / 2 + s * d - 0.25, b0 + 8.4 - s * 1.2, 5.75, d + 0.25, 1.2, CONCRETO, M.Concrete); P.V(u0 + 6.25, y + h / 2 + (s + 1) * d, b0 + 9.36 - s * 1.2, 5.75, 0.03, 0.24, AMARELO)
	end
	P.S(u0, y + h / 2 - 0.75, b0 + 9.6, 12, 0.75, 6.4, CONCRETO, M.Concrete)
	P.trave(u0 + 5.7, y + d + 3, b0 + 0.4, u0 + 5.7, y + h / 2 + 3, b0 + 9.4, 0.2, CROMO); P.trave(u0 + 6.3, y + h / 2 + d + 3, b0 + 9.2, u0 + 6.3, y + h + 3, b0 + 0.4, 0.2, CROMO)
	for s = 0, 3 do P.V(u0 + 5.62, y + (s * 2 + 1) * d, b0 + 0.5 + s * 2.4, 0.14, 3, 0.14, CROMO, M.Metal); P.V(u0 + 6.24, y + h / 2 + (s * 2 + 1) * d, b0 + 8.9 - s * 2.4, 0.14, 3, 0.14, CROMO, M.Metal) end
end

-- ===================== móveis daqui =====================
type L = Moveis.Lista
type A = Moveis.Abres
-- cadeira de rodinha
local function giratoria(I: L, q: CFrame, cor: Color3, caida: boolean?)
	local S, V = pincel(I, if caida then q * CFrame.new(0, 0.9, 0) * CFrame.Angles(math.rad(-88), 0, 0) * CFrame.new(0, -1, 0) else q)
	S(0, 1.9, 0, 1.7, 0.36, 1.6, cor, M.Fabric); V(0, 3.3, -0.8, 1.6, 2, 0.3, cor, M.Fabric, -8, 0, 0); cilindro(V, 0, 1.1, 0, 0.13, 1.3, "y", CROMO, M.Metal)
	for k = 0, 1 do V(0, 0.4, 0, 1.9, 0.14, 0.2, PRETO, M.Plastic, 0, k * 90 + 20, 0) end; for _, x in { -0.95, 0.95 } do V(x, 2.7, 0, 0.16, 0.14, 1.1, PRETO, M.Plastic); V(x, 2.3, -0.3, 0.12, 0.8, 0.12, PRETO, M.Plastic) end
end
-- computador (q no tampo)
local function micro(I: L, q: CFrame, ligado: boolean, caido: boolean?)
	local _, V = pincel(I, q)
	if caido then V(0.2, 0.2, 0, 2, 0.24, 1.3, PRETO, M.Plastic, 4, 24, 0)
	else V(0, 0.06, -0.5, 0.9, 0.1, 0.6, PRETO, M.Plastic); V(0, 0.4, -0.55, 0.2, 0.7, 0.14, PRETO, M.Plastic); V(0, 1.15, -0.45, 2.1, 1.3, 0.16, PRETO, M.Plastic); V(0, 1.15, -0.36, 1.9, 1.1, 0.03, if ligado then hex("#4f8f9c") else TELA, if ligado then M.Neon else M.Glass) end
	V(-0.1, 0.06, 0.45, 1.6, 0.1, 0.5, FERRO, M.Plastic, 0, 4, 0); V(1, 0.06, 0.45, 0.24, 0.1, 0.36, FERRO, M.Plastic)
end
-- mesa de escritório com gaveteiro que abre; quem senta fica em +Z; 5 x 2.6
local function escrivaninha(I: L, AB: A, q: CFrame, r: (number, number) -> number, tampo: Color3, cadeira: Color3)
	local S, V = pincel(I, q)
	S(0, 2.85, 0, 5, 0.18, 2.6, tampo, M.Wood); S(-2.4, 1.4, 0, 0.14, 2.75, 2.4, FERRO_CL, M.Metal); V(-0.6, 1.9, -1.1, 3.4, 1.5, 0.1, FERRO_CL, M.Metal)
	Moveis.gaveteiro(I, q * CFrame.new(1.65, 0, 0), AB, "Gaveta da mesa", if r(0, 1) < 0.6 then "mesa" else "arquivo", 1.6, 2.7, 2.2, 3, FERRO_CL, M.Metal)
	micro(I, q * CFrame.new(-0.7, 2.94, 0), r(0, 1) < 0.12, r(0, 1) < 0.15)
	for k = 0, 2 do V(1.2 + k * 0.3, 2.97 + k * 0.02, 0.2 + k * 0.1, 0.8, 0.03, 1.1, BRANCO, nil, 0, r(-30, 30), 0) end; cilindro(V, 2, 3.2, -0.8, 0.17, 0.5, "y", if r(0, 1) < 0.5 then VERMELHO else AZUL, M.Plastic)
	local t = r(0, 1)
	if t < 0.55 then giratoria(I, q * CFrame.new(-0.5, 0, 2.2) * CFrame.Angles(0, math.rad(180 + r(-35, 35)), 0), cadeira) elseif t < 0.75 then giratoria(I, q * CFrame.new(-0.5, 0, 2.6), cadeira, true) end
end
local function mesinha(I: L, q: CFrame, w: number, d: number, cor: Color3) -- de centro, baixa
	local S, V = pincel(I, q)
	S(0, 1.5, 0, w, 0.2, d, cor, M.Wood); for _, x in { -w / 2 + 0.2, w / 2 - 0.2 } do for _, z in { -d / 2 + 0.2, d / 2 - 0.2 } do V(x, 0.7, z, 0.24, 1.4, 0.24, cor:Lerp(PRETO, 0.25), M.Wood) end end
end
local function vaso(I: L, q: CFrame, morta: boolean)
	local S, V = pincel(I, q)
	S(0, 0.7, 0, 1.3, 1.4, 1.3, CONC_ESC, M.Concrete); V(0, 1.42, 0, 1.1, 0.06, 1.1, TERRA, M.Ground); V(0, 2.4, 0, 0.14, 2, 0.14, MAD_ESC, M.Wood)
	for k = 0, 5 do V(0, if morta then 2.4 else 3.1, 0, 0.5, 0.06, 2.6, if morta then hex("#8a7440") else VERDE, M.Grass, if morta then 34 else -28, k * 60, 0) end
end
-- máquina de lanche: a frente abre; 3.2 x 7 x 2.4
local function lanches(I: L, AB: A, q: CFrame, cor: Color3)
	local S, V = pincel(I, q)
	S(0, 3.6, -1.05, 3.2, 7, 0.2, cor, M.Metal); for _, x in { -1.5, 1.5 } do S(x, 3.6, 0, 0.2, 7, 2, cor, M.Metal) end; S(0, 7, 0, 3.2, 0.2, 2.2, cor, M.Metal); S(0, 0.5, 0, 3, 0.9, 2, cor, M.Metal)
	for k = 0, 3 do V(0, 1.7 + k * 1.2, -0.1, 2.8, 0.08, 1.7, CROMO, M.Metal); for j = 0, 3 do if (k * 3 + j) % 4 ~= 1 then V(-1.05 + j * 0.7, 2.05 + k * 1.2, -0.4, 0.45, 0.6, 0.3, ({ AMARELO, VERMELHO, AZUL, VERDE })[(k + j) % 4 + 1], M.Plastic) end end end
	local f, _, P = Moveis.folha(q * CFrame.new(-1.6, 3.9, 1.05), CFrame.Angles(0, math.rad(-105), 0))
	P(1.6, 0, 0, 3.2, 6.3, 0.16, cor, M.Metal); P(1.25, 0.3, 0.06, 2.1, 5, 0.14, VIDRO, M.Glass); P(2.75, 0.8, 0.12, 0.6, 1.6, 0.1, PRETO, M.Plastic); P(1.6, 2.75, 0.1, 2.6, 0.5, 0.06, BRANCO)
	Moveis.guarda(AB, q, "Máquina de lanches", "cozinha", "metal", Vector3.new(0, 3.6, 1.2), 0.7, { f }, { Vector3.new(-0.7, 2.98, 0.3), Vector3.new(0.6, 4.18, 0.3) })
end
-- armário de servidores: porta de vidro que abre; 2.6 x 7.4 x 2.8
local function servidores(I: L, AB: A, q: CFrame, vivo: boolean)
	local S, V = pincel(I, q)
	S(0, 3.7, -1.3, 2.6, 7.4, 0.16, PRETO, M.Metal); for _, x in { -1.24, 1.24 } do S(x, 3.7, 0, 0.12, 7.4, 2.6, PRETO, M.Metal) end; S(0, 7.35, 0, 2.6, 0.12, 2.7, PRETO, M.Metal); S(0, 0.2, 0, 2.5, 0.4, 2.6, PRETO, M.Metal)
	for k = 0, 6 do if k ~= 3 then V(0, 1 + k * 0.88, -0.1, 2.2, 0.66, 2, FERRO, M.Metal); for j = 0, 2 do V(-0.85 + j * 0.24, 1 + k * 0.88, 0.92, 0.1, 0.1, 0.04, if vivo and (k + j) % 3 == 0 then hex("#4fd07a") else hex("#4a3a34"), if vivo and (k + j) % 3 == 0 then M.Neon else nil) end end end
	local f, _, P = Moveis.folha(q * CFrame.new(1.3, 3.8, 1.34), CFrame.Angles(0, math.rad(108), 0))
	P(-1.3, 0, 0, 2.4, 6.8, 0.08, VIDRO, M.Glass); for _, x in { -0.1, -2.5 } do P(x, 0, 0, 0.2, 7, 0.14, FERRO, M.Metal) end; for _, y in { -3.4, 3.4 } do P(-1.3, y, 0, 2.6, 0.2, 0.14, FERRO, M.Metal) end; P(-2.4, 0, 0.12, 0.1, 0.8, 0.12, CROMO, M.Metal)
	Moveis.guarda(AB, q, "Servidor", "pecas", "metal", Vector3.new(0, 3.6, 1.4), 0.7, { f }, { Vector3.new(-0.4, 3.3, 0.2), Vector3.new(0.6, 3.3, 0.2) })
end
local function copiadora(I: L, q: CFrame)
	local S, V = pincel(I, q)
	S(0, 1.6, 0, 2.8, 3.2, 2.2, BRANCO, M.Plastic); V(0, 3.3, 0, 2.9, 0.26, 2.3, FERRO_CL, M.Plastic); V(0.9, 3.5, 0.7, 0.9, 0.12, 0.6, PRETO, M.Plastic, 14, 0, 0); for k = 0, 2 do V(0, 0.6 + k * 0.7, 1.12, 2.5, 0.6, 0.06, FERRO_CL, M.Plastic) end; V(-1.8, 2.3, 0, 0.9, 0.08, 1.4, FERRO_CL, M.Plastic, 0, 0, -14); for k = 0, 3 do V(-2 - k * 0.5, 0.04 + k * 0.01, 0.6 * k - 0.5, 0.8, 0.02, 1.1, BRANCO, nil, 0, k * 40, 0) end
end
local function televisao(I: L, q: CFrame, w: number) -- pendurada, q no chão encostado na parede
	local _, V = pincel(I, q)
	V(0, 5.4, 0.16, w, w * 0.56, 0.2, PRETO, M.Plastic); V(0, 5.4, 0.27, w - 0.3, w * 0.56 - 0.3, 0.03, TELA, M.Glass)
end
-- privada e lavatório de armarinho que abre
local function privada(I: L, q: CFrame)
	local S, V = pincel(I, q)
	S(0, 0.7, 0.2, 1.2, 1.4, 1.6, BRANCO, M.Marble); V(0, 1.46, 0.25, 1.4, 0.14, 1.7, BRANCO, M.Plastic); S(0, 2, -0.75, 1.6, 1.4, 0.6, BRANCO, M.Marble); V(0.5, 2.74, -0.75, 0.3, 0.08, 0.2, CROMO, M.Metal); cilindro(V, 1.1, 1.8, -0.6, 0.2, 0.4, "x", BRANCO)
end
local function lavatorio(I: L, AB: A, q: CFrame)
	local S, V = pincel(I, q)
	S(0, 1.4, -0.75, 2.6, 2.6, 0.1, MADEIRA, M.Wood); for _, x in { -1.25, 1.25 } do S(x, 1.4, 0, 0.1, 2.6, 1.5, MADEIRA, M.Wood) end; S(0, 2.85, 0, 2.8, 0.3, 1.8, BRANCO, M.Marble); S(0, 0.2, 0, 2.5, 0.12, 1.5, MADEIRA, M.Wood); V(0, 3.02, 0.1, 1.5, 0.05, 1, AZULEJO, M.Marble); V(0, 3.4, -0.6, 0.14, 0.8, 0.14, CROMO, M.Metal); V(0, 3.75, -0.35, 0.14, 0.14, 0.6, CROMO, M.Metal)
	V(0, 6, -0.82, 2.4, 2.8, 0.08, CROMO, M.Metal); V(0, 6, -0.77, 2.2, 2.6, 0.04, hex("#a9c4c8"), M.Glass)
	local fs: { Moveis.Folha } = {}
	for _, l in { -1, 1 } do local f, _, P = Moveis.folha(q * CFrame.new(l * 1.28, 1.45, 0.78), CFrame.Angles(0, math.rad(l * 105), 0)); P(-l * 0.63, 0, 0, 1.24, 2.4, 0.1, MADEIRA:Lerp(BRANCO, 0.15), M.Wood); P(-l * 1.1, 0.3, 0.1, 0.1, 0.5, 0.1, CROMO, M.Metal); table.insert(fs, f) end
	Moveis.guarda(AB, q, "Armário da pia", "criado", "madeira", Vector3.new(0, 1.8, 0.9), 0.6, fs, { Vector3.new(-0.6, 0.3, 0.1), Vector3.new(0.6, 0.3, 0.1) })
end
-- fogão de casa: a porta do forno abre; 2.8 x 3.1 x 2.4
local function fogao(I: L, AB: A, q: CFrame, cor: Color3)
	local S, V = pincel(I, q)
	S(0, 1.7, -1.05, 2.8, 2.8, 0.14, cor, M.Metal); for _, x in { -1.33, 1.33 } do S(x, 1.7, 0, 0.14, 2.8, 2.1, cor, M.Metal) end; S(0, 0.35, 0, 2.6, 0.3, 2.1, cor, M.Metal); S(0, 2.95, 0, 2.8, 0.5, 2.3, cor, M.Metal); V(0, 3.24, 0, 2.7, 0.08, 2.2, PRETO, M.Metal); V(0, 1.6, 0, 2.5, 0.06, 1.9, CROMO, M.Metal)
	for k = 0, 3 do cilindro(V, -0.65 + k % 2 * 1.3, 3.32, -0.5 + math.floor(k / 2), 0.36, 0.1, "y", FERRO, M.Metal); cilindro(V, -0.9 + k * 0.6, 2.95, 1.2, 0.13, 0.14, "z", PRETO) end; cilindro(V, -0.65, 3.75, -0.5, 0.5, 0.75, "y", FERRO_CL, M.Metal); V(0, 4, -1.1, 2.8, 1.5, 0.1, cor, M.Metal)
	local f, _, P = Moveis.folha(q * CFrame.new(0, 0.55, 1.08), CFrame.Angles(math.rad(88), 0, 0))
	P(0, 1.05, 0, 2.6, 2.1, 0.12, cor, M.Metal); P(0, 1.05, 0.05, 1.8, 1.1, 0.08, PRETO, M.Glass); P(0, 1.9, 0.14, 2, 0.12, 0.12, CROMO, M.Metal)
	Moveis.usar(I, q, "fogao", 0, 3.7, 1.1)
	Moveis.guarda(AB, q, "Forno", "cozinha", "metal", Vector3.new(0, 1.8, 1.2), 0.6, { f }, { Vector3.new(0, 1.66, 0.2) })
end
-- armário de parede da cozinha: três portas; q no chão, encostado na parede; 4.6 de largura
local function aereo(I: L, AB: A, q: CFrame, cor: Color3)
	local S, V = pincel(I, q)
	S(0, 7, 0.06, 4.6, 2.2, 0.1, cor, M.Wood); for _, y in { 5.94, 8.06 } do S(0, y, 0.6, 4.6, 0.1, 1.2, cor, M.Wood) end; for _, x in { -2.25, -0.75, 0.75, 2.25 } do V(x, 7, 0.6, 0.1, 2.1, 1.1, cor, M.Wood) end
	local fs: { Moveis.Folha } = {}
	for k = -1, 1 do local f, _, P = Moveis.folha(q * CFrame.new(k * 1.5 - 0.72, 7, 1.24), CFrame.Angles(0, math.rad(-108), 0)); P(0.72, 0, 0, 1.44, 2.16, 0.08, cor:Lerp(BRANCO, 0.2), M.Wood); P(1.26, -0.6, 0.08, 0.1, 0.5, 0.1, CROMO, M.Metal); table.insert(fs, f) end
	Moveis.guarda(AB, q, "Armário da cozinha", "cozinha", "madeira", Vector3.new(0, 6.4, 1.3), 0.7, fs, { Vector3.new(-1.5, 6.02, 0.6), Vector3.new(0, 6.02, 0.6), Vector3.new(1.5, 6.02, 0.6) })
end
-- máquina de lavar: a porta redonda abre; 2.6 x 3.4 x 2.4
local function lavadora(I: L, AB: A, q: CFrame, aberta: boolean)
	local S, V = pincel(I, q)
	S(0, 1.7, -0.1, 2.6, 3.3, 2.2, BRANCO, M.Metal); V(0, 3.1, 1.04, 2.4, 0.4, 0.06, FERRO_CL, M.Plastic); cilindro(V, 0.8, 3.1, 1.1, 0.16, 0.12, "z", PRETO); cilindro(V, 0, 1.6, 1.02, 0.86, 0.08, "z", PRETO, M.Metal); cilindro(V, 0, 1.6, 1.04, 0.7, 0.1, "z", FERRO, M.Metal)
	local f, _, P = Moveis.folha(q * CFrame.new(-0.9, 1.6, 1.12), CFrame.Angles(0, math.rad(-120), 0)); cilindro(P, 0.9, 0, 0.04, 0.9, 0.12, "z", CROMO, M.Metal); cilindro(P, 0.9, 0, 0.1, 0.66, 0.1, "z", VIDRO, M.Glass)
	Moveis.guarda(AB, q, "Máquina de lavar", "roupa", "metal", Vector3.new(0, 2, 1.3), 0.6, { f }, { Vector3.new(0, 1.1, 1.3) }); AB[#AB].aberto = aberta
end
local function corpo(I: L, q: CFrame, roupa: Color3) -- quem não conseguiu sair, coberto com lençol
	local _, V = pincel(I, q)
	V(0, 0.4, 0, 2, 0.7, 4.6, BRANCO, M.Fabric, 0, 4, 0); V(0, 0.42, -2.7, 1.2, 0.7, 1.1, BRANCO, M.Fabric); V(-0.45, 0.25, 2.7, 0.6, 0.5, 1, roupa, M.Fabric, 0, 8, 0); V(0.45, 0.25, 2.7, 0.6, 0.5, 1, roupa, M.Fabric, 0, -12, 0); V(0.2, 0.03, 0.4, 3.4, 0.03, 4, SANGUE, nil, 0, 20, 0)
end
local function tabuas(P: Planta, emU: boolean, a0: number, a1: number, fixo: number, y0: number, y1: number)
	for n = 0, math.floor((y1 - y0) / 1.2) - 1 do local c = MADEIRA:Lerp(MAD_ESC, n % 2 * 0.4); if emU then P.S(a0 - 0.3, y0 + 0.15 + n * 1.2, fixo, a1 - a0 + 0.6, 0.85, 0.24, c, M.Wood) else P.S(fixo, y0 + 0.15 + n * 1.2, a0 - 0.3, 0.24, 0.85, a1 - a0 + 0.6, c, M.Wood) end end
end

-- o supermercado também usa
CentroModelo.planta, CentroModelo.corpo, CentroModelo.lanches, CentroModelo.escrivaninha = planta, corpo, lanches, escrivaninha

-- ===================== escritório =====================
local function escritorio(o: Obra)
	local r, mod = o.r, o.mod
	local I, AB = mod.inclinado, mod.abrir
	local P = planta(o, function(u, b) return u, b end)
	local S, V, q, muro, porta, vidro, em = P.S, P.V, P.q, P.muro, P.porta, P.vidro, P.em
	local X, Z0, Z1, H = 27, 10, 50, 12
	local FACHADA, FAIXA, CX = hex("#b8b2a2"), hex("#3f5668"), hex("#4a4f55")
	local FUROS = { { -13, 33, -1, 49 }, { 0, 33.6, 9, 41 } }
	local function piso(k: number): number return 0.5 + k * H end

	-- praça da frente
	V(-30, 0, 0, 60, 0.1, Z0, PISO, M.Cobblestone); S(-X, 0, Z0, X * 2, 0.5, Z1 - Z0, CONCRETO, M.Concrete); S(-7, 0, Z0 - 2.4, 14, 0.26, 2.4, CONCRETO, M.Concrete)
	for _, l in { -1, 1 } do
		S(if l < 0 then -27 else 13, 0, 5, 14, 1.8, 3.4, CONC_ESC, M.Concrete); V(if l < 0 then -26.6 else 13.4, 1.8, 5.4, 13.2, 0.1, 2.6, TERRA, M.Ground)
		for k = 0, 4 do local _, G = pincel(I, o.onde(l * (15.4 + k * 2.4), 1.8, 6.6 + r(-0.5, 0.5), r(0, 360))); for j = 0, 2 do G(0, 0.7, 0, 0.14, 1.6, 1.4, if (k + j) % 3 == 0 then hex("#8a7440") else GRAMA, M.Grass, r(-25, 25), j * 60, 0) end end
	end
	S(-12.4, 0, 1.6, 0.9, 7.6, 3.4, FAIXA, M.Metal); Moveis.texto(I, CFrame.new(-11.45, 6.2, 3.3) * CFrame.Angles(0, math.pi / 2, 0), "ATLAS", 0, 0, 0, 0.13, BRANCO); Moveis.texto(I, CFrame.new(-12.45, 6.2, 3.3) * CFrame.Angles(0, -math.pi / 2, 0), "ATLAS", 0, 0, 0, 0.13, BRANCO)
	for k = 0, 2 do local _, B = pincel(I, o.onde(20 + k * 3, 0, 2.6, 0)); cilindro(B, 0, 8, 0, 0.12, 16, "y", CROMO, M.Metal); B(0.95, 14.6, 0, 1.8, 1.8 - k * 0.3, 0.06, ({ VERDE, AZUL, VERMELHO })[k + 1], M.Fabric, 0, 8, -8 - k * 9) end
	corpo(I, o.onde(8.6, 0.1, 3.4, 60), FAIXA)

	-- casca: pilares, janelões e faixas por andar
	for k = 0, 3 do
		local y, h = piso(k), H - 0.5
		local frente: Vaos = {}
		for n = 0, 5 do if k > 0 or (n ~= 2 and n ~= 3) then table.insert(frente, { -26 + n * 9, -19 + n * 9, 2.2, 9.6 }) elseif n == 2 then table.insert(frente, { -8, 8, 0, 9.6 }) end end
		muro(true, -X, X, Z0, y, h, frente, FACHADA, 0.8, M.Concrete)
		for _, v in frente do if v[3] > 0 then vidro(true, v[1], v[2], Z0 + 0.4, y + 2.2, y + 9.6, 3, CX, if k == 0 then 0.35 else 0.75) end end
		local lado: Vaos = { { 12.5, 20, 2.2, 9.6 }, { 22.5, 30, 2.2, 9.6 }, { 36, 46, 3.4, 9.6 } }
		for _, x in { -X, X - 0.8 } do
			muro(false, Z0 + 0.8, Z1 - 0.8, x, y, h, lado, FACHADA, 0.8, M.Concrete)
			for _, v in lado do vidro(false, v[1], v[2], x + 0.4, y + v[3], y + 9.6, 3, CX, 0.75) end
		end
		local fundo: Vaos = { { -24, -17, 3.4, 9 }, { -10, -4, 7, 10.4 }, { 13, 17, 0, 7.6 }, { 19, 24, 3.4, 9 } }
		if k > 0 then fundo[3] = { 13, 17, 3.4, 9 } end
		muro(true, -X, X, Z1 - 0.8, y, h, fundo, FACHADA, 0.8, M.Concrete)
		for n, v in fundo do if k > 0 or n ~= 3 then vidro(true, v[1], v[2], Z1 - 0.4, y + v[3], y + v[4], 2, CX, 0.8) end end
		V(-X - 0.14, y + 10, Z0 - 0.14, X * 2 + 0.28, 1.5, 0.14, FAIXA, M.Metal); for _, x in { -X - 0.14, X } do V(x, y + 10, Z0, 0.14, 1.5, Z1 - Z0, FAIXA, M.Metal) end
	end
	for n = 0, 6 do if n ~= 3 then V(-27.3 + n * 9, 0, Z0 - 0.5, 0.6, 4 * H + 3, 0.5, CONC_ESC, M.Concrete) end end -- nervuras da fachada
	for k = 1, 4 do laje(P, -X, Z0, X, Z1, piso(k), if k == 4 then 0.8 else 0.5, FUROS, if k == 4 then CONC_ESC else CONCRETO) end
	-- entrada: vidro fixo, porta de correr, marquise com o nome
	for _, x in { -8, 4 } do vidro(true, x, x + 4, Z0 + 0.4, 0.5, 10.1, 1, CX, 1) end
	S(-4.2, 8.9, Z0 + 0.2, 8.4, 1.2, 0.4, CX, M.Metal); porta(true, -4, 4, Z0 + 0.78, 0.5, 8.4, "vidro", CX, { correr = true, nome = "Entrada do escritório", aberta = true })
	S(-10, 10.7, 4.4, 20, 0.9, 5.5, FAIXA, M.Metal); for _, x in { -9, 8.4 } do S(x, 0, 5, 0.6, 10.7, 0.6, CROMO, M.Metal) end; Letras.escrever(mod.visual, "EDIFICIO ATLAS", 0, 12.7, 4.8, 0.32, 0.2, -1, BRANCO)

	-- miolo de cada andar: escada, elevador, banheiro, paredes das alas
	for k = 0, 3 do
		local y, h = piso(k), H - 0.5
		escada(P, -13, 33, y, H)
		muro(false, 33, Z1 - 0.8, -13.6, y, h, {}, INTERNA, 0.6); S(-1, y, 33, 1, h, 16.2, CONCRETO, M.Concrete)
		muro(true, 0, 9.6, 33, y, h, { { 2.4, 6.8, 0, 8.2 } }, CONCRETO, 0.6, M.Concrete); S(0, y, 41, 9, h, 0.6, CONCRETO, M.Concrete)
		muro(false, 33.6, Z1 - 0.8, 9, y, h, { { 43, 46.4, 0, 7.2 } }, INTERNA, 0.6)
		Portas.correr(AB, q(2.45, y, 33.77, 0), 4.3, 8.15, "aco", CROMO, { nome = "Elevador", aberta = k == 0 }); V(2, y, 32.9, 0.4, 8.4, 0.2, CROMO, M.Metal); V(6.8, y, 32.9, 0.4, 8.4, 0.2, CROMO, M.Metal); V(2, y + 8.2, 32.88, 5.2, 0.9, 0.16, FERRO_CL, M.Metal); Letras.escrever(mod.visual, if k == 0 then "T" else tostring(k), 4.5, y + 8.9, 32.84, 0.13, 0.04, -1, VERMELHO); V(8.2, y + 3.6, 32.9, 0.6, 1.1, 0.12, FERRO, M.Metal)
		muro(true, -X + 0.8, -13.6, 33, y, h, { { -21.6, -18, 0, 7.2 } }, INTERNA, 0.6); muro(true, 9.6, X - 0.8, 33, y, h, { { 17.4, 21, 0, 7.2 } }, INTERNA, 0.6)
		porta(true, -21.6, -18, 33.3, y, 7.2, "madeira", MADEIRA, { nome = ({ "Segurança", "Copa", "Recursos humanos", "Sala do acampamento" })[k + 1], aberta = k == 1 })
		porta(true, 17.4, 21, 33.3, y, 7.2, if k == 2 then "ferro" else "madeira", if k == 2 then FERRO_CL else MADEIRA, { nome = ({ "Almoxarifado", "Arquivo", "Servidores", "Biblioteca" })[k + 1], aberta = k == 2 })
		porta(false, 43, 46.4, 9.3, y, 7.2, "madeira", BRANCO, { nome = "Banheiro" })
		V(-14.6, y + 8.2, 32.84, 3.6, 1.3, 0.14, hex("#2f7a4a"), M.Metal); Letras.escrever(mod.visual, if k < 3 then "ESCADA" else "TELHADO", -12.8, y + 8.85, 32.82, 0.1, 0.04, -1, BRANCO)
		-- banheiro
		V(0, y, 41.6, 9, 0.03, 7.6, AZULEJO, M.Marble); V(0, y, 41.6, 9, 5, 0.06, AZULEJO, M.Marble); V(0, y, 49.12, 9, 5, 0.06, AZULEJO, M.Marble)
		privada(I, q(1.4, y, 43.4, 90)); privada(I, q(1.4, y, 47.4, 90)); S(0, y + 0.6, 45.2, 3.2, 5.4, 0.2, FERRO_CL, M.Metal); lavatorio(I, AB, q(6, y, 42.6, 0)); Moveis.luminaria(I, q(4.5, y + h, 45.4, 0), k % 2 == 0); if k == 1 then corpo(I, q(6, y, 46.8, 80), PRETO) end
		-- luz e chão
		for _, x in { -18, 0, 18 } do Moveis.luminaria(I, q(x, y + h, 17, 0), (x + k * 7) % 4 ~= 0); Moveis.luminaria(I, q(x, y + h, 27, 0), (x + k) % 5 ~= 0) end
		em(mod.luzes, -14, y + 9, 21); em(mod.luzes, 14, y + 9, 21); em(mod.luzes, -20, y + 9, 41); em(mod.luzes, 18, y + 9, 41); em(mod.luzes, -7, y + 9, 40)
		for _, x in { -20, 18 } do Moveis.luminaria(I, q(x, y + h, 41, 0), true) end
		Moveis.extintor(I, q(-15.4, y, 33, 180)); Moveis.caixaSocorros(I, q(11.8, y, 33, 180), AB)
		P.suja(-25, 25, 12, 32, y + 0.04, 22, BRANCO); P.suja(-12, 8, 24, 32, y + 0.05, 6, SANGUE)
	end
	V(-X + 0.8, 0.5, Z0 + 0.8, 52.4, 0.03, 22.2, PISO, M.Marble); for k = 1, 3 do V(-X + 0.8, piso(k), Z0 + 0.8, 52.4, 0.03, 22.2, if k == 3 then hex("#7a4a3a") else CARPETE, M.Fabric) end
	table.insert(mod.escadas, { o = Vector3.new(2.5, 0.5, 34.2), s = Vector3.new(2, 12, 2), c = FERRO, mat = M.Metal })
	do -- a cabine parou no 2º
		local y = piso(2)
		S(0.2, y - 0.5, 33.8, 8.6, 0.5, 7, FERRO, M.Metal); V(0.2, y + 9, 33.8, 8.6, 0.3, 7, FERRO, M.Metal); V(0.1, y, 33.8, 0.14, 9, 6.9, CROMO, M.Metal); V(8.8, y, 33.8, 0.14, 9, 6.9, CROMO, M.Metal); V(0.2, y, 40.8, 8.6, 9, 0.14, CROMO, M.Metal); V(2.5, y + 8.9, 35.6, 4, 0.1, 3, hex("#fff2cf"), M.Neon)
		corpo(I, q(2.6, y, 37.4, 6), AZUL); em(mod.curas, 6.6, y, 37.6); em(mod.luzes, 4.5, y + 7, 37)
	end

	-- térreo: recepção, catracas, espera, café
	do
		local y = piso(0)
		S(-6, y, 21.6, 12, 3.4, 1, FAIXA, M.Wood); V(-6.3, y + 3.4, 21.3, 12.6, 0.2, 1.8, BRANCO, M.Marble); for _, x in { -6, 5 } do S(x, y, 22.6, 1, 3.4, 2.4, FAIXA, M.Wood) end; Letras.escrever(mod.visual, "RECEPCAO", 0, y + 1.9, 21.56, 0.2, 0.05, -1, BRANCO)
		S(-4.6, y + 2.5, 22.6, 9.2, 0.16, 1.4, MADEIRA, M.Wood); micro(I, q(-2.4, y + 2.66, 23.3, 0), false); micro(I, q(2.4, y + 2.66, 23.3, 0), true); giratoria(I, q(-2.4, y, 25.2, 200), PRETO); giratoria(I, q(2.8, y, 25.4, 0), PRETO, true); Moveis.gaveteiro(I, q(0, y, 23.4, 0), AB, "Gaveta da recepção", "mesa", 1.7, 2.4, 1.4, 2, MADEIRA, M.Wood)
		for _, x in { -12.6, -9.4, 9, 12.2 } do local B, D = pincel(I, q(x, y, 22.8, 0)); B(0, 1.6, 0, 0.7, 3.2, 3, CROMO, M.Metal); D(0, 3.24, 0, 0.8, 0.12, 3.1, PRETO, M.Metal); D(0, 3.34, -1, 0.4, 0.08, 0.4, hex("#4fd07a"), M.Neon); for n = 0, 2 do D(0.9, 2.5, 0, 1.4, 0.16, 0.16, CROMO, M.Metal, 0, 0, n * 120 - 20) end end -- catracas
		Moveis.sofa(I, q(-21, y, 13, 0), hex("#4a5a6a")); Moveis.sofa(I, q(-24.6, y, 18.6, 90), hex("#4a5a6a")); mesinha(I, q(-20.4, y, 18, 0), 3.4, 2, MADEIRA); vaso(I, q(-15.6, y, 12.4, 0), false); vaso(I, q(9.6, y, 12.4, 0), true); vaso(I, q(-25, y, 23.4, 0), true)
		S(14, y, 19, 9, 3.3, 1.4, MADEIRA, M.Wood); V(13.8, y + 3.3, 18.8, 9.4, 0.2, 1.8, BRANCO, M.Marble); Moveis.registradora(I, q(15.6, y + 3.5, 19.7, 0), AB); local _, C = pincel(I, q(20, y + 3.5, 19.7, 180)); C(0, 0.9, 0, 2.6, 1.8, 1.3, VERMELHO, M.Metal); C(0, 0.5, 0.7, 2, 0.2, 0.4, CROMO, M.Metal); for n = 0, 3 do cilindro(C, -0.9 + n * 0.6, 2, 0, 0.18, 0.36, "y", BRANCO, M.Plastic) end
		lanches(I, AB, q(25, y, 25, -90), AZUL); lanches(I, AB, q(25, y, 29.4, -90), VERMELHO); Moveis.refrigerador(I, q(24.8, y, 21.4, -90), AB); for n = 0, 1 do local x = 14.4 + n * 6; Moveis.mesa(I, q(x, y, 14.2, 0), 2.6, 2.6, MADEIRA); Moveis.cadeira(I, q(x + 2.4, y, 14.2, -90), FAIXA, n == 1) end
		Letras.escrever(mod.visual, "CAFE", 21.4, y + 8.6, 32.9, 0.36, 0.08, -1, VERMELHO); Moveis.mural(I, q(-23.6, y, 33, 180) * CFrame.new(0, 0.4, 0), r)
		S(-17.5, y + 3.2, 32.7, 3, 5.4, 0.24, FAIXA, M.Metal); for n = 0, 3 do Letras.escrever(mod.visual, ({ "3 DIRETORIA", "2 RH E TI", "1 VENDAS", "T RECEPCAO" })[n + 1], -16, y + 7.7 - n * 1.2, 32.66, 0.055, 0.03, -1, BRANCO) end
		em(mod.suprimentos, 19, y, 23); em(mod.curas, 0, y, 28.4); em(mod.suprimentos, -21, y, 23); P.ninho(-6, y, 16, false); corpo(I, q(3.4, y, 17.6, 40), FAIXA)
		-- segurança: monitores, armário e cofre
		escrivaninha(I, AB, q(-20.4, y, 47.2, 180), r, FERRO_CL, PRETO); for n = 0, 5 do local _, T = pincel(I, q(-23.4 + n % 3 * 3, y + 5 + math.floor(n / 3) * 2, 49, 180)); T(0, 0, 0.3, 2.6, 1.7, 0.5, PRETO, M.Plastic); T(0, 0, 0.57, 2.3, 1.4, 0.03, if n == 4 then hex("#4f8f9c") else TELA, if n == 4 then M.Neon else M.Glass) end
		Moveis.armario(I, q(-25.1, y, 36.4, 90), false, r, AB); Moveis.armario(I, q(-25.1, y, 39.7, 90), false, r, AB); Moveis.cofre(I, q(-15.6, y, 36.2, -90), AB); em(mod.armas, -16.4, y, 41.6); em(mod.curas, -23, y, 43.4)
		-- almoxarifado, com a porta de serviço
		Moveis.estante(I, q(24.9, y, 38.8, -90), "caixas", r); Moveis.estante(I, q(13.2, y, 34.9, 0), "caixas", r); Moveis.papelao(I, q(21.5, y, 46.8, 170), AB, 2.4, 1.6, 1.9, "papelao"); Moveis.papelao(I, q(24.4, y, 45.6, -80), AB, 2.2, 1.8, 2, "ferramentas", VERMELHO); Moveis.caixote(I, q(12, y, 40.6, 90), 3, 1.7, 2, false, AMARELO, AB, "ferramentas")
		porta(true, 13, 17, Z1 - 0.4, y, 7.6, "ferro", FERRO, { nome = "Porta de serviço" }); em(mod.suprimentos, 18.6, y, 40); V(10, 0, Z1, 14, 0.06, 5, ASFALTO, M.Asphalt)
		for _, x in { 20, 25 } do S(x, 0, 51.4, 4.4, 3.6, 3.4, VERDE, M.Metal); V(x - 0.1, 3.6, 51.2, 4.6, 0.24, 3.8, PRETO, M.Plastic) end
	end
	-- 1º andar: quatro ilhas de baias, copa e arquivo
	do
		local y = piso(1)
		for _, p in { { -19, 16.6 }, { -19, 25.6 }, { 16, 16.6 }, { 16, 25.6 } } do
			local x, z = p[1], p[2]
			S(x - 5.4, y, z - 0.1, 10.8, 4.6, 0.2, hex("#6f8794"), M.Fabric); V(x - 5.4, y + 4.6, z - 0.16, 10.8, 0.14, 0.32, FERRO_CL, M.Metal); S(x - 0.1, y, z - 2.8, 0.2, 4.6, 5.6, hex("#6f8794"), M.Fabric)
			for n = 0, 3 do local l, f = if n % 2 == 0 then -2.7 else 2.7, if n < 2 then 1 else -1; escrivaninha(I, AB, q(x + l, y, z + f * 1.45, if f > 0 then 0 else 180), r, hex("#c7b48c"), if (n + x) % 3 == 0 then VERMELHO else FAIXA) end
		end
		copiadora(I, q(0, y, 12.4, 0)); vaso(I, q(4.4, y, 12.2, 0), true); vaso(I, q(-8, y, 12.2, 0), false); televisao(I, q(-24, y, 33, 180), 4)
		do local B, D = pincel(I, q(-10.6, y, 12.2, 0)); B(0, 1.6, 0, 1.3, 3.2, 1.3, BRANCO, M.Plastic); cilindro(D, 0, 4.2, 0, 0.55, 1.8, "y", hex("#8fc0dc"), M.Glass) end
		P.ninho(-3, y, 20, true); em(mod.suprimentos, 3, y, 17); em(mod.curas, -10, y, 27); corpo(I, q(4, y, 24.6, 110), AZUL)
		-- copa
		Moveis.pia(I, q(-17.4, y, 47.8, 180)); aereo(I, AB, q(-17.4, y, 49.2, 180), hex("#c7b48c")); Moveis.refrigerador(I, q(-24.4, y, 47.8, 180), AB); fogao(I, AB, q(-15, y, 43.4, -90), BRANCO); lanches(I, AB, q(-25, y, 42.6, 90), AMARELO)
		for n, x in { -16.2, -22.8 } do Moveis.mesa(I, q(x, y, 37.6, 0), 3, 2.4, MADEIRA); Moveis.cadeira(I, q(x, y, 40.2, 180), VERMELHO, n == 2) end; em(mod.suprimentos, -20.4, y, 45)
		-- arquivo
		for n = 0, 3 do Moveis.gaveteiro(I, q(25, y, 35.4 + n * 2.5, -90), AB, "Arquivo", "arquivo", 2.2, 5.6, 2, 4, if n == 2 then VERDE else FERRO_CL, M.Metal) end; for n = 0, 2 do Moveis.gaveteiro(I, q(20 + n * 2.5, y, 48, 180), AB, "Arquivo", "arquivo", 2.2, 5.6, 2, 4, FERRO_CL, M.Metal) end
		Moveis.estante(I, q(13.2, y, 34.9, 0), "caixas", r); Moveis.papelao(I, q(17.6, y, 44, 20), AB, 2.4, 1.6, 1.9, "papelao"); P.suja(11, 24, 35, 47, y, 14, BRANCO); em(mod.armas, 19.6, y, 39.6)
	end
	-- 2º andar: sala de reunião envidraçada, treinamento, RH e servidores
	do
		local y = piso(2)
		muro(false, Z0 + 0.8, 26, -5, y, H - 0.5, { { 12, 18, 0.6, 9 }, { 19, 24.6, 0, 7.4 } }, INTERNA, 0.4); muro(true, -X + 0.8, -4.6, 26, y, H - 0.5, { { -24, -16, 0.6, 9 }, { -14.6, -7, 0.6, 9 } }, INTERNA, 0.4)
		vidro(false, 12, 18, -4.8, y + 0.6, y + 9, 3, FERRO_CL, 0.6); vidro(true, -24, -16, 26.2, y + 0.6, y + 9, 3, FERRO_CL, 0.6); vidro(true, -14.6, -7, 26.2, y + 0.6, y + 9, 3, FERRO_CL, 0.6); porta(false, 19, 24.6, -4.8, y, 7.4, "vidro", FERRO_CL, { dupla = true, nome = "Sala de reunião", aberta = true })
		S(-22, y + 2.7, 16.4, 12, 0.3, 4.2, MAD_ESC, M.Wood); for _, x in { -19.6, -13 } do S(x, y, 17.6, 0.8, 2.7, 1.8, PRETO, M.Metal) end; for n = 0, 7 do local l = if n < 4 then 1 else -1; if n ~= 5 then giratoria(I, q(-20.6 + n % 4 * 3, y, 18.5 + l * 3.6, if l > 0 then 180 + r(-20, 20) else r(-20, 20)), PRETO, n == 2) end end
		for n = 0, 5 do local _, D = pincel(I, q(-21 + n * 1.9, y + 3, 17.6 + n % 2 * 1.6, 0)); D(0, 0.03, 0, 0.8, 0.04, 1.1, BRANCO, nil, 0, r(-40, 40), 0) end
		S(-25.6, y + 3, 15.6, 0.24, 4.4, 7, BRANCO, M.Plastic); Moveis.texto(I, CFrame.new(-25.3, y + 6.2, 19.1) * CFrame.Angles(0, math.pi / 2, 0), "METAS DO ANO", 0, 0, 0, 0.1, AZUL); Moveis.texto(I, CFrame.new(-25.3, y + 4.8, 19.1) * CFrame.Angles(0, math.pi / 2, 0), "FUJAM", 0, 0, 0, 0.18, VERMELHO)
		vaso(I, q(-24.8, y, 12.2, 0), true); Moveis.gaveteiro(I, q(-9, y, 12.2, 0), AB, "Aparador", "cozinha", 5, 3, 1.8, 2, MAD_ESC, M.Wood)
		for n = 0, 5 do escrivaninha(I, AB, q(4 + n % 3 * 7.6, y, if n < 3 then 14 else 22.6, 0), r, hex("#c7b48c"), VERDE) end; copiadora(I, q(12.6, y, 30.8, 180))
		P.ninho(-1, y, 29.4, false); em(mod.suprimentos, -8, y, 21.6); em(mod.curas, 14.6, y, 28); em(mod.suprimentos, 24.6, y, 19)
		-- RH
		escrivaninha(I, AB, q(-22, y, 40, 90), r, MADEIRA, VERMELHO); Moveis.cadeira(I, q(-25, y, 42.8, 90), FAIXA); Moveis.sofa(I, q(-18.4, y, 47.6, 180), hex("#8a5a4a")); for n = 0, 1 do Moveis.gaveteiro(I, q(-14.8, y, 37 + n * 2.6, -90), AB, "Fichas", "arquivo", 2.4, 4.4, 2, 3, FERRO_CL, M.Metal) end; vaso(I, q(-25, y, 47.8, 0), false); em(mod.curas, -18, y, 43.4)
		-- servidores
		for n = 0, 4 do servidores(I, AB, q(12.4 + n * 2.8, y, 47.6, 180), n % 2 == 0) end; for n = 0, 2 do servidores(I, AB, q(24.6, y, 36 + n * 2.8, -90), n == 1) end
		for n = 0, 2 do V(12 + n * 4, y + 9.6, 34, 0.5, 0.2, 14, FERRO, M.Metal) end; P.trave(14, y + 0.12, 40, 20.6, y + 0.12, 44.6, 0.16, AZUL); P.trave(12, y + 0.12, 44, 21, y + 0.12, 39, 0.16, AMARELO); em(mod.armas, 20.4, y, 40.6); P.ninho(15.6, y, 40, false)
	end
	-- 3º andar: diretoria
	do
		local y = piso(3)
		muro(false, Z0 + 0.8, 33, 8.4, y, H - 0.5, { { 24, 29, 0, 8 } }, MADEIRA, 0.6, M.Wood); porta(false, 24, 29, 8.7, y, 8, "madeira", MAD_ESC, { dupla = true, nome = "Presidência", aberta = true })
		-- presidência: a mesa grande, sofás, bar e o quadro
		S(12, y, 17, 9, 2.9, 1, MAD_ESC, M.Wood); S(11.6, y + 2.9, 16.4, 9.8, 0.3, 3.6, MAD_ESC, M.Wood); for _, x in { 12, 18.6 } do Moveis.gaveteiro(I, q(x + 1.2, y, 18.7, 180) * CFrame.Angles(0, math.pi, 0), AB, "Gaveta do presidente", if x < 15 then "municao" else "mesa", 2.2, 2.8, 1.8, 3, MAD_ESC, M.Wood) end
		micro(I, q(15, y + 3.2, 18.4, 0), true); giratoria(I, q(16.4, y, 21.4, 150), VERMELHO); for _, x in { 13.6, 19.4 } do Moveis.cadeira(I, q(x, y, 14.4, 0), VERMELHO) end; V(10, y + 0.03, 12.4, 14.6, 0.04, 11, SANGUE:Lerp(VERMELHO, 0.4), M.Fabric)
		Moveis.sofa(I, q(13.4, y, 31.2, 180), MAD_ESC); Moveis.gaveteiro(I, q(25, y, 25.4, -90), AB, "Bar", "cozinha", 5, 3.6, 2, 2, MAD_ESC, M.Wood); for n = 0, 3 do local _, G = pincel(I, q(25, y + 3.7, 23.8 + n, 0)); cilindro(G, 0, 0.5, 0, 0.18, 1, "y", ({ VERDE, MADEIRA, VERMELHO, VIDRO })[n + 1], M.Glass) end; vaso(I, q(10, y, 12.4, 0), true); vaso(I, q(25, y, 12.4, 0), false)
		V(12.8, y + 4.6, 32.86, 5, 4, 0.14, AMARELO, M.Wood); V(13.1, y + 4.9, 32.8, 4.4, 3.4, 0.08, hex("#4a6a5a"), M.Fabric); V(14.2, y + 5.2, 32.74, 2.2, 1.6, 0.06, PRETO); V(14.7, y + 6.8, 32.74, 1.2, 1.2, 0.06, hex("#d9a57c")); V(15.15, y + 5.4, 32.7, 0.3, 1.3, 0.05, VERMELHO) -- o chefe, de gravata vermelha
		em(mod.armas, 11, y, 22.4); em(mod.suprimentos, 17, y, 27); P.ninho(13, y, 25.4, false)
		-- secretaria e espera
		escrivaninha(I, AB, q(-1.6, y, 18, 180), r, MADEIRA, VERMELHO); for n = 0, 1 do Moveis.sofa(I, q(-23 + n * 9, y, 12.9, 0), hex("#8a5a4a")) end; mesinha(I, q(-18.6, y, 17.4, 0), 4, 2, MAD_ESC); vaso(I, q(-7.6, y, 12.4, 0), true); televisao(I, q(-23.6, y, 33, 180), 5)
		-- barricada no meio do andar, com passagem
		for n = 0, 3 do local e = pincel(I, q(-24 + n * 3.6, y + (if n % 2 == 0 then 1.7 else 1), 25.4, r(-20, 20)) * CFrame.Angles(math.rad(if n % 2 == 0 then 86 else -12), 0, 0)); e(0, 0.4, 0, 3.6, 0.24, 2.6, MADEIRA, M.Wood); e(-1.4, 0, 0, 0.24, 1.2, 0.24, MAD_ESC, M.Wood) end; Moveis.gaveteiro(I, q(-10.2, y, 25.6, 180), AB, "Arquivo", "arquivo", 2.2, 5, 2, 4, FERRO_CL, M.Metal)
		em(mod.curas, -18, y, 21.8); P.ninho(-6, y, 28, true)
		-- acampamento de quem ficou
		for n = 0, 1 do local _, D = pincel(I, q(-23.6, y, 38 + n * 5, 90)); D(0, 0.3, 0, 3, 0.5, 6, hex("#a9a288"), M.Fabric); D(0.1, 0.62, 0.8, 2.8, 0.2, 3.8, if n == 0 then VERDE else VERMELHO, M.Fabric, 0, 7, 0); D(0, 0.7, -2.3, 1.8, 0.4, 1, BRANCO, M.Fabric) end
		Moveis.caixote(I, q(-17, y, 47.4, 180), 3.2, 1.7, 2.2, false, VERMELHO, AB, "municao"); Moveis.papelao(I, q(-21.4, y, 47.6, 170), AB, 2.4, 1.6, 1.9, "cozinha"); Moveis.bau(I, q(-15, y, 41.6, -90), false, AB); em(mod.suprimentos, -18, y, 38.4); em(mod.armas, -17.6, y, 44)
		-- biblioteca, com o cofre
		for n = 0, 2 do local B, D = pincel(I, q(25.1, y, 36.4 + n * 4.4, -90)); B(0, 4, -0.7, 4.2, 8, 0.2, MAD_ESC, M.Wood); for _, x in { -2.05, 2.05 } do B(x, 4, 0, 0.2, 8, 1.6, MAD_ESC, M.Wood) end; for p = 0, 4 do B(0, 0.2 + p * 1.9, 0, 4.2, 0.16, 1.6, MAD_ESC, M.Wood); if p < 4 then local x = -1.8; while x < 1.6 do local w = r(0.18, 0.4); if r(0, 1) < 0.85 then D(x + w / 2, 0.95 + p * 1.9, 0, w - 0.02, r(1, 1.4), 1, ({ VERMELHO, VERDE, AZUL, AMARELO, MADEIRA })[math.floor(r(1, 5.99))], M.Fabric) end; x += w end end end end
		Moveis.cofre(I, q(12, y, 48, 180), AB); Moveis.sofa(I, q(19, y, 47.4, 180), VERDE); Moveis.mesa(I, q(17.6, y, 41, 0), 4, 2.6, MAD_ESC); Moveis.cadeira(I, q(17.6, y, 38.6, 0), VERDE); em(mod.curas, 13.4, y, 40.6)
	end
	-- telhado
	do
		local y = piso(4)
		for _, z in { Z0, Z1 - 0.6 } do S(-X, y, z, X * 2, 3, 0.6, FACHADA, M.Concrete) end; for _, x in { -X, X - 0.6 } do S(x, y, Z0 + 0.6, 0.6, 3, Z1 - Z0 - 1.2, FACHADA, M.Concrete) end
		muro(true, -13.6, -0.4, 28.4, y, 9, { { -9.2, -4.8, 0, 7.6 } }, FACHADA, 0.6); for _, x in { -13.6, -1 } do S(x, y, 29, 0.6, 9, 20.4, FACHADA, M.Plaster) end; S(-14, y + 9, 28, 14, 0.6, 21.6, CONC_ESC, M.Concrete); porta(true, -9.2, -4.8, 28.7, y, 7.6, "ferro", FERRO_CL, { aberta = true, nome = "Porta do telhado" }); S(-13, y, 32.6, 5.8, 3, 0.3, FERRO_CL, M.Metal); em(mod.luzes, -7, y + 7, 34)
		S(-0.4, y, 33, 10, 5, 9, CONCRETO, M.Concrete); Letras.escrever(mod.visual, "ATLAS", 0, y + 7.4, Z0 + 0.4, 1.1, 0.5, -1, VERMELHO); for _, x in { -11, 0, 11 } do S(x - 0.2, y + 3, Z0 + 0.6, 0.4, 2, 0.4, FERRO, M.Metal) end; V(-14, y + 3.9, Z0 + 0.9, 28, 0.3, 0.3, FERRO, M.Metal)
		for n = 0, 2 do local x = 13 + n * 4.6; S(x, y, 40, 3.8, 3.2, 3.8, FERRO_CL, M.Metal); V(x + 0.3, y + 3.2, 40.3, 3.2, 0.2, 3.2, PRETO, M.Metal); for j = 0, 3 do V(x + 0.4 + j * 0.8, y + 0.6, 39.94, 0.4, 2, 0.08, FERRO, M.Metal) end end
		local _, T = pincel(I, q(-20, y, 43, 0)); cilindro(T, 0, 3.4, 0, 3, 5, "y", hex("#4f7f9c"), M.Plastic); cilindro(T, 0, 6, 0, 3.2, 0.5, "y", hex("#3d6680"), M.Plastic); S(-22.2, y, 40.8, 4.4, 5.6, 4.4, hex("#4f7f9c"), M.Plastic)
		cilindro(T, 38, 6, 3, 0.2, 12, "y", FERRO, M.Metal); for n = 0, 2 do T(38, 7 + n * 2, 3, 3 - n * 0.7, 0.14, 0.14, FERRO, M.Metal) end; T(38, 12.2, 3, 0.4, 0.4, 0.4, VERMELHO, M.Neon)
		Moveis.barraca(I, q(17, y, 21, 180), 1, r); Moveis.caixote(I, q(8, y, 25, 14), 3.2, 1.7, 2.2, false, VERMELHO, AB, "caixa_hosp"); Moveis.cadeira(I, q(-17, y, 16, 160)); em(mod.armas, -20, y, 20); em(mod.suprimentos, 7, y, 17); em(mod.curas, 3, y, 29.6); P.ninho(-18, y, 28, false)
	end
end

-- ===================== apartamentos =====================
-- um apartamento: u = 0 na parede do corredor até 21.4 na de fora; b = 0.6 na frente (varanda) até 25.4 nos fundos
-- k: 1 arrumado, 2 revirado, 3 queimado, 4 barricado, 5 de mudança, 6 ninho
local function apartamento(o: Obra, P: Planta, y: number, k: number, terreo: boolean, num: string, cor: Color3)
	local r, mod = o.r, o.mod
	local I, AB = mod.inclinado, mod.abrir
	local S, V, q, muro, porta, em = P.S, P.V, P.q, P.muro, P.porta, P.em
	local queima, H = k == 3, 10
	local parede = if queima then hex("#5a524a") else ({ INTERNA, hex("#b9c2a8"), INTERNA, hex("#c9b48e"), hex("#c8c6bd"), hex("#a89f8c") })[k]
	local manta = ({ AZUL, VERMELHO, CARVAO, hex("#5c6339"), VERDE, SANGUE })[k]
	-- chão e paredes de dentro
	V(0, y, 0.6, 13, 0.03, 12.4, if queima then CARVAO else hex("#9a7a58"), M.WoodPlanks); V(13, y, 0.6, 8.4, 0.03, 12.4, if queima then CARVAO else PISO, M.Marble); V(0, y, 13.4, 9, 0.03, 12, if queima then CARVAO else hex("#9a7a58"), M.WoodPlanks); V(9.4, y, 13.4, 4.6, 0.03, 12, AZULEJO, M.Marble); V(14.4, y, 13.4, 7, 0.03, 12, if queima then CARVAO else hex("#9a7a58"), M.WoodPlanks)
	muro(true, 0, 21.4, 13, y, H, { { 1, 4.4, 0, 7 }, { 9.8, 12.8, 0, 7 }, { 14.8, 18.2, 0, 7 } }, parede, 0.4); muro(false, 0.6, 13, 13, y, H, { { 6.6, 12, 0, 7.6 } }, parede, 0.4); muro(false, 13.4, 25.4, 9, y, H, {}, parede, 0.4); muro(false, 13.4, 25.4, 14, y, H, {}, parede, 0.4)
	porta(true, 1, 4.4, 13.2, y, 7, "madeira", MADEIRA, { nome = "Quarto", aberta = k == 2 or k == 6 }); porta(true, 9.8, 12.8, 13.2, y, 7, "madeira", BRANCO, { nome = "Banheiro", aberta = queima }); porta(true, 14.8, 18.2, 13.2, y, 7, "madeira", MADEIRA, { nome = "Quarto", aberta = k == 5 })
	porta(false, 3, 6.6, -0.3, y, 7, "madeira", if queima then CARVAO else ({ MAD_ESC, AZUL, MAD_ESC, FERRO, VERDE, VERMELHO })[k], { nome = `Apartamento {num}`, aberta = k == 3 or k == 6 or k == 5 })
	-- frente: porta de vidro da varanda e janela da cozinha; fundos: quarto e basculante; lado: segundo quarto
	local fr: Vaos = { { 7.2, 11, 0, 7.4 }, { 15, 19.6, 3.4, 7.4 } }
	local fu: Vaos = { { 2.4, 6.8, 3, 7.2 }, { 10.6, 12.8, 5, 7 } }
	muro(true, -0.6, 22, 0, y, H, fr, cor, 0.6); muro(true, -0.6, 22, 25.4, y, H, fu, cor, 0.6); muro(false, 0.6, 25.4, 21.4, y, H, { { 17.6, 21.6, 3, 7.2 } }, cor, 0.6)
	local inteiro = if queima then 0.1 elseif k == 1 or k == 5 then 1 else 0.55
	porta(true, 7.2, 11, 0.78, y, 7.4, "vidro", BRANCO, { correr = true, nome = "Varanda", aberta = k == 2 or k == 6 }); P.vidro(true, 15, 19.6, 0.3, y + 3.4, y + 7.4, 2, BRANCO, inteiro); P.vidro(true, 2.4, 6.8, 25.7, y + 3, y + 7.2, 2, BRANCO, inteiro); P.vidro(true, 10.6, 12.8, 25.7, y + 5, y + 7, 1, BRANCO, inteiro); P.vidro(false, 17.6, 21.6, 21.7, y + 3, y + 7.2, 2, BRANCO, inteiro)
	if k == 4 then tabuas(P, true, 15, 19.6, 0.62, y + 3.4, y + 7.4); tabuas(P, true, 2.4, 6.8, 25.14, y + 3, y + 7.2); tabuas(P, false, 17.6, 21.6, 21.14, y + 3, y + 7.2)
	elseif not queima then for _, u in { 1.8, 6.4 } do V(u, y + 2.4, 25.2, 1, 5.4, 0.16, manta:Lerp(BRANCO, 0.45), M.Fabric) end; V(1.4, y + 7.8, 25.2, 6.4, 0.14, 0.14, MAD_ESC, M.Wood) end
	-- varanda
	if terreo then V(4, 0.1, -4, 11, 0.06, 4, CONCRETO, M.Concrete); S(7.4, 0.1, -1.4, 4.4, 0.26, 1.4, CONCRETO, M.Concrete)
	else
		S(4, y - 0.5, -4, 11, 0.5, 4, CONCRETO, M.Concrete); S(4, y, -4, 11, 0.4, 0.3, cor, M.Plaster); S(4, y + 0.4, -3.95, 11, 2.8, 0.14, if queima then PRETO else VIDRO, M.Glass); V(4, y + 3.2, -4.02, 11, 0.2, 0.3, FERRO_CL, M.Metal); for _, u in { 4, 14.8 } do S(u, y, -3.7, 0.2, 3.3, 3.7, cor, M.Plaster) end
		if k == 1 or k == 5 then vaso(I, q(13.4, y, -2.4, 0), k == 5); vaso(I, q(5.4, y, -2.4, 0), false) elseif k == 2 then P.trave(4.3, y + 6, -2.4, 14.7, y + 6, -2.4, 0.08, PRETO); for n = 0, 3 do V(5.4 + n * 2.3, y + 3.6, -2.44, 1.5, 2.4, 0.1, ({ VERMELHO, BRANCO, AZUL, AMARELO })[n + 1], M.Fabric) end elseif k == 4 then em(mod.suprimentos, 6, y, -2) end
	end
	do local B, D = pincel(I, q(13, y + 8.4, -0.1, 180)); B(0, 0, 0.5, 2.4, 1.6, 1.1, BRANCO, M.Metal); cilindro(D, 0, 0, 1.08, 0.62, 0.06, "z", FERRO, M.Metal) end -- ar-condicionado

	Moveis.luminaria(I, q(6.5, y + H, 6.8, 0), k ~= 3 and k ~= 6); Moveis.luminaria(I, q(4.5, y + H, 19, 90), k == 1 or k == 4); em(mod.luzes, 7, y + 8.4, 7); if k ~= 6 then em(mod.luzes, 5, y + 8.4, 19) end
	if queima then -- só sobrou carvão
		for n = 0, 5 do local _, D = pincel(I, q(r(3, 11), y, r(4, 11), r(0, 360))); D(0, 0.5, 0, r(3, 6), 0.4, 0.5, CARVAO, M.Wood, 0, 0, r(-16, 16)) end; Moveis.sofa(I, q(5.4, y, 4.4, 90), CARVAO); Moveis.cama(I, q(4.6, y, 21.3, 180), 3, CARVAO)
		for _, u in { 7.6, 15 } do V(u - 0.4, y + 7.2, -0.06, 4.8, 2.8, 0.06, CARVAO, M.Plaster) end; corpo(I, q(17.4, y, 8, 30), CARVAO); Moveis.pia(I, q(18.9, y, 2, 0)); fogao(I, AB, q(20.1, y, 5.4, -90), FERRO); Moveis.cofre(I, q(20, y, 23.6, -90), AB); privada(I, q(12.9, y, 18, -90)); Moveis.armario(I, q(8, y, 17, -90), false, r, AB, CARVAO, "roupa")
		em(mod.curas, 17, y, 19); P.suja(0.6, 21, 1, 12, y + 0.03, 16, PRETO); P.ninho(9.5, y, 10, false)
		return
	end
	-- sala
	local sofa = ({ hex("#6f8794"), hex("#8a5a4a"), PRETO, VERDE, hex("#b59a5a"), hex("#6a5648") })[k]
	V(6.2, y + 0.04, 1.8, 4.6, 0.04, 5.6, manta:Lerp(BRANCO, 0.25), M.Fabric)
	if k == 4 then -- quem resistiu: sofá na porta, munição na mesa
		Moveis.sofa(I, q(5.4, y, 4.4, 90), sofa); Moveis.caixote(I, q(11, y, 11, 180), 3, 1.7, 2, false, VERMELHO, AB, "municao"); Moveis.mesa(I, q(10.8, y, 5.9, 90), 3.6, 2.2, MADEIRA); em(mod.armas, 8, y, 8.6); corpo(I, q(6.4, y, 10.6, 80), manta); V(13.42, y + 2, 2, 0.04, 1.6, 2, SANGUE)
	elseif k == 5 then
		for n = 0, 3 do Moveis.papelao(I, q(({ 5.4, 5.2, 8.2, 11.4 })[n + 1], y, ({ 2.4, 5.2, 7.9, 4 })[n + 1], r(-12, 12)), AB, 2.4, 1.6 + n % 2 * 0.4, 1.9, ({ "cozinha", "roupa", "papelao", "ferramentas" })[n + 1]) end; em(mod.suprimentos, 3, y, 9)
	else
		Moveis.sofa(I, q(5.4, y, 4.4, 90), sofa); Moveis.gaveteiro(I, q(12, y, 3.6, -90), AB, "Rack da TV", "comoda", 5, 1.9, 1.6, 2, MADEIRA, M.Wood)
		local _, T = pincel(I, q(12, y + 2, 3.6, -90)); if k == 2 then T(0.6, 0.3, 1, 3.8, 0.24, 2.2, PRETO, M.Plastic, 12, 14, 0) else T(0, 0.12, 0, 1.4, 0.14, 0.8, PRETO, M.Plastic); T(0, 1.5, 0, 4.2, 2.4, 0.2, PRETO, M.Plastic); T(0, 1.5, 0.12, 4, 2.2, 0.03, TELA, M.Glass) end
	end
	if k ~= 4 then Moveis.gaveteiro(I, q(7.1, y, 12.1, 180), AB, "Cômoda", "comoda", 4, 3.4, 1.6, 3, if k == 5 then BRANCO else MADEIRA, M.Wood) end
	V(5.4, y + 5.4, 12.92, 3.4, 2.4, 0.08, MAD_ESC, M.Wood); V(5.6, y + 5.6, 12.88, 3, 2, 0.06, ({ AZUL, AMARELO, PRETO, VERDE, AZULEJO, SANGUE })[k], M.Fabric)
	-- cozinha
	Moveis.refrigerador(I, q(14.8, y, 1.9, 0), AB); Moveis.pia(I, q(18.8, y, 2, 0)); fogao(I, AB, q(20.1, y, 5.4, -90), if k == 5 then FERRO_CL else BRANCO); aereo(I, AB, q(21.4, y, 9.6, -90), ({ hex("#c7b48c"), AZUL, PRETO, MADEIRA, BRANCO, MADEIRA })[k])
	if k ~= 5 then Moveis.mesa(I, q(19.8, y, 9, 90), 3, 2.2, MADEIRA); Moveis.cadeira(I, q(19.8, y, 11.4, 180), sofa, k == 2 or k == 6) end
	-- quarto do casal
	Moveis.cama(I, q(4.6, y, 21.3, 180), if k == 1 then 1 elseif k == 5 or k == 6 then 3 else 2, manta); Moveis.criado(I, q(1.4, y, 24.3, 180), false, AB); Moveis.armario(I, q(8, y, 16.6, -90), false, r, AB, if k == 2 then BRANCO else MADEIRA, "roupa")
	-- banheiro
	lavatorio(I, AB, q(13, y, 15.8, -90)); privada(I, q(12.9, y, 18.6, -90)); V(9.44, y, 13.4, 0.06, 5, 12, AZULEJO, M.Marble); V(13.9, y, 13.4, 0.06, 5, 12, AZULEJO, M.Marble); S(12.2, y, 21, 1.7, 7, 0.12, VIDRO, M.Glass); V(9.4, y + 7, 20.96, 4.6, 0.14, 0.2, CROMO, M.Metal); V(11.6, y + 7.4, 24.4, 0.6, 0.14, 0.6, CROMO, M.Metal); V(11.8, y + 7.5, 24.8, 0.14, 0.14, 0.6, CROMO, M.Metal)
	-- segundo quarto: criança, escritório ou vazio
	if k == 1 or k == 6 then
		Moveis.cama(I, q(19.3, y, 21.4, 180), if k == 1 then 1 else 3, if k == 1 then AMARELO else SANGUE); Moveis.bau(I, q(15.4, y, 21, 90), false, AB); local _, D = pincel(I, q(16.4, y, 17, 20)); cilindro(D, 0, 0.5, 0, 0.5, 0.5, "x", VERMELHO, M.Plastic); D(1, 0.3, 0.8, 0.6, 0.6, 0.6, AZUL, M.Wood, 0, 30, 0); D(1.7, 0.3, 0.4, 0.6, 0.6, 0.6, AMARELO, M.Wood, 0, 12, 0)
	elseif k == 5 then Moveis.papelao(I, q(19, y, 23, 170), AB, 2.4, 1.8, 2, "papelao"); Moveis.papelao(I, q(19.6, y, 19.6, 200), AB, 2.4, 1.6, 1.9, "comoda")
	else escrivaninha(I, AB, q(18.4, y, 23.9, 180), r, MADEIRA, PRETO); Moveis.bau(I, q(15.5, y, 19.4, 90), false, AB) end
	if k ~= 4 then Moveis.armario(I, q(20.4, y, 15.4, -90), false, r, AB, if k == 1 then AZUL else MADEIRA, "roupa") else Moveis.armario(I, q(20.4, y, 15.4, -90), false, r, AB, nil, "municao") end
	-- achados, sujeira e zumbis
	em(if k == 4 or k == 2 then mod.curas else mod.suprimentos, 1.5, y, 19.6)
	if k ~= 1 then P.suja(0.6, 20, 1, 12, y + 0.03, 8, if k == 6 then SANGUE else BRANCO) end
	if k == 6 then P.ninho(9.2, y, 9.6, true); P.ninho(3, y, 15.4, false); corpo(I, q(10, y, 5, 10), AZUL) elseif k == 2 then P.ninho(3, y, 10, false) end
end

-- bloco de apartamentos: l = lado do pátio (a frente olha para o meio), 56 ao longo de z e 26 de fundo
local function bloco(o: Obra, l: number, andares: number, estados: { number }, letra: string, cor: Color3, faixa: Color3)
	local mod = o.mod
	local I, AB = mod.inclinado, mod.abrir
	local X0, Z, A = 23, 10, 10.5
	local P = planta(o, function(u, b) return l * (X0 + b), Z + u end)
	local S, V, q, em = P.S, P.V, P.q, P.em
	local function piso(k: number): number return 0.5 + k * A end
	S(0, 0, 0, 56, 0.5, 26, CONCRETO, M.Concrete)
	for k = 1, andares do laje(P, 0, 0, 56, 26, piso(k), if k == andares then 0.7 else 0.5, { { 22, 9, 34, 25 } }, if k == andares then CONC_ESC else CONCRETO); for _, b in { -0.1, 26 } do V(0, piso(k) - 0.5, b, 56, 0.8, 0.1, faixa, M.Plaster) end; for _, u in { -0.1, 56 } do V(u, piso(k) - 0.5, 0, 0.1, 0.8, 26, faixa, M.Plaster) end end
	for k = 0, andares - 1 do
		local y, h = piso(k), A - 0.5
		for n = 0, 1 do
			local Q = planta(o, function(u, b) return l * (X0 + b), Z + (if n == 0 then 21.4 - u else 34.6 + u) end)
			apartamento(o, Q, y, estados[k * 2 + n + 1], k == 0, `{letra}{k + 1}{n + 1}`, cor)
			P.muro(false, 0.6, 25.4, if n == 0 then 21.4 else 34, y, h, { { 3, 6.6, 0, 7 } }, INTERNA, 0.6)
			local _, D = pincel(I, q(if n == 0 then 22 else 34, y, 8, if n == 0 then 90 else -90)); D(0, 5.4, 0.06, 1.2, 0.8, 0.08, CROMO, M.Metal); Moveis.texto(I, q(if n == 0 then 22.12 else 33.88, y, 8, if n == 0 then 90 else -90), `{k + 1}{n + 1}`, 0, 5.4, 0, 0.08, PRETO)
		end
		-- corredor e escada
		P.muro(true, 22, 34, 0, y, h, if k == 0 then { { 25, 31, 0, 8 } } else { { 25, 31, 2.6, 8 } }, cor, 0.6); P.muro(true, 22, 34, 25.4, y, h, { { 25, 31, 6.4, 9 } }, cor, 0.6); P.vidro(true, 25, 31, 25.7, y + 6.4, y + 9, 3, BRANCO, 0.7)
		if k == 0 then P.porta(true, 25, 31, 0.3, y, 8, "vidro", FERRO, { dupla = true, nome = `Bloco {letra}`, aberta = l < 0 }) else P.vidro(true, 25, 31, 0.3, y + 2.6, y + 8, 3, BRANCO, 0.7) end
		escada(P, 22, 9, y, A); S(22, y + A / 2 - 0.75, 25, 12, 0.75, 0.4, CONCRETO, M.Concrete); V(22, y, 0.6, 12, 0.03, 8.4, PISO, M.Marble)
		Moveis.luminaria(I, q(28, y + h, 4.6, 0), (k + l) % 3 ~= 0); em(mod.luzes, 28, y + 8.4, 5); Moveis.extintor(I, q(22, y, 1.6, 90)); P.suja(22.4, 33, 1, 8, y + 0.03, 5, if k % 2 == 0 then BRANCO else SANGUE)
	end
	-- entrada: degrau, marquise, letreiro, caixas de correio
	S(24, 0, -2.4, 8, 0.26, 2.4, CONCRETO, M.Concrete); S(23, 9, -4, 10, 0.5, 4, faixa, M.Concrete); Moveis.texto(I, q(28, 0, -4.05, 180), `BLOCO {letra}`, 0, 10.4, 0, 0.26, BRANCO); V(23, 9.5, -4, 10, 1.8, 0.2, faixa, M.Plaster)
	Moveis.gaveteiro(I, q(33.1, 0.5, 1.9, -90), AB, "Caixa de correio", "arquivo", 2.2, 5, 1.4, 4, FERRO_CL, M.Metal)
	-- telhado: mureta, casinha da escada, caixas-d'água, antenas e varal
	local y = piso(andares)
	for _, b in { 0, 25.5 } do S(0, y, b, 56, 2.8, 0.5, cor, M.Plaster) end; for _, u in { 0, 55.5 } do S(u, y, 0.5, 0.5, 2.8, 25, cor, M.Plaster) end
	P.muro(true, 21.4, 34.6, 4, y, 8.6, { { 26.4, 29.8, 0, 7.4 } }, cor, 0.6); for _, u in { 21.4, 34 } do S(u, y, 4.6, 0.6, 8.6, 20.9, cor, M.Plaster) end; S(21, y + 8.6, 3.6, 14, 0.6, 22.4, CONC_ESC, M.Concrete); P.porta(true, 26.4, 29.8, 4.3, y, 7.4, "ferro", FERRO_CL, { nome = "Porta do telhado", aberta = true }); S(22, y, 8.6, 5.8, 3, 0.3, FERRO_CL, M.Metal); em(mod.luzes, 28, y + 7, 9)
	for n = 0, 1 do local _, T = pincel(I, q(6 + n * 6.4, y, 20, 0)); cilindro(T, 0, 3.4, 0, 2.6, 4.6, "y", hex("#4f7f9c"), M.Plastic); cilindro(T, 0, 5.8, 0, 2.8, 0.4, "y", hex("#3d6680"), M.Plastic); S(4.2 + n * 6.4, y, 18.2, 3.6, 5.4, 3.6, hex("#4f7f9c"), M.Plastic) end
	for n = 0, 2 do local _, T = pincel(I, q(39 + n * 5, y, 22.6, n * 40)); cilindro(T, 0, 2.4, 0, 0.1, 4.8, "y", FERRO, M.Metal); for j = 0, 3 do T(0, 4.6, -0.9 + j * 0.6, 1.8 - j * 0.3, 0.08, 0.08, CROMO, M.Metal) end; T(0, 4.6, 0, 0.08, 0.08, 2.2, CROMO, M.Metal) end
	for _, u in { 40, 52 } do V(u, y, 4, 0.2, 6, 0.2, FERRO, M.Metal) end; P.trave(40.1, y + 5.8, 4.1, 52.1, y + 5.8, 4.1, 0.08, PRETO); for n = 0, 3 do V(41.4 + n * 2.6, y + 3, 4.06, 1.9, 2.8, 0.08, ({ BRANCO, AZUL, BRANCO, VERMELHO })[n + 1], M.Fabric) end
	em(mod.suprimentos, 14, y, 10); em(if l < 0 then mod.armas else mod.curas, 47, y, 14); P.ninho(10, y, 8, false)
	if l < 0 then Moveis.barraca(I, q(45, y, 16, 180), 2, o.r); Moveis.caixote(I, q(37.6, y, 10, 90), 3.2, 1.7, 2.2, false, VERMELHO, AB, "municao") end
end

local function apartamentos(o: Obra)
	local r, mod, S, V, onde, em = o.r, o.mod, o.S, o.V, o.onde, o.em
	local I, AB = mod.inclinado, mod.abrir
	local MURO, IPE, FAIXA = hex("#cfc4a4"), hex("#d8b24a"), hex("#8a4030")
	-- chão: grama, rua de dentro, calçadas
	V(-49, 0, 0, 98, 0.06, 84, GRAMA, M.Grass); V(4, 0.06, 0, 13, 0.04, 66, ASFALTO, M.Asphalt); V(-17, 0.06, 36.4, 21, 0.05, 4, PISO, M.Cobblestone); V(17, 0.06, 36.4, 4, 0.05, 4, PISO, M.Cobblestone); V(-10, 0.06, 0.6, 4, 0.05, 66, PISO, M.Cobblestone); V(-48, 0.06, 66.6, 96, 0.05, 3, PISO, M.Cobblestone)
	-- muro com grade, portões e o nome
	for _, p in { { -49, -10 }, { 17, 49 } } do
		S(p[1], 0, 0, p[2] - p[1], 4, 0.7, MURO, M.Plaster); V(p[1], 4, -0.1, p[2] - p[1], 0.3, 0.9, FAIXA, M.Brick); for _, y in { 4.6, 7.7 } do S(p[1], y, 0.22, p[2] - p[1], 0.2, 0.26, FERRO, M.Metal) end
		for k = 0, math.floor((p[2] - p[1]) / 1.4) do S(p[1] + math.min(k * 1.4, p[2] - p[1] - 0.2), 4.3, 0.25, 0.2, 3.8, 0.2, FERRO, M.Metal) end
	end
	for _, x in { -11, -6, 3, 17 } do S(x, 0, -0.15, 1, 9, 1, MURO, M.Plaster); V(x - 0.2, 9, -0.35, 1.4, 0.4, 1.4, FAIXA, M.Brick) end
	Portas.porta(AB, onde(-10, 0.1, 0.35, 0) * CFrame.new(0.05, 0, 0), 3.9, 8, "grade", FERRO, { nome = "Portão de pedestre", aberta = true }); Portas.porta(AB, onde(4, 0.1, 0.35, 0) * CFrame.new(0.05, 0, 0), 12.9, 8, "grade", FERRO, { nome = "Portão dos carros", dupla = true, aberta = true })
	S(-49, 0, 0.7, 0.6, 8, 9.3, MURO, M.Plaster); S(48.4, 0, 0.7, 0.6, 8, 9.3, MURO, M.Plaster); for _, x in { -49, 48.4 } do S(x, 0, 66, 0.6, 8, 18, MURO, M.Plaster) end; S(-48.4, 0, 83.4, 96.8, 8, 0.6, MURO, M.Plaster)
	V(-41, 1, -0.14, 24, 2.4, 0.14, FAIXA, M.Plaster); Letras.escrever(mod.visual, "RESIDENCIAL IPE", -29, 2.2, -0.2, 0.26, 0.08, -1, BRANCO); V(24, 1, -0.14, 18, 2.2, 0.14, BRANCO, M.Fabric); Letras.escrever(mod.visual, "TEM GENTE VIVA", 33, 2.1, -0.18, 0.21, 0.05, -1, VERMELHO)
	-- guarita: balcão, gavetas, chaveiro
	do
		S(-5, 0, 0.7, 8, 0.4, 9, CONCRETO, M.Concrete); S(-5, 9, 0.2, 8.4, 0.5, 10, FAIXA, M.Concrete)
		o.parede(true, -5, 3, 0.7, 0.4, 8.6, { { -3.6, 1.6, 3.2, 7 } }, MURO, 0.5, M.Plaster); o.parede(true, -5, 3, 9.2, 0.4, 8.6, {}, MURO, 0.5, M.Plaster); o.parede(false, 1.2, 9.2, 2.5, 0.4, 8.6, { { 2, 6.4, 3.2, 7 } }, MURO, 0.5, M.Plaster); o.parede(false, 1.2, 9.2, -5, 0.4, 8.6, { { 5.4, 8.8, 0, 7 } }, MURO, 0.5, M.Plaster)
		local P = planta(o, function(u, b) return u, b end); P.vidro(true, -3.6, 1.6, 0.95, 3.6, 7.4, 2, BRANCO, 0.5); P.vidro(false, 2, 6.4, 2.75, 3.6, 7.4, 2, BRANCO, 1); P.porta(false, 8.8, 5.4, -4.75, 0.4, 7, "madeira", MADEIRA, { nome = "Guarita" })
		escrivaninha(I, AB, onde(0, 0.4, 2.7, 0), r, MADEIRA, PRETO); Moveis.criado(I, onde(1.4, 0.4, 8.1, 180), false, AB); V(-3, 5, 9.1, 3, 1.8, 0.1, MAD_ESC, M.Wood); for k = 0, 9 do V(-2.8 + k % 5 * 0.56, 5.9 - math.floor(k / 5) * 0.8, 9.04, 0.14, 0.5, 0.06, AMARELO, M.Metal) end
		Moveis.luminaria(I, onde(-1, 9, 5, 0), true); em(mod.luzes, -1, 8, 5); em(mod.armas, -2.6, 0.4, 6.6)
	end
	bloco(o, -1, 4, { 1, 5, 2, 6, 4, 3, 1, 2 }, "A", hex("#d9b98a"), hex("#a8603c"))
	bloco(o, 1, 3, { 6, 2, 5, 1, 3, 4 }, "B", hex("#a9bdb4"), hex("#4f7a7a"))
	-- estacionamento coberto e carros largados
	for _, z in { 12, 22, 32 } do for _, x in { 5.2, 15.4 } do S(x, 0, z, 0.4, 8, 0.4, FERRO, M.Metal) end end; for k = 0, 9 do V(4.6, 8 + k % 2 * 0.1, 11.4 + k * 2.16, 11.8, 0.2, 2.2, if k == 6 then hex("#6e4a32") else hex("#8a8f92"), M.CorrodedMetal) end
	o.carro("seda", "aberto", AZUL, 10.5, 0.1, 17, true, 1, true); o.carro("hatch", "aberto", VERMELHO, 10.5, 0.1, 27.4, true, -1, true)
	-- parquinho: areia, escorregador, balanço, gangorra
	do
		V(-17, 0.07, 44, 18, 0.05, 20, hex("#c2ac7a"), M.Sand)
		local B, D = pincel(I, onde(-12.6, 0, 58, 0)); B(0, 4.6, 0, 3, 0.3, 3, AMARELO, M.Metal); for _, x in { -1.4, 1.4 } do for _, z in { -1.4, 1.4 } do B(x, 4, z, 0.24, 8, 0.24, AZUL, M.Metal) end end; D(0, 8.2, 0, 3.6, 0.3, 3.6, VERMELHO, M.Metal); D(0, 2.4, -4.4, 2.2, 0.2, 7.2, AMARELO, M.Metal, -38, 0, 0); for _, x in { -1.1, 1.1 } do D(x, 2.7, -4.4, 0.16, 0.6, 7.2, VERMELHO, M.Metal, -38, 0, 0) end; for k = 0, 5 do B(0, 0.4 + k * 0.76, 2.9 - k * 0.24, 2.4, 0.2, 0.5, AZUL, M.Metal) end
		local C, G = pincel(I, onde(-4.4, 0, 58, 90)); for _, x in { -4, 4 } do for _, l in { -1, 1 } do C(x, 3.8, l * 1.3, 0.24, 8, 0.24, VERMELHO, M.Metal, l * -18, 0, 0) end end; G(0, 7.6, 0, 8.6, 0.26, 0.26, VERMELHO, M.Metal); for n, x in { -2, 2 } do local t = if n == 1 then 0 else 16; for _, d in { -0.7, 0.7 } do G(x + d, 4.8, math.sin(math.rad(t)) * 2.8, 0.06, 5.6, 0.06, FERRO, M.Metal, -t, 0, 0) end; G(x, 2.1, math.sin(math.rad(t)) * 5.4, 1.7, 0.16, 0.8, AZUL, M.Plastic, -t, 0, 0) end
		local E, F = pincel(I, onde(-10, 0, 48, 20)); E(0, 0.7, 0, 0.8, 1.4, 1, FERRO, M.Metal); F(0, 1.5, 0, 8, 0.24, 1, VERDE, M.Wood, 0, 0, 10); for _, l in { -1, 1 } do F(l * 3.2, 2 + l * 0.6, 0, 0.14, 0.9, 1, CROMO, M.Metal) end
		o.ninho(-6, 0.12, 52, true); em(mod.suprimentos, -14.6, 0.12, 50.4)
	end
	-- jardim, bancos, ipê, lixeiras
	for _, p in { { -14.4, 14 }, { -14.4, 28 } } do
		local B, D = pincel(I, onde(p[1], 0, p[2], r(0, 60))); B(0, 4, 0, 1, 8, 1, MAD_ESC, M.Wood); for k = 0, 4 do D(math.sin(k * 1.26) * 2, 8 + k % 2, math.cos(k * 1.26) * 2, 0.4, 5, 0.4, MAD_ESC, M.Wood, 40, k * 72, 0) end; for k = 0, 5 do D(math.sin(k) * 2.4, 10.4 + k % 3 * 0.8, math.cos(k) * 2.4, 3.6, 2, 3.4, IPE:Lerp(hex("#8a7440"), k % 3 * 0.25), M.Grass, 0, k * 40, 0) end; for _ = 1, 9 do D(r(-3.4, 3.4), 0.1, r(-3.4, 3.4), 0.5, 0.04, 0.5, IPE, nil, 0, r(0, 90), 0) end
	end
	for _, z in { 20.4, 33 } do local B, D = pincel(I, onde(-13, 0, z, 90)); B(0, 1.6, 0, 5, 0.24, 1.6, MADEIRA, M.Wood); D(0, 2.8, -0.8, 5, 1.2, 0.2, MADEIRA, M.Wood, -10, 0, 0); for _, x in { -2, 2 } do B(x, 0.75, 0, 0.4, 1.5, 1.4, CONCRETO, M.Concrete) end end
	for k = 0, 2 do S(-40 + k * 5, 0, 3, 4.2, 3.4, 3, ({ VERDE, AZUL, AMARELO })[k + 1], M.Metal); V(-40.1 + k * 5, 3.4, 2.9, 4.4, 0.24, 3.2, PRETO, M.Plastic) end; Moveis.sacos(I, onde(-22, 0, 4.6, 12), 4)
	corpo(I, onde(-2.4, 0.1, 24, 50), VERDE); corpo(I, onde(1.4, 0.1, 27, 70), VERMELHO); em(mod.curas, -3, 0.1, 30)
	-- lavanderia, no fundo: máquinas que abrem, tanque, varal
	do
		local y = 0.4
		S(-46, 0, 71, 30, y, 11.4, CONCRETO, M.Concrete); V(-45.4, y, 71.6, 28.8, 0.03, 10.2, AZULEJO, M.Marble); S(-46.5, 9.4, 70.4, 31, 0.6, 12.6, FAIXA, M.Concrete)
		o.parede(true, -46, -16, 71, y, 9, { { -43, -37, 3, 7 }, { -33, -29, 0, 7.2 }, { -25, -19, 3, 7 } }, MURO, 0.6, M.Plaster); o.parede(true, -46, -16, 81.8, y, 9, {}, MURO, 0.6, M.Plaster); for _, x in { -46, -16.6 } do o.parede(false, 71.6, 81.8, x, y, 9, {}, MURO, 0.6, M.Plaster) end
		local P = planta(o, function(u, b) return u, b end); P.vidro(true, -43, -37, 71.3, y + 3, y + 7, 2, BRANCO, 0.6); P.vidro(true, -25, -19, 71.3, y + 3, y + 7, 2, BRANCO, 0.6); P.porta(true, -33, -29, 71.3, y, 7.2, "madeira", AZUL, { nome = "Lavanderia" }); Letras.escrever(mod.visual, "LAVANDERIA", -31, 8.6, 70.95, 0.2, 0.05, -1, AZUL)
		for k = 0, 4 do lavadora(I, AB, onde(-43.6 + k * 2.9, y, 80.4, 180), k == 2) end; Moveis.pia(I, onde(-26, y, 80.4, 180)); Moveis.estante(I, onde(-18, y, 76.6, -90), "caixas", r); Moveis.mesa(I, onde(-31, y, 76.6, 0), 6, 2.6, BRANCO); Moveis.papelao(I, onde(-22, y, 80, 190), AB, 2.4, 1.6, 1.9, "roupa")
		for _, x in { -39, -24 } do Moveis.luminaria(I, onde(x, 9.4, 76.6, 0), x < -30) end; em(mod.luzes, -31, 8, 76); em(mod.suprimentos, -40, y, 75.4); em(mod.curas, -22, y, 74); o.ninho(-36, y, 74.6, false)
	end
	-- churrasqueira coberta e a caixa-d'água do condomínio
	do
		for _, x in { 0, 15.6 } do for _, z in { 72, 81.6 } do S(x, 0, z, 0.5, 8.4, 0.5, MAD_ESC, M.Wood) end end; for k = 0, 5 do V(-0.8 + k * 2.96, 8.4 + k % 2 * 0.1, 71, 3, 0.3, 12, FAIXA:Lerp(PRETO, k % 2 * 0.12), M.Slate) end; V(-0.4, 0.06, 71.4, 17, 0.06, 11.4, PISO, M.Cobblestone)
		S(5, 0, 80, 6, 3, 2.6, FAIXA, M.Brick); S(5, 3, 81.6, 6, 3.4, 1, FAIXA, M.Brick); for _, x in { 5, 10.2 } do S(x, 3, 80, 0.8, 3.4, 1.6, FAIXA, M.Brick) end; S(6, 6.4, 80.4, 4, 6, 2, FAIXA, M.Brick); V(5.8, 3, 80.2, 4.4, 0.2, 1.4, PRETO, M.Metal); V(5.8, 3.9, 80.1, 4.4, 0.08, 1.5, CROMO, M.Metal)
		Moveis.mesaRancho(I, onde(7.6, 0.1, 75, 0), 9, r); Moveis.geladeira(I, onde(13.6, 0.1, 80.4, 180), AB); em(mod.suprimentos, 2.4, 0.12, 78)
		local B, T = pincel(I, onde(34, 0, 76, 0)); for _, x in { -3, 3 } do for _, z in { -3, 3 } do B(x, 7, z, 0.9, 14, 0.9, CONCRETO, M.Concrete) end end; B(0, 14.3, 0, 9, 0.6, 9, CONCRETO, M.Concrete); cilindro(T, 0, 18, 0, 4, 7, "y", hex("#4f7f9c"), M.Plastic); cilindro(T, 0, 21.7, 0, 4.2, 0.5, "y", hex("#3d6680"), M.Plastic); for _, y in { 5, 10 } do for _, l in { -3, 3 } do T(l, y, 0, 0.4, 0.4, 6, CONCRETO, M.Concrete); T(0, y, l, 6, 0.4, 0.4, CONCRETO, M.Concrete) end end
		table.insert(mod.escadas, { o = Vector3.new(33, 0, 70), s = Vector3.new(2, 16, 1.4), c = FERRO, mat = M.Metal }); S(30.6, 14.6, 72.2, 6.8, 5, 0.4, hex("#4f7f9c"), M.Plastic); em(mod.armas, 25.6, 0.1, 76)
		Moveis.caixote(I, onde(42, 0, 79, 200), 3.2, 1.7, 2.2, false, AMARELO, AB, "ferramentas"); o.ninho(24, 0.1, 72, false)
	end
end

function CentroModelo.montar(qual: string): FabricaModelo.Modelo
	local o = FabricaModelo.obra(if qual == "escritorio" then 4127 else 8839)
	if qual == "escritorio" then escritorio(o) else apartamentos(o) end
	Portas.limparVaos(o.mod.visual, o.mod.abrir)
	return o.mod
end

return CentroModelo
