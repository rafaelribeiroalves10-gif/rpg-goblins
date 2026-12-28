--!strict
-- Inventário do jogador (decidido NO SERVIDOR): uma lista de espaços, cada um com uma pilha de um item.
-- Começa com INVENTARIO_ESPACOS espaços e o kit INVENTARIO_INICIAL; a mochila nas costas soma MOCHILA_ESPACOS.
-- Itens ficam espalhados pelo mapa em pilhas (segurar E para pegar o que couber), zumbis às vezes deixam alguma coisa,
-- e o jogador pode usar (bandagem, comida, granada) ou largar uma pilha no chão.
-- MUNIÇÃO: vai primeiro para os porta-carregadores do cinto e do colete (Shared/Bolsos); aqui só fica o que sobra. A
-- recarga gasta dos bolsos e eles se completam sozinhos com o que tiver na mochila.
-- O cliente só lê: o servidor publica o inventário em atributos do Player ("Inventario" em JSON e "InventarioEspacos").
-- Morreu: perde tudo e renasce com o kit inicial.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Itens = require(Shared.Itens)
local Bolsos = require(Shared.Bolsos)
local BolsosModelo = require(Shared.BolsosModelo)
local Aparencia = require(Shared.Aparencia)
local Corpo = require(Shared.Corpo)
local PredioModelo = require(Shared.PredioModelo)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Brilho = require(ServerScriptService.Server.Util.Brilho)
local LootRaro = require(Shared.LootRaro)
local Rede = require(script.Parent.Rede)
local Personagens = require(script.Parent.Personagens)
local Coletes = require(script.Parent.Coletes)
local Sobrevivencia = require(script.Parent.Sobrevivencia)
local Porte = require(script.Parent.Porte)
local Armas = require(script.Parent.Armas)
local Vida = require(script.Parent.Vida)

local Inventario = {}

export type Espaco = { id: string, qtd: number } -- id "" = vazio
local dados: { [Player]: { Espaco } } = {}
local bolsos: { [Player]: { Bolsos.Bolso } } = {}
local pastaLoot: Folder
local rng = Random.new()

-- ===================== espaços =====================
function Inventario.espacos(char: Model?): number
	return Config.INVENTARIO_ESPACOS + (if char and char:GetAttribute("Mochila") then Config.MOCHILA_ESPACOS else 0)
		+ (if char and char:GetAttribute("Cinto") then Config.CINTO_ESPACOS else 0)
		+ (if char then char:GetAttribute("RoupaBolsos") :: number? or 0 else 0) -- bolsos das roupas
end

-- calibres das armas que o jogador tem (na mão, na barra ou guardadas)
local function calibres(j: Player): { [string]: boolean }
	local r: { [string]: boolean } = {}
	for _, lugar in { j.Character, j:FindFirstChildOfClass("Backpack"), j:FindFirstChild("ArmasGuardadas") } :: { Instance? } do
		if not lugar then continue end
		for _, t in lugar:GetChildren() do
			local cal = t:IsA("Tool") and (Config.MUNICAO :: any)[t:GetAttribute("Tipo")]
			if cal then r[cal] = true end
		end
	end
	return r
end

-- carregadores aparecendo nos bolsos cheios (só refaz quando um bolso enche, esvazia ou muda de calibre)
local function desenharBolsos(char: Model, lista: { Bolsos.Bolso })
	local ass = ""
	for _, b in lista do ass ..= b.lugar .. b.id .. "," end
	local antiga = char:FindFirstChild("Carregadores")
	if antiga and antiga:GetAttribute("Assinatura") == ass then return end
	if antiga then antiga:Destroy() end
	if not Corpo.tronco(char) then return end
	local pasta = Instance.new("Folder")
	pasta.Name = "Carregadores"
	pasta:SetAttribute("Assinatura", ass)
	Corpo.vestir(char, "Torso", BolsosModelo.montar(lista), Aparencia.LIMITES.tronco.min, Aparencia.LIMITES.tronco.max, pasta, Caixas.criar)
	pasta.Parent = char
end

