--!strict
-- Tema da interface "quadrinho pós-apocalíptico": a paleta de 12 cores de texturas/quadrinho (traço no nanquim,
-- nunca preto puro), fontes, e as peças que os HUDs montam (painel de metal gasto, etiqueta de papel, botão com
-- contorno grosso, barra que desce suave com rastro, ícone em blocos, aviso que "estoura" na tela).
-- Não tem init/start: os controllers dão require nele. Sem imagens: tudo é Frame/TextLabel com UIStroke,
-- UICorner e UIGradient. Escala para celular: TemaUI.escalar (UIScale pelo tamanho da tela).
local TweenService = game:GetService("TweenService")

local TemaUI = {}
local hex = Color3.fromHex

-- paleta de identidade (texturas/quadrinho/CORES.md) + as cores de cada status, puxadas para ela
TemaUI.COR = {
	nanquim = hex("1c1714"), fuligem = hex("3b3531"), aco = hex("5b6876"), concreto = hex("857e72"),
	oliva = hex("5c6339"), madeira = hex("7c5636"), ferrugemEscura = hex("6a2f1d"), ferrugem = hex("b4502c"),
	vermelho = hex("a1302a"), alerta = hex("d8a23c"), poeira = hex("c4b394"), papel = hex("e8dfc8"),
	-- derivadas (fundo de painel, buraco de barra, texto apagado)
	painel = hex("2a2420"), painelClaro = hex("4a413a"), buraco = hex("171310"), apagado = hex("9a8d76"),
	-- status
	vida = hex("c8402f"), fome = hex("d9822f"), sede = hex("4f8fc4"), folego = hex("d8a23c"),
	infec = hex("7fae3e"), temp = hex("8fb46a"), molhado = hex("5f93c9"), ok = hex("8fa556"),
}
local COR = TemaUI.COR

TemaUI.FONTE = Enum.Font.FredokaOne -- texto corrido: arredondada e legível no celular
TemaUI.FONTE_TITULO = Enum.Font.LuckiestGuy -- títulos, números e avisos: letra de quadrinho
TemaUI.FONTE_CODIGO = Enum.Font.Code

-- cor de cada tipo de item (faixinha no canto do espaço do inventário)
function TemaUI.corItem(d: any): Color3
	if not d then return COR.concreto end
	if d.calibre then return COR.alerta end
	if d.encaixe then return COR.aco end
	if d.roupa then return COR.madeira end
	if d.fome or d.sede then return COR.oliva end
	if d.usavel then return COR.vermelho end
	return COR.concreto
end

function TemaUI.contorno(g: GuiObject, espessura: number?, cor: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = cor or COR.nanquim
	s.Thickness = espessura or 3
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = g
	return s
end

function TemaUI.cantos(g: GuiObject, raio: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, raio or 6)
	c.Parent = g
	return c
end

-- sombreado de cima para baixo (volume de desenho animado: claro em cima, escuro embaixo)
function TemaUI.volume(g: GuiObject, forca: number?)
	local k = forca or 0.25
	local gr = Instance.new("UIGradient")
	gr.Rotation = 90
	gr.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.55, Color3.new(1 - k * 0.4, 1 - k * 0.4, 1 - k * 0.4)),
		ColorSequenceKeypoint.new(1, Color3.new(1 - k, 1 - k, 1 - k)),
	})
	gr.Parent = g
end

function TemaUI.bloco(pai: Instance, x: number, y: number, w: number, h: number, cor: Color3): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = cor
	f.Parent = pai
	return f
end

-- texto com contorno de nanquim (UIStroke no texto, como balão de HQ)
function TemaUI.texto(pai: Instance, tam: number, cor: Color3?, props: { [string]: any }?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = TemaUI.FONTE
	t.TextSize = tam
	t.TextColor3 = cor or COR.papel
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextWrapped = true
	t.RichText = false
	local s = Instance.new("UIStroke")
	s.Color = COR.nanquim
	s.Thickness = if tam >= 20 then 2.5 elseif tam >= 13 then 1.5 else 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = t
	for k, v in (props or {}) :: { [string]: any } do (t :: any)[k] = v end
	t.Parent = pai
	return t
end

function TemaUI.titulo(pai: Instance, tam: number, cor: Color3?, props: { [string]: any }?): TextLabel
	local t = TemaUI.texto(pai, tam, cor, props)
	t.Font = TemaUI.FONTE_TITULO
	return t
end

-- some com o texto e o contorno juntos (o UIStroke não segue a TextTransparency)
function TemaUI.sumir(t: TextLabel, dur: number, atraso: number?)
	local info = TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, atraso or 0)
	TweenService:Create(t, info, { TextTransparency = 1 }):Play()
	local s = t:FindFirstChildOfClass("UIStroke")
	if s then TweenService:Create(s, info, { Transparency = 1 }):Play() end
