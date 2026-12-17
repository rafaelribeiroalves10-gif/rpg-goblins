--!strict
-- Escopeta: monta a ferramenta em blocos, entrega a cada nascimento e decide os tiros NO SERVIDOR
-- (o cliente só diz para onde está mirando).
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local EscopetaModelo = require(Shared.EscopetaModelo)
local PoseEscopeta = require(Shared.PoseEscopeta)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Rede = require(script.Parent.Rede)
local Personagens = require(script.Parent.Personagens)

local Armas = {}

local GIRO = CFrame.Angles(0, math.pi, 0)
local TAG = "Escopeta"
local rng = Random.new()
local modelo: Tool? = nil
local ultimoTiro: { [Tool]: number } = {}

local function pivo(nome: string, pai: Instance): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = Vector3.one * 0.2
	p.CFrame = CFrame.identity
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Parent = pai
	return p
end

local function junta(nome: string, a: BasePart, b: BasePart)
	local m = Instance.new("Motor6D")
	m.Name = nome
	m.Part0 = a
	m.Part1 = b
	m.Parent = b
end

local function construir(): Tool
	local E = Config.ESCOPETA_ESCALA
	local tool = Instance.new("Tool")
	tool.Name = "Escopeta"
	tool.ToolTip = "Escopeta — clique atira, R recarrega"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = PoseEscopeta.GRIP

	local handle = pivo("Handle", tool)
	handle.Size = Vector3.one * 0.4
	local corpo = pivo("Corpo", tool)
	local bomba = pivo("Bomba", tool)
	junta("JCorpo", handle, corpo)
	junta("JBomba", corpo, bomba)

	-- mão em PEGA, frente para -Z
	local G = E * Config.ESCOPETA_GROSSURA
	local esc = Vector3.new(G, G, E)
	local quadro = GIRO * CFrame.new(-EscopetaModelo.PEGA * esc)
	local visual = Instance.new("Folder")
	visual.Name = "Visual"
	visual.Parent = tool
	local partes = EscopetaModelo.montar()
	for _, cx in partes.corpo do Caixas.criar(cx, quadro, esc, corpo, visual) end
	for _, cx in partes.bomba do Caixas.criar(cx, quadro, esc, bomba, visual) end

	local cano = Instance.new("Attachment")
	cano.Name = "Cano"
	cano.Position = (quadro * CFrame.new(EscopetaModelo.CANO * esc)).Position
	cano.Parent = corpo

	tool:SetAttribute("Municao", Config.ESCOPETA_CAPACIDADE)
	tool:SetAttribute("Recarregando", false)
	CollectionService:AddTag(tool, TAG)
	return tool
end

-- escopeta que o jogador está segurando agora (ou nil)
local function empunhada(j: Player): (Tool?, Model?, Humanoid?)
	local char = j.Character
	if not char then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil, nil, nil end
	local tool = char:FindFirstChildOfClass("Tool")
	if not tool or not CollectionService:HasTag(tool, TAG) then return nil, nil, nil end
	return tool, char, hum
end

