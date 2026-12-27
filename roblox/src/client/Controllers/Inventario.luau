--!strict
-- Tela do inventário (tecla I ou o botão da mochila no canto esquerdo), com duas abas.
-- INVENTÁRIO: grade de espaços com o ícone em blocos
-- e a quantidade de cada pilha. Os espaços da mochila aparecem trancados enquanto não tiver uma.
-- Clique num espaço para ver o item e USAR ou LARGAR. H usa a melhor cura que tiver (bandagem, analgésico ou kit). Avisos de pegar/cheio embaixo.
-- CRAFT: receitas com sucata e pano (as de bancada só perto da bancada de trabalho; segurar E nela abre esta aba).
-- ARMAS: em cima os porta-carregadores do cinto e do colete (é para onde vai a munição), embaixo as armas do corpo.
-- Só mostra: quem decide tudo é o servidor (atributos "Inventario" e "InventarioEspacos" do Player).
-- Visual do TemaUI: abas de caderno com ícone (em cima no PC, do lado no celular), espaços de 44 com a faixinha
-- colorida pelo tipo do item e cadeado nos trancados. No celular o painel encosta à direita e usa a altura toda.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local Itens = require(Shared:WaitForChild("Itens") :: ModuleScript) :: any
local Receitas = require(Shared:WaitForChild("Receitas") :: ModuleScript) :: any
local Bolsos = require(Shared:WaitForChild("Bolsos") :: ModuleScript) :: any
local PorteModelo = require(Shared:WaitForChild("PorteModelo") :: ModuleScript) :: any
local Acessorios = require(Shared:WaitForChild("Acessorios") :: ModuleScript) :: any
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local evUsar = Remotes:WaitForChild("UsarItem") :: RemoteEvent
local evLargar = Remotes:WaitForChild("LargarItem") :: RemoteEvent
local evAviso = Remotes:WaitForChild("AvisoInventario") :: RemoteEvent
local evCraftar = Remotes:WaitForChild("Craftar") :: RemoteEvent
local evAcessorio = Remotes:WaitForChild("Acessorio") :: RemoteEvent
local evLargarArma = Remotes:WaitForChild("LargarArma") :: RemoteEvent
local evAbrirCraft = Remotes:WaitForChild("AbrirCraft") :: RemoteEvent
local evRoupa = Remotes:WaitForChild("Roupa") :: RemoteEvent
local RoupaModelo = require(Shared:WaitForChild("RoupaModelo") :: ModuleScript) :: any
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local COR = TemaUI.COR

local Inventario = {}
local jogador = Players.LocalPlayer
local rgb = Color3.fromRGB

local TEXTO, APAGADO = COR.texto, COR.apagado
local TAM, PASSO, COLUNAS = 44, 46, 7
local LARG, ALT = COLUNAS * PASSO + 30, 322
local MAXIMO = Config.INVENTARIO_ESPACOS + Config.MOCHILA_ESPACOS + Config.CINTO_ESPACOS + 5 -- + bolsos das roupas

type Espaco = { id: string, qtd: number }
type Celula = { quadro: Frame, icone: Frame, qtd: TextLabel, tipo: Frame, cadeado: GuiObject }

