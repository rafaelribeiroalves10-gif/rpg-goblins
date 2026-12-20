--!strict
-- Versão beta: número da versão no canto da tela (todo mundo) e o PAINEL DE TESTE (tecla P), só para quem o
-- servidor marcou como testador (no Studio, o dono do jogo e Config.TESTADORES). Os botões só pedem; quem faz é o
-- servidor (Systems/Teste). Embaixo, o diagnóstico e os últimos erros do servidor e deste cliente, para tirar print
-- e mandar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local ScriptContext = game:GetService("ScriptContext")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local Itens = require(Shared:WaitForChild("Itens") :: ModuleScript) :: any
local evTeste = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Teste") :: RemoteEvent

local PainelTeste = {}

local jogador = Players.LocalPlayer
local rgb = Color3.fromRGB
local painel: Frame? = nil
local textoErros: TextLabel
local errosCliente: { string } = {}

local function texto(pai: Instance, t: string, tam: number, cor: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.Arcade
	l.TextSize = tam
	l.TextColor3 = cor or rgb(240, 230, 205)
	l.TextStrokeTransparency = 0.4
	l.Text = t
	l.Parent = pai
	return l
end

type Botao = { nome: string, cmd: string, arg: any }

local function secao(pai: Instance, ordem: number, titulo: string, botoes: { Botao })
	local caixa = Instance.new("Frame")
	caixa.BackgroundTransparency = 1
	caixa.Size = UDim2.new(1, -8, 0, 0)
	caixa.AutomaticSize = Enum.AutomaticSize.Y
	caixa.LayoutOrder = ordem
	caixa.Parent = pai
	local lista = Instance.new("UIListLayout")
	lista.SortOrder = Enum.SortOrder.LayoutOrder
	lista.Padding = UDim.new(0, 4)
	lista.Parent = caixa
	local t = texto(caixa, titulo, 14, rgb(214, 170, 60))
	t.Size = UDim2.new(1, 0, 0, 18)
	t.TextXAlignment = Enum.TextXAlignment.Left
	local grade = Instance.new("Frame")
	grade.BackgroundTransparency = 1
	grade.Size = UDim2.new(1, 0, 0, 0)
	grade.AutomaticSize = Enum.AutomaticSize.Y
	grade.LayoutOrder = 2
	grade.Parent = caixa
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.fromOffset(126, 26)
	g.CellPadding = UDim2.fromOffset(4, 4)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = grade
	for i, b in botoes do
		local bt = Instance.new("TextButton")
		bt.LayoutOrder = i
		bt.BackgroundColor3 = rgb(58, 48, 38)
		bt.BorderSizePixel = 0
		bt.AutoButtonColor = true
		bt.Font = Enum.Font.Arcade
		bt.TextSize = 11
		bt.TextColor3 = rgb(240, 230, 205)
		bt.TextWrapped = true
		bt.Text = b.nome
		local s = Instance.new("UIStroke")
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Color = rgb(90, 76, 60)
		s.Parent = bt
		bt.Parent = grade
		bt.Activated:Connect(function() evTeste:FireServer(b.cmd, b.arg) end)
	end
end

local function atualizarErros()
	if not textoErros then return end
	local partes: { string } = {}
	table.insert(partes, `VERSÃO {ReplicatedStorage:GetAttribute("Versao") or Config.VERSAO}`)
	local diag = ReplicatedStorage:GetAttribute("Diagnostico") :: string?
	if diag then table.insert(partes, "MAPA: " .. diag) end
	local init = ReplicatedStorage:GetAttribute("ErrosInit") :: string?
	local serv = ReplicatedStorage:GetAttribute("ErrosServidor") :: string?
	table.insert(partes, if init then "FALHAS AO INICIAR:\n" .. init else "SISTEMAS: TODOS INICIARAM")
	table.insert(partes, if serv then "ERROS DO SERVIDOR:\n" .. serv else "ERROS DO SERVIDOR: NENHUM")
	table.insert(partes, if #errosCliente > 0 then "ERROS DO CLIENTE:\n" .. table.concat(errosCliente, "\n") else "ERROS DO CLIENTE: NENHUM")
	textoErros.Text = table.concat(partes, "\n")
	textoErros.TextColor3 = if init or serv or #errosCliente > 0 then rgb(235, 120, 90) else rgb(150, 210, 120)
end

local function criarPainel(gui: ScreenGui)
	local quadro = Instance.new("Frame")
	painel = quadro
	quadro:SetAttribute("Tela", true) -- aberto: a câmera do ombro solta o cursor
	quadro.Name = "Painel"
	quadro.Visible = false
	quadro.AnchorPoint = Vector2.new(0, 0.5)
	quadro.Position = UDim2.new(0, 16, 0.5, 0)
	quadro.Size = UDim2.new(0, 556, 0.8, 0)
	quadro.BackgroundColor3 = rgb(24, 21, 18)
	quadro.BackgroundTransparency = 0.08
	quadro.BorderSizePixel = 0
	quadro.Parent = gui
	local s = Instance.new("UIStroke")
	s.Color = rgb(74, 63, 51)
	s.Thickness = 2
	s.Parent = quadro
	local titulo = texto(quadro, "PAINEL DE TESTE (BETA) - P FECHA", 16)
	titulo.Position = UDim2.fromOffset(10, 6)
	titulo.Size = UDim2.new(1, -20, 0, 22)
	titulo.TextXAlignment = Enum.TextXAlignment.Left
	local rolagem = Instance.new("ScrollingFrame")
	rolagem.BackgroundTransparency = 1
	rolagem.BorderSizePixel = 0
	rolagem.Position = UDim2.fromOffset(10, 34)
	rolagem.Size = UDim2.new(1, -16, 1, -42)
	rolagem.CanvasSize = UDim2.new()
	rolagem.AutomaticCanvasSize = Enum.AutomaticSize.Y
	rolagem.ScrollBarThickness = 6
	rolagem.Parent = quadro
	local lista = Instance.new("UIListLayout")
	lista.SortOrder = Enum.SortOrder.LayoutOrder
	lista.Padding = UDim.new(0, 10)
	lista.Parent = rolagem

	secao(rolagem, 1, "ARMAS (VEM COM MUNIÇÃO)", {
		{ nome = "GLOCK 9MM", cmd = "arma", arg = "pistola" }, { nome = "PISTOLA .40", cmd = "arma", arg = "pistola40" },
		{ nome = "REVÓLVER .38", cmd = "arma", arg = "revolver" }, { nome = "FUZIL AK", cmd = "arma", arg = "fuzil" },
		{ nome = "FUZIL 5,56", cmd = "arma", arg = "ia2" }, { nome = "ESCOPETA", cmd = "arma", arg = "escopeta" },
		{ nome = "MACHADO", cmd = "arma", arg = "machado" }, { nome = "3 GRANADAS", cmd = "arma", arg = "granada" },
		{ nome = "TODAS", cmd = "arma", arg = "todas" },
	})
	secao(rolagem, 2, "EQUIPAMENTO", {
		{ nome = "COLETE", cmd = "vestir", arg = "colete" }, { nome = "CAPACETE", cmd = "vestir", arg = "capacete" },
		{ nome = "MOCHILA", cmd = "vestir", arg = "mochila" }, { nome = "CINTO", cmd = "vestir", arg = "cinto" },
		{ nome = "TUDO", cmd = "vestir", arg = "tudo" },
	})
	local itens: { Botao } = {}
	for _, d in Itens.LISTA do
		if d.id ~= "granada" then table.insert(itens, { nome = string.upper(d.nome), cmd = "item", arg = d.id }) end
	end
	secao(rolagem, 3, "ITENS (VÃO PARA O INVENTÁRIO)", itens)
	secao(rolagem, 4, "VIDA, FOME E SEDE", {
		{ nome = "CURAR TUDO", cmd = "curar" }, { nome = "TOMAR 20 DE DANO", cmd = "dano", arg = 20 },
		{ nome = "TOMAR 60 DE DANO", cmd = "dano", arg = 60 }, { nome = "SANGRAR LEVE", cmd = "sangrar", arg = 1 },
		{ nome = "SANGRAR FORTE", cmd = "sangrar", arg = 2 }, { nome = "FOME E SEDE EM 10", cmd = "fome" },
		{ nome = "CANSAR", cmd = "cansar" }, { nome = "MODO DEUS", cmd = "deus" },
	})
	secao(rolagem, 5, "INFECÇÃO", {
		{ nome = "MORDIDA NOVA (10%)", cmd = "infectar", arg = 10 }, { nome = "FEBRE (40%)", cmd = "infectar", arg = 40 },
		{ nome = "GRAVE (70%)", cmd = "infectar", arg = 70 }, { nome = "TERMINAL (95%)", cmd = "infectar", arg = 95 },
		{ nome = "VIRAR ZUMBI (99%)", cmd = "infectar", arg = 99.4 }, { nome = "CURAR INFECÇÃO", cmd = "infectar", arg = 0 },
	})
	secao(rolagem, 6, "IR PARA", {
		{ nome = "NASCIMENTO", cmd = "ir", arg = "nascimento" }, { nome = "CARRO ABANDONADO", cmd = "ir", arg = "carro" }, { nome = "POÇO", cmd = "ir", arg = "poco" },
		{ nome = "BANCADA", cmd = "ir", arg = "bancada" }, { nome = "FARMÁCIA", cmd = "ir", arg = "farmacia" },
		{ nome = "DENTRO DA FARMÁCIA", cmd = "ir", arg = "dentro" }, { nome = "PRÉDIO 5 ANDARES", cmd = "ir", arg = "p5" },
		{ nome = "PRÉDIO 10 ANDARES", cmd = "ir", arg = "p10" }, { nome = "TELHADO DO 10", cmd = "ir", arg = "telhado" },
		{ nome = "PRÉDIO 15 ANDARES", cmd = "ir", arg = "p15" }, { nome = "VIATURA 4X4", cmd = "ir", arg = "viatura" },
		{ nome = "FOGUEIRA DO ACAMPAMENTO", cmd = "ir", arg = "fogueira" },
		{ nome = "CENTRO (AVENIDA)", cmd = "ir", arg = "centro" }, { nome = "PARQUE", cmd = "ir", arg = "parque" },
		{ nome = "ELEVADO (EM CIMA)", cmd = "ir", arg = "elevado" }, { nome = "EMBAIXO DO ELEVADO", cmd = "ir", arg = "embaixoElevado" },
		{ nome = "ESTRADA (SAÍDA)", cmd = "ir", arg = "estrada" }, { nome = "ESTRADA: VIADUTO", cmd = "ir", arg = "viaduto" },
		{ nome = "ESTRADA: PEDÁGIO", cmd = "ir", arg = "pedagio" },
		{ nome = "FAVELA (PÉ DO MORRO)", cmd = "ir", arg = "favela" }, { nome = "FAVELA (CAMPINHO NO TOPO)", cmd = "ir", arg = "favelaTopo" },
		{ nome = "HOTEL DESABADO", cmd = "ir", arg = "hotel" }, { nome = "HOTEL: TERRAÇO DO 3º", cmd = "ir", arg = "hotel3" },
		{ nome = "TORRE TOMBADA", cmd = "ir", arg = "torre" }, { nome = "DENTRO DA TORRE", cmd = "ir", arg = "dentroTorre" },
		{ nome = "SHOPPING DESABADO", cmd = "ir", arg = "shopping" },
	})
	secao(rolagem, 7, "MUNDO", {
		{ nome = "MEIO-DIA (CALOR)", cmd = "hora", arg = 13.5 }, { nome = "MADRUGADA (FRIO)", cmd = "hora", arg = 2.5 }, { nome = "QUASE NOITE", cmd = "hora", arg = 18.2 },
		{ nome = "NOITE (HORDA)", cmd = "hora", arg = 21 }, { nome = "AMANHECER", cmd = "hora", arg = 6.3 },
		{ nome = "5 ZUMBIS PERTO", cmd = "zumbis", arg = 5 }, { nome = "BRUTAMONTES", cmd = "brutamontes" },
		{ nome = "MATAR ZUMBIS", cmd = "matarZumbis" }, { nome = "ENCHER NINHOS", cmd = "ninhos" }, { nome = "ALARME DE CARRO", cmd = "alarme" }, { nome = "PISTA DE OBSTÁCULOS", cmd = "obstaculos" },
		{ nome = "ESCONDERIJO", cmd = "esconderijo" },
		{ nome = "TEMPO: LIMPO", cmd = "tempo", arg = "limpo" }, { nome = "TEMPO: CHUVA", cmd = "tempo", arg = "chuva" },
		{ nome = "TEMPO: TEMPESTADE", cmd = "tempo", arg = "tempestade" }, { nome = "TEMPO: NEBLINA", cmd = "tempo", arg = "neblina" }, { nome = "LOOT AQUI", cmd = "loot" },
	})
	local diag = Instance.new("Frame")
	diag.BackgroundColor3 = rgb(16, 14, 12)
	diag.BorderSizePixel = 0
	diag.Size = UDim2.new(1, -8, 0, 0)
	diag.AutomaticSize = Enum.AutomaticSize.Y
	diag.LayoutOrder = 8
	diag.Parent = rolagem
	textoErros = texto(diag, "", 11)
	textoErros.Font = Enum.Font.Code
	textoErros.Size = UDim2.new(1, -12, 0, 0)
	textoErros.Position = UDim2.fromOffset(6, 6)
	textoErros.AutomaticSize = Enum.AutomaticSize.Y
	textoErros.TextWrapped = true
	textoErros.TextXAlignment = Enum.TextXAlignment.Left
	textoErros.TextYAlignment = Enum.TextYAlignment.Top
	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = diag
	atualizarErros()
end

function PainelTeste.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Beta"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = jogador:WaitForChild("PlayerGui")
	-- versão no canto (todo mundo vê)
	local v = texto(gui, `FIM DO MUNDO  v{Config.VERSAO}`, 12, rgb(220, 205, 170))
	v.AnchorPoint = Vector2.new(1, 1)
	v.Position = UDim2.new(1, -8, 1, -4)
	v.Size = UDim2.fromOffset(300, 16)
	v.TextXAlignment = Enum.TextXAlignment.Right
	v.TextTransparency = 0.25
	if not Config.BETA then return end
	-- erros deste cliente
	ScriptContext.Error:Connect(function(msg: string, pilha: string)
		local linha = string.match(pilha, "[^\n]+") or ""
		table.insert(errosCliente, 1, string.sub(`{msg} ({linha})`, 1, 220))
		if #errosCliente > 8 then table.remove(errosCliente) end
		atualizarErros()
	end)
	for _, nome in { "ErrosInit", "ErrosServidor", "Diagnostico" } do
		ReplicatedStorage:GetAttributeChangedSignal(nome):Connect(atualizarErros)
	end
	-- o servidor diz se este jogador pode testar
	local function preparar()
		if jogador:GetAttribute("Testador") ~= true or painel then return end
		criarPainel(gui)
		v.Text = `FIM DO MUNDO  v{Config.VERSAO}  ·  P: PAINEL DE TESTE`
		ContextActionService:BindAction("PainelTeste", function(_, estado)
			local q = painel
			if estado == Enum.UserInputState.Begin and q then q.Visible = not q.Visible end
			return Enum.ContextActionResult.Sink
		end, false, Enum.KeyCode.P)
	end
	jogador:GetAttributeChangedSignal("Testador"):Connect(preparar)
	preparar()
end

return PainelTeste
