--!strict
-- HUD de fome, sede e fôlego (em cima, no meio, embaixo do relógio) e o Shift para correr.
-- Fome: coxa de frango em blocos e barra laranja (pisca quando está com fome).
-- Sede: gota em blocos e barra azul (pisca e escurece as bordas da tela quando está com sede).
-- Fôlego: pulmão em blocos e barra amarela (vermelha e "CANSADO" quando acaba).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local evCorrer = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Correr") :: RemoteEvent

local HudSobrevivencia = {}
local jogador = Players.LocalPlayer
local rgb = Color3.fromRGB

type Barra = { cheia: Frame, texto: TextLabel, caixa: Frame }
local fome: Barra
local sede: Barra
local folego: Barra
local bordas: { Frame } = {}

local function bloco(pai: Instance, x: number, y: number, w: number, h: number, cor: Color3): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = cor
	f.Parent = pai
	return f
end

local function barra(pai: Instance, x: number, nome: string, cor: Color3, icone: (Frame) -> ()): Barra
	local caixa = bloco(pai, x, 0, 196, 30, rgb(24, 21, 18))
	caixa.BackgroundTransparency = 0.2
	local s = Instance.new("UIStroke")
	s.Color = rgb(74, 63, 51)
	s.Thickness = 2
	s.Parent = caixa
	icone(caixa)
	local fundo = bloco(caixa, 32, 9, 156, 12, rgb(40, 35, 29))
	local cheia = bloco(fundo, 0, 0, 156, 12, cor)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Arcade
	t.TextSize = 12
	t.TextColor3 = rgb(240, 230, 205)
	t.TextStrokeTransparency = 0.3
	t.Size = UDim2.fromScale(1, 1)
	t.Text = nome
	t.Parent = fundo
	return { cheia = cheia, texto = t, caixa = caixa }
end

local function criar()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Sobrevivencia"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	-- bordas escuras da sede
	local lados: { { tam: UDim2, pos: UDim2, giro: number } } = {
		{ tam = UDim2.new(1, 0, 0, 90), pos = UDim2.new(0, 0, 0, 0), giro = 90 },
		{ tam = UDim2.new(1, 0, 0, 90), pos = UDim2.new(0, 0, 1, -90), giro = 270 },
		{ tam = UDim2.new(0, 90, 1, 0), pos = UDim2.new(0, 0, 0, 0), giro = 0 },
		{ tam = UDim2.new(0, 90, 1, 0), pos = UDim2.new(1, -90, 0, 0), giro = 180 },
	}
	for i, par in lados do
		local f = Instance.new("Frame")
		f.Size = par.tam
		f.Position = par.pos
		f.BackgroundColor3 = rgb(70, 30, 10)
		f.BorderSizePixel = 0
		f.BackgroundTransparency = 1
		local g = Instance.new("UIGradient")
		g.Rotation = par.giro
		g.Transparency = NumberSequence.new(0, 1)
		g.Parent = f
		f.Parent = gui
		bordas[i] = f
	end
	local linha = Instance.new("Frame")
	linha.BackgroundTransparency = 1
	linha.AnchorPoint = Vector2.new(0.5, 0)
	linha.Position = UDim2.new(0.5, 0, 0, 100)
	linha.Size = UDim2.fromOffset(612, 30)
	linha.Parent = gui
	fome = barra(linha, 0, "FOME", rgb(214, 120, 50), function(c) -- coxa de frango em blocos
		bloco(c, 8, 6, 12, 11, rgb(176, 100, 50)); bloco(c, 10, 8, 4, 3, rgb(214, 140, 80))
		bloco(c, 17, 16, 3, 7, rgb(233, 228, 214)); bloco(c, 19, 21, 4, 3, rgb(233, 228, 214))
	end)
	sede = barra(linha, 208, "SEDE", rgb(80, 150, 210), function(c) -- gota em blocos
		bloco(c, 13, 5, 4, 4, rgb(127, 180, 214)); bloco(c, 11, 9, 8, 6, rgb(127, 180, 214)); bloco(c, 9, 15, 12, 9, rgb(80, 150, 210))
		bloco(c, 11, 16, 3, 4, rgb(220, 240, 250))
	end)
	folego = barra(linha, 416, "FÔLEGO (SHIFT CORRE)", rgb(214, 170, 60), function(c) -- pulmões em blocos
		bloco(c, 14, 4, 2, 8, rgb(200, 190, 170)); bloco(c, 7, 9, 7, 15, rgb(200, 110, 100)); bloco(c, 16, 9, 7, 15, rgb(200, 110, 100))
	end)
	gui.Parent = jogador:WaitForChild("PlayerGui")
end

local function atualizar()
	local char = jogador.Character
	if not char then return end
	local fo = char:GetAttribute("Fome") :: number? or 100
	local s = char:GetAttribute("Sede") :: number? or 100
	local f = char:GetAttribute("Folego") :: number? or 100
	local cansado = char:GetAttribute("Cansado") == true
	local pisca = (math.floor(os.clock() * 3) % 2) == 0
	fome.cheia.Size = UDim2.new(fo / 100, 0, 1, 0)
	fome.cheia.BackgroundColor3 = if fo < 25 and pisca then rgb(200, 80, 60) else rgb(214, 120, 50)
	fome.texto.Text = if fo <= 0 then "FAMINTO!" elseif fo < 25 then "COM FOME" else "FOME"
	sede.cheia.Size = UDim2.new(s / 100, 0, 1, 0)
	sede.cheia.BackgroundColor3 = if s < 25 and pisca then rgb(200, 80, 60) else rgb(80, 150, 210)
	sede.texto.Text = if s <= 0 then "DESIDRATADO!" elseif s < 25 then "COM SEDE" else "SEDE"
	folego.cheia.Size = UDim2.new(f / 100, 0, 1, 0)
	folego.cheia.BackgroundColor3 = if cansado then rgb(200, 70, 50) else rgb(214, 170, 60)
	folego.texto.Text = if cansado then "CANSADO" else "FÔLEGO (SHIFT CORRE)"
	local forca = if s < 25 then (25 - s) / 25 else 0
	for _, b in bordas do b.BackgroundTransparency = 1 - forca * 0.55 end
end

function HudSobrevivencia.start()
	criar()
	ContextActionService:BindAction("Correr", function(_, estado)
		if estado == Enum.UserInputState.Begin then
			evCorrer:FireServer(true)
		elseif estado == Enum.UserInputState.End or estado == Enum.UserInputState.Cancel then
			evCorrer:FireServer(false)
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then return end
		acc = 0
		atualizar()
	end)
end

return HudSobrevivencia