local gui: ScreenGui
local painel: Frame
local titulo: TextLabel
local nomeAba: TextLabel
local dica: TextLabel
local celulas: { Celula } = {}
local detalhe: Frame -- some sem item escolhido; no lugar fica a dica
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
local rolaArmas: ScrollingFrame
type CelBolso = { quadro: TextButton, icone: Frame, qtd: TextLabel, atual: string }
local celBolsos: { CelBolso } = {}
local bolsoTxt: TextLabel
local bolsoSel = 0 -- lugar escolhido (tocar de novo larga)
local ALT_BOLSOS, ALT_ARMA = 92, 114
local ARMAS_FOGO = { "pistola", "pistola40", "sucata", "revolver", "fuzil", "ia2", "escopeta", "dupla", "sniper", "giratoria", "bazuca", "teleguiada" }
local NOME_ARMA = { pistola = "GLOCK", pistola40 = "PISTOLA .40", sucata = "PISTOLA CASEIRA", revolver = "REVÓLVER", fuzil = "FUZIL AK", ia2 = "FUZIL 5,56", escopeta = "ESCOPETA", giratoria = "GIRATÓRIA", dupla = "CANO DUPLO", sniper = "SNIPER", bazuca = "BAZUCA", teleguiada = "TELEGUIADA" }
local botoesAba: { [string]: TextButton } = {}
local ABAS = { { "inv", "INVENTÁRIO", "mochila" }, { "craft", "CRAFT", "martelo" }, { "armas", "ARMAS", "arma" }, { "roupas", "ROUPAS", "roupa" } }
type Linha = { receita: any, local_: TextLabel, chips: { TextLabel }, fazer: TextButton }
local linhasCraft: { Linha } = {}
local barraCheia: Frame
local barraTxt: TextLabel
local abaAtual = "inv"
local trocarAba: (string) -> ()
local atualizarCraft: () -> ()
local atualizarArmas: () -> ()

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
	return TemaUI.escrito(pai, tam, cor, props) :: TextLabel
end

-- texto que encolhe para caber no espaço dele
local function ajustar(t: TextLabel, menor: number): TextLabel
	local lim = Instance.new("UITextSizeConstraint")
	lim.MaxTextSize, lim.MinTextSize = t.TextSize, menor
	lim.Parent = t
	t.TextScaled = true
	return t
end

local function desenharIcone(f: Frame, id: string, icone: any?)
	local d = Itens.POR_ID[id]
	TemaUI.desenharItem(f, icone or (d and d.icone))
end

local function avisar(msg: string)
	local t = TemaUI.titulo(listaAvisos, 22, COR.papel, {
		Size = UDim2.new(1, 0, 0, 26), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false,
	}) :: TextLabel
	t.Text = msg
	if string.find(msg, "CHEIO", 1, true) or string.find(msg, "SEM ", 1, true) or string.find(msg, "JÁ TEM", 1, true) then
		t.TextColor3 = rgb(255, 170, 140)
	end
	TemaUI.pular(t, 0.6, 0.3)
	TemaUI.sumir(t, 0.8, 2)
	task.delay(3, function() t:Destroy() end)
end

