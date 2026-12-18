--!strict
-- Menu de criação do sobrevivente (mesmas opções da versão web). Abre ao entrar; M abre/fecha.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Aparencia = require(Shared:WaitForChild("Aparencia") :: ModuleScript) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local evAparencia = Remotes:WaitForChild("AtualizarAparencia") :: RemoteEvent
local evTrazer = Remotes:WaitForChild("TrazerMoto") :: RemoteEvent

local Menu = {}
local jogador = Players.LocalPlayer

local rgb = Color3.fromRGB
local COR = {
	painel = rgb(24, 21, 18), borda = rgb(74, 63, 51), ferrugem = rgb(181, 83, 42), areia = rgb(217, 199, 163),
	apagado = rgb(140, 125, 104), botao = rgb(42, 36, 31), escuro = rgb(18, 15, 13),
}

local cfg: { [string]: any } = {}
local gui: ScreenGui
local painel: Frame
local lista: ScrollingFrame
local aberto = true
local envioPendente = false

local function novo(classe: string, props: { [string]: any }, filhos: { Instance }?): any
	local i = Instance.new(classe)
	for k, v in props do
		(i :: any)[k] = v
	end
	for _, f in (filhos or {}) :: { Instance } do
		f.Parent = i
	end
	return i
end

local function botao(texto: string, ligado: boolean, aoClicar: () -> ()): TextButton
	local b = novo("TextButton", {
		Text = texto, Font = Enum.Font.GothamMedium, TextSize = 14, AutoButtonColor = true,
		TextColor3 = if ligado then rgb(26, 15, 8) else COR.areia,
		BackgroundColor3 = if ligado then COR.ferrugem else COR.botao,
		Size = UDim2.new(1, 0, 0, 34),
	}, { novo("UIStroke", { Color = if ligado then rgb(224, 122, 69) else COR.borda, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	b.MouseButton1Click:Connect(aoClicar)
	return b
end

-- manda a aparência para o servidor (agrupa cliques rápidos)
local function enviar()
	if envioPendente then return end
	envioPendente = true
	task.delay(0.4, function()
		envioPendente = false
		evAparencia:FireServer(cfg)
	end)
end

local redesenhar: () -> ()

local function mudar(k: string, v: any)
	cfg[k] = v
	if k == "sexo" and v == "f" then cfg.barba = "nenhuma" end
	enviar()
	redesenhar()
end

local function grupo(titulo: string, ordem: number): Frame
	local g = novo("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = ordem }, {
		novo("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
		novo("TextLabel", { Text = string.upper(titulo), Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = COR.apagado, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 0 }),
	})
	g.Parent = lista
	return g
end

local function linha(pai: Instance, celula: UDim2): Frame
	return novo("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = pai }, {
		novo("UIGridLayout", { CellSize = celula, CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
end

local function opBotoes(titulo: string, k: string, pares: { { any } }, ordem: number)
	local g = grupo(titulo, ordem)
	local l = linha(g, UDim2.new(1 / #pares, -6, 0, 34))
	for i, p in pares do
		local b = botao(p[2], cfg[k] == p[1], function() mudar(k, p[1]) end)
		b.LayoutOrder = i
		b.Parent = l
	end
end

local function opCores(titulo: string, k: string, cores: { string }, ordem: number)
	local g = grupo(titulo, ordem)
	local l = linha(g, UDim2.fromOffset(30, 30))
	for i, h in cores do
		local ligado = cfg[k] == h
		local b = novo("TextButton", { Text = "", BackgroundColor3 = Color3.fromHex(h), LayoutOrder = i, AutoButtonColor = true }, {
			novo("UIStroke", { Color = if ligado then COR.areia else rgb(0, 0, 0), Thickness = if ligado then 3 else 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		})
		b.MouseButton1Click:Connect(function() mudar(k, h) end)
		b.Parent = l
	end
end

local function opCiclo(titulo: string, k: string, pares: { { string } }, ordem: number)
	local g = grupo(titulo, ordem)
	local idx = 1
	for i, p in pares do
		if p[1] == cfg[k] then idx = i end
	end
	local function mv(n: number)
		mudar(k, pares[(idx - 1 + n) % #pares + 1][1])
	end
	local f = novo("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1, Parent = g })
	local a = botao("◀", false, function() mv(-1) end)
	a.Size = UDim2.fromOffset(36, 34)
	a.Parent = f
	local p = botao("▶", false, function() mv(1) end)
	p.Size = UDim2.fromOffset(36, 34)
	p.Position = UDim2.new(1, -36, 0, 0)
	p.Parent = f
	novo("TextLabel", {
		Text = pares[idx][2], Font = Enum.Font.GothamMedium, TextSize = 15, TextColor3 = COR.areia, BackgroundColor3 = COR.escuro,
		Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -84, 0, 34), Parent = f,
	}, { novo("UIStroke", { Color = COR.borda, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
end

local function titulo(t: string, ordem: number)
	novo("TextLabel", {
		Text = t, Font = Enum.Font.Arcade, TextSize = 22, TextColor3 = COR.ferrugem, BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = ordem, Parent = lista,
	})
end

redesenhar = function()
	for _, f in lista:GetChildren() do
		if not f:IsA("UIListLayout") and not f:IsA("UIPadding") then f:Destroy() end
	end
	titulo("CRIAR SOBREVIVENTE", 1)
	opBotoes("Sexo", "sexo", Aparencia.SEXOS, 2)
	opCores("Tom de pele", "pele", Aparencia.PELES, 3)
	opCores("Olhos", "olhos", Aparencia.OLHOS, 4)
	opCiclo("Cabelo", "cabelo", Aparencia.CABELOS, 5)
	opCores("Cor do cabelo", "corCabelo", Aparencia.CORES_CABELO, 6)
	if cfg.sexo == "m" then opCiclo("Barba", "barba", Aparencia.BARBAS, 7) end
	opCores("Calça", "calca", Aparencia.CALCAS, 8)
	opBotoes("Desgaste", "desgaste", Aparencia.DESGASTES, 9)
	titulo("MOTO 160", 10)
	opCores("Cor da moto", "motoCor", Aparencia.MOTO_CORES, 11)
	opBotoes("Estado", "motoDesgaste", Aparencia.MOTO_ESTADOS, 12)
	local acoes = grupo("", 13)
	local l = linha(acoes, UDim2.new(0.5, -6, 0, 38))
	local sortear = botao("🎲 Aleatório", false, function()
		local function s(t: { any }): any return t[math.random(1, #t)] end
		local sexo = s({ "m", "f" })
		cfg.sexo = sexo
		cfg.pele, cfg.olhos, cfg.corCabelo, cfg.calca = s(Aparencia.PELES), s(Aparencia.OLHOS), s(Aparencia.CORES_CABELO), s(Aparencia.CALCAS)
		cfg.cabelo = s(Aparencia.CABELOS)[1]
		cfg.barba = if sexo == "m" then s(Aparencia.BARBAS)[1] else "nenhuma"
		cfg.desgaste, cfg.motoDesgaste, cfg.motoCor = math.random(0, 2), math.random(0, 2), s(Aparencia.MOTO_CORES)
		enviar()
		redesenhar()
	end)
	sortear.LayoutOrder = 1
	sortear.Parent = l
	local trazer = botao("🏍 Trazer moto", false, function() evTrazer:FireServer() end)
	trazer.LayoutOrder = 2
	trazer.Parent = l
	local pronto = botao("Pronto! (M abre de novo)", true, function() Menu.alternar(false) end)
	pronto.LayoutOrder = 3
	pronto.Size = UDim2.new(1, 0, 0, 40)
	pronto.Parent = acoes
end

function Menu.alternar(v: boolean?)
	aberto = if v == nil then not aberto else v
	painel.Visible = aberto
end

local function criarGui()
	gui = novo("ScreenGui", { Name = "MenuPersonagem", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	painel = novo("Frame", {
		Name = "Painel", BackgroundColor3 = COR.painel, BackgroundTransparency = 0.06,
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.new(0, 320, 1, -28), Parent = gui,
	}, { novo("UIStroke", { Color = COR.borda, Thickness = 2 }), novo("UISizeConstraint", { MaxSize = Vector2.new(320, 900) }) })
	painel:SetAttribute("Tela", true) -- aberto: a câmera do ombro solta o cursor
	lista = novo("ScrollingFrame", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6, ScrollBarImageColor3 = COR.borda, BorderSizePixel = 0, Parent = painel,
	}, {
		novo("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
		novo("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 16) }),
	})
	-- botão fixo para abrir/fechar (útil no celular)
	local abre = botao("☰", false, function() Menu.alternar() end)
	abre.AnchorPoint = Vector2.new(1, 1)
	abre.Position = UDim2.new(1, -14, 1, -14)
	abre.Size = UDim2.fromOffset(48, 48)
	abre.TextSize = 22
	abre.Parent = gui
	gui.Parent = jogador:WaitForChild("PlayerGui")
end

function Menu.start()
	-- aparência atual vem do servidor como atributo (JSON)
	local json = jogador:GetAttribute("Aparencia")
	while typeof(json) ~= "string" do
		jogador:GetAttributeChangedSignal("Aparencia"):Wait()
		json = jogador:GetAttribute("Aparencia")
	end
	local ok, res = pcall(HttpService.JSONDecode, HttpService, json :: string)
	cfg = if ok and typeof(res) == "table" then res else table.clone(Aparencia.PADRAO)
	criarGui()
	redesenhar()
	ContextActionService:BindAction("MenuPersonagem", function(_, estado)
		if estado == Enum.UserInputState.Begin then Menu.alternar() end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.M)
end

return Menu
