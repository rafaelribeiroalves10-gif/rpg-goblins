--!strict
-- Coisas comuns aos bonecos quadrados (sobreviventes em R15, zumbis em R6):
-- criar o rig com cabeça em cubo e colar as "caixas" em pixels em cada parte do corpo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Aparencia = require(Shared.Aparencia)
local Config = require(Shared.Config)
local Types = require(Shared.Types)
local Corpo = require(Shared.Corpo)
local Caixas = require(ServerScriptService.Server.Util.Caixas)

local VisualR6 = {}


export type Cores = { cabeca: Color3, bracos: Color3, tronco: Color3, pernas: Color3 }

-- R6 sem acessórios/roupas, cabeça trocada por um cubo de CABECA_STUDS
function VisualR6.criarRig(): Model
	local desc = Instance.new("HumanoidDescription")
	local m = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
	for _, d in m:GetDescendants() do
		if d:IsA("Accessory") or d:IsA("Clothing") or d:IsA("ShirtGraphic") or d:IsA("Decal") then
			d:Destroy()
		end
	end
	local cabeca = m:FindFirstChild("Head")
	if cabeca and cabeca:IsA("BasePart") then
		for _, f in cabeca:GetChildren() do
			if f:IsA("SpecialMesh") or f:IsA("Decal") then f:Destroy() end
		end
		cabeca.Size = Vector3.one * Config.CABECA_STUDS
	end
	local tronco = m:FindFirstChild("Torso")
	local pescoco = tronco and tronco:FindFirstChild("Neck")
	if pescoco and pescoco:IsA("Motor6D") then
		pescoco.C1 = CFrame.new(0, -Config.CABECA_STUDS / 2, 0) * pescoco.C1.Rotation
	end
	return m
end

-- R15 em blocos, com as medidas do R6 quadrado: as animações padrão do Roblox (R15) funcionam nele
function VisualR6.criarRigR15(): Model
	-- o modelo do Roblox só empresta o script "Animate"; se não vier, o jogo põe o padrão sozinho ao nascer
	local ok, base = pcall(function() return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15) end)
	local m = Instance.new("Model")
	local C = Config.CABECA_STUDS
	local partes: { [string]: Part } = {}
	local function parte(nome: string, tam: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Name = nome
		p.Size = tam
		p.CFrame = CFrame.new(pos)
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = m
		partes[nome] = p
	end
	parte("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0))
	partes.HumanoidRootPart.Transparency = 1
	parte("Head", Vector3.one * C, Vector3.new(0, 4 + C / 2, 0))
	local onde = { Torso = Vector3.new(0, 3, 0), ["Right Arm"] = Vector3.new(1.5, 3, 0), ["Left Arm"] = Vector3.new(-1.5, 3, 0), ["Right Leg"] = Vector3.new(0.5, 1, 0), ["Left Leg"] = Vector3.new(-0.5, 1, 0) } :: { [string]: Vector3 }
	for nome, pos in onde do
		for _, s in Corpo.SEGMENTOS[nome] do
			parte(s.nome, Vector3.new(Corpo.TAMANHO[nome].X, s.alto, 1), pos + Vector3.new(0, s.y, 0))
		end
	end
	for _, j in Corpo.JUNTAS do
		local mt = Instance.new("Motor6D")
		mt.Name = j[1]
		mt.Part0, mt.Part1 = partes[j[2]], partes[j[3]]
		mt.C0 = CFrame.new(j[4])
		mt.C1 = CFrame.new(if j[1] == "Neck" then Vector3.new(0, -C / 2, 0) else j[5])
		mt.Parent = partes[j[3]]
	end
	for _, l in { "Right", "Left" } do -- onde a ferramenta encaixa: na ponta da mão, como no R6
		local a = Instance.new("Attachment")
		a.Name = l .. "GripAttachment"
		a.CFrame = CFrame.new(0, -0.15, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
		a.Parent = partes[l .. "Hand"]
	end
	m.PrimaryPart = partes.HumanoidRootPart
	local animar = if ok then base:FindFirstChild("Animate") else nil
	if animar then animar.Parent = m end -- o andar, correr, pular e sentar do R15
	local hum = Instance.new("Humanoid")
	hum.AutomaticScalingEnabled = false
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = 2
	Instance.new("Animator").Parent = hum
	hum.Parent = m
	if ok then base:Destroy() end
	return m
end

local function limites(nome: string, larguraBraco: number): (Vector3, Vector3)
	local L = Aparencia.LIMITES
	if nome == "cabeca" then return L.cabeca.min, L.cabeca.max end
	if nome == "tronco" then return L.tronco.min, L.tronco.max end
	if nome == "pernaE" or nome == "pernaD" then return L.perna.min, L.perna.max end
	local h = larguraBraco / 2
	return Vector3.new(-h, L.braco.min.Y, L.braco.min.Z), Vector3.new(h, L.braco.max.Y, L.braco.max.Z)
end

-- pinta as partes (BodyColors) e cola as caixas; troca a pasta "Visual" antiga se houver
function VisualR6.aplicar(char: Model, partes: Types.Partes, cores: Cores, larguraBraco: number)
	local bc = char:FindFirstChildOfClass("BodyColors")
	if not bc then
		local novo = Instance.new("BodyColors")
		novo.Parent = char
		bc = novo
	end
	assert(bc)
	bc.HeadColor3 = cores.cabeca
	bc.LeftArmColor3 = cores.bracos
	bc.RightArmColor3 = cores.bracos
	bc.TorsoColor3 = cores.tronco
	bc.LeftLegColor3 = cores.pernas
	bc.RightLegColor3 = cores.pernas

	local antigo = char:FindFirstChild("Visual")
	if antigo then antigo:Destroy() end
	local pasta = Instance.new("Folder")
	pasta.Name = "Visual"
	for nome, lista in partes do
		local mn, mx = limites(nome, larguraBraco)
		Corpo.vestir(char, Aparencia.PARTE_R6[nome], lista, mn, mx, pasta, Caixas.criar)
	end
	if Corpo.r15(char) then
		for nome, cor in { Head = cores.cabeca, Torso = cores.tronco, ["Right Arm"] = cores.bracos, ["Left Arm"] = cores.bracos, ["Right Leg"] = cores.pernas, ["Left Leg"] = cores.pernas } :: { [string]: Color3 } do
			for _, p in Corpo.pedacos(char, nome) do p.Color = cor end
		end
		-- cilindro na cor da pele (ou da calça) por dentro do cotovelo e do joelho: tapa o vão quando dobra
		for _, l in { "Right", "Left" } do
			for nome, cor in { [l .. "LowerArm"] = cores.bracos, [l .. "LowerLeg"] = cores.pernas } :: { [string]: Color3 } do
				local p = char:FindFirstChild(nome)
				if p and p:IsA("BasePart") then
					local c = Caixas.criar({ o = Vector3.new(-0.485, -0.135, -0.485), s = Vector3.one * 0.97, c = cor }, p.CFrame, Vector3.one, p, pasta)
					c.Shape = Enum.PartType.Cylinder
				end
			end
		end
	end
	pasta.Parent = char
end

return VisualR6
