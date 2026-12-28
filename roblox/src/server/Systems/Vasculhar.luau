--!strict
-- O que tem dentro dos móveis que abrem (gaveta, armário, caixa, geladeira, cofre...). Quem abre e fecha é o sistema
-- Portas; aqui é só o conteúdo: sorteado na primeira vez que abrem, aparece dentro do móvel para pegar (E em cada
-- coisa), some de vista quando fecham e continua lá. Esvaziou: enche de novo depois de MOVEL_VOLTA s, só fechado.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Itens = require(ReplicatedStorage.Shared.Itens)
local Moveis = require(ReplicatedStorage.Shared.MoveisModelo)
local Inventario = require(script.Parent.Inventario)

type Opcao = { id: string, peso: number, min: number, max: number }
-- vazio: chance de não ter nada; ate: quantas coisas diferentes no máximo; volta: segundos para encher de novo
type Conteudo = { vazio: number, ate: number, volta: number?, lista: { Opcao }? }

local function o(id: string, peso: number, min: number?, max: number?): Opcao return { id = id, peso = peso, min = min or 1, max = max or min or 1 } end

-- o hospital é onde mais tem remédio: os móveis dele (carrinho, socorros, leito, farmacia, amostras, caixa_hosp) quase
-- nunca estão vazios; na casa dos outros é raro
local CONTEUDO: { [string]: Conteudo } = {
	-- hospital, enfermarias e farmácias
	carrinho = { vazio = 0.05, ate = 3, lista = { o("bandagem", 3, 1, 3), o("remedio", 3, 1, 2), o("antibiotico", 2, 1, 2), o("kit", 1), o("soro", 0.5) } },
	socorros = { vazio = 0.05, ate = 2, lista = { o("bandagem", 3, 2, 3), o("kit", 2), o("remedio", 2, 1, 2) } },
	leito = { vazio = 0.25, ate = 2, lista = { o("remedio", 3, 1, 2), o("bandagem", 3, 1, 2), o("antibiotico", 1), o("agua", 1.2), o("pano", 1, 1, 2) } },
	farmacia = { vazio = 0.05, ate = 3, lista = { o("remedio", 3, 1, 3), o("antibiotico", 2.5, 1, 2), o("bandagem", 2, 1, 3), o("kit", 0.8), o("soro", 0.4) } },
	amostras = { vazio = 0.1, ate = 3, lista = { o("antibiotico", 3, 1, 2), o("soro", 1.6), o("agua", 1), o("remedio", 1) } },
	caixa_hosp = { vazio = 0.1, ate = 2, lista = { o("bandagem", 4, 2, 4), o("remedio", 2, 2, 3), o("antibiotico", 1.5, 1, 2), o("pano", 1.5, 2, 5), o("kit", 0.7) } },
	plantao = { vazio = 0.25, ate = 2, lista = { o("pano", 2, 1, 3), o("bandagem", 2, 1, 2), o("barra", 2, 1, 2), o("agua", 1.5), o("remedio", 1), o("lanterna", 0.2) } },
	necroterio = { vazio = 0.6, ate = 1, lista = { o("pano", 3, 1, 3), o("sucata", 2, 1, 3), o("bandagem", 1) } },
	-- quartel
	armario = { vazio = 0.3, ate = 2, lista = { o("pano", 2, 1, 3), o("barra", 2, 1, 2), o("agua", 1.5), o("m9", 1.5, 8, 15), o("m556", 1, 8, 16), o("bandagem", 1), o("lanterna", 0.2) } },
	bau = { vazio = 0.3, ate = 2, lista = { o("pano", 2, 1, 4), o("bolacha", 1.5), o("barra", 1.5, 1, 2), o("m762", 1, 8, 16), o("bandagem", 1, 1, 2), o("sucata", 1, 2, 4) } },
	municao = { vazio = 0.15, ate = 2, volta = 480, lista = { o("m9", 2, 12, 24), o("m40", 1.2, 8, 14), o("m556", 2.4, 15, 30), o("m762", 2.4, 15, 30), o("m12", 1.6, 4, 8), o("granada", 0.25) } },
	criado = { vazio = 0.25, ate = 2, lista = { o("bandagem", 3, 1, 2), o("remedio", 2), o("pano", 1.5, 1, 2), o("agua", 1) } },
	geladeira = { vazio = 0.15, ate = 3, lista = { o("agua", 3, 1, 2), o("comida", 3, 1, 2), o("maca", 2, 1, 2), o("barra", 1), o("refrigerante", 1.5, 1, 2), o("leite", 1) } },
	-- escola, casas, lojas
	arquivo = { vazio = 0.5, ate = 1, lista = { o("pano", 2, 1, 2), o("sucata", 2, 1, 3), o("barra", 1), o("remedio", 0.5), o("lanterna", 0.2) } },
	mesa = { vazio = 0.4, ate = 2, lista = { o("remedio", 1.5), o("barra", 2), o("bolacha", 1), o("sucata", 1.5, 1, 2), o("m38", 0.6, 3, 6), o("lanterna", 0.2) } },
	comoda = { vazio = 0.35, ate = 2, lista = { o("pano", 4, 1, 4), o("sucata", 1.5, 1, 3), o("bandagem", 0.8), o("m38", 0.6, 3, 6), o("m9", 0.6, 5, 10) } },
	roupa = { vazio = 0.35, ate = 2, lista = { o("pano", 5, 2, 5), o("m12", 0.6, 2, 4), o("sucata", 1, 1, 3), o("lanterna", 0.2) } },
	cozinha = { vazio = 0.25, ate = 2, lista = { o("comida", 3, 1, 2), o("agua", 3, 1, 2), o("maca", 2), o("bolacha", 1.5), o("barra", 1), o("macarrao", 1.5, 1, 2), o("sardinha", 1), o("pao", 1) } },
	registradora = { vazio = 0.6, ate = 1, lista = { o("sucata", 4, 1, 3), o("m38", 1, 3, 6), o("remedio", 0.6) } },
	cofre = { vazio = 0.05, ate = 3, volta = 900, lista = { o("kit", 2), o("soro", 2), o("m9", 1.5, 12, 24), o("m762", 1.2, 10, 20), o("granada", 0.5), o("antibiotico", 1.5, 1, 2) } },
	-- fábrica, ferro-velho e galpões
	ferramentas = { vazio = 0.15, ate = 3, lista = { o("sucata", 4, 2, 4), o("reparo", 1.6), o("pano", 1.5, 1, 3), o("lanterna", 0.4), o("m12", 0.5, 2, 5), o("galao", 0.8) } },
	pecas = { vazio = 0.15, ate = 2, lista = { o("sucata", 5, 3, 6), o("reparo", 1.5), o("pano", 1, 1, 3), o("lenha", 1.2, 1, 3), o("agua", 0.7), o("gasolina", 0.8), o("galao", 0.6) } },
	papelao = { vazio = 0.3, ate = 2 }, -- qualquer coisa do jogo
}

