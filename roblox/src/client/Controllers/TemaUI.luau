--!strict
-- Tema da interface "caderno de madeira": moldura de madeira com cantoneiras douradas, folha de pergaminho por dentro,
-- botões e letras em pixels. As peças vêm da folha única de FolhaUI (1 pixel do desenho = 2 da tela); aqui ficam a
-- paleta, as fontes e as peças que as telas montam (painel, etiqueta, botão, aba, espaço de item, barra, textos).
-- Sem a folha (EditableImage desligada) tudo continua igual em cor lisa. Não tem init/start.
-- Texto SOBRE O PAINEL é escuro (COR.texto / COR.apagado, funções escrito e tituloPapel); texto solto SOBRE O JOGO é
-- claro com contorno (COR.papel, funções texto e titulo).
local TweenService = game:GetService("TweenService")
local FolhaUI = require(script.Parent.FolhaUI)

local TemaUI = {}
local hex = Color3.fromHex

TemaUI.COR = {
	nanquim = hex("3b2219"), texto = hex("4a2a1b"), apagado = hex("7d5636"), papel = hex("fff3d2"), -- contorno e textos
	painel = hex("f4e1b6"), painelClaro = hex("e6cb95"), cartao = hex("fbeecb"), buraco = hex("6d4024"), madeira = hex("96592d"),
	-- botões: a cor do fundo escolhe a peça mais parecida da folha
	alerta = hex("f2b840"), ok = hex("8fb84c"), poeira = hex("e9cc94"), vermelho = hex("d9553f"), desligado = hex("bfae90"),
	-- destaques que dá para ler no pergaminho
	ferrugem = hex("b4502c"), okTexto = hex("4f7a2b"), azulTexto = hex("2a6a9c"),
	-- faixas dos tipos de item
	aco = hex("5b6876"), concreto = hex("857e72"), oliva = hex("5c6339"),
	-- status
	vida = hex("e0483e"), fome = hex("e8883a"), sede = hex("4f9ad6"), folego = hex("f2c040"),
	infec = hex("8cbf46"), temp = hex("94bb5a"), molhado = hex("6fb0dc"), sangue = hex("7a2418"),
}
local COR = TemaUI.COR

TemaUI.FONTE = FolhaUI.FONTE -- textos compridos: arredondada, grossa e com todos os acentos, combina com os pixels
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
	s.LineJoinMode = Enum.LineJoinMode.Miter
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

function TemaUI.bloco(pai: Instance, x: number, y: number, w: number, h: number, cor: Color3): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = cor
	f.Parent = pai
	return f
end