local function mostrarDetalhe()
	local e = espacos[selecionado]
	local d = e and Itens.POR_ID[e.id]
	detalhe.Visible = d ~= nil
	dica.Visible = d == nil
	for i, c in celulas do
		TemaUI.marcar(c.quadro, if i > #espacos then "Tranca" elseif i == selecionado then "Sel" else "")
	end
	if not d or not e then return end
	nomeTxt.Text = `{TemaUI.maiusculas(d.nome)}  x{e.qtd}`
	descTxt.Text = d.desc .. ` (até {d.pilha} por espaço)`
	botaoUsar.Visible = d.usavel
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
		elseif temMochila then "MUNIÇÃO E ARMAS FICAM NO CORPO (ABA ARMAS); AQUI VAI O RESTO. CLIQUE NUM ITEM PARA USAR OU LARGAR. H USA BANDAGEM."
		else `MUNIÇÃO E ARMAS FICAM NO CORPO (ABA ARMAS). MOCHILA DÁ +{Config.MOCHILA_ESPACOS} E CINTO +{Config.CINTO_ESPACOS} ESPAÇOS (OS TRANCADOS). H USA BANDAGEM.`
	if selecionado > n or not espacos[selecionado] or espacos[selecionado].id == "" then selecionado = 0 end
	dica.Position = UDim2.fromOffset(if abaAtual == "inv" then 24 else 18, if abaAtual == "inv" then ALT - 138 else ALT - 70)
	dica.Size = UDim2.new(1, if abaAtual == "inv" then -48 else -36, 0, if abaAtual == "inv" then 114 else 28)
	mostrarDetalhe()
	atualizarArmas()
	if abaAtual ~= "inv" then dica.Visible = abaAtual ~= "roupas" end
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
			l.chips[n].TextColor3 = if tem >= ing.qtd then COR.okTexto else COR.ferrugem
			if tem < ing.qtd then pode = false end
		end
		if r.bancada then
			l.local_.Text = if bancada then "NA BANCADA: OK" else "PRECISA DA BANCADA"
			l.local_.TextColor3 = if bancada then COR.okTexto else COR.ferrugem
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
		l.fazer.BackgroundColor3 = if pode then COR.ok else COR.desligado
	end
	local fim = char and char:GetAttribute("CraftFim") :: number?
	local r = fazendo and Receitas.POR_ID[fazendo]
	if r and fim then
		local frac = math.clamp(1 - (fim - workspace:GetServerTimeNow()) / r.tempo, 0, 1)
		barraCheia.Size = UDim2.new(frac, 0, 1, 0)
		barraTxt.Text = `FAZENDO {TemaUI.maiusculas(r.nome)}...`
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

-- porta-carregadores: cadeado = sem o cinto/colete; número = balas no bolso
local function atualizarBolsos()
	local ok, lido = pcall(function() return HttpService:JSONDecode(jogador:GetAttribute("Bolsos") :: string? or "[]") end)
	local por: { [number]: any } = {}
	if ok and typeof(lido) == "table" then
		for _, b in lido :: { any } do por[b.lugar] = b end
	end
	local sel = por[bolsoSel]
	if not sel or sel.id == "" then bolsoSel, sel = 0, nil end
	for i, c in celBolsos do
		local b = por[i]
		local id = if not b then "tranca" else b.id
		if id ~= c.atual then
			c.atual = id
			for _, f in c.icone:GetChildren() do f:Destroy() end
			if not b then
				local cad = TemaUI.icone(c.icone, "cad", UDim2.fromScale(0.5, 0.5)) :: GuiObject
				if cad:IsA("ImageLabel") then cad.ImageColor3 = rgb(205, 190, 165) end
			elseif id ~= "" then
				desenharIcone(c.icone, id)
			end
		end
		c.qtd.Text = if b and b.id ~= "" then tostring(b.qtd) else ""
		TemaUI.marcar(c.quadro, if not b then "Tranca" elseif i == bolsoSel then "Sel" else "")
	end
	bolsoTxt.Text = if sel then `{sel.qtd}/{Bolsos.CABE[sel.id].n} DE {TemaUI.maiusculas(Config.NOME_CALIBRE[sel.id])}: TOQUE DE NOVO PARA LARGAR`
		elseif next(por) == nil then "VISTA CINTO OU COLETE PARA LEVAR MUNIÇÃO NO CORPO"
		else "MUNIÇÃO VEM PRIMEIRO AQUI; O RESTO, NA MOCHILA"
end

-- aba ARMAS: uma linha por arma de fogo que o jogador tem, com os encaixes (vazio "+" ou o ícone do acessório)
atualizarArmas = function()
	if not abaArmas or not abaArmas.Visible then return end
	local y, costas = ALT_BOLSOS, 0
	local alguma = false
	for _, l in linhasArmas do
		local t = armaDe(l.tipo)
		l.quadro.Visible = t ~= nil
		if not t then continue end
		alguma = true
		if PorteModelo.GRANDES[l.tipo] and not t:GetAttribute("Presa") then costas += 1 end
		l.quadro.Position = UDim2.fromOffset(0, y)
		y += ALT_ARMA + 2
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
	titulo.Text = `COSTAS {costas}/{Config.ARMAS_COSTAS}`
	rolaArmas.CanvasSize = UDim2.fromOffset(0, y)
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
			l.nome.Text = if r then TemaUI.maiusculas(r.nome) else "NADA"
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
	for _, a in ABAS do
		TemaUI.ligarAba(botoesAba[a[1]], a[1] == id, TemaUI.celular())
		if a[1] == id then nomeAba.Text = a[2] end
	end
	atualizar()
	atualizarCraft()
end

local function criar()
	gui = Instance.new("ScreenGui")
	gui.Name = "Inventario"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4 -- aberto, fica por cima dos HUDs

	-- botão da mochila no canto esquerdo, com a tecla numa etiqueta (só com teclado)
	local suporte = Instance.new("Frame")
	suporte.BackgroundTransparency = 1
	suporte.Size = UDim2.fromOffset(44, 48)
	suporte.Parent = gui
	TemaUI.escalar(suporte, function()
		local cel = TemaUI.celular()
		suporte.AnchorPoint = Vector2.new(0, if cel then 0 else 0.5)
		suporte.Position = if cel then UDim2.fromOffset(8, 188) else UDim2.new(0, 16, 0.5, 0)
	end)
	local abrir = TemaUI.botao(suporte, "", COR.poeira, { Size = UDim2.fromScale(1, 1) }) :: TextButton
	abrir:SetAttribute("Icone", "mochila")
	if UserInputService.KeyboardEnabled then
		local tecla = TemaUI.quadro(suporte, "tecla", 30, 30, 20, 24)
		tecla.ZIndex = 3
		TemaUI.tituloPapel(tecla, 13, nil, { Text = "I", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
	end

	painel = TemaUI.painel(nil, { Size = UDim2.fromOffset(LARG, ALT), Visible = false }) :: Frame
	painel:SetAttribute("Tela", true) -- aberto: a câmera do ombro solta o cursor
	painel.Parent = gui
	local fechar = TemaUI.fechar(painel) :: TextButton
	for _, a in ABAS do botoesAba[a[1]] = TemaUI.aba(painel, a[2], a[3]) end
	TemaUI.escalar(painel, function(e: number)
		local cel = TemaUI.celular()
		painel.AnchorPoint = Vector2.new(if cel then 1 else 0.5, if cel then 0 else 0.5)
		painel.Position = if cel then UDim2.new(1, -8, 0, 46) else UDim2.new(0.5, 0, 0.5, 24 * e)
		for i, a in ABAS do
			local b = botoesAba[a[1]]
			b.Position = if cel then UDim2.fromOffset(-42, 10 + (i - 1) * 46) else UDim2.fromOffset(16 + (i - 1) * 56, -40)
			b.Size = if cel then UDim2.fromOffset(44, 46) else UDim2.fromOffset(52, 42)
			TemaUI.ligarAba(b, a[1] == abaAtual, cel)
		end
		fechar.Position = if cel then UDim2.fromOffset(-44, ALT - 50) else UDim2.fromOffset(LARG - 50, -46)
	end, Vector2.new(LARG + 60, 342))
	nomeAba = TemaUI.tituloPapel(painel, 16, TEXTO, { Text = "INVENTÁRIO", Position = UDim2.fromOffset(18, 14), Size = UDim2.fromOffset(150, 20), TextWrapped = false })
	titulo = TemaUI.tituloPapel(painel, 16, APAGADO, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 14), Size = UDim2.fromOffset(170, 20), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
	local function novaAba(): Frame
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.Size = UDim2.fromScale(1, 1)
		f.Visible = false
		f.Parent = painel
		return f
	end
	abaInv, abaCraft, abaArmas, abaRoupas = novaAba(), novaAba(), novaAba(), novaAba()
	local function rolagem(pai: Frame, alt: number, conteudo: number): ScrollingFrame
		local f = Instance.new("ScrollingFrame")
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.Position = UDim2.fromOffset(16, 36)
		f.Size = UDim2.fromOffset(LARG - 28, alt)
		f.CanvasSize = UDim2.fromOffset(0, conteudo)
		f.ScrollBarThickness = 6
		f.ScrollBarImageColor3 = COR.madeira
		f.Parent = pai
		return f
	end
	local LINHA = LARG - 38 -- largura das linhas dentro das rolagens
	local centro = Enum.TextXAlignment.Center
	-- a dica da aba: no inventário ela só aparece sem item escolhido
	local base = TemaUI.quadro(abaInv, "fundo", 16, 36 + 3 * PASSO + 4, LARG - 32, ALT - 36 - 3 * PASSO - 20)
	dica = texto(painel, 12, APAGADO, {})
	-- roupas
	local rolaRoupas = rolagem(abaRoupas, ALT - 36 - 62, 4 * 64 + 72)
	for k, lugar in RoupaModelo.LUGARES do
		local f = TemaUI.quadro(rolaRoupas, "cartao", 0, (k - 1) * 64, LINHA, 62)
		texto(f, 10, APAGADO, { Text = RoupaModelo.NOME_LUGAR[lugar], Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(60, 11) })
		local ic = bloco(f, 8, 20, 32, 32, rgb(0, 0, 0))
		ic.BackgroundTransparency = 1
		local nomeR = ajustar(texto(f, 13, TEXTO, { Position = UDim2.fromOffset(48, 15), Size = UDim2.fromOffset(LINHA - 120, 20) }), 9)
		local funcao = ajustar(texto(f, 11, COR.okTexto, { Position = UDim2.fromOffset(48, 36), Size = UDim2.fromOffset(LINHA - 120, 24), TextYAlignment = Enum.TextYAlignment.Top }), 9)
		local tirarB = TemaUI.botao(f, "TIRAR", COR.vermelho, { Size = UDim2.fromOffset(62, 44), Position = UDim2.fromOffset(LINHA - 67, 9) }) :: TextButton
		tirarB.MouseButton1Click:Connect(function() evRoupa:FireServer("tirar", lugar) end)
		table.insert(linhasRoupa, { lugar = lugar, icone = ic, nome = nomeR, funcao = funcao, tirar = tirarB, atual = "?" })
	end
	local dicaRoupa = texto(rolaRoupas, 11, APAGADO, { Position = UDim2.fromOffset(2, 4 * 64 + 2), Size = UDim2.fromOffset(LINHA - 4, 68), TextYAlignment = Enum.TextYAlignment.Top })
	dicaRoupa.Text = "USE UMA ROUPA DO INVENTÁRIO PARA VESTIR (A QUE ESTAVA NO LUGAR VOLTA). DE DIA FAZ CALOR (ROUPA LEVE, SOMBRA); DE MADRUGADA FAZ FRIO (JAQUETA, CALÇA GROSSA, BOTA). BOLSOS DÃO ESPAÇOS."
	totalRoupa = ajustar(texto(abaRoupas, 11, TEXTO, { Position = UDim2.fromOffset(18, ALT - 54), Size = UDim2.fromOffset(LARG - 36, 38) }), 8)
	-- armas
	rolaArmas = rolagem(abaArmas, ALT - 36 - 72, 0)
	-- porta-carregadores (os 4 do cinto e os 3 do colete)
	for _, g in { { "CINTO", 1, 4 }, { "COLETE", 5, 3 } } :: { { any } } do
		texto(rolaArmas, 11, APAGADO, { Text = g[1], Position = UDim2.fromOffset((g[2] - 1) * 45 + 1, 0), Size = UDim2.fromOffset(g[3] * 45, 14), TextWrapped = false })
	end
	for i, l in Bolsos.LUGARES do
		local q = TemaUI.espaco(rolaArmas, (i - 1) * 45, 15, 44) :: TextButton
		local icone = bloco(q, 6, 6, 32, 32, rgb(0, 0, 0))
		icone.BackgroundTransparency = 1
		local qtd = TemaUI.titulo(q, 16, COR.papel, { Position = UDim2.fromOffset(2, 22), Size = UDim2.fromOffset(36, 18), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false, ZIndex = 3 }) :: TextLabel
		texto(rolaArmas, 9, APAGADO, { Text = if l.tipo == "pistola" then "PISTOLA" elseif l.tipo == "fuzil" then "FUZIL" else "TODOS", Position = UDim2.fromOffset((i - 1) * 45, 60), Size = UDim2.fromOffset(44, 11), TextXAlignment = centro, TextWrapped = false })
		celBolsos[i] = { quadro = q, icone = icone, qtd = qtd, atual = "?" }
		q.MouseButton1Click:Connect(function()
			if bolsoSel == i then
				-- o servidor conta só os bolsos que existem agora
				local n = 0
				for k = 1, i do if celBolsos[k].atual ~= "tranca" then n += 1 end end
				evLargar:FireServer(-n)
				bolsoSel = 0
			else
				bolsoSel = i
			end
			atualizarBolsos()
		end)
	end
	bolsoTxt = ajustar(texto(rolaArmas, 11, COR.ferrugem, { Position = UDim2.fromOffset(1, 73), Size = UDim2.fromOffset(LINHA, 15), TextWrapped = false }), 8)
	semArmas = texto(rolaArmas, 14, APAGADO, { Position = UDim2.fromOffset(0, ALT_BOLSOS + 24), Size = UDim2.fromOffset(LINHA, 40), TextXAlignment = centro })
	semArmas.Text = "NENHUMA ARMA DE FOGO AINDA: ACHE UMA PELO MAPA."
	for _, tipo in ARMAS_FOGO do
		local f = TemaUI.quadro(rolaArmas, "cartao", 0, 0, LINHA, ALT_ARMA)
		f.Visible = false
		TemaUI.tituloPapel(f, 16, TEXTO, { Text = NOME_ARMA[tipo], Position = UDim2.fromOffset(8, 3), Size = UDim2.fromOffset(190, 18), TextWrapped = false })
		local estado = texto(f, 11, COR.ferrugem, { Position = UDim2.fromOffset(9, 28), Size = UDim2.fromOffset(180, 14) })
		local largarB = TemaUI.botao(f, "LARGAR", COR.vermelho, { Size = UDim2.fromOffset(80, 44), Position = UDim2.fromOffset(LINHA - 85, 5) }) :: TextButton
		largarB.MouseButton1Click:Connect(function() evLargarArma:FireServer(tipo) end)
		local slots = {}
		local x = 9
		for _, slot in Acessorios.SLOTS do
			if not Acessorios.ENCAIXES[tipo][slot] then continue end
			local b = TemaUI.espaco(f, x + 7, 52, 44) :: TextButton
			texto(f, 10, APAGADO, { Text = Acessorios.NOME_SLOT[slot], Size = UDim2.fromOffset(60, 12), Position = UDim2.fromOffset(x - 1, 98), TextXAlignment = centro })
			local icone = bloco(b, 6, 6, 32, 32, rgb(0, 0, 0))
			icone.BackgroundTransparency = 1
			local mais = TemaUI.tituloPapel(b, 20, APAGADO, { Text = "+", Size = UDim2.fromScale(1, 1), TextXAlignment = centro })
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
			x += 60
		end
		table.insert(linhasArmas, { tipo = tipo, quadro = f, estado = estado, slots = slots })
	end
	local dicaArmas = texto(abaArmas, 11, APAGADO, { Position = UDim2.fromOffset(18, ALT - 42), Size = UDim2.new(1, -36, 0, 26) })
	dicaArmas.Text = "ENCAIXE VAZIO (+): PÕE O ACESSÓRIO DO INVENTÁRIO. CHEIO: TIRA. BOTÃO DIREITO MIRA, L LIGA A LANTERNA."

	for i = 1, MAXIMO do
		local col, lin = (i - 1) % COLUNAS, (i - 1) // COLUNAS
		local q = TemaUI.espaco(abaInv, 16 + col * PASSO, 36 + lin * PASSO, TAM) :: TextButton
		local icone = bloco(q, 6, 6, 32, 32, rgb(0, 0, 0))
		icone.BackgroundTransparency = 1
		local tipo = bloco(q, 6, 6, 10, 4, COR.concreto) -- faixinha com a cor do tipo do item
		tipo.Visible = false
		tipo.ZIndex = 2
		local qtd = TemaUI.titulo(q, 16, COR.papel, {
			Position = UDim2.fromOffset(2, TAM - 22), Size = UDim2.fromOffset(TAM - 8, 18), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false, ZIndex = 3,
		}) :: TextLabel
		local cadeado = TemaUI.icone(q, "cad", UDim2.fromScale(0.5, 0.5)) :: GuiObject -- espaço trancado
		if cadeado:IsA("ImageLabel") then cadeado.ImageColor3 = rgb(205, 190, 165) end
		cadeado.Visible = false
		local cel: Celula = { quadro = q :: any, icone = icone, qtd = qtd, tipo = tipo, cadeado = cadeado }
		celulas[i] = cel
		q.MouseButton1Click:Connect(function()
			if espacos[i] and espacos[i].id ~= "" then
				selecionado = if selecionado == i then 0 else i -- tocar de novo solta (e volta a dica)
				mostrarDetalhe()
				TemaUI.pular(q, 0.88, 0.2)
			end
		end)
	end

	detalhe = Instance.new("Frame")
	detalhe.BackgroundTransparency = 1
	detalhe.Size = UDim2.fromScale(1, 1)
	detalhe.Visible = false
	detalhe.Parent = base
	nomeTxt = TemaUI.tituloPapel(detalhe, 16, COR.ferrugem, { Position = UDim2.fromOffset(8, 5), Size = UDim2.new(1, -16, 0, 20), TextWrapped = false }) :: TextLabel
	descTxt = texto(detalhe, 12, APAGADO, { Position = UDim2.fromOffset(8, 28), Size = UDim2.new(1, -104, 1, -32), TextYAlignment = Enum.TextYAlignment.Top })
	local function acao(txt: string, cor: Color3, y: number): TextButton
		return TemaUI.botao(detalhe, txt, cor, { Size = UDim2.fromOffset(80, 46), Position = UDim2.new(1, -86, 0, y) }) :: TextButton
	end
	botaoUsar, botaoLargar = acao("USAR", COR.ok, 28), acao("LARGAR", COR.vermelho, 76)
	botaoUsar.MouseButton1Click:Connect(function() if selecionado > 0 then evUsar:FireServer(selecionado) end end)
	botaoLargar.MouseButton1Click:Connect(function() if selecionado > 0 then evLargar:FireServer(selecionado) end end)

	-- receitas
	local rolaCraft = rolagem(abaCraft, ALT - 36 - 72, #Receitas.LISTA * 60)
	for k, r in Receitas.LISTA do
		local f = TemaUI.quadro(rolaCraft, "cartao", 0, (k - 1) * 60, LINHA, 58)
		local ic = bloco(f, 8, 13, 32, 32, rgb(0, 0, 0))
		ic.BackgroundTransparency = 1
		desenharIcone(ic, r.resultado, r.icone)
		local nome = ajustar(texto(f, 14, TEXTO, { Position = UDim2.fromOffset(48, 4), Size = UDim2.fromOffset(LINHA - 124, 16), TextWrapped = false }), 9)
		nome.Text = TemaUI.maiusculas(r.nome) .. (if r.qtd > 1 then ` x{r.qtd}` else "")
		local lugar = texto(f, 11, APAGADO, { Position = UDim2.fromOffset(48, 21), Size = UDim2.fromOffset(LINHA - 124, 13), TextWrapped = false })
		local chips: { TextLabel } = {}
		for n, ing in r.ingredientes do
			local x = 48 + (n - 1) * 60
			local mini = bloco(f, x, 37, 16, 16, rgb(0, 0, 0))
			mini.BackgroundTransparency = 1
			desenharIcone(mini, ing.id)
			chips[n] = texto(f, 12, TEXTO, { Position = UDim2.fromOffset(x + 19, 38), Size = UDim2.fromOffset(40, 14) })
		end
		local fazer = TemaUI.botao(f, "FAZER", COR.ok, { Size = UDim2.fromOffset(68, 44), Position = UDim2.fromOffset(LINHA - 74, 7) }) :: TextButton
		fazer.MouseButton1Click:Connect(function() evCraftar:FireServer(r.id) end)
		table.insert(linhasCraft, { receita = r, local_ = lugar, chips = chips, fazer = fazer })
	end
	local barra = TemaUI.quadro(abaCraft, "trilho", 16, ALT - 40, LARG - 32, 24)
	local dentro = bloco(barra, 2, 2, LARG - 36, 20, COR.buraco)
	dentro.BackgroundTransparency = 1
	barraCheia = bloco(dentro, 0, 0, 0, 20, COR.ok)
	barraTxt = TemaUI.texto(barra, 13, COR.papel, { Size = UDim2.fromScale(1, 1), TextXAlignment = centro, ZIndex = 2 })
	barraTxt.Text = "ESCOLHA UMA RECEITA"

	listaAvisos = Instance.new("Frame")
	listaAvisos.BackgroundTransparency = 1
	listaAvisos.AnchorPoint = Vector2.new(0.5, 1)
	listaAvisos.Position = UDim2.new(0.5, 0, 1, if TemaUI.celular() then -68 else -110)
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
			TemaUI.pular(painel, 0.92, 0.22)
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
	jogador:GetAttributeChangedSignal("Bolsos"):Connect(atualizarBolsos)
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
	atualizarBolsos()
end

return Inventario
