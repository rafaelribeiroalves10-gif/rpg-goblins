--!strict
-- Botões de combate do celular: atirar (segure para a automática; arrastar o dedo nele gira a câmera), mirar (toque liga e
-- desliga), recarregar, rolar e deitar. Ficam em volta do botão de pulo do Roblox. Só aparecem os que servem para a arma
-- da mão; somem sentado, se tratando e com alguma tela aberta. Quem manda em cada ação continua sendo o seu módulo.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local ControleArmas = require(script.Parent:WaitForChild("ControleArmas") :: ModuleScript) :: any
local CameraOmbro = require(script.Parent:WaitForChild("CameraOmbro") :: ModuleScript) :: any
local Rolamento = require(script.Parent:WaitForChild("Rolamento") :: ModuleScript) :: any
local Deitar = require(script.Parent:WaitForChild("Deitar") :: ModuleScript) :: any
local evRecarregar = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Recarregar") :: RemoteEvent
local COR = TemaUI.COR

local BotoesCombate = {}
local jogador = Players.LocalPlayer
local GIRO = Vector2.new(0.012, 0.008) -- radianos por pixel arrastado no botão de atirar (um pouco mais firme que o arrasto normal)
-- canto de cima à esquerda, medido do canto de baixo à direita da tela, e o tamanho. Celular / tablet (o pulo é maior lá)
local LUGAR = {
	atirar = { cel = { 190, 104, 76 }, tab = { 310, 215, 114 } },
	mirar = { cel = { 92, 152, 52 }, tab = { 150, 300, 76 } },
	recarregar = { cel = { 196, 160, 48 }, tab = { 316, 296, 70 } },
	rolar = { cel = { 246, 78, 48 }, tab = { 392, 180, 70 } },
	deitar = { cel = { 54, 206, 48 }, tab = { 84, 380, 70 } },
} :: { [string]: { cel: { number }, tab: { number } } }

local gui: ScreenGui
local botoes: { [string]: TextButton } = {}
local dedo: InputObject? = nil -- o dedo que está no botão de atirar
local ultimoPonto = Vector3.zero
local giro = Vector2.zero -- quanto a câmera ainda tem que girar

local function botao(nome: string, icone: string, cor: Color3, px: number): TextButton
	local b = TemaUI.botao(gui, "", cor) :: TextButton
	b.Name = nome
	b.Visible = false
	local pele = b:FindFirstChild("Pele")
	if pele and pele:IsA("ImageLabel") then pele.ImageTransparency = 0.12 end
	local ic = TemaUI.icone(b, icone, UDim2.new(0.5, 0, 0.5, -2), px) :: GuiObject
	ic.ZIndex = 3
	botoes[nome] = b
	return b
end

local function posicionar()
	local v = workspace.CurrentCamera.ViewportSize
	local pequeno = math.min(v.X, v.Y) <= 500 -- a mesma conta do pulo do Roblox
	for nome, b in botoes do
		local l = if pequeno then LUGAR[nome].cel else LUGAR[nome].tab
		b.Position = UDim2.new(1, -l[1], 1, -l[2])
		b.Size = UDim2.fromOffset(l[3], l[3])
	end
end

local function soltar()
	if not dedo then return end
	dedo = nil
	ControleArmas.gatilho(false)
end

local function atualizar()
	local char = jogador.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local livre = char ~= nil and hum ~= nil and hum.Health > 0 and not hum.Sit and not CameraOmbro.telaAberta()
		and char:GetAttribute("Curando") == nil and char:GetAttribute("Comendo") == nil and char:GetAttribute("Bebendo") == nil
	local t = if livre then ControleArmas.arma() else nil
	local fogo = t ~= nil and not t:GetAttribute("Melee") and not t:GetAttribute("Arremesso")
	botoes.atirar.Visible = t ~= nil
	botoes.mirar.Visible = t ~= nil and ControleArmas.temMira()
	botoes.recarregar.Visible = fogo
	botoes.rolar.Visible = livre
	botoes.deitar.Visible = livre
	if fogo and t then -- chama a atenção quando está acabando
		local acabando = (t:GetAttribute("Municao") :: number? or 0) <= (t:GetAttribute("Capacidade") :: number? or 1) * 0.3
		local cor = if acabando then COR.alerta else COR.poeira
		if botoes.recarregar.BackgroundColor3 ~= cor then botoes.recarregar.BackgroundColor3 = cor end
	end
	if not t then soltar() end
end

local function girar()
	if giro == Vector2.zero then return end
	local cam = workspace.CurrentCamera
	local g = giro * GIRO * math.min(1, cam.FieldOfView / 70) -- mirando com zoom: mais devagar
	giro = Vector2.zero
	if cam.CameraType ~= Enum.CameraType.Custom then return end
	local x, y = cam.CFrame:ToOrientation()
	-- a câmera do Roblox parte da direção do quadro anterior, então o giro fica
	cam.CFrame = CFrame.new(cam.CFrame.Position) * CFrame.fromOrientation(math.clamp(x - g.Y, -1.35, 1.35), y - g.X, 0)
end

function BotoesCombate.start()
	if not UserInputService.TouchEnabled or UserInputService.KeyboardEnabled then return end
	gui = Instance.new("ScreenGui")
	gui.Name = "BotoesCombate"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 6 -- por cima da luneta
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local atirar = botao("atirar", "tiro", COR.vermelho, 4)
	botao("mirar", "alvo", COR.poeira, 3).Activated:Connect(function() ControleArmas.alternarMira() end)
	botao("recarregar", "recarga", COR.poeira, 2).Activated:Connect(function() evRecarregar:FireServer() end)
	botao("rolar", "rolar", COR.poeira, 2).Activated:Connect(function() Rolamento.rolar() end)
	botao("deitar", "deitar", COR.poeira, 2).Activated:Connect(function() Deitar.alternar() end)
	atirar.InputBegan:Connect(function(i: InputObject)
		if dedo or i.UserInputType ~= Enum.UserInputType.Touch or i.UserInputState ~= Enum.UserInputState.Begin then return end
		dedo, ultimoPonto = i, i.Position
		ControleArmas.gatilho(true)
	end)
	UserInputService.InputChanged:Connect(function(i: InputObject)
		if i ~= dedo then return end
		local d = i.Position - ultimoPonto
		ultimoPonto = i.Position
		giro += Vector2.new(d.X, d.Y)
	end)
	UserInputService.InputEnded:Connect(function(i: InputObject) if i == dedo then soltar() end end)
	posicionar()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(posicionar)
	gui.Parent = jogador:WaitForChild("PlayerGui")
	RunService:BindToRenderStep("GiroDoTiro", Enum.RenderPriority.Camera.Value + 1, girar)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then return end
		acc = 0
		atualizar()
	end)
end

return BotoesCombate
