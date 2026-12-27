--!strict
-- Genética do sobrevivente: características (genes) sorteadas que viram bônus pequenos. Só definições e contas puras
-- (sem serviços do Roblox): quem sorteia, guarda e aplica é o servidor (Systems/Genetica); o cliente só desenha.
--   Cada jogador tem GENES espaços, sem repetir característica. Rolar troca todos os genes sem trava e gasta 1 rolagem,
--   mais 1 por gene travado. A chance da raridade é sempre a de CHANCES: cada raridade tem pelo menos GENES
--   características, então nunca falta uma livre para sortear.
--   Bônus iguais somam, até o teto do efeito (EFEITOS). Só há bônus: sem gene, todo fator é 1.
local Genetica = {}

Genetica.GENES = 3
Genetica.VERSAO = 1 -- formato salvo no DataStore
Genetica.ROLAGENS_INICIO = 3 -- de graça, para quem joga pela primeira vez
Genetica.ROLAGENS_MAX = 99
Genetica.ROLAGENS_ONDA = 1 -- sobreviveu à onda (vivo quando amanhece)
Genetica.ROLAGENS_LIMPA = 1 -- a mais, se a onda foi limpa
Genetica.PRESENCA_MINIMA = 60 -- segundos em jogo para ganhar a rolagem da onda

-- da mais comum à mais rara; as chances (%) somam 100
export type Raridade = { id: string, nome: string, chance: number, cor: string }
Genetica.RARIDADES = {
	{ id = "comum", nome = "COMUM", chance = 50, cor = "c4b394" },
	{ id = "incomum", nome = "INCOMUM", chance = 27, cor = "8fa556" },
	{ id = "rara", nome = "RARA", chance = 14, cor = "4f8fc4" },
	{ id = "epica", nome = "ÉPICA", chance = 7, cor = "a070c0" },
	{ id = "lendaria", nome = "LENDÁRIA", chance = 2, cor = "d8a23c" },
} :: { Raridade }

-- o que cada efeito faz: sinal +1 aumenta (vida, dano) e -1 diminui (gasto, chance); teto = máximo somado, em %
export type Efeito = { sinal: number, teto: number, texto: string }
Genetica.EFEITOS = {
	vida = { sinal = 1, teto = 25, texto = "+%d%% de vida máxima" },
	regen = { sinal = 1, teto = 25, texto = "A vida volta sozinha %d%% mais rápido" },
	cura = { sinal = 1, teto = 25, texto = "Itens de cura curam %d%% a mais" },
	velocidade = { sinal = 1, teto = 10, texto = "Anda e corre %d%% mais rápido" },
	folegoVolta = { sinal = 1, teto = 25, texto = "O fôlego volta %d%% mais rápido" },
	folegoGasto = { sinal = -1, teto = 25, texto = "Correr e pular gastam %d%% menos fôlego" },
	rolar = { sinal = -1, teto = 25, texto = "Rolar gasta %d%% menos fôlego" },
	fome = { sinal = -1, teto = 25, texto = "A fome cai %d%% mais devagar" },
	sede = { sinal = -1, teto = 25, texto = "A sede cai %d%% mais devagar" },
	clima = { sinal = -1, teto = 25, texto = "Calor e frio pesam %d%% menos" },
	golpe = { sinal = 1, teto = 25, texto = "+%d%% de dano com faca e machado" },
	mordida = { sinal = -1, teto = 25, texto = "Mordidas e cortes machucam %d%% menos" },
	sangra = { sinal = -1, teto = 25, texto = "%d%% menos chance de sangrar" },
	infecta = { sinal = -1, teto = 25, texto = "Mordida: %d%% menos chance de infectar" },
	infecAvanca = { sinal = -1, teto = 25, texto = "A infecção piora %d%% mais devagar" },
	faro = { sinal = -1, teto = 25, texto = "Zumbis soltos só te percebem %d%% mais perto" },
} :: { [string]: Efeito }

