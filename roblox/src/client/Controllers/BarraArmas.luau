--!strict
-- Barra de troca rápida (como nos jogos de tiro): 1 arma grande, 2 pistola, 3 faca/machado, 4 granada (de novo: a próxima
-- do mesmo número), Q a última arma, X mãos livres, 5 o kit médico. Controle: LB/RB passam as armas, seta para a direita
-- usa o kit. Cada espaço mostra as balas na arma / de reserva (bolsos + mochila). No celular é só tocar no espaço.
-- Fica no lugar da barra de ferramentas do Roblox. Só pede: a cura quem decide é o servidor (Inventario/Vida).
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local TrocaArma = require(Shared:WaitForChild("TrocaArma") :: ModuleScript) :: any
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local evUsar = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("UsarItem") :: RemoteEvent
local CameraOmbro = require(script.Parent:WaitForChild("CameraOmbro") :: ModuleScript) :: any
local COR = TemaUI.COR

local BarraArmas = {}
local jogador = Players.LocalPlayer
local CURAS = { "kit", "bandagem", "remedio" } -- o botão usa a primeira que ele tiver
local PARADO = { "Curando", "Comendo", "Bebendo" } -- com as mãos ocupadas não troca

type Celula = { quadro: TextButton, icone: GuiObject?, desenho: string, txt: TextLabel, tecla: Frame?, teclaTxt: TextLabel?, tipo: string }
local gui: ScreenGui
local caixa: Frame
local celulas: { Celula } = {}
local passo, lado = 58, 56 -- distância entre os espaços e o tamanho de cada um
local armas: { [string]: Tool } = {}
local lista: { string } = {}
local naMao: string? = nil
local anterior: string? = nil -- Q volta para ela
local ultimaDo: { [number]: string } = {}
local guardada: Tool?, guardadaEm = nil, -9 -- a arma que o servidor guardou para ele se curar/comer
local voltar: Tool? = nil
local pendente = false

local function humanoide(): (Humanoid?, Model?)
	local char = jogador.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return if hum and hum.Health > 0 then hum else nil, char
end

local function ocupado(char: Model, hum: Humanoid): boolean
	for _, a in PARADO do if char:GetAttribute(a) ~= nil then return true end end
	return hum.SeatPart ~= nil and hum.SeatPart.Name == "Atirador" -- as duas mãos na metralhadora
end

-- quanto ele tem de um item: bolsos + inventário
local function quanto(id: string): number
	local n = 0
	for _, atr in { "Bolsos", "Inventario" } do
		local ok, l = pcall(function() return HttpService:JSONDecode(jogador:GetAttribute(atr) :: string? or "[]") end)
		if ok and typeof(l) == "table" then
			for _, e in l :: { any } do if e.id == id then n += e.qtd end end
		end
	end
	return n
end
local function cura(): (string?, number)
	for _, id in CURAS do
		local n = quanto(id)
		if n > 0 then return id, n end
	end
	return nil, 0
end

local function sacar(tipo: string?)
	local hum, char = humanoide()
	if not hum or not char or ocupado(char, hum) then return end
	local atual = naMao and armas[naMao]
	if atual and atual:GetAttribute("Presa") then -- não tem onde guardar: não dá para trocar (o aviso já está na tela)
		for _, c in celulas do if c.tipo == naMao then TemaUI.piscar(c.quadro, COR.vermelho, 0.35) end end
		return
	end
	if not tipo then
		hum:UnequipTools()
	elseif armas[tipo] and tipo ~= naMao then
		hum:EquipTool(armas[tipo])
	end
end

local function usarCura()
	local hum, char = humanoide()
	if not hum or not char or ocupado(char, hum) then return end
	evUsar:FireServer((cura()) or "kit") -- sem nada: o servidor avisa
end

-- celular: a barra tem um espaço por arma grande e um só para as pistolas e um para faca/machado
local function visiveis(): { string }
	if not TemaUI.celular() then return lista end
	local r: { string } = {}
	for g = 1, 4 do
		local escolhida: string? = nil
		for _, t in lista do
			if TrocaArma.GRUPO[t] ~= g then continue end
			if g == 1 then table.insert(r, t)
			elseif t == naMao or (not escolhida or (escolhida ~= naMao and t == ultimaDo[g])) then escolhida = t end
		end
		if escolhida then table.insert(r, escolhida) end
	end
	return r
end

local function tocou(c: Celula)
	if c.tipo == "cura" then
		usarCura()
	elseif c.tipo ~= naMao then
		sacar(c.tipo)
	else -- tocou na que já está na mão: a próxima que divide o espaço; se não tem outra, guarda
		local g = TrocaArma.GRUPO[c.tipo]
		sacar(if g ~= 1 and TemaUI.celular() then TrocaArma.proxima(lista, naMao, g, nil) else nil)
	end