local function publicar(j: Player)
	local inv = dados[j]
	if not inv then return end
	local bs = bolsos[j] or {}
	Bolsos.arrumar(bs, inv, calibres(j), function(id) return Itens.POR_ID[id].pilha end)
	j:SetAttribute("Bolsos", HttpService:JSONEncode(bs))
	if j.Character then desenharBolsos(j.Character, bs) end
	j:SetAttribute("Inventario", HttpService:JSONEncode(inv))
	j:SetAttribute("InventarioEspacos", #inv)
end

function Inventario.aviso(j: Player, texto: string)
	Rede.para(j, "AvisoInventario", texto)
end

-- deixa o número de espaços igual ao que o jogador pode carregar agora (chamado quando pega a mochila)
function Inventario.atualizarEspacos(j: Player)
	local inv = dados[j]
	if not inv then return end
	local cap = Inventario.espacos(j.Character)
	while #inv < cap do table.insert(inv, { id = "", qtd = 0 }) end
	while #inv > cap do
		-- perdeu espaço (tirou a roupa com bolsos, por exemplo): o que estava ali cai no chão, não some
		local e = table.remove(inv)
		local raiz = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
		if e and e.id ~= "" and raiz and raiz:IsA("BasePart") then
			Inventario.largarNoChao(raiz.Position + raiz.CFrame.LookVector * 3, e.id, e.qtd)
			local d = Itens.POR_ID[e.id]
			Inventario.aviso(j, `SEM ESPAÇO: {string.upper(if d then d.nome else e.id)} CAIU NO CHÃO`)
		end
	end
	publicar(j)
end

-- guarda até `qtd` de `id`: completa as pilhas que já existem e depois ocupa espaços vazios.
-- Devolve quanto coube.
function Inventario.adicionar(j: Player, id: string, qtd: number): number
	if id == "granada" then -- arma: vai para o corpo (ou para a mão), nunca para o inventário
		return Porte.pegarArma(j, "granada", qtd)
	end
	local inv = dados[j]
	local d = Itens.POR_ID[id]
	if not inv or not d or qtd <= 0 then return 0 end
	local falta = Bolsos.por(bolsos[j] or {}, id, qtd) -- munição: primeiro os porta-carregadores
	for _, e in inv do
		if falta <= 0 then break end
		if e.id == id and e.qtd < d.pilha then
			local n = math.min(falta, d.pilha - e.qtd)
			e.qtd += n
			falta -= n
		end
	end
	for _, e in inv do
		if falta <= 0 then break end
		if e.id == "" then
			local n = math.min(falta, d.pilha)
			e.id, e.qtd = id, n
			falta -= n
		end
	end
	if falta < qtd then publicar(j) end
	return qtd - falta
end

-- tira a pilha inteira do espaço `i` (para guardar em outro lugar: sistema Bau); nil = espaço vazio
function Inventario.tirar(j: Player, i: number): (string?, number)
	local inv = dados[j]
	local e = inv and inv[i]
	if not e or e.id == "" then return nil, 0 end
	local id, qtd = e.id, e.qtd
	e.id, e.qtd = "", 0
	publicar(j)
	return id, qtd
end

-- tira 1 do espaço `i`
local function gastar(j: Player, i: number)
	local e = dados[j][i]
	e.qtd -= 1
	if e.qtd <= 0 then e.id, e.qtd = "", 0 end
	publicar(j)
end

function Inventario.contar(j: Player, id: string): number
	local n = Bolsos.contar(bolsos[j] or {}, id)
	local inv: { Espaco } = dados[j] or {}
	for _, e in inv do
		if e.id == id then n += e.qtd end
	end
	return n
end

-- quanto de `id` ainda cabe (pilhas incompletas + espaços vazios)
function Inventario.cabe(j: Player, id: string): number
	local inv = dados[j]
	local d = Itens.POR_ID[id]
	if not inv or not d then return 0 end
	local n = 0
	for _, e in inv do
		if e.id == id then n += d.pilha - e.qtd elseif e.id == "" then n += d.pilha end
	end
	return n
end

-- tira `qtd` de `id` (das últimas pilhas para as primeiras); false se não tinha tudo (aí não tira nada)
function Inventario.remover(j: Player, id: string, qtd: number): boolean
	local inv = dados[j]
	if not inv or Inventario.contar(j, id) < qtd then return false end
	local falta = Bolsos.tirar(bolsos[j] or {}, id, qtd)
	for i = #inv, 1, -1 do
		local e = inv[i]
		if falta <= 0 then break end
		if e.id == id then
			local n = math.min(falta, e.qtd)
			e.qtd -= n
			falta -= n
			if e.qtd <= 0 then e.id, e.qtd = "", 0 end
		end
	end
	publicar(j)
	return true
end

-- pôs, tirou ou quebrou o cinto/colete: muda a lista de bolsos. O que estava num bolso que sumiu vai para os outros,
-- para a mochila ou, sem lugar, para o chão
local function mudarBolsos(j: Player, char: Model)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local velhos = bolsos[j]
	if j.Character ~= char or not velhos or not hum or hum.Health <= 0 then return end
	local novos = Bolsos.novos(char:GetAttribute("Cinto") == true, (char:GetAttribute("Colete") :: number? or 0) > 0)
	if #novos == #velhos and (#novos == 0 or novos[1].lugar == velhos[1].lugar) then return end -- o colete só levou dano
	local sobra: { Bolsos.Bolso } = {}
	for _, v in velhos do
		local achou = false
		for _, n in novos do
			if n.lugar == v.lugar then
				n.id, n.qtd = v.id, v.qtd
				achou = true
			end
		end
		if not achou and v.id ~= "" then table.insert(sobra, v) end
	end
	bolsos[j] = novos
	local raiz = char:FindFirstChild("HumanoidRootPart")
	for _, v in sobra do
		local resto = v.qtd - Inventario.adicionar(j, v.id, v.qtd)
		if resto > 0 and raiz and raiz:IsA("BasePart") then
			Inventario.largarNoChao(raiz.Position + raiz.CFrame.LookVector * 3, v.id, resto)
			Inventario.aviso(j, `SEM ESPAÇO: {string.upper(Itens.POR_ID[v.id].nome)} CAIU NO CHÃO`)
		end
	end
	publicar(j)
end

local function kitInicial(j: Player, char: Model)
	local inv: { Espaco } = {}
	bolsos[j] = Bolsos.novos(char:GetAttribute("Cinto") == true, (char:GetAttribute("Colete") :: number? or 0) > 0)
	for _, n in { "Cinto", "Colete" } do char:GetAttributeChangedSignal(n):Connect(function() mudarBolsos(j, char) end) end
	task.spawn(function() -- pegou arma: a munição dela passa na frente nos bolsos
		local barra = j:WaitForChild("Backpack", 10)
		if barra then barra.ChildAdded:Connect(function() task.defer(publicar, j) end) end
	end)
	for _ = 1, Inventario.espacos(char) do table.insert(inv, { id = "", qtd = 0 }) end
	dados[j] = inv
	for _, par in Config.INVENTARIO_INICIAL do
		Inventario.adicionar(j, par.id, par.qtd)
	end
	publicar(j)
end

-- ===================== pilhas no chão =====================
local function chaoEm(pos: Vector3): Vector3
	local rp = RaycastParams.new()
	rp.IgnoreWater = true
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ignorar: { Instance } = { pastaLoot }
	for _, nome in { "Zumbis", "Motos", "Granadas" } do
		local f = workspace:FindFirstChild(nome)
		if f then table.insert(ignorar, f) end
	end
	for _, p in Players:GetPlayers() do
		if p.Character then table.insert(ignorar, p.Character) end
	end
	rp.FilterDescendantsInstances = ignorar
	local res = workspace:Raycast(pos + Vector3.new(0, 40, 0), Vector3.new(0, -80, 0), rp)
	return if res then res.Position else Vector3.new(pos.X, 0, pos.Z)
end

-- exato: põe a pilha exatamente em `pos` (dentro de prédio, em cima de balcão); aoAcabar: chamado quando pegam tudo
local criarPilha: (pos: Vector3, id: string, qtd: number, volta: boolean, some: number?, exato: boolean?, aoAcabar: (() -> ())?, nivel: string?) -> ()

local function pilhaAleatoria(perto: boolean)
	local p = Vector3.zero
	for _ = 1, 10 do -- fora dos prédios (dentro das paredes ninguém acharia)
		local ang = rng:NextNumber(0, math.pi * 2)
		local dist = if perto then rng:NextNumber(10, 30) else rng:NextNumber(30, Config.LOOT_RAIO)
		p = Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist)
		if not PredioModelo.dentro(p, 3) then break end
	end
	local id, qtd = Itens.sortear(rng)
	criarPilha(p, id, qtd, true, nil)
