--!strict
-- Inventário do jogador (decidido NO SERVIDOR): uma lista de espaços, cada um com uma pilha de um item.
-- Começa com INVENTARIO_ESPACOS espaços e o kit INVENTARIO_INICIAL; a mochila nas costas soma MOCHILA_ESPACOS.
-- Itens ficam espalhados pelo mapa em pilhas (segurar E para pegar o que couber), zumbis às vezes deixam alguma coisa,
-- e o jogador pode usar (bandagem, comida, granada) ou largar uma pilha no chão.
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
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Rede = require(script.Parent.Rede)
local Personagens = require(script.Parent.Personagens)
local Coletes = require(script.Parent.Coletes)
local Sobrevivencia = require(script.Parent.Sobrevivencia)
local Porte = require(script.Parent.Porte)
local Armas = require(script.Parent.Armas)

local Inventario = {}

export type Espaco = { id: string, qtd: number } -- id "" = vazio
local dados: { [Player]: { Espaco } } = {}
local pastaLoot: Folder
local rng = Random.new()

-- ===================== espaços =====================
function Inventario.espacos(char: Model?): number
	return Config.INVENTARIO_ESPACOS + (if char and char:GetAttribute("Mochila") then Config.MOCHILA_ESPACOS else 0)
		+ (if char and char:GetAttribute("Cinto") then Config.CINTO_ESPACOS else 0)
end

local function publicar(j: Player)
	local inv = dados[j]
	if not inv then return end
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
	while #inv > cap do table.remove(inv) end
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
	local falta = qtd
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

-- tira 1 do espaço `i`
local function gastar(j: Player, i: number)
	local e = dados[j][i]
	e.qtd -= 1
	if e.qtd <= 0 then e.id, e.qtd = "", 0 end
	publicar(j)
end

function Inventario.contar(j: Player, id: string): number
	local n = 0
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
	local falta = qtd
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

local function kitInicial(j: Player, char: Model)
	local inv: { Espaco } = {}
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

local criarPilha: (pos: Vector3, id: string, qtd: number, volta: boolean, some: number?) -> ()

local function pilhaAleatoria(perto: boolean)
	local ang = rng:NextNumber(0, math.pi * 2)
	local dist = if perto then rng:NextNumber(10, 30) else rng:NextNumber(30, Config.LOOT_RAIO)
	local id, qtd = Itens.sortear(rng)
	criarPilha(Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist), id, qtd, true, nil)
end

criarPilha = function(pos: Vector3, id: string, qtd: number, volta: boolean, some: number?)
	local d = Itens.POR_ID[id]
	if not d then return end
	local chao = chaoEm(pos)
	local base = Instance.new("Part")
	base.Name = "Item_" .. id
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
	prompt.ObjectText = "No chão"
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
		if volta then task.delay(Config.LOOT_VOLTA, pilhaAleatoria, false) end
	end)
	base.Parent = pastaLoot
	if some then Debris:AddItem(base, some) end
end

-- pilha que some sozinha depois de um tempo (o que não coube no craft, por exemplo)
function Inventario.largarNoChao(pos: Vector3, id: string, qtd: number)
	criarPilha(pos, id, qtd, false, Config.ITEM_LARGADO_SOME)
end

-- zumbi morto às vezes deixa alguma coisa onde caiu
function Inventario.soltarLoot(pos: Vector3)
	if rng:NextNumber() > Config.LOOT_ZUMBI then return end
	local id, qtd = Itens.sortear(rng)
	criarPilha(pos, id, qtd, false, Config.ITEM_LARGADO_SOME)
end

-- ===================== usar e largar =====================
-- atadura branca com mancha de sangue no braço esquerdo (uma por bandagem, até 3, subindo o braço)
local function atadura(char: Model)
	local braco = char:FindFirstChild("Left Arm")
	if not braco or not braco:IsA("BasePart") then return end
	local n = (char:GetAttribute("Ataduras") :: number? or 0) + 1
	if n > 3 then return end
	char:SetAttribute("Ataduras", n)
	local y = -0.55 + (n - 1) * 0.45
	local function faixa(tam: Vector3, pos: Vector3, cor: Color3)
		local p = Instance.new("Part")
		p.Name = "Atadura"
		p.Size = tam
		p.Color = cor
		p.Material = Enum.Material.Fabric
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CFrame = braco.CFrame * CFrame.new(pos)
		local w = Instance.new("Weld")
		w.Part0 = braco
		w.Part1 = p
		w.C0 = CFrame.new(pos)
		w.Parent = p
		p.Parent = braco
	end
	faixa(Vector3.new(1.06, 0.36, 1.06), Vector3.new(0, y, 0), Color3.fromHex("#e9e4d6"))
	faixa(Vector3.new(0.25, 0.2, 0.04), Vector3.new(rng:NextNumber(-0.25, 0.25), y, -0.54), Color3.fromHex("#8a2a20"))
end

-- vida subindo aos poucos (bandagem e comida); "Enfaixando" marca que já está se tratando
local function curar(char: Model, hum: Humanoid, total: number, tempo: number, fim: (() -> ())?)
	char:SetAttribute("Enfaixando", workspace:GetServerTimeNow())
	task.spawn(function()
		local passos = 10
		for _ = 1, passos do
			task.wait(tempo / passos)
			if hum.Health <= 0 or not char.Parent then return end
			hum.Health = math.min(hum.MaxHealth, hum.Health + total / passos)
		end
		char:SetAttribute("Enfaixando", nil)
		if fim then fim() end
	end)
end

-- `qual` = número do espaço, ou o id de um item (atalho: H usa a primeira bandagem)
local function usar(j: Player, qual: any)
	local inv = dados[j]
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not inv or not char or not hum or hum.Health <= 0 then return end
	local i: number? = nil
	if typeof(qual) == "number" and qual == math.floor(qual) and qual >= 1 and qual <= #inv then
		i = qual
	elseif typeof(qual) == "string" then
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
	elseif e.id == "bandagem" then
		if char:GetAttribute("Enfaixando") then return end
		if hum.Health >= hum.MaxHealth then
			Inventario.aviso(j, "VIDA CHEIA")
			return
		end
		gastar(j, i)
		curar(char, hum, Config.BANDAGEM_CURA, Config.BANDAGEM_TEMPO, function() atadura(char) end)
	elseif e.id == "reparo" then
		if not Coletes.consertar(char, Config.REPARO_COLETE, Config.REPARO_CAPACETE) then
			Inventario.aviso(j, "NADA PARA CONSERTAR (VISTA COLETE OU CAPACETE)")
			return
		end
		gastar(j, i)
		Inventario.aviso(j, "COLETE E CAPACETE CONSERTADOS")
	elseif e.id == "agua" then
		if (char:GetAttribute("Sede") :: number? or 100) >= 99 then
			Inventario.aviso(j, "SEM SEDE")
			return
		end
		if Sobrevivencia.beber(j, char, Config.AGUA_GARRAFA, "garrafa") then gastar(j, i) end
	end
end

-- larga a pilha inteira do espaço `i` no chão, na frente do jogador
local function largar(j: Player, i: any)
	local inv = dados[j]
	local char = j.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	if not inv or not raiz or not raiz:IsA("BasePart") then return end
	if typeof(i) ~= "number" or i ~= math.floor(i) or i < 1 or i > #inv then return end
	local e = inv[i]
	if e.id == "" then return end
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
	Players.PlayerRemoving:Connect(function(j) dados[j] = nil end)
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
