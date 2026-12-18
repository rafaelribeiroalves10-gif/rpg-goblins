--!strict
-- Colete balístico: o jogador veste na caixa de suprimentos perto do nascimento (segurar E).
-- Todo dano em jogador passa por Coletes.dano: o colete segura parte dele (bala só no tronco), ganha furos e,
-- quando a durabilidade acaba, as fivelas soltam e ele cai no chão.
-- Atributos no personagem: Colete (durabilidade que resta) e ColeteMax (os clientes mostram no HUD).
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ColeteModelo = require(Shared.ColeteModelo)
local Aparencia = require(Shared.Aparencia)
local Caixas = require(ServerScriptService.Server.Util.Caixas)

local Coletes = {}

export type TipoDano = "bala" | "explosao" | "corte" | "mordida" | "outro"

local GIRO = CFrame.Angles(0, math.pi, 0)
local rng = Random.new()
local ultimaPegada: { [Player]: number } = {}

-- quadro do espaço de pixels do tronco (o mesmo das roupas em VisualR6)
local function quadroTronco(tronco: BasePart): (CFrame, Vector3)
	local L = Aparencia.LIMITES.tronco
	local esc = tronco.Size / (L.max - L.min)
	return tronco.CFrame * GIRO * CFrame.new(-(L.min + L.max) / 2 * esc), esc
end

local function vestir(char: Model)
	local tronco = char:FindFirstChild("Torso")
	if not tronco or not tronco:IsA("BasePart") then return end
	local antigo = char:FindFirstChild("Colete")
	if antigo then antigo:Destroy() end
	local pasta = Instance.new("Folder")
	pasta.Name = "Colete"
	local quadro, esc = quadroTronco(tronco)
	for _, cx in ColeteModelo.montar().colete do Caixas.criar(cx, quadro, esc, tronco, pasta) end
	pasta.Parent = char
	char:SetAttribute("ColeteMax", Config.COLETE_DURABILIDADE)
	char:SetAttribute("Colete", Config.COLETE_DURABILIDADE)
end

-- furo de bala/estilhaço: miolo escuro com fiapos claros em volta, num lugar sorteado do colete
local function furar(char: Model, n: number)
	local tronco = char:FindFirstChild("Torso")
	local pasta = char:FindFirstChild("Colete")
	if not tronco or not tronco:IsA("BasePart") or not pasta then return end
	if #pasta:GetChildren() > 140 then return end -- já está todo furado
	local quadro, esc = quadroTronco(tronco)
	for _ = 1, n do
		local f = ColeteModelo.FUROS[rng:NextInteger(1, #ColeteModelo.FUROS)]
		local x, y = rng:NextNumber(f[1], f[2]), rng:NextNumber(f[3], f[4])
		local z = f[5] + (if f[6] > 0 then 0 else -0.08)
		Caixas.criar({ o = Vector3.new(x - 0.15, y - 0.15, z), s = Vector3.new(0.9, 0.9, 0.08), c = Color3.fromHex("#9a9277"), mat = Enum.Material.Fabric }, quadro, esc, tronco, pasta)
		Caixas.criar({ o = Vector3.new(x, y, z + 0.02 * f[6]), s = Vector3.new(0.6, 0.6, 0.08), c = Color3.fromHex("#141412"), mat = Enum.Material.Fabric }, quadro, esc, tronco, pasta)
	end
end

-- acabou a durabilidade: o colete cai inteiro no chão (cópia física) e some depois de um tempo
local function quebrar(char: Model)
	char:SetAttribute("Colete", 0)
	local pasta = char:FindFirstChild("Colete")
	if not pasta then return end
	local m = Instance.new("Model")
	m.Name = "ColeteQuebrado"
	local tronco = char:FindFirstChild("Torso")
	local primeira: BasePart? = nil
	if tronco and tronco:IsA("BasePart") then -- caixa invisível do tamanho do tronco para ele cair e deitar no chão
		local base = Instance.new("Part")
		base.Size = tronco.Size + Vector3.new(0.2, 0, 0.6)
		base.CFrame = tronco.CFrame
		base.Transparency = 1
		base.CanQuery = false
		base.Parent = m
		primeira = base
	end
	for _, p in pasta:GetChildren() do
		if not p:IsA("BasePart") then continue end
		local c = p:Clone()
		for _, f in c:GetChildren() do f:Destroy() end
		c.CFrame = p.CFrame
		c.Massless = true
		c.CanCollide = false
		c.Parent = m
		if primeira then
			local w = Instance.new("WeldConstraint")
			w.Part0 = primeira
			w.Part1 = c
			w.Parent = c
		else
			primeira = c
			c.Massless = false
			c.CanCollide = true
		end
	end
	pasta:Destroy()
	m.Parent = workspace
	if primeira then
		primeira.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-3, 3), 6, rng:NextNumber(-3, 3))
		primeira.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(-4, 4), rng:NextNumber(-4, 4))
	end
	Debris:AddItem(m, 20)
