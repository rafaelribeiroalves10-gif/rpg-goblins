--!strict
-- Tela do inventário (tecla I ou o botão da mochila no canto esquerdo), com duas abas.
-- INVENTÁRIO: grade de espaços com o ícone em blocos
-- e a quantidade de cada pilha. Os espaços da mochila aparecem trancados enquanto não tiver uma.
-- Clique num espaço para ver o item e USAR ou LARGAR. H usa a melhor cura que tiver (bandagem, analgésico ou kit). Avisos de pegar/cheio embaixo.
-- CRAFT: receitas com sucata e pano (as de bancada só perto da bancada de trabalho; segurar E nela abre esta aba).
-- Só mostra: quem decide tudo é o servidor (atributos "Inventario" e "InventarioEspacos" do Player).
-- Visual do TemaUI (quadrinho): painel de metal com rebites e fita, abas e botões de contorno grosso, espaços com
-- cantos redondos, faixinha colorida pelo tipo do item e cadeado nos trancados. Encolhe no celular (UIScale).
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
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
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local COR = TemaUI.COR

local Inventario = {}
local jogador = Players.LocalPlayer
local rgb = Color3.fromRGB

local BORDA, TEXTO, APAGADO = COR.nanquim, COR.papel, COR.apagado
local CELULA, CELULA_TRANCADA, LINHA = COR.buraco, rgb(30, 26, 23), COR.fuligem -- fundo dos espaços e das linhas
local TAM, PASSO, COLUNAS = 58, 64, 7
local MAXIMO = Config.INVENTARIO_ESPACOS + Config.MOCHILA_ESPACOS + Config.CINTO_ESPACOS + 5 -- + bolsos das roupas

type Espaco = { id: string, qtd: number }
type Celula = { quadro: Frame, icone: Frame, qtd: TextLabel, tipo: Frame, cadeado: Frame }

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
local ARMAS_FOGO = { "pistola", "pistola40", "sucata", "revolver", "fuzil", "ia2", "escopeta", "dupla", "sniper", "giratoria", "bazuca", "teleguiada" }
local NOME_ARMA = { pistola = "GLOCK", pistola40 = "PISTOLA .40", sucata = "PISTOLA CASEIRA", revolver = "REVÓLVER", fuzil = "FUZIL AK", ia2 = "FUZIL 5,56", escopeta = "ESCOPETA", giratoria = "GIRATÓRIA", dupla = "CANO DUPLO", sniper = "SNIPER", bazuca = "BAZUCA", teleguiada = "TELEGUIADA" }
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
	return TemaUI.texto(pai, tam, cor, props) :: TextLabel
end

-- contorno de nanquim e cantos redondos (o UIStroke é o que a seleção pinta)
local function moldura(f: GuiObject, cor: Color3)
	TemaUI.contorno(f, 2.5, cor)
	TemaUI.cantos(f, 6)
end

