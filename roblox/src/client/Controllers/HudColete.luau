--!strict
-- HUD da proteção (colete balístico e capacete): ícone em blocos e barra de 10 gomos com a durabilidade de cada um,
-- no canto de cima à esquerda. Pisca quando leva dano, avisa quando quebra e quanto falta para pegar outro na caixa.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local COR = TemaUI.COR

local HudColete = {}
local jogador = Players.LocalPlayer
local rgb = Color3.fromRGB

local gui: ScreenGui
local aviso: TextLabel
local conexoes: { RBXScriptConnection } = {}

type Linha = { nome: string, rotulo: string, caixa: Frame, gomos: { Frame }, numero: TextLabel, ultimo: number }
local linhas: { Linha } = {}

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
	return TemaUI.titulo(pai, tam, cor, { TextWrapped = false }) :: TextLabel
end

-- uma linha do HUD (colete ou capacete) com ícone em blocos e barra de 10 gomos
local function criarLinha(nome: string, rotulo: string, icone: (Frame) -> ()): Linha
	local caixa = Instance.new("Frame")
	caixa.Size = UDim2.fromOffset(228, 52)
	caixa.BackgroundColor3 = COR.painel
	caixa.BackgroundTransparency = 0.1
	caixa.BorderSizePixel = 0
	caixa.Visible = false
	caixa.LayoutOrder = #linhas
	caixa.Parent = gui:FindFirstChild("Lista")
	TemaUI.cantos(caixa, 8)
	TemaUI.contorno(caixa, 2.5)
	TemaUI.volume(caixa, 0.3)
	local selo = TemaUI.selo(caixa, 4, 4, 44, COR.fuligem) -- ícone num selo redondo (desenho 46x48 encolhido)
	local desenho = Instance.new("Frame")
	desenho.BackgroundTransparency = 1
	desenho.Size = UDim2.fromOffset(46, 48)
	desenho.Position = UDim2.fromOffset(-1, -2)
	desenho.Parent = selo
	local enc = Instance.new("UIScale")
	enc.Scale = 0.9
	enc.Parent = desenho
	icone(desenho)
	local titulo = texto(caixa, 14, COR.poeira)
	titulo.Text = rotulo
	titulo.Position = UDim2.fromOffset(48, 4)
	titulo.Size = UDim2.fromOffset(100, 16)
	local numero = texto(caixa, 16, COR.papel)
	numero.Position = UDim2.fromOffset(170, 4)
	numero.Size = UDim2.fromOffset(50, 16)
	numero.TextXAlignment = Enum.TextXAlignment.Right
	local gomos: { Frame } = {}
	local trilho = bloco(caixa, 52, 23, 168, 22, COR.buraco) -- gomos dentro de um buraco com contorno
	TemaUI.cantos(trilho, 5)
	TemaUI.contorno(trilho, 2)
	for i = 1, 10 do
		local g = bloco(trilho, 3 + (i - 1) * 16.5, 3, 13, 16, COR.ok)
		TemaUI.cantos(g, 3)
		TemaUI.volume(g, 0.35)
		gomos[i] = g
	end
	local l: Linha = { nome = nome, rotulo = rotulo, caixa = caixa, gomos = gomos, numero = numero, ultimo = 0 }
	table.insert(linhas, l)
	return l
end

local function criar()
	gui = Instance.new("ScreenGui")
	gui.Name = "Protecao"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local lista = Instance.new("Frame")
	lista.Name = "Lista"
	lista.BackgroundTransparency = 1
	lista.Position = UDim2.fromOffset(16, 64)
	lista.Size = UDim2.fromOffset(240, 160)
	lista.Parent = gui
	-- encolhe no celular; em tela onde a lista bateria nas barras de vida/fome (HudSobrevivencia, 820 de largura
	-- no meio), desce para baixo delas
	TemaUI.escalar(lista, function(e: number)
		local cam = workspace.CurrentCamera
		local largura = if cam then cam.ViewportSize.X else 1280
		lista.Position = UDim2.fromOffset(16, if largura < 32 + 1308 * e then 64 + 120 * e else 64)
	end)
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
	aviso = texto(lista, 18, COR.ferrugem) -- vai junto da lista (encolhe com ela no celular)
	aviso.LayoutOrder = 99
	aviso.Size = UDim2.fromOffset(400, 22)
	aviso.TextTransparency = 1
	local sa = aviso:FindFirstChildOfClass("UIStroke")
	if sa then sa.Transparency = 1 end
	gui.Parent = jogador:WaitForChild("PlayerGui")
end

local function avisar(msg: string)
	aviso.Text = msg
	TemaUI.estourar(aviso, -2)
	TemaUI.sumir(aviso, 1.2, 1.8)
end

local function atualizar(char: Model, l: Linha)
	local v = char:GetAttribute(l.nome) :: number? or 0
	local max = char:GetAttribute(l.nome .. "Max") :: number? or 100
	l.caixa.Visible = v > 0
	local frac = math.clamp(v / math.max(max, 1), 0, 1)
	local cor = if frac > 0.5 then COR.ok elseif frac > 0.25 then COR.alerta else COR.vida
	for i, g in l.gomos do
		g.BackgroundColor3 = cor
		g.BackgroundTransparency = if i <= math.ceil(frac * 10 - 0.001) then 0 else 0.85
	end
	l.numero.Text = tostring(math.ceil(v))
	if v < l.ultimo and v > 0 then -- levou dano: a caixa pisca em vermelho
		l.caixa.BackgroundColor3 = COR.vermelho
		TweenService:Create(l.caixa, TweenInfo.new(0.35), { BackgroundColor3 = COR.painel }):Play()
		TemaUI.pular(l.caixa, 1.08, 0.2)
	elseif v <= 0 and l.ultimo > 0 then
		avisar(`{l.rotulo} QUEBROU!`)
	elseif v > 0 and l.ultimo <= 0 then
		avisar(`{l.rotulo} VESTIDO`)
	end
	l.ultimo = v
end

local function ligar(char: Model)
	for _, c in conexoes do c:Disconnect() end
	table.clear(conexoes)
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
	jogador.CharacterAdded:Connect(ligar)
	if jogador.Character then ligar(jogador.Character) end
end

return HudColete
