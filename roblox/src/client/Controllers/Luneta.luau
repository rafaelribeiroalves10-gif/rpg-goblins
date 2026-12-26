--!strict
-- Mira telescópica da sniper (só para quem joga): enquanto o botão de mirar está apertado, a arma sobe ao rosto
-- (animarSniper, no EfeitosArma) e, no fim do movimento, a câmera entra na luneta: máscara redonda em blocos, retículo
-- com marcas, zoom, sensibilidade menor e o balanço da respiração (bem menor deitado). O próprio personagem some da
-- tela só aqui. Cada tiro dá um tranco no retículo.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local CameraOmbro = require(script.Parent:WaitForChild("CameraOmbro") :: ModuleScript) :: any
local AnimCorpo = require(script.Parent:WaitForChild("AnimCorpo") :: ModuleScript) :: any
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any

local Luneta = {}

local jogador = Players.LocalPlayer
local FAIXAS = 40 -- linhas da máscara redonda (em "pixels" grandes, como o resto do jogo)
local PRETO = Color3.fromRGB(10, 9, 8)

local gui: ScreenGui
local meio: Frame
local quer = false -- botão apertado com a sniper na mão
local desde = 0
local dentro = false
local tranco = 0
local balAnt = Vector2.zero
local fovAntes = 70
local sensAntes = 1
local escondidas: { [Instance]: number } = {}
local proxLista = 0

local function criar()
	gui = Instance.new("ScreenGui")
	gui.Name = "Luneta"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5
	gui.Enabled = false
	-- quadrado central (o círculo cabe nele); o resto da tela é preto
	meio = Instance.new("Frame")
	meio.AnchorPoint = Vector2.new(0.5, 0.5)
	meio.Position = UDim2.fromScale(0.5, 0.5)
	meio.Size = UDim2.fromScale(0.94, 0.94)
	meio.SizeConstraint = Enum.SizeConstraint.RelativeYY
	meio.BackgroundTransparency = 1
	meio.Parent = gui
	local function bloco(pos: UDim2, tam: UDim2, cor: Color3, transp: number?): Frame
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.Position = pos
		f.Size = tam
		f.BackgroundColor3 = cor
		f.BackgroundTransparency = transp or 0
		f.Parent = meio
		return f
	end
	-- fora do quadrado (sobra para o tranco não mostrar a borda)
	-- (entram 0,006 no quadrado para não sobrar um fio de luz na emenda)
	bloco(UDim2.fromScale(-3, -1), UDim2.fromScale(3.006, 3), PRETO); bloco(UDim2.fromScale(0.994, -1), UDim2.fromScale(3, 3), PRETO)
	bloco(UDim2.fromScale(0, -1), UDim2.fromScale(1, 1.006), PRETO); bloco(UDim2.fromScale(0, 0.994), UDim2.fromScale(1, 1), PRETO)
	for i = 0, FAIXAS - 1 do
		local y = (i + 0.5) / FAIXAS * 2 - 1
		local largura = (1 - math.sqrt(math.max(0, 1 - y * y))) / 2
		largura = math.ceil(largura * FAIXAS) / FAIXAS
		if largura > 0 then
			local h = 1 / FAIXAS + 0.002
			bloco(UDim2.fromScale(-0.002, i / FAIXAS), UDim2.fromScale(largura + 0.002, h), PRETO)
			bloco(UDim2.fromScale(1 - largura, i / FAIXAS), UDim2.fromScale(largura + 0.002, h), PRETO)
		end
	end
	-- retículo: traços grossos de fora, finos no meio, marcas de distância e ponto vermelho
	local function traco(x: number, y: number, w: UDim, h: UDim, cor: Color3)
		local f = bloco(UDim2.fromScale(0.5 + x, 0.5 + y), UDim2.new(w, h), cor)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	traco(0, 0, UDim.new(1, 0), UDim.new(0, 1), PRETO); traco(0, 0, UDim.new(0, 1), UDim.new(1, 0), PRETO)
	for _, s in { -1, 1 } do
		traco(s * 0.36, 0, UDim.new(0.28, 0), UDim.new(0, 5), PRETO); traco(0, s * 0.36, UDim.new(0, 5), UDim.new(0.28, 0), PRETO)
		for k = 1, 4 do
			traco(s * 0.045 * k, 0, UDim.new(0, 2), UDim.new(0.016, 0), PRETO)
			traco(0, s * 0.045 * k, UDim.new(0.016, 0), UDim.new(0, 2), PRETO)
		end
	end
	traco(0, 0, UDim.new(0, 4), UDim.new(0, 4), Color3.fromRGB(215, 45, 32))
	gui.Parent = jogador:WaitForChild("PlayerGui")