end

local PROTEGIDAS = { Torso = true, HumanoidRootPart = true }

-- aplica `dano` no humanoide passando pelo colete (se houver). `parte` = onde a bala pegou (só tiros).
-- Devolve quanto o colete segurou.
function Coletes.dano(hum: Humanoid, dano: number, tipo: TipoDano, parte: BasePart?): number
	if dano <= 0 or hum.Health <= 0 then return 0 end
	local char = hum.Parent
	local resto = if char and char:IsA("Model") then char:GetAttribute("Colete") :: number? or 0 else 0
	local fator = (Config.COLETE_ABSORVE :: any)[tipo] :: number? or 0
	if tipo == "bala" and parte and not PROTEGIDAS[parte.Name] then
		fator = 0 -- cabeça, braço ou perna: o colete não ajuda
	end
	local segurado = 0
	if char and char:IsA("Model") and resto > 0 and fator > 0 then
		local desgaste = (Config.COLETE_DESGASTE :: any)[tipo] :: number? or 1
		segurado = math.min(dano * fator, resto / desgaste)
		resto -= segurado * desgaste
		if tipo == "bala" then furar(char, 1) elseif tipo == "explosao" then furar(char, 3) end
		if resto <= 0.5 then quebrar(char) else char:SetAttribute("Colete", resto) end
	end
	hum:TakeDamage(dano - segurado)
	return segurado
end

-- caixa de suprimentos com o colete dobrado em cima e o aviso "segure E"
local function criarCaixa()
	local base = Instance.new("Part")
	base.Name = "CaixaSuprimentos"
	base.Anchored = true
	base.Size = Vector3.new(3.6, 1.6, 2.2)
	base.Transparency = 1
	base.CFrame = CFrame.lookAt(Config.COLETE_CAIXA + Vector3.new(0, 0.8, 0), Vector3.new(0, 0.8, 0))
	local esc = Vector3.one * 0.1
	local quadro = base.CFrame * CFrame.new(0, -0.8, 0) * GIRO -- frente do modelo virada para o nascimento
	local visual = Instance.new("Folder")
	visual.Name = "Visual"
	visual.Parent = base
	for _, cx in ColeteModelo.caixa() do
		local p = Caixas.criar(cx, quadro, esc, base, visual)
		p.Anchored = true
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Vestir colete balístico"
	prompt.ObjectText = "Caixa de suprimentos"
	prompt.HoldDuration = 1.2
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	prompt.Triggered:Connect(function(j: Player)
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then return end
		local agora = os.clock()
		if (char:GetAttribute("Colete") :: number? or 0) >= Config.COLETE_DURABILIDADE then return end -- já está com um inteiro
		local espera = Config.COLETE_ESPERA - (agora - (ultimaPegada[j] or -math.huge))
		if espera > 0 then
			char:SetAttribute("ColeteEspera", math.ceil(espera) + rng:NextNumber(0, 0.5)) -- o HUD avisa quanto falta (muda sempre)
			return
		end
		ultimaPegada[j] = agora
		vestir(char)
	end)
	base.Parent = workspace
end

function Coletes.init()
	criarCaixa()
	Players.PlayerRemoving:Connect(function(j) ultimaPegada[j] = nil end)
end

return Coletes
