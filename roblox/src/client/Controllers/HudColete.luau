--!strict
-- HUD do colete balístico: ícone em blocos e barra de 10 gomos com a durabilidade, no canto de cima à esquerda.
-- Pisca quando leva dano, avisa quando quebra e quanto falta para pegar outro na caixa.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local HudColete = {}
local jogador = Players.LocalPlayer
local rgb = Color3.fromRGB

local gui: ScreenGui
local caixa: Frame
local gomos: { Frame } = {}
local numero: TextLabel
local aviso: TextLabel
local conexoes: { RBXScriptConnection } = {}

local function bloco(pai: Instance, x: number, y: number, w: number, h: number, cor: Color3): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = cor
	f.Parent = pai
	return f
end

local function texto(pai: Instance, tam: number, cor: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Arcade
	t.TextSize = tam
	t.TextColor3 = cor
	t.TextStrokeTransparency = 0.4
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Parent = pai
	return t
end

local function criar()
	gui = Instance.new("ScreenGui")
	gui.Name = "Colete"
	gui.ResetOnSpawn = false
	caixa = Instance.new("Frame")
	caixa.Position = UDim2.fromOffset(16, 64)
	caixa.Size = UDim2.fromOffset(228, 52)
	caixa.BackgroundColor3 = rgb(24, 21, 18)
	caixa.BackgroundTransparency = 0.2
	caixa.Visible = false
	caixa.Parent = gui
	local borda = Instance.new("UIStroke")
	borda.Color = rgb(74, 63, 51)
	borda.Thickness = 2
	borda.Parent = caixa
	-- ícone do colete em blocos: painel oliva, alças, três bolsos coiote
	local oliva, coiote = rgb(75, 82, 50), rgb(138, 117, 83)
	bloco(caixa, 8, 12, 30, 32, oliva)
	bloco(caixa, 11, 6, 7, 8, oliva); bloco(caixa, 28, 6, 7, 8, oliva)
	bloco(caixa, 17, 12, 12, 6, rgb(24, 21, 18)) -- gola
	for i = 0, 2 do bloco(caixa, 10 + i * 9, 32, 8, 10, coiote) end
	local titulo = texto(caixa, 14, rgb(217, 199, 163))
	titulo.Text = "COLETE"
	titulo.Position = UDim2.fromOffset(48, 4)
	titulo.Size = UDim2.fromOffset(100, 16)
	numero = texto(caixa, 14, rgb(217, 199, 163))
	numero.Position = UDim2.fromOffset(170, 4)
	numero.Size = UDim2.fromOffset(50, 16)
	numero.TextXAlignment = Enum.TextXAlignment.Right
	for i = 1, 10 do gomos[i] = bloco(caixa, 48 + (i - 1) * 17, 24, 14, 20, rgb(150, 160, 104)) end
	aviso = texto(gui, 18, rgb(235, 120, 90))
	aviso.Position = UDim2.fromOffset(16, 122)
	aviso.Size = UDim2.fromOffset(400, 20)
	aviso.TextTransparency = 1
	aviso.TextStrokeTransparency = 1
	gui.Parent = jogador:WaitForChild("PlayerGui")
end

local function avisar(msg: string)
	aviso.Text = msg
	aviso.TextTransparency = 0
	aviso.TextStrokeTransparency = 0.4
	TweenService:Create(aviso, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

local ultimo = 0
local function atualizar(char: Model)
	local v = char:GetAttribute("Colete") :: number? or 0
	local max = char:GetAttribute("ColeteMax") :: number? or 100
	caixa.Visible = v > 0
	local frac = math.clamp(v / math.max(max, 1), 0, 1)
	local cheios = frac * 10
	local cor = if frac > 0.5 then rgb(150, 160, 104) elseif frac > 0.25 then rgb(214, 170, 60) else rgb(200, 70, 50)
	for i, g in gomos do
		g.BackgroundColor3 = cor
		g.BackgroundTransparency = if i <= math.ceil(cheios - 0.001) then 0 else 0.85
	end
	numero.Text = tostring(math.ceil(v))
	if v < ultimo and v > 0 then -- levou dano: a caixa pisca em vermelho
		caixa.BackgroundColor3 = rgb(120, 30, 24)
		TweenService:Create(caixa, TweenInfo.new(0.35), { BackgroundColor3 = rgb(24, 21, 18) }):Play()
	elseif v <= 0 and ultimo > 0 then
		avisar("COLETE QUEBROU!")
	elseif v > 0 and ultimo <= 0 then
		avisar("COLETE VESTIDO")
	end
	ultimo = v
end

local function ligar(char: Model)
	for _, c in conexoes do c:Disconnect() end
	table.clear(conexoes)
	ultimo = 0
	table.insert(conexoes, char:GetAttributeChangedSignal("Colete"):Connect(function() atualizar(char) end))
	table.insert(conexoes, char:GetAttributeChangedSignal("ColeteEspera"):Connect(function()
		local s = char:GetAttribute("ColeteEspera") :: number?
		if s then avisar(`OUTRO COLETE EM {math.floor(s)} S`) end
	end))
	atualizar(char)
end

function HudColete.start()
	criar()
	jogador.CharacterAdded:Connect(ligar)
	if jogador.Character then ligar(jogador.Character) end
end

return HudColete
