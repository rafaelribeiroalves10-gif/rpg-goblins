--!strict
-- Controles da escopeta de quem joga: clique atira (manda só a mira), R recarrega, HUD de cartuchos, coice na câmera.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local evAtirar = Remotes:WaitForChild("Atirar") :: RemoteEvent
local evRecarregar = Remotes:WaitForChild("Recarregar") :: RemoteEvent

local Escopeta = {}
local jogador = Players.LocalPlayer
local mouse = jogador:GetMouse()
local TAG = "Escopeta"

local hud: ScreenGui
local cartuchos: { Frame } = {}
local estadoTxt: TextLabel
local empunhada: Tool? = nil
local ligadas: { [Tool]: boolean } = {}
local ultimo = 0
local conexoesHud: { RBXScriptConnection } = {}

local function criarHud()
	hud = Instance.new("ScreenGui")
	hud.Name = "Municao"
	hud.ResetOnSpawn = false
	hud.Enabled = false
	local caixa = Instance.new("Frame")
	caixa.AnchorPoint = Vector2.new(1, 1)
	caixa.Position = UDim2.new(1, -76, 1, -16)
	caixa.Size = UDim2.fromOffset(Config.ESCOPETA_CAPACIDADE * 20 + 12, 64)
	caixa.BackgroundColor3 = Color3.fromRGB(24, 21, 18)
	caixa.BackgroundTransparency = 0.2
	caixa.Parent = hud
	local borda = Instance.new("UIStroke")
	borda.Color = Color3.fromRGB(74, 63, 51)
	borda.Thickness = 2
	borda.Parent = caixa
	-- cada cartucho: corpo vermelho + base de latão (em blocos)
	for i = 1, Config.ESCOPETA_CAPACIDADE do
		local c = Instance.new("Frame")
		c.BorderSizePixel = 0
		c.Size = UDim2.fromOffset(14, 30)
		c.Position = UDim2.fromOffset(8 + (i - 1) * 20, 8)
		c.BackgroundColor3 = Color3.fromRGB(176, 40, 32)
		c.Parent = caixa
		local base = Instance.new("Frame")
		base.BorderSizePixel = 0
		base.Size = UDim2.new(1, 0, 0, 8)
		base.Position = UDim2.new(0, 0, 1, -8)
		base.BackgroundColor3 = Color3.fromRGB(201, 162, 58)
		base.Parent = c
		cartuchos[i] = c
	end
	estadoTxt = Instance.new("TextLabel")
	estadoTxt.BackgroundTransparency = 1
	estadoTxt.Position = UDim2.fromOffset(8, 42)
	estadoTxt.Size = UDim2.new(1, -16, 0, 18)
	estadoTxt.Font = Enum.Font.Arcade
	estadoTxt.TextSize = 16
	estadoTxt.TextXAlignment = Enum.TextXAlignment.Left
	estadoTxt.TextColor3 = Color3.fromRGB(217, 199, 163)
	estadoTxt.Text = ""
	estadoTxt.Parent = caixa
	hud.Parent = jogador:WaitForChild("PlayerGui")
end

local function atualizarHud()
	local t = empunhada
	if not t then return end
	local mun = t:GetAttribute("Municao") :: number? or 0
	for i, c in cartuchos do
		c.BackgroundTransparency = if i <= mun then 0 else 0.85
		local base = c:FindFirstChildOfClass("Frame")
		if base then base.BackgroundTransparency = c.BackgroundTransparency end
	end
	estadoTxt.Text = if t:GetAttribute("Recarregando") then "RECARREGANDO" elseif mun == 0 then "VAZIA - R" else "R RECARREGA"
end

-- coice: levanta a câmera um pouco e volta
local function coice()
	local t0 = os.clock()
	local nome = "CoiceEscopeta"
	RunService:BindToRenderStep(nome, Enum.RenderPriority.Camera.Value + 1, function()
		local e = os.clock() - t0
		if e > 0.25 then
			RunService:UnbindFromRenderStep(nome)
			return
		end
		local cam = workspace.CurrentCamera
		local f = if e < 0.04 then e / 0.04 else 1 - (e - 0.04) / 0.21
		cam.CFrame *= CFrame.Angles(0.06 * f, (math.random() - 0.5) * 0.01 * f, 0)
	end)
end

local function tentarAtirar()
	local t = empunhada
	if not t then return end
	local agora = os.clock()
	if agora - ultimo < Config.ESCOPETA_CADENCIA then return end
	if (t:GetAttribute("Municao") :: number? or 0) <= 0 then
		evRecarregar:FireServer()
		return
	end
	ultimo = agora
	evAtirar:FireServer(mouse.Hit.Position)
	coice()
end

local function equipar(t: Tool)
	empunhada = t
	mouse.Icon = "rbxasset://textures/GunCursor.png"
	mouse.TargetFilter = workspace:FindFirstChild("Motos")
	hud.Enabled = true
	table.insert(conexoesHud, t:GetAttributeChangedSignal("Municao"):Connect(atualizarHud))
	table.insert(conexoesHud, t:GetAttributeChangedSignal("Recarregando"):Connect(atualizarHud))
	atualizarHud()
	ContextActionService:BindAction("RecarregarEscopeta", function(_, estado)
		if estado == Enum.UserInputState.Begin then evRecarregar:FireServer() end
		return Enum.ContextActionResult.Sink
	end, true, Enum.KeyCode.R, Enum.KeyCode.ButtonX)
	ContextActionService:SetTitle("RecarregarEscopeta", "R")
end

local function guardar()
	empunhada = nil
	mouse.Icon = ""
	hud.Enabled = false
	for _, c in conexoesHud do c:Disconnect() end
	table.clear(conexoesHud)
	ContextActionService:UnbindAction("RecarregarEscopeta")
end

local function ligar(t: Instance)
	if not t:IsA("Tool") or not CollectionService:HasTag(t, TAG) or ligadas[t] then return end
	ligadas[t] = true
	t.Equipped:Connect(function() equipar(t) end)
	t.Unequipped:Connect(guardar)
	t.Activated:Connect(tentarAtirar)
	t.Destroying:Connect(function()
		ligadas[t] = nil
		if empunhada == t then guardar() end
	end)
end

local function observar(pasta: Instance)
	for _, f in pasta:GetChildren() do ligar(f) end
	pasta.ChildAdded:Connect(ligar)
end

function Escopeta.start()
	criarHud()
	observar(jogador:WaitForChild("Backpack"))
	jogador.CharacterAdded:Connect(function(char)
		guardar()
		observar(char)
		observar(jogador:WaitForChild("Backpack"))
	end)
	if jogador.Character then observar(jogador.Character) end
end

return Escopeta
