--!strict
-- Versão beta: número da versão no canto da tela (todo mundo) e o PAINEL DE TESTE (tecla P), só para quem o
-- servidor marcou como testador (no Studio, o dono do jogo e Config.TESTADORES). Os botões só pedem; quem faz é o
-- servidor (Systems/Teste). Embaixo, o diagnóstico e os últimos erros do servidor e deste cliente, para tirar print
-- e mandar. Visual do TemaUI; os botões (centenas) usam a letra normal para não pesar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local ScriptContext = game:GetService("ScriptContext")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local ChefesModelo = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ChefesModelo") :: ModuleScript) :: any
local Itens = require(Shared:WaitForChild("Itens") :: ModuleScript) :: any
local evTeste = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Teste") :: RemoteEvent
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local GramaMundo = require(script.Parent:WaitForChild("GramaMundo") :: ModuleScript) :: any
local MiudezasMundo = require(script.Parent:WaitForChild("MiudezasMundo") :: ModuleScript) :: any
local COR = TemaUI.COR

local PainelTeste = {}

local jogador = Players.LocalPlayer
local painel: Frame? = nil
local textoErros: TextLabel
local errosCliente: { string } = {}

type Botao = { nome: string, cmd: string, arg: any, aqui: ((TextButton) -> ())? } -- aqui: resolve neste cliente, sem pedir ao servidor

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
	local suporte = Instance.new("Frame")
	suporte.BackgroundTransparency = 1
	suporte.Size = UDim2.new(1, 0, 0, 32)
	suporte.Parent = caixa
	TemaUI.etiqueta(suporte, titulo)
	local grade = Instance.new("Frame")
	grade.BackgroundTransparency = 1
	grade.Size = UDim2.new(1, 0, 0, 0)
	grade.AutomaticSize = Enum.AutomaticSize.Y
	grade.LayoutOrder = 2
	grade.Parent = caixa
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.fromOffset(126, if TemaUI.celular() then 44 else 32)
	g.CellPadding = UDim2.fromOffset(4, 4)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = grade
	for i, b in botoes do
		local bt = TemaUI.botao(nil, b.nome, COR.poeira, { LayoutOrder = i, Size = UDim2.fromScale(1, 1) }, true) :: TextButton
		bt.Parent = grade
		bt.Activated:Connect(function()
			if b.aqui then b.aqui(bt) else evTeste:FireServer(b.cmd, b.arg) end
		end)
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
	textoErros.TextColor3 = if init or serv or #errosCliente > 0 then COR.ferrugem else COR.okTexto
end

