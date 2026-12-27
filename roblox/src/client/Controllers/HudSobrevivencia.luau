--!strict
-- HUD de vida, fome, sede e fôlego (em cima, no meio, embaixo do relógio) e o Shift para correr.
-- Vida: coração e barra vermelha com o número, com a marca de até onde ela volta sozinha; embaixo dela aparece
--       SANGRANDO e o analgésico fazendo efeito. Levou dano: a tela pisca vermelho. Pouca vida: bordas vermelhas
--       pulsando e a cor da tela some. (A barra de vida padrão do Roblox fica escondida.)
-- Temperatura: termômetro na segunda fila com °C e como o corpo está (CONFORTÁVEL, CALOR, FRIO, INSOLAÇÃO...);
--       frio: bordas de gelo e tela azulada; calor: tela amarelada.
-- Infecção (só aparece infectado): vírus e barra verde, com o estágio. Febre: a câmera
--       balança (tontura) e a tela fica esverdeada; grave: visão turva; terminal: tudo pior.
-- Fome: coxa de frango e barra laranja (pisca quando está com fome).
-- Sede: gota e barra azul (pisca e escurece as bordas da tela quando está com sede).
-- Fôlego: pulmão e barra amarela (vermelha e "CANSADO" quando acaba).
-- Visual do TemaUI: o ícone diz o que é a barra; o texto só aparece quando há algo a dizer. PC: duas filas no meio, uma
-- embaixo da outra. Celular: coluna à esquerda, embaixo dos botões do Roblox, com o texto ao lado de cada barra.
-- Conta sempre a partir do topo da tela (IgnoreGuiInset), como o HudCiclo, para o relógio nunca cair em cima.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local COR = TemaUI.COR
local evCorrer = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Correr") :: RemoteEvent

local HudSobrevivencia = {}
local jogador = Players.LocalPlayer
local rgb = Color3.fromRGB

type Barra = { cheia: Frame, texto: TextLabel, caixa: Frame, fundo: Frame, definir: (number) -> (), critico: (boolean) -> () }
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
local jaCorreu = false -- a dica do SHIFT some depois da primeira corrida

local function barra(pai: Instance, nome: string, cor: Color3, icone: string): Barra
	return TemaUI.barra(pai, 0, 0, 116, "", cor, icone) :: Barra
end

-- posição de cada barra e do texto dela nas duas arrumações
local numeroVida: TextLabel
local function arrumar(linha: Frame, e: number)
	local cel = TemaUI.celular()
	linha.AnchorPoint = Vector2.new(if cel then 0 else 0.5, 0)
	linha.Position = if cel then UDim2.fromOffset(8, 62) else UDim2.new(0.5, 0, 0, 50 * e)
	linha.Size = if cel then UDim2.fromOffset(300, 176) else UDim2.fromOffset(488, 80)
	local function por(b: Barra, x: number, y: number, larg: number)
		b.caixa.Position, b.caixa.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(larg, 24)
		b.fundo.Size = UDim2.fromOffset(larg - 28, 12)
		local calha = b.caixa:FindFirstChild("Calha") :: Frame
		calha.Size = UDim2.fromOffset(larg - 12, 16)
		b.texto.TextXAlignment = if cel then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
		b.texto.Position = if cel then UDim2.fromOffset(larg + 5, 0) else UDim2.fromOffset(-12, 24)
		b.texto.Size = if cel then UDim2.fromOffset(180, 24) else UDim2.new(1, 24, 0, 15)
		b.texto.TextSize = 12
	end
	for i, b in { vida, fome, sede, folego } do
		if cel then por(b, 0, (i - 1) * 24, 104) else por(b, (i - 1) * 124, 0, 116) end
	end
	for i, b in { infec, termo, molhado } do
		if not cel then por(b, (i - 1) * 166, 41, 156)
		elseif i == 2 then por(b, 0, 96, 104) -- termômetro fecha a coluna
		else por(b, 52, if i == 1 then 128 else 152, 104) end -- ao lado do botão da mochila (Inventario)
	end
end

