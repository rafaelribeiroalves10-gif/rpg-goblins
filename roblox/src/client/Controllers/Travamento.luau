--!strict
-- Visor do lançador teleguiado (só para quem joga): com o botão de mirar apertado, procura o zumbi mais perto do centro
-- da tela, à vista e a uma distância segura; mantendo ele no quadro por GUIADA_TRAVA s, trava (bipe cada vez mais
-- rápido e quadro vermelho). ControleArmas manda o alvo travado junto com o tiro; o servidor confere tudo de novo.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local CameraOmbro = require(script.Parent:WaitForChild("CameraOmbro") :: ModuleScript) :: any
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any

local Travamento = {}

local jogador = Players.LocalPlayer
local VERDE, AMARELO, VERMELHO = Color3.fromRGB(120, 230, 140), Color3.fromRGB(240, 200, 80), Color3.fromRGB(255, 70, 50)

local gui: ScreenGui
local quadroAlvo: Frame
local estado: TextLabel
local distancia: TextLabel
local cantos: { Frame } = {}
local quer = false
local temMissil = false
local ligado = false
local sensAntes = 1
local alvo: Model? = nil
local progresso = 0
local vistoEm = 0
local proxBusca, proxBipe = 0, 0

local function texto(pos: UDim2, tam: number): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = pos
	t.Size = UDim2.fromOffset(420, tam + 6)
	t.Font = Enum.Font.Arcade
	t.TextSize = tam
	t.TextColor3 = VERDE
	t.TextStrokeTransparency = 0.3
	t.Text = ""
	return t
end

local function traco(pai: Instance, ancora: Vector2, w: UDim, h: UDim, lista: { Frame }?): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.AnchorPoint = ancora
	f.Position = UDim2.fromScale(ancora.X, ancora.Y)
	f.Size = UDim2.new(w, h)
	f.BackgroundColor3 = VERDE
	f.Parent = pai
	if lista then table.insert(lista, f) end
	return f
end

local function criar()
	gui = Instance.new("ScreenGui")
	gui.Name = "VisorTeleguiado"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4
	gui.Enabled = false
	-- véu esverdeado e moldura do visor
	local veu = Instance.new("Frame")
	veu.Size = UDim2.fromScale(1, 1)
	veu.BackgroundColor3 = Color3.fromRGB(20, 60, 30)
	veu.BackgroundTransparency = 0.82
	veu.BorderSizePixel = 0
	veu.Parent = gui
	local moldura = Instance.new("Frame")
	moldura.AnchorPoint = Vector2.new(0.5, 0.5)
	moldura.Position = UDim2.fromScale(0.5, 0.5)
	moldura.Size = UDim2.fromScale(0.72, 0.72)
	moldura.BackgroundTransparency = 1
	moldura.Parent = gui
	quadroAlvo = Instance.new("Frame")
	quadroAlvo.AnchorPoint = Vector2.new(0.5, 0.5)
	quadroAlvo.BackgroundTransparency = 1
	quadroAlvo.Visible = false
	quadroAlvo.Parent = gui
	for _, a in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		traco(moldura, a, UDim.new(0.07, 0), UDim.new(0, 3)); traco(moldura, a, UDim.new(0, 3), UDim.new(0.1, 0))
		traco(quadroAlvo, a, UDim.new(0.3, 0), UDim.new(0, 3), cantos); traco(quadroAlvo, a, UDim.new(0, 3), UDim.new(0.3, 0), cantos)
	end
	estado = texto(UDim2.fromScale(0.5, 0.9), 24)
	estado.Parent = gui
	distancia = texto(UDim2.new(0.5, 0, 1, 14), 16)
	distancia.Parent = quadroAlvo
	gui.Parent = jogador:WaitForChild("PlayerGui")
end

local function soltarAlvo()
	alvo = nil
	progresso = 0
	quadroAlvo.Visible = false
end

local function ligar(v: boolean)
	if v == ligado then return end
	ligado = v
	gui.Enabled = v
	if v then
		sensAntes = UserInputService.MouseDeltaSensitivity
		UserInputService.MouseDeltaSensitivity = sensAntes * 0.5
	else
		UserInputService.MouseDeltaSensitivity = sensAntes
		soltarAlvo()
	end
end

-- botão de mirar com o lançador na mão (ControleArmas)
function Travamento.mirar(liga: boolean, t: Tool?)
	quer = liga
	temMissil = t ~= nil and (t:GetAttribute("Municao") :: number? or 0) > 0
	if not liga then ligar(false) end
end
-- o alvo travado (nil se ainda não travou)
function Travamento.alvo(): Model?
	return if ligado and progresso >= 1 then alvo else nil
end
-- 0 parado, 1 procurando/travando, 2 travado (luzes do visor)
function Travamento.estado(): number
	return if not ligado then 0 elseif progresso >= 1 then 2 else 1
end
function Travamento.tiro()
	temMissil = false
	soltarAlvo()
end

