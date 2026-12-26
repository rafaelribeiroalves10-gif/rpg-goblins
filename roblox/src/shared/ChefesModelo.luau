--!strict
-- Os 20 chefes das ondas (um novo a cada 5, da 5 à 100): números, poderes e o que cada um usa por cima do corpo de zumbi.
-- Poderes: os do corpo comum (bote, investida, agarra, pancada) ficam em Systems/Zumbis; os outros em Systems/Chefes.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa
export type Chefe = {
	onda: number, nome: string,
	base: string, -- corpo de que tipo (ZumbiModelo)
	pele: string, camisa: string?, calca: string,
	vida: number, velocidade: number, dano: number, escala: number,
	poderes: { string },
	cor: string, -- cor dos poderes (anel, ácido, fogo...)
	quantos: number?, -- vêm juntos (os gêmeos)
}

local ChefesModelo = {}

ChefesModelo.LISTA = {
	{ onda = 5, nome = "AÇOUGUEIRO", base = "brutamontes", pele = "#7f8a62", calca = "#4a3a34", vida = 900, velocidade = 7, dano = 26, escala = 1.5, poderes = { "pancada", "investida" }, cor = "#a02018" },
	{ onda = 10, nome = "GIGANTE", base = "brutamontes", pele = "#5e7a55", calca = "#4d5638", vida = 1700, velocidade = 7, dano = 34, escala = 2.1, poderes = { "investida", "pisao" }, cor = "#8a7a5a" },
	{ onda = 15, nome = "CUSPIDOR", base = "andarilho", pele = "#8fa04a", camisa = "#5a6a3a", calca = "#3f4a30", vida = 1600, velocidade = 9, dano = 26, escala = 1.45, poderes = { "cuspe", "pancada" }, cor = "#9ad02a" },
	{ onda = 20, nome = "MESTRE DE OBRAS", base = "operario", pele = "#7c8f63", camisa = "#6e6552", calca = "#3d5373", vida = 2300, velocidade = 8, dano = 34, escala = 1.8, poderes = { "arremesso", "pancada", "pisao" }, cor = "#e3b41f" },
	{ onda = 25, nome = "VELOCISTA", base = "corredor", pele = "#98a080", camisa = "#d8d23a", calca = "#22242a", vida = 1800, velocidade = 19, dano = 26, escala = 1.25, poderes = { "bote", "furia" }, cor = "#d8d23a" },
	{ onda = 30, nome = "MÃE DA HORDA", base = "brutamontes", pele = "#9a7a78", calca = "#5a3a40", vida = 2700, velocidade = 6, dano = 32, escala = 1.9, poderes = { "invocar", "cuspe", "pisao" }, cor = "#c0506a" },
	{ onda = 35, nome = "BOMBEIRO EM CHAMAS", base = "operario", pele = "#4a3a30", camisa = "#8a5a22", calca = "#6a4a20", vida = 2600, velocidade = 10, dano = 32, escala = 1.5, poderes = { "fogo", "investida" }, cor = "#ff7a1e" },
	{ onda = 40, nome = "TROPA DE CHOQUE", base = "brutamontes", pele = "#6b7f52", camisa = "#23272d", calca = "#1d2024", vida = 2800, velocidade = 8, dano = 36, escala = 1.6, poderes = { "escudo", "investida", "pancada" }, cor = "#5a86b0" },
	{ onda = 45, nome = "ELETRICISTA", base = "operario", pele = "#8aa0a0", camisa = "#2f4a6a", calca = "#28344a", vida = 2800, velocidade = 11, dano = 32, escala = 1.5, poderes = { "choque", "bote" }, cor = "#58c8ff" },
	{ onda = 50, nome = "COLOSSO", base = "brutamontes", pele = "#6f7468", calca = "#3a3a36", vida = 4200, velocidade = 7, dano = 44, escala = 2.7, poderes = { "pisao", "arremesso", "invocar" }, cor = "#9a9488" },
	{ onda = 55, nome = "SOMBRA", base = "corredor", pele = "#3a3a48", camisa = "#17171e", calca = "#121218", vida = 2700, velocidade = 16, dano = 36, escala = 1.3, poderes = { "some", "bote" }, cor = "#6a4ab0" },
	{ onda = 60, nome = "DOUTOR PRAGA", base = "andarilho", pele = "#a0a888", camisa = "#d8d6cc", calca = "#5a6468", vida = 3300, velocidade = 10, dano = 34, escala = 1.5, poderes = { "regenera", "cuspe", "comando" }, cor = "#4ad07a" },
	{ onda = 65, nome = "MINEIRO", base = "operario", pele = "#6a5a4a", camisa = "#4a4038", calca = "#3a332c", vida = 3800, velocidade = 9, dano = 40, escala = 1.75, poderes = { "pisao", "pancada", "arremesso" }, cor = "#c8a050" },
	{ onda = 70, nome = "SARGENTO", base = "brutamontes", pele = "#76805c", camisa = "#4b5a34", calca = "#3f4a2c", vida = 3900, velocidade = 10, dano = 38, escala = 1.65, poderes = { "comando", "invocar", "investida" }, cor = "#8aa040" },
	{ onda = 75, nome = "HOMEM-BOMBA", base = "brutamontes", pele = "#8a7a5a", calca = "#4a3a2a", vida = 3600, velocidade = 12, dano = 38, escala = 1.6, poderes = { "arremesso", "investida", "explode" }, cor = "#ff5a2a" },
	{ onda = 80, nome = "OS GÊMEOS", base = "corredor", pele = "#a09a7c", camisa = "#7a2a6a", calca = "#2a2430", vida = 2300, velocidade = 15, dano = 32, escala = 1.4, poderes = { "bote", "choque", "furia" }, cor = "#d04ac0", quantos = 2 },
	{ onda = 85, nome = "COVEIRO", base = "andarilho", pele = "#6a7a70", camisa = "#2c2a30", calca = "#26242a", vida = 4300, velocidade = 9, dano = 42, escala = 1.7, poderes = { "invocar", "some", "pancada" }, cor = "#5ad0b0" },
	{ onda = 90, nome = "CARRASCO", base = "brutamontes", pele = "#7a6a5a", calca = "#1e1a1a", vida = 4800, velocidade = 10, dano = 52, escala = 1.9, poderes = { "pancada", "investida", "furia" }, cor = "#c01818" },
	{ onda = 95, nome = "MUTANTE", base = "corredor", pele = "#a05a6a", camisa = "#6a3040", calca = "#3a2430", vida = 5000, velocidade = 14, dano = 46, escala = 2, poderes = { "bote", "cuspe", "regenera", "furia" }, cor = "#e05a9a" },
	{ onda = 100, nome = "REI DA PRAGA", base = "brutamontes", pele = "#4a5a4a", calca = "#2a1a3a", vida = 7500, velocidade = 10, dano = 55, escala = 2.5, poderes = { "pisao", "fogo", "invocar", "choque", "investida", "furia" }, cor = "#b44ae0" },
} :: { Chefe }