end

criarPilha = function(pos: Vector3, id: string, qtd: number, volta: boolean, some: number?, exato: boolean?, aoAcabar: (() -> ())?, nivel: string?)
	local d = Itens.POR_ID[id]
	if not d then return end
	local chao = if exato then pos else chaoEm(pos)
	local base = Instance.new("Part")
	base.Name = "Item_" .. id
	base.CanQuery = false -- tiro e mira passam pela caixa invisível do item
	base.Anchored = true
	base.CanCollide = false
	base.CanTouch = false
	base.Transparency = 1
	base.Size = Vector3.new(1.4, 0.8, 1.4)
	base.CFrame = CFrame.new(chao + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local quadro = base.CFrame * CFrame.new(0, -0.4, 0)
	local esc = Vector3.one * d.escala
	for _, cx in d.caixas() do Caixas.criar(cx, quadro, esc, base, base).Anchored = true end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = if nivel then LootRaro.NOME[nivel] or "No chão" else "No chão"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	local resto = qtd
	local function texto() prompt.ActionText = `Pegar {d.nome}` .. (if resto > 1 then ` x{resto}` else "") end
	texto()
	prompt.Parent = base
	prompt.Triggered:Connect(function(j: Player)
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 or resto <= 0 then return end
		local coube = Inventario.adicionar(j, id, resto)
		if coube <= 0 then
			if id ~= "granada" then Inventario.aviso(j, "INVENTÁRIO CHEIO") end -- a granada já avisou o motivo
			return
		end
		resto -= coube
		if id ~= "granada" then
			Inventario.aviso(j, `+{coube} {string.upper(d.nome)}` .. (if resto > 0 then " (O RESTO NÃO COUBE)" else ""))
		end
		if resto > 0 then
			texto()
			return
		end
		base:Destroy()
		if aoAcabar then
			aoAcabar()
		elseif volta then
			task.delay(Config.LOOT_VOLTA, pilhaAleatoria, false)
		end
	end)
	base.Parent = pastaLoot
	if nivel then Brilho.por(base, nivel) end
	if some then Debris:AddItem(base, some) end
end

-- pilha que sempre volta no mesmo ponto (farmácia, telhado): pegaram tudo, `volta` s depois nasce outra
function Inventario.pilhaFixa(pos: Vector3, sortear: () -> (string, number), volta: number)
	local id, qtd = sortear()
	criarPilha(pos, id, qtd, false, nil, true, function()
		task.delay(volta, Inventario.pilhaFixa, pos, sortear, volta)
	end)
end

-- pilha que some sozinha depois de um tempo (o que não coube no craft, por exemplo)
function Inventario.largarNoChao(pos: Vector3, id: string, qtd: number)
	criarPilha(pos, id, qtd, false, Config.ITEM_LARGADO_SOME)
end

-- pilha no ponto exato (do lado de um carro, embaixo do elevado: sem procurar o chão de cima para baixo)
function Inventario.pilhaAqui(pos: Vector3, id: string, qtd: number, some: number?)
	criarPilha(pos, id, qtd, false, some or Config.ITEM_LARGADO_SOME, true)
end

-- uma coisa dentro de um móvel aberto (sistema Vasculhar): encolhe para caber em `tam` studs. aoPegar recebe o que sobrou
function Inventario.itemGuardado(cf: CFrame, id: string, qtd: number, tam: number, onde: string, aoPegar: (number) -> ()): BasePart
	local base = Instance.new("Part")
	base.Name = "Item_" .. id
	base.Anchored = true
	base.CanCollide, base.CanQuery, base.CanTouch = false, false, false
	base.Transparency = 1
	base.Size = Vector3.one * 0.4
	base.CFrame = cf
	base.Parent = pastaLoot
	local d = Itens.POR_ID[id]
	if not d then return base end
	local a, b = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, cx in d.caixas() do
		a = a:Min(cx.o)
		b = b:Max(cx.o + cx.s)
	end
	local t = b - a
	local esc = math.min(d.escala, tam / math.max(t.X, t.Y, t.Z))
	local q = cf * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0) * CFrame.new(-Vector3.new((a.X + b.X) / 2, a.Y, (a.Z + b.Z) / 2) * esc)
	for _, cx in d.caixas() do Caixas.criar(cx, q, Vector3.one * esc, base, base).Anchored = true end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = onde
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	local resto = qtd
	local function texto() prompt.ActionText = `Pegar {d.nome}` .. (if resto > 1 then ` x{resto}` else "") end
	texto()
	prompt.Triggered:Connect(function(j: Player)
		local hum = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 or resto <= 0 then return end
		local coube = Inventario.adicionar(j, id, resto)
		if coube <= 0 then
			if id ~= "granada" then Inventario.aviso(j, "INVENTÁRIO CHEIO") end
			return
		end
		resto -= coube
		if id ~= "granada" then Inventario.aviso(j, `+{coube} {string.upper(d.nome)}` .. (if resto > 0 then " (O RESTO NÃO COUBE)" else "")) end
		aoPegar(resto)
		if resto > 0 then texto() else base:Destroy() end
	end)
	prompt.Parent = base
	return base