end

local function novaCelula(): Celula
	local i = #celulas
	local q = TemaUI.espaco(caixa, i * passo, 0, lado) :: TextButton
	local cel = lado < 50
	local txt = TemaUI.texto(q, if cel then 12 else 14, COR.papel, { Position = UDim2.new(0, 1, 1, if cel then -16 else -19), Size = UDim2.new(1, -2, 0, 14), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, ZIndex = 3 }) :: TextLabel
	local lim = Instance.new("UITextSizeConstraint")
	lim.MaxTextSize, lim.MinTextSize = txt.TextSize, 8
	lim.Parent = txt
	txt.TextScaled = true
	local c: Celula = { quadro = q, desenho = "", txt = txt, tipo = "" }
	if UserInputService.KeyboardEnabled and not cel then
		local t = TemaUI.quadro(q, "tecla", -2, -8, 18, 20)
		t.ZIndex = 4
		c.tecla = t
		c.teclaTxt = TemaUI.tituloPapel(t, 12, nil, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5 })
	end
	q.MouseButton1Click:Connect(function() tocou(c) end)
	table.insert(celulas, c)
	return c
end

local function pintar(c: Celula, tipo: string, icone: string, txt: string, tecla: string, modo: string, falta: boolean)
	c.tipo = tipo
	if c.desenho ~= icone then
		c.desenho = icone
		if c.icone then c.icone:Destroy() end
		c.icone = TemaUI.icone(c.quadro, icone, UDim2.new(0.5, 0, 0.5, if lado < 50 then -6 else -5)) :: GuiObject
	end
	if c.icone then TemaUI.apagar(c.icone, falta) end
	c.txt.Text = txt
	c.txt.TextColor3 = if falta then Color3.fromRGB(255, 170, 140) else COR.papel
	if c.teclaTxt then c.teclaTxt.Text = tecla end
	TemaUI.marcar(c.quadro, modo)
	c.quadro.Visible = true
end

local function desenhar()
	pendente = false
	local hum = humanoide()
	caixa.Visible = hum ~= nil and not hum.Sit and not (TemaUI.celular() and CameraOmbro.telaAberta())
	local ver = visiveis()
	local n = 0
	for _, tipo in ver do
		n += 1
		local t = armas[tipo]
		local mun = t:GetAttribute("Municao") :: number? or 0
		local cal = Config.MUNICAO[tipo]
		local res = if cal then quanto(cal) else 0
		local txt = if t:GetAttribute("Melee") then "" elseif cal then `{mun}/{res}` else `x{mun}`
		pintar(celulas[n] or novaCelula(), tipo, "a_" .. tipo, txt, tostring(TrocaArma.GRUPO[tipo]), if tipo == naMao then "Sel" else "", txt ~= "" and mun + res <= 0)
	end
	local id, qtd = cura()
	n += 1
	pintar(celulas[n] or novaCelula(), "cura", "c_" .. (id or "kit"), `x{qtd}`, "5", "", id == nil)
	local vao = if n <= 1 then 0 elseif lado < 50 then 8 else 12 -- o kit fica separado: menos toque errado
	for i, c in celulas do c.quadro.Position = UDim2.fromOffset((i - 1) * passo + (if i == n then vao else 0), 0) end
	for i = n + 1, #celulas do celulas[i].quadro.Visible = false end
	caixa.Size = UDim2.fromOffset(n * passo - (passo - lado) + vao, lado)
end
local function atualizar() -- várias mudanças no mesmo instante: desenha uma vez só
	if pendente then return end
	pendente = true
	task.defer(desenhar)
end

local ligadas: { [Tool]: boolean } = {}
-- vê de novo tudo o que ele carrega (mão, mochila de ferramentas do Roblox e as que a arma presa deixou de lado)
local function conferir()
	table.clear(armas)
	local antes = naMao
	naMao = nil
	for _, lugar in { jogador.Character, jogador:FindFirstChildOfClass("Backpack"), jogador:FindFirstChild("ArmasGuardadas") } :: { Instance? } do
		if not lugar then continue end
		for _, t in lugar:GetChildren() do
			if not t:IsA("Tool") then continue end
			local tipo = t:GetAttribute("Tipo") :: string?
			if not tipo or not TrocaArma.GRUPO[tipo] then continue end
			armas[tipo] = t
			if lugar == jogador.Character then naMao = tipo end
			if not ligadas[t] then
				ligadas[t] = true
				t.AttributeChanged:Connect(atualizar)
				t.Unequipped:Connect(function() guardada, guardadaEm = t, os.clock() end)
				t.Destroying:Connect(function() ligadas[t] = nil end)
			end
		end
	end
	if naMao and naMao ~= antes then
		ultimaDo[TrocaArma.GRUPO[naMao]] = naMao
	end
	if antes and antes ~= naMao then anterior = antes end
	lista = TrocaArma.lista(armas)
	atualizar()
