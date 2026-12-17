--!strict
-- Coisas comuns aos bonecos R6 quadrados (sobreviventes e zumbis):
-- criar o rig com cabeça em cubo e colar as "caixas" em pixels em cada parte do corpo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Aparencia = require(Shared.Aparencia)
local Config = require(Shared.Config)
local Types = require(Shared.Types)
local Caixas = require(ServerScriptService.Server.Util.Caixas)

local VisualR6 = {}

local GIRO = CFrame.Angles(0, math.pi, 0) -- frente +Z (modelo) -> frente -Z (Roblox)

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
		local parte = char:FindFirstChild(Aparencia.PARTE_R6[nome])
		if parte and parte:IsA("BasePart") then
			local mn, mx = limites(nome, larguraBraco)
			local esc = parte.Size / (mx - mn)
			local quadro = parte.CFrame * GIRO * CFrame.new(-(mn + mx) / 2 * esc)
			for _, cx in lista do
				Caixas.criar(cx, quadro, esc, parte, pasta)
			end
		end
	end
	pasta.Parent = char
end

return VisualR6
