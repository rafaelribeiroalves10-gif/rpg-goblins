--!strict
-- Tela do inventário (tecla I ou o botão da mochila no canto esquerdo), com duas abas.
-- INVENTÁRIO: grade de espaços com o ícone em blocos
-- e a quantidade de cada pilha. Os espaços da mochila aparecem trancados enquanto não tiver uma.
-- Clique num espaço para ver o item e USAR ou LARGAR. H usa a melhor cura que tiver (bandagem, analgésico ou kit). Avisos de pegar/cheio embaixo.
-- CRAFT: receitas com sucata e pano (as de bancada só perto da bancada de trabalho; segurar E nela abre esta aba).
-- Só mostra: quem decide tudo é o servidor (atributos "Inventario" e "InventarioEspacos" do Player).
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local Itens = require(Shared:WaitForChild("Itens") :: ModuleScript) :: any
local Receitas = require(Shared:WaitForChild("Receitas") :: ModuleScript) :: any
local Acessorios = require(Shared:WaitForChild("Acessorios") :: ModuleScript) :: any
local RunService = game:GetService("RunService")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local evUsar = Remotes:WaitForChild("UsarItem") :: RemoteEvent
local evLargar = Remotes:WaitForChild("LargarItem") :: RemoteEvent
local evAviso = Remotes:WaitForChild("AvisoInventario") :: RemoteEvent
local evCraftar = Remotes:WaitForChild("Craftar") :: RemoteEvent
local evAcessorio = Remotes:WaitForChild("Acessorio") :: RemoteEvent
local evAbrirCraft = Remotes:WaitForChild("AbrirCraft") :: RemoteEvent
local evRoupa = Remotes:WaitForChild("Roupa") :: RemoteEvent
local RoupaModelo = require(Shared:WaitForChild("RoupaModelo") :: ModuleScript) :: any

local Inventario = {}
local jogador = Players.LocalPlayer
local rgb = Color3.fromRGB

local FUNDO, BORDA, TEXTO, APAGADO = rgb(24, 21, 18), rgb(74, 63, 51), rgb(217, 199, 163), rgb(120, 110, 92)
local TAM, PASSO, COLUNAS = 58, 64, 7
local MAXIMO = Config.INVENTARIO_ESPACOS + Config.MOCHILA_ESPACOS + Config.CINTO_ESPACOS + 5 -- + bolsos das roupas

type Espaco = { id: string, qtd: number }
type Celula = { quadro: Frame, icone: Frame, qtd: TextLabel }

local gui: ScreenGui
local painel: Frame
local titulo: TextLabel
local dica: TextLabel
local celulas: { Celula } = {}
local detalhe: Frame
local nomeTxt: TextLabel
local descTxt: TextLabel
local botaoUsar: TextButton
local botaoLargar: TextButton
local listaAvisos: Frame
local espacos: { Espaco } = {}
local selecionado = 0
local abaInv: Frame
local abaCraft: Frame
local abaArmas: Frame
local abaRoupas: Frame
type LinhaRoupa = { lugar: string, icone: Frame, nome: TextLabel, funcao: TextLabel, tirar: TextButton, atual: string? }
local linhasRoupa: { LinhaRoupa } = {}
local totalRoupa: TextLabel
type LinhaArma = { tipo: string, quadro: Frame, estado: TextLabel, slots: { [string]: { botao: TextButton, icone: Frame, mais: TextLabel, atual: string? } } }
local linhasArmas: { LinhaArma } = {}
local semArmas: TextLabel
local ARMAS_FOGO = { "pistola", "pistola40", "revolver", "fuzil", "ia2", "escopeta" }
local NOME_ARMA = { pistola = "GLOCK", pistola40 = "PISTOLA .40", revolver = "REVÓLVER", fuzil = "FUZIL AK", ia2 = "FUZIL 5,56", escopeta = "ESCOPETA" }
local botoesAba: { [string]: TextButton } = {}
type Linha = { receita: any, local_: TextLabel, chips: { TextLabel }, fazer: TextButton }
local linhasCraft: { Linha } = {}
local barra: Frame
local barraCheia: Frame
local barraTxt: TextLabel
local abaAtual = "inv"
local trocarAba: (string) -> ()
local atualizarCraft: () -> ()