end

-- zumbi morto às vezes deixa alguma coisa onde caiu
function Inventario.soltarLoot(pos: Vector3)
	if rng:NextNumber() > Config.LOOT_ZUMBI then return end
	local id, qtd = Itens.sortear(rng)
	criarPilha(pos, id, qtd, false, Config.ITEM_LARGADO_SOME)
end

-- ===================== loot raro dos ninhos =====================
-- um prêmio raro/épico no chão, no ponto exato (item do inventário ou arma já com acessórios)
function Inventario.premioRaro(pos: Vector3, s: LootRaro.Sorteado)
	if s.arma then
		Porte.armaRara(pos, s.arma, s.acc, s.nivel)
	elseif s.id then
		criarPilha(pos, s.id, s.qtd, false, Config.RARO_SOME, true, nil, s.nivel)
	end
end

local function avisarPerto(pos: Vector3, raio: number, texto: string)
	for _, p in Players:GetPlayers() do
		local raiz = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if raiz and raiz:IsA("BasePart") and (raiz.Position - pos).Magnitude <= raio then Inventario.aviso(p, texto) end
	end
end

-- o esconderijo que o grupo do ninho guardava: caixote trancado (segurar E para arrombar). Abriu: os prêmios
-- saem em volta, com brilho da cor do nível. Some sozinho depois de RARO_SOME s se ninguém abrir.
-- `caixa`: em vez do esconderijo, os suprimentos da onda (Systems/Ondas)
export type CaixaOnda = { nome: string, premios: number, epico: number, garantido: boolean }
function Inventario.esconderijo(pos: Vector3, grande: boolean, caixa: CaixaOnda?): BasePart
	local base = Instance.new("Part")
	base.Name = "Esconderijo"
	base.Anchored = true
	base.CanCollide = false
	base.CanTouch = false
	base.Transparency = 1
	base.Size = Vector3.new(3.4, 1.8, 2.2)
	local giro = rng:NextNumber(0, math.pi * 2)
	base.CFrame = CFrame.new(pos + Vector3.new(0, 0.9, 0)) * CFrame.Angles(0, giro, 0)
	local quadro = base.CFrame * CFrame.new(0, -0.9, 0)
	local blocos = Instance.new("Model")
	blocos.Name = "Blocos"
	blocos.Parent = base
	for _, cx in LootRaro.fechado() do Caixas.criar(cx, quadro, Vector3.one, base, blocos).Anchored = true end
	-- a caixa é sólida (dá para subir e se esconder atrás)
	local solido = Instance.new("Part")
	solido.Name = "Solido"
	solido.Anchored = true
	solido.Transparency = 1
	solido.Size = Vector3.new(3.2, 1.6, 2)
	solido.CFrame = quadro * CFrame.new(0, 0.8, 0)
	solido.Parent = base
	local luz = Instance.new("PointLight")
	luz.Color = LootRaro.COR.epico
	luz.Range = 9
	luz.Brightness = 1.2
	luz.Shadows = false
	luz.Parent = base
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = if caixa then "Abrir" else "Arrombar"
	prompt.ObjectText = if caixa then caixa.nome else "Esconderijo do ninho"
	prompt.HoldDuration = Config.ESCONDERIJO_ABRIR
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	local aberto = false
	prompt.Triggered:Connect(function(j: Player)
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if aberto or not hum or hum.Health <= 0 then return end
		aberto = true
		prompt:Destroy()
		blocos:ClearAllChildren()
		for _, cx in LootRaro.aberto() do Caixas.criar(cx, quadro, Vector3.one, base, blocos).Anchored = true end
		local faixa: { number } = if grande then Config.ESCONDERIJO_GRANDE else Config.ESCONDERIJO_PEQUENO
		local premios = if caixa then LootRaro.sortear(rng, caixa.premios, caixa.epico, caixa.garantido) else LootRaro.sortear(rng, rng:NextInteger(faixa[1], faixa[2]),
			if grande then Config.RARO_EPICO_GRANDE else Config.RARO_EPICO_PEQUENO, grande and rng:NextNumber() < Config.RARO_EPICO_GARANTIDO)
		local nomes: { string } = {}
		for k, s in premios do
			-- em volta da caixa, na frente e dos lados (atrás fica a tampa)
			local a = giro + math.pi / 2 + (k - (#premios + 1) / 2) * 0.9
			local onde = pos + Vector3.new(math.cos(a) * 2.4, 0, -math.sin(a) * 2.4)
			Inventario.premioRaro(onde, s)
			local nome = if s.arma then string.upper(s.arma) elseif s.id and Itens.POR_ID[s.id] then string.upper(Itens.POR_ID[s.id].nome) else "?"
			table.insert(nomes, (if s.nivel == "epico" then "★" else "") .. nome)
		end
		avisarPerto(pos, 40, (if caixa then "SUPRIMENTOS: " else "ESCONDERIJO: ") .. table.concat(nomes, ", "))
		luz.Enabled = false
		Debris:AddItem(base, Config.RARO_SOME)
	end)
	base.Parent = pastaLoot
	Debris:AddItem(base, Config.RARO_SOME)
	if caixa then return base end
	avisarPerto(pos, Config.NINHO_ATIVA, if grande then "NINHO LIMPO: TEM UM ESCONDERIJO NA RUÍNA" else "NINHO LIMPO: ACHOU UM ESCONDERIJO")
	return base
end

-- ===================== usar e largar =====================
-- usos especiais definidos por outros sistemas (ex.: a metralhadora se instala na viatura); true = gastou o item
local usos: { [string]: (Player, Model) -> boolean } = {}
function Inventario.definirUso(id: string, f: (Player, Model) -> boolean)
	usos[id] = f
end

-- `qual` = número do espaço, ou o id de um item, ou "cura" (atalho H: a melhor cura que tiver para o momento)
local function usar(j: Player, qual: any)
	local inv = dados[j]
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not inv or not char or not hum or hum.Health <= 0 then return end
	local i: number? = nil
	if typeof(qual) == "number" and qual == math.floor(qual) and qual >= 1 and qual <= #inv then
		i = qual
	elseif typeof(qual) == "string" then
		if qual == "cura" then
			local melhor = Vida.melhorCura(char, function(id) return Inventario.contar(j, id) > 0 end)
			if not melhor then
				Inventario.aviso(j, "SEM BANDAGEM, ANALGÉSICO OU KIT")
				return
			end
			qual = melhor
		end
		for k, e in inv do
			if e.id == qual then
				i = k
				break
			end
		end
		if not i then
			local d = Itens.POR_ID[qual]
			Inventario.aviso(j, if d then `SEM {string.upper(d.nome)}` else "SEM ESSE ITEM")
			return
		end
	end
	if not i then return end
	local e = inv[i]
	local d = Itens.POR_ID[e.id]
	if not d then return end
	if not d.usavel then
		Inventario.aviso(j, if d.encaixe then "INSTALE NA ABA ARMAS"
			elseif d.calibre then "MUNIÇÃO: É GASTA NA RECARGA (R)"
			else `{string.upper(d.nome)} É MATERIAL`)
		return
	end
	if d.fome then -- comida: mata a fome (com a animação de comer)
		if (char:GetAttribute("Fome") :: number? or 100) >= 99 then
			Inventario.aviso(j, "SEM FOME")
			return
		end
		if Sobrevivencia.comer(j, char, d.fome, d.sede or 0, d.id) then gastar(j, i) end
	elseif usos[e.id] then
		if usos[e.id](j, char) then gastar(j, i) end
	elseif Vida.ehCura(e.id) then -- bandagem, analgésico, kit
		if Vida.tratar(j, char, e.id) then gastar(j, i) end
	elseif e.id == "reparo" then
		if not Coletes.consertar(char, Config.REPARO_COLETE, Config.REPARO_CAPACETE) then
			Inventario.aviso(j, "NADA PARA CONSERTAR (VISTA COLETE OU CAPACETE)")
			return
		end
		gastar(j, i)
		Inventario.aviso(j, "COLETE E CAPACETE CONSERTADOS")
	elseif d.bebe or e.id == "agua" then
		if (char:GetAttribute("Sede") :: number? or 100) >= 99 then
			Inventario.aviso(j, "SEM SEDE")
			return
		end
		if Sobrevivencia.beber(j, char, d.bebe or Config.AGUA_GARRAFA, "garrafa", d.energia) then gastar(j, i) end
	end
end

-- larga a pilha inteira do espaço `i` no chão, na frente do jogador
local function largar(j: Player, i: any)
	local inv = dados[j]
	local char = j.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	if not inv or not raiz or not raiz:IsA("BasePart") then return end
	if typeof(i) ~= "number" or i ~= math.floor(i) or i == 0 or i > #inv then return end
	local e: Espaco? = if i < 0 then (bolsos[j] or {})[-i] else inv[i] -- negativo: porta-carregador
	if not e or e.id == "" then return end
	local id, qtd = e.id, e.qtd
	e.id, e.qtd = "", 0
	publicar(j)
	criarPilha(raiz.Position + raiz.CFrame.LookVector * 3, id, qtd, false, Config.ITEM_LARGADO_SOME)
end

function Inventario.init()
	pastaLoot = Instance.new("Folder")
	pastaLoot.Name = "Itens"
	pastaLoot.Parent = workspace
	Rede.on("UsarItem", 0.25, usar)
	Rede.on("LargarItem", 0.25, largar)
	Personagens.aoNascer(kitInicial)
	-- a recarga das armas gasta a munição do inventário
	Armas.definirMunicao(function(j: Player, id: string): number
		return Inventario.contar(j, id)
	end, function(j: Player, id: string, n: number): number
		local k = math.min(n, Inventario.contar(j, id))
		if k > 0 then Inventario.remover(j, id, k) end
		return k
	end)
	Players.PlayerRemoving:Connect(function(j)
		dados[j] = nil
		bolsos[j] = nil
	end)
end

function Inventario.start()
	-- algumas pilhas perto do nascimento e o resto espalhado
	for k = 1, Config.LOOT_NO_MAPA do pilhaAleatoria(k <= 6) end
	-- munição das armas que ficam perto do nascimento (Glock e fuzil), para dar para começar
	criarPilha(Vector3.new(-6, 0, 14), "m9", 15, true, nil)
	criarPilha(Vector3.new(18, 0, 10), "m762", 20, true, nil)
	criarPilha(Vector3.new(-18, 0, -14), "m9", 10, true, nil)
end

return Inventario
