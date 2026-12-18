--!strict
-- HUD de vida, fome, sede e fôlego (em cima, no meio, embaixo do relógio) e o Shift para correr.
-- Vida: coração em blocos e barra vermelha, com a marca de até onde ela volta sozinha; mostra SANGRANDO e o
--       analgésico fazendo efeito. Levou dano: a tela pisca vermelho. Pouca vida: bordas vermelhas pulsando e a
--       cor da tela some. (A barra de vida padrão do Roblox fica escondida.)
-- Temperatura: termômetro embaixo da fome com °C e como o corpo está (CONFORTÁVEL, CALOR, FRIO, INSOLAÇÃO...);
--       frio: bordas de gelo e tela azulada; calor: tela amarelada.
-- Infecção (só aparece infectado): vírus em blocos e barra verde embaixo da vida, com o estágio. Febre: a câmera
--       balança (tontura) e a tela fica esverdeada; grave: visão turva; terminal: tudo pior.
-- Fome: coxa de frango em blocos e barra laranja (pisca quando está com fome).
-- Sede: gota em blocos e barra azul (pisca e escurece as bordas da tela quando está com sede).
-- Fôlego: pulmão em blocos e barra amarela (vermelha e "CANSADO" quando acaba).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local evCorrer = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Correr") :: RemoteEvent

local HudSobrevivencia = {}
local jogador = Players.LocalPlayer
local rgb = Color3.fromRGB

