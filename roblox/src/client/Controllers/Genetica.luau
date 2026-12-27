--!strict
-- Tela da GENÉTICA: os genes do sobrevivente (bônus) e o sorteio de novos. Abre pela tela de entrada, pelo menu do
-- personagem ou com N. Aqui só se pede e se desenha: quem sorteia, cobra e guarda é o servidor (Systems/Genetica).
--   Cada cartão gira como caça-níquel enquanto a resposta não chega e para um de cada vez; a faixa de cima fica na cor
--   da raridade. TRAVAR mantém o gene (cada trava custa 1 rolagem a mais). Trocar um gene épico ou lendário pede um
--   segundo toque.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Regra = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Genetica") :: ModuleScript) :: any
local evGenetica = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Genetica") :: RemoteEvent
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any
local COR = TemaUI.COR

local Genetica = {}
local jogador = Players.LocalPlayer

local LARG, ALT, LADO = 696, 368, 202 -- painel antes da escala (celular estreito: menos largo) e coluna da direita
local GIRO_MIN, GIRO_PASSO, ESPERA_MAX = 0.9, 0.4, 6 -- segundos: gira pelo menos, entre um cartão e outro, sem resposta

-- cor da faixa e do texto de cada raridade (o texto é mais escuro para ler no pergaminho)
local RAR = {
	comum = { "#c9a872", "#7d5636" }, incomum = { "#93b84e", "#4f7a2b" }, rara = { "#5aa2d6", "#2a6a9c" },
	epica = { "#b483d8", "#7a479f" }, lendaria = { "#f2b840", "#a8620f" },
} :: { [string]: { string } }

type Cartao = {
	quadro: Frame, faixa: Frame, dna: Frame, raridade: TextLabel, nome: TextLabel, efeito: TextLabel, trava: TextButton,
	bolas: { { a: Frame, b: Frame } }, girando: boolean,
}
local gui: ScreenGui
local painel: Frame? = nil
local fundo: Frame
local cartoes: { Cartao } = {}
local saldo: TextLabel
local recado: TextLabel
local rolar: TextButton
local fechar: TextButton

local estado = { genes = {} :: { string }, rolagens = 0, temporaria = false, pronto = false }
local travas: { boolean } = {}
local rolando = false
local confirmar = false -- já tocou uma vez com um gene bom sem trava
local pedidoN = 0 -- cada pedido tem um número: a resposta atrasada de um antigo não mexe na tela
local resposta: { genes: { string }?, rolagens: number?, erro: string? }? = nil
local ouvintes: { () -> () } = {}

function Genetica.aoAbrir(f: () -> ()) table.insert(ouvintes, f) end

local function hex(c: string): Color3 return Color3.fromHex(c) end

local function plural(n: number): string return if n == 1 then "ROLAGEM" else "ROLAGENS" end

local function pintar(c: Cartao, id: string)
	local g = Regra.POR_ID[id]
	if not g then
		TemaUI.vestir(c.faixa, "tinta", COR.painelClaro)
		c.raridade.Text, c.nome.Text, c.efeito.Text = "VAZIO", "?", "Role para descobrir"
		return
	end
	local r = Regra.raridade(g.raridade)
	local cor = hex(RAR[g.raridade][1])
	TemaUI.vestir(c.faixa, "tinta", cor)
	c.raridade.Text, c.nome.Text, c.efeito.Text = r.nome, g.nome, Regra.descricao(id)
	for _, p in c.bolas do p.a.BackgroundColor3 = cor end
end

local function quantasTravas(): number
	local n = 0
	for i = 1, Regra.GENES do
		if travas[i] then n += 1 end
	end
	return n
end

-- o melhor gene que esta rolagem trocaria, se for épico ou lendário
local function perderia(): string?
	local achou: string? = nil
	for i = 1, Regra.GENES do
		local g = Regra.POR_ID[estado.genes[i]]
		if g and not travas[i] then
			if g.raridade == "lendaria" then return "LENDÁRIO" end
			if g.raridade == "epica" then achou = "ÉPICO" end
		end
	end
	return achou
