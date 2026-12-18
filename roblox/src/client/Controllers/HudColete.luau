--!strict
-- HUD da proteção (colete balístico e capacete): ícone em blocos e barra de 10 gomos com a durabilidade de cada um,
-- no canto de cima à esquerda, e a mochila com as bandagens (tecla H cura). Pisca quando leva dano, avisa quando quebra e quanto falta para pegar outro na caixa.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local evBandagem = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("UsarBandagem") :: RemoteEvent

local HudColete = {}
local jogador = Players.LocalPlayer
local rgb = Color3.fromRGB

local gui: ScreenGui
local aviso: TextLabel
local conexoes: { RBXScriptConnection } = {}

type Linha = { nome: string, rotulo: string, caixa: Frame, gomos: { Frame }, numero: TextLabel, ultimo: number }
local linhas: { Linha } = {}
local caixaMochila: Frame
local bandagens: { Frame } = {}
local dicaMochila: TextLabel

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

-- uma linha do HUD (colete ou capacete) com ícone em blocos e barra de 10 gomos
local function criarLinha(nome: string, rotulo: string, icone: (Frame) -> ()): Linha
	local caixa = Instance.new("Frame")
	caixa.Size = UDim2.fromOffset(228, 52)
	caixa.BackgroundColor3 = rgb(24, 21, 18)
	caixa.BackgroundTransparency = 0.2
	caixa.Visible = false
	caixa.LayoutOrder = #linhas
	caixa.Parent = gui:FindFirstChild("Lista")
	local borda = Instance.new("UIStroke")
	borda.Color = rgb(74, 63, 51)
	borda.Thickness = 2
	borda.Parent = caixa
	icone(caixa)
	local titulo = texto(caixa, 14, rgb(217, 199, 163))
	titulo.Text = rotulo
	titulo.Position = UDim2.fromOffset(48, 4)
	titulo.Size = UDim2.fromOffset(100, 16)
	local numero = texto(caixa, 14, rgb(217, 199, 163))
	numero.Position = UDim2.fromOffset(170, 4)
	numero.Size = UDim2.fromOffset(50, 16)
	numero.TextXAlignment = Enum.TextXAlignment.Right
	local gomos: { Frame } = {}
	for i = 1, 10 do gomos[i] = bloco(caixa, 48 + (i - 1) * 17, 24, 14, 20, rgb(150, 160, 104)) end
	local l: Linha = { nome = nome, rotulo = rotulo, caixa = caixa, gomos = gomos, numero = numero, ultimo = 0 }
	table.insert(linhas, l)
	return l
end

local function criar()
	gui = Instance.new("ScreenGui")
	gui.Name = "Protecao"
	gui.ResetOnSpawn = false
	local lista = Instance.new("Frame")
	lista.Name = "Lista"
	lista.BackgroundTransparency = 1
	lista.Position = UDim2.fromOffset(16, 64)
	lista.Size = UDim2.fromOffset(240, 180)
	lista.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = lista
	local oliva, coiote = rgb(75, 82, 50), rgb(138, 117, 83)
	criarLinha("Colete", "COLETE", function(c) -- painel oliva, alças, três bolsos coiote
		bloco(c, 8, 12, 30, 32, oliva)
		bloco(c, 11, 6, 7, 8, oliva); bloco(c, 28, 6, 7, 8, oliva)
		bloco(c, 17, 12, 12, 6, rgb(24, 21, 18))
		for i = 0, 2 do bloco(c, 10 + i * 9, 32, 8, 10, coiote) end
	end)
	criarLinha("Capacete", "CAPACETE", function(c) -- casco em degraus com óculos âmbar
		bloco(c, 14, 8, 18, 5, oliva); bloco(c, 10, 13, 26, 8, oliva); bloco(c, 8, 21, 30, 14, oliva)
		bloco(c, 11, 22, 10, 7, rgb(168, 118, 44)); bloco(c, 25, 22, 10, 7, rgb(168, 118, 44))
		bloco(c, 8, 35, 5, 8, oliva); bloco(c, 33, 35, 5, 8, oliva)
	end)
	-- mochila: ícone em blocos, bandagens (quadradinho branco com cruz) e a dica da tecla
	caixaMochila = Instance.new("Frame")
	caixaMochila.Size = UDim2.fromOffset(228, 52)
	caixaMochila.BackgroundColor3 = rgb(24, 21, 18)
	caixaMochila.BackgroundTransparency = 0.2
	caixaMochila.Visible = false
	caixaMochila.LayoutOrder = 10
	caixaMochila.Parent = lista
	local borda = Instance.new("UIStroke")
	borda.Color = rgb(74, 63, 51)
	borda.Thickness = 2
	borda.Parent = caixaMochila
	local lona, couro = rgb(122, 95, 62), rgb(61, 42, 26)
	bloco(caixaMochila, 9, 14, 28, 30, lona); bloco(caixaMochila, 8, 7, 30, 9, rgb(74, 90, 106)) -- corpo e saco de dormir
	bloco(caixaMochila, 9, 16, 28, 7, rgb(94, 71, 45)); bloco(caixaMochila, 14, 30, 18, 12, rgb(143, 117, 80)) -- aba e bolso
	bloco(caixaMochila, 13, 16, 3, 12, couro); bloco(caixaMochila, 30, 16, 3, 12, couro)
	local titulo = texto(caixaMochila, 14, rgb(217, 199, 163))
	titulo.Text = "MOCHILA"
	titulo.Position = UDim2.fromOffset(48, 4)
	titulo.Size = UDim2.fromOffset(100, 16)
	dicaMochila = texto(caixaMochila, 12, rgb(170, 160, 135))
	dicaMochila.Text = "H CURA"
	dicaMochila.Position = UDim2.fromOffset(150, 28)
	dicaMochila.Size = UDim2.fromOffset(70, 16)
	dicaMochila.TextXAlignment = Enum.TextXAlignment.Right
	for i = 1, 3 do
		local b = bloco(caixaMochila, 48 + (i - 1) * 26, 24, 20, 20, rgb(233, 228, 214))
		bloco(b, 8, 3, 4, 14, rgb(170, 40, 32)); bloco(b, 3, 8, 14, 4, rgb(170, 40, 32))
		bandagens[i] = b
	end
	aviso = texto(gui, 18, rgb(235, 120, 90))
	aviso.Position = UDim2.fromOffset(16, 244)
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

