--!strict
-- O hospital da RUA DO HOSPITAL (mapa da escola). 1 unidade = 1 stud; origem na beira da calçada, no meio do terreno;
-- x ao longo da rua, z cresce para dentro (a rua fica em -Z). O sistema Hospital gira e põe no lugar (`quadro`).
--   Terreno de 130 x 86: pátio na frente (ambulâncias, barraca de triagem, barricada) e o prédio de 110 x 48.
--   Corredor no meio de cada andar, saguão e núcleo (escada em dois lances até o telhado, poço do elevador com escada
--   de mão até o 1º andar). Térreo: pronto-socorro, farmácia, laboratório, raio X, depósito, necrotério. 1º: enfermaria,
--   UTI, duas salas de cirurgia, direção, descanso. 2º: quartos, e a ala direita desabada. Telhado: heliponto.
--   Móveis do MoveisModelo; os armários de remédio funcionam (sistema Suportes). É o lugar do mapa com mais remédio:
--   armários cheios, carrinhos, criados-mudos, gavetas, caixas (tudo abre: sistemas Portas e Vasculhar).
local Types = require(script.Parent.Types)
local Letras = require(script.Parent.Letras)
local RuasModelo = require(script.Parent.RuasModelo)
local Moveis = require(script.Parent.MoveisModelo)
local Portas = require(script.Parent.PortasModelo)
local CarroModelo = require(script.Parent.CarroModelo)

type Caixa = Types.Caixa
-- um lugar da prateleira: `vagas` = onde fica cada unidade (base no chão da prateleira, frente = +Z), na escala `esc`;
-- porta = nome do móvel que precisa estar aberto; corte = quantas vezes dá para tirar de uma peça que não some (carcaça)
export type Produto = { cf: CFrame, id: string, vagas: { CFrame }, esc: number, onde: string, porta: string?, corte: number? }
export type Modelo = {
	solido: { Caixa }, visual: { Caixa }, escadas: { Caixa }, inclinado: Moveis.Lista, abrir: Moveis.Abres,
	curas: { Vector3 }, suprimentos: { Vector3 }, armas: { Vector3 }, luzes: { Vector3 },
	remedios: { { cf: CFrame, id: string, nasce: boolean } }, vagas: { CarroModelo.Vaga },
	ninhos: { { pos: Vector3, grande: boolean } }, produtos: { Produto }?,
}

local HospitalModelo = {}

HospitalModelo.RUA, HospitalModelo.LADO, HospitalModelo.CENTRO = 3, 1, 400 -- rua, lado e distância do centro do mapa
HospitalModelo.LARGURA, HospitalModelo.FUNDO = 130, 86
HospitalModelo.FRENTE = RuasModelo.MEIA + RuasModelo.CALCADA + 0.3
local A = 12 -- altura do andar
local X, Z0, Z1 = 55, 32, 80 -- prédio
local C0, C1 = 52, 60 -- corredor

local hex = Color3.fromHex
local M = Enum.Material
local rad = math.rad
local PAREDE, FAIXA, INTERNA, PISO, CONCRETO, CONC_ESC = hex("#d6d0c0"), hex("#7fa79c"), hex("#cfd3c8"), hex("#a9aaa0"), hex("#8d877d"), hex("#635f58")
local FERRO, FERRO_CL, CROMO, PRETO, BRANCO, VERMELHO, AMARELO = hex("#3a3d41"), hex("#7d838a"), hex("#b4babf"), hex("#1c1d1f"), hex("#e2ddcf"), hex("#a83228"), hex("#d8a62a")
local VIDRO, SANGUE, MADEIRA, AZUL, AGUA, PLASTICO = hex("#7fa3b0"), hex("#6e2620"), hex("#8a6238"), hex("#3d6e8f"), hex("#9fb8b0"), hex("#3a4a44")

function HospitalModelo.quadro(): (Vector3, number)
	local l = HospitalModelo.LADO
	return RuasModelo.ponto(HospitalModelo.RUA, l * HospitalModelo.FRENTE, HospitalModelo.CENTRO), RuasModelo.giro(HospitalModelo.RUA) + l * math.pi / 2
end