end

local function avisar(t: string, cor: Color3?)
	recado.Text = t
	recado.TextColor3 = cor or COR.apagado
end

local function atualizar()
	if not painel then return end
	saldo.Text = if estado.pronto then `{estado.rolagens} {plural(estado.rolagens)}` else "CARREGANDO..."
	local n = quantasTravas()
	local custo = Regra.custo(n)
	for i, c in cartoes do
		local tem = Regra.POR_ID[estado.genes[i]] ~= nil
		if not c.girando then pintar(c, estado.genes[i] or "") end
		c.trava.Visible = tem and not c.girando
		c.trava.Text = if travas[i] then "TRAVADO: FICA" else "TRAVAR"
		c.trava:SetAttribute("Icone", if travas[i] then "cad" else "cadA")
		TemaUI.ligar(c.trava, travas[i] == true)
		TemaUI.vestir(c.quadro, if travas[i] then "cartaoSel" else "cartao")
	end
	local pode = estado.pronto and not rolando and n < Regra.GENES and estado.rolagens >= custo
	rolar.Active = pode
	rolar.AutoButtonColor = pode
	rolar.BackgroundColor3 = if not pode then COR.desligado elseif confirmar then COR.vermelho else COR.alerta
	rolar.Text = if rolando then "ROLANDO..."
		elseif not estado.pronto then "CARREGANDO..."
		elseif n >= Regra.GENES then "DESTRAVE UM GENE"
		elseif estado.rolagens <= 0 then "SEM ROLAGENS"
		elseif estado.rolagens < custo then `PRECISA DE {custo} ROLAGENS`
		elseif confirmar then `PERDE O {perderia() or ""}! TOQUE DE NOVO`
		else `ROLAR (GASTA {custo})`
end

local function recadoPadrao()
	if estado.temporaria then
		avisar("SEUS GENES SALVOS NÃO CARREGARAM: ESTES VALEM SÓ NESTA PARTIDA", COR.ferrugem)
	elseif quantasTravas() > 0 then
		avisar("O gene travado fica. Cada trava gasta 1 rolagem a mais.")
	else
		avisar("Rolar troca todos os genes sem trava.")
	end
end

local function lerAtributo()
	local json = jogador:GetAttribute("Genetica")
	if typeof(json) ~= "string" then return end
	local ok, t = pcall(HttpService.JSONDecode, HttpService, json)
	if not ok or typeof(t) ~= "table" then return end
	estado.temporaria = t.temporaria == true
	estado.pronto = true
	if rolando then return end -- não estraga a surpresa: o sorteio mostra no fim
	estado.genes, estado.rolagens = t.genes, t.rolagens
	if painel then
		recadoPadrao()
		atualizar()
	end
end

local function pedir()
	if rolando or not estado.pronto or estado.rolagens < Regra.custo(quantasTravas()) or quantasTravas() >= Regra.GENES then return end
	if not confirmar and perderia() then
		confirmar = true
		atualizar()
		return
	end
	confirmar = false
	rolando = true
	resposta = nil
	pedidoN += 1
	local meu = pedidoN
	for i, c in cartoes do c.girando = not travas[i] end
	avisar("LENDO SEU DNA...", COR.texto)
	atualizar()
	evGenetica:FireServer("rolar", { travas[1] == true, travas[2] == true, travas[3] == true })
	task.spawn(function()
		local t0 = os.clock()
		while (not resposta and os.clock() - t0 < ESPERA_MAX) or os.clock() - t0 < GIRO_MIN do task.wait() end
		if meu ~= pedidoN then return end
		local r = resposta
		if not r or not r.genes then
			for _, c in cartoes do c.girando = false end
			rolando = false
			lerAtributo() -- o que vale é o que o servidor diz
			avisar(if r and r.erro then r.erro else "SEM RESPOSTA DO SERVIDOR: TENTE DE NOVO", COR.ferrugem)
			atualizar()
			return
		end
		estado.genes, estado.rolagens = r.genes, r.rolagens or 0
		local melhor = 1
		for i, c in cartoes do
			if not c.girando then continue end
			c.girando = false
			atualizar()
			TemaUI.pular(c.quadro, 0.85, 0.3)
			Audio.tocar("bipe_visor", nil)
			for k, x in Regra.RARIDADES do
				if x.id == Regra.POR_ID[estado.genes[i]].raridade then melhor = math.max(melhor, k) end
			end
			task.wait(GIRO_PASSO)
		end
		rolando = false
		lerAtributo()
		if melhor >= 3 then avisar(`SAIU RARIDADE {Regra.RARIDADES[melhor].nome}!`, hex(RAR[Regra.RARIDADES[melhor].id][2])) end
		atualizar()
	end)