type Barra = { cheia: Frame, texto: TextLabel, caixa: Frame }
local fome: Barra
local sede: Barra
local folego: Barra
local vida: Barra
local bordas: { Frame } = {}
local bordasV: { Frame } = {} -- vermelhas (pouca vida)
local flash: Frame
local cor: ColorCorrectionEffect
local infec: Barra
local termo: Barra
local molhado: Barra
local clima: ColorCorrectionEffect
local bordasGelo: { Frame } = {}
local turvo: BlurEffect
local tontura = 0 -- força do balanço da câmera (radianos)
local ESTAGIOS = { "INCUBAÇÃO", "FEBRE", "GRAVE", "TERMINAL" }
local vidaAntes = -1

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
		for _, vermelha in { false, true } do
			local f = Instance.new("Frame")
			f.Size = if vermelha then par.tam + (if par.tam.X.Scale == 1 then UDim2.fromOffset(0, 60) else UDim2.fromOffset(60, 0)) else par.tam
			f.Position = par.pos
			if vermelha and par.pos.X.Scale == 1 then f.Position = par.pos - UDim2.fromOffset(60, 0) end
			if vermelha and par.pos.Y.Scale == 1 then f.Position = par.pos - UDim2.fromOffset(0, 60) end
			f.BackgroundColor3 = if vermelha then rgb(150, 0, 0) else rgb(70, 30, 10)
			f.BorderSizePixel = 0
			f.BackgroundTransparency = 1
			local g = Instance.new("UIGradient")
			g.Rotation = par.giro
			g.Transparency = NumberSequence.new(0, 1)
			g.Parent = f
			f.Parent = gui
			if vermelha then bordasV[i] = f else bordas[i] = f end
		end
	end
	-- clarão vermelho do dano
	flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = rgb(160, 0, 0)
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.Parent = gui
	local linha = Instance.new("Frame")
	linha.BackgroundTransparency = 1
	linha.AnchorPoint = Vector2.new(0.5, 0)
	linha.Position = UDim2.new(0.5, 0, 0, 100)
	linha.Size = UDim2.fromOffset(820, 30)
	linha.Parent = gui
	vida = barra(linha, 0, "VIDA", rgb(176, 48, 40), function(c) -- coração em blocos
		bloco(c, 7, 8, 7, 7, rgb(200, 50, 45)); bloco(c, 16, 8, 7, 7, rgb(200, 50, 45))
		bloco(c, 7, 12, 16, 5, rgb(200, 50, 45)); bloco(c, 9, 17, 12, 3, rgb(176, 40, 36)); bloco(c, 12, 20, 6, 3, rgb(150, 30, 28))
		bloco(c, 9, 10, 2, 2, rgb(240, 140, 130))
	end)
	-- marca de até onde a vida volta sozinha
	local marca = bloco(vida.cheia.Parent :: Frame, math.floor(156 * Config.VIDA_REGEN_ATE / 100), -2, 2, 16, rgb(240, 230, 205))
	marca.BackgroundTransparency = 0.35
	marca.ZIndex = 2
	vida.texto.ZIndex = 3
	-- infecção: embaixo da vida, só quando infectado
	infec = barra(linha, 0, "INFECÇÃO", rgb(94, 170, 70), function(c) -- vírus em blocos
		bloco(c, 10, 10, 10, 10, rgb(94, 170, 70)); bloco(c, 13, 6, 4, 3, rgb(70, 130, 50)); bloco(c, 13, 21, 4, 3, rgb(70, 130, 50))
		bloco(c, 6, 13, 3, 4, rgb(70, 130, 50)); bloco(c, 21, 13, 3, 4, rgb(70, 130, 50)); bloco(c, 12, 12, 2, 2, rgb(160, 220, 120))
	end)
	infec.caixa.Position = UDim2.fromOffset(0, 36)
	infec.caixa.Visible = false
	-- termômetro embaixo da fome
	termo = barra(linha, 208, "TEMPERATURA", rgb(120, 190, 110), function(c) -- termômetro em blocos
		bloco(c, 13, 4, 4, 14, rgb(230, 225, 215)); bloco(c, 14, 9, 2, 9, rgb(200, 60, 50)); bloco(c, 11, 17, 8, 7, rgb(200, 60, 50))
		bloco(c, 18, 6, 3, 1, rgb(120, 110, 100)); bloco(c, 18, 10, 3, 1, rgb(120, 110, 100))
	end)
	termo.caixa.Position = UDim2.fromOffset(208, 36)
	-- molhado (só aparece molhado)
	molhado = barra(linha, 416, "MOLHADO", rgb(90, 140, 200), function(c) -- gotas em blocos
		bloco(c, 9, 8, 4, 6, rgb(127, 180, 214)); bloco(c, 17, 12, 4, 6, rgb(127, 180, 214)); bloco(c, 11, 18, 4, 5, rgb(127, 180, 214))
	end)
	molhado.caixa.Position = UDim2.fromOffset(416, 36)
	molhado.caixa.Visible = false
	-- bordas de gelo (frio)
	local gelo: { { tam: UDim2, pos: UDim2, giro: number } } = {
		{ tam = UDim2.new(1, 0, 0, 120), pos = UDim2.new(0, 0, 0, 0), giro = 90 },
		{ tam = UDim2.new(1, 0, 0, 120), pos = UDim2.new(0, 0, 1, -120), giro = 270 },
		{ tam = UDim2.new(0, 120, 1, 0), pos = UDim2.new(0, 0, 0, 0), giro = 0 },
		{ tam = UDim2.new(0, 120, 1, 0), pos = UDim2.new(1, -120, 0, 0), giro = 180 },
	}
	for _, par in gelo do
		local f = Instance.new("Frame")
		f.Size = par.tam
		f.Position = par.pos
		f.BackgroundColor3 = rgb(215, 235, 255)
		f.BorderSizePixel = 0
		f.BackgroundTransparency = 1
		local g = Instance.new("UIGradient")
		g.Rotation = par.giro
		g.Transparency = NumberSequence.new(0, 1)
		g.Parent = f
		f.Parent = gui
		table.insert(bordasGelo, f)
	end
	fome = barra(linha, 208, "FOME", rgb(214, 120, 50), function(c) -- coxa de frango em blocos
		bloco(c, 8, 6, 12, 11, rgb(176, 100, 50)); bloco(c, 10, 8, 4, 3, rgb(214, 140, 80))
		bloco(c, 17, 16, 3, 7, rgb(233, 228, 214)); bloco(c, 19, 21, 4, 3, rgb(233, 228, 214))
	end)
	sede = barra(linha, 416, "SEDE", rgb(80, 150, 210), function(c) -- gota em blocos
		bloco(c, 13, 5, 4, 4, rgb(127, 180, 214)); bloco(c, 11, 9, 8, 6, rgb(127, 180, 214)); bloco(c, 9, 15, 12, 9, rgb(80, 150, 210))
		bloco(c, 11, 16, 3, 4, rgb(220, 240, 250))
	end)
	folego = barra(linha, 624, "FÔLEGO (SHIFT CORRE)", rgb(214, 170, 60), function(c) -- pulmões em blocos
		bloco(c, 14, 4, 2, 8, rgb(200, 190, 170)); bloco(c, 7, 9, 7, 15, rgb(200, 110, 100)); bloco(c, 16, 9, 7, 15, rgb(200, 110, 100))
	end)
	gui.Parent = jogador:WaitForChild("PlayerGui")
	cor = Instance.new("ColorCorrectionEffect")
	cor.Name = "VidaBaixa"
	cor.Parent = Lighting
	clima = Instance.new("ColorCorrectionEffect")
	clima.Name = "Clima"
	clima.Parent = Lighting
	turvo = Instance.new("BlurEffect")
	turvo.Name = "Infeccao"
	turvo.Size = 0
	turvo.Parent = Lighting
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
	-- vida
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local h = math.max(0, hum.Health)
	local pct = h / math.max(1, hum.MaxHealth)
	local sangra = char:GetAttribute("Sangrando") :: number? or 0
	vida.cheia.Size = UDim2.new(pct, 0, 1, 0)
	vida.cheia.BackgroundColor3 = if sangra > 0 and pisca then rgb(110, 20, 18) elseif pct < 0.25 and pisca then rgb(230, 70, 60) else rgb(176, 48, 40)
	vida.texto.Text = if h <= 0 then "MORTO"
		elseif sangra >= 2 then "SANGRANDO MUITO!"
		elseif sangra == 1 then "SANGRANDO"
		elseif char:GetAttribute("Remedio") then `VIDA {math.ceil(h)} +ANALGÉSICO`
		elseif pct < 0.25 then `VIDA {math.ceil(h)} MANCANDO`
		else `VIDA {math.ceil(h)}`
	-- levou dano de uma vez: clarão vermelho (o pinga-pinga do sangramento não pisca)
	if vidaAntes >= 0 and h < vidaAntes - 2.5 then
		flash.BackgroundTransparency = math.clamp(0.85 - (vidaAntes - h) / 60, 0.45, 0.85)
		TweenService:Create(flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	end
	vidaAntes = h
	-- pouca vida ou sangrando muito: bordas vermelhas pulsando no ritmo do coração e a cor da tela sumindo
	local baixa = math.clamp((0.4 - pct) / 0.4, 0, 1)
	local batida = 0.75 + 0.25 * math.abs(math.sin(os.clock() * (2.5 + baixa * 2)))
	local vermelho = math.max(baixa, if sangra >= 2 then 0.35 elseif sangra == 1 then 0.15 else 0) * batida
	for _, b in bordasV do b.BackgroundTransparency = 1 - vermelho * 0.7 end
	cor.Saturation = -0.7 * baixa
	cor.Contrast = 0.1 * baixa
	-- infecção
	local inf = if h > 0 then char:GetAttribute("Infeccao") :: number? or 0 else 0
	local est = if inf <= 0 then 0 elseif inf < 30 then 1 elseif inf < 60 then 2 elseif inf < 90 then 3 else 4
	infec.caixa.Visible = est > 0
	if est > 0 then
		infec.cheia.Size = UDim2.new(inf / 100, 0, 1, 0)
		infec.cheia.BackgroundColor3 = if est >= 3 and pisca then rgb(60, 110, 40) else rgb(94, 170, 70)
		infec.texto.Text = `{ESTAGIOS[est]} {math.floor(inf)}%` .. (if char:GetAttribute("InfeccaoSegura") then " (SEGURA)" else "")
	end
	local k = ({ [0] = 0, 0, 0.3, 0.55, 0.85 })[est] :: number
	cor.TintColor = Color3.new(1, 1, 1):Lerp(rgb(185, 235, 165), k)
	local onda = math.abs(math.sin(os.clock() * 0.8))
	turvo.Size = if est >= 3 then (if est == 4 then 6 else 2) + onda * 4 else 0
	tontura = ({ [0] = 0, 0, 0.012, 0.025, 0.045 })[est] :: number
	-- temperatura
	local T = workspace:GetAttribute("Temperatura") :: number? or 20
	local quente = char:GetAttribute("Calor") :: number? or 0
	local frio = char:GetAttribute("Frio") :: number? or 0
	termo.cheia.Size = UDim2.new(math.clamp(T / 40, 0.05, 1), 0, 1, 0)
	termo.cheia.BackgroundColor3 = if quente > 0 then rgb(230, 140 - math.min(quente, 4) * 20, 60)
		elseif frio > 0 then rgb(110, 170, 235) else rgb(120, 190, 110)
	local estado = if quente > 3.5 then "INSOLAÇÃO!" elseif quente >= 2 then "MUITO CALOR" elseif quente > 0 then "CALOR"
		elseif frio > 3.5 then "HIPOTERMIA!" elseif frio >= 2 then "MUITO FRIO" elseif frio > 0 then "FRIO" else "CONFORTÁVEL"
	if char:GetAttribute("Aquecendo") then estado = if frio > 0 then "AQUECENDO (FRIO)" else "AQUECENDO 🔥" end
	termo.texto.Text = `{T}°C {estado}`
	termo.texto.TextColor3 = if (quente > 3.5 or frio > 3.5) and pisca then rgb(255, 120, 100) else rgb(240, 230, 205)
	local mo = char:GetAttribute("Molhado") :: number? or 0
	molhado.caixa.Visible = mo > 0
	molhado.cheia.Size = UDim2.new(mo / 100, 0, 1, 0)
	molhado.texto.Text = if mo >= 70 then `ENCHARCADO {mo}%` else `MOLHADO {mo}%`
	local g = math.clamp(frio / 4, 0, 1)
	for _, b in bordasGelo do b.BackgroundTransparency = 1 - g * 0.6 end
	local q = math.clamp(quente / 4, 0, 1)
	clima.TintColor = Color3.new(1, 1, 1):Lerp(rgb(215, 230, 255), g * 0.8):Lerp(rgb(255, 228, 190), q * 0.8)
	clima.Brightness = q * 0.06
end

function HudSobrevivencia.start()
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end)
	criar()
	jogador.CharacterAdded:Connect(function() vidaAntes = -1 end)
	-- tontura da febre: a câmera balança devagar (depois da câmera do Roblox, todo quadro)
	RunService:BindToRenderStep("TonturaInfeccao", Enum.RenderPriority.Camera.Value + 1, function()
		if tontura <= 0 then return end
		local cam = workspace.CurrentCamera
		local t = os.clock()
		cam.CFrame *= CFrame.Angles(math.sin(t * 0.9) * tontura * 0.4, math.sin(t * 0.6) * tontura * 0.5, math.sin(t * 0.75) * tontura)
	end)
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
		if acc < 0.05 then return end
		acc = 0
		atualizar()
	end)
end

return HudSobrevivencia