local function atualizar(char: Model, l: Linha)
	local v = char:GetAttribute(l.nome) :: number? or 0
	local max = char:GetAttribute(l.nome .. "Max") :: number? or 100
	l.caixa.Visible = v > 0
	local frac = math.clamp(v / math.max(max, 1), 0, 1)
	local cor = if frac > 0.5 then rgb(150, 160, 104) elseif frac > 0.25 then rgb(214, 170, 60) else rgb(200, 70, 50)
	for i, g in l.gomos do
		g.BackgroundColor3 = cor
		g.BackgroundTransparency = if i <= math.ceil(frac * 10 - 0.001) then 0 else 0.85
	end
	l.numero.Text = tostring(math.ceil(v))
	if v < l.ultimo and v > 0 then -- levou dano: a caixa pisca em vermelho
		l.caixa.BackgroundColor3 = rgb(120, 30, 24)
		TweenService:Create(l.caixa, TweenInfo.new(0.35), { BackgroundColor3 = rgb(24, 21, 18) }):Play()
	elseif v <= 0 and l.ultimo > 0 then
		avisar(`{l.rotulo} QUEBROU!`)
	elseif v > 0 and l.ultimo <= 0 then
		avisar(`{l.rotulo} VESTIDO`)
	end
	l.ultimo = v
end

local function atualizarMochila(char: Model)
	caixaMochila.Visible = char:GetAttribute("Mochila") == true
	local n = char:GetAttribute("Bandagens") :: number? or 0
	for i, b in bandagens do
		b.BackgroundTransparency = if i <= n then 0 else 0.85
		for _, c in b:GetChildren() do
			if c:IsA("Frame") then c.BackgroundTransparency = b.BackgroundTransparency end
		end
	end
	dicaMochila.Text = if char:GetAttribute("Enfaixando") then "ENFAIXANDO" else "H CURA"
end

local function ligar(char: Model)
	for _, c in conexoes do c:Disconnect() end
	table.clear(conexoes)
	for _, nome in { "Mochila", "Bandagens", "Enfaixando" } do
		table.insert(conexoes, char:GetAttributeChangedSignal(nome):Connect(function() atualizarMochila(char) end))
	end
	table.insert(conexoes, char:GetAttributeChangedSignal("Mochila"):Connect(function()
		if char:GetAttribute("Mochila") then avisar("MOCHILA: +2 GRANADAS E 3 BANDAGENS (H)") end
	end))
	table.insert(conexoes, char:GetAttributeChangedSignal("MochilaEspera"):Connect(function()
		local s = char:GetAttribute("MochilaEspera") :: number?
		if s then avisar(`OUTRA MOCHILA EM {math.floor(s)} S`) end
	end))
	atualizarMochila(char)
	for _, l in linhas do
		l.ultimo = 0
		table.insert(conexoes, char:GetAttributeChangedSignal(l.nome):Connect(function() atualizar(char, l) end))
		table.insert(conexoes, char:GetAttributeChangedSignal(l.nome .. "Espera"):Connect(function()
			local s = char:GetAttribute(l.nome .. "Espera") :: number?
			if s then avisar(`OUTRO {l.rotulo} EM {math.floor(s)} S`) end
		end))
		atualizar(char, l)
	end
end

function HudColete.start()
	criar()
	ContextActionService:BindAction("UsarBandagem", function(_, estado)
		if estado ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
		local char = jogador.Character
		if not char or not char:GetAttribute("Mochila") then return Enum.ContextActionResult.Pass end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if (char:GetAttribute("Bandagens") :: number? or 0) <= 0 then
			avisar("SEM BANDAGEM")
		elseif hum and hum.Health >= hum.MaxHealth then
			avisar("VIDA CHEIA")
		else
			evBandagem:FireServer()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.H, Enum.KeyCode.DPadUp)
	jogador.CharacterAdded:Connect(ligar)
	if jogador.Character then ligar(jogador.Character) end
end

return HudColete
