--!strict
-- HUD: vida, vigor, nível/XP e ouro (montado por código, escala em qualquer tela) + avisos no centro
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Shared.Net)
local Types = require(ReplicatedStorage.Shared.Types)

local HUD = {}
local eu = Players.LocalPlayer
local gui: ScreenGui
local barras: {[string]: Frame} = {}
local textos: {[string]: TextLabel} = {}
local aviso: TextLabel

local VINHO, OURO = Color3.fromRGB(28, 15, 22), Color3.fromRGB(201, 162, 74)

local function barra(nome: string, y: number, cor: Color3, alt: number)
	local fundo = Instance.new("Frame")
	fundo.Name = nome
	fundo.Position = UDim2.new(0, 96, 0, y)
	fundo.Size = UDim2.new(0, 230, 0, alt)
	fundo.BackgroundColor3 = VINHO
	fundo.BorderSizePixel = 0
	fundo.Parent = gui
	local borda = Instance.new("UIStroke")
	borda.Color = OURO
	borda.Thickness = 1.5
	borda.Parent = fundo
	local enche = Instance.new("Frame")
	enche.Size = UDim2.new(1, 0, 1, 0)
	enche.BackgroundColor3 = cor
	enche.BorderSizePixel = 0
	enche.Parent = fundo
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 1, 0)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.5
	t.Parent = fundo
	barras[nome], textos[nome] = enche, t
end

local function ajusta(nome: string, v: number, m: number, txt: string)
	barras[nome].Size = UDim2.new(math.clamp(v / math.max(1, m), 0, 1), 0, 1, 0)
	textos[nome].Text = txt
end

function HUD.aviso(titulo: string, sub: string?)
	aviso.Text = titulo .. (sub and ("\n" .. sub) or "")
	aviso.TextTransparency = 0
	aviso.TextStrokeTransparency = 0.3
	task.delay(2.5, function()
		TweenService:Create(aviso, TweenInfo.new(0.6), {TextTransparency = 1, TextStrokeTransparency = 1}):Play()
	end)
end

function HUD.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "HUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.Parent = eu:WaitForChild("PlayerGui")
	local escala = Instance.new("UIScale")
	escala.Parent = gui
	local cam = workspace.CurrentCamera
	local function reescala() escala.Scale = math.clamp(cam.ViewportSize.Y / 720, 0.6, 1.2) end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(reescala)
	reescala()

	local nivel = Instance.new("TextLabel")
	nivel.Name = "Nivel"
	nivel.Position = UDim2.new(0, 12, 0, 12)
	nivel.Size = UDim2.new(0, 76, 0, 76)
	nivel.BackgroundColor3 = VINHO
	nivel.Font = Enum.Font.GothamBlack
	nivel.TextScaled = true
	nivel.TextColor3 = OURO
	nivel.Text = "1"
	nivel.Parent = gui
	local s = Instance.new("UIStroke")
	s.Color = OURO
	s.Thickness = 2
	s.Parent = nivel
	textos.nivel = nivel
	barra("vida", 14, Color3.fromRGB(200, 40, 60), 22)
	barra("vigor", 42, Color3.fromRGB(110, 190, 80), 14)
	barra("xp", 62, Color3.fromRGB(92, 160, 255), 10)
	local ouro = Instance.new("TextLabel")
	ouro.Position = UDim2.new(0, 96, 0, 76)
	ouro.Size = UDim2.new(0, 120, 0, 20)
	ouro.BackgroundTransparency = 1
	ouro.Font = Enum.Font.GothamBold
	ouro.TextScaled = true
	ouro.TextXAlignment = Enum.TextXAlignment.Left
	ouro.TextColor3 = Color3.fromRGB(255, 210, 63)
	ouro.Text = "0 ouro"
	ouro.Parent = gui
	textos.ouro = ouro

	aviso = Instance.new("TextLabel")
	aviso.AnchorPoint = Vector2.new(0.5, 0)
	aviso.Position = UDim2.new(0.5, 0, 0.18, 0)
	aviso.Size = UDim2.new(0, 520, 0, 70)
	aviso.BackgroundTransparency = 1
	aviso.Font = Enum.Font.GothamBlack
	aviso.TextScaled = true
	aviso.TextColor3 = OURO
	aviso.TextTransparency = 1
	aviso.TextStrokeTransparency = 1
	aviso.Parent = gui
end

function HUD.start()
	Net.evento("Estado").OnClientEvent:Connect(function(e: Types.Estado)
		textos.nivel.Text = tostring(e.nivel)
		ajusta("vigor", e.vigor, e.vigorMax, "")
		ajusta("xp", e.xp, e.xpProx, ("XP %d / %d"):format(e.xp, e.xpProx))
		textos.ouro.Text = e.ouro .. " ouro"
	end)
	Net.evento("Aviso").OnClientEvent:Connect(function(t: string, s: string?) HUD.aviso(t, s) end)
	local function personagem(c: Model)
		local h = c:WaitForChild("Humanoid") :: Humanoid
		local function atualiza() ajusta("vida", h.Health, h.MaxHealth, ("%d / %d"):format(math.ceil(h.Health), h.MaxHealth)) end
		h.HealthChanged:Connect(atualiza)
		h:GetPropertyChangedSignal("MaxHealth"):Connect(atualiza)
		atualiza()
		h.Died:Connect(function() HUD.aviso("Você caiu...", "Voltando à praça") end)
	end
	if eu.Character then task.spawn(personagem, eu.Character) end
	eu.CharacterAdded:Connect(personagem)
	HUD.aviso("Pedravale", "Derrote goblins ao norte para subir de nível")
end

return HUD