end

-- dupla hélice em blocos: duas fileiras de quadradinhos em ondas opostas
local function helice(pai: Frame): { { a: Frame, b: Frame } }
	local r = {}
	for i = 0, 11 do
		local par = { a = TemaUI.quadro(pai, "tinta", 0, 0, 8, 8, COR.poeira), b = TemaUI.quadro(pai, "tinta", 0, 0, 8, 8, COR.vermelho) }
		par.a.Name = tostring(i)
		table.insert(r, par)
	end
	return r
end

local function moverHelice(c: Cartao, fase: number)
	local passo = (c.dna.Size.X.Offset - 8) / 11
	for i, p in c.bolas do
		local x, s = math.round((i - 1) * passo / 2) * 2, math.round(math.sin(fase + i * 0.62) * 5) * 2 -- de 2 em 2: a grade dos pixels
		p.a.Position = UDim2.fromOffset(x, 10 + s)
		p.b.Position = UDim2.fromOffset(x, 10 - s)
		p.a.ZIndex = if math.cos(fase + i * 0.62) > 0 then 3 else 2
	end
end

local function criarCartao(pai: Instance, i: number): Cartao
	local q = TemaUI.quadro(pai, "cartao", 0, 0, 148, 236) :: Frame
	q.Name = "Gene" .. i
	q.AnchorPoint = Vector2.new(0.5, 0.5)
	local faixa = TemaUI.quadro(q, "tinta", 6, 6, 0, 24, COR.painelClaro) :: Frame
	faixa.Size = UDim2.new(1, -12, 0, 24)
	local rar = TemaUI.tituloPapel(faixa, 17, COR.nanquim, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center }) :: TextLabel
	local dna = TemaUI.bloco(q, 8, 33, 132, 28, COR.painel) :: Frame
	dna.BackgroundTransparency = 1
	local meio = { TextXAlignment = Enum.TextXAlignment.Center }
	local nome = TemaUI.tituloPapel(q, 20, COR.texto, meio) :: TextLabel
	local efeito = TemaUI.escrito(q, 13, COR.apagado, meio) :: TextLabel
	local trava = TemaUI.botao(q, "TRAVAR", COR.poeira, { TextWrapped = false }) :: TextButton
	local c: Cartao = { quadro = q, faixa = faixa, dna = dna, raridade = rar, nome = nome, efeito = efeito, trava = trava, bolas = helice(dna), girando = false }
	trava.Activated:Connect(function()
		if rolando then return end
		travas[i] = not travas[i]
		confirmar = false
		recadoPadrao()
		atualizar()
	end)
	return c
end