local function bloco(pai: Instance, x: number, y: number, w: number, h: number, cor: Color3): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = cor
	f.Parent = pai
	return f
end

local function texto(pai: Instance, tam: number, cor: Color3, props: { [string]: any }?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Arcade
	t.TextSize = tam
	t.TextColor3 = cor
	t.TextStrokeTransparency = 0.5
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextWrapped = true
	for k, v in (props or {}) :: { [string]: any } do (t :: any)[k] = v end
	t.Parent = pai
	return t
end

local function moldura(f: GuiObject, cor: Color3)
	local s = Instance.new("UIStroke")
	s.Color = cor
	s.Thickness = 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = f
end

local function botao(pai: Instance, txt: string, x: number, cor: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(104, 34)
	b.Position = UDim2.fromOffset(x, 82)
	b.BackgroundColor3 = cor
	b.BorderSizePixel = 0
	b.Font = Enum.Font.Arcade
	b.TextSize = 16
	b.TextColor3 = rgb(26, 15, 8)
	b.Text = txt
	b.AutoButtonColor = true
	b.Parent = pai
	return b
end

-- desenha o ícone em blocos (grade 16x16) dentro de `f`
local function desenharIcone(f: Frame, id: string, icone: any?)
	for _, c in f:GetChildren() do c:Destroy() end
	local d = Itens.POR_ID[id]
	local lista = icone or (d and d.icone)
	if not lista then return end
	local k = f.Size.X.Offset / 16
	for _, r in lista do
		local x, y, w, h, cor = r[1] :: number, r[2] :: number, r[3] :: number, r[4] :: number, r[5] :: Color3
		bloco(f, math.floor(x * k), math.floor(y * k), math.ceil(w * k), math.ceil(h * k), cor)
	end
end

local function avisar(msg: string)
	local t = texto(listaAvisos, 20, rgb(240, 225, 190), {
		Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2,
	})
	t.Text = msg
	if string.find(msg, "CHEIO", 1, true) or string.find(msg, "SEM ", 1, true) or string.find(msg, "JÁ TEM", 1, true) then
		t.TextColor3 = rgb(235, 120, 90)
	end
	TweenService:Create(t, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 2), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(3, function() t:Destroy() end)
end

local function mostrarDetalhe()
	local e = espacos[selecionado]
	local d = e and Itens.POR_ID[e.id]
	detalhe.Visible = d ~= nil
	if not d or not e then return end
	nomeTxt.Text = `{string.upper(d.nome)}  x{e.qtd}`
	descTxt.Text = d.desc .. ` (até {d.pilha} por espaço)`
	botaoUsar.Visible = d.usavel
	for i, c in celulas do
		local s = c.quadro:FindFirstChildOfClass("UIStroke")
		if s then s.Color = if i == selecionado then rgb(224, 122, 69) else BORDA end
	end
end

local function atualizar()
	local json = jogador:GetAttribute("Inventario") :: string?
	local ok, lido = pcall(function() return HttpService:JSONDecode(json or "[]") end)
	espacos = if ok and typeof(lido) == "table" then lido :: { Espaco } else {}
	local n = #espacos
	local usados = 0
	for i, c in celulas do
		local e = espacos[i]
		local aberto = i <= n
		c.quadro.BackgroundColor3 = if aberto then rgb(40, 35, 29) else rgb(16, 14, 12)
		c.quadro.BackgroundTransparency = if aberto then 0 else 0.3
		local s = c.quadro:FindFirstChildOfClass("UIStroke")
		if s then s.Transparency = if aberto then 0 else 0.7 end
		if e and e.id ~= "" then
			usados += 1
			desenharIcone(c.icone, e.id)
			c.qtd.Text = if e.qtd > 1 then tostring(e.qtd) else ""
		else
			for _, f in c.icone:GetChildren() do f:Destroy() end
			c.qtd.Text = if aberto then "" else "+"
		end
	end
	local char = jogador.Character
	local temMochila = char ~= nil and char:GetAttribute("Mochila") == true
	titulo.Text = `{usados}/{n} ESPAÇOS`
	dica.Text = if abaAtual == "craft" then "RECEITAS DE BANCADA SÓ PERTO DELA (AO LADO DO NASCIMENTO)."
		elseif abaAtual == "armas" then "ACESSÓRIOS: MIRAS, SILENCIADOR, LANTERNA, EMPUNHADURA, CARREGADOR."
		elseif temMochila then "COM MOCHILA. CLIQUE NUM ITEM PARA USAR OU LARGAR. H USA BANDAGEM."
		else `MOCHILA DÁ +{Config.MOCHILA_ESPACOS} E CINTO +{Config.CINTO_ESPACOS} ESPAÇOS (OS TRANCADOS). H USA BANDAGEM.`
	if selecionado > n or not espacos[selecionado] or espacos[selecionado].id == "" then selecionado = 0 end
	mostrarDetalhe()
	atualizarCraft()
end

local function naBancada(): boolean
	local char = jogador.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	return raiz ~= nil and raiz:IsA("BasePart") and (raiz.Position - Config.BANCADA_POS).Magnitude <= Config.BANCADA_DISTANCIA
end

local function contar(id: string): number
	local n = 0
	for _, e in espacos do
		if e.id == id then n += e.qtd end
	end
	return n
end

-- receitas: quanto tem de cada material, se está no lugar certo e a barra do que está fazendo
atualizarCraft = function()
	if not abaCraft or not abaCraft.Visible then return end
	local char = jogador.Character
	local fazendo = char and char:GetAttribute("CraftReceita") :: string?
	local bancada = naBancada()
	for _, l in linhasCraft do
		local r = l.receita
		local pode = true
		for n, ing in r.ingredientes do
			local tem = contar(ing.id)
			l.chips[n].Text = `{tem}/{ing.qtd}`
			l.chips[n].TextColor3 = if tem >= ing.qtd then rgb(150, 190, 110) else rgb(220, 100, 80)
			if tem < ing.qtd then pode = false end
		end
		if r.bancada then
			l.local_.Text = if bancada then "NA BANCADA: OK" else "PRECISA DA BANCADA"
			l.local_.TextColor3 = if bancada then rgb(150, 190, 110) else rgb(220, 100, 80)
			if not bancada then pode = false end
		else
			l.local_.Text = "EM QUALQUER LUGAR"
			l.local_.TextColor3 = APAGADO
		end
		if r.resultado == "mochila" and char and char:GetAttribute("Mochila") then
			l.local_.Text = "VOCÊ JÁ TEM UMA MOCHILA"
			pode = false
		elseif r.resultado == "cinto" and char and char:GetAttribute("Cinto") then
			l.local_.Text = "VOCÊ JÁ ESTÁ DE CINTO"
			pode = false
		end
		pode = pode and not fazendo
		l.fazer.BackgroundColor3 = if pode then rgb(150, 160, 104) else rgb(70, 62, 52)
		l.fazer.TextColor3 = if pode then rgb(26, 15, 8) else APAGADO
	end
	local fim = char and char:GetAttribute("CraftFim") :: number?
	local r = fazendo and Receitas.POR_ID[fazendo]
	if r and fim then
		local frac = math.clamp(1 - (fim - workspace:GetServerTimeNow()) / r.tempo, 0, 1)
		barraCheia.Size = UDim2.new(frac, 0, 1, 0)
		barraTxt.Text = `FAZENDO {string.upper(r.nome)}...`
	else
		barraCheia.Size = UDim2.new(0, 0, 1, 0)
		barraTxt.Text = "ESCOLHA UMA RECEITA"
	end
end

-- a ferramenta da arma `tipo` que o jogador tem (na mão, na barra ou guardada)
local function armaDe(tipo: string): Tool?
	for _, lugar in { jogador.Character, jogador:FindFirstChildOfClass("Backpack"), jogador:FindFirstChild("ArmasGuardadas") } do
		if not lugar then continue end
		for _, t in (lugar :: Instance):GetChildren() do
			if t:IsA("Tool") and t:GetAttribute("Tipo") == tipo then return t end
		end
	end
	return nil
end

-- aba ARMAS: uma linha por arma de fogo que o jogador tem, com os encaixes (vazio "+" ou o ícone do acessório)
local function atualizarArmas()
	if not abaArmas or not abaArmas.Visible then return end
	local y = 70
	local alguma = false
	for _, l in linhasArmas do
		local t = armaDe(l.tipo)
		l.quadro.Visible = t ~= nil
		if not t then continue end
		alguma = true
		l.quadro.Position = UDim2.fromOffset(10, y)
		y += 62
		local naMao = jogador.Character ~= nil and t.Parent == jogador.Character
		l.estado.Text = if t:GetAttribute("Presa") then "PRESA NA MÃO" elseif naMao then "NA MÃO" else "NO CORPO"
		for slot, s in l.slots do
			local id = t:GetAttribute("Acc_" .. slot) :: string?
			if id ~= s.atual then
				s.atual = id
				desenharIcone(s.icone, id or "")
				s.mais.Visible = id == nil
			end
		end
	end
	semArmas.Visible = not alguma
end

-- aba ROUPAS: o que está vestido em cada lugar (com a função) e o total de proteção
local function atualizarRoupas()
	if not abaRoupas or not abaRoupas.Visible then return end
	local char = jogador.Character
	for _, l in linhasRoupa do
		local id = char and char:GetAttribute("Roupa_" .. l.lugar) :: string?
		if id ~= l.atual then
			l.atual = id
			desenharIcone(l.icone, id or "")
			local r = id and RoupaModelo.POR_ID[id]
			l.nome.Text = if r then string.upper(r.nome) else "NADA"
			l.nome.TextColor3 = if r then TEXTO else APAGADO
			l.funcao.Text = if r then RoupaModelo.resumo(r) else "ACHE PELO MAPA E USE PARA VESTIR"
			l.tirar.Visible = r ~= nil
		end
	end
	if char then
		local function n(a: string): number return char:GetAttribute(a) :: number? or 0 end
		local fol = char:GetAttribute("RoupaFolego") :: number? or 1
		totalRoupa.Text = `TOTAL: CALOR {n("RoupaCalor")} · FRIO {n("RoupaFrio")} · DEFESA {math.floor(n("RoupaDefesa") * 100 + 0.5)}% · BOLSOS +{n("RoupaBolsos")}`
			.. (if n("RoupaVel") ~= 0 then ` · VELOCIDADE {n("RoupaVel")}` else "")
			.. (if fol ~= 1 then ` · FÔLEGO {math.floor((fol - 1) * 100 + 0.5)}%` else "")
			.. `\nAGORA: {workspace:GetAttribute("Temperatura") or "?"}°C`
			.. (if n("Calor") > 0 then ` · CALOR NÍVEL {n("Calor")}` else "")
			.. (if n("Frio") > 0 then ` · FRIO NÍVEL {n("Frio")}` else "")
			.. (if char:GetAttribute("Abrigado") then " · NA SOMBRA/ABRIGADO" else "")
	end
end

trocarAba = function(id: string)
	abaAtual = id
	abaInv.Visible = id == "inv"
	abaCraft.Visible = id == "craft"
	abaArmas.Visible = id == "armas"
	abaRoupas.Visible = id == "roupas"
	atualizarArmas()
	atualizarRoupas()
	for k, b in botoesAba do
		b.BackgroundColor3 = if k == id then rgb(181, 83, 42) else rgb(40, 35, 29)
		b.TextColor3 = if k == id then rgb(26, 15, 8) else TEXTO
	end
	atualizar()
	atualizarCraft()
end

local function criar()
	gui = Instance.new("ScreenGui")
	gui.Name = "Inventario"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- botão da mochila no canto esquerdo
	local abrir = Instance.new("TextButton")
	abrir.Text = ""
	abrir.Size = UDim2.fromOffset(52, 52)
	abrir.AnchorPoint = Vector2.new(0, 0.5)
	abrir.Position = UDim2.new(0, 16, 0.5, 0)
	abrir.BackgroundColor3 = FUNDO
	abrir.BackgroundTransparency = 0.15
	abrir.Parent = gui
	moldura(abrir, BORDA)
	local lona = rgb(122, 95, 62)
	bloco(abrir, 12, 16, 28, 28, lona); bloco(abrir, 11, 9, 30, 8, rgb(74, 90, 106))
	bloco(abrir, 12, 18, 28, 6, rgb(94, 71, 45)); bloco(abrir, 17, 31, 18, 10, rgb(143, 117, 80))
	texto(abrir, 12, TEXTO, { Text = "I", Position = UDim2.fromOffset(40, 36), Size = UDim2.fromOffset(12, 14) })

	local largura = COLUNAS * PASSO + 20
	local linhas = math.ceil(MAXIMO / COLUNAS)
	painel = Instance.new("Frame")
	painel:SetAttribute("Tela", true) -- aberto: a câmera do ombro solta o cursor
	painel.AnchorPoint = Vector2.new(0.5, 0.5)
	painel.Position = UDim2.fromScale(0.5, 0.48)
	painel.Size = UDim2.fromOffset(largura, 70 + linhas * PASSO + 156)
	painel.BackgroundColor3 = FUNDO
	painel.BackgroundTransparency = 0.08
	painel.Visible = false
	painel.Parent = gui
	moldura(painel, BORDA)
	titulo = texto(painel, 20, TEXTO, { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -60, 0, 24) })
	dica = texto(painel, 12, APAGADO, { Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 0, 30) })
	local fechar = Instance.new("TextButton")
	fechar.Text = "X"
	fechar.Font = Enum.Font.Arcade
	fechar.TextSize = 18
	fechar.TextColor3 = TEXTO
	fechar.BackgroundTransparency = 1
	fechar.Size = UDim2.fromOffset(36, 30)
	fechar.Position = UDim2.new(1, -40, 0, 4)
	fechar.Parent = painel
	-- abas
	for k, par in { { "inv", "INVENTÁRIO" }, { "craft", "CRAFT" }, { "armas", "ARMAS" }, { "roupas", "ROUPAS" } } do
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(84, 26)
		b.Position = UDim2.new(1, -40 - (5 - k) * 87, 0, 6)
		b.BorderSizePixel = 0
		b.Font = Enum.Font.Arcade
		b.TextSize = 14
		b.Text = par[2]
		b.Parent = painel
		botoesAba[par[1]] = b
	end
	titulo.Size = UDim2.new(1, -396, 0, 24)
	titulo.TextSize = 13
	abaInv = Instance.new("Frame")
	abaInv.BackgroundTransparency = 1
	abaInv.Size = UDim2.fromScale(1, 1)
	abaInv.Parent = painel
	abaCraft = Instance.new("Frame")
	abaCraft.BackgroundTransparency = 1
	abaCraft.Size = UDim2.fromScale(1, 1)
	abaCraft.Visible = false
	abaCraft.Parent = painel
	abaArmas = Instance.new("Frame")
	abaArmas.BackgroundTransparency = 1
	abaArmas.Size = UDim2.fromScale(1, 1)
	abaArmas.Visible = false
	abaArmas.Parent = painel
	abaRoupas = Instance.new("Frame")
	abaRoupas.BackgroundTransparency = 1
	abaRoupas.Size = UDim2.fromScale(1, 1)
	abaRoupas.Visible = false
	abaRoupas.Parent = painel
	for k, lugar in RoupaModelo.LUGARES do
		local f = Instance.new("Frame")
		f.Size = UDim2.new(1, -20, 0, 58)
		f.Position = UDim2.fromOffset(10, 70 + (k - 1) * 64)
		f.BackgroundColor3 = rgb(40, 35, 29)
		f.BorderSizePixel = 0
		f.Parent = abaRoupas
		moldura(f, BORDA)
		local rot = texto(f, 10, APAGADO, { Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(80, 12) })
		rot.Text = RoupaModelo.NOME_LUGAR[lugar]
		local ic = bloco(f, 8, 16, 36, 36, rgb(0, 0, 0))
		ic.BackgroundTransparency = 1
		local nomeR = texto(f, 13, TEXTO, { Position = UDim2.fromOffset(52, 8), Size = UDim2.new(1, -150, 0, 16) })
		local funcao = texto(f, 10, rgb(190, 220, 150), { Position = UDim2.fromOffset(52, 28), Size = UDim2.new(1, -150, 0, 26) })
		local tirarB = botao(f, "TIRAR", 0, rgb(181, 83, 42))
		tirarB.Size = UDim2.fromOffset(80, 30)
		tirarB.Position = UDim2.new(1, -88, 0, 14)
		tirarB.TextSize = 14
		tirarB.MouseButton1Click:Connect(function() evRoupa:FireServer("tirar", lugar) end)
		table.insert(linhasRoupa, { lugar = lugar, icone = ic, nome = nomeR, funcao = funcao, tirar = tirarB, atual = "?" })
	end
	totalRoupa = texto(abaRoupas, 11, TEXTO, { Position = UDim2.fromOffset(12, 70 + 4 * 64 + 4), Size = UDim2.new(1, -24, 0, 30) })
	local dicaRoupa = texto(abaRoupas, 10, APAGADO, { Position = UDim2.new(0, 12, 1, -44), Size = UDim2.new(1, -24, 0, 40) })
	dicaRoupa.Text = "USE UMA ROUPA DO INVENTÁRIO PARA VESTIR (A QUE ESTAVA NO LUGAR VOLTA). DE DIA FAZ CALOR (ROUPA LEVE, SOMBRA); DE MADRUGADA FAZ FRIO (JAQUETA, CALÇA GROSSA, BOTA). BOLSOS DÃO ESPAÇOS."
	semArmas = texto(abaArmas, 14, APAGADO, { Position = UDim2.fromOffset(12, 80), Size = UDim2.new(1, -24, 0, 40) })
	semArmas.Text = "NENHUMA ARMA DE FOGO AINDA: ACHE UMA PELO MAPA."
	for _, tipo in ARMAS_FOGO do
		local f = Instance.new("Frame")
		f.Size = UDim2.new(1, -20, 0, 56)
		f.BackgroundColor3 = rgb(40, 35, 29)
		f.BorderSizePixel = 0
		f.Visible = false
		f.Parent = abaArmas
		moldura(f, BORDA)
		local nomeA = texto(f, 16, TEXTO, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(130, 18) })
		nomeA.Text = NOME_ARMA[tipo]
		local estado = texto(f, 11, APAGADO, { Position = UDim2.fromOffset(8, 30), Size = UDim2.fromOffset(130, 14) })
		local slots = {}
		local x = 140
		for _, slot in Acessorios.SLOTS do
			if not Acessorios.ENCAIXES[tipo][slot] then continue end
			local b = Instance.new("TextButton")
			b.Text = ""
			b.AutoButtonColor = true
			b.Size = UDim2.fromOffset(52, 46)
			b.Position = UDim2.fromOffset(x, 5)
			b.BackgroundColor3 = rgb(28, 24, 20)
			b.BorderSizePixel = 0
			b.Parent = f
			moldura(b, BORDA)
			local rotulo = texto(b, 9, APAGADO, { Size = UDim2.new(1, 0, 0, 11), Position = UDim2.fromOffset(0, 1), TextXAlignment = Enum.TextXAlignment.Center })
			rotulo.Text = Acessorios.NOME_SLOT[slot]
			local icone = bloco(b, 12, 14, 28, 28, rgb(0, 0, 0))
			icone.BackgroundTransparency = 1
			local mais = texto(b, 20, rgb(110, 100, 84), { Size = UDim2.new(1, 0, 1, 0), Position = UDim2.fromOffset(0, 6), TextXAlignment = Enum.TextXAlignment.Center })
			mais.Text = "+"
			local s = { botao = b, icone = icone, mais = mais, atual = nil :: string? }
			slots[slot] = s
			b.MouseButton1Click:Connect(function()
				if s.atual then
					evAcessorio:FireServer(tipo, slot, "tirar")
					return
				end
				for _, e in espacos do -- o primeiro acessório do inventário que vai nesse encaixe
					local d = Itens.POR_ID[e.id]
					if d and d.encaixe == slot then
						evAcessorio:FireServer(tipo, slot, "por", e.id)
						return
					end
				end
				avisar(`SEM ACESSÓRIO DE {Acessorios.NOME_SLOT[slot]} NO INVENTÁRIO`)
			end)
			x += 58
		end
		table.insert(linhasArmas, { tipo = tipo, quadro = f, estado = estado, slots = slots })
	end
	local dicaArmas = texto(abaArmas, 11, APAGADO, { Position = UDim2.new(0, 12, 1, -30), Size = UDim2.new(1, -24, 0, 26) })
	dicaArmas.Text = "ENCAIXE VAZIO (+): PÕE O ACESSÓRIO DO INVENTÁRIO. CHEIO: TIRA. BOTÃO DIREITO MIRA, L LIGA A LANTERNA."

	for i = 1, MAXIMO do
		local col, lin = (i - 1) % COLUNAS, (i - 1) // COLUNAS
		local q = Instance.new("TextButton")
		q.Text = ""
		q.AutoButtonColor = false
		q.Size = UDim2.fromOffset(TAM, TAM)
		q.Position = UDim2.fromOffset(10 + col * PASSO, 70 + lin * PASSO)
		q.BackgroundColor3 = rgb(40, 35, 29)
		q.BorderSizePixel = 0
		q.Parent = abaInv
		moldura(q, BORDA)
		local icone = bloco(q, 9, 9, 40, 40, rgb(0, 0, 0))
		icone.BackgroundTransparency = 1
		local qtd = texto(q, 14, TEXTO, {
			Position = UDim2.fromOffset(2, TAM - 18), Size = UDim2.fromOffset(TAM - 6, 16), TextXAlignment = Enum.TextXAlignment.Right,
		})
		local cel: Celula = { quadro = q :: any, icone = icone, qtd = qtd }
		celulas[i] = cel
		q.MouseButton1Click:Connect(function()
			if espacos[i] and espacos[i].id ~= "" then
				selecionado = i
				mostrarDetalhe()
			end
		end)
	end

	detalhe = Instance.new("Frame")
	detalhe.BackgroundTransparency = 1
	detalhe.Position = UDim2.fromOffset(10, 70 + linhas * PASSO + 6)
	detalhe.Size = UDim2.new(1, -20, 0, 124)
	detalhe.Visible = false
	detalhe.Parent = abaInv
	nomeTxt = texto(detalhe, 18, TEXTO, { Size = UDim2.new(1, 0, 0, 22) })
	descTxt = texto(detalhe, 13, APAGADO, { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 50) })
	botaoUsar = botao(detalhe, "USAR", 0, rgb(150, 160, 104))
	botaoLargar = botao(detalhe, "LARGAR", 114, rgb(181, 83, 42))
	botaoUsar.MouseButton1Click:Connect(function() if selecionado > 0 then evUsar:FireServer(selecionado) end end)
	botaoLargar.MouseButton1Click:Connect(function() if selecionado > 0 then evLargar:FireServer(selecionado) end end)

	-- receitas
	local alturaPainel = 70 + linhas * PASSO + 156
	local rolagem = Instance.new("ScrollingFrame")
	rolagem.BackgroundTransparency = 1
	rolagem.BorderSizePixel = 0
	rolagem.Position = UDim2.fromOffset(10, 70)
	rolagem.Size = UDim2.new(1, -20, 0, alturaPainel - 70 - 34)
	rolagem.CanvasSize = UDim2.fromOffset(0, #Receitas.LISTA * 62)
	rolagem.ScrollBarThickness = 6
	rolagem.ScrollBarImageColor3 = rgb(110, 100, 84)
	rolagem.Parent = abaCraft
	for k, r in Receitas.LISTA do
		local y = (k - 1) * 62
		local f = Instance.new("Frame")
		f.Position = UDim2.fromOffset(0, y)
		f.Size = UDim2.new(1, -10, 0, 56)
		f.BackgroundColor3 = rgb(40, 35, 29)
		f.BorderSizePixel = 0
		f.Parent = rolagem
		moldura(f, BORDA)
		local ic = bloco(f, 8, 8, 40, 40, rgb(0, 0, 0))
		ic.BackgroundTransparency = 1
		desenharIcone(ic, r.resultado, r.icone)
		local nome = texto(f, 16, TEXTO, { Position = UDim2.fromOffset(56, 4), Size = UDim2.fromOffset(240, 18) })
		nome.Text = string.upper(r.nome) .. (if r.qtd > 1 then ` x{r.qtd}` else "")
		local lugar = texto(f, 11, APAGADO, { Position = UDim2.fromOffset(56, 21), Size = UDim2.fromOffset(240, 14) })
		local chips: { TextLabel } = {}
		for n, ing in r.ingredientes do
			local x = 56 + (n - 1) * 70
			local mini = bloco(f, x, 36, 16, 16, rgb(0, 0, 0))
			mini.BackgroundTransparency = 1
			desenharIcone(mini, ing.id)
			chips[n] = texto(f, 12, TEXTO, { Position = UDim2.fromOffset(x + 19, 37), Size = UDim2.fromOffset(48, 14) })
		end
		local fazer = Instance.new("TextButton")
		fazer.Size = UDim2.fromOffset(92, 34)
		fazer.Position = UDim2.new(1, -100, 0, 11)
		fazer.BorderSizePixel = 0
		fazer.Font = Enum.Font.Arcade
		fazer.TextSize = 16
		fazer.Text = "FAZER"
		fazer.Parent = f
		fazer.MouseButton1Click:Connect(function() evCraftar:FireServer(r.id) end)
		table.insert(linhasCraft, { receita = r, local_ = lugar, chips = chips, fazer = fazer })
	end
	barra = bloco(abaCraft, 10, alturaPainel - 30, largura - 20, 20, rgb(40, 35, 29))
	moldura(barra, BORDA)
	barraCheia = bloco(barra, 0, 0, 0, 20, rgb(150, 160, 104))
	barraTxt = texto(barra, 13, TEXTO, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
	barraTxt.Text = "ESCOLHA UMA RECEITA"

	listaAvisos = Instance.new("Frame")
	listaAvisos.BackgroundTransparency = 1
	listaAvisos.AnchorPoint = Vector2.new(0.5, 1)
	listaAvisos.Position = UDim2.new(0.5, 0, 1, -110)
	listaAvisos.Size = UDim2.fromOffset(600, 120)
	listaAvisos.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Parent = listaAvisos

	local function alternar()
		painel.Visible = not painel.Visible
		if painel.Visible then atualizar() end
	end
	for id, b in botoesAba do b.MouseButton1Click:Connect(function() trocarAba(id) end) end
	trocarAba("inv")
	evAbrirCraft.OnClientEvent:Connect(function()
		painel.Visible = true
		trocarAba("craft")
	end)
	abrir.MouseButton1Click:Connect(alternar)
	fechar.MouseButton1Click:Connect(function() painel.Visible = false end)
	ContextActionService:BindAction("AbrirInventario", function(_, estado)
		if estado == Enum.UserInputState.Begin then alternar() end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.I, Enum.KeyCode.ButtonSelect)
	gui.Parent = jogador:WaitForChild("PlayerGui")
end

function Inventario.start()
	criar()
	jogador:GetAttributeChangedSignal("Inventario"):Connect(atualizar)
	jogador:GetAttributeChangedSignal("InventarioEspacos"):Connect(atualizar)
	jogador.CharacterAdded:Connect(function(char)
		char:GetAttributeChangedSignal("Mochila"):Connect(atualizar)
		char:GetAttributeChangedSignal("Cinto"):Connect(atualizar)
		atualizar()
	end)
	evAviso.OnClientEvent:Connect(function(msg)
		if typeof(msg) == "string" then avisar(msg) end
	end)
	ContextActionService:BindAction("UsarCura", function(_, estado)
		if estado == Enum.UserInputState.Begin then evUsar:FireServer("cura") end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.H, Enum.KeyCode.DPadUp)
	-- barra do craft e distância da bancada (só enquanto a aba está aberta)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 or not painel.Visible then return end
		acc = 0
		atualizarCraft()
		atualizarArmas()
		atualizarRoupas()
	end)
	atualizar()
end

return Inventario
