--!strict
-- Tela de entrada: título, JOGAR, PERSONAGEM (Controllers/Menu), GENÉTICA (Controllers/Genetica) e os controles.
-- Quem está aqui ainda não nasceu (Systems/Personagens, atributo "NaEntrada" = hora em que nasce sozinho), então nada
-- pode atacar. JOGAR só pede; a tela fecha quando o personagem aparece. Morrer e renascer não abre de novo.
-- O fundo é opaco e fica por cima dos outros HUDs (DisplayOrder 50); Menu e Genética abrem por cima dele. Tudo em
-- Frames: a cidade é feita de blocos e o sobrevivente é um ViewportFrame montado com Shared/Aparencia.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Aparencia = require(Shared:WaitForChild("Aparencia") :: ModuleScript) :: any
local OndasRegra = require(Shared:WaitForChild("OndasRegra") :: ModuleScript) :: any
local evJogar = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Jogar") :: RemoteEvent
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local Menu = require(script.Parent:WaitForChild("Menu") :: ModuleScript) :: any
local Genetica = require(script.Parent:WaitForChild("Genetica") :: ModuleScript) :: any
local COR = TemaUI.COR

local Entrada = {}
local jogador = Players.LocalPlayer

local CONTROLES = {
	computador = {
		{ "W A S D", "Andar" }, { "SHIFT", "Correr" }, { "ESPAÇO", "Pular" }, { "C", "Rolar" }, { "Z", "Deitar" }, { "V", "Trocar ombro" },
		{ "CLIQUE", "Atirar / golpear" }, { "R", "Recarregar" }, { "E", "Pegar / usar" }, { "I", "Inventário" }, { "H", "Usar cura" }, { "N", "Genética" },
	},
	celular = {
		{ "ANALÓGICO", "Andar (lado esquerdo da tela)" }, { "ARRASTAR", "Olhar em volta (lado direito)" }, { "TOCAR", "Atirar ou golpear com a arma na mão" },
		{ "BOTÃO R", "Recarregar" }, { "MOCHILA", "Inventário, cura e craft" }, { "3 TRAÇOS", "Personagem e genética" },
	},
}

local guiFundo: ScreenGui
local gui: ScreenGui
local tela: Frame
local cartao: Frame
local jogarBt: TextButton
local genesBt: TextButton
local contagem: TextLabel
local aberta = false
local pediuEm = -9 -- os.clock() do último toque em JOGAR
local coreAntes: { [Enum.CoreGuiType]: boolean } = {}
local ligacoes: { RBXScriptConnection } = {}

local function quadro(pai: Instance, pos: UDim2, tam: UDim2, cor: Color3): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position, f.Size, f.BackgroundColor3 = pos, tam, cor
	f.Parent = pai
	return f
end

-- entardecer com o sol baixo, duas fileiras de prédios quebrados, algumas janelas acesas e a rua
local function cenario(pai: Frame)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, COR.buraco), ColorSequenceKeypoint.new(0.45, COR.ferrugemEscura), ColorSequenceKeypoint.new(1, COR.ferrugem),
	})
	pai.BackgroundColor3 = Color3.new(1, 1, 1)
	g.Parent = pai
	local sol = quadro(pai, UDim2.fromScale(0.5, 0.62), UDim2.fromScale(0.34, 0.34), COR.alerta)
	sol.AnchorPoint = Vector2.new(0.5, 0.5)
	sol.BackgroundTransparency = 0.25
	Instance.new("UIAspectRatioConstraint").Parent = sol
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = sol
	-- { x, largura, altura } em fração da tela
	local longe = { { 0, 0.07, 0.42 }, { 0.09, 0.05, 0.5 }, { 0.16, 0.09, 0.36 }, { 0.27, 0.05, 0.46 }, { 0.34, 0.08, 0.32 }, { 0.6, 0.06, 0.38 }, { 0.68, 0.09, 0.47 }, { 0.79, 0.05, 0.35 }, { 0.86, 0.08, 0.52 }, { 0.95, 0.05, 0.4 } }
	for _, p in longe do quadro(pai, UDim2.fromScale(p[1], 0.86 - p[3]), UDim2.fromScale(p[2], p[3]), COR.ferrugemEscura:Lerp(COR.nanquim, 0.45)) end
	local perto = { { -0.01, 0.1, 0.34 }, { 0.1, 0.07, 0.22 }, { 0.19, 0.08, 0.3 }, { 0.29, 0.06, 0.16 }, { 0.62, 0.07, 0.18 }, { 0.71, 0.09, 0.28 }, { 0.82, 0.06, 0.2 }, { 0.9, 0.11, 0.36 } }
	for i, p in perto do
		quadro(pai, UDim2.fromScale(p[1], 0.86 - p[3]), UDim2.fromScale(p[2], p[3] + 0.01), COR.nanquim)
		quadro(pai, UDim2.fromScale(p[1] + p[2] * 0.55, 0.835 - p[3]), UDim2.fromScale(p[2] * 0.3, 0.03), COR.nanquim) -- pedaço de parede no topo quebrado
		if i % 2 == 1 then quadro(pai, UDim2.fromScale(p[1] + p[2] * 0.3, 0.9 - p[3]), UDim2.fromScale(0.012, 0.028), COR.alerta) end -- janela acesa
	end
	quadro(pai, UDim2.fromScale(0, 0.86), UDim2.fromScale(1, 0.14), COR.nanquim)
	for i = 0, 7 do quadro(pai, UDim2.fromScale(i / 8 + 0.03, 0.935), UDim2.fromScale(0.06, 0.008), COR.concreto).BackgroundTransparency = 0.5 end
