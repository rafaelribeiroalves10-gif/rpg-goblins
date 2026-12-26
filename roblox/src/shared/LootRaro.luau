--!strict
-- Loot raro dos ninhos: o que sai do ESCONDERIJO que aparece quando um grupo de ninho é limpo inteiro, e do chefe
-- (brutamontes que lidera o grupo). Dois níveis: RARO (azul) e ÉPICO (roxo). Também guarda o modelo em blocos do
-- esconderijo (caixote militar com faixa amarela, fechado e aberto), em studs, base no chão, frente = +Z.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

export type Nivel = "raro" | "epico"
-- `id` = item do inventário; `arma` = arma achada (vem com os acessórios de `acc`); qtd entre min e max
export type Premio = { id: string?, arma: string?, acc: { [string]: string }?, min: number, max: number, peso: number, nivel: Nivel }
export type Sorteado = { id: string?, arma: string?, acc: { [string]: string }?, qtd: number, nivel: Nivel }

local LootRaro = {}

local hex = Color3.fromHex

LootRaro.COR = { raro = hex("#3f8fe0"), epico = hex("#b44ae0") } :: { [string]: Color3 }
LootRaro.NOME = { raro = "RARO", epico = "ÉPICO" } :: { [string]: string }

LootRaro.PREMIOS = {
	-- raros: o que falta na rua (munição de fuzil, kit, acessórios simples)
	{ id = "kit", min = 1, max = 1, peso = 3, nivel = "raro" },
	{ id = "antibiotico", min = 1, max = 2, peso = 3, nivel = "raro" },
	{ id = "m556", min = 20, max = 35, peso = 3, nivel = "raro" },
	{ id = "m762", min = 20, max = 35, peso = 3, nivel = "raro" },
	{ id = "m40", min = 12, max = 20, peso = 2, nivel = "raro" },
	{ id = "m12", min = 8, max = 14, peso = 2, nivel = "raro" },
	{ id = "granada", min = 1, max = 2, peso = 2, nivel = "raro" },
	{ id = "reparo", min = 1, max = 1, peso = 2, nivel = "raro" },
	{ id = "mira_ponto", min = 1, max = 1, peso = 2, nivel = "raro" },
	{ id = "empunhadura", min = 1, max = 1, peso = 2, nivel = "raro" },
	{ id = "carregador_ext", min = 1, max = 1, peso = 2, nivel = "raro" },
	-- épicos: soro, os acessórios bons e armas longas já montadas
	{ id = "soro", min = 1, max = 1, peso = 3, nivel = "epico" },
	{ id = "luneta", min = 1, max = 1, peso = 2, nivel = "epico" },
	{ id = "silenciador", min = 1, max = 1, peso = 2, nivel = "epico" },
	{ arma = "ia2", acc = { mira = "mira_ponto", baixo = "empunhadura" }, min = 1, max = 1, peso = 0.6, nivel = "epico" },
	{ arma = "fuzil", acc = { mira = "luneta", cano = "silenciador" }, min = 1, max = 1, peso = 0.6, nivel = "epico" },
	{ arma = "escopeta", acc = { lateral = "lanterna" }, min = 1, max = 1, peso = 0.6, nivel = "epico" },
	{ id = "foguete", min = 1, max = 2, peso = 2, nivel = "epico" },
	{ id = "missil", min = 1, max = 1, peso = 1.2, nivel = "epico" },
	{ arma = "teleguiada", acc = {}, min = 1, max = 1, peso = 0.25, nivel = "epico" }, -- a mais rara
	{ arma = "bazuca", acc = {}, min = 1, max = 1, peso = 0.4, nivel = "epico" },
	{ arma = "sniper", acc = {}, min = 1, max = 1, peso = 0.5, nivel = "epico" },
	{ arma = "giratoria", acc = {}, min = 1, max = 1, peso = 0.35, nivel = "epico" },
} :: { Premio }