local function rotulo(pai: Instance, tam: number, cor: Color3, props: { [string]: any }?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = TemaUI.FONTE
	t.TextSize = tam
	t.TextColor3 = cor
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextWrapped = true
	t.RichText = false
	for k, v in (props or {}) :: { [string]: any } do (t :: any)[k] = v end
	t.Parent = pai
	return t
end

-- texto comprido em fonte normal, sobre o pergaminho
function TemaUI.escrito(pai: Instance, tam: number, cor: Color3?, props: { [string]: any }?): TextLabel
	return rotulo(pai, tam, cor or COR.texto, props)
end

-- texto comprido em fonte normal, com contorno, solto sobre o jogo
function TemaUI.texto(pai: Instance, tam: number, cor: Color3?, props: { [string]: any }?): TextLabel
	local t = rotulo(pai, tam, cor or COR.papel, props)
	local s = Instance.new("UIStroke")
	s.Color = COR.nanquim
	s.Thickness = if tam >= 20 then 2.5 elseif tam >= 13 then 2 else 1.5
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = t
	return t
end

-- letra em pixels: 2 pixels da tela por pixel do desenho até o tamanho 25, 3 até 39, 4 daí para cima
local function pixels(tam: number): number return if tam < 26 then 2 elseif tam < 40 then 3 else 4 end

-- título, número ou aviso curto em pixels com contorno, solto sobre o jogo
function TemaUI.titulo(pai: Instance, tam: number, cor: Color3?, props: { [string]: any }?): TextLabel
	local t = rotulo(pai, tam, cor or COR.papel, props)
	FolhaUI.letras(t, pixels(tam), true)
	return t
end

-- título em pixels sem contorno, sobre o pergaminho
function TemaUI.tituloPapel(pai: Instance, tam: number, cor: Color3?, props: { [string]: any }?): TextLabel
	local t = rotulo(pai, tam, cor or COR.texto, props)
	FolhaUI.letras(t, pixels(tam))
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

-- painel: moldura de madeira e folha de pergaminho (12 pixels de moldura de cada lado)
function TemaUI.painel(pai: Instance?, props: { [string]: any }?): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	FolhaUI.vestir(f, "painel")
	for k, v in (props or {}) :: { [string]: any } do (f :: any)[k] = v end
	if pai then f.Parent = pai end
	return f
end

-- quadro de dentro do painel ("cartao", "cartaoSel", "fundo", "chapa", "tecla", "trilho", "tinta"...)
function TemaUI.quadro(pai: Instance, peca: string, x: number, y: number, w: number, h: number, cor: Color3?): Frame
	local f = TemaUI.bloco(pai, x, y, w, h, COR.painel)
	FolhaUI.vestir(f, peca, cor)
	return f
end
TemaUI.vestir = FolhaUI.vestir
TemaUI.icone = FolhaUI.icone
TemaUI.letreiro = FolhaUI.letreiro
-- ícone "gasto" (bala já atirada): quase transparente; no plano B some
function TemaUI.apagar(i: GuiObject, gasto: boolean)
	if i:IsA("ImageLabel") then i.ImageTransparency = if gasto then 0.8 else 0 else i.Visible = not gasto end
end

-- pisca a peça de `g` numa cor e volta ao normal (levou dano)
function TemaUI.piscar(g: GuiObject, cor: Color3, dur: number)
	local p = g:FindFirstChild("Pele") :: ImageLabel?
	if p then
		p.ImageColor3 = cor
		TweenService:Create(p, TweenInfo.new(dur), { ImageColor3 = Color3.new(1, 1, 1) }):Play()
	else
		local antes = FolhaUI.liso("chapa")
		g.BackgroundColor3 = cor
		TweenService:Create(g, TweenInfo.new(dur), { BackgroundColor3 = antes }):Play()
	end
end

-- maiúsculas com acento (string.upper só mexe em a-z)
local ACENTOS = { ["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í", ["ó"] = "Ó", ["ô"] = "Ô", ["õ"] = "Õ", ["ú"] = "Ú", ["ç"] = "Ç" }
function TemaUI.maiusculas(txt: string): string
	return (string.gsub(string.upper(txt), utf8.charpattern, ACENTOS))
end

-- largura na tela de um texto em pixels
function TemaUI.largura(txt: string): number return FolhaUI.largura(txt) * FolhaUI.PX end

-- etiqueta vermelha com o título do painel. A largura acompanha o texto
function TemaUI.etiqueta(pai: Instance, txt: string, tam: number?, props: { [string]: any }?): TextLabel
	local t = rotulo(pai, tam or 18, COR.papel, props)
	t.Text = txt
	t.TextWrapped = false
	t.TextXAlignment = Enum.TextXAlignment.Center
	FolhaUI.vestir(t, "etiqueta")
	local function medir() t.Size = UDim2.fromOffset(FolhaUI.largura(t.Text) * 2 + 24, 30) end
	medir()
	FolhaUI.letras(t, 2, false, 1)
	t:GetPropertyChangedSignal("Text"):Connect(medir)
	return t
end

-- dá um "pulo" num GuiObject (UIScale): item selecionado, aviso que aparece. O Roblox só usa um UIScale por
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

local function variante(cor: Color3): string
	local melhor, md = "papel", math.huge
	for nome, c in FolhaUI.BOTOES do
		local b = hex(c[2])
		local d = (b.R - cor.R) ^ 2 + (b.G - cor.G) ^ 2 + (b.B - cor.B) ^ 2
		if d < md then melhor, md = nome, d end
	end
	return melhor
end

-- botão em pixels. BackgroundColor3 continua mandando na cor (a peça mais parecida) e já acerta a cor do texto.
-- Atributo "Icone" (nome em FolhaUI) põe um ícone antes do texto. Afunda ao apertar.
function TemaUI.botao(pai: Instance?, txt: string, cor: Color3?, props: { [string]: any }?, letraNormal: boolean?): TextButton
	local b = Instance.new("TextButton")
	b.Text = txt
	b.BackgroundColor3 = cor or COR.poeira
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.TextWrapped = true
	for k, v in (props or {}) :: { [string]: any } do (b :: any)[k] = v end
	local apertado, pintando = false, false
	local function pintar()
		if pintando then return end
		pintando = true
		local v = variante(b.BackgroundColor3)
		b.TextColor3 = if v == "verm" then COR.papel elseif v == "off" then hex("7c6c54") else COR.texto
		FolhaUI.vestir(b, "bt_" .. v .. (if apertado then "_a" else ""))
		pintando = false
	end
	local function apertar(liga: boolean)
		if apertado == liga then return end
		apertado = liga
		if FolhaUI.pronta() then pintar() end
		b:SetAttribute("Apertado", liga)
	end
	pintar()
	FolhaUI.letras(b, 2, false, -1, letraNormal)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(pintar)
	b.MouseButton1Down:Connect(function() apertar(true) end)
	b.MouseButton1Up:Connect(function() apertar(false) end)
	b.MouseLeave:Connect(function() apertar(false) end)
	if pai then b.Parent = pai end
	return b
end

-- botão vermelho de fechar (44 pixels: alvo de toque)
function TemaUI.fechar(pai: Instance, props: { [string]: any }?): TextButton
	local b = TemaUI.botao(pai, "", COR.vermelho, { Size = UDim2.fromOffset(44, 44) })
	b.Name = "Fechar"
	b:SetAttribute("Icone", "fechar")
	for k, v in (props or {}) :: { [string]: any } do (b :: any)[k] = v end
	return b
end

-- pinta um botão como ligado/desligado (abas, opções do menu)
function TemaUI.ligar(b: TextButton, ligado: boolean, corLigado: Color3?)
	b.BackgroundColor3 = if ligado then (corLigado or COR.alerta) else COR.poeira
end

-- aba de caderno, só com ícone; encosta em cima do painel (ou do lado esquerdo). O nome da aba fica em .Name
function TemaUI.aba(pai: Instance, nome: string, icone: string, props: { [string]: any }?): TextButton
	local b = Instance.new("TextButton")
	b.Name = nome
	b.Text = ""
	b.AutoButtonColor = false
	b.BorderSizePixel = 0
	for k, v in (props or {}) :: { [string]: any } do (b :: any)[k] = v end
	FolhaUI.icone(b, icone, UDim2.fromScale(0.5, 0.5)).ZIndex = 2
	b.Parent = pai
	return b
end
function TemaUI.ligarAba(b: TextButton, ligada: boolean, deitada: boolean?)
	FolhaUI.vestir(b, (if ligada then "abaSim" else "abaNao") .. (if deitada then "L" else ""))
end

-- espaço de item. marcar: "" normal, "Sel" escolhido, "Tranca" fechado
function TemaUI.espaco(pai: Instance, x: number, y: number, tam: number): TextButton
	local q = Instance.new("TextButton")
	q.Text = ""
	q.AutoButtonColor = false
	q.BorderSizePixel = 0
	q.Position = UDim2.fromOffset(x, y)
	q.Size = UDim2.fromOffset(tam, tam)
	FolhaUI.vestir(q, "espaco")
	q.Parent = pai
	return q
end
function TemaUI.marcar(q: GuiObject, modo: string) FolhaUI.vestir(q, "espaco" .. modo) end

-- desenha o ícone de um item (lista de blocos na grade 16x16) dentro de `f`
function TemaUI.desenharItem(f: Frame, lista: any)
	for _, c in f:GetChildren() do c:Destroy() end
	local k = f.Size.X.Offset / 16
	for _, q in lista or {} do
		local x0, y0 = math.round(q[1] * k), math.round(q[2] * k)
		TemaUI.bloco(f, x0, y0, math.max(1, math.round((q[1] + q[3]) * k) - x0), math.max(1, math.round((q[2] + q[4]) * k) - y0), q[5])
	end
end

export type Barra = {
	caixa: Frame,
	fundo: Frame,
	cheia: Frame,
	rastro: Frame,
	texto: TextLabel,
	icone: GuiObject,
	definir: (frac: number) -> (),
	critico: (liga: boolean) -> (),
}

-- barra de status: calha de madeira, enchimento com luz em cima e sombra embaixo, rastro claro que desce atrasado
-- (mostra quanto acabou de perder) e o ícone numa caixinha à esquerda. `largura` é a caixa toda; `alt` padrão 24.
function TemaUI.barra(pai: Instance, x: number, y: number, largura: number, nome: string, cor: Color3, icone: string, alt: number?): Barra
	local h = alt or 24
	local caixa = TemaUI.bloco(pai, x, y, largura, h, COR.buraco)
	caixa.BackgroundTransparency = 1
	TemaUI.quadro(caixa, "trilho", 12, 4, largura - 12, h - 8).Name = "Calha"
	local fundo = TemaUI.bloco(caixa, 26, 6, largura - 28, h - 12, COR.buraco)
	fundo.ClipsDescendants = true
	local rastro = TemaUI.bloco(fundo, 0, 0, 0, 0, COR.papel)
	rastro.Size = UDim2.fromScale(1, 1)
	rastro.BackgroundTransparency = 0.25
	local cheia = TemaUI.bloco(fundo, 0, 0, 0, 0, cor)
	cheia.Size = UDim2.fromScale(1, 1)
	local luz = TemaUI.bloco(cheia, 0, 0, 0, 0, Color3.new(1, 1, 1))
	luz.Size = UDim2.new(1, 0, 0, 2)
	luz.BackgroundTransparency = 0.5
	local sombra = TemaUI.bloco(cheia, 0, 0, 0, 0, COR.nanquim)
	sombra.AnchorPoint = Vector2.new(0, 1)
	sombra.Position = UDim2.fromScale(0, 1)
	sombra.Size = UDim2.new(1, 0, 0, 2)
	sombra.BackgroundTransparency = 0.65
	local t = TemaUI.texto(caixa, 13, COR.papel, {
		Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -28, 1, 0), Text = nome, TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = false, ZIndex = 3,
	})
	local sel = TemaUI.quadro(caixa, "selo", 0, (h - 24) // 2, 26, 24)
	sel.ZIndex = 2
	local desenho = FolhaUI.icone(sel, icone, UDim2.fromScale(0.5, 0.5))
	local pulso = Instance.new("UIScale")
	pulso.Parent = sel
	local ultimo = -1
	local bate: Tween? = nil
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
			if liga == (bate ~= nil) then return end
			if bate then bate:Cancel() end
			bate = nil
			pulso.Scale = 1
			FolhaUI.vestir(sel, if liga then "seloCrit" else "selo")
			if liga then -- a caixinha fica com borda vermelha e bate como coração
				local tw = TweenService:Create(pulso, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.16 })
				tw:Play()
				bate = tw
			end
		end,
	}
	return b