local function criarPainel(gui: ScreenGui)
	local quadro = TemaUI.painel(nil, {
		Name = "Painel", Visible = false, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.new(0, 556, 0.8, 0),
	}) :: Frame
	painel = quadro
	quadro:SetAttribute("Tela", true) -- aberto: a câmera do ombro solta o cursor
	quadro.Parent = gui
	TemaUI.escalar(quadro, function(e: number) quadro.Size = UDim2.new(0, 556, 0.8 / e, 0) end, Vector2.new(580, 0)) -- celular: mesma altura
	TemaUI.tituloPapel(quadro, 18, COR.ferrugem, { Text = "PAINEL DE TESTE (BETA) - P FECHA", Position = UDim2.fromOffset(18, 14), Size = UDim2.new(1, -36, 0, 20), TextWrapped = false })
	local rolagem = Instance.new("ScrollingFrame")
	rolagem.BackgroundTransparency = 1
	rolagem.BorderSizePixel = 0
	rolagem.Position = UDim2.fromOffset(16, 38)
	rolagem.Size = UDim2.new(1, -28, 1, -54)
	rolagem.CanvasSize = UDim2.new()
	rolagem.AutomaticCanvasSize = Enum.AutomaticSize.Y
	rolagem.ScrollBarThickness = 6
	rolagem.ScrollBarImageColor3 = COR.madeira
	rolagem.Parent = quadro
	local lista = Instance.new("UIListLayout")
	lista.SortOrder = Enum.SortOrder.LayoutOrder
	lista.Padding = UDim.new(0, 10)
	lista.Parent = rolagem

	secao(rolagem, 1, "ARMAS (VEM COM MUNIÇÃO)", {
		{ nome = "GLOCK 9MM", cmd = "arma", arg = "pistola" }, { nome = "PISTOLA .40", cmd = "arma", arg = "pistola40" }, { nome = "PISTOLA CASEIRA", cmd = "arma", arg = "sucata" },
		{ nome = "REVÓLVER .38", cmd = "arma", arg = "revolver" }, { nome = "FUZIL AK", cmd = "arma", arg = "fuzil" },
		{ nome = "FUZIL 5,56", cmd = "arma", arg = "ia2" }, { nome = "ESCOPETA", cmd = "arma", arg = "escopeta" },
		{ nome = "MACHADO", cmd = "arma", arg = "machado" }, { nome = "3 GRANADAS", cmd = "arma", arg = "granada" },
		{ nome = "TELEGUIADA", cmd = "arma", arg = "teleguiada" }, { nome = "BAZUCA", cmd = "arma", arg = "bazuca" }, { nome = "SNIPER", cmd = "arma", arg = "sniper" }, { nome = "CANO DUPLO", cmd = "arma", arg = "dupla" }, { nome = "GIRATÓRIA", cmd = "arma", arg = "giratoria" }, { nome = "TODAS", cmd = "arma", arg = "todas" },
	})
	secao(rolagem, 2, "EQUIPAMENTO", {
		{ nome = "COLETE", cmd = "vestir", arg = "colete" }, { nome = "CAPACETE", cmd = "vestir", arg = "capacete" },
		{ nome = "MOCHILA", cmd = "vestir", arg = "mochila" }, { nome = "CINTO", cmd = "vestir", arg = "cinto" },
		{ nome = "TUDO", cmd = "vestir", arg = "tudo" },
		{ nome = "TANQUE CHEIO", cmd = "tanque", arg = "cheio" }, { nome = "TANQUE SECO", cmd = "tanque", arg = "seco" },
	})
	local itens: { Botao } = {}
	for _, d in Itens.LISTA do
		if d.id ~= "granada" then table.insert(itens, { nome = TemaUI.maiusculas(d.nome), cmd = "item", arg = d.id }) end
	end
	secao(rolagem, 3, "ITENS (VÃO PARA O INVENTÁRIO)", itens)
	secao(rolagem, 4, "VIDA, FOME E SEDE", {
		{ nome = "CURAR TUDO", cmd = "curar" }, { nome = "TOMAR 20 DE DANO", cmd = "dano", arg = 20 },
		{ nome = "TOMAR 60 DE DANO", cmd = "dano", arg = 60 }, { nome = "SANGRAR LEVE", cmd = "sangrar", arg = 1 },
		{ nome = "SANGRAR FORTE", cmd = "sangrar", arg = 2 }, { nome = "FOME E SEDE EM 10", cmd = "fome" },
		{ nome = "CANSAR", cmd = "cansar" }, { nome = "MODO DEUS", cmd = "deus" },
		{ nome = "+5 ROLAGENS (GENES)", cmd = "genes", arg = 5 }, { nome = "TIRAR GENES", cmd = "genes", arg = 0 },
	})
	secao(rolagem, 5, "INFECÇÃO", {
		{ nome = "MORDIDA NOVA (10%)", cmd = "infectar", arg = 10 }, { nome = "FEBRE (40%)", cmd = "infectar", arg = 40 },
		{ nome = "GRAVE (70%)", cmd = "infectar", arg = 70 }, { nome = "TERMINAL (95%)", cmd = "infectar", arg = 95 },
		{ nome = "VIRAR ZUMBI (99%)", cmd = "infectar", arg = 99.4 }, { nome = "CURAR INFECÇÃO", cmd = "infectar", arg = 0 },
	})
	secao(rolagem, 6, "IR PARA", if Config.MAPA_ESTILO == "escola" then {
		{ nome = "NASCIMENTO", cmd = "ir", arg = "nascimento" },
		{ nome = "PORTÃO (FORA)", cmd = "ir", arg = "portao" },
		{ nome = "ANDAR DE CIMA", cmd = "ir", arg = "salas" },
		{ nome = "TORRE DE VIGIA", cmd = "ir", arg = "torreVigia" },
		{ nome = "BANCADA", cmd = "ir", arg = "bancada" },
		{ nome = "PRAÇA", cmd = "ir", arg = "praca" }, { nome = "IGREJA", cmd = "ir", arg = "igreja" }, { nome = "TORRE DO SINO", cmd = "ir", arg = "sino" }, { nome = "POSTO DE GASOLINA", cmd = "ir", arg = "posto" }, { nome = "CAMINHÃO-TANQUE", cmd = "ir", arg = "tanque" },
		{ nome = "SHOPPING", cmd = "ir", arg = "dentroShopping" }, { nome = "PARQUE DA ALEGRIA", cmd = "ir", arg = "parque" }, { nome = "BAIRRINHO (SOBRADO)", cmd = "ir", arg = "bairrinho" }, { nome = "PREDIOS FALSOS", cmd = "ir", arg = "torres" }, { nome = "RIO TIETE E PONTE", cmd = "ir", arg = "rio" }, { nome = "OUTRA MARGEM", cmd = "ir", arg = "rioOutroLado" }, { nome = "FAVELA (CAMPINHO NO TOPO)", cmd = "ir", arg = "morroTopo" },
		{ nome = "VILA MILITAR", cmd = "ir", arg = "vila" }, { nome = "CAIXA-D'ÁGUA", cmd = "ir", arg = "caixaDagua" }, { nome = "CAMPO DE EVACUAÇÃO", cmd = "ir", arg = "campo" }, { nome = "CLUBE DE TIRO", cmd = "ir", arg = "clube" }, { nome = "BARREIRA DO QUARTEL", cmd = "ir", arg = "barreira" },
		{ nome = "QUARTEL (PORTÃO)", cmd = "ir", arg = "quartel" }, { nome = "QUARTEL: PÁTIO", cmd = "ir", arg = "quartelPatio" }, { nome = "QUARTEL: ARSENAL", cmd = "ir", arg = "arsenal" },
		{ nome = "QUARTEL: ENFERMARIA", cmd = "ir", arg = "enfermaria" }, { nome = "QUARTEL: COMANDO", cmd = "ir", arg = "comando" },
		{ nome = "HOSPITAL (ENTRADA)", cmd = "ir", arg = "hospital" }, { nome = "HOSPITAL: PRONTO-SOCORRO", cmd = "ir", arg = "hospitalPS" }, { nome = "HOSPITAL: UTI (1º ANDAR)", cmd = "ir", arg = "hospitalUTI" },
		{ nome = "HOSPITAL: ALA DESABADA", cmd = "ir", arg = "hospitalAla" }, { nome = "HOSPITAL: TELHADO", cmd = "ir", arg = "hospitalTelhado" },
		{ nome = "FÁBRICA (PORTÃO)", cmd = "ir", arg = "fabrica" }, { nome = "CAMINHÃO DA FÁBRICA", cmd = "ir", arg = "caminhao" }, { nome = "FÁBRICA: GALPÃO", cmd = "ir", arg = "fabricaGalpao" }, { nome = "FÁBRICA: ALMOXARIFADO", cmd = "ir", arg = "fabricaPecas" },
		{ nome = "FÁBRICA: SALA DE CIMA", cmd = "ir", arg = "fabricaSala" }, { nome = "FÁBRICA: TELHADO", cmd = "ir", arg = "fabricaTelhado" }, { nome = "FERRO-VELHO", cmd = "ir", arg = "ferroVelho" },
		{ nome = "BUEIRO (NA RUA)", cmd = "ir", arg = "bueiro" }, { nome = "ESGOTO", cmd = "ir", arg = "esgoto" },
		{ nome = "ESGOTO DA AVENIDA", cmd = "ir", arg = "esgotoAvenida" }, { nome = "ESGOTO: PERTO DO NINHO", cmd = "ir", arg = "esgotoNinho" },
		{ nome = "POÇO", cmd = "ir", arg = "poco" },
		{ nome = "VIATURA 4X4", cmd = "ir", arg = "viatura" },
		{ nome = "CARRO ABANDONADO", cmd = "ir", arg = "carro" },
		{ nome = "AV. DA ESCOLA", cmd = "ir", arg = "rua1" },
		{ nome = "RUA DO MERCADO", cmd = "ir", arg = "rua2" },
		{ nome = "RUA DO HOSPITAL", cmd = "ir", arg = "rua3" },
		{ nome = "RUA DA FÁBRICA", cmd = "ir", arg = "rua4" },
		{ nome = "RUA DO MORRO", cmd = "ir", arg = "rua5" },
		{ nome = "RUA DO QUARTEL", cmd = "ir", arg = "rua6" },
		{ nome = "FIM DA AV. DA ESCOLA", cmd = "ir", arg = "rua1fim" },
		{ nome = "FIM DA RUA DO MERCADO", cmd = "ir", arg = "rua2fim" },
		{ nome = "FIM DA RUA DO HOSPITAL", cmd = "ir", arg = "rua3fim" },
		{ nome = "FIM DA RUA DA FÁBRICA", cmd = "ir", arg = "rua4fim" },
		{ nome = "FIM DA RUA DO MORRO", cmd = "ir", arg = "rua5fim" },
		{ nome = "FIM DA RUA DO QUARTEL", cmd = "ir", arg = "rua6fim" },
	} else {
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
		{ nome = "ONDA 1", cmd = "onda", arg = 1 }, { nome = "ONDA 5 (CHEFE)", cmd = "onda", arg = 5 }, { nome = "ONDA 8 (ESPECIAL)", cmd = "onda", arg = 8 }, { nome = "ONDA 50", cmd = "onda", arg = 50 }, { nome = "ONDA 100", cmd = "onda", arg = 100 },
		{ nome = "5 ZUMBIS PERTO", cmd = "zumbis", arg = 5 }, { nome = "BRUTAMONTES", cmd = "brutamontes" },
		{ nome = "MATAR ZUMBIS", cmd = "matarZumbis" }, { nome = "ENCHER NINHOS", cmd = "ninhos" }, { nome = "ALARME DE CARRO", cmd = "alarme" }, { nome = "PISTA DE OBSTÁCULOS", cmd = "obstaculos" },
		{ nome = "ESCONDERIJO", cmd = "esconderijo" },
		{ nome = "TEMPO: LIMPO", cmd = "tempo", arg = "limpo" }, { nome = "TEMPO: CHUVA", cmd = "tempo", arg = "chuva" },
		{ nome = "TEMPO: TEMPESTADE", cmd = "tempo", arg = "tempestade" }, { nome = "TEMPO: NEBLINA", cmd = "tempo", arg = "neblina" }, { nome = "LOOT AQUI", cmd = "loot" },
		{ nome = "GRAMA: LIGADA", cmd = "", aqui = function(bt: TextButton) bt.Text = if GramaMundo.alternar() then "GRAMA: LIGADA" else "GRAMA: DESLIGADA" end },
		{ nome = "MIUDEZAS: SOMEM", cmd = "", aqui = function(bt: TextButton) bt.Text = if MiudezasMundo.alternar() then "MIUDEZAS: SOMEM" else "MIUDEZAS: TODAS" end },
	})
	-- cada chefe sozinho, na frente do jogador
	local chefes: { any } = { { nome = "PACIENTE ZERO", cmd = "terno" }, { nome = "ELE ATACA JÁ", cmd = "terno_ataca" } }
	for _, c in ChefesModelo.LISTA do table.insert(chefes, { nome = `{c.onda}: {c.nome}`, cmd = "chefe", arg = c.onda }) end
	secao(rolagem, 8, "CHEFES", chefes)
	local diag = Instance.new("Frame")
	diag.BackgroundColor3 = COR.cartao
	diag.BorderSizePixel = 0
	TemaUI.contorno(diag, 2, COR.madeira)
	diag.Size = UDim2.new(1, -8, 0, 0)
	diag.AutomaticSize = Enum.AutomaticSize.Y
	diag.LayoutOrder = 9
	diag.Parent = rolagem
	textoErros = TemaUI.escrito(diag, 12)
	textoErros.Font = TemaUI.FONTE_CODIGO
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
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = jogador:WaitForChild("PlayerGui")
	-- versão no canto (todo mundo vê), atrás das outras telas
	local guiV = Instance.new("ScreenGui")
	guiV.Name = "Versao"
	guiV.ResetOnSpawn = false
	guiV.Parent = gui.Parent
	local v = TemaUI.texto(guiV, 12, nil, { Text = `FIM DO MUNDO  v{Config.VERSAO}`, TextWrapped = false })
	v.AnchorPoint = Vector2.new(1, 1)
	v.Position = UDim2.new(1, -8, 1, -4)
	v.Size = UDim2.fromOffset(360, 16)
	v.TextXAlignment = Enum.TextXAlignment.Right
	v.TextTransparency = 0.25
	local sv = v:FindFirstChildOfClass("UIStroke")
	if sv then sv.Transparency = 0.4 end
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
