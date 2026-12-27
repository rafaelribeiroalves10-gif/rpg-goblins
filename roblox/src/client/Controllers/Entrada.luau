--!strict
-- Tela de entrada: título, JOGAR, PERSONAGEM (Controllers/Menu), GENÉTICA (Controllers/Genetica) e os controles.
-- Quem está aqui ainda não nasceu (Systems/Personagens, atributo "NaEntrada" = hora em que nasce sozinho), então nada
-- pode atacar. JOGAR só pede; a tela fecha quando o personagem aparece. Morrer e renascer não abre de novo.
-- O fundo é opaco e fica por cima dos outros HUDs (DisplayOrder 50); Menu e Genética abrem por cima dele. A cidade é
-- feita de Frames e o sobrevivente é um ViewportFrame montado com Shared/Aparencia. Celular deitado: arrumação própria.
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
		{ "W A S D", "Andar" }, { "SHIFT", "Correr" }, { "ESPAÇO", "Pular" }, { "C / Z", "Rolar / deitar" }, { "1 A 4", "Trocar arma" }, { "V", "Trocar ombro" },
		{ "CLIQUE", "Atirar / golpear" }, { "R", "Recarregar" }, { "E", "Pegar / usar" }, { "I", "Inventário" }, { "5 / H", "Kit / cura" }, { "N", "Genética" },
	},
	celular = {
		{ "ANALÓGICO", "Andar (lado esquerdo da tela)" }, { "ARRASTAR", "Olhar em volta (lado direito)" }, { "BOTÃO VERMELHO", "Atirar (arraste nele para mirar)" },
		{ "SETA EM VOLTA", "Recarregar" }, { "BARRA", "Trocar de arma e usar o kit" }, { "MOCHILA", "Inventário (3 traços: personagem)" },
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

-- entardecer em faixas com o sol baixo em degraus, duas fileiras de prédios quebrados, janelas acesas e a rua
local hex = Color3.fromHex
local CEU = { hex("4a2b45"), hex("7a3a48"), hex("b2554a"), hex("e08a50"), hex("f5bd6a") }
local LONGE, PERTO, CHAO, FAIXA, JANELA, SOL = hex("6b3546"), hex("33202e"), hex("2a1a24"), hex("8a5a50"), hex("ffd45e"), hex("ffe49a")
local function cenario(pai: Frame)
	for i, c in CEU do quadro(pai, UDim2.fromScale(0, 0.86 * (i - 1) / 5), UDim2.fromScale(1, 0.173), c) end
	local sol = quadro(pai, UDim2.fromScale(0.5, 0.6), UDim2.fromScale(0.34, 0.34), SOL)
	sol.AnchorPoint = Vector2.new(0.5, 0.5)
	sol.BackgroundTransparency = 1
	Instance.new("UIAspectRatioConstraint").Parent = sol
	for i = 0, 16 do -- círculo em 17 degraus
		local y = (i - 8) / 8.5
		local l = math.round(math.sqrt(1 - y * y) * 17) / 17
		quadro(sol, UDim2.fromScale(0.5 - l / 2, i / 17), UDim2.new(l, 0, 1 / 17, 1), SOL)
	end
	-- { x, largura, altura } em fração da tela
	local longe = { { 0, 0.07, 0.42 }, { 0.09, 0.05, 0.5 }, { 0.16, 0.09, 0.36 }, { 0.27, 0.05, 0.46 }, { 0.34, 0.08, 0.32 }, { 0.6, 0.06, 0.38 }, { 0.68, 0.09, 0.47 }, { 0.79, 0.05, 0.35 }, { 0.86, 0.08, 0.52 }, { 0.95, 0.05, 0.4 } }
	local perto = { { -0.01, 0.1, 0.34 }, { 0.1, 0.07, 0.22 }, { 0.19, 0.08, 0.3 }, { 0.29, 0.06, 0.16 }, { 0.62, 0.07, 0.18 }, { 0.71, 0.09, 0.28 }, { 0.82, 0.06, 0.2 }, { 0.9, 0.11, 0.36 } }
	for fila, lista in { longe, perto } do
		local cor = if fila == 1 then LONGE else PERTO
		for i, p in lista do
			quadro(pai, UDim2.fromScale(p[1], 0.86 - p[3]), UDim2.fromScale(p[2], p[3] + 0.01), cor)
			quadro(pai, UDim2.fromScale(p[1] + p[2] * 0.55, 0.835 - p[3]), UDim2.fromScale(p[2] * 0.3, 0.03), cor) -- pedaço de parede no topo quebrado
			if fila == 2 and i % 2 == 1 then -- janela acesa
				local j = quadro(pai, UDim2.fromScale(p[1] + p[2] * 0.3, 0.9 - p[3]), UDim2.fromOffset(10, 12), JANELA)
				quadro(j, UDim2.fromOffset(4, 0), UDim2.fromOffset(2, 12), cor)
				quadro(j, UDim2.fromOffset(0, 6), UDim2.fromOffset(10, 2), cor)
			end
		end
	end
	quadro(pai, UDim2.fromScale(0, 0.86), UDim2.fromScale(1, 0.14), CHAO)
	for i = 0, 7 do quadro(pai, UDim2.fromScale(i / 8 + 0.03, 0.935), UDim2.new(0.06, 0, 0, 4), FAIXA) end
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
local ABAS = { "computador", "celular" }
local abaBt: { [string]: TextButton } = {}
local paginas: { [string]: Frame } = {}
local function mostrarAba(qual: string)
	for nome, p in paginas do
		p.Visible = nome == qual
		TemaUI.ligar(abaBt[nome], nome == qual)
	end
end

-- monta as duas tabelas no tamanho da tela (no celular o cartão é estreito e alto)
local function arrumarControles(cel: boolean)
	cartao.Size = if cel then UDim2.fromOffset(304, 326) else UDim2.fromOffset(456, 224)
	for i, nome in ABAS do
		local b = abaBt[nome]
		b.Position = if cel then UDim2.fromOffset(14 + (i - 1) * 140, 20) else UDim2.fromOffset(180 + (i - 1) * 132, 14)
		b.Size = if cel then UDim2.fromOffset(136, 44) else UDim2.fromOffset(128, 34)
		local p = paginas[nome]
		p:ClearAllChildren()
		p.Position = if cel then UDim2.fromOffset(16, 70) else UDim2.fromOffset(18, 54)
		p.Size = if cel then UDim2.fromOffset(272, 244) else UDim2.fromOffset(420, 158)
		local duas = nome == "computador"
		local tecla = if duas then 76 else 104
		local larg = if not duas then p.Size.X.Offset elseif cel then 136 else 210
		local passo = if cel then 40 else 26
		for k, par in CONTROLES[nome] do
			local x, y = if duas then (k - 1) // 6 * larg else 0, (if duas then (k - 1) % 6 else k - 1) * passo
			local aperto = duas and cel -- celular olhando os controles do PC: tecla em cima da outra, letra menor
			local chip = TemaUI.quadro(p, "tecla", x, y + (passo - 24) // 2, if aperto then 72 else tecla, 24)
			TemaUI.tituloPapel(chip, 14, nil, { Text = par[1], Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
			local tx = x + (if aperto then 76 else tecla + 8)
			TemaUI.escrito(p, if aperto then 12 else 14, nil, { Text = par[2], Position = UDim2.fromOffset(tx, y), Size = UDim2.fromOffset(x + larg - tx, passo) })
		end
	end
end

local function criarControles()
	cartao = TemaUI.painel(tela, { Name = "Controles" })
	TemaUI.etiqueta(cartao, "CONTROLES", 18, { Position = UDim2.fromOffset(18, -12) })
	for _, nome in ABAS do
		local b = TemaUI.botao(cartao, TemaUI.maiusculas(nome), COR.poeira)
		b.Activated:Connect(function() mostrarAba(nome) end)
		abaBt[nome] = b
		local p = quadro(cartao, UDim2.new(), UDim2.new(), COR.painel)
		p.BackgroundTransparency = 1
		paginas[nome] = p
	end
	mostrarAba(if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "celular" else "computador")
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
	local corJogar = if pronto then COR.alerta else COR.desligado
	if jogarBt.BackgroundColor3 ~= corJogar then jogarBt.BackgroundColor3 = corJogar end
	jogarBt.Text = if os.clock() - pediuEm < 4 then "ENTRANDO..." elseif pronto then "JOGAR" else "CARREGANDO..." -- sem resposta: dá para tocar de novo
	local falta = if pronto then math.max(0, math.ceil((ate :: number) - workspace:GetServerTimeNow())) else 0
	contagem.Text = if pronto then `Você entra sozinho em {falta // 60}:{string.format("%02d", falta % 60)}` else "Procurando seu sobrevivente..."
	contagem.TextColor3 = if pronto and falta <= 30 then COR.alerta else COR.papel
	local ok, g = pcall(HttpService.JSONDecode, HttpService, (jogador:GetAttribute("Genetica") or "") :: string)
	local n = if ok and typeof(g) == "table" then g.rolagens else 0
	genesBt.Text = if n > 0 then `GENÉTICA ({n} {if n == 1 then "ROLAGEM" else "ROLAGENS"})` else "GENÉTICA"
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

	gui = Instance.new("ScreenGui") -- fora do entalhe; os botões do Roblox no topo são desviados em `arrumar`
	gui.IgnoreGuiInset = true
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
	local col = quadro(tela, UDim2.new(), UDim2.fromOffset(300, 350), COR.nanquim)
	col.BackgroundTransparency = 1
	local etq = TemaUI.etiqueta(col, `SOBREVIVA A {OndasRegra.ULTIMA} ONDAS`)
	local mascote = TemaUI.icone(col, "zumbi", UDim2.new())
	jogarBt = TemaUI.botao(col, "CARREGANDO...", COR.desligado)
	local pers = TemaUI.botao(col, "PERSONAGEM", COR.poeira)
	genesBt = TemaUI.botao(col, "GENÉTICA", COR.ok)
	contagem = TemaUI.texto(col, 14, COR.papel, { TextWrapped = false })
	criarControles()
	local titulo: { GuiObject } = {}
	local celAntes: boolean? = nil
	TemaUI.escalarDentro(tela, gui, if TemaUI.celular() then 640 else 960, if TemaUI.celular() then 350 else 420, function(s: number, w: number, h: number)
		local cel = TemaUI.celular()
		tela.Size = UDim2.fromOffset(w, h)
		if cel ~= celAntes then
			celAntes = cel
			for _, t in titulo do t:Destroy() end
			table.clear(titulo)
			-- no celular o título é menor; sem a folha vira texto comum
			local y, alt = if cel then 56 else 38, if cel then 54 else 72
			local fim = TemaUI.letreiro(col, if cel then "fim_p" else "fim")
			if fim then
				local mundo = TemaUI.letreiro(col, if cel then "mundo_p" else "mundo")
				fim.Position, mundo.Position = UDim2.fromOffset(0, y), UDim2.fromOffset(0, y + alt)
				titulo = { fim, mundo }
			else
				titulo = { TemaUI.texto(col, if cel then 48 else 62, COR.alerta, { Text = "FIM DO\nMUNDO", Position = UDim2.fromOffset(2, y), Size = UDim2.fromOffset(300, alt * 2), TextWrapped = false }) }
			end
			y += alt * 2 + 4
			local larg = if cel then 244 else 252
			for i, b in { jogarBt, pers, genesBt } do
				local a = if i == 1 then 52 elseif cel then 44 else 40
				b.Position, b.Size = UDim2.fromOffset(0, y), UDim2.fromOffset(larg, a)
				y += a + 4
			end
			contagem.Position, contagem.Size = UDim2.fromOffset(4, y), UDim2.fromOffset(290, 18)
			arrumarControles(cel)
		end
		-- celular: a etiqueta fica ao lado dos botões do Roblox e o resto desce até a base da barra do topo
		local topo = GuiService.TopbarInset
		local ex = if cel then math.max(0, (topo.Min.X + 8) / s - 16) else 0
		etq.Position = UDim2.fromOffset(ex, if cel then 10 else 0)
		mascote.Position = if cel then UDim2.fromOffset(206, 84) else UDim2.fromOffset(etq.Size.X.Offset + 24, 6)
		col.Position = if cel then UDim2.fromOffset(16, math.max(0, (h - 350) // 2)) else UDim2.fromOffset(48, (h - 350) // 2)
		local cw, ch = cartao.Size.X.Offset, cartao.Size.Y.Offset
		cartao.Position = UDim2.fromOffset(w - cw - (if cel then 12 else 48), if cel then math.min(36, h - ch - 4) else (h - ch) // 2)
		local x0 = if cel then 262 else 310
		local meio = w - x0 - cw - (if cel then 20 else 60) -- entre os botões e os controles
		visor.Visible = meio >= 80
		visor.Position = UDim2.fromOffset(x0 + meio // 2, h - 6)
		visor.Size = UDim2.fromOffset(math.min(meio + 40, 380), math.min(h - (if cel then 60 else 100), 560))
	end)
	jogarBt.Activated:Connect(pedirJogar)
	pers.Activated:Connect(function()
		Menu.naFrente(true)
		Menu.alternar()
		atualizar()
	end)
	genesBt.Activated:Connect(function() Genetica.alternar(true) end)
	if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then GuiService.SelectedObject = jogarBt end
end

function Entrada.start()
	if jogador.Character and jogador:GetAttribute("NaEntrada") == nil then return end -- já está em jogo
	aberta = true
	criar()
	-- bate-papo e lista de jogadores ficam por cima de tudo: esconde e devolve como estavam
	for _, tipo in { Enum.CoreGuiType.Chat, Enum.CoreGuiType.PlayerList } do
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