local function atirar(j: Player, alvo: any)
	if typeof(alvo) ~= "Vector3" or alvo ~= alvo or alvo.Magnitude > 1e5 then return end
	local tool, char, hum = empunhada(j)
	if not tool or not char or not hum then return end
	local agora = os.clock()
	if agora - (ultimoTiro[tool] or 0) < Config.ESCOPETA_CADENCIA - 0.05 then return end
	local mun = tool:GetAttribute("Municao") :: number? or 0
	if mun <= 0 then return end
	tool:SetAttribute("Recarregando", false) -- atirar interrompe a recarga

	-- origem: boca do cano, se ela estiver perto do corpo (senão usa a cabeça)
	local raiz = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cabeca = char:FindFirstChild("Head") :: BasePart?
	if not raiz or not cabeca then return end
	local corpo = tool:FindFirstChild("Corpo")
	local cano = corpo and corpo:FindFirstChild("Cano")
	local origem = cabeca.Position
	if cano and cano:IsA("Attachment") and (cano.WorldPosition - raiz.Position).Magnitude < 10 then
		origem = cano.WorldPosition
	end
	local dir = alvo - origem
	dir = if dir.Magnitude > 0.1 then dir.Unit else raiz.CFrame.LookVector

	local ignorar: { Instance } = { char }
	local motos = workspace:FindFirstChild("Motos")
	if motos then table.insert(ignorar, motos) end
	local assento = hum.SeatPart
	if assento and assento.Parent then table.insert(ignorar, assento.Parent) end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignorar

	local base = CFrame.lookAt(origem, origem + dir)
	local S, A = Config.ESCOPETA_ESPALHAMENTO, Config.ESCOPETA_ALCANCE
	local pontos: { Vector3 } = {}
	local carne: { boolean } = {}
	local danoPorAlvo: { [Humanoid]: number } = {}
	for _ = 1, Config.ESCOPETA_CHUMBOS do
		local d = (base * CFrame.Angles(rng:NextNumber(-S, S), rng:NextNumber(-S, S), 0)).LookVector
		local res = workspace:Raycast(origem, d * A, params)
		local ponto = if res then res.Position else origem + d * A
		local acertouCarne = false
		if res then
			local m = res.Instance:FindFirstAncestorOfClass("Model")
			local outro = m and m:FindFirstChildOfClass("Humanoid")
			if outro and outro ~= hum and outro.Health > 0 then
				local queda = 1 - 0.6 * math.clamp(res.Distance / A, 0, 1)
				danoPorAlvo[outro] = (danoPorAlvo[outro] or 0) + Config.ESCOPETA_DANO * queda
				acertouCarne = true
			elseif not res.Instance.Anchored then
				res.Instance:ApplyImpulse(d * 8 * res.Instance.AssemblyMass)
			end
		end
		table.insert(pontos, ponto)
		table.insert(carne, acertouCarne)
	end
	for outro, dano in danoPorAlvo do
		outro:TakeDamage(dano)
	end

	ultimoTiro[tool] = agora
	tool:SetAttribute("Municao", mun - 1)
	Rede.todos("EfeitoTiro", j, tool, origem, pontos, carne)
end

local function recarregar(j: Player)
	local tool, char = empunhada(j)
	if not tool or not char then return end
	if tool:GetAttribute("Recarregando") then return end
	if (tool:GetAttribute("Municao") :: number? or 0) >= Config.ESCOPETA_CAPACIDADE then return end
	tool:SetAttribute("Recarregando", true)
	task.spawn(function()
		while true do
			task.wait(Config.ESCOPETA_RECARGA)
			-- parou se atirou, guardou a arma ou morreu
			if not tool:GetAttribute("Recarregando") or tool.Parent ~= char then break end
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then break end
			local mun = (tool:GetAttribute("Municao") :: number? or 0) + 1
			tool:SetAttribute("Municao", mun)
			if mun >= Config.ESCOPETA_CAPACIDADE then break end
		end
		tool:SetAttribute("Recarregando", false)
	end)
end

function Armas.init()
	modelo = construir()
	Rede.on("Atirar", 0.15, atirar)
	Rede.on("Recarregar", 0.4, recarregar)
	Personagens.aoNascer(function(j: Player)
		local mochila = j:WaitForChild("Backpack", 10)
		local m = modelo
		if mochila and m then
			m:Clone().Parent = mochila
		end
	end)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(t)
		if t:IsA("Tool") then ultimoTiro[t] = nil end
	end)
	-- duas mãos a pé; montado na moto volta para a pose de uma mão (o braço fica no padrão do R6)
	RunService.Heartbeat:Connect(function()
		for _, t in CollectionService:GetTagged(TAG) do
			if not t:IsA("Tool") then continue end
			local hum = t.Parent and t.Parent:FindFirstChildOfClass("Humanoid")
			local grip = if hum and hum.Sit then PoseEscopeta.GRIP_UMA_MAO else PoseEscopeta.GRIP
			if t.Grip ~= grip then t.Grip = grip end
		end
	end)
end

return Armas