export type Gene = { id: string, nome: string, raridade: string, efeitos: { [string]: number } } -- efeitos em %
Genetica.LISTA = {
	{ id = "estomago", nome = "ESTÔMAGO DE AVESTRUZ", raridade = "comum", efeitos = { fome = 5 } },
	{ id = "cacto", nome = "CORPO DE CACTO", raridade = "comum", efeitos = { sede = 5 } },
	{ id = "pulmao", nome = "PULMÃO LIMPO", raridade = "comum", efeitos = { folegoVolta = 5 } },
	{ id = "osso", nome = "OSSO DURO", raridade = "comum", efeitos = { vida = 5 } },
	{ id = "clima", nome = "SANGUE MORNO", raridade = "incomum", efeitos = { clima = 10 } },
	{ id = "estivador", nome = "BRAÇO DE ESTIVADOR", raridade = "incomum", efeitos = { golpe = 8 } },
	{ id = "coagula", nome = "SANGUE GROSSO", raridade = "incomum", efeitos = { sangra = 10 } },
	{ id = "couro", nome = "PELE DE COURO", raridade = "rara", efeitos = { mordida = 10 } },
	{ id = "cicatriza", nome = "CICATRIZA FÁCIL", raridade = "rara", efeitos = { cura = 12 } },
	{ id = "gato", nome = "REFLEXO DE GATO", raridade = "rara", efeitos = { rolar = 15 } },
	{ id = "sangueRuim", nome = "SANGUE RUIM", raridade = "epica", efeitos = { infecta = 18 } },
	{ id = "fantasma", nome = "PASSO DE FANTASMA", raridade = "epica", efeitos = { faro = 18 } },
	{ id = "boi", nome = "CORAÇÃO DE BOI", raridade = "epica", efeitos = { vida = 15 } },
	{ id = "imune", nome = "IMUNIDADE RARA", raridade = "lendaria", efeitos = { infecta = 25, infecAvanca = 25 } },
	{ id = "corredor", nome = "CORREDOR NATO", raridade = "lendaria", efeitos = { velocidade = 8, folegoGasto = 20 } },
	{ id = "fenix", nome = "FÊNIX", raridade = "lendaria", efeitos = { vida = 20, regen = 25 } },
} :: { Gene }

Genetica.POR_ID = {} :: { [string]: Gene }
local porRaridade: { [string]: { Gene } } = {}
for _, r in Genetica.RARIDADES do porRaridade[r.id] = {} end
for _, g in Genetica.LISTA do
	Genetica.POR_ID[g.id] = g
	table.insert(porRaridade[g.raridade], g)
end

function Genetica.raridade(id: string): Raridade
	for _, r in Genetica.RARIDADES do
		if r.id == id then return r end
	end
	return Genetica.RARIDADES[1]
end

-- efeito com o número, uma linha para cada (ordem fixa)
function Genetica.descricao(id: string): string
	local g = Genetica.POR_ID[id]
	if not g then return "" end
	local linhas: { string } = {}
	for nome, v in g.efeitos do table.insert(linhas, string.format(Genetica.EFEITOS[nome].texto, v)) end
	table.sort(linhas)
	return table.concat(linhas, "\n")
end

-- ===================== estado de um jogador =====================
-- genes: sempre GENES espaços, "" = vazio
export type Estado = { genes: { string }, rolagens: number }

function Genetica.novo(): Estado
	return { genes = table.create(Genetica.GENES, ""), rolagens = Genetica.ROLAGENS_INICIO }
end