local function botao(pai: Instance, txt: string, x: number, cor: Color3): TextButton
	return TemaUI.botao(pai, txt, cor, { Size = UDim2.fromOffset(104, 34), Position = UDim2.fromOffset(x, 82) }) :: TextButton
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
	local t = TemaUI.titulo(listaAvisos, 22, COR.papel, {
		Size = UDim2.new(1, 0, 0, 26), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false,
	}) :: TextLabel
	t.Text = msg
	if string.find(msg, "CHEIO", 1, true) or string.find(msg, "SEM ", 1, true) or string.find(msg, "JÁ TEM", 1, true) then
		t.TextColor3 = COR.ferrugem
	end
	TemaUI.pular(t, 0.6, 0.3)
	TemaUI.sumir(t, 0.8, 2)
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
		if s then
			s.Color = if i == selecionado then COR.alerta else BORDA
			s.Thickness = if i == selecionado then 3.5 else 2.5
		end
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
		c.quadro.BackgroundColor3 = if aberto then CELULA else CELULA_TRANCADA
		c.quadro.BackgroundTransparency = if aberto then 0 else 0.35
		local s = c.quadro:FindFirstChildOfClass("UIStroke")
		if s then s.Transparency = if aberto then 0 else 0.55 end
		c.cadeado.Visible = not aberto -- trancado: cadeado (abre com mochila, cinto ou bolsos)
		if e and e.id ~= "" then
			usados += 1
			desenharIcone(c.icone, e.id)
			c.qtd.Text = if e.qtd > 1 then tostring(e.qtd) else ""
			c.tipo.Visible = true
			c.tipo.BackgroundColor3 = TemaUI.corItem(Itens.POR_ID[e.id])
		else
			for _, f in c.icone:GetChildren() do f:Destroy() end
			c.qtd.Text = ""
			c.tipo.Visible = false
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
			l.chips[n].TextColor3 = if tem >= ing.qtd then COR.ok else COR.ferrugem
			if tem < ing.qtd then pode = false end
		end
		if r.bancada then
			l.local_.Text = if bancada then "NA BANCADA: OK" else "PRECISA DA BANCADA"
			l.local_.TextColor3 = if bancada then COR.ok else COR.ferrugem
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
		l.fazer.BackgroundColor3 = if pode then COR.ok else COR.painelClaro
		l.fazer.TextColor3 = if pode then COR.nanquim else APAGADO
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
	for k, b in botoesAba do TemaUI.ligar(b, k == id, COR.alerta) end
	atualizar()
	atualizarCraft()
end

