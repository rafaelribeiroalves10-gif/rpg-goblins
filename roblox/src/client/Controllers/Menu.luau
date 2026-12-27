--!strict
-- Menu de criação do sobrevivente (mesmas opções da versão web). Abre pelo PERSONAGEM da tela de entrada
-- (Controllers/Entrada), pela tecla M ou pelo botão ☰; tem o atalho para a GENÉTICA.
-- Visual do TemaUI: painel de metal com rebites, etiquetas de papel nos títulos, botões de contorno grosso e
-- amostras de cor redondas. No celular encolhe (UIScale) sem perder a altura da tela.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Aparencia = require(Shared:WaitForChild("Aparencia") :: ModuleScript) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local evAparencia = Remotes:WaitForChild("AtualizarAparencia") :: RemoteEvent
local evTrazer = Remotes:WaitForChild("TrazerMoto") :: RemoteEvent
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local Genetica = require(script.Parent:WaitForChild("Genetica") :: ModuleScript) :: any
local T = TemaUI.COR

local Menu = {}
local jogador = Players.LocalPlayer

local COR = {
	painel = T.painel, borda = T.nanquim, ferrugem = T.ferrugem, areia = T.papel,
	apagado = T.apagado, botao = T.painelClaro, escuro = T.buraco, alerta = T.alerta,
}

local cfg: { [string]: any } = {}
local gui: ScreenGui
local painel: Frame
local lista: ScrollingFrame
local botaoAbrir: Frame -- suporte do botão ☰
local aberto = false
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
	local b = TemaUI.botao(nil, texto, COR.botao, { TextSize = 15, Size = UDim2.new(1, 0, 0, 34) }) :: TextButton
	TemaUI.ligar(b, ligado, COR.alerta)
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
	})
	if titulo ~= "" then
		TemaUI.texto(g, 13, COR.apagado, { Text = string.upper(titulo), Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 0 })
	end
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
		local b = novo("TextButton", { Text = "", BackgroundColor3 = Color3.fromHex(h), LayoutOrder = i, AutoButtonColor = true, BorderSizePixel = 0 }, {
			novo("UIStroke", { Color = if ligado then COR.alerta else COR.borda, Thickness = if ligado then 3.5 else 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			novo("UICorner", { CornerRadius = UDim.new(0.5, 0) }), -- amostra redonda
		})
		TemaUI.volume(b, 0.3)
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
	local nome = TemaUI.texto(f, 15, COR.areia, {
		Text = pares[idx][2], BackgroundTransparency = 0, BackgroundColor3 = COR.escuro, TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -84, 0, 34),
	})
	TemaUI.contorno(nome, 2.5)
	TemaUI.cantos(nome, 6)
end

local function titulo(t: string, ordem: number)
	local suporte = novo("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = ordem, Parent = lista })
	local e = TemaUI.etiqueta(suporte, t, 20, { Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(0, 28) })
	e.Rotation = if ordem % 2 == 0 then 1.5 else -1.5 -- legenda de quadrinho meio torta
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
	local genes = botao("🧬 Genética (tecla N)", false, function() Genetica.alternar(true) end) -- fecha este menu (aoAbrir)
	genes.LayoutOrder = 3
	genes.Size = UDim2.new(1, 0, 0, 38)
	genes.Parent = acoes
	local pronto = botao("PRONTO! (M ABRE DE NOVO)", true, function() Menu.alternar(false) end)
	pronto.LayoutOrder = 4
	pronto.Size = UDim2.new(1, 0, 0, 40)
	pronto.Parent = acoes
end

function Menu.alternar(v: boolean?)
	if not painel then return end -- a aparência ainda não chegou do servidor
	aberto = if v == nil then not aberto else v
	painel.Visible = aberto
	if aberto then Genetica.alternar(false) end -- uma tela por vez
end

function Menu.estaAberto(): boolean return aberto end

-- por cima (true) ou não da tela de entrada (que já tem o botão PERSONAGEM: o ☰ some)
function Menu.naFrente(v: boolean)
	if not botaoAbrir then return end
	gui.DisplayOrder = if v then 61 else 0
	botaoAbrir.Visible = not v
end

local function criarGui()
	gui = novo("ScreenGui", { Name = "MenuPersonagem", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	painel = TemaUI.painel(nil, {
		Name = "Painel", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.new(0, 320, 1, -28),
	}) :: Frame
	novo("UISizeConstraint", { MaxSize = Vector2.new(320, 900), Parent = painel })
	painel.Visible = false
	painel:SetAttribute("Tela", true) -- aberto: a câmera do ombro solta o cursor
	painel.Parent = gui
	TemaUI.fita(painel, 160, 4, 60)
	-- celular: encolhe a largura, mas a altura continua a da tela (compensa a escala na altura)
	TemaUI.escalar(painel, function(e: number)
		painel.Size = UDim2.new(0, 320, 1 / e, -28 / e)
		local lim = painel:FindFirstChildOfClass("UISizeConstraint")
		if lim then lim.MaxSize = Vector2.new(320, 900 / e) end
	end, Vector2.new(340, 0))
	lista = novo("ScrollingFrame", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6, ScrollBarImageColor3 = COR.borda, BorderSizePixel = 0, Parent = painel,
	}, {
		novo("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
		novo("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 16) }),
	})
	-- botão fixo para abrir/fechar (útil no celular)
	local suporte = novo("Frame", { -- encolhe no celular (o botão usa o UIScale dele para afundar)
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(48, 48), Parent = gui,
	})
	TemaUI.escalar(suporte)
	botaoAbrir = suporte
	local abre = botao("", false, function() Menu.alternar() end)
	abre.Size = UDim2.fromScale(1, 1)
	TemaUI.cantos(abre, 24)
	for i = 0, 2 do -- "hambúrguer" em três traços (não depende de símbolo da fonte)
		local tr = TemaUI.bloco(abre, 13, 14 + i * 8, 22, 4, COR.areia)
		TemaUI.cantos(tr, 2)
	end
	abre.Parent = suporte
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
	Genetica.aoAbrir(function() Menu.alternar(false) end)
	ContextActionService:BindAction("MenuPersonagem", function(_, estado)
		if estado == Enum.UserInputState.Begin then Menu.alternar() end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.M)
end

return Menu