end

-- aviso grande que entra "estourando" (UIScale). Reto por padrão: letra de pixels torta fica serrilhada
function TemaUI.estourar(t: TextLabel, giro: number?)
	t.Rotation = giro or 0
	TemaUI.mostrarTexto(t)
	TemaUI.pular(t, 0.4, 0.4)
end

local function telaDe(): Vector2
	local cam = workspace.CurrentCamera
	return if cam then cam.ViewportSize else Vector2.new(1280, 720)
end

-- tela baixa de celular deitado: as telas usam a arrumação própria dela (tudo no tamanho 1)
function TemaUI.celular(): boolean return telaDe().Y < 500 end

-- escala da tela, em meios (1, 1,5, 2) para o pixel do desenho cair em pixel inteiro. Só janela pequena de PC foge disso.
function TemaUI.fatorTela(): number
	local v = telaDe()
	if TemaUI.celular() then return 1 end
	local f = math.min(v.X / 1280, v.Y / 720)
	if f >= 1 then return math.min(math.floor(f * 2) / 2, 2) end
	return if v.X >= 1000 and v.Y >= 600 then 1 else math.max(f, 0.6)
end

-- Põe um UIScale em `g` (o Roblox escala em volta do AnchorPoint) e chama `aoMudar(escala)` quando a tela muda.
-- `caber` (tamanho do painel; 0 = não conta aquele eixo): encolhe só o necessário para caber na tela.
function TemaUI.escalar(g: GuiObject, aoMudar: ((number) -> ())?, caber: Vector2?): UIScale
	local esc = Instance.new("UIScale")
	esc.Name = "EscalaTela"
	esc.Parent = g
	local function aplicar()
		local s = TemaUI.fatorTela()
		if caber then
			local v = telaDe()
			local cabe = math.min(if caber.X > 0 then v.X * 0.96 / caber.X else math.huge, if caber.Y > 0 then v.Y * 0.94 / caber.Y else math.huge)
			if cabe < s then s = if cabe >= 1 then math.floor(cabe * 2) / 2 else math.max(cabe, 0.45) end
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
-- maior escala em que cabem larg x alt. De 1 para cima anda em meios (1, 1,5, 2). aoMudar(escala, W, H): W e H
-- são o tamanho do gui já dividido pela escala, para esticar uma tela cheia.
function TemaUI.escalarDentro(g: GuiObject, gui: ScreenGui, larg: number, alt: number, aoMudar: ((number, number, number) -> ())?)
	local esc = Instance.new("UIScale")
	esc.Name = "EscalaTela"
	esc.Parent = g
	local function aplicar()
		local v = gui.AbsoluteSize
		if v.X < 1 or v.Y < 1 then return end
		local cabe = math.min(v.X / larg, v.Y / alt)
		local s = if cabe >= 1 then math.min(math.floor(cabe * 2) / 2, math.max(TemaUI.fatorTela(), 1)) else math.max(cabe, 0.3)
		esc.Scale = s
		esc:SetAttribute("Base", s)
		if aoMudar then aoMudar(s, v.X / s, v.Y / s) end
	end
	aplicar()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(aplicar)
end

return TemaUI