local function criar()
	gui = Instance.new("ScreenGui")
	gui.Name = "Inventario"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- botão da mochila no canto esquerdo (redondo, com a tecla numa etiqueta de papel)
	local suporte = Instance.new("Frame") -- só para encolher no celular (o botão já usa o UIScale dele para afundar)
	suporte.BackgroundTransparency = 1
	suporte.Size = UDim2.fromOffset(56, 56)
	suporte.AnchorPoint = Vector2.new(0, 0.5)
	suporte.Position = UDim2.new(0, 16, 0.5, 0)
	suporte.Parent = gui
	TemaUI.escalar(suporte)
	local abrir = TemaUI.botao(suporte, "", COR.painelClaro, { Size = UDim2.fromScale(1, 1) }) :: TextButton
	TemaUI.cantos(abrir, 28)
	local quadrado = Instance.new("UIAspectRatioConstraint")
	quadrado.AspectRatio = 1
	quadrado.Parent = abrir
	local lona = rgb(122, 95, 62)
	bloco(abrir, 14, 18, 28, 26, lona); bloco(abrir, 13, 11, 30, 8, rgb(74, 90, 106))
	bloco(abrir, 14, 20, 28, 6, rgb(94, 71, 45)); bloco(abrir, 19, 32, 18, 9, rgb(143, 117, 80))
	TemaUI.etiqueta(abrir, "I", 13, { Position = UDim2.fromOffset(36, 38), Size = UDim2.fromOffset(0, 18), ZIndex = 3 })

	local largura = COLUNAS * PASSO + 20
	local linhas = math.ceil(MAXIMO / COLUNAS)
	painel = TemaUI.painel(nil, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.fromOffset(largura, 70 + linhas * PASSO + 156), Visible = false,
	}) :: Frame
	painel:SetAttribute("Tela", true) -- aberto: a câmera do ombro solta o cursor
	painel.Parent = gui
	TemaUI.escalar(painel, nil, Vector2.new(largura, painel.Size.Y.Offset)) -- celular: o maior que couber
	TemaUI.fita(painel, 34, -10)
	TemaUI.fita(painel, largura - 30, 9, 38)
	titulo = TemaUI.titulo(painel, 20, TEXTO, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -60, 0, 24), TextWrapped = false }) :: TextLabel
	dica = texto(painel, 12, APAGADO, { Position = UDim2.fromOffset(14, 36), Size = UDim2.new(1, -28, 0, 30) })
	local fechar = TemaUI.botao(painel, "X", COR.vermelho, { Size = UDim2.fromOffset(30, 28), Position = UDim2.new(1, -38, 0, 6), TextColor3 = COR.papel }) :: TextButton
	-- abas
	for k, par in { { "inv", "INVENTÁRIO" }, { "craft", "CRAFT" }, { "armas", "ARMAS" }, { "roupas", "ROUPAS" } } do
		local b = TemaUI.botao(painel, par[2], COR.painelClaro, {
			Size = UDim2.fromOffset(84, 26), Position = UDim2.new(1, -42 - (5 - k) * 87, 0, 7), TextSize = 13,
		}) :: TextButton
		botoesAba[par[1]] = b
	end
	titulo.Size = UDim2.new(1, -396, 0, 24)
	titulo.TextSize = 13
	titulo.TextScaled = true -- cabe no espaço que sobra à esquerda das abas
	local limTitulo = Instance.new("UITextSizeConstraint")
	limTitulo.MaxTextSize = 16
	limTitulo.Parent = titulo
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
		f.BackgroundColor3 = LINHA
		f.BorderSizePixel = 0
		f.Parent = abaRoupas
		moldura(f, BORDA)
		local rot = texto(f, 10, APAGADO, { Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(80, 12) })
		rot.Text = RoupaModelo.NOME_LUGAR[lugar]
		local ic = bloco(f, 8, 16, 36, 36, rgb(0, 0, 0))
		ic.BackgroundTransparency = 1
		local nomeR = texto(f, 13, TEXTO, { Position = UDim2.fromOffset(52, 8), Size = UDim2.new(1, -150, 0, 16) })
		local funcao = texto(f, 11, COR.ok, { Position = UDim2.fromOffset(52, 28), Size = UDim2.new(1, -150, 0, 26) })
		local tirarB = botao(f, "TIRAR", 0, COR.ferrugem)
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
		f.BackgroundColor3 = LINHA
		f.BorderSizePixel = 0
		f.Visible = false
		f.Parent = abaArmas
		moldura(f, BORDA)
		local nomeA = TemaUI.titulo(f, 16, TEXTO, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(130, 18) })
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
			b.BackgroundColor3 = CELULA
			b.BorderSizePixel = 0
			b.Parent = f
			moldura(b, BORDA)
			local rotulo = texto(b, 9, APAGADO, { Size = UDim2.new(1, 0, 0, 11), Position = UDim2.fromOffset(0, 1), TextXAlignment = Enum.TextXAlignment.Center })
			rotulo.Text = Acessorios.NOME_SLOT[slot]
			local icone = bloco(b, 12, 14, 28, 28, rgb(0, 0, 0))
			icone.BackgroundTransparency = 1
			local mais = texto(b, 20, APAGADO, { Size = UDim2.new(1, 0, 1, 0), Position = UDim2.fromOffset(0, 6), TextXAlignment = Enum.TextXAlignment.Center })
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
		q.BackgroundColor3 = CELULA
		q.BorderSizePixel = 0
		q.Parent = abaInv
		moldura(q, BORDA)
		TemaUI.volume(q, 0.2)
		local tipo = bloco(q, 4, 4, 10, 4, COR.concreto) -- faixinha com a cor do tipo do item
		tipo.Visible = false
		TemaUI.cantos(tipo, 2)
		local icone = bloco(q, 9, 9, 40, 40, rgb(0, 0, 0))
		icone.BackgroundTransparency = 1
		local qtd = TemaUI.titulo(q, 16, TEXTO, {
			Position = UDim2.fromOffset(2, TAM - 19), Size = UDim2.fromOffset(TAM - 6, 17), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false, ZIndex = 2,
		}) :: TextLabel
		local cadeado = Instance.new("Frame") -- cadeado em blocos dos espaços trancados
		cadeado.BackgroundTransparency = 1
		cadeado.Size = UDim2.fromOffset(TAM, TAM)
		cadeado.Visible = false
		cadeado.Parent = q
		local arco = bloco(cadeado, 21, 14, 16, 14, COR.concreto)
		TemaUI.cantos(arco, 7)
		bloco(arco, 4, 4, 8, 12, CELULA_TRANCADA)
		local corpo = bloco(cadeado, 18, 25, 22, 18, COR.concreto)
		TemaUI.cantos(corpo, 3)
		TemaUI.contorno(corpo, 2)
		bloco(corpo, 9, 5, 4, 7, COR.nanquim)
		local cel: Celula = { quadro = q :: any, icone = icone, qtd = qtd, tipo = tipo, cadeado = cadeado }
		celulas[i] = cel
		q.MouseButton1Click:Connect(function()
			if espacos[i] and espacos[i].id ~= "" then
				selecionado = i
				mostrarDetalhe()
				TemaUI.pular(q, 0.88, 0.2)
			end
		end)
	end

	detalhe = Instance.new("Frame")
	detalhe.BackgroundTransparency = 1
	detalhe.Position = UDim2.fromOffset(10, 70 + linhas * PASSO + 6)
	detalhe.Size = UDim2.new(1, -20, 0, 124)
	detalhe.Visible = false
	detalhe.Parent = abaInv
	nomeTxt = TemaUI.titulo(detalhe, 20, COR.alerta, { Size = UDim2.new(1, 0, 0, 24) }) :: TextLabel
	descTxt = texto(detalhe, 13, APAGADO, { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 50) })
	botaoUsar = botao(detalhe, "USAR", 0, COR.ok)
	botaoLargar = botao(detalhe, "LARGAR", 114, COR.ferrugem)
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
	rolagem.ScrollBarImageColor3 = COR.poeira
	rolagem.Parent = abaCraft
	for k, r in Receitas.LISTA do
		local y = (k - 1) * 62
		local f = Instance.new("Frame")
		f.Position = UDim2.fromOffset(0, y)
		f.Size = UDim2.new(1, -10, 0, 56)
		f.BackgroundColor3 = LINHA
		f.BorderSizePixel = 0
		f.Parent = rolagem
		moldura(f, BORDA)
		local ic = bloco(f, 8, 8, 40, 40, rgb(0, 0, 0))
		ic.BackgroundTransparency = 1
		desenharIcone(ic, r.resultado, r.icone)
		local nome = TemaUI.titulo(f, 16, TEXTO, { Position = UDim2.fromOffset(56, 4), Size = UDim2.fromOffset(240, 18), TextWrapped = false }) :: TextLabel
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
		local fazer = TemaUI.botao(f, "FAZER", COR.ok, { Size = UDim2.fromOffset(92, 34), Position = UDim2.new(1, -100, 0, 11) }) :: TextButton
		fazer.MouseButton1Click:Connect(function() evCraftar:FireServer(r.id) end)
		table.insert(linhasCraft, { receita = r, local_ = lugar, chips = chips, fazer = fazer })
	end
	barra = bloco(abaCraft, 10, alturaPainel - 32, largura - 20, 22, COR.buraco)
	moldura(barra, BORDA)
	barra.ClipsDescendants = true
	barraCheia = bloco(barra, 0, 0, 0, 22, COR.ok)
	TemaUI.cantos(barraCheia, 6)
	TemaUI.volume(barraCheia, 0.35)
	barraTxt = texto(barra, 13, TEXTO, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2 })
	barraTxt.Text = "ESCOLHA UMA RECEITA"

	listaAvisos = Instance.new("Frame")
	listaAvisos.BackgroundTransparency = 1
	listaAvisos.AnchorPoint = Vector2.new(0.5, 1)
	listaAvisos.Position = UDim2.new(0.5, 0, 1, -110)
	listaAvisos.Size = UDim2.fromOffset(600, 130)
	listaAvisos.Parent = gui
	TemaUI.escalar(listaAvisos)
	local layout = Instance.new("UIListLayout")
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Parent = listaAvisos

	local function alternar()
		painel.Visible = not painel.Visible
		if painel.Visible then
			atualizar()
			TemaUI.pular(painel, 0.92, 0.22) -- usa o UIScale da escala de tela (só um UIScale por objeto)
		end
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