function ChefesModelo.id(onda: number): string return "chefe" .. onda end
function ChefesModelo.daOnda(onda: number): Chefe?
	for _, c in ChefesModelo.LISTA do
		if c.onda == onda then return c end
	end
	return nil
end

local hex = Color3.fromHex
local M = Enum.Material
local PRETO, FERRO, ACO, OSSO, SANGUE, COURO, OURO = hex("#17181a"), hex("#5d5a55"), hex("#a8adb2"), hex("#ded6bc"), hex("#6a1512"), hex("#4a3222"), hex("#d9a92a")

-- os enfeites de cada chefe, em cima das partes já montadas (pixels: cabeça 8x8x8, tronco 8x12x4, braço e perna 4x12x4;
-- frente = +Z; "bracoE" é o braço direito do zumbi)
function ChefesModelo.enfeitar(P: Types.Partes, c: Chefe)
	local H, T, D, E = P.cabeca, P.tronco, P.bracoE, P.bracoD
	local cor = hex(c.cor)
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, k: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = k, mat = mat })
	end
	local function N(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, k: Color3, mat: Enum.Material?) -- segurado na mão
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = k, mat = mat, mao = true })
	end
	local function olhos(k: Color3) B(H, -2, 4, 4, 1, 2, 0.2, k, M.Neon); B(H, 1, 4, 4, 1, 2, 0.2, k, M.Neon) end
	local function ombreiras(k: Color3, espinho: Color3?)
		for _, L in { D, E } do
			B(L, -2.6, 0.4, -2.6, 5.2, 1.8, 5.2, k, M.Metal)
			if espinho then B(L, -0.6, 2.2, -0.6, 1.2, 2, 1.2, espinho) end
		end
	end
	-- na mão direita: a ferramenta vai para a frente do punho (+Z) quando o braço está esticado para baixo
	local function cabo(k: Color3, y: number, tras: number, frente: number) N(D, -0.4, y, -tras, 0.8, 0.8, tras + frente, k, M.Wood) end
	local n = c.onda

	if n == 5 then -- cutelo, touca e avental ensanguentado
		B(H, -4.3, 7.4, -4.3, 8.6, 2.4, 8.6, hex("#d8d2c4")); B(H, -4.4, 7, -4.4, 8.8, 0.8, 8.8, hex("#b8b2a4")); B(H, 1, 8, 4.3, 2.4, 1.2, 0.1, SANGUE)
		cabo(COURO, -9.4, 1, 3); N(D, -0.25, -11.4, 3, 0.5, 4.6, 7.5, ACO, M.Metal); N(D, -0.28, -11.4, 5, 0.56, 1.2, 4, SANGUE)
		B(T, -4.2, -0.4, -2.2, 8.4, 0.9, 4.4, COURO)
	elseif n == 10 then
		for i, x in { -3.4, -1.4, 0.8, 2.6 } do B(T, x, 9 + i % 2, -4.2, 0.9, 2.6, 1.8, OSSO) end
		ombreiras(FERRO, OSSO); olhos(hex("#e8482a"))
	elseif n == 15 then -- papo inchado de ácido e bolhas nas costas
		B(H, -3, -3, 1, 6, 3, 4.4, hex("#a8b84a")); B(H, -2.2, -2.4, 5.2, 4.4, 1.8, 0.3, cor, M.Neon)
		for _, q in { { -3, 7, 2.6 }, { 0.6, 8.6, 2.2 }, { -0.8, 4.4, 3 }, { 1.8, 5, 1.8 } } do B(T, q[1], q[2], -2 - q[3] * 0.7, q[3], q[3], q[3], cor, M.Neon) end
		B(H, -1.5, 0.2, 4, 3, 0.8, 0.3, cor, M.Neon); olhos(cor)
	elseif n == 20 then -- marreta e prancha nas costas
		B(H, -4.5, 7.2, -4.5, 9, 2.2, 9, hex("#e9e4d6")); B(H, -4.5, 7.2, 4.4, 9, 0.5, 1.8, hex("#e9e4d6"))
		cabo(hex("#8a6238"), -9.4, 2, 11); N(D, -2, -11, 10, 4, 4, 3, FERRO, M.Metal)
		B(T, -5.5, 3, -3.4, 11, 2, 1, hex("#8a6238"), M.Wood)
	elseif n == 25 then -- faixa na testa, número e tênis de corrida
		B(H, -4.2, 5.8, -4.2, 8.4, 1.2, 8.4, hex("#c02a24")); B(H, -1, 4.4, -5.6, 0.8, 2.4, 1.4, hex("#c02a24")); B(H, 0.4, 3.6, -5.4, 0.8, 3, 1.2, hex("#c02a24"))
		B(T, -2.4, 4, 2.1, 4.8, 4, 0.15, hex("#f0ecdf")); B(T, -1.6, 4.6, 2.25, 0.8, 2.8, 0.05, PRETO); B(T, 0.4, 4.6, 2.25, 0.8, 2.8, 0.05, PRETO)
		olhos(hex("#fff2a0"))
	elseif n == 30 then -- barriga enorme, cabelo comprido e cabecinhas penduradas
		B(T, -3.8, -0.5, 1.9, 7.6, 7, 3.4, hex(c.pele)); B(T, -2.6, 0.5, 5.2, 5.2, 4.6, 0.6, cor)
		B(H, -4.5, 6, -4.6, 9, 3, 9, hex("#2a1a1c")); B(H, -4.6, -5, -5, 9.2, 12, 1.4, hex("#2a1a1c")); B(H, -5, -3, -4, 0.7, 10, 5, hex("#2a1a1c")); B(H, 4.3, -3, -4, 0.7, 10, 5, hex("#2a1a1c"))
		for _, x in { -3.4, -0.9, 1.6 } do B(T, x, 8.4, 2, 1.8, 1.8, 1.4, hex("#7f9a62")); B(T, x + 0.2, 9.1, 3.4, 0.4, 0.6, 0.08, PRETO); B(T, x + 1.1, 9.1, 3.4, 0.4, 0.6, 0.08, PRETO) end
	elseif n == 35 then -- capacete de bombeiro, cilindro e chamas
		B(H, -4.5, 6.8, -5.8, 9, 2.4, 10.8, hex("#a82a1e")); B(H, -0.6, 9.2, -5, 1.2, 1, 9, hex("#a82a1e")); B(H, -1.4, 7.4, 5, 2.8, 2.6, 0.3, OURO)
		B(T, -2.4, 2, -5, 2, 8, 2.6, hex("#c8a020"), M.Metal); B(T, 0.4, 2, -5, 2, 8, 2.6, hex("#c8a020"), M.Metal)
		for _, q in { { -3.6, 12, 1.4, 3 }, { 1.8, 12, 1.8, 2.2 }, { -0.4, 11.6, 1.2, 3.6 } } do B(T, q[1], q[2], -1.6, q[3], q[4], q[3], cor, M.Neon) end
		for _, L in { D, E } do B(L, -1.4, 1.8, -1, 1.2, 2.4, 1.2, cor, M.Neon); B(L, 0.4, 1.6, 0, 1, 1.6, 1, hex("#ffc83a"), M.Neon) end
		olhos(cor)
	elseif n == 40 then -- escudo grande no braço esquerdo, capacete com viseira
		B(H, -4.6, 3, -4.6, 9.2, 6.2, 8.8, PRETO); B(H, -4.2, 2.6, 4.2, 8.4, 4.6, 0.4, hex("#7fa8c0"), M.Glass)
		B(T, -4.4, 0.5, 2, 8.8, 11, 0.9, PRETO); B(T, -4.4, 0.5, -2.9, 8.8, 11, 0.9, PRETO); B(T, -2.6, 7, 2.9, 5.2, 1.6, 0.1, hex("#d9dccf"))
		N(E, -7, -11, 2.4, 13, 17, 0.8, hex("#2c3a48"), M.Metal); N(E, -5.4, -2, 3.2, 9.8, 4.4, 0.15, hex("#8ab0c8"), M.Glass); N(E, -5, -7, 3.2, 9, 2.4, 0.15, hex("#e8e4d8"))
	elseif n == 45 then -- bobinas nos ombros e fios soltos
		for _, L in { D, E } do
			B(L, -0.8, 2, -0.8, 1.6, 4.6, 1.6, FERRO, M.Metal)
			for _, y in { 2.6, 3.8, 5 } do B(L, -1.5, y, -1.5, 3, 0.6, 3, hex("#b0703a"), M.Metal) end
			B(L, -1, 6.6, -1, 2, 2, 2, cor, M.Neon); B(L, -2.1, -8.6, -2.1, 4.2, 0.6, 4.2, cor, M.Neon)
		end
		B(H, -4.4, 7.2, -4.4, 8.8, 1.9, 8.8, hex("#2f5a9a")); B(T, -2.6, 2, -4.6, 5.2, 7, 2.6, FERRO, M.Metal); B(T, -1.6, 6, -4.8, 3.2, 1.4, 0.3, cor, M.Neon); olhos(cor)
	elseif n == 50 then -- entulho grudado no corpo
		for _, q in { { -5, 8, -3.4, 4, 4, 3 }, { 1.4, 9, -3.6, 3.8, 3.4, 3 }, { -2, 3, -3.6, 4.6, 4, 2 }, { -4.6, 1, 1.8, 3, 3.4, 1.4 } } do B(T, q[1], q[2], q[3], q[4], q[5], q[6], hex("#8d877d"), M.Concrete) end
		for _, L in { D, E } do B(L, -3, -11, -3, 6, 5.6, 6, hex("#7d776d"), M.Concrete); B(L, -3, 0, -3, 6, 3, 6, hex("#8d877d"), M.Concrete); B(L, 1.4, -5.6, 1.4, 0.4, 3.4, 0.4, hex("#7a3e1f"), M.Metal) end
		B(H, -4.6, 6, -4.6, 9.2, 3, 9.2, hex("#8d877d"), M.Concrete); olhos(hex("#ffb03a"))
	elseif n == 55 then -- manto preto esfarrapado e olhos roxos
		B(H, -4.8, -0.6, -4.8, 0.5, 9.6, 8.4, PRETO); B(H, 4.3, -0.6, -4.8, 0.5, 9.6, 8.4, PRETO); B(H, -4.8, 8.4, -4.8, 9.6, 0.6, 10, PRETO); B(H, -4.8, -0.6, -5, 9.6, 9.4, 0.5, PRETO)
		B(T, -4.6, -7, -3, 9.2, 19, 0.6, hex("#1c1a26")); B(T, -4.6, -9, -3, 2, 2.4, 0.6, hex("#1c1a26")); B(T, 1, -8.6, -3, 2, 2, 0.6, hex("#1c1a26"))
		for _, x in { -1.6, -0.2, 1.2 } do N(D, x, -14, 1, 0.5, 4.4, 0.6, ACO, M.Metal); N(E, x, -14, 1, 0.5, 4.4, 0.6, ACO, M.Metal) end
		olhos(hex("#b06aff"))
	elseif n == 60 then -- jaleco, estetoscópio e tanques de soro
		B(T, -4.3, -5, -2.3, 8.6, 17, 0.4, hex("#e4e2d8")); B(T, -4.3, -5, 1.95, 2.8, 17, 0.4, hex("#e4e2d8")); B(T, 1.5, -5, 1.95, 2.8, 17, 0.4, hex("#e4e2d8"))
		B(T, -1.8, 5, 2.3, 0.4, 6.6, 0.3, PRETO); B(T, 1.4, 5, 2.3, 0.4, 6.6, 0.3, PRETO); B(T, 1, 3.8, 2.3, 1.3, 1.3, 0.4, ACO, M.Metal)
		B(H, -4.2, 1, 4, 8.4, 2.8, 0.5, hex("#9ac0c0")); B(H, -2.8, 6, 4.1, 2.6, 2.6, 0.5, ACO, M.Metal)
		for _, x in { -3.4, 0.8 } do B(T, x, 3, -5, 2.6, 7, 2.6, cor, M.Neon); B(T, x - 0.1, 9.6, -5.1, 2.8, 0.8, 2.8, FERRO, M.Metal) end
	elseif n == 65 then -- lampião no capacete e picareta
		B(H, -4.5, 7.2, -4.5, 9, 2, 9, hex("#c89a2a")); B(H, -1.2, 7.6, 4.5, 2.4, 2.4, 1.2, hex("#fff0b0"), M.Neon)
		cabo(hex("#7a5a34"), -9.4, 2, 12); N(D, -0.6, -15, 11.4, 1.2, 12, 1.4, FERRO, M.Metal); N(D, -0.4, -16.4, 10.6, 0.8, 1.6, 1.4, ACO, M.Metal); N(D, -0.4, -3, 10.6, 0.8, 1.4, 1.4, ACO, M.Metal)
		for _, q in { { -3, 3 }, { 0.5, 8 }, { 1.8, 1.4 } } do B(T, q[1], q[2], 2.05, 1.8, 1.4, 0.1, hex("#241e1a")) end
	elseif n == 70 then -- quepe, medalhas e bastão
		B(H, -4.6, 7.4, -4.6, 9.2, 1.2, 9.2, hex("#38452a")); B(H, -5.2, 8.6, -5, 10.4, 1.8, 10, hex("#4b5a34")); B(H, -3.6, 7, 4.4, 7.2, 0.5, 2, PRETO); B(H, -0.9, 8.6, 5, 1.8, 1.6, 0.3, OURO, M.Metal)
		for i, k in { "#c02a24", "#d9a92a", "#3a6ab0" } do B(T, -3.6 + (i - 1) * 1.4, 8, 2.1, 1.1, 1, 0.2, hex(k)); B(T, -3.4 + (i - 1) * 1.4, 6.8, 2.1, 0.8, 1.2, 0.3, OURO, M.Metal) end
		ombreiras(hex("#38452a")); B(T, -4.2, 0, -2.2, 8.4, 1, 4.4, COURO); cabo(PRETO, -9.4, 1, 8)
	elseif n == 75 then -- colete de dinamite e barril nas costas
		for i = 0, 4 do B(T, -3.8 + i * 1.6, 3, 2.1, 1.2, 5, 1.2, hex("#b02a20")); B(T, -3.4 + i * 1.6, 8, 2.5, 0.3, 1.4, 0.3, hex("#d8c890")) end
		B(T, -4.2, 4.6, -2.2, 8.4, 0.8, 5.6, PRETO); B(T, -1, 4.2, 3.4, 2, 1.6, 0.4, PRETO); B(T, -0.7, 4.6, 3.8, 1.4, 0.8, 0.1, hex("#ff3a2a"), M.Neon)
		B(T, -3, 1, -7, 6, 9, 4.8, hex("#a8302a"), M.Metal); B(T, -3.1, 4, -7.1, 6.2, 1.6, 5, OURO)
	elseif n == 80 then -- máscara rachada e listras
		B(H, -3.8, 0.6, 4.1, 7.6, 7.2, 0.5, hex("#e8e2d2")); B(H, -2.2, 4, 4.6, 1.4, 1.8, 0.1, PRETO); B(H, 0.8, 4, 4.6, 1.4, 1.8, 0.1, PRETO); B(H, -2.4, 1.8, 4.6, 4.8, 0.6, 0.1, cor, M.Neon); B(H, 1.2, 5.6, 4.62, 0.3, 2.2, 0.1, PRETO)
		for _, y in { 2, 5, 8 } do B(T, -4.1, y, -2.1, 8.2, 1, 4.2, hex("#e8e2d2")) end
		for _, L in { D, E } do B(L, -2.2, -9, -2.2, 4.4, 0.6, 4.4, cor, M.Neon) end
	elseif n == 85 then -- chapéu de aba, capa e pá
		B(H, -6.4, 7.4, -6.4, 12.8, 0.8, 12.8, hex("#201e24")); B(H, -4.2, 8.2, -4.2, 8.4, 4.6, 8.4, hex("#2a2830")); B(H, -4.3, 8.4, -4.3, 8.6, 1, 8.6, hex("#4a3a5a"))
		B(T, -4.8, -8, -3, 9.6, 20, 0.6, hex("#26242c")); ombreiras(hex("#26242c"))
		cabo(hex("#6a4e30"), -9.4, 3, 11); N(D, -1.8, -9.8, 11, 3.6, 1, 6, FERRO, M.Metal)
		N(E, -1.4, -14, -1.4, 2.8, 3.4, 2.8, FERRO, M.Metal); N(E, -1, -13.4, -1, 2, 2.2, 2.6, cor, M.Neon); olhos(cor)
	elseif n == 90 then -- capuz de carrasco, machadão e correntes
		B(H, -4.4, -1, -4.4, 8.8, 9.8, 8.2, PRETO); B(H, -4.4, 6.4, 3.8, 8.8, 2.4, 0.7, PRETO); B(H, -4.4, -1, 3.8, 8.8, 4.4, 0.7, PRETO); B(H, -1.4, 8.8, -1.4, 2.8, 2, 2.8, PRETO); olhos(cor)
		B(T, -4.3, 0, -2.3, 8.6, 1.6, 4.6, COURO); for i = -1, 1 do B(T, i * 2.6 - 0.6, 0.2, 2.3, 1.2, 1.2, 0.4, OSSO) end
		for k = 0, 5 do B(T, -4 + k * 1.3, 10 - k * 1.6, 2.1, 1.2, 1.2, 0.5, FERRO, M.Metal) end
		cabo(COURO, -9.4, 3, 14); N(D, -0.4, -15, 9, 0.8, 7, 5, ACO, M.Metal); N(D, -0.4, -8, 9, 0.8, 5, 5, ACO, M.Metal); N(D, -0.45, -15, 9.4, 0.9, 1, 4, SANGUE); ombreiras(FERRO, ACO)
	elseif n == 95 then -- tentáculos, segunda cabeça e braço enorme
		B(T, 3, 9.6, -2, 5, 5, 5, hex("#b06a78")); B(T, 4, 12, 3, 0.9, 1.4, 0.1, PRETO); B(T, 6, 12, 3, 0.9, 1.4, 0.1, PRETO); B(T, 4, 10.4, 3, 3, 0.9, 0.1, PRETO)
		B(D, -3, -11, -3, 6, 9.6, 6, hex("#b8606e")); for i = -1, 1 do N(D, i * 1.8 - 0.5, -13.4, -0.6, 1, 2.8, 1.4, OSSO) end
		for i, q in { { -4.6, 8 }, { -2, 10.4 }, { 1, 8.8 }, { 3, 5.4 } } do B(T, q[1], q[2], -4.4, 1.4, 1.4, 2.6, cor); B(T, q[1], q[2] + 1, -6.6, 1.2, 2.6 + i % 2 * 1.4, 2.4, hex("#b8606e")) end
		olhos(hex("#ffe08a"))
	elseif n == 100 then -- coroa, manto roxo e cristais
		B(H, -4.6, 7.6, -4.6, 9.2, 1.6, 9.2, OURO, M.Metal)
		for _, q in { { -4.6, 4.2 }, { -0.7, 4.2 }, { 3.2, 4.2 }, { -4.6, -4.6 }, { 3.2, -4.6 }, { -0.7, -4.6 } } do B(H, q[1], 9.2, q[2] - (if q[2] > 0 then 1 else 0), 1.4, 2.6, 1.4, OURO, M.Metal) end
		B(H, -0.6, 7.9, 4.6, 1.2, 1.2, 0.4, cor, M.Neon); olhos(cor)
		B(T, -5, -9, -3.2, 10, 21, 0.8, hex("#4a1f6a")); B(T, -5.2, 10.4, -3.4, 10.4, 2.4, 6, hex("#e4dcc8")); B(T, -1.2, 6, 2.1, 2.4, 2.4, 0.9, cor, M.Neon)
		for i, q in { { -4, 9 }, { -1.6, 11 }, { 1, 10 }, { 3, 7.4 } } do B(T, q[1], q[2], -5.4, 1.6, 4 + i % 2 * 2, 1.6, cor, M.Neon) end
		ombreiras(OURO, cor); for _, L in { D, E } do B(L, -2.4, -9.6, -2.4, 4.8, 2.4, 4.8, OURO, M.Metal) end
	end
end

return ChefesModelo
