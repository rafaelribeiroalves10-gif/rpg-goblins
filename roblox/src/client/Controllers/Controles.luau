--!strict
-- Controles: atacar (clique / botão na tela / tecla F) e esquivar (Q ou Shift esquerdo / botão na tela).
-- O cliente só pede; o servidor confere vigor e recarga. A esquiva só dá o impulso quando o servidor autoriza.
local Players = game:GetService("Players")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)

local Controles = {}
local eu = Players.LocalPlayer
local remAtacar: RemoteEvent
local remEsquivar: RemoteEvent
local ultimoAtk = 0

local function golpeVisual()
	-- balanço rápido do braço/ferramenta: por enquanto só um leve avanço do corpo
	local c = eu.Character
	local raiz = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if raiz then raiz.AssemblyLinearVelocity += raiz.CFrame.LookVector * 12 end
end

local function atacar(_: string, estado: Enum.UserInputState): Enum.ContextActionResult
	if estado ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
	if os.clock() - ultimoAtk < Config.Heroi.recargaAtaque then return Enum.ContextActionResult.Sink end
	ultimoAtk = os.clock()
	remAtacar:FireServer()
	golpeVisual()
	return Enum.ContextActionResult.Sink
end

local function esquivar(_: string, estado: Enum.UserInputState): Enum.ContextActionResult
	if estado ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
	remEsquivar:FireServer()
	return Enum.ContextActionResult.Sink
end

local function impulso()
	local c = eu.Character
	local raiz = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not raiz or not h then return end
	local dir = h.MoveDirection.Magnitude > 0.1 and h.MoveDirection or raiz.CFrame.LookVector
	raiz.AssemblyLinearVelocity = Vector3.new(dir.X, 0, dir.Z).Unit * Config.Heroi.esquivaImpulso + Vector3.new(0, 8, 0)
end

function Controles.init()
	remAtacar = Net.evento("Atacar")
	remEsquivar = Net.evento("Esquivar")
end

function Controles.start()
	ContextActionService:BindAction("Atacar", atacar, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.F, Enum.KeyCode.ButtonR2)
	ContextActionService:BindAction("Esquivar", esquivar, true, Enum.KeyCode.Q, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonB)
	ContextActionService:SetTitle("Atacar", "Atacar")
	ContextActionService:SetTitle("Esquivar", "Rolar")
	if UserInputService.TouchEnabled then
		ContextActionService:SetPosition("Atacar", UDim2.new(1, -150, 1, -150))
		ContextActionService:SetPosition("Esquivar", UDim2.new(1, -230, 1, -90))
	end
	remEsquivar.OnClientEvent:Connect(impulso)
end

return Controles