local function criar()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Sobrevivencia"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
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
	linha.ZIndex = 2 -- na frente das bordas coloridas da tela
	linha.Parent = gui
	vida = barra(linha, "VIDA", COR.vida, "vida")
	numeroVida = TemaUI.titulo(vida.caixa, 14, COR.papel, { Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -28, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = 4 })
	-- marca de até onde a vida volta sozinha
	local marca = TemaUI.bloco(vida.fundo, 0, 0, 2, 12, COR.papel) :: Frame
	marca.Position = UDim2.new(Config.VIDA_REGEN_ATE / 100, -1, 0, 0)
	marca.Size = UDim2.new(0, 2, 1, 0)
	marca.BackgroundTransparency = 0.2
	marca.ZIndex = 2
	infec = barra(linha, "INFECÇÃO", COR.infec, "infec") -- só quando infectado
	infec.caixa.Visible = false
	termo = barra(linha, "TEMPERATURA", COR.temp, "temp")
	molhado = barra(linha, "MOLHADO", COR.molhado, "molhado") -- só aparece molhado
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
	fome = barra(linha, "FOME", COR.fome, "fome")
	sede = barra(linha, "SEDE", COR.sede, "sede")
	folego = barra(linha, "FÔLEGO", COR.folego, "folego")
	TemaUI.escalar(linha, function(e: number) arrumar(linha, e) end)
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
	fome.definir(fo / 100)
	fome.critico(fo < 25)
	fome.texto.Text = if fo <= 0 then "FAMINTO!" elseif fo < 25 then "COM FOME" else ""
	sede.definir(s / 100)
	sede.critico(s < 25)
	sede.texto.Text = if s <= 0 then "DESIDRATADO!" elseif s < 25 then "COM SEDE" else ""
	folego.definir(f / 100)
	folego.cheia.BackgroundColor3 = if cansado then COR.ferrugem else COR.folego
	folego.critico(cansado)
	folego.texto.Text = if cansado then "CANSADO" elseif not jaCorreu and UserInputService.KeyboardEnabled then "SHIFT CORRE" else ""
	local forca = if s < 25 then (25 - s) / 25 else 0
	for _, b in bordas do b.BackgroundTransparency = 1 - forca * 0.55 end
	-- vida
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local h = math.max(0, hum.Health)
	local pct = h / math.max(1, hum.MaxHealth)
	local sangra = char:GetAttribute("Sangrando") :: number? or 0
	vida.definir(pct)
	vida.cheia.BackgroundColor3 = if sangra > 0 and pisca then COR.sangue else COR.vida
	vida.critico(h > 0 and (pct < 0.25 or sangra >= 2))
	numeroVida.Text = tostring(math.ceil(h))
	vida.texto.Text = if h <= 0 then "MORTO"
		elseif sangra >= 2 then "SANGRANDO MUITO!"
		elseif sangra == 1 then "SANGRANDO"
		elseif char:GetAttribute("Remedio") then "+ANALGÉSICO"
		elseif pct < 0.25 then "MANCANDO"
		else ""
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
		infec.definir(inf / 100)
		infec.critico(est >= 3)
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
	termo.definir(math.clamp(T / 40, 0.05, 1))
	termo.cheia.BackgroundColor3 = if quente > 0 then rgb(230, 140 - math.min(quente, 4) * 20, 60)
		elseif frio > 0 then rgb(110, 170, 235) else COR.temp
	local estado = if quente > 3.5 then "INSOLAÇÃO!" elseif quente >= 2 then "MUITO CALOR" elseif quente > 0 then "CALOR"
		elseif frio > 3.5 then "HIPOTERMIA!" elseif frio >= 2 then "MUITO FRIO" elseif frio > 0 then "FRIO" else "CONFORTÁVEL"
	if char:GetAttribute("Aquecendo") then estado = if frio > 0 then "AQUECENDO (FRIO)" else "AQUECENDO" end
	termo.texto.Text = `{T}°C {estado}`
	termo.critico(quente > 3.5 or frio > 3.5)
	local mo = char:GetAttribute("Molhado") :: number? or 0
	molhado.caixa.Visible = mo > 0
	molhado.definir(mo / 100)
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
			jaCorreu = true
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