end

-- ===================== o sobrevivente, com a aparência atual =====================
local visor: ViewportFrame
local camera: Camera
local function montarBoneco(cfg: any)
	for _, f in visor:GetChildren() do
		if f:IsA("BasePart") then f:Destroy() end
	end
	local v = Aparencia.montar(Aparencia.validar(cfg))
	local w = v.larguraBraco
	local function bloco(o: Vector3, s: Vector3, cor: Color3, mat: Enum.Material?)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = s
		p.CFrame = CFrame.new(o + s / 2)
		p.Color = cor
		p.Material = mat or Enum.Material.SmoothPlastic
		p.Parent = visor
	end
	-- em pixels, pé no chão (y = 0), de frente para +Z; cada parte: lista, onde fica a origem dela, limites e cor da base
	local L = Aparencia.LIMITES
	local bMin, bMax = Vector3.new(-w / 2, L.braco.min.Y, L.braco.min.Z), Vector3.new(w / 2, L.braco.max.Y, L.braco.max.Z)
	local membros: { [string]: { onde: Vector3, min: Vector3, max: Vector3, cor: Color3 } } = {
		cabeca = { onde = Vector3.new(0, 24, 0), min = L.cabeca.min, max = L.cabeca.max, cor = v.pele },
		tronco = { onde = Vector3.new(0, 12, 0), min = L.tronco.min, max = L.tronco.max, cor = v.camisa },
		bracoE = { onde = Vector3.new(-4 - w / 2, 22, 0), min = bMin, max = bMax, cor = v.pele },
		bracoD = { onde = Vector3.new(4 + w / 2, 22, 0), min = bMin, max = bMax, cor = v.pele },
		pernaE = { onde = Vector3.new(-2, 12, 0), min = L.perna.min, max = L.perna.max, cor = v.calca },
		pernaD = { onde = Vector3.new(2, 12, 0), min = L.perna.min, max = L.perna.max, cor = v.calca },
	}
	for nome, p in membros do
		bloco(p.onde + p.min, p.max - p.min, p.cor)
		for _, cx in v.partes[nome] do bloco(p.onde + cx.o, cx.s, cx.c, cx.mat) end
	end
end

local function atualizarBoneco()
	local json = jogador:GetAttribute("Aparencia")
	if typeof(json) ~= "string" then return end
	local ok, cfg = pcall(HttpService.JSONDecode, HttpService, json :: string)
	if not ok then return end
	local deu, erro = (pcall :: any)(montarBoneco, cfg)
	if not deu then warn(`[Entrada] boneco: {erro}`) end -- a tela funciona sem ele
end