end

local function acao(nome: string, f: () -> (), ...: Enum.KeyCode)
	ContextActionService:BindAction(nome, function(_, estado)
		if estado == Enum.UserInputState.Begin then f() end
		return Enum.ContextActionResult.Sink
	end, false, ...)
end
local function passar(dir: number) -- controle: a de antes / a de depois na barra
	if #lista == 0 then return end
	local i = if naMao then table.find(lista, naMao) or 0 else 0
	sacar(lista[if i == 0 then 1 else (i - 1 + dir) % #lista + 1])
end

local function observarPasta(p: Instance?)
	if not p then return end
	local adiado = function() task.defer(conferir) end -- a troca tira uma e põe outra: olha depois das duas
	p.ChildAdded:Connect(adiado)
	p.ChildRemoved:Connect(adiado)
end

local function aoNascer(char: Model)
	anterior, voltar, guardada = nil, nil, nil
	observarPasta(char)
	observarPasta(jogador:WaitForChild("Backpack", 10))
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if hum then
		hum:GetPropertyChangedSignal("Sit"):Connect(atualizar)
		hum.Died:Connect(atualizar)
	end
	for _, a in PARADO do
		char:GetAttributeChangedSignal(a):Connect(function()
			if char:GetAttribute(a) ~= nil then
				voltar = if guardada and os.clock() - guardadaEm < 1 then guardada else nil
			elseif voltar then -- terminou: a arma volta sozinha para a mão
				local t = voltar
				voltar = nil
				local h = humanoide()
				if h and not ocupado(char, h) and not naMao and t.Parent == jogador:FindFirstChildOfClass("Backpack") then h:EquipTool(t) end
			end
		end)
	end
	conferir()
end

function BarraArmas.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "BarraArmas"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	if TemaUI.celular() then passo, lado = 46, 44 end
	caixa = Instance.new("Frame")
	caixa.Name = "Barra"
	caixa.BackgroundTransparency = 1
	caixa.AnchorPoint = Vector2.new(0.5, 1)
	caixa.Visible = false
	caixa.Parent = gui
	TemaUI.escalar(caixa, function(e: number)
		local cel = TemaUI.celular() -- encosta nos botões de combate, que ficam à direita
		caixa.AnchorPoint = Vector2.new(if cel then 1 else 0.5, 1)
		caixa.Position = if cel then UDim2.new(1, -254, 1, -22) else UDim2.new(0.5, 0, 1, -12 * e)
	end)
	gui.Parent = jogador:WaitForChild("PlayerGui")
	task.spawn(function() -- a barra do Roblox usaria os mesmos números (no começo o jogo ainda pode recusar o pedido)
		for _ = 1, 20 do
			if pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end) then break end
			task.wait(0.5)
		end
	end)
	for g, tecla in { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four } do
		acao("TrocarArma" .. g, function()
			local t = TrocaArma.proxima(lista, naMao, g, ultimaDo[g])
			if t then sacar(t) end
		end, tecla)
	end
	acao("UltimaArma", function() if anterior and armas[anterior] then sacar(anterior) end end, Enum.KeyCode.Q)
	acao("MaosLivres", function() sacar(nil) end, Enum.KeyCode.X)
	acao("KitRapido", usarCura, Enum.KeyCode.Five, Enum.KeyCode.DPadRight)
	acao("ArmaAntes", function() passar(-1) end, Enum.KeyCode.ButtonL1)
	acao("ArmaDepois", function() passar(1) end, Enum.KeyCode.ButtonR1)
	for _, atr in { "Inventario", "Bolsos" } do jogador:GetAttributeChangedSignal(atr):Connect(atualizar) end
	local function pasta(f: Instance)
		if f.Name ~= "ArmasGuardadas" then return end
		observarPasta(f)
		conferir()
	end
	jogador.ChildAdded:Connect(pasta)
	for _, f in jogador:GetChildren() do pasta(f) end
	task.spawn(function() -- abriu ou fechou o inventário no celular: a barra sai da frente e volta
		local antes = false
		while TemaUI.celular() do
			local aberta = CameraOmbro.telaAberta()
			if aberta ~= antes then
				antes = aberta
				atualizar()
			end
			task.wait(0.15)
		end
	end)
	jogador.CharacterAdded:Connect(aoNascer)
	if jogador.Character then aoNascer(jogador.Character) end
end

return BarraArmas
