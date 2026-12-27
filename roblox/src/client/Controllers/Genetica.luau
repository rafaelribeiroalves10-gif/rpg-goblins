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

local LARG, ALT = 860, 404 -- tamanho do painel antes da escala
local GIRO_MIN, GIRO_PASSO, ESPERA_MAX = 0.9, 0.4, 6 -- segundos: gira pelo menos, entre um cartão e outro, sem resposta

type Cartao = {
	quadro: Frame, faixa: Frame, raridade: TextLabel, nome: TextLabel, efeito: TextLabel, trava: TextButton,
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
		c.faixa.BackgroundColor3 = COR.painelClaro
		c.raridade.Text, c.nome.Text, c.efeito.Text = "VAZIO", "?", "Role para descobrir"
		c.raridade.TextColor3 = COR.papel
		return
	end
	local r = Regra.raridade(g.raridade)
	c.faixa.BackgroundColor3 = hex(r.cor)
	c.raridade.Text, c.nome.Text, c.efeito.Text = r.nome, g.nome, Regra.descricao(id)
	c.raridade.TextColor3 = COR.nanquim
	for _, p in c.bolas do p.a.BackgroundColor3 = hex(r.cor) end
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
		TemaUI.ligar(c.trava, travas[i] == true, COR.alerta)
		local s = c.quadro:FindFirstChildOfClass("UIStroke")
		if s then s.Color = if travas[i] then COR.alerta else COR.nanquim end
	end
	local pode = estado.pronto and not rolando and n < Regra.GENES and estado.rolagens >= custo
	rolar.Active = pode
	rolar.AutoButtonColor = pode
	TemaUI.ligar(rolar, pode, if confirmar then COR.vida else COR.alerta)
	rolar.Text = if rolando then "ROLANDO..."
		elseif not estado.pronto then "CARREGANDO..."
		elseif n >= Regra.GENES then "DESTRAVE UM GENE"
		elseif estado.rolagens <= 0 then "SEM ROLAGENS"
		elseif estado.rolagens < custo then `PRECISA DE {custo} ROLAGENS`
		elseif confirmar then `PERDE O {perderia() or ""}! TOQUE DE NOVO`
		else `ROLAR  (GASTA {custo})`
end

local function recadoPadrao()
	if estado.temporaria then
		avisar("SEUS GENES SALVOS NÃO CARREGARAM: ESTES VALEM SÓ NESTA PARTIDA", COR.fome)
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
	avisar("LENDO SEU DNA...", COR.papel)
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
			avisar(if r and r.erro then r.erro else "SEM RESPOSTA DO SERVIDOR: TENTE DE NOVO", COR.fome)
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
		if melhor >= 3 then avisar(`SAIU RARIDADE {Regra.RARIDADES[melhor].nome}!`, hex(Regra.RARIDADES[melhor].cor)) end
		atualizar()
	end)
end

-- dupla hélice em blocos: duas fileiras de bolinhas em ondas opostas
local function helice(pai: Frame): { { a: Frame, b: Frame } }
	local r = {}
	for i = 0, 11 do
		local par = { a = TemaUI.bloco(pai, 0, 0, 8, 8, COR.poeira), b = TemaUI.bloco(pai, 0, 0, 8, 8, COR.ferrugem) }
		for _, f in { par.a, par.b } do
			TemaUI.cantos(f, 4)
			f.AnchorPoint = Vector2.new(0.5, 0.5)
		end
		par.a.Name = tostring(i)
		table.insert(r, par)
	end
	return r
end

local function moverHelice(c: Cartao, fase: number)
	for i, p in c.bolas do
		local x, s = 10 + (i - 1) * 14.5, math.sin(fase + i * 0.62)
		p.a.Position = UDim2.fromOffset(x, 18 + s * 12)
		p.b.Position = UDim2.fromOffset(x, 18 - s * 12)
		p.a.ZIndex = if math.cos(fase + i * 0.62) > 0 then 3 else 2
	end
end