end

function TemaUI.mostrarTexto(t: TextLabel)
	t.TextTransparency = 0
	local s = t:FindFirstChildOfClass("UIStroke")
	if s then s.Transparency = 0 end
end

-- rebites nos quatro cantos (chapa de metal aparafusada)
function TemaUI.rebites(f: GuiObject, recuo: number?)
	local r = recuo or 5
	for _, a in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		local p = Instance.new("Frame")
		p.Name = "Rebite"
		p.AnchorPoint = a
		p.Position = UDim2.new(a.X, if a.X == 0 then r else -r, a.Y, if a.Y == 0 then r else -r)
		p.Size = UDim2.fromOffset(5, 5)
		p.BackgroundColor3 = COR.concreto
		p.BorderSizePixel = 0
		TemaUI.cantos(p, 3)
		TemaUI.contorno(p, 1, COR.nanquim)
		p.Parent = f
	end
end

-- pedaço de fita adesiva amarela por cima (canto de cima)
function TemaUI.fita(f: GuiObject, x: number, giro: number?, larg: number?)
	local t = Instance.new("Frame")
	t.Name = "Fita"
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.new(0, x, 0, 0)
	t.Size = UDim2.fromOffset(larg or 46, 13)
	t.Rotation = giro or -8
	t.BackgroundColor3 = COR.alerta
	t.BackgroundTransparency = 0.18
	t.BorderSizePixel = 0
	t.ZIndex = 5
	TemaUI.contorno(t, 1.5, COR.nanquim).Transparency = 0.3
	t.Parent = f
end

-- painel de metal gasto: fundo fuligem com volume, contorno grosso de nanquim, filete claro por dentro e rebites
function TemaUI.painel(pai: Instance?, props: { [string]: any }?): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = COR.painel
	f.BackgroundTransparency = 0.04
	f.BorderSizePixel = 0
	TemaUI.cantos(f, 8)
	TemaUI.contorno(f, 3)
	TemaUI.volume(f, 0.3)
	local filete = Instance.new("Frame")
	filete.Name = "Filete"
	filete.BackgroundTransparency = 1
	filete.Position = UDim2.fromOffset(3, 3)
	filete.Size = UDim2.new(1, -6, 1, -6)
	filete.ZIndex = 0
	TemaUI.cantos(filete, 6)
	TemaUI.contorno(filete, 1, COR.painelClaro)
	filete.Parent = f
	TemaUI.rebites(f, 7)
	for k, v in (props or {}) :: { [string]: any } do (f :: any)[k] = v end
	if pai then f.Parent = pai end
	return f
end

-- etiqueta de papel velho (título de painel, legenda de quadrinho), meio torta
function TemaUI.etiqueta(pai: Instance, txt: string, tam: number?, props: { [string]: any }?): TextLabel
	local t = TemaUI.titulo(pai, tam or 18, COR.nanquim, props)
	t.Text = txt
	t.BackgroundTransparency = 0
	t.BackgroundColor3 = COR.papel
	t.TextXAlignment = Enum.TextXAlignment.Center
	t.TextWrapped = false
	t.AutomaticSize = Enum.AutomaticSize.X
	local s = t:FindFirstChildOfClass("UIStroke")
	if s then s:Destroy() end
	TemaUI.contorno(t, 2.5)
	TemaUI.cantos(t, 3)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = t
	TemaUI.volume(t, 0.12)
	return t
end