function HospitalModelo.montar(): Modelo
	local mod: Modelo = { solido = {}, visual = {}, escadas = {}, inclinado = {}, abrir = {}, curas = {}, suprimentos = {}, armas = {}, luzes = {}, remedios = {}, vagas = {}, ninhos = {} }
	local I, AB = mod.inclinado, mod.abrir
	local function S(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		if sx < 0.05 or sy < 0.05 or sz < 0.05 then return end
		table.insert(mod.solido, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function V(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(mod.visual, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local function onde(x: number, y: number, z: number, graus: number): CFrame return CFrame.new(x, y, z) * CFrame.Angles(0, rad(graus), 0) end
	local function em(lista: { Vector3 }, x: number, y: number, z: number) table.insert(lista, Vector3.new(x, y, z)) end
	local function ninho(x: number, y: number, z: number, grande: boolean) table.insert(mod.ninhos, { pos = Vector3.new(x, y, z), grande = grande }) end
	local semente = 7331
	local function r(a: number, b: number): number
		semente = (semente * 1103515245 + 12345) % 2147483648
		return a + (b - a) * semente / 2147483648
	end
	local function andar(k: number): number return k * A + 0.5 end -- altura do piso

	-- parede ao longo de X ou Z, com vãos { de, até, y0, y1 } em ordem
	local function parede(emX: boolean, a0: number, a1: number, fixo: number, y0: number, h: number, vaos: { { number } }, c: Color3, esp: number)
		local function P(a: number, y: number, da: number, dy: number)
			if emX then S(a, y, fixo, da, dy, esp, c, M.Plaster) else S(fixo, y, a, esp, dy, da, c, M.Plaster) end
		end
		local a = a0
		for _, v in vaos do
			P(a, y0, v[1] - a, h); P(v[1], y0, v[2] - v[1], v[3]); P(v[1], y0 + v[4], v[2] - v[1], h - v[4])
			a = v[2]
		end
		P(a, y0, a1 - a, h)
	end
	-- parede desabada: pedaços de altura sorteada, com o tijolo à mostra em cima
	local function rasgada(emX: boolean, a0: number, a1: number, fixo: number, y0: number, alto: number, baixo: number, c: Color3, esp: number)
		local n = math.max(1, math.floor((a1 - a0) / 2.6))
		local w = (a1 - a0) / n
		for k = 0, n - 1 do
			local h = alto + (baixo - alto) * math.min(1, (k + 1) / n * 1.4) + r(-1.4, 1.4)
			h = math.max(0.8, h)
			if emX then
				S(a0 + k * w, y0, fixo, w, h, esp, c, M.Plaster); V(a0 + k * w + 0.1, y0 + h, fixo + 0.1, w * r(0.4, 0.9), r(0.3, 0.9), esp - 0.2, hex("#8a4a34"), M.Brick)
			else
				S(fixo, y0, a0 + k * w, esp, h, w, c, M.Plaster); V(fixo + 0.1, y0 + h, a0 + k * w + 0.1, esp - 0.2, r(0.3, 0.9), w * r(0.4, 0.9), hex("#8a4a34"), M.Brick)
			end
		end
	end
	-- caixilho e vidro (inteiro, meio quebrado ou tapado com tábuas) num vão da parede de fora
	local function janela(emX: boolean, a0: number, a1: number, fixo: number, y0: number, y1: number)
		local function P(a: number, y: number, da: number, dy: number, esp: number, c: Color3, mat: Enum.Material)
			if emX then V(a, y, fixo + 0.5 - esp / 2, da, dy, esp, c, mat) else V(fixo + 0.5 - esp / 2, y, a, esp, dy, da, c, mat) end
		end
		P(a0, y0, a1 - a0, 0.25, 1.3, CONC_ESC, M.Concrete); P(a0, y1 - 0.2, a1 - a0, 0.2, 0.4, CROMO, M.Metal); P((a0 + a1) / 2 - 0.1, y0, 0.2, y1 - y0, 0.36, CROMO, M.Metal)
		local q, meio = r(0, 1), (a1 - a0) / 2
		if q < 0.45 then P(a0, y0 + 0.25, a1 - a0, y1 - y0 - 0.4, 0.1, VIDRO, M.Glass)
		elseif q < 0.75 then P(a0, y0 + 0.25, meio, y1 - y0 - 0.4, 0.1, VIDRO, M.Glass); for k = 0, 2 do P(a0 + meio + 0.2 + k, y0 + 0.25, 0.8, r(0.3, 1.5), 0.1, VIDRO, M.Glass) end
		elseif q < 0.9 then
			local _, B = Moveis.pincel(I, if emX then CFrame.new((a0 + a1) / 2, (y0 + y1) / 2, fixo + 0.5) else CFrame.new(fixo + 0.5, (y0 + y1) / 2, (a0 + a1) / 2) * CFrame.Angles(0, rad(90), 0))
			for k = -1, 1 do B(0, k * 1.3, -0.65, a1 - a0 + 1, 0.7, 0.2, MADEIRA, M.Wood, 0, 0, r(-7, 7)) end
		end
	end
	-- placa de sala em cima da porta, no corredor
	local function letreiro(txt: string, x: number, y: number, frente: boolean)
		local w = Letras.largura(txt) * 0.13 + 0.9
		if frente then
			V(x - w / 2, y, C0 + 0.02, w, 1.2, 0.14, AZUL, M.Metal); Letras.escrever(mod.visual, txt, x, y + 0.6, C0 + 0.16, 0.13, 0.04, 1, BRANCO)
		else
			V(x - w / 2, y, C1 - 0.16, w, 1.2, 0.14, AZUL, M.Metal); Letras.escrever(mod.visual, txt, x, y + 0.6, C1 - 0.2, 0.13, 0.04, -1, BRANCO)
		end
	end
	local function carro(tipo: string, estado: string, cor: Color3, x: number, y: number, z: number, eixoX: boolean, sentido: number)
		local rc = function(a: number?, b: number?): number return r(a or 0, b or 1) end
		local m = CarroModelo.montar(tipo, cor, estado, rc)
		table.insert(mod.vagas, CarroModelo.colocar(mod.solido, mod.visual, m, x, y, z, eixoX, sentido, tipo, estado, cor))
		return m
	end

	-- ===================== móveis só do hospital =====================
	local function longarina(q: CFrame, cor: Color3) -- cadeiras de espera, 4 lugares
		local B, P = Moveis.pincel(I, q)
		P(0, 1, 0, 8, 0.2, 0.3, FERRO, M.Metal); for _, x in { -3, 3 } do P(x, 0.5, 0, 0.2, 1, 0.2, FERRO, M.Metal); P(x, 0.1, 0, 0.3, 0.2, 2, FERRO, M.Metal) end
		B(0, 1.6, 0.1, 8, 0.16, 1.6, cor, M.Plastic); for k = 0, 3 do P(-3 + k * 2, 2.7, -0.7, 1.7, 1.7, 0.14, cor, M.Plastic, -12, 0, 0); P(-2 + k * 2, 1.72, 0.1, 0.1, 0.12, 1.5, PRETO) end
	end
	local function cadeiraRodas(q: CFrame)
		local _, P = Moveis.pincel(I, q)
		for _, l in { -1, 1 } do Moveis.cilindro(P, l * 1.05, 1.2, -0.3, 1.2, 0.14, "x", PRETO); Moveis.cilindro(P, l * 1.07, 1.2, -0.3, 1.02, 0.16, "x", CROMO, M.Metal); Moveis.cilindro(P, l * 0.8, 0.35, 1.3, 0.35, 0.14, "x", PRETO); P(l * 0.85, 2.7, -0.2, 0.2, 0.16, 1.6, PRETO); P(l * 0.8, 2.6, -1.2, 0.12, 3, 0.12, CROMO, M.Metal, -8, 0, 0); P(l * 0.85, 0.6, 1.8, 0.7, 0.1, 0.8, FERRO, M.Metal, 14, 0, 0) end
		P(0, 1.7, 0, 1.7, 0.16, 1.7, AZUL, M.Fabric); P(0, 2.9, -1, 1.7, 1.9, 0.12, AZUL, M.Fabric, -8, 0, 0)
	end
	local function corpo(q: CFrame, lista: Moveis.Lista?) -- saco preto fechado
		local _, P = Moveis.pincel(lista or I, q)
		P(0, 0.4, 0, 2, 0.8, 4.6, PLASTICO, M.Fabric); P(0, 0.42, -2.7, 1.4, 0.66, 1.1, PLASTICO, M.Fabric, 10, 0, 0); P(0, 0.36, 2.7, 1.5, 0.6, 1.2, PLASTICO, M.Fabric, -10, 0, 0); P(0.1, 0.82, 0, 0.1, 0.04, 5.4, CROMO, M.Metal); P(0.6, 0.83, 2, 0.6, 0.04, 0.4, BRANCO, nil, 0, 12, 0)
	end
	local function balcao(q: CFrame, w: number)
		local B, P = Moveis.pincel(I, q)
		B(0, 1.7, 0, w, 3, 1.8, BRANCO, M.Plastic); B(0, 3.3, 0.1, w + 0.4, 0.2, 2.3, FAIXA, M.Plastic); P(0, 0.3, 0.95, w, 0.5, 0.06, CONC_ESC); P(0, 2.3, 0.95, w, 0.4, 0.06, FAIXA, M.Plastic)
	end
	local function computador(q: CFrame, tombado: boolean) -- em cima de mesa
		local _, P = Moveis.pincel(I, q)
		if tombado then P(0, 0.6, 0, 1.7, 1.2, 0.2, PRETO, M.Plastic, -82, 14, 0) else P(0, 0.1, 0, 0.8, 0.1, 0.6, PRETO); P(0, 0.4, -0.1, 0.16, 0.6, 0.16, PRETO); P(0, 1.2, 0, 1.8, 1.2, 0.16, PRETO, M.Plastic, -5, 0, 0); P(0, 1.2, 0.1, 1.6, 1, 0.04, hex("#20303a"), M.Glass, -5, 0, 0) end
		P(0, 0.06, 0.8, 1.6, 0.1, 0.5, BRANCO, M.Plastic, 0, 7, 0)
	end
	local function entulho(x: number, y: number, z: number, raio: number, n: number)
		local B, P = Moveis.pincel(I, CFrame.new(x, y, z))
		for k = 1, n do
			local a, d = r(0, 6.28), r(0, raio)
			local f = if k % 3 == 0 then B else P
			f(math.cos(a) * d, r(0.2, 0.9), math.sin(a) * d, r(1, 3.6), r(0.5, 1.5), r(1, 3), if r(0, 1) < 0.6 then CONCRETO else (if r(0, 1) < 0.5 then hex("#8a4a34") else PAREDE), M.Concrete, r(-24, 24), r(0, 180), r(-24, 24))
		end
		for _ = 1, 3 do P(r(-raio, raio), 1.4, r(-raio, raio), 0.12, r(2, 4), 0.12, hex("#6e4a32"), M.CorrodedMetal, r(-50, 50), 0, r(-50, 50)) end -- vergalhão
	end
	local function sujeira(x0: number, x1: number, y: number, z0: number, z1: number, n: number)
		local _, P = Moveis.pincel(I, CFrame.new(0, y, 0))
		for _ = 1, n do local q = r(0, 1); P(r(x0, x1), 0.03 + r(0, 0.02), r(z0, z1), r(0.6, 2), 0.04, r(0.5, 1.6), if q < 0.4 then SANGUE elseif q < 0.8 then BRANCO else CONC_ESC, nil, 0, r(0, 180), 0) end
	end
	local tipos = { "bandagem", "remedio", "bandagem", "antibiotico", "kit", "remedio" }
	local vez = 0
	local function armarioRemedio(q: CFrame, comSoro: boolean)
		Moveis.armarioRemedio(I, q, AB)
		for k, cf in Moveis.vagasRemedio(q) do
			vez += 1
			local id = if comSoro and k == 6 then "soro" else tipos[k]
			table.insert(mod.remedios, { cf = cf, id = id, nasce = id ~= "soro" or vez % 4 == 0 }) -- hospital: prateleira cheia
		end
	end
	-- régua de gases na cabeceira: oxigênio, vácuo, tomadas, prancheta e campainha (q na parede)
	local function regua(q: CFrame, k: number)
		local _, P = Moveis.pincel(I, q)
		P(0, 2.9, 0.1, 5.2, 0.7, 0.2, BRANCO, M.Metal); P(0, 3.28, 0.12, 5.2, 0.08, 0.26, FERRO_CL, M.Metal)
		for i, c in { hex("#2f7a4a"), AMARELO, AZUL } do Moveis.cilindro(P, -2.2 + i * 0.7, 2.9, 0.28, 0.16, 0.2, "z", c, M.Metal) end; for i = 0, 1 do P(1 + i * 0.6, 2.9, 0.22, 0.4, 0.3, 0.06, PRETO) end
		Moveis.cilindro(P, -2.2, 2.7, 0.5, 0.2, 0.9, "y", VIDRO, M.Glass); P(-2.2, 2.3, 0.62, 0.1, 1.4, 0.1, hex("#4fd07a"), nil, 14, 0, 0)
		if k % 2 == 0 then P(2.3, 2.1, 0.12, 0.8, 1.1, 0.08, MADEIRA, M.Wood); P(2.3, 2.05, 0.18, 0.66, 0.9, 0.03, BRANCO) end
	end
	-- trilho no teto com a cortina meio puxada, entre um leito e outro
	local function cortina(q: CFrame, k: number)
		local _, P = Moveis.pincel(I, q)
		P(0, 8.2, 4.4, 0.12, 0.12, 8.6, CROMO, M.Metal); for _, z in { 0.5, 8.4 } do P(0, 9.6, z, 0.1, 2.8, 0.1, CROMO, M.Metal) end
		local n = 3 + k % 3
		for i = 0, n - 1 do P(if i % 2 == 0 then 0.1 else -0.1, 5, 0.7 + i * 0.95, 0.1, 6.2, 1, if i % 2 == 0 then AGUA else AGUA:Lerp(PRETO, 0.08), M.Fabric, 0, if i % 2 == 0 then 12 else -12, 0) end
	end
	-- acabamento de uma sala: piso de cor com rejunte, rodapé, faixa na parede e luz no teto. `lados`: paredes sem vão
	local function sala(x0: number, x1: number, z0: number, z1: number, y: number, cor: Color3, lados: { number })
		V(x0, y, z0, x1 - x0, 0.02, z1 - z0, PISO:Lerp(cor, 0.35), M.Marble)
		for x = x0 + 4, x1 - 1, 4 do V(x, y + 0.02, z0, 0.06, 0.01, z1 - z0, CONC_ESC) end; for z = z0 + 4, z1 - 1, 4 do V(x0, y + 0.02, z, x1 - x0, 0.01, 0.06, CONC_ESC) end
		for _, x in lados do local e = if x == x0 then 0 else -0.1; V(x + e, y, z0, 0.1, 0.5, z1 - z0, CONC_ESC, M.Plastic); V(x + e, y + 3.5, z0, 0.1, 0.5, z1 - z0, cor, M.Plastic) end
		for i = 0, 1 do local x = x0 + (x1 - x0) * (0.28 + i * 0.44); Moveis.luminaria(I, onde(x, y + A - 0.8, (z0 + z1) / 2, 0), math.floor(x + y) % 2 == 0) end
	end
	-- máquina de lanche com a porta de vidro que abre
	local function maquinaLanche(q: CFrame)
		local B, P = Moveis.pincel(I, q)
		B(0, 3.4, -0.9, 3.4, 6.8, 0.2, VERMELHO, M.Metal); for _, x in { -1.6, 1.6 } do B(x, 3.4, 0, 0.2, 6.8, 1.9, VERMELHO, M.Metal) end; for _, y in { 0.7, 6.6 } do B(0, y, 0, 3.2, if y < 1 then 1.4 else 0.4, 1.9, VERMELHO, M.Metal) end
		for j = 0, 3 do P(0, 1.6 + j * 1.2, 0, 3, 0.08, 1.7, FERRO, M.Metal); for k = 0, 4 do if (j * 3 + k * 2) % 5 < 3 then P(-1.2 + k * 0.6, 1.95 + j * 1.2, -0.3, 0.42, 0.6, 0.8, ({ AMARELO, AZUL, hex("#2f7a4a"), hex("#c96a2a") })[(j + k) % 4 + 1]) end end end
		local f, _, F = Moveis.folha(q * CFrame.new(-1.6, 3.9, 1.02), CFrame.Angles(0, rad(-112), 0))
		F(1.6, 0, 0, 2.9, 4.8, 0.06, VIDRO, M.Glass); for _, y in { -2.45, 2.45 } do F(1.6, y, 0, 3.2, 0.24, 0.14, FERRO, M.Metal) end; for _, x in { 0.12, 3.08 } do F(x, 0, 0, 0.24, 5.1, 0.14, FERRO, M.Metal) end; F(2.9, -0.4, 0.14, 0.12, 0.7, 0.14, CROMO, M.Metal)
		Moveis.guarda(AB, q, "Máquina de lanche", "cozinha", "vidro", Vector3.new(0, 3.6, 1.2), 0.7, { f }, { Vector3.new(-0.6, 1.66, 0.4), Vector3.new(0.6, 2.86, 0.4) })
	end
	local function gavetaRemedio(q: CFrame) Moveis.gaveteiro(I, q, AB, "Gaveteiro de remédios", "farmacia", 2.2, 4.8, 1.8, 5, BRANCO, M.Metal) end
	local function arquivo(q: CFrame) Moveis.gaveteiro(I, q, AB, "Arquivo", "arquivo", 2.2, 5, 1.9, 4, FERRO_CL, M.Metal) end
	local function caixa(q: CFrame) Moveis.papelao(I, q, AB, 2.6, 1.8, 2, "caixa_hosp", VERMELHO) end
	local function leitos(y: number, xs: { number }, monitor: boolean) -- fila encostada na parede da frente
		for k, x in xs do
			Moveis.camaHospital(I, onde(x, y, Z0 + 5.1, 0), k % 3 == 2)
			Moveis.criado(I, onde(x + 3.4, y, Z0 + 2.1, 0), monitor or k % 2 == 0, AB, "leito")
			regua(onde(x, y, Z0 + 1, 0), k)
			if k < #xs or monitor then cortina(onde(x - 3.6, y, Z0 + 1, 0), k + math.floor(y)) end
			if monitor or k % 2 == 1 then Moveis.soro(I, onde(x - 2.8, y, Z0 + 4, 0)) end
		end
	end

	-- ===================== terreno =====================
	do
		local L = HospitalModelo.LARGURA / 2
		V(-L, 0, 0, 2 * L, 0.1, HospitalModelo.FUNDO, hex("#7d7866"), M.Ground)
		V(-L + 2, 0, 0, 2 * L - 4, 0.14, Z0, hex("#4a4743"), M.Asphalt); V(-L, 0, Z0 - 4, 2 * L, 0.18, 4, hex("#9a948a"), M.Concrete)
		-- muro baixo com grade, duas entradas (ambulância à esquerda, carros à direita)
		for _, t in { { -65, -46 }, { -30, 24 }, { 42, 65 } } do
			S(t[1], 0, 0.4, t[2] - t[1], 2.2, 0.9, PAREDE, M.Plaster); V(t[1], 2.2, 0.3, t[2] - t[1], 0.3, 1.1, FAIXA, M.Concrete)
			for x = t[1] + 1, t[2] - 1, 2 do V(x, 2.5, 0.75, 0.2, 2.6, 0.2, FERRO_CL, M.Metal) end; V(t[1], 5, 0.7, t[2] - t[1], 0.25, 0.3, FERRO_CL, M.Metal)
		end
		for _, x in { -L, L - 0.9 } do S(x, 0, 1.3, 0.9, 6, HospitalModelo.FUNDO - 1.3, PAREDE, M.Plaster) end; S(-L, 0, HospitalModelo.FUNDO - 0.9, 2 * L, 6, 0.9, PAREDE, M.Plaster)
		-- vagas pintadas e seta da emergência
		for k = 0, 4 do V(43 + k * 5, 0.15, 14, 0.3, 0.02, 11, BRANCO) end
		for k = 0, 3 do V(-39 - k * 0.8, 0.15, 7 - k * 0.9, 1.6 + k * 1.6, 0.02, 0.9, AMARELO) end; V(-39, 0.15, 7.6, 1.6, 0.02, 8, AMARELO)
		-- totem na calçada
		for _, x in { -27, -19.6 } do S(x, 0, 2.4, 0.6, 15, 0.6, FERRO_CL, M.Metal) end; V(-28, 8, 2.3, 10, 8, 0.8, VERMELHO, M.Metal)
		Letras.escrever(mod.visual, "HOSPITAL", -23, 11.4, 2.28, 0.27, 0.08, -1, BRANCO); Letras.escrever(mod.visual, "24 H", -23, 9.6, 2.28, 0.2, 0.08, -1, BRANCO); V(-23.4, 12.4, 2.2, 0.9, 3, 0.1, BRANCO); V(-24.45, 13.45, 2.2, 3, 0.9, 0.1, BRANCO)
	end
	-- ambulâncias (a kombi do jogo, com sirene e cruz no teto), carros e a triagem
	for _, a in { { -38, 21, -1, "aberto" }, { -52, 13, 1, "largado" } } :: { { any } } do
		local m = carro("kombi", a[4], hex("#e6e2d6"), a[1], 0.14, a[2], false, a[3])
		local topo = 0
		for _, b in m.solido do topo = math.max(topo, b.o.Y + b.s.Y) end
		for _, b in m.visual do topo = math.max(topo, b.o.Y + b.s.Y) end
		local _, P = Moveis.pincel(I, CFrame.new(a[1], topo + 0.14, a[2]))
		P(0, 0.06, 0, 3, 0.1, 0.9, VERMELHO); P(0, 0.07, 0, 0.9, 0.1, 3, VERMELHO); P(0, 0.3, a[3] * 3, 3.6, 0.5, 0.7, FERRO, M.Metal); P(-1.1, 0.42, a[3] * 3, 1.3, 0.6, 0.8, VERMELHO, M.Glass); P(1.1, 0.42, a[3] * 3, 1.3, 0.6, 0.8, AZUL, M.Glass)
	end
	carro("seda", "queimado", hex("#5b6876"), 50.5, 0.14, 19.5, false, 1); carro("hatch", "largado", hex("#a83228"), 60.4, 0.14, 19.5, false, 1)
	Moveis.barracaSaude(I, onde(25, 0.12, 18.4, 180), r)
	do
		Moveis.texto(I, onde(25, 0, 8.05, 180), "TRIAGEM", 0, 6.1, 0, 0.16, BRANCO)
		for k = 0, 5 do corpo(onde(-20 + k * 2.9, 0.16, 11 + (k % 2) * 0.6, r(-8, 8))) end -- fila de corpos no pátio
		for k = 0, 1 do Moveis.maca(I, onde(-8 + k * 13, 0.16, 22, 80 - k * 150), k + 2) end; cadeiraRodas(onde(9, 0.16, 18, 40)); cadeiraRodas(onde(-11, 1.3, 25, 20) * CFrame.Angles(0, 0, rad(90)))
		for _, p in { { -24, 26 }, { -20.6, 27 } } do Moveis.tambor(I, onde(p[1], 0.18, p[2], 30), AMARELO) end
		-- gerador com o cabo que entra no prédio
		local B, P = Moveis.pincel(I, onde(38.4, 0.18, 28.6, 0))
		B(0, 1.7, 0, 5, 2.8, 2.6, AMARELO, M.Metal); P(0, 0.3, 0, 5.4, 0.4, 3, PRETO, M.Metal); for k = 0, 5 do P(-1.8 + k * 0.4, 1.8, -1.34, 0.2, 1.8, 0.08, PRETO) end; P(1.5, 2.2, -1.34, 1.2, 1, 0.08, FERRO, M.Metal); Moveis.cilindro(P, 1.8, 3.7, 0.6, 0.2, 1.4, "y", FERRO, M.CorrodedMetal); P(-4, 0.1, 1.4, 5, 0.14, 0.14, PRETO, nil, 0, 14, 0); P(-8, 0.1, 2.4, 4, 0.14, 0.14, PRETO, nil, 0, -8, 0)
		-- barreira de quarentena entre o muro e a marquise
		for k = 0, 3 do
			local q = onde(-14 + k * 7.4, 0.14, 5 + (k % 2) * 0.8, r(-8, 8))
			local B2, P2 = Moveis.pincel(I, q)
			if k == 2 then P2(0, 0.3, 0, 6, 0.3, 3.4, AMARELO, M.Metal, 0, 14, 0) else B2(0, 2.4, 0, 6, 1.1, 0.24, BRANCO, M.Metal); for j = 0, 4 do P2(-2.4 + j * 1.2, 2.4, -0.14, 0.6, 1.1, 0.06, VERMELHO, nil, 0, 0, 20) end; for _, x in { -2.6, 2.6 } do P2(x, 1.4, 0, 0.2, 2.9, 0.2, FERRO, M.Metal, 14, 0, 0); P2(x, 1.4, 0, 0.2, 2.9, 0.2, FERRO, M.Metal, -14, 0, 0) end end
		end
		sujeira(-30, 40, 0.18, 4, 28, 26)
		caixa(onde(12.4, 0.16, 20.4, 24)); caixa(onde(12.8, 0.16, 16.6, -10)); caixa(onde(-31, 0.18, 29, 6)); em(mod.curas, 25, 0.3, 19); em(mod.curas, 24, 0.3, 13); em(mod.suprimentos, -14, 0.2, 16); ninho(8, 0.2, 14, false)
	end

	-- ===================== casca do prédio =====================
	local JAN = { -51, -41, -31, -21, 15, 25, 35, 45 } -- onde começa cada janela de 7
	S(-X - 0.5, 0, Z0 - 0.5, 2 * X + 1, 0.5, Z1 - Z0 + 1, PISO, M.Concrete)
	for k = 0, 2 do
		local y, h = andar(k), A - 0.5
		local vf: { { number } }, vt: { { number } } = {}, {}
		for n, x in JAN do
			if k == 2 and x >= 35 then continue end -- ala desabada
			if n == 5 then -- meio da fachada
				if k == 0 then table.insert(vf, { -13, 13, 0, 9.4 }) else for _, xc in { -12, 2 } do table.insert(vf, { xc, xc + 10, 3, 9 }); janela(true, xc, xc + 10, Z0, y + 3, y + 9) end end
			end
			if k == 0 and x == -41 then table.insert(vf, { x, x + 7, 0, 9 }) else table.insert(vf, { x, x + 7, 3.4, 8.6 }); janela(true, x, x + 7, Z0, y + 3.4, y + 8.6) end
			table.insert(vt, { x, x + 7, 3.4, 8.6 }); janela(true, x, x + 7, Z1 - 1, y + 3.4, y + 8.6)
		end
		local fim = if k == 2 then 33 else X
		parede(true, -X, fim, Z0, y, h, vf, PAREDE, 1); parede(true, -X, fim, Z1 - 1, y, h, vt, PAREDE, 1)
		if k == 2 then rasgada(true, 33, X, Z0, y, 10, 1.5, PAREDE, 1); rasgada(true, 33, X, Z1 - 1, y, 11, 3, PAREDE, 1); rasgada(false, Z0 + 1, Z1 - 1, X - 1, y, 2, 4.5, PAREDE, 1) end
		for _, l in { -X, X - 1 } do
			if k == 2 and l > 0 then continue end
			parede(false, Z0 + 1, Z1 - 1, l, y, h, { { 53, 59, if k == 0 then 0 else 3.4, 8.6 } }, PAREDE, 1)
			if k > 0 then janela(false, 53, 59, l, y + 3.4, y + 8.6) else Portas.porta(AB, onde(l + 0.5, y, 58.95, 90), 5.9, 8.55, "corta_fogo", VERMELHO, { dupla = true, nome = "Saída de emergência" }) end
		end
		-- faixa verde-água na fachada e nos lados
		if k > 0 then V(-X - 0.1, k * A - 0.6, Z0 - 0.12, X + fim + 0.1, 1.6, 0.14, FAIXA, M.Plaster); V(-X - 0.12, k * A - 0.6, Z0, 0.14, 1.6, Z1 - Z0, FAIXA, M.Plaster); V(X - 0.02, k * A - 0.6, Z0, 0.14, 1.6, Z1 - Z0, FAIXA, M.Plaster) end
	end
	-- lajes, com o buraco da escada (x -13..-1, z 63..79) e o do elevador (x 3..12, z 63..71)
	for k = 1, 3 do
		local y = k * A
		local dir = if k == 3 then 30 else X
		local e, c = if k == 3 then 0.8 else 0.5, if k == 3 then CONC_ESC else PISO
		local y0 = y + 0.5 - e
		S(-X, y0, Z0, X - 13, e, Z1 - Z0, c, M.Concrete); S(-1, y0, Z0, 4, e, Z1 - Z0, c, M.Concrete); S(12, y0, Z0, dir - 12, e, Z1 - Z0, c, M.Concrete)
		S(-13, y0, Z0, 12, e, 31, c, M.Concrete); S(-13, y0, 79, 12, e, 1, c, M.Concrete); S(3, y0, Z0, 9, e, 31, c, M.Concrete); S(3, y0, 71, 9, e, Z1 - 71, c, M.Concrete)
	end
	-- paredes de dentro: corredor com uma porta por sala, laterais do saguão e do núcleo
	local PORTAS = { -46.5, -26, 21, 41.5 }
	for k = 0, 2 do
		local y, h = andar(k), A - 0.5
		for _, z in { C0 - 0.6, C1 } do
			local frente = z < C1
			parede(true, -X + 1, -14, z, y, h, { { -46.5, -41.5, 0, 8.4 }, { -26, -21, 0, 8.4 } }, INTERNA, 0.6)
			if k < 2 then parede(true, 14, X - 1, z, y, h, { { 21, 26, 0, 8.4 }, { 41.5, 46.5, 0, 8.4 } }, INTERNA, 0.6) else parede(true, 14, 30, z, y, h, { { 21, 26, 0, 8.4 } }, INTERNA, 0.6); rasgada(true, 30, 41, z, y, 9, 1, INTERNA, 0.6) end
			for n, x in PORTAS do
				if k == 2 and n == 4 then continue end
				for _, d in { -0.19, 4.94 } do V(x + d, y, z - 0.1, 0.25, 8.5, 0.8, FERRO_CL, M.Metal) end; V(x - 0.25, y + 8.34, z - 0.1, 5.5, 0.25, 0.8, FERRO_CL, M.Metal)
				Portas.porta(AB, onde(x + 0.07, y, z + 0.3, 0), 4.86, 8.3, "hospital", AGUA, { dupla = true, aberta = (n + k + (if frente then 0 else 2)) % 4 == 1 })
			end
			-- rodapé e faixa de proteção do corredor
			for _, t in { { -54, -46.5 }, { -41.5, -26 }, { -21, -14 }, { 14, 21 }, { 26, 41.5 }, { 46.5, 54 } } do if k < 2 or t[2] < 22 then V(t[1], y + 2.6, if frente then C0 else C1 - 0.12, t[2] - t[1], 0.7, 0.12, FAIXA, M.Plastic) end end
		end
		for _, x in { -14, 13.4 } do parede(false, Z0 + 1, C0, x, y, h, if k == 0 and x < 0 then { { 43, 48, 0, 8.4 } } else {}, INTERNA, 0.6); parede(false, C1, Z1 - 1, x, y, h, {}, INTERNA, 0.6) end
		if k == 0 then Portas.porta(AB, onde(-13.7, y, 47.95, 90), 4.9, 8.35, "hospital", AGUA, { dupla = true, aberta = true }) end
		-- frente do poço do elevador: a porta de aço corre para dentro da parede
		Portas.correr(AB, onde(4.65, y, 63.3, 0), 5.7, 8.15, "aco", CROMO, { nome = "Elevador", aberta = k == 0 })
		parede(true, -1, 13.4, 63, y, h, { { 4.6, 10.4, 0, 8.2 } }, CONCRETO, 0.6); parede(false, 63, 79, -1, y, h, {}, CONCRETO, 0.6)
		S(2.4, y, 63.6, 0.6, h, 7.4, CONCRETO, M.Concrete); S(12, y, 63.6, 0.6, h, 7.4, CONCRETO, M.Concrete); S(2.4, y, 71, 10.2, h, 0.6, CONCRETO, M.Concrete)
		V(4.2, y, 62.9, 0.4, 8.2, 0.2, CROMO, M.Metal); V(10.4, y, 62.9, 0.4, 8.2, 0.2, CROMO, M.Metal); V(11.2, y + 3.4, 62.9, 0.6, 1.2, 0.12, FERRO, M.Metal); V(11.4, y + 4, 62.84, 0.2, 0.2, 0.1, AMARELO, M.Neon); V(4.6, y + 8.2, 62.86, 5.8, 1, 0.16, FERRO_CL, M.Metal); Letras.escrever(mod.visual, tostring(k + 1), 7.5, y + 8.7, 62.84, 0.14, 0.04, -1, VERMELHO)
		-- escada em dois lances
		for s = 0, 7 do
			S(-13, y + s * 0.75 - 0.25, 63 + s * 1.2, 5.75, 1, 1.2, CONCRETO, M.Concrete); V(-13, y + s * 0.75 + 0.75, 63 + s * 1.2, 5.75, 0.03, 0.24, AMARELO)
			S(-6.75, y + 6 + s * 0.75 - 0.25, 71.4 - s * 1.2, 5.75, 1, 1.2, CONCRETO, M.Concrete); V(-6.75, y + 6.75 + s * 0.75, 72.36 - s * 1.2, 5.75, 0.03, 0.24, AMARELO)
		end
		S(-13, y + 5.25, 72.6, 12, 0.75, 6.4, CONCRETO, M.Concrete)
		do -- corrimão inclinado nos dois lances
			local ang = math.deg(math.atan2(6, 9.6))
			local _, P = Moveis.pincel(I, CFrame.new(-7, y, 67.8))
			P(-0.2, 6, 0, 0.16, 0.2, 11.3, CROMO, M.Metal, -ang, 0, 0); P(0.2, 12, 0, 0.16, 0.2, 11.3, CROMO, M.Metal, ang, 0, 0); for s = 0, 3 do P(-0.2, 2.6 + s * 1.5, -4.2 + s * 2.6, 0.12, 2.8, 0.12, CROMO, M.Metal); P(0.2, 8.6 + s * 1.5, 4.2 - s * 2.6, 0.12, 2.8, 0.12, CROMO, M.Metal) end
		end
		V(-13.3, y + 7.6, 78.8, 4, 1.4, 0.16, hex("#2f7a4a"), M.Metal); Letras.escrever(mod.visual, if k < 2 then "SAIDA" else "TELHADO", -11.3, y + 8.3, 78.78, if k < 2 then 0.16 else 0.11, 0.04, -1, BRANCO)
		-- corredor: luzes, macas, cadeiras de roda, sangue arrastado
		for _, x in { -44, -24, 0, 24, 44 } do if k < 2 or x < 28 then Moveis.luminaria(I, onde(x, (k + 1) * A - 0.3, 56, 0), (x + k * 20) % 3 ~= 0) end end
		for _, x in { -30, 24 } do if k < 2 or x < 0 then em(mod.luzes, x, y + 9, 56) end end
		em(mod.luzes, 0, y + 9, 46)
		sujeira(-52, if k == 2 then 28 else 52, y, C0 + 0.5, C1 - 0.5, 20)
		for _, p in { { -35, 58.2 }, { 33, 53.8 } } do if k < 2 or p[1] < 0 then Moveis.maca(I, onde(p[1] + k * (if p[1] < 0 then 1 else 3), y, p[2], 90 + r(-6, 6)), k + 1) end end
		Moveis.caixaSocorros(I, onde(-18.4, y, C0, 0), AB); if k < 2 then Moveis.caixaSocorros(I, onde(18.6, y, C0, 0), AB) end
		if k == 0 then -- linhas pintadas no chão: vermelha para o pronto-socorro, verde farmácia, azul laboratório
			V(-44, y + 0.01, 55, 44, 0.015, 0.3, VERMELHO); V(0, y + 0.01, 55, 23.5, 0.015, 0.3, hex("#2f7a4a")); V(0, y + 0.01, 55.6, 44, 0.015, 0.3, AZUL); V(-0.9, y + 0.01, 36, 0.3, 0.015, 19.3, VERMELHO); V(-0.3, y + 0.01, 36, 0.3, 0.015, 19.3, hex("#2f7a4a")); V(0.3, y + 0.01, 36, 0.3, 0.015, 19.9, AZUL)
			V(-44, y + 0.01, 52, 0.3, 0.015, 3.3, VERMELHO); V(23.3, y + 0.01, 52, 0.3, 0.015, 3.3, hex("#2f7a4a")); V(43.8, y + 0.01, 52, 0.3, 0.015, 3.9, AZUL)
		end
		Moveis.extintor(I, onde(-16, y, C0, 0)); if k < 2 then Moveis.extintor(I, onde(16.5, y, C1, 180)) end
	end
	-- escada de mão no poço até o 1º andar; a cabine parou no 2º (dá para entrar)
	table.insert(mod.escadas, { o = Vector3.new(4.7, 0.5, 63.6), s = Vector3.new(2, 12, 2), c = FERRO, mat = M.Metal })
	do
		local y = andar(2)
		S(3.2, y - 0.5, 63.7, 8.6, 0.5, 7, FERRO, M.Metal); V(3.2, y + 9, 63.7, 8.6, 0.3, 7, FERRO, M.Metal); V(3.1, y, 63.8, 0.14, 9, 6.8, CROMO, M.Metal); V(11.8, y, 63.8, 0.14, 9, 6.8, CROMO, M.Metal); V(3.2, y, 70.7, 8.6, 9, 0.14, CROMO, M.Metal); V(3.4, y + 3.4, 70.5, 8.2, 0.2, 0.2, FERRO, M.Metal); V(5.5, y + 8.9, 65.6, 4, 0.1, 3, hex("#fff2cf"), M.Neon)
		for _, x in { 5, 10 } do V(x, y + 9.3, 67, 0.12, 5, 0.12, FERRO, M.Metal) end
		corpo(onde(5, y, 68, 12)); em(mod.curas, 9, y, 67); em(mod.luzes, 7.5, y + 7, 67)
	end

	-- ===================== fachada =====================
	do
		-- marquise, letreiro, porta de vidro de correr
		S(-16, 10.4, 19, 32, 1, Z0 - 19, FAIXA, M.Concrete); V(-16.2, 10.2, 18.8, 32.4, 1.4, 0.3, BRANCO, M.Metal); for _, x in { -14.5, 13.3 } do for _, z in { 20, 28 } do S(x, 0, z, 1.2, 10.4, 1.2, PAREDE, M.Plaster); V(x - 0.06, 1, z - 0.06, 1.32, 1, 1.32, AMARELO) end end
		Letras.escrever(mod.visual, "ENTRADA", 0, 10.9, 18.78, 0.2, 0.08, -1, AZUL)
		for _, x in { -13, -7, 5.6, 12.4 } do V(x, 0.5, Z0 + 0.3, 0.4, 9.4, 0.4, CROMO, M.Metal) end; V(-13, 7.6, Z0 + 0.3, 26, 0.4, 0.4, CROMO, M.Metal); V(-12.6, 0.6, Z0 + 0.45, 5.6, 7, 0.1, VIDRO, M.Glass); V(6, 0.6, Z0 + 0.45, 6.4, 2.2, 0.1, VIDRO, M.Glass); V(-12.8, 8, Z0 + 0.45, 25.4, 1.9, 0.1, VIDRO, M.Glass)
		Portas.correr(AB, onde(-6.55, 0.5, Z0 + 0.8, 0), 12.1, 7.05, "vidro", CROMO, { nome = "Porta de vidro", aberta = true })
		Portas.porta(AB, onde(-40.95, 0.5, Z0 + 0.5, 0), 6.9, 8.95, "hospital", VERMELHO, { dupla = true, nome = "Emergência", aberta = true })
		V(-24, 2 * A + 1.6, Z0 - 0.35, 48, 6.6, 0.3, FAIXA:Lerp(PRETO, 0.35), M.Metal); Letras.escrever(mod.visual, "HOSPITAL", 3, 2 * A + 4.95, Z0 - 0.42, 0.86, 0.16, -1, BRANCO)
		V(-22.6, 2 * A + 4.2, Z0 - 0.5, 4.6, 1.5, 0.2, VERMELHO); V(-21.05, 2 * A + 2.65, Z0 - 0.5, 1.5, 4.6, 0.2, VERMELHO)
		-- entrada da emergência
		S(-43, 10, 24, 11, 0.7, Z0 - 24, VERMELHO, M.Metal); for _, x in { -42.6, -33.2 } do S(x, 0, 24.4, 0.6, 10, 0.6, FERRO_CL, M.Metal) end; V(-43, 10.7, 24, 11, 2, 0.3, VERMELHO, M.Metal); Letras.escrever(mod.visual, "EMERGENCIA", -37.5, 11.7, 23.96, 0.24, 0.08, -1, BRANCO)
		-- manchas, trepadeira, ar-condicionado nas janelas
		for k = 0, 9 do local x = r(-52, 26); V(x, r(4, 24), Z0 - 0.06, r(0.5, 1.6), r(2, 6), 0.05, PAREDE:Lerp(CONC_ESC, r(0.2, 0.5)), M.Plaster) end
		for _, p in { { -46, A + 2 }, { -26, 2 * A + 2 }, { 30, A + 2 } } do V(p[1] - 1.5, p[2], Z0 - 1.6, 3, 1.7, 1.5, BRANCO, M.Metal); for q = 0, 4 do V(p[1] - 1.3 + q * 0.55, p[2] + 0.2, Z0 - 1.64, 0.3, 1.3, 0.05, FERRO_CL) end end
		for _ = 1, 60 do local h = r(0, 1) * r(0, 1) * 15; V(X - 0.9 - r(0, 11) * (1 - h / 20), h, Z0 - 0.12 - r(0.02, 0.2), r(0.5, 1.5), r(0.4, 1.3), 0.12, hex("#5a6a3a"):Lerp(PRETO, r(0, 0.3)), M.Grass) end
		entulho(48, 0.2, 29, 5, 14); entulho(60, 0.1, 50, 3.4, 10) -- o que caiu da ala
		-- lixo hospitalar e caçamba atrás
		S(-40, 0, 81, 8, 4, 3.6, hex("#2f5a4a"), M.CorrodedMetal); V(-40.2, 4, 80.9, 8.4, 0.3, 1.8, hex("#24463a"), M.Metal)
	end

	-- ===================== térreo =====================
	do
		local y = andar(0)
		letreiro("PRONTO SOCORRO", -23.5, y + 8.9, true); letreiro("FARMACIA", 23.5, y + 8.9, true); letreiro("LABORATORIO", 44, y + 8.9, true)
		letreiro("RAIO X", -44, y + 8.9, false); letreiro("DEPOSITO", -23.5, y + 8.9, false); letreiro("NECROTERIO", 23.5, y + 8.9, false)
		sala(-54, -14, 33, 51.4, y, VERMELHO, { -54 }); sala(14, 33, 33, 51.4, y, hex("#2f7a4a"), { 14, 33 }); sala(33.6, 54, 33, 51.4, y, AZUL, { 33.6, 54 })
		sala(-54, -33, 60.6, 79, y, FERRO_CL, { -54, -33 }); sala(-32.4, -14, 60.6, 79, y, MADEIRA, { -32.4, -14 }); sala(14, 54, 60.6, 78, y, AGUA, { 14, 54 })
		-- saguão: recepção, cadeiras, painel de senha, cartazes
		balcao(onde(8, y, 45, -90), 10); computador(onde(8, y + 3.4, 47, -90), false); computador(onde(8, y + 3.4, 42.6, -100), true); Moveis.cadeira(I, onde(11, y, 46, -100), AZUL); Moveis.cadeira(I, onde(11, y, 41, 60), AZUL, true)
		longarina(onde(-12.6, y, 38, 90), AZUL); longarina(onde(-7, y, 41, 90), AZUL); longarina(onde(-4, y, 47.6, 24) * CFrame.new(0, 0.9, 0) * CFrame.Angles(rad(-90), 0, 0), AZUL)
		Moveis.mural(I, onde(13.4, y, 37.5, -90), r); cadeiraRodas(onde(0, y, 38, 200)); sujeira(-12, 12, y, 34, 51, 14)
		do
			local _, P = Moveis.pincel(I, onde(13.3, y, 46, -90)); P(0, 7, 0.1, 9, 2.4, 0.2, AZUL, M.Metal); Moveis.texto(I, onde(13.3, y, 46, -90), "RECEPCAO", 0, 7, 0.22, 0.2, BRANCO)
			for k = 0, 1 do local _, Q = Moveis.pincel(I, onde(-12 + k * 23.4, y, 51, 0)); Moveis.cilindro(Q, 0, 0.8, 0, 0.8, 1.6, "y", hex("#8a5a3a")); for j = 0, 5 do Q(0, 2.4, 0, 0.3, 2.4, 0.08, hex("#6a6a3a"), M.Grass, 28, j * 60, 0) end end -- vasos secos
		end
		em(mod.suprimentos, 10.8, y, 43.6); arquivo(onde(12.4, y, 49, -90))
		-- pronto-socorro: leitos com biombo, mesa de instrumentos, balcão da triagem
		leitos(y, { -50.6, -29, -19.4 }, true)
		for k = 0, 2 do local _, P = Moveis.pincel(I, onde(-24.2, y, 35 + k * 1.8, if k % 2 == 0 then 76 else 104)); P(0, 3.2, 0, 1.9, 5, 0.08, AGUA, M.Fabric); P(0.95, 2.9, 0, 0.1, 5.8, 0.1, CROMO, M.Metal) end
		Moveis.mesaInstrumentos(I, onde(-34, y, 47.4, 0)); Moveis.maca(I, onde(-38, y, 43, 14), 3); armarioRemedio(onde(-52.9, y, 47.4, 90), false); Moveis.mesa(I, onde(-18, y, 45.4, 90), 5, 2.4, BRANCO); computador(onde(-18, y + 2.95, 45.4, 90), true); Moveis.cadeira(I, onde(-20.8, y, 45, 80), AZUL); cadeiraRodas(onde(-30, y, 42.4, -130))
		Moveis.carrinhoRemedio(I, onde(-43.4, y, 34.4, 0), AB, VERMELHO); Moveis.carrinhoRemedio(I, onde(-29.4, y, 47.4, 200), AB, AZUL); Moveis.caixaSocorros(I, onde(-14, y, 40, -90), AB); caixa(onde(-37.4, y, 49.8, 176)); em(mod.curas, -18, y + 2.98, 46.8); em(mod.curas, -48, y, 43)
		sujeira(-53, -16, y, 34, 50, 22); em(mod.curas, -40, y, 47); em(mod.curas, -25, y, 42); ninho(-36, y, 46, true)
		-- farmácia: três armários que funcionam, balcão com grade
		S(33, y, Z0 + 1, 0.6, A - 0.5, C0 - Z0 - 1.6, INTERNA, M.Plaster)
		for k = 0, 2 do armarioRemedio(onde(17.6 + k * 6, y, Z0 + 2, 0), k == 1) end
		balcao(onde(19, y, 44, 0), 7); computador(onde(18, y + 3.4, 44, 190), false); Moveis.estante(I, onde(31.8, y, 47.6, -90), "caixas", r); sujeira(15, 32, y, 36, 50, 8)
		armarioRemedio(onde(31.9, y, 40.6, -90), true); for k = 0, 1 do gavetaRemedio(onde(15, y, 38.4 + k * 2.4, 90)) end; Moveis.geladeira(I, onde(15.4, y, 48.6, 90), AB, "amostras")
		caixa(onde(25, y, 41.4, 8)); caixa(onde(27.8, y, 42, -14)); Moveis.registradora(I, onde(21, y + 3.4, 44, 0), AB)
		do local _, P = Moveis.pincel(I, onde(23.6, y, 33, 0)); for _, p in { { 1, 3 }, { 3, 1 } } do P(0, 9.3, 0.1, p[1] * 0.75, p[2] * 0.75, 0.14, hex("#2f7a4a"), M.Neon) end end
		em(mod.curas, 28, y, 37.6); em(mod.curas, 19, y, 40); em(mod.curas, 17, y + 3.45, 44); em(mod.curas, 24, y, 48); em(mod.curas, 22, y, 38)
		-- laboratório: bancadas, microscópios, geladeira de amostras
		for _, q in { onde(44, y, 34.6, 0), onde(44, y, 43, 0) } do
			local B, P = Moveis.pincel(I, q)
			B(0, 1.5, 0, 14, 2.8, 2.4, BRANCO, M.Plastic); B(0, 3, 0, 14.4, 0.2, 2.7, FERRO, M.Metal); for k = 0, 5 do if k == 1 or k == 4 then Moveis.gavetas(AB, q * CFrame.new(-5.8 + k * 2.3, 0, 0), "Gavetas do laboratório", "amostras", "metal", 1.22, 2, 1.9, 0.8, { 2.3, 1.5, 0.7 }, AGUA, M.Plastic) else P(-5.8 + k * 2.3, 1.5, 1.23, 2, 2.4, 0.06, AGUA, M.Plastic); P(-5 + k * 2.3, 1.9, 1.3, 0.1, 0.6, 0.1, CROMO, M.Metal) end end
			P(-4.6, 3.2, 0, 1, 0.2, 1.3, PRETO, M.Metal); P(-4.6, 4, -0.4, 0.3, 1.6, 0.3, PRETO, M.Metal); P(-4.6, 4.6, 0, 0.36, 1.3, 0.36, CROMO, M.Metal, 24, 0, 0); P(-4.6, 3.7, 0.2, 0.9, 0.1, 0.8, PRETO, M.Metal) -- microscópio
			for k = 0, 5 do Moveis.cilindro(P, 0 + k * 0.4, 3.6, 0.3, 0.12, 0.9, "y", ({ hex("#4fd07a"), VERMELHO, VIDRO })[k % 3 + 1], M.Glass) end; P(1, 3.4, 0.3, 2.6, 0.12, 0.6, MADEIRA, M.Wood)
			Moveis.cilindro(P, 4.4, 3.55, 0, 0.5, 0.9, "y", VIDRO, M.Glass); Moveis.cilindro(P, 4.4, 3.3, 0, 0.46, 0.4, "y", hex("#c9b23a")); P(5.8, 3.5, 0, 1.2, 0.8, 1.4, BRANCO, M.Plastic)
		end
		Moveis.geladeira(I, onde(52.6, y, 48.8, -90), AB, "amostras"); Moveis.armarioRemedio(I, onde(52.9, y, 41, -90), AB, "amostras"); caixa(onde(35.6, y, 49.4, 84)); em(mod.curas, 47, y + 3.15, 42.4); Moveis.cadeira(I, onde(40, y, 39, 180), AZUL); Moveis.cadeira(I, onde(48, y, 39.4, 150), AZUL, true); sujeira(35, 53, y, 36, 50, 10); em(mod.curas, 38, y, 39.6); em(mod.suprimentos, 50, y, 46)
		-- raio X: mesa, braço do aparelho, negatoscópio
		S(-33, y, C1 + 0.6, 0.6, A - 0.5, Z1 - 1.6 - C1, INTERNA, M.Plaster)
		do
			local B, P = Moveis.pincel(I, onde(-44, y, 73, 90))
			B(0, 1.4, 0, 2.4, 2.6, 5, BRANCO, M.Plastic); B(0, 2.8, 0, 3, 0.3, 8.4, FERRO_CL, M.Metal); P(0, 3, 0, 2.8, 0.14, 8, PRETO, M.Fabric)
			B(-2.8, 4.6, 0, 0.8, 9.2, 0.8, FERRO_CL, M.Metal); P(-1.4, 7.6, 0, 3.2, 0.7, 0.7, FERRO_CL, M.Metal); P(0, 7, 0, 1.6, 1.6, 1.6, BRANCO, M.Plastic, 0, 0, 6); P(0, 6, 0, 1, 0.6, 1, PRETO, M.Metal, 0, 0, 6); P(-2.8, 9.4, 0, 0.5, 0.5, 12, FERRO, M.Metal)
			local _, N = Moveis.pincel(I, onde(-54, y, 70, 90)); for k = 0, 2 do N(-3 + k * 3, 5.4, 0.12, 2.6, 3.2, 0.2, FERRO, M.Metal); N(-3 + k * 3, 5.4, 0.24, 2.3, 2.9, 0.05, if k == 1 then hex("#9fb8c4") else hex("#22303a"), if k == 1 then M.Neon else nil); for j = 0, 3 do N(-3 + k * 3, 6.3 - j * 0.5, 0.28, 1.2 - j * 0.12, 0.12, 0.03, BRANCO) end; N(-3 + k * 3, 5.4, 0.28, 0.14, 2.4, 0.03, BRANCO) end
		end
		balcao(onde(-37, y, 66, 0), 5); computador(onde(-37, y + 3.4, 66, 180), false); Moveis.cadeira(I, onde(-37, y, 69, 180), AZUL); Moveis.armario(I, onde(-52.8, y, 63, 90), true, r, AB, nil, "plantao"); arquivo(onde(-52.9, y, 76.4, 90)); Moveis.caixaSocorros(I, onde(-33, y, 73, -90), AB); V(-39.4, y + 3.4, 64.9, 4.8, 3.6, 0.1, VIDRO, M.Glass); em(mod.suprimentos, -49, y, 66); em(mod.curas, -36, y, 75)
		-- depósito
		Moveis.estante(I, onde(-29, y, 77.8, 180), "caixas", r); Moveis.estante(I, onde(-21, y, 77.8, 180), "agua", r); Moveis.estante(I, onde(-31.2, y, 68, 90), "caixas", r); Moveis.estante(I, onde(-15.2, y, 69, -90), "latas", r); Moveis.sacos(I, onde(-17.4, y, 63, 0), 2)
		caixa(onde(-23.4, y, 69.6, 10)); caixa(onde(-20.4, y, 70.4, -24)); caixa(onde(-30.6, y, 62.6, 84)); Moveis.papelao(I, onde(-26.6, y, 74, 178), AB, 2.4, 1.6, 2, "papelao"); Moveis.carrinhoRemedio(I, onde(-15.4, y, 75, -90), AB, AZUL); em(mod.curas, -25, y, 66)
		em(mod.suprimentos, -24, y, 73); em(mod.suprimentos, -28, y, 70); em(mod.curas, -20, y, 66)
		-- necrotério: parede de gavetas (umas abertas), mesas de aço, corpos
		for k = 0, 7 do
			for j = 0, 2 do
				local x, yy = 17 + k * 3.2, y + 0.6 + j * 2.9
				local q = onde(x, yy, Z1 - 1, 180)
				local B, P = Moveis.pincel(I, q)
				if j == 0 then B(0, 4, 0.5, 3.2, 9, 0.9, FERRO_CL, M.Metal) end
				if (k * 5 + j * 3) % 11 == 4 and j < 2 or j == 1 and k % 3 == 1 then -- gaveta que corre, com o corpo na bandeja
					local f, _, F = Moveis.folha(q * CFrame.new(0, 0, 1), CFrame.new(0, 0, 5.4))
					F(0, 1.3, 0.02, 2.9, 2.6, 0.16, CROMO, M.Metal); F(0, 1.3, 0.16, 1, 0.16, 0.16, FERRO, M.Metal); F(0, 2.1, 0.12, 0.8, 0.36, 0.05, BRANCO); F(0, 0.4, -3, 2.6, 0.16, 5.8, CROMO, M.Metal); for _, d in { -1.3, 1.3 } do F(d, 0.6, -3, 0.08, 0.4, 5.8, FERRO_CL, M.Metal) end
					corpo(q * CFrame.new(0, 0.48, -2.3) * CFrame.Angles(0, math.pi, 0), f.pecas)
					Moveis.guarda(AB, q, "Gaveta do necrotério", "necroterio", "metal", Vector3.new(0, 1.3, 3.4), 0.8, { f }, { Vector3.new(0.6, 1.3, 4.6) })
				else P(0, 1.3, 1, 2.9, 2.6, 0.14, CROMO, M.Metal); P(0, 1.3, 1.12, 1, 0.16, 0.16, FERRO, M.Metal); P(0, 2.1, 1.09, 0.8, 0.36, 0.05, BRANCO) end
			end
		end
		for k, x in { 26, 40 } do
			local B, P = Moveis.pincel(I, onde(x, y, 67, 90 + k * 4))
			B(0, 2.7, 0, 3, 0.24, 7.6, CROMO, M.Metal); for _, d in { -1.5, 1.5 } do P(d, 2.95, 0, 0.14, 0.4, 7.6, CROMO, M.Metal) end; Moveis.cilindro(P, 0, 1.3, 0, 0.5, 2.6, "y", FERRO_CL, M.Metal); P(0, 2.85, 0.4, 1.8, 0.05, 3, SANGUE)
			if k == 1 then corpo(onde(x, y + 2.85, 67, 94)) end
		end
		S(15, 0, Z1, 27, 10, 4.7, CONCRETO, M.Concrete); V(14.8, 10, Z1, 27.4, 0.4, 4.9, CONC_ESC, M.Concrete) -- anexo atrás: é para lá que as gavetas entram
		Moveis.pia(I, onde(52.6, y, 72, -90)); Moveis.armario(I, onde(16, y, 62, 0), true, r, AB, nil, "plantao"); em(mod.curas, 36, y, 63.4); Moveis.mesaInstrumentos(I, onde(33, y, 63, 180)); corpo(onde(48, y, 64, 30)); corpo(onde(17, y, 66, -12)); corpo(onde(19.8, y, 65.4, 4)); sujeira(16, 53, y, 62, 74, 20)
		em(mod.curas, 47, y, 69); ninho(34, y, 71, true); em(mod.armas, 50, y, 74)
	end

	-- ===================== 1º andar =====================
	do
		local y = andar(1)
		letreiro("ENFERMARIA", -23.5, y + 8.9, true); letreiro("UTI", 23.5, y + 8.9, true); letreiro("CIRURGIA 1", -44, y + 8.9, false); letreiro("CIRURGIA 2", -23.5, y + 8.9, false); letreiro("DIRECAO", 23.5, y + 8.9, false); letreiro("DESCANSO", 44, y + 8.9, false)
		sala(-54, -14, 33, 51.4, y, AGUA, { -54, -14 }); sala(14, 54, 33, 51.4, y, AZUL, { 14, 54 }); sala(-54, -33, 60.6, 79, y, hex("#2f7a4a"), { -54, -33 }); sala(-32.4, -14, 60.6, 79, y, hex("#2f7a4a"), { -32.4, -14 }); sala(14, 33, 60.6, 79, y, MADEIRA, { 14, 33 }); sala(33.6, 54, 60.6, 79, y, FERRO_CL, { 33.6, 54 })
		leitos(y, { -50.6, -42.6, -34.6, -26.6, -18.6 }, false)
		Moveis.carrinhoRemedio(I, onde(-38.8, y, 50, 180), AB, AZUL); armarioRemedio(onde(-15.1, y, 45.4, -90), true); Moveis.caixaSocorros(I, onde(-54, y, 41, 90), AB); caixa(onde(-29.2, y, 49.8, 184)); em(mod.curas, -45, y, 43); em(mod.curas, -23, y, 43)
		armarioRemedio(onde(-34, y, 50.4, 180), false); Moveis.mesa(I, onde(-52, y, 46, 90), 5, 2.4, BRANCO); Moveis.cadeira(I, onde(-49, y, 46, -90), AZUL); cadeiraRodas(onde(-38, y, 44, 70)); sujeira(-53, -16, y, 41, 50, 16)
		em(mod.curas, -52, y + 2.98, 46.8); em(mod.suprimentos, -21, y, 47); ninho(-28, y, 46, false)
		-- UTI: leitos com monitor e divisórias de vidro
		leitos(y, { 18.6, 27.6, 36.6, 45.6 }, true)
		for k = 0, 3 do V(23.8 + k * 9 - 0.3, y, Z0 + 1, 0.2, 7, 8.6, VIDRO, M.Glass); V(23.7 + k * 9 - 0.3, y + 7, Z0 + 1, 0.4, 0.3, 8.6, CROMO, M.Metal) end
		balcao(onde(34, y, 48, 0), 9); for k = 0, 1 do computador(onde(32 + k * 4, y + 3.4, 48, 180), k == 1) end; Moveis.cadeira(I, onde(33, y, 45, 0), AZUL); armarioRemedio(onde(52.9, y, 47, -90), true); sujeira(16, 53, y, 42, 50, 14)
		Moveis.carrinhoRemedio(I, onde(15.4, y, 43, 90), AB, VERMELHO); gavetaRemedio(onde(15.1, y, 47.2, 90)); gavetaRemedio(onde(15.1, y, 49.6, 90)); Moveis.caixaSocorros(I, onde(54, y, 41.8, -90), AB); em(mod.curas, 31, y + 3.45, 48); em(mod.curas, 45, y, 44)
		em(mod.curas, 38, y, 45); em(mod.curas, 19, y, 47); ninho(27, y, 44, false)
		-- saguão do andar: sofás de espera, posto de enfermagem
		longarina(onde(-8, y, 35.4, 0), AZUL); longarina(onde(6, y, 35.4, 0), AZUL); balcao(onde(0, y, 46, 180), 10); computador(onde(-3, y + 3.4, 46, 0), false); Moveis.cadeira(I, onde(0, y, 43, 180), AZUL); Moveis.mural(I, onde(-13.4, y, 42, 90), r); em(mod.suprimentos, 3, y + 3.45, 46)
		arquivo(onde(12.4, y, 48.6, -90)); arquivo(onde(12.4, y, 46.2, -90)); Moveis.caixaSocorros(I, onde(13.4, y, 40, -90), AB); maquinaLanche(onde(-12.3, y, 48.6, 90))
		-- salas de cirurgia
		S(-33, y, C1 + 0.6, 0.6, A - 0.5, Z1 - 1.6 - C1, INTERNA, M.Plaster)
		for k, x in { -44, -23.4 } do
			local B, P = Moveis.pincel(I, onde(x, y, 70, 90 + (k - 1) * 8))
			Moveis.cilindro(P, 0, 1.2, 0, 0.5, 2.3, "y", FERRO_CL, M.Metal); P(0, 0.12, 0, 2.2, 0.24, 3.2, FERRO, M.Metal); B(0, 2.6, 0, 2.6, 0.4, 7, FERRO_CL, M.Metal); P(0, 2.95, 0, 2.5, 0.3, 6.8, hex("#6f9a90"), M.Fabric); P(0, 3.2, -2.7, 1.6, 0.3, 1, BRANCO, M.Fabric); P(0.1, 3.12, 0.6, 1.8, 0.03, 2.4, SANGUE, nil, 0, 12, 0); for _, l in { -1, 1 } do P(l * 2, 2.9, -1.4, 1.8, 0.2, 0.6, PRETO, M.Fabric, 0, l * 12, 0) end
			P(0, 10.6, 0, 0.3, 1.6, 0.3, FERRO_CL, M.Metal); for _, l in { -1, 1 } do P(l * 1, 9.8, 0, 2.2, 0.2, 0.2, FERRO_CL, M.Metal, 0, 0, l * 14); P(l * 2, 9.2, 0, 0.2, 1.6, 0.2, FERRO_CL, M.Metal); Moveis.cilindro(P, l * 1.9, 8.3, 0, 1.4, 0.4, "y", BRANCO, M.Metal); for j = 0, 4 do P(l * 1.9 + math.cos(j * 1.257) * 0.8, 8.08, math.sin(j * 1.257) * 0.8, 0.5, 0.08, 0.5, if k == 1 then hex("#fff2cf") else hex("#8e8a7c"), if k == 1 then M.Neon else M.Glass) end end
			Moveis.mesaInstrumentos(I, onde(x + 1, y, 76, 180)); Moveis.soro(I, onde(x - 5, y, 67.6, 40)); Moveis.criado(I, onde(x + 5.6, y, 68, -60), true, AB, "leito")
			do -- cilindros de oxigênio e aparelho de anestesia
				local _, G = Moveis.pincel(I, onde(x - 6.6, y, 76.4, 0)); for j = 0, 1 do Moveis.cilindro(G, j * 1.2, 2, 0, 0.5, 3.8, "y", if j == 0 then hex("#2f7a4a") else AZUL, M.Metal); Moveis.cilindro(G, j * 1.2, 4.1, 0, 0.2, 0.5, "y", CROMO, M.Metal) end
			end
			sujeira(x - 8, x + 8, y, 62, 77, 12); em(mod.curas, x - 4, y, 73)
		end
		armarioRemedio(onde(-52.9, y, 66, 90), true); armarioRemedio(onde(-15.1, y, 74.4, -90), false); Moveis.carrinhoRemedio(I, onde(-34.4, y, 64.4, -90), AB, hex("#2f7a4a")); Moveis.carrinhoRemedio(I, onde(-31, y, 64.4, 90), AB, hex("#2f7a4a")); Moveis.pia(I, onde(-34.4, y, 74, -90)); em(mod.curas, -39, y, 65)
		-- direção: mesa, estante, cofre; descanso: beliches e armários dos plantonistas
		S(33, y, C1 + 0.6, 0.6, A - 0.5, Z1 - 1.6 - C1, INTERNA, M.Plaster)
		Moveis.mesa(I, onde(24, y, 72, 180), 8, 3.4, MADEIRA); computador(onde(22, y + 2.95, 72.4, 0), false); Moveis.cadeira(I, onde(24, y, 75.4, 180), PRETO); Moveis.cadeira(I, onde(21, y, 68.4, 10), PRETO); Moveis.cadeira(I, onde(27, y, 68, -20), PRETO, true); Moveis.mural(I, onde(14, y, 70, 90), r); Moveis.armario(I, onde(31.8, y, 66, -90), false, r, AB, nil, "plantao"); Moveis.armario(I, onde(31.8, y, 69.2, -90), true, r, AB, nil, "arquivo"); Moveis.gaveteiro(I, onde(26.6, y, 72.2, 0), AB, "Mesa do diretor", "mesa", 1.8, 2.6, 2.4, 3, MADEIRA, M.Wood); Moveis.cofre(I, onde(31.5, y, 74, -90), AB); arquivo(onde(15.1, y, 64, 90))
		do local _, P = Moveis.pincel(I, onde(24, y, 71, 0)); P(0, 0.03, 0, 13, 0.05, 9, hex("#5a3230"), M.Fabric, 0, 4, 0); for _ = 1, 9 do P(r(-7, 7), 0.08, r(-6, 6), 1, 0.03, 1.4, BRANCO, nil, 0, r(0, 180), 0) end end
		em(mod.armas, 26, y + 2.98, 72); em(mod.suprimentos, 17, y, 76)
		for k = 0, 2 do Moveis.beliche(I, onde(37.4 + k * 6.4, y, 75, 180), k % 2 + 1, (k + 1) % 2 + 1, r) end; Moveis.armario(I, onde(36, y, 62, 0), true, r, AB, nil, "plantao"); Moveis.armario(I, onde(52, y, 62, 0), false, r, AB, nil, "plantao"); Moveis.refrigerador(I, onde(52.7, y, 69.2, -90), AB); Moveis.bau(I, onde(40.6, y, 69.6, 180), false, AB); Moveis.mesa(I, onde(49.6, y, 66.6, 0), 4, 2.4, MADEIRA); em(mod.suprimentos, 49.6, y + 2.98, 66.6); em(mod.suprimentos, 39, y, 67); ninho(44, y, 66, false)
	end

	-- ===================== 2º andar =====================
	do
		local y = andar(2)
		letreiro("QUARTO 1", -44, y + 8.9, true); letreiro("QUARTO 2", -23.5, y + 8.9, true); letreiro("QUARTO 3", -44, y + 8.9, false); letreiro("QUARTO 4", -23.5, y + 8.9, false)
		for _, z in { Z0 + 1, C1 + 0.6 } do S(-33, y, z, 0.6, A - 0.5, 17.8, INTERNA, M.Plaster) end
		for _, z in { { 33, 51.4 }, { 60.6, 79 } } do sala(-54, -33, z[1], z[2], y, AGUA, { -54, -33 }); sala(-32.4, -14, z[1], z[2], y, AZUL, { -32.4, -14 }) end
		leitos(y, { -48.6, -38.6, -28, -19 }, false)
		for k, x in { -48.6, -38.6, -28, -19 } do Moveis.camaHospital(I, onde(x, y, Z1 - 5.1, 180), k % 2 == 0); Moveis.criado(I, onde(x + 3.4, y, Z1 - 2.1, 180), false, AB, "leito"); regua(onde(x, y, Z1 - 1, 180), k) end
		Moveis.carrinhoRemedio(I, onde(-36.6, y, 50, 180), AB, AZUL); Moveis.caixaSocorros(I, onde(-33, y, 66, -90), AB); Moveis.armario(I, onde(-15.3, y, 64, -90), false, r, AB, nil, "plantao"); caixa(onde(-35.4, y, 62.6, -84)); armarioRemedio(onde(-15.1, y, 45.4, -90), true); em(mod.curas, -40, y, 65); em(mod.curas, -25, y, 45)
		for k, x in { -53.4, -31.8 } do longarina(onde(x, y, if k == 1 then 46 else 66, 90), AZUL) end; armarioRemedio(onde(-30, y, 50.4, 180), false)
		sujeira(-53, -16, y, 42, 50, 10); sujeira(-53, -16, y, 62, 70, 10)
		em(mod.curas, -45, y, 46); em(mod.suprimentos, -22, y, 67); em(mod.curas, -50, y, 67); ninho(-40, y, 47, false); ninho(-20, y, 66, false)
		longarina(onde(0, y, 35.4, 0), AZUL); Moveis.maca(I, onde(4, y, 46, 60), 3); maquinaLanche(onde(-12.3, y, 44, 90)); arquivo(onde(12.4, y, 38, -90)); sujeira(-12, 12, y, 34, 51, 10)
		-- ala desabada: sem teto, entulho, camas no meio, laje pendurada
		entulho(40, y, 42, 9, 26); entulho(42, y, 68, 9, 26); entulho(30, y, 56, 4, 8); Moveis.camaHospital(I, onde(20, y, 38, 10), true); Moveis.camaHospital(I, onde(36, y + 0.6, 47, 60) * CFrame.Angles(0, 0, rad(16)), true); Moveis.camaHospital(I, onde(21, y, 73, 170), true); Moveis.criado(I, onde(26, y, 35, 20), true, AB, "leito"); caixa(onde(17, y, 48.4, 30)); armarioRemedio(onde(15.1, y, 42, 90), false)
		do
			local _, P = Moveis.pincel(I, CFrame.new(30, 3 * A, 56))
			for k = 0, 5 do local z = -21 + k * 8.4; P(2.4, -1.2 - (k % 3) * 0.7, z, 6, 0.8, 7.6, CONC_ESC, M.Concrete, 0, r(-5, 5), -18 - (k % 3) * 9); for j = 0, 2 do P(5.6, -3 - (k % 3), z - 2 + j * 2, 0.12, 2.6, 0.12, hex("#6e4a32"), M.CorrodedMetal, r(-20, 20), 0, 30) end end
		end
		em(mod.curas, 24, y, 44); em(mod.suprimentos, 25, y, 66); em(mod.armas, 48, y, 56); ninho(33, y, 53, true)
	end

	-- ===================== telhado =====================
	do
		local y = 3 * A + 0.5
		for _, z in { Z0, Z1 - 0.8 } do S(-X, y, z, X + 24, 3, 0.8, PAREDE, M.Plaster); rasgada(true, 24, 30, z, y, 2.6, 0.8, PAREDE, 0.8) end; S(-X, y, Z0 + 0.8, 0.8, 3, Z1 - Z0 - 1.6, PAREDE, M.Plaster)
		-- casinha da escada, com a porta aberta
		parede(true, -13.6, -0.4, 59, y, 9, { { -6.2, -1.6, 0, 7.6 } }, PAREDE, 0.6); parede(true, -13.6, -0.4, 79, y, 9, {}, PAREDE, 0.6); for _, x in { -13.6, -1 } do S(x, y, 59.6, 0.6, 9, 19.4, PAREDE, M.Plaster) end
		S(-14.2, y + 9, 58.4, 14.4, 0.7, 21.8, CONC_ESC, M.Concrete); S(-13, y, 62.6, 6, 3, 0.3, FERRO_CL, M.Metal); Portas.porta(AB, onde(-6.15, y, 59.3, 0), 4.5, 7.55, "ferro", FERRO_CL, { aberta = true }); em(mod.luzes, -7, y + 7, 66)
		S(2.4, y, 62.4, 10.2, 5, 9.4, CONCRETO, M.Concrete) -- casa de máquinas do elevador
		-- heliponto
		S(-51, y, 36, 32, 0.5, 32, hex("#4a4743"), M.Concrete)
		local _, P = Moveis.pincel(I, CFrame.new(-35, y + 0.53, 52)); Moveis.cilindro(P, 0, 0, 0, 14.4, 0.06, "y", BRANCO); Moveis.cilindro(P, 0, 0.02, 0, 13.4, 0.06, "y", hex("#4a4743"), M.Concrete); for _, x in { -4, 4 } do P(x, 0.05, 0, 2, 0.06, 13, VERMELHO) end; P(0, 0.05, 0, 6, 0.06, 2, VERMELHO); for _, c in { { -15, -15 }, { 15, -15 }, { -15, 15 }, { 15, 15 } } do Moveis.cilindro(P, c[1], 0.3, c[2], 0.35, 0.6, "y", AMARELO, M.Neon) end
		-- caixa d'água, ar-condicionado, pedido de socorro com lençol
		for _, x in { 18, 25 } do local _, T = Moveis.pincel(I, CFrame.new(x, y, 72)); Moveis.cilindro(T, 0, 3.6, 0, 2.8, 5, "y", hex("#4f7f9c"), M.Plastic); Moveis.cilindro(T, 0, 6.3, 0, 3, 0.5, "y", hex("#3d6680"), M.Plastic); T(0, 0.55, 0, 5, 1.1, 5, CONCRETO, M.Concrete) end
		S(15.6, y, 69.6, 12, 5.6, 4.8, hex("#4f7f9c"), M.Plastic)
		for k = 0, 2 do S(6 + k * 7, y, 36, 5, 3.4, 4, FERRO_CL, M.Metal); V(6.4 + k * 7, y + 3.4, 36.4, 4.2, 0.2, 3.2, PRETO, M.Metal); for j = 0, 4 do V(6.4 + k * 7 + j * 0.9, y + 0.6, 35.94, 0.5, 2.2, 0.08, FERRO, M.Metal) end end
		do local n = #mod.visual; Letras.escrever(mod.visual, "SOS", 0, 0, 0, 1.1, 0.1, 1, BRANCO); for i = #mod.visual, n + 1, -1 do local b = mod.visual[i]; table.remove(mod.visual, i); P(35 + 14 + b.o.X + b.s.X / 2, -0.45, -(b.o.Y + b.s.Y / 2) - 4.5, b.s.X, 0.06, b.s.Y, BRANCO, M.Fabric) end end
		Moveis.barraca(I, onde(-46, y, 73, 90), 2, r); Moveis.caixote(I, onde(-30, y, 73.6, 12), 3.2, 1.7, 2.2, true, VERMELHO, AB, "caixa_hosp"); Moveis.cadeira(I, onde(-34, y, 74.6, -30))
		em(mod.armas, -30, y, 70.8); em(mod.suprimentos, -45, y + 0.1, 73); em(mod.curas, -35, y + 0.6, 52); ninho(-22, y, 72, false)
	end
	return mod
end

return HospitalModelo