-- ===================== controles =====================
local function criarControles()
	cartao = TemaUI.painel(tela, { Name = "Controles", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.5, 0), Size = UDim2.fromOffset(410, 300) })
	TemaUI.fita(cartao, 330, 6, 56)
	TemaUI.etiqueta(cartao, "CONTROLES", 18, { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(0, 28) }).Rotation = -1.5
	local paginas: { [string]: Frame } = {}
	local abas: { [string]: TextButton } = {}
	local function mostrar(qual: string)
		for nome, p in paginas do
			p.Visible = nome == qual
			TemaUI.ligar(abas[nome], nome == qual, COR.alerta)
		end
	end
	for i, nome in { "computador", "celular" } do
		local b = TemaUI.botao(cartao, string.upper(nome), COR.painelClaro, { Position = UDim2.fromOffset(152 + (i - 1) * 124, 8), Size = UDim2.fromOffset(118, 38), TextSize = 14 })
		b.Activated:Connect(function() mostrar(nome) end)
		abas[nome] = b
		local p = quadro(cartao, UDim2.fromOffset(12, 52), UDim2.fromOffset(386, 236), COR.painel)
		p.BackgroundTransparency = 1
		paginas[nome] = p
		local duas = nome == "computador"
		local tecla = if duas then 78 else 104
		for k, par in CONTROLES[nome] do
			local col, lin = if duas then (k - 1) // 6 else 0, if duas then (k - 1) % 6 else k - 1
			local x, y = col * 193, lin * 39
			local chip = TemaUI.titulo(p, 14, COR.nanquim, { Text = par[1], Position = UDim2.fromOffset(x, y + 4), Size = UDim2.fromOffset(tecla, 28), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, BackgroundTransparency = 0, BackgroundColor3 = COR.papel })
			local s = chip:FindFirstChildOfClass("UIStroke")
			if s then s:Destroy() end
			TemaUI.contorno(chip, 2)
			TemaUI.cantos(chip, 5)
			TemaUI.texto(p, 14, COR.papel, { Text = par[2], Position = UDim2.fromOffset(x + tecla + 8, y), Size = UDim2.fromOffset((if duas then 189 else 386) - tecla - 8, 36) })
		end
	end
	mostrar(if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "celular" else "computador")
end