local function criarCartao(pai: Instance, i: number): Cartao
	local q = TemaUI.painel(pai, { Name = "Gene" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(16 + 100 + (i - 1) * 210, 174), Size = UDim2.fromOffset(200, 236), BackgroundColor3 = COR.fuligem }) :: Frame
	local faixa = TemaUI.bloco(q, 8, 8, 184, 26, COR.painelClaro) :: Frame
	TemaUI.cantos(faixa, 4)
	TemaUI.contorno(faixa, 2)
	local rar = TemaUI.titulo(faixa, 17, COR.nanquim, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center }) :: TextLabel
	local s = rar:FindFirstChildOfClass("UIStroke")
	if s then s:Destroy() end -- nanquim sobre a cor da raridade: sem contorno
	local dna = Instance.new("Frame")
	dna.BackgroundTransparency = 1
	dna.Position, dna.Size = UDim2.fromOffset(10, 40), UDim2.fromOffset(180, 36)
	dna.Parent = q
	local nome = TemaUI.titulo(q, 20, COR.papel, { Position = UDim2.fromOffset(8, 78), Size = UDim2.fromOffset(184, 44), TextXAlignment = Enum.TextXAlignment.Center }) :: TextLabel
	local efeito = TemaUI.texto(q, 15, COR.poeira, { Position = UDim2.fromOffset(8, 122), Size = UDim2.fromOffset(184, 62), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center }) :: TextLabel
	local trava = TemaUI.botao(q, "TRAVAR", COR.painelClaro, { Position = UDim2.fromOffset(12, 188), Size = UDim2.fromOffset(176, 40), TextSize = 17 }) :: TextButton
	local c: Cartao = { quadro = q, faixa = faixa, raridade = rar, nome = nome, efeito = efeito, trava = trava, bolas = helice(dna), girando = false }
	moverHelice(c, i)
	trava.Activated:Connect(function()
		if rolando then return end
		travas[i] = not travas[i]
		confirmar = false
		recadoPadrao()
		atualizar()
	end)
	return c
end

local function criar()
	gui = Instance.new("ScreenGui")
	gui.Name = "Genetica"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 62 -- por cima da tela de entrada
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	gui.Parent = jogador:WaitForChild("PlayerGui")
	fundo = Instance.new("Frame") -- escurece o que está atrás e segura os toques
	fundo.Name = "Fundo"
	fundo.BackgroundColor3 = COR.buraco
	fundo.BackgroundTransparency = 0.35
	fundo.BorderSizePixel = 0
	fundo.Active = true
	fundo.Position, fundo.Size = UDim2.new(0, -200, 0, -200), UDim2.new(1, 400, 1, 400) -- cobre também a barra do topo
	fundo.Parent = gui
	local p = TemaUI.painel(nil, { Name = "Painel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(LARG, ALT) }) :: Frame
	p:SetAttribute("Tela", true) -- aberto: a câmera do ombro solta o cursor
	p.Parent = gui
	TemaUI.escalarDentro(p, gui, LARG + 16, ALT + 12)
	TemaUI.fita(p, 250, -5, 60)
	TemaUI.etiqueta(p, "GENÉTICA", 24, { Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(0, 34) }).Rotation = -1.5
	saldo = TemaUI.titulo(p, 22, COR.alerta, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(636, 14), Size = UDim2.fromOffset(300, 28), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
	fechar = TemaUI.botao(p, "X", COR.vermelho, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(44, 36), TextSize = 20, TextColor3 = COR.papel })
	fechar.Activated:Connect(function() Genetica.alternar(false) end)
	for i = 1, Regra.GENES do cartoes[i] = criarCartao(p, i) end
	-- embaixo: recado e botão de rolar
	recado = TemaUI.texto(p, 15, COR.apagado, { Position = UDim2.fromOffset(16, 298), Size = UDim2.fromOffset(620, 22), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	rolar = TemaUI.botao(p, "ROLAR", COR.alerta, { Position = UDim2.fromOffset(106, 328), Size = UDim2.fromOffset(440, 58), TextSize = 24 })
	rolar.Activated:Connect(pedir)
	-- à direita: as chances e como ganhar mais
	local lado = TemaUI.bloco(p, 650, 56, 196, 336, COR.buraco) :: Frame
	TemaUI.cantos(lado, 6)
	TemaUI.contorno(lado, 2)
	TemaUI.titulo(lado, 17, COR.papel, { Text = "CHANCES", Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 20) })
	for i, r in Regra.RARIDADES do
		local y = 34 + (i - 1) * 26
		local cor = TemaUI.bloco(lado, 12, y + 3, 14, 14, hex(r.cor))
		TemaUI.cantos(cor, 3)
		TemaUI.texto(lado, 14, hex(r.cor), { Text = r.nome, Position = UDim2.fromOffset(34, y), Size = UDim2.fromOffset(100, 20), TextWrapped = false })
		TemaUI.titulo(lado, 16, COR.papel, { Text = `{r.chance}%`, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, y), Size = UDim2.fromOffset(60, 20), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
	end
	TemaUI.titulo(lado, 17, COR.papel, { Text = "GANHE ROLAGENS", Position = UDim2.fromOffset(12, 174), Size = UDim2.new(1, -24, 0, 20) })
	TemaUI.texto(lado, 13, COR.poeira, {
		Text = `+{Regra.ROLAGENS_ONDA} por onda sobrevivida\n+{Regra.ROLAGENS_LIMPA} se a onda foi limpa\n\nOs bônus valem sempre, até depois de morrer. Bônus iguais somam até {Regra.EFEITOS.vida.teto}% (velocidade: {Regra.EFEITOS.velocidade.teto}%).`,
		Position = UDim2.fromOffset(12, 198), Size = UDim2.new(1, -24, 0, 130), TextYAlignment = Enum.TextYAlignment.Top,
	})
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