-- tamanho dos cartões conforme a largura do painel
local function arrumarCartoes(larg: number)
	local cw = (larg - 32 - LADO - 18) // 6 * 2
	for i, c in cartoes do
		c.quadro.Position = UDim2.fromOffset(16 + (i - 1) * (cw + 6) + cw // 2, 42 + 118)
		c.quadro.Size = UDim2.fromOffset(cw, 236)
		c.dna.Size = UDim2.fromOffset(cw - 16, 28)
		c.nome.Position, c.nome.Size = UDim2.fromOffset(6, 64), UDim2.fromOffset(cw - 12, 42)
		c.efeito.Position, c.efeito.Size = UDim2.fromOffset(6, 106), UDim2.fromOffset(cw - 12, 78)
		c.trava.Position, c.trava.Size = UDim2.fromOffset(6, 186), UDim2.fromOffset(cw - 12, 44)
		moverHelice(c, i)
	end
	local meio = 3 * cw + 12
	recado.Position, recado.Size = UDim2.fromOffset(16, 281), UDim2.fromOffset(meio, 18)
	rolar.Position, rolar.Size = UDim2.fromOffset(16 + (meio - 360) // 2, 302), UDim2.fromOffset(360, 48)
end

local function criar()
	gui = Instance.new("ScreenGui")
	gui.Name = "Genetica"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 62 -- por cima da tela de entrada
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	gui.IgnoreGuiInset = true -- no celular usa a altura toda; o título desvia dos botões do Roblox
	gui.Parent = jogador:WaitForChild("PlayerGui")
	fundo = Instance.new("Frame") -- escurece o que está atrás e segura os toques
	fundo.Name = "Fundo"
	fundo.BackgroundColor3 = hex("120c14")
	fundo.BackgroundTransparency = 0.32
	fundo.BorderSizePixel = 0
	fundo.Active = true
	fundo.Position, fundo.Size = UDim2.new(0, -200, 0, -200), UDim2.new(1, 400, 1, 400) -- cobre também a barra do topo
	fundo.Parent = gui
	local p = TemaUI.painel(nil, { Name = "Painel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(LARG, ALT) }) :: Frame
	p:SetAttribute("Tela", true) -- aberto: a câmera do ombro solta o cursor
	p.Parent = gui
	local etq = TemaUI.etiqueta(p, "GENÉTICA")
	saldo = TemaUI.tituloPapel(p, 18, COR.ferrugem, { Size = UDim2.fromOffset(260, 20), TextWrapped = false })
	saldo:SetAttribute("Icone", "dado")
	fechar = TemaUI.fechar(p, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, -4) })
	fechar.Activated:Connect(function() Genetica.alternar(false) end)
	for i = 1, Regra.GENES do cartoes[i] = criarCartao(p, i) end
	-- embaixo: recado e botão de rolar
	recado = TemaUI.escrito(p, 14, COR.apagado, { TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, TextScaled = true })
	local lim = Instance.new("UITextSizeConstraint")
	lim.MaxTextSize, lim.MinTextSize = 14, 9
	lim.Parent = recado
	rolar = TemaUI.botao(p, "ROLAR", COR.alerta)
	rolar:SetAttribute("Icone", "dado")
	rolar.Activated:Connect(pedir)
	-- à direita: as chances e como ganhar mais
	local lado = TemaUI.quadro(p, "fundo", 0, 42, LADO, 312) :: Frame
	lado.AnchorPoint, lado.Position = Vector2.new(1, 0), UDim2.new(1, -16, 0, 42)
	TemaUI.tituloPapel(lado, 17, nil, { Text = "CHANCES", Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 20) })
	for i, r in Regra.RARIDADES do
		local y = 32 + (i - 1) * 20
		TemaUI.quadro(lado, "tinta", 10, y + 3, 14, 14, hex(RAR[r.id][1]))
		TemaUI.tituloPapel(lado, 14, hex(RAR[r.id][2]), { Text = r.nome, Position = UDim2.fromOffset(30, y), Size = UDim2.fromOffset(110, 20), TextWrapped = false })
		TemaUI.tituloPapel(lado, 14, nil, { Text = `{r.chance}%`, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, y), Size = UDim2.fromOffset(50, 20), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
	end
	TemaUI.tituloPapel(lado, 17, nil, { Text = "GANHE ROLAGENS", Position = UDim2.fromOffset(10, 140), Size = UDim2.new(1, -20, 0, 20) })
	TemaUI.escrito(lado, 13, COR.apagado, {
		Text = `+{Regra.ROLAGENS_ONDA} por onda sobrevivida\n+{Regra.ROLAGENS_LIMPA} se a onda foi limpa\n\nOs bônus valem sempre, até depois de morrer. Bônus iguais somam até {Regra.EFEITOS.vida.teto}% (velocidade: {Regra.EFEITOS.velocidade.teto}%).`,
		Position = UDim2.fromOffset(10, 164), Size = UDim2.new(1, -16, 0, 142), TextYAlignment = Enum.TextYAlignment.Top,
	})
	local cel = TemaUI.celular()
	TemaUI.escalarDentro(p, gui, if cel then 640 else LARG + 16, if cel then ALT else ALT + 80, function(s: number, w: number)
		local c = TemaUI.celular()
		local larg = if c then math.min(LARG, (w - 8) // 2 * 2) else LARG
		p.Size = UDim2.fromOffset(larg, ALT)
		-- celular: encostado à direita, com a etiqueta depois dos botões do Roblox (que ficam por cima do canto)
		p.AnchorPoint = Vector2.new(if c then 1 else 0.5, 0.5)
		p.Position = if c then UDim2.new(1, -4, 0.5, 0) else UDim2.fromScale(0.5, 0.5)
		local ex = if c then math.max(18, (GuiService.TopbarInset.Min.X + 8) / s - (w - larg - 4)) else 18
		etq.Position = UDim2.fromOffset(ex, if c then 6 else -12)
		saldo.Position = UDim2.fromOffset(ex + etq.Size.X.Offset + 14, 14)
		arrumarCartoes(larg)
	end)
	painel = p
end

function Genetica.estaAberta(): boolean return painel ~= nil and gui.Enabled end

function Genetica.alternar(v: boolean?)
	if not painel then return end
	local abrir = if v == nil then not gui.Enabled else v
	if abrir == gui.Enabled then return end
	gui.Enabled = abrir
	confirmar = false
	if abrir then
		for _, f in ouvintes do f() end
		if not rolando then recadoPadrao() end
		atualizar()
		TemaUI.pular(painel, 0.92, 0.22)
		if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then GuiService.SelectedObject = rolar end
		ContextActionService:BindActionAtPriority("FecharGenetica", function(_, e)
			if e == Enum.UserInputState.Begin then Genetica.alternar(false) end
			return Enum.ContextActionResult.Sink
		end, false, 5001, Enum.KeyCode.ButtonB)
	else
		ContextActionService:UnbindAction("FecharGenetica")
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
	end
end

function Genetica.start()
	criar()
	jogador:GetAttributeChangedSignal("Genetica"):Connect(lerAtributo)
	lerAtributo()
	evGenetica.OnClientEvent:Connect(function(tipo, a, b)
		if not rolando then return end
		if tipo == "resultado" then resposta = { genes = a, rolagens = b } else resposta = { erro = tostring(a) } end
	end)
	ContextActionService:BindAction("AbrirGenetica", function(_, e)
		if e == Enum.UserInputState.Begin then Genetica.alternar() end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.N)
	-- os cartões girando: troca o nome depressa e a hélice corre; parados, a hélice gira devagar
	local troca, fase = 0, 0
	RunService.RenderStepped:Connect(function(dt)
		if not gui.Enabled then return end
		fase += dt
		troca += dt
		local muda = troca > 0.07
		if muda then troca = 0 end
		for i, c in cartoes do
			moverHelice(c, i + fase * (if c.girando then 14 else 1.2))
			if c.girando and muda then
				pintar(c, Regra.LISTA[math.random(1, #Regra.LISTA)].id)
				c.raridade.Text, c.efeito.Text = "???", ""
			end
		end
	end)
end

return Genetica