local function fechar()
	if not aberta then return end
	aberta = false
	for _, c in ligacoes do c:Disconnect() end
	table.clear(ligacoes)
	Menu.alternar(false)
	Genetica.alternar(false)
	Menu.naFrente(false)
	ContextActionService:UnbindAction("TravaEntrada")
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
	for tipo, estava in coreAntes do pcall(function() StarterGui:SetCoreGuiEnabled(tipo, estava) end) end
	gui:Destroy()
	-- o cenário some mostrando o jogo
	for _, f in guiFundo:GetDescendants() do
		if f:IsA("Frame") then TweenService:Create(f, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play() end
	end
	task.delay(0.55, function() guiFundo:Destroy() end)
end

local function pedirJogar()
	if jogador:GetAttribute("NaEntrada") == nil then return end -- ainda carregando
	pediuEm = os.clock()
	jogarBt.Text = "ENTRANDO..."
	evJogar:FireServer()
end

local function atualizar()
	-- entrou: já tem personagem e o servidor tirou da entrada
	local ate = jogador:GetAttribute("NaEntrada")
	if ate == nil and jogador.Character then
		fechar()
		return
	end
	local pronto = typeof(ate) == "number"
	TemaUI.ligar(jogarBt, pronto, COR.alerta)
	jogarBt.Text = if os.clock() - pediuEm < 4 then "ENTRANDO..." elseif pronto then "JOGAR" else "CARREGANDO..." -- sem resposta: dá para tocar de novo
	local falta = if pronto then math.max(0, math.ceil((ate :: number) - workspace:GetServerTimeNow())) else 0
	contagem.Text = if pronto then `Você entra sozinho em {falta // 60}:{string.format("%02d", falta % 60)}` else "Procurando seu sobrevivente..."
	contagem.TextColor3 = if pronto and falta <= 30 then COR.alerta else COR.poeira
	local ok, g = pcall(HttpService.JSONDecode, HttpService, (jogador:GetAttribute("Genetica") or "") :: string)
	local n = if ok and typeof(g) == "table" then g.rolagens else 0
	genesBt.Text = if n > 0 then `GENÉTICA  ({n} {if n == 1 then "ROLAGEM" else "ROLAGENS"})` else "GENÉTICA"
	cartao.Visible = not Menu.estaAberto() -- o menu do personagem abre no lugar dos controles
end

local function criar()
	local pg = jogador:WaitForChild("PlayerGui")
	guiFundo = Instance.new("ScreenGui")
	guiFundo.Name = "EntradaFundo"
	guiFundo.ResetOnSpawn = false
	guiFundo.ScreenInsets = Enum.ScreenInsets.None -- cobre a tela inteira, até embaixo do entalhe
	guiFundo.DisplayOrder = 50
	guiFundo.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local ceu = quadro(guiFundo, UDim2.new(), UDim2.fromScale(1, 1), COR.nanquim)
	ceu.Active = true -- segura cliques e toques
	cenario(ceu)
	guiFundo.Parent = pg

	gui = Instance.new("ScreenGui") -- o conteúdo fica na área segura (padrão do ScreenInsets)
	gui.Name = "Entrada"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 51
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = pg
	tela = quadro(gui, UDim2.new(), UDim2.fromScale(1, 1), COR.nanquim)
	tela.Name = "Tela"
	tela.BackgroundTransparency = 1
	tela:SetAttribute("Tela", true) -- solta o cursor
	visor = Instance.new("ViewportFrame")
	visor.BackgroundTransparency = 1
	visor.AnchorPoint = Vector2.new(0.5, 1)
	visor.Ambient, visor.LightColor, visor.LightDirection = Color3.fromRGB(150, 135, 120), Color3.fromRGB(255, 225, 180), Vector3.new(-0.6, -0.8, -1)
	camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = visor
	visor.CurrentCamera = camera
	visor.Parent = tela
	TemaUI.escalarDentro(tela, gui, 900, 420, function(_, w: number, h: number)
		tela.Size = UDim2.fromOffset(w, h)
		local meio = w - 380 - 430 -- entre os botões e os controles
		visor.Visible = meio >= 90
		visor.Position = UDim2.fromOffset(380 + meio / 2, h - 6)
		visor.Size = UDim2.fromOffset(math.min(meio + 40, 340), math.min(h - 20, 480))
	end)

	local col = quadro(tela, UDim2.new(0, 24, 0.5, 0), UDim2.fromOffset(350, 384), COR.nanquim)
	col.AnchorPoint = Vector2.new(0, 0.5)
	col.BackgroundTransparency = 1
	TemaUI.etiqueta(col, `SOBREVIVA A {OndasRegra.ULTIMA} ONDAS`, 16, { Position = UDim2.fromOffset(4, 6), Size = UDim2.fromOffset(0, 26) }).Rotation = -2
	local tit = TemaUI.titulo(col, 60, COR.alerta, { Text = "FIM DO\nMUNDO", Position = UDim2.fromOffset(0, 38), Size = UDim2.fromOffset(350, 124), TextWrapped = false })
	local s = tit:FindFirstChildOfClass("UIStroke")
	if s then s.Thickness = 5 end
	jogarBt = TemaUI.botao(col, "CARREGANDO...", COR.alerta, { Position = UDim2.fromOffset(0, 176), Size = UDim2.fromOffset(320, 66), TextSize = 34 })
	local pers = TemaUI.botao(col, "PERSONAGEM", COR.poeira, { Position = UDim2.fromOffset(0, 252), Size = UDim2.fromOffset(320, 46), TextSize = 20 })
	genesBt = TemaUI.botao(col, "GENÉTICA", COR.ok, { Position = UDim2.fromOffset(0, 308), Size = UDim2.fromOffset(320, 46), TextSize = 20 })
	contagem = TemaUI.texto(col, 14, COR.poeira, { Position = UDim2.fromOffset(2, 361), Size = UDim2.fromOffset(330, 20), TextWrapped = false })
	jogarBt.Activated:Connect(pedirJogar)
	pers.Activated:Connect(function()
		Menu.naFrente(true)
		Menu.alternar()
		atualizar()
	end)
	genesBt.Activated:Connect(function() Genetica.alternar(true) end)
	criarControles()
	if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then GuiService.SelectedObject = jogarBt end
end

function Entrada.start()
	if jogador.Character and jogador:GetAttribute("NaEntrada") == nil then return end -- já está em jogo
	aberta = true
	criar()
	-- bate-papo e lista de jogadores ficam por cima de tudo: esconde e devolve como estavam
	for _, tipo in { Enum.CoreGuiType.Chat, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack } do
		pcall(function()
			coreAntes[tipo] = StarterGui:GetCoreGuiEnabled(tipo)
			StarterGui:SetCoreGuiEnabled(tipo, false)
		end)
	end
	-- teclas que abririam painéis escondidos atrás desta tela
	ContextActionService:BindActionAtPriority("TravaEntrada", function() return Enum.ContextActionResult.Sink end, false, 5000,
		Enum.KeyCode.I, Enum.KeyCode.P, Enum.KeyCode.H, Enum.KeyCode.ButtonSelect, Enum.KeyCode.DPadUp)
	table.insert(ligacoes, jogador:GetAttributeChangedSignal("Aparencia"):Connect(atualizarBoneco))
	table.insert(ligacoes, jogador:GetAttributeChangedSignal("NaEntrada"):Connect(function() task.defer(atualizar) end))
	table.insert(ligacoes, jogador.CharacterAdded:Connect(function() task.defer(atualizar) end))
	atualizarBoneco()
	atualizar()
	local acc = 0
	table.insert(ligacoes, RunService.RenderStepped:Connect(function(dt)
		local a = math.sin(os.clock() * 0.6) * 0.45 -- a câmera passeia em volta do boneco
		camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 74, 22, math.cos(a) * 74), Vector3.new(0, 16, 0))
		acc += dt
		if acc < 0.25 then return end
		acc = 0
		Menu.naFrente(true) -- o menu pode ter ficado pronto depois desta tela (tecla M)
		if aberta then atualizar() end
	end))
end

return Entrada