local rng = Random.new()
local function sortear(c: Conteudo): { { id: string, qtd: number } }
	local r: { { id: string, qtd: number } } = {}
	if rng:NextNumber() < c.vazio then return r end
	local ja: { [string]: boolean } = {}
	for _ = 1, rng:NextInteger(1, c.ate) do
		local id, qtd = "", 0
		local lista = c.lista
		if lista then
			local total = 0
			for _, x in lista do total += x.peso end
			local n = rng:NextNumber(0, total)
			for _, x in lista do
				n -= x.peso
				id, qtd = x.id, rng:NextInteger(x.min, x.max)
				if n <= 0 then break end
			end
		else
			id, qtd = Itens.sortear(rng)
		end
		if not ja[id] then
			ja[id] = true
			table.insert(r, { id = id, qtd = qtd })
		end
	end
	return r
end

local Vasculhar = {}

-- devolve o que fazer quando o móvel terminou de abrir e quando começou a fechar
function Vasculhar.novo(a: Moveis.Abre, quadro: CFrame): ((j: Player?) -> (), () -> ())
	local c = CONTEUDO[a.tipo or ""]
	local lugares = a.itens
	if not c or not lugares then
		if a.tipo then warn(`[Vasculhar] não sei o que tem em "{a.tipo}"`) end
		return function() end, function() end
	end
	local dentro: { { id: string, qtd: number } }? = nil
	local vazioEm = 0 -- quando levaram a última coisa
	local mostrando: { BasePart } = {}
	local function esconder()
		for _, b in mostrando do b:Destroy() end
		table.clear(mostrando)
	end
	return function(j: Player?)
		esconder()
		local d: { { id: string, qtd: number } } = dentro or {}
		if not dentro or #d == 0 and os.clock() - vazioEm > (c.volta or Config.MOVEL_VOLTA) then
			d = sortear(c)
			dentro = d
			if #d == 0 then vazioEm = os.clock() end
		end
		if #d == 0 then
			if j then Inventario.aviso(j, "NÃO TEM NADA AÍ") end
			return
		end
		for k, x in table.clone(d) do
			local cf = lugares[(k - 1) % #lugares + 1]
			table.insert(mostrando, Inventario.itemGuardado(quadro * cf, x.id, x.qtd, a.tam or 0.8, a.nome, function(resto: number)
				x.qtd = resto
				if resto > 0 then return end
				local i = table.find(d, x)
				if i then table.remove(d, i) end
				if #d == 0 then vazioEm = os.clock() end
			end))
		end
	end, esconder
end

return Vasculhar