local function raizDe(m: Model?): BasePart?
	if not m or not m.Parent then return nil end
	local h = m:FindFirstChildOfClass("Humanoid")
	local r = m:FindFirstChild("HumanoidRootPart")
	return if h and h.Health > 0 and r and r:IsA("BasePart") then r else nil
end
local function aVista(cam: Camera, m: Model, p: Vector3): boolean
	local rp = RaycastParams.new()
	rp.IgnoreWater = true
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { jogador.Character :: any, m }
	return workspace:Raycast(cam.CFrame.Position, p - cam.CFrame.Position, rp) == nil
end

local function passo(dt: number)
	local char = jogador.Character
	local eu = char and char:FindFirstChild("HumanoidRootPart")
	ligar(quer and CameraOmbro.ativo() and eu ~= nil)
	if not ligado or not eu or not eu:IsA("BasePart") then return end
	local cam = workspace.CurrentCamera
	local tela = cam.ViewportSize
	local meio = tela / 2
	local agora = os.clock()

	local function longeDoMeio(p: Vector3): number -- em alturas de tela; infinito fora dela
		local v = cam:WorldToViewportPoint(p)
		return if v.Z > 0 then (Vector2.new(v.X, v.Y) - meio).Magnitude / tela.Y else math.huge
	end
	-- perdeu: morreu, saiu do quadro ou ficou meio segundo escondido
	local r = raizDe(alvo)
	if alvo then
		local d = if r then (r.Position - eu.Position).Magnitude else 0
		if not r or longeDoMeio(r.Position) > 0.34 or d < Config.GUIADA_MIN or d > Config.GUIADA_ALCANCE then
			soltarAlvo()
			r = nil
		elseif aVista(cam, alvo, r.Position) then
			vistoEm = agora
		elseif agora - vistoEm > 0.5 then
			soltarAlvo()
			r = nil
		end
	end
	local perto = false
	if temMissil and not alvo and agora >= proxBusca then
		proxBusca = agora + 0.1
		local melhor, mr, md = nil :: Model?, nil :: BasePart?, 0.2
		for _, z in CollectionService:GetTagged("Zumbi") do
			if not z:IsA("Model") then continue end
			local zr = raizDe(z)
			if not zr then continue end
			local d = (zr.Position - eu.Position).Magnitude
			if d > Config.GUIADA_ALCANCE then continue end
			local m = longeDoMeio(zr.Position)
			if m >= md then continue end
			if d < Config.GUIADA_MIN then
				perto = true
				continue
			end
			if aVista(cam, z, zr.Position) then melhor, mr, md = z, zr, m end
		end
		if melhor then
			alvo, r, vistoEm, progresso, proxBipe = melhor, mr, agora, 0, agora
		else
			estado.Text = if perto then "PERTO DEMAIS" else "PROCURANDO ALVO"
			estado.TextColor3 = if perto then AMARELO else VERDE
		end
	end
	if not temMissil then
		estado.Text, estado.TextColor3 = "SEM MÍSSIL", VERMELHO
		return
	end
	if not alvo or not r then return end
	local antes = progresso
	progresso = math.min(1, progresso + dt / Config.GUIADA_TRAVA)
	-- bipe: acelera até virar quase contínuo
	if agora >= proxBipe then
		proxBipe = agora + (if progresso >= 1 then 0.16 else 0.42 - 0.24 * progresso)
		Audio.tocar("bipe_visor", nil, { tom = if progresso >= 1 then 1.35 else 1 })
	end
	if antes < 1 and progresso >= 1 then Audio.tocar("carregador", nil, { vol = 0.7, tom = 1.3 }) end
	-- quadro em volta dele, fechando enquanto trava
	local cima = cam:WorldToViewportPoint(r.Position + Vector3.new(0, 3, 0))
	local baixo = cam:WorldToViewportPoint(r.Position - Vector3.new(0, 3, 0))
	local c = cam:WorldToViewportPoint(r.Position)
	local lado = math.max(34, math.abs(baixo.Y - cima.Y)) * (2.2 - 1.05 * progresso)
	quadroAlvo.Position = UDim2.fromOffset(c.X, c.Y)
	quadroAlvo.Size = UDim2.fromOffset(lado, lado)
	quadroAlvo.Visible = progresso < 1 or agora % 0.3 < 0.24
	local cor = if progresso >= 1 then VERMELHO else AMARELO
	for _, f in cantos do f.BackgroundColor3 = cor end
	distancia.Text = `{math.floor((r.Position - eu.Position).Magnitude * 0.3)} m`
	distancia.TextColor3 = cor
	estado.Text = if progresso >= 1 then "TRAVADO - ATIRE" else `TRAVANDO {math.floor(progresso * 100)}%`
	estado.TextColor3 = cor
end

function Travamento.init()
	criar()
end

function Travamento.start()
	RunService:BindToRenderStep("Travamento", Enum.RenderPriority.Camera.Value + 6, passo)
	jogador.CharacterRemoving:Connect(function() Travamento.mirar(false, nil) end)
end

return Travamento