end

local function mostrarCorpo()
	for p, v in escondidas do
		if p:IsA("BasePart") or p:IsA("Decal") then (p :: any).LocalTransparencyModifier = v end
	end
	table.clear(escondidas)
	proxLista = 0
end

local function sair()
	if not dentro then return end
	dentro = false
	gui.Enabled = false
	workspace.CurrentCamera.FieldOfView = fovAntes
	UserInputService.MouseDeltaSensitivity = sensAntes
	mostrarCorpo()
end

local function entrar()
	dentro = true
	balAnt = Vector2.zero
	fovAntes = 70
	sensAntes = UserInputService.MouseDeltaSensitivity
	workspace.CurrentCamera.FieldOfView = Config.SNIPER_ZOOM
	UserInputService.MouseDeltaSensitivity = sensAntes * Config.SNIPER_SENSIBILIDADE
	gui.Enabled = true
	Audio.tocar("lanterna", nil, { vol = 0.6, tom = 0.8 })
end

-- segurou/soltou o botão de mirar (ControleArmas)
function Luneta.mirar(liga: boolean)
	if liga == quer then return end
	quer = liga
	desde = os.clock()
	if not liga then sair() end
end
function Luneta.dentro(): boolean return dentro end
function Luneta.tiro() tranco = 1 end

local function quadro(dt: number)
	local char = jogador.Character
	local cabeca = char and char:FindFirstChild("Head")
	local pode = quer and os.clock() - desde >= Config.SNIPER_MIRA_TEMPO and CameraOmbro.ativo() and cabeca ~= nil
	if pode and not dentro then entrar() elseif not pode and dentro then sair() end
	if not dentro or not char or not cabeca or not cabeca:IsA("BasePart") then return end
	local cam = workspace.CurrentCamera
	-- some com o próprio corpo (a lista é refeita de vez em quando: a arma ganha texturas, cartuchos...)
	local agora = os.clock()
	if agora >= proxLista then
		proxLista = agora + 0.5
		for _, d in char:GetDescendants() do
			if (d:IsA("BasePart") or d:IsA("Decal")) and escondidas[d] == nil then escondidas[d] = d.LocalTransparencyModifier end
		end
	end
	for p in escondidas do
		if p:IsA("BasePart") or p:IsA("Decal") then (p :: any).LocalTransparencyModifier = 1 end
	end
	-- respiração: a câmera do Roblox guarda a direção do quadro anterior, por isso só entra a DIFERENÇA do balanço
	local calma = 1 - 0.75 * AnimCorpo.deitado(char)
	local raiz = char:FindFirstChild("HumanoidRootPart")
	if raiz and raiz:IsA("BasePart") and raiz.AssemblyLinearVelocity.Magnitude > 2 then calma *= 2.2 end
	if char:GetAttribute("Cansado") then calma *= 2 end
	local bal = Vector2.new(math.sin(agora * 0.9) + 0.4 * math.sin(agora * 2.1), math.sin(agora * 1.3) + 0.3 * math.sin(agora * 2.9)) * Config.SNIPER_BALANCO * calma
	local d = bal - balAnt
	balAnt = bal
	cam.CFrame = CFrame.new(cabeca.Position) * cam.CFrame.Rotation * CFrame.Angles(d.Y, d.X, 0)
	-- tranco do tiro: o retículo salta e volta
	tranco = math.max(0, tranco - dt * 3)
	local k = tranco * tranco
	meio.Position = UDim2.fromScale(0.5 + 0.012 * math.sin(agora * 60) * k, 0.5 + 0.09 * k)
end

function Luneta.init()
	criar()
end

function Luneta.start()
	-- depois do ombro e do coice da câmera
	RunService:BindToRenderStep("Luneta", Enum.RenderPriority.Camera.Value + 5, quadro)
	jogador.CharacterRemoving:Connect(function() Luneta.mirar(false) end)
end

return Luneta