-- dá um "pulo" num GuiObject (UIScale) — item selecionado, aviso que aparece. O Roblox só usa um UIScale por
-- objeto: se ele já tem o da escala de tela (TemaUI.escalar), o pulo é feito nele, voltando para a escala da tela.
function TemaUI.pular(g: GuiObject, de: number?, dur: number?)
	local tela = g:FindFirstChild("EscalaTela") :: UIScale?
	if tela then
		local base = tela:GetAttribute("Base") :: number? or TemaUI.fatorTela()
		tela.Scale = base * (de or 0.85)
		TweenService:Create(tela, TweenInfo.new(dur or 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
		return
	end
	local esc = g:FindFirstChild("Pulo") :: UIScale?
	if not esc then
		local novo = Instance.new("UIScale")
		novo.Name = "Pulo"
		novo.Parent = g
		esc = novo
	end
	local e = esc :: UIScale
	e.Scale = de or 0.85
	TweenService:Create(e, TweenInfo.new(dur or 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- botão de quadrinho: cor chapada com volume, contorno grosso, texto no nanquim; afunda ao apertar
function TemaUI.botao(pai: Instance?, txt: string, cor: Color3?, props: { [string]: any }?): TextButton
	local b = Instance.new("TextButton")
	b.Text = txt
	b.Font = TemaUI.FONTE_TITULO
	b.TextSize = 16
	b.TextColor3 = COR.nanquim
	b.BackgroundColor3 = cor or COR.poeira
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.TextWrapped = true
	TemaUI.cantos(b, 6)
	TemaUI.contorno(b, 2.5)
	TemaUI.volume(b, 0.28)
	local esc = Instance.new("UIScale")
	esc.Name = "Aperto"
	esc.Parent = b
	local function para(v: number) TweenService:Create(esc, TweenInfo.new(0.08), { Scale = v }):Play() end
	b.MouseButton1Down:Connect(function() para(0.93) end)
	b.MouseButton1Up:Connect(function() para(1) end)
	b.MouseLeave:Connect(function() para(1) end)
	for k, v in (props or {}) :: { [string]: any } do (b :: any)[k] = v end
	if pai then b.Parent = pai end
	return b
end

-- pinta um botão como ligado/desligado (abas, opções do menu)
function TemaUI.ligar(b: TextButton, ligado: boolean, corLigado: Color3?)
	b.BackgroundColor3 = if ligado then (corLigado or COR.ferrugem) else COR.painelClaro
	b.TextColor3 = if ligado then COR.nanquim else COR.papel
	local s = b:FindFirstChildOfClass("UIStroke")
	if s then s.Color = if ligado then COR.nanquim else COR.nanquim end
end

-- ícone redondo (selo) onde vai o desenho em blocos do status
function TemaUI.selo(pai: Instance, x: number, y: number, d: number, cor: Color3): Frame
	local f = TemaUI.bloco(pai, x, y, d, d, cor)
	TemaUI.cantos(f, math.floor(d / 2))
	TemaUI.contorno(f, 2.5)
	TemaUI.volume(f, 0.35)
	return f
end

export type Barra = {
	caixa: Frame,
	fundo: Frame,
	cheia: Frame,
	rastro: Frame,
	texto: TextLabel,
	icone: Frame,
	definir: (frac: number) -> (),
	critico: (liga: boolean) -> (),
}

-- barra de status: buraco escuro com contorno, enchimento com brilho em cima, rastro claro que desce atrasado
-- (mostra quanto acabou de perder) e um selo com o ícone em blocos à esquerda. `largura` é a caixa toda.
function TemaUI.barra(pai: Instance, x: number, y: number, largura: number, nome: string, cor: Color3, icone: ((Frame) -> ())?): Barra
	local caixa = Instance.new("Frame")
	caixa.BackgroundColor3 = COR.painel
	caixa.BackgroundTransparency = 0.12
	caixa.BorderSizePixel = 0
	caixa.Position = UDim2.fromOffset(x, y)
	caixa.Size = UDim2.fromOffset(largura, 30)
	TemaUI.cantos(caixa, 8)
	local borda = TemaUI.contorno(caixa, 2.5)
	TemaUI.volume(caixa, 0.3)
	caixa.Parent = pai
	local fundo = TemaUI.bloco(caixa, 30, 7, largura - 38, 16, COR.buraco)
	TemaUI.cantos(fundo, 5)
	TemaUI.contorno(fundo, 2)
	fundo.ClipsDescendants = true
	local rastro = TemaUI.bloco(fundo, 0, 0, 0, 16, COR.papel)
	rastro.Size = UDim2.fromScale(1, 1)
	rastro.BackgroundTransparency = 0.25
	TemaUI.cantos(rastro, 5)
	local cheia = TemaUI.bloco(fundo, 0, 0, 0, 16, cor)
	cheia.Size = UDim2.fromScale(1, 1)
	TemaUI.cantos(cheia, 5)
	TemaUI.volume(cheia, 0.35)
	local brilho = TemaUI.bloco(cheia, 4, 2, 0, 3, COR.papel)
	brilho.Size = UDim2.new(1, -8, 0, 3)
	brilho.BackgroundTransparency = 0.55
	TemaUI.cantos(brilho, 2)
	local t = TemaUI.texto(fundo, 13, COR.papel, {
		Size = UDim2.fromScale(1, 1), Text = nome, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false,
		TextScaled = true, ZIndex = 3,
	})
	local lim = Instance.new("UITextSizeConstraint")
	lim.MaxTextSize = 13
	lim.MinTextSize = 8
	lim.Parent = t
	-- selo redondo do ícone, saindo um pouco para fora da caixa (cara de HQ)
	local sel = TemaUI.selo(caixa, -6, -3, 36, COR.fuligem)
	sel.ZIndex = 2
	local desenho = Instance.new("Frame")
	desenho.BackgroundTransparency = 1
	desenho.Position = UDim2.fromOffset(3, 3)
	desenho.Size = UDim2.fromOffset(30, 30)
	desenho.ZIndex = 2
	desenho.Parent = sel
	if icone then icone(desenho) end
	local pulso = Instance.new("UIScale")
	pulso.Parent = sel
	local ultimo = -1
	local tweens: { Tween } = {}
	local b: Barra
	b = {
		caixa = caixa, fundo = fundo, cheia = cheia, rastro = rastro, texto = t, icone = desenho,
		definir = function(frac: number)
			frac = math.clamp(frac, 0, 1)
			if math.abs(frac - ultimo) < 0.002 then return end
			local caiu = frac < ultimo
			if ultimo < 0 then
				cheia.Size = UDim2.fromScale(frac, 1)
				rastro.Size = UDim2.fromScale(frac, 1)
			else
				TweenService:Create(cheia, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(frac, 1) }):Play()
				if caiu then -- rastro claro fica um instante e desce atrás
					TweenService:Create(rastro, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.35), { Size = UDim2.fromScale(frac, 1) }):Play()
				else
					rastro.Size = UDim2.fromScale(frac, 1)
				end
			end
			ultimo = frac
		end,
		critico = function(liga: boolean)
			if liga == (#tweens > 0) then return end
			for _, tw in tweens do tw:Cancel() end
			table.clear(tweens)
			borda.Color = COR.nanquim
			pulso.Scale = 1
			if liga then -- contorno pisca em vermelho e o selo bate como coração
				local info = TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
				table.insert(tweens, TweenService:Create(borda, info, { Color = COR.vermelho }))
				table.insert(tweens, TweenService:Create(pulso, info, { Scale = 1.14 }))
				for _, tw in tweens do tw:Play() end
			end
		end,
	}
	return b
end

-- aviso grande de quadrinho: letra de HQ com contorno grosso, entra "estourando" (UIScale) e meio torto
function TemaUI.estourar(t: TextLabel, giro: number?)
	t.Rotation = giro or (math.random() < 0.5 and -3 or 3)
	TemaUI.mostrarTexto(t)
	TemaUI.pular(t, 0.4, 0.4)
end

-- escala para a tela: 1 em 1280x720, menor no celular (até 0,6), um pouco maior em monitor grande.
function TemaUI.fatorTela(): number
	local cam = workspace.CurrentCamera
	local v = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	return math.clamp(math.min(v.X / 1280, v.Y / 720), 0.6, 1.25)
end

-- Põe um UIScale em `g` (o Roblox escala em volta do AnchorPoint) e chama `aoMudar(escala)` quando a tela muda.
-- `caber` (tamanho do painel; 0 = não conta aquele eixo): telas grandes como o inventário ficam do maior tamanho
-- que cabe na tela do celular (até 0,8 mesmo que o fator da tela seja menor), sem passar do fator no PC.
function TemaUI.escalar(g: GuiObject, aoMudar: ((number) -> ())?, caber: Vector2?): UIScale
	local esc = Instance.new("UIScale")
	esc.Name = "EscalaTela"
	esc.Parent = g
	local function aplicar()
		local s = TemaUI.fatorTela()
		if caber then
			local cam = workspace.CurrentCamera
			local v = if cam then cam.ViewportSize else Vector2.new(1280, 720)
			local cabe = math.min(if caber.X > 0 then v.X * 0.94 / caber.X else math.huge, if caber.Y > 0 then v.Y * 0.92 / caber.Y else math.huge)
			s = math.clamp(math.min(cabe, math.max(s, 0.8)), 0.45, 1.25)
		end
		esc.Scale = s
		esc:SetAttribute("Base", s)
		if aoMudar then aoMudar(s) end
	end
	aplicar()
	local ligada: RBXScriptConnection? = nil
	local function ligarCam()
		if ligada then ligada:Disconnect() end
		local cam = workspace.CurrentCamera
		if cam then ligada = cam:GetPropertyChangedSignal("ViewportSize"):Connect(aplicar) end
		aplicar()
	end
	ligarCam()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(ligarCam)
	return esc
end

-- Tela cheia ou painel grande que precisa CABER dentro de `gui` (já sem a barra do topo e o entalhe do celular):
-- maior escala em que cabem larg x alt. No PC fica em 1 (720p) e cresce no monitor grande. aoMudar(escala, W, H): W e H
-- são o tamanho do gui já dividido pela escala, para esticar uma tela cheia.
function TemaUI.escalarDentro(g: GuiObject, gui: ScreenGui, larg: number, alt: number, aoMudar: ((number, number, number) -> ())?)
	local esc = Instance.new("UIScale")
	esc.Name = "EscalaTela"
	esc.Parent = g
	local function aplicar()
		local v = gui.AbsoluteSize
		if v.X < 1 or v.Y < 1 then return end
		local s = math.clamp(math.min(v.X / larg, v.Y / alt), 0.3, math.max(1, v.Y / 620))
		esc.Scale = s
		esc:SetAttribute("Base", s)
		if aoMudar then aoMudar(s, v.X / s, v.Y / s) end
	end
	aplicar()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(aplicar)
end

return TemaUI
