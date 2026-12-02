--!strict
-- Números de dano/ouro que sobem e somem
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Shared.Net)
local Types = require(ReplicatedStorage.Shared.Types)

local Efeitos = {}

local function numero(n: Types.Numero)
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.Transparency = 1
	a.Size = Vector3.new(0.2, 0.2, 0.2)
	a.Position = n.pos + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
	a.Parent = Workspace
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(110, 40)
	bb.AlwaysOnTop = true
	bb.Parent = a
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 1, 0)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = n.cor
	t.TextStrokeTransparency = 0.2
	t.Text = n.texto
	t.Parent = bb
	TweenService:Create(a, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = a.Position + Vector3.new(0, 3.5, 0)}):Play()
	TweenService:Create(t, TweenInfo.new(0.9), {TextTransparency = 1, TextStrokeTransparency = 1}):Play()
	Debris:AddItem(a, 1)
end

function Efeitos.start()
	Net.evento("Numero").OnClientEvent:Connect(numero)
end

return Efeitos