-- lê o que veio do DataStore. nil = não dá para usar (formato estranho ou de uma versão mais nova): NÃO sobrescrever
function Genetica.lerSalvo(bruto: any): Estado?
	if bruto == nil then return Genetica.novo() end -- nunca jogou
	if type(bruto) ~= "table" or type(bruto.genes) ~= "table" then return nil end
	if type(bruto.versao) ~= "number" or bruto.versao > Genetica.VERSAO then return nil end
	local n = bruto.rolagens
	if type(n) ~= "number" or n ~= n then return nil end
	local e = Genetica.novo()
	e.rolagens = math.clamp(math.floor(n), 0, Genetica.ROLAGENS_MAX)
	for i = 1, Genetica.GENES do
		local id = bruto.genes[i]
		if type(id) == "string" and Genetica.POR_ID[id] and not table.find(e.genes, id) then e.genes[i] = id end
	end
	return e
end

function Genetica.paraSalvar(e: Estado): any
	return { versao = Genetica.VERSAO, genes = table.clone(e.genes), rolagens = e.rolagens }
end

function Genetica.ganhar(e: Estado, quantas: number)
	e.rolagens = math.clamp(e.rolagens + quantas, 0, Genetica.ROLAGENS_MAX)
end

-- travas pedidas pelo cliente (qualquer coisa) -> só as que valem: `true` num espaço que tem gene
function Genetica.travas(genes: { string }, pedido: any): ({ boolean }, number)
	local r, n = table.create(Genetica.GENES, false), 0
	if type(pedido) ~= "table" then return r, n end
	for i = 1, Genetica.GENES do
		if pedido[i] == true and genes[i] ~= "" then
			r[i] = true
			n += 1
		end
	end
	return r, n
end

function Genetica.custo(travados: number): number
	return 1 + travados
end

-- um gene novo que não esteja em `usados`; `acaso()` devolve um número em [0, 1)
local function sortear(usados: { [string]: boolean }, acaso: () -> number): string
	local r, soma = acaso() * 100, 0
	local escolhida = Genetica.RARIDADES[1].id
	for _, x in Genetica.RARIDADES do
		soma += x.chance
		if r < soma then
			escolhida = x.id
			break
		end
	end
	local livres: { string } = {}
	for _, g in porRaridade[escolhida] do
		if not usados[g.id] then table.insert(livres, g.id) end
	end
	return livres[math.min(#livres, math.floor(acaso() * #livres) + 1)]
end

-- rola: muda `e` e devolve o custo; ou nil e o motivo, sem mudar nada
function Genetica.rolar(e: Estado, pedido: any, acaso: () -> number): (number?, string?)
	local travas, n = Genetica.travas(e.genes, pedido)
	if n >= Genetica.GENES then return nil, "DESTRAVE PELO MENOS UM GENE" end
	local custo = Genetica.custo(n)
	if e.rolagens < custo then return nil, "FALTAM ROLAGENS" end
	local usados: { [string]: boolean } = {}
	for i = 1, Genetica.GENES do
		if travas[i] then usados[e.genes[i]] = true end
	end
	local novos = table.clone(e.genes)
	for i = 1, Genetica.GENES do
		if not travas[i] then
			local id = sortear(usados, acaso)
			usados[id] = true
			novos[i] = id
		end
	end
	e.genes = novos
	e.rolagens -= custo
	return custo, nil
end

-- ===================== efeitos =====================
-- multiplicador de cada efeito que muda (o que não aparece vale 1); sempre calculado do zero, então nunca acumula
function Genetica.fatores(genes: { string }): { [string]: number }
	local soma: { [string]: number } = {}
	for _, id in genes do
		local g = Genetica.POR_ID[id]
		if g then
			for nome, v in g.efeitos do soma[nome] = (soma[nome] or 0) + v end
		end
	end
	local r: { [string]: number } = {}
	for nome, v in soma do
		local ef = Genetica.EFEITOS[nome]
		r[nome] = 1 + ef.sinal * math.min(v, ef.teto) / 100
	end
	return r
end

-- lê o multiplicador de um personagem (o servidor publica como atributo "Gene_<efeito>"); sem gene, ou zumbi: 1
function Genetica.fator(char: any, efeito: string): number
	return if char then char:GetAttribute("Gene_" .. efeito) or 1 else 1
end

return Genetica