-- sorteia um prêmio do nível pedido entre os que `pode` aceita (sem filtro: qualquer um)
local function umDo(rng: Random, nivel: Nivel?, pode: ((Premio) -> boolean)?): Sorteado
	local validos: { Premio } = {}
	local total = 0
	for _, p in LootRaro.PREMIOS do
		if (not nivel or p.nivel == nivel) and (not pode or pode(p)) then
			table.insert(validos, p)
			total += p.peso
		end
	end
	if #validos == 0 then return umDo(rng, nivel, nil) end
	local r = rng:NextNumber(0, total)
	local escolhido = validos[#validos]
	for _, p in validos do
		r -= p.peso
		if r <= 0 then
			escolhido = p
			break
		end
	end
	return { id = escolhido.id, arma = escolhido.arma, acc = escolhido.acc, qtd = rng:NextInteger(escolhido.min, escolhido.max), nivel = escolhido.nivel }
end

-- o conteúdo de um esconderijo: `n` prêmios raros, e cada um tem `chanceEpico` de virar épico
-- (nos ninhos grandes pelo menos um é garantido épico quando `garantido`); sem repetir e no máximo uma arma
function LootRaro.sortear(rng: Random, n: number, chanceEpico: number, garantido: boolean): { Sorteado }
	local r: { Sorteado } = {}
	local temArma = false
	local function pode(p: Premio): boolean
		if p.arma and temArma then return false end
		for _, o in r do
			if (p.id and o.id == p.id) or (p.arma and o.arma == p.arma) then return false end
		end
		return true
	end
	for k = 1, n do
		local nivel: Nivel = if (garantido and k == 1) or rng:NextNumber() < chanceEpico then "epico" else "raro"
		local s = umDo(rng, nivel, pode)
		if s.arma then temArma = true end
		table.insert(r, s)
	end
	return r
end

-- um prêmio só (o chefe do ninho deixa um)
function LootRaro.um(rng: Random, chanceEpico: number): Sorteado
	return umDo(rng, if rng:NextNumber() < chanceEpico then "epico" else "raro")
end

-- ===================== modelo do esconderijo (studs) =====================
local VERDE, VERDE_E, MADEIRA = hex("#4b5a34"), hex("#3a4628"), hex("#6b4a2a")
local AMARELO, PRETO, FERRO = hex("#d9a92a"), hex("#1e1f1c"), hex("#55585c")
local MAD = Enum.Material.WoodPlanks
local MET = Enum.Material.Metal

-- caixa (sem tampa) de 3,2 x 1,4 x 2 studs, centro em x=0,z=0
local function corpo(B: (number, number, number, number, number, number, Color3, Enum.Material?) -> ())
	B(-1.6, 0, -1, 3.2, 1.4, 2, VERDE, MAD)
	B(-1.65, 0, -1.05, 0.15, 1.4, 2.1, VERDE_E, MAD); B(1.5, 0, -1.05, 0.15, 1.4, 2.1, VERDE_E, MAD) -- cantoneiras
	B(-1.62, 0.55, -1.02, 3.24, 0.3, 2.04, AMARELO) -- faixa amarela em volta
	for i = 0, 3 do B(-1.2 + i * 0.75, 0.6, 1.025, 0.35, 0.2, 0.02, PRETO) end -- listras pretas na faixa (frente)
	B(-0.9, 0.95, 1.02, 0.5, 0.3, 0.02, hex("#e9e2d0")); B(-0.3, 0.95, 1.02, 1.2, 0.12, 0.02, hex("#e9e2d0")) -- etiqueta
	B(-1.85, 0.7, -0.3, 0.2, 0.15, 0.6, FERRO, MET); B(1.65, 0.7, -0.3, 0.2, 0.15, 0.6, FERRO, MET) -- alças
	B(-1.6, 0, -1, 3.2, 0.1, 2, MADEIRA, MAD) -- fundo
	-- marca de ninho: um X de sangue no lado (quem guardou ali não voltou)
	B(0.6, 0.9, 1.022, 0.55, 0.12, 0.02, hex("#7a1a14")); B(0.82, 0.72, 1.022, 0.12, 0.48, 0.02, hex("#7a1a14"))
end

local function tampa(B: (number, number, number, number, number, number, Color3, Enum.Material?) -> (), x: number, y: number, z: number)
	B(x - 1.65, y, z - 1.05, 3.3, 0.22, 2.1, VERDE_E, MAD)
	B(x - 1.6, y + 0.22, z - 0.25, 3.2, 0.05, 0.5, AMARELO)
	B(x - 0.3, y + 0.22, z - 1.05, 0.6, 0.06, 0.15, FERRO, MET) -- trinco
end

function LootRaro.fechado(): { Caixa }
	local L: { Caixa } = {}
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	corpo(B)
	tampa(B, 0, 1.4, 0)
	B(-0.15, 1.05, 1.03, 0.3, 0.35, 0.06, FERRO, MET) -- cadeado
	B(-0.1, 1.4, 1.0, 0.2, 0.2, 0.1, FERRO, MET)
	return L
end

-- aberta: a tampa caída atrás, encostada; o fundo vazio (os prêmios saíram para o chão em volta)
function LootRaro.aberto(): { Caixa }
	local L: { Caixa } = {}
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	corpo(B)
	tampa(B, 0, 0, -1.9) -- no chão atrás
	B(-1.45, 1.3, -0.85, 2.9, 0.12, 1.7, hex("#2a2418")) -- boca escura da caixa
	B(-1.3, 1.36, -0.7, 1.2, 0.14, 0.8, hex("#8a7a5a"), Enum.Material.Fabric) -- palha / pano de forrar
	B(0.2, 1.36, -0.3, 1.0, 0.12, 0.9, hex("#7a6d50"), Enum.Material.Fabric)
	return L
end

return LootRaro
