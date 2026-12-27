--!strict
-- HUD da proteção (colete balístico e capacete): plaquinha com ícone e barra de 10 gomos com a durabilidade de cada um,
-- no canto de cima à esquerda (celular: à direita, ao lado do ☰). Pisca quando leva dano, avisa quando quebra e quanto
-- falta para pegar outro na caixa.
local Players = game:GetService("Players")
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local COR = TemaUI.COR

local HudColete = {}
local jogador = Players.LocalPlayer
local LARG = if TemaUI.celular() then 160 else 200 -- largura da plaquinha

local gui: ScreenGui
local aviso: TextLabel
local conexoes: { RBXScriptConnection } = {}

type Linha = { nome: string, rotulo: string, caixa: Frame, gomos: { Frame }, numero: TextLabel, ultimo: number }
local linhas: { Linha } = {}

-- uma linha do HUD (colete ou capacete)
local function criarLinha(nome: string, rotulo: string, icone: string): Linha
	local caixa = TemaUI.quadro(gui:FindFirstChild("Lista") :: Instance, "chapa", 0, 0, LARG, 46) :: Frame
	caixa.Visible = false
	caixa.LayoutOrder = #linhas
	TemaUI.icone(caixa, icone, UDim2.fromOffset(23, 23)).ZIndex = 2
	TemaUI.tituloPapel(caixa, 14, nil, { Text = rotulo, Position = UDim2.fromOffset(42, 6), Size = UDim2.fromOffset(100, 18), TextWrapped = false })
	local numero = TemaUI.tituloPapel(caixa, 14, COR.ferrugem, { Position = UDim2.new(1, -62, 0, 6), Size = UDim2.fromOffset(50, 18), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false }) :: TextLabel
	local gomos: { Frame } = {}
	local trilho = TemaUI.quadro(caixa, "trilho", 40, 24, LARG - 50, 14)
	local passo = (LARG - 60) // 10
	for i = 1, 10 do gomos[i] = TemaUI.bloco(trilho, 6 + (i - 1) * passo, 2, passo - 2, 10, COR.ok) end
	local l: Linha = { nome = nome, rotulo = rotulo, caixa = caixa, gomos = gomos, numero = numero, ultimo = 0 }
	table.insert(linhas, l)
	return l
end

local function criar()
	gui = Instance.new("ScreenGui")
	gui.Name = "Protecao"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local lista = Instance.new("Frame")
	lista.Name = "Lista"
	lista.BackgroundTransparency = 1
	lista.Size = UDim2.fromOffset(LARG, 96)
	lista.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 2)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = lista
	criarLinha("Colete", "COLETE", "colete")
	criarLinha("Capacete", "CAPACETE", "capacete")
	aviso = TemaUI.titulo(gui, 18, Color3.fromRGB(255, 194, 174), { Size = UDim2.fromOffset(300, 22), TextWrapped = false, TextTransparency = 1 })
	TemaUI.escalar(lista, function(e: number)
		local cel = TemaUI.celular()
		lista.AnchorPoint = Vector2.new(if cel then 1 else 0, 0)
		lista.Position = if cel then UDim2.new(1, -60, 0, 62) else UDim2.fromOffset(16, 64)
		aviso.AnchorPoint = lista.AnchorPoint
		aviso.TextXAlignment = if cel then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		aviso.Position = if cel then UDim2.new(1, -228, 0, 112) else UDim2.fromOffset(16, 64 + 104 * e)
	end)
	TemaUI.escalar(aviso)
	gui.Parent = jogador:WaitForChild("PlayerGui")
end

local function avisar(msg: string)
	aviso.Text = msg
	TemaUI.estourar(aviso)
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
		TemaUI.piscar(l.caixa, COR.vermelho, 0.35)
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
