--!strict
-- Controles das armas de quem joga: clique atira (manda só a mira), R recarrega, coice na câmera e HUD de munição
-- (cartuchos vermelhos na escopeta, balas douradas na pistola).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local evAtirar = Remotes:WaitForChild("Atirar") :: RemoteEvent
local evRecarregar = Remotes:WaitForChild("Recarregar") :: RemoteEvent
local evGolpear = Remotes:WaitForChild("Golpear") :: RemoteEvent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local GranadaModelo = require(Shared:WaitForChild("GranadaModelo") :: ModuleScript) :: any
local PorteModelo = require(Shared:WaitForChild("PorteModelo") :: ModuleScript) :: any
local Acessorios = require(Shared:WaitForChild("Acessorios") :: ModuleScript) :: any
local TweenService = game:GetService("TweenService")
local CameraOmbro = require(script.Parent:WaitForChild("CameraOmbro") :: ModuleScript) :: any -- mira pelo centro da tela em 3ª pessoa
local Locomocao = require(script.Parent:WaitForChild("Locomocao") :: ModuleScript) :: any -- molas do coice
local Luneta = require(script.Parent:WaitForChild("Luneta") :: ModuleScript) :: any -- zoom e retículo da sniper
local Travamento = require(script.Parent:WaitForChild("Travamento") :: ModuleScript) :: any -- visor da teleguiada
local evMirar = Remotes:WaitForChild("Mirar") :: RemoteEvent
local evLanterna = Remotes:WaitForChild("Lanterna") :: RemoteEvent
local FOV_NORMAL = 70
local mirando = false

-- botão direito: mira (aproxima pouco com a mira de ponto e bastante com a luneta)
local function mirar(liga: boolean, t: Tool?)
	mirando = liga
	CameraOmbro.mirando(liga)
	if t and t:GetAttribute("Tipo") == "sniper" or Luneta.dentro() or not liga then Luneta.mirar(liga) end
	if t and t:GetAttribute("Tipo") == "sniper" then
		evMirar:FireServer(liga)
		return -- o zoom é da Luneta
	end
	local tipo = t and t:GetAttribute("Tipo") :: string?
	local zoom: number? = if tipo then Config.MIRA_PROPRIA[tipo] else nil -- bazuca, teleguiada
	if t then evMirar:FireServer(liga) end -- os outros jogadores veem a arma subir ao rosto
	if tipo == "teleguiada" or not liga then Travamento.mirar(liga, t) end
	local camera = workspace.CurrentCamera
	local mira = t and t:GetAttribute("Acc_mira")
	local fov = if liga and zoom then zoom elseif liga and mira == "luneta" then 22 elseif liga and mira == "mira_ponto" then 52 else FOV_NORMAL
	TweenService:Create(camera, TweenInfo.new(0.18), { FieldOfView = fov }):Play()
end

local ControleArmas = {}
local jogador = Players.LocalPlayer
local mouse = jogador:GetMouse()
local TAG = "Arma"

local hud: ScreenGui
local caixa: Frame
local icones: { Frame } = {}
local estadoTxt: TextLabel
local presaTxt: TextLabel
local empunhada: Tool? = nil
local ligadas: { [Tool]: boolean } = {}
local ultimo = 0
local conexoesHud: { RBXScriptConnection } = {}
local segurando = false -- botão de atirar apertado (armas automáticas)
local equipadaEm = 0 -- para não atirar no meio do saque

-- mira da granada: arco de pontinhos até onde ela vai cair e um quadrado no chão (só quem joga vê)
local PONTOS_ARCO = 18
local pastaMira = Instance.new("Folder")
pastaMira.Name = "MiraGranada"
local pontosArco: { Part } = {}
local function pecaMira(tam: Vector3, cor: Color3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = cor
	p.Transparency = 0.35
	p.Size = tam
	p.Parent = pastaMira
	return p
end
for i = 1, PONTOS_ARCO do pontosArco[i] = pecaMira(Vector3.one * 0.16, Color3.fromRGB(255, 230, 150)) end
local alvoMira: { Part } = {}
for i = 1, 4 do alvoMira[i] = pecaMira(if i <= 2 then Vector3.new(2.4, 0.08, 0.2) else Vector3.new(0.2, 0.08, 2.4), Color3.fromRGB(220, 60, 40)) end

local function atualizarMira()
	local t = empunhada
	local char = jogador.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	local mostrar = t ~= nil and t:GetAttribute("Arremesso") == true and (t:GetAttribute("Municao") :: number? or 0) > 0
		and os.clock() - ultimo > Config.GRANADA_SOLTA and raiz ~= nil and raiz:IsA("BasePart")
	if not mostrar or not raiz or not raiz:IsA("BasePart") then
		pastaMira.Parent = nil
		return
	end
	local origem = (raiz.CFrame * CFrame.new(GranadaModelo.SOLTURA)).Position
	local g = workspace.Gravity
	local v, fim, tempo = GranadaModelo.arremesso(origem, CameraOmbro.mira(), g, Config.GRANADA_ALCANCE)
	for i, p in pontosArco do
		local k = tempo * i / (PONTOS_ARCO + 1)
		p.CFrame = CFrame.new(origem + v * k - Vector3.new(0, 0.5 * g * k * k, 0))
	end
	local cf = CFrame.new(fim + Vector3.new(0, 0.1, 0))
	alvoMira[1].CFrame = cf * CFrame.new(0, 0, -1.1); alvoMira[2].CFrame = cf * CFrame.new(0, 0, 1.1)
	alvoMira[3].CFrame = cf * CFrame.new(-1.1, 0, 0); alvoMira[4].CFrame = cf * CFrame.new(1.1, 0, 0)
	pastaMira.Parent = workspace
end

local function criarHud()
	hud = Instance.new("ScreenGui")
	hud.Name = "Municao"
	hud.ResetOnSpawn = false
	hud.Enabled = false
	caixa = Instance.new("Frame")
	caixa.AnchorPoint = Vector2.new(1, 1)
	caixa.Position = UDim2.new(1, -76, 1, -16)
	caixa.BackgroundColor3 = Color3.fromRGB(24, 21, 18)
	caixa.BackgroundTransparency = 0.2
	caixa.Parent = hud
	local borda = Instance.new("UIStroke")
	borda.Color = Color3.fromRGB(74, 63, 51)
	borda.Thickness = 2
	borda.Parent = caixa
	estadoTxt = Instance.new("TextLabel")
	estadoTxt.BackgroundTransparency = 1
	estadoTxt.Size = UDim2.new(1, -16, 0, 18)
	estadoTxt.Font = Enum.Font.Arcade
	estadoTxt.TextSize = 16
	estadoTxt.TextXAlignment = Enum.TextXAlignment.Left
	estadoTxt.TextColor3 = Color3.fromRGB(217, 199, 163)
	estadoTxt.Parent = caixa
	-- arma presa na mão (sem cinto/colete/mochila para prender)
	presaTxt = Instance.new("TextLabel")
	presaTxt.BackgroundTransparency = 1
	presaTxt.AnchorPoint = Vector2.new(1, 1)
	presaTxt.Position = UDim2.new(1, 0, 0, -6)
	presaTxt.Size = UDim2.fromOffset(420, 18)
	presaTxt.Font = Enum.Font.Arcade
	presaTxt.TextSize = 14
	presaTxt.TextXAlignment = Enum.TextXAlignment.Right
	presaTxt.TextColor3 = Color3.fromRGB(235, 120, 90)
	presaTxt.TextStrokeTransparency = 0.4
	presaTxt.Visible = false
	presaTxt.Parent = caixa
	hud.Parent = jogador:WaitForChild("PlayerGui")
end

-- refaz os ícones para a arma da mão (cada ícone: corpo + base, em blocos)
local balasPorIcone = 1 -- giratória: 150 balas em 30 ícones de 5
local function montarIcones(t: Tool)
	for _, i in icones do i:Destroy() end
	table.clear(icones)
	local pistola = t:GetAttribute("Tipo") ~= "escopeta" and t:GetAttribute("Tipo") ~= "dupla" -- pistola e revólver: balas douradas
	local granada = t:GetAttribute("Arremesso") == true
	local cap = (t:GetAttribute("Capacidade") :: number?) or 6
	balasPorIcone = if cap > 60 then 5 else 1
	cap = math.ceil(cap / balasPorIcone)
	local w, h, passo = if pistola then 8 else 14, if pistola then 22 else 30, if pistola then 12 else 20
	if cap > 15 then w, h, passo = 4, 20, 7 end -- fuzil: 30 balas finas
	if granada then w, h, passo = 18, 22, 26 end
	caixa.Size = UDim2.fromOffset(math.max(cap * passo + 12, 150), h + 34)
	estadoTxt.Position = UDim2.fromOffset(8, h + 12)
	for i = 1, cap do
		local c = Instance.new("Frame")
		c.BorderSizePixel = 0
		c.Size = UDim2.fromOffset(w, h)
		c.Position = UDim2.fromOffset(8 + (i - 1) * passo, 8)
		c.BackgroundColor3 = if granada then Color3.fromRGB(77, 90, 44) elseif pistola then Color3.fromRGB(214, 170, 60) else Color3.fromRGB(176, 40, 32)
		c.Parent = caixa
		local base = Instance.new("Frame")
		base.BorderSizePixel = 0
		base.Size = if granada then UDim2.new(0.5, 0, 0, 6) else UDim2.new(1, 0, 0, if pistola then 6 else 8)
		base.Position = if granada then UDim2.new(0.25, 0, 0, -6) elseif pistola then UDim2.new() else UDim2.new(0, 0, 1, -8) -- espoleta / ponta da bala em cima / base do cartucho embaixo
		base.BackgroundColor3 = if granada then Color3.fromRGB(111, 115, 120) elseif pistola then Color3.fromRGB(150, 110, 60) else Color3.fromRGB(201, 162, 58)
		base.Parent = c
		icones[i] = c
	end
end

-- munição de reserva (no inventário) do calibre da arma
local HttpService = game:GetService("HttpService")
local function calibreDe(t: Tool): string
	local id = Config.MUNICAO[t:GetAttribute("Tipo")]
	return if id then string.upper(Config.NOME_CALIBRE[id] or id) else ""
end
local function reserva(t: Tool): number
	local id = Config.MUNICAO[t:GetAttribute("Tipo")]
	if not id then return 0 end
	local ok, inv = pcall(function() return HttpService:JSONDecode(jogador:GetAttribute("Inventario") :: string? or "[]") end)
	local n = 0
	if ok and typeof(inv) == "table" then
		for _, e in inv :: { any } do
			if e.id == id then n += e.qtd end
		end
	end
	return n
end

local function atualizarHud()
	local t = empunhada
	if not t then return end
	if t:GetAttribute("Presa") then
		presaTxt.Text = `PRESA NA MÃO: ACHE {string.upper(PorteModelo.precisa(t:GetAttribute("Tipo") :: string))}`
		presaTxt.Visible = true
	else
		presaTxt.Visible = false
	end
	local mun = t:GetAttribute("Municao") :: number? or 0
	for i, c in icones do
		c.BackgroundTransparency = if (i - 1) * balasPorIcone < mun then 0 else 0.85
		local base = c:FindFirstChildOfClass("Frame")
		if base then base.BackgroundTransparency = c.BackgroundTransparency end
	end
	local pistola = t:GetAttribute("Tipo") == "pistola" or t:GetAttribute("Tipo") == "pistola40" or t:GetAttribute("Tipo") == "sucata"
	if t:GetAttribute("Arremesso") then
		estadoTxt.Text = if mun <= 0 then "SEM GRANADA - ESPERE" else `{mun}/{(t:GetAttribute("Capacidade") :: number?) or 0}  CLIQUE ARREMESSA`
		return
	end
	if t:GetAttribute("Melee") then
		estadoTxt.Text = if t:GetAttribute("Tipo") == "machado" then "CLIQUE GOLPEIA - COMBO DE 2" else "CLIQUE GOLPEIA - COMBO DE 3"
		return
	end
	local res = reserva(t)
	estadoTxt.Text = if t:GetAttribute("Recarregando") then (if pistola or t:GetAttribute("Tipo") == "fuzil" or t:GetAttribute("Tipo") == "ia2" or t:GetAttribute("Tipo") == "sniper" then "TROCANDO O PENTE" elseif t:GetAttribute("Tipo") == "revolver" then "RECARREGANDO O TAMBOR" elseif t:GetAttribute("Tipo") == "bazuca" then "COLOCANDO O FOGUETE" elseif t:GetAttribute("Tipo") == "teleguiada" then "TROCANDO O TUBO" elseif t:GetAttribute("Tipo") == "dupla" then "TROCANDO OS CARTUCHOS" elseif t:GetAttribute("Tipo") == "giratoria" then "TROCANDO A CAIXA DE MUNIÇÃO" else "RECARREGANDO")
		elseif mun == 0 and res == 0 then `SEM MUNIÇÃO {calibreDe(t)}`
		elseif mun == 0 then `VAZIA - R  (+{res})`
		else `{mun}/{(t:GetAttribute("Capacidade") :: number?) or 0}  +{res} {calibreDe(t)}`
end

-- coice na câmera: molas (levantar, desvio de lado e um tiquinho de rolar) cutucadas a cada tiro. Sobe rápido e
-- volta sozinho, sem tremer em volta (amortecimento alto = não enjoa); em rajada soma até CAMERA_COICE_MAX.
local molaP, molaY, molaR = Locomocao.mola(5, 0.8), Locomocao.mola(5, 0.8), Locomocao.mola(5, 0.8)
local function coice(forca: number)
	local lado = if math.random() < 0.5 then -1 else 1
	Locomocao.empurra(molaP, Config.CAMERA_COICE_PITCH * forca)
	Locomocao.empurra(molaY, Config.CAMERA_COICE_LADO * forca * lado * (0.5 + math.random() * 0.5))
	Locomocao.empurra(molaR, Config.CAMERA_COICE_LADO * 0.8 * forca * -lado)
end
local coiceAnt = Vector2.zero
local function camCoice(dt: number)
	Locomocao.passoMola(molaP, dt)
	Locomocao.passoMola(molaY, dt)
	Locomocao.passoMola(molaR, dt)
	if molaP.x == 0 and molaY.x == 0 and molaR.x == 0 and coiceAnt == Vector2.zero then return end
	local cam = workspace.CurrentCamera
	if cam.CameraType ~= Enum.CameraType.Custom then return end
	-- a câmera do Roblox parte da direção do quadro anterior: entra só a DIFERENÇA (senão cada quadro somaria o coice
	-- inteiro e a vista não voltaria); a inclinação (Z) não fica guardada, essa vai inteira
	local p, y = math.clamp(molaP.x, -0.03, Config.CAMERA_COICE_MAX), molaY.x
	cam.CFrame *= CFrame.Angles(p - coiceAnt.X, y - coiceAnt.Y, molaR.x)
	coiceAnt = Vector2.new(p, y)
end

-- giratória: desde quando o gatilho está apertado (canos embalando) e o último pedido, como o servidor conta
local giroDesde, giroPedido = -9, -9
local function tentarAtirar()
	local t = empunhada
	if not t then return end
	local agora = os.clock()
	if agora - equipadaEm < Config.SAQUE_TEMPO * 0.7 then return end -- ainda tirando do coldre/costas
	local char = jogador.Character
	local rolouEm = char and char:GetAttribute("Rolando") :: number?
	if rolouEm and workspace:GetServerTimeNow() - rolouEm < Config.ROLAR_MIRA then return end -- rolando: a mira volta no fim
	if agora - ultimo < ((t:GetAttribute("Cadencia") :: number?) or 0.9) then return end
	if t:GetAttribute("Melee") then -- faca: só pede o golpe, o servidor decide combo e acerto
		ultimo = agora
		evGolpear:FireServer()
		return
	end
	if t:GetAttribute("Arremesso") then -- granada: o servidor faz o arco para onde o mouse aponta
		if (t:GetAttribute("Municao") :: number? or 0) <= 0 then return end
		ultimo = agora
		evAtirar:FireServer(CameraOmbro.mira())
		return
	end
	if (t:GetAttribute("Municao") :: number? or 0) <= 0 then
		segurando = false
		evRecarregar:FireServer()
		return
	end
	if t:GetAttribute("Recarregando") and t:GetAttribute("Tipo") ~= "escopeta" then return end
	ultimo = agora
	Locomocao.tiroLocal = agora
	if t:GetAttribute("Tipo") == "teleguiada" then
		evAtirar:FireServer(CameraOmbro.mira(), Travamento.alvo())
		Travamento.tiro()
	else
		evAtirar:FireServer(CameraOmbro.mira())
	end
	if t:GetAttribute("Tipo") == "giratoria" then
		if agora - giroPedido > 0.3 then giroDesde = agora end
		giroPedido = agora
		if agora - giroDesde < Config.GIRATORIA_GIRO then return end -- só embalando: ainda não tem coice
	end
	if t:GetAttribute("Tipo") == "sniper" then Luneta.tiro() end
	local base = Config.COICE_CAMERA[t:GetAttribute("Tipo") :: string] or 1
	coice(base * Acessorios.efeitos(t).coice) -- empunhadura e silenciador seguram o coice
end

local function equipar(t: Tool)
	empunhada = t
	equipadaEm = os.clock()
	mouse.Icon = if t:GetAttribute("Melee") then "" else "rbxasset://textures/GunCursor.png"
	mouse.TargetFilter = if t:GetAttribute("Arremesso") then pastaMira else workspace:FindFirstChild("Motos")
	montarIcones(t)
	hud.Enabled = true
	table.insert(conexoesHud, t:GetAttributeChangedSignal("Municao"):Connect(atualizarHud))
	table.insert(conexoesHud, t:GetAttributeChangedSignal("Recarregando"):Connect(function()
		if t:GetAttribute("Recarregando") and mirando and (t:GetAttribute("Tipo") == "sniper" or Config.MIRA_PROPRIA[t:GetAttribute("Tipo")]) then mirar(false, t) end -- tira o olho da luneta
		atualizarHud()
	end))
	table.insert(conexoesHud, t:GetAttributeChangedSignal("Presa"):Connect(atualizarHud))
	table.insert(conexoesHud, jogador:GetAttributeChangedSignal("Inventario"):Connect(atualizarHud)) -- reserva de munição
	table.insert(conexoesHud, t:GetAttributeChangedSignal("Capacidade"):Connect(function() -- mochila muda o tanto de granadas
		montarIcones(t)
		atualizarHud()
	end))
	atualizarHud()
	ContextActionService:BindAction("RecarregarArma", function(_, estado)
		if estado == Enum.UserInputState.Begin then evRecarregar:FireServer() end
		return Enum.ContextActionResult.Sink
	end, true, Enum.KeyCode.R, Enum.KeyCode.ButtonX)
	ContextActionService:SetTitle("RecarregarArma", "R")
	ContextActionService:BindAction("MirarArma", function(_, estado)
		local sniper = t:GetAttribute("Tipo") == "sniper" or Config.MIRA_PROPRIA[t:GetAttribute("Tipo")] ~= nil -- mira sem acessório
		if not t:GetAttribute("Acc_mira") and not sniper then return Enum.ContextActionResult.Pass end
		if estado == Enum.UserInputState.Begin and sniper and t:GetAttribute("Recarregando") then return Enum.ContextActionResult.Sink end
		if estado == Enum.UserInputState.Begin then mirar(true, t) elseif estado == Enum.UserInputState.End then mirar(false, t) end
		return Enum.ContextActionResult.Sink
	end, t:GetAttribute("Tipo") == "sniper" or Config.MIRA_PROPRIA[t:GetAttribute("Tipo")] ~= nil, Enum.UserInputType.MouseButton2, Enum.KeyCode.ButtonL2) -- no celular a sniper ganha um botão
	ContextActionService:SetTitle("MirarArma", "MIRA")
	ContextActionService:BindAction("LanternaArma", function(_, estado)
		if estado == Enum.UserInputState.Begin and t:GetAttribute("Acc_lateral") == "lanterna" then evLanterna:FireServer() end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.L)
end

local function guardar()
	if empunhada and empunhada:GetAttribute("GirandoLocal") then empunhada:SetAttribute("GirandoLocal", false) end
	empunhada = nil
	segurando = false
	mouse.Icon = ""
	hud.Enabled = false
	for _, c in conexoesHud do c:Disconnect() end
	table.clear(conexoesHud)
	ContextActionService:UnbindAction("RecarregarArma")
	ContextActionService:UnbindAction("MirarArma")
	ContextActionService:UnbindAction("LanternaArma")
	if mirando then mirar(false, nil) end
end

local function ligar(t: Instance)
	if not t:IsA("Tool") or not CollectionService:HasTag(t, TAG) or ligadas[t] then return end
	ligadas[t] = true
	t.Equipped:Connect(function() equipar(t) end)
	t.Unequipped:Connect(function()
		guardar()
		-- sem onde prender: não dá para guardar, volta para a mão
		if t:GetAttribute("Presa") then
			task.defer(function()
				local char = jogador.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 and t:GetAttribute("Presa") and t.Parent ~= char then hum:EquipTool(t) end
			end)
		end
	end)
	t.Activated:Connect(function()
		segurando = true
		tentarAtirar()
	end)
	t.Deactivated:Connect(function() segurando = false end)
	t.Destroying:Connect(function()
		ligadas[t] = nil
		if empunhada == t then guardar() end
	end)
end

local function observar(pasta: Instance)
	for _, f in pasta:GetChildren() do ligar(f) end
	pasta.ChildAdded:Connect(ligar)
end

function ControleArmas.start()
	criarHud()
	-- automática: enquanto o botão estiver apertado, continua atirando na cadência da arma
	RunService.Heartbeat:Connect(function()
		local t = empunhada
		if segurando and t and t:GetAttribute("Automatica") then tentarAtirar() end
		if t and t:GetAttribute("Tipo") == "giratoria" then -- os canos de quem joga giram sem esperar a rede (só neste cliente)
			local gira = segurando and (t:GetAttribute("Municao") :: number? or 0) > 0 and t:GetAttribute("Recarregando") ~= true
			if (t:GetAttribute("GirandoLocal") == true) ~= gira then t:SetAttribute("GirandoLocal", gira) end
		end
	end)
	RunService.RenderStepped:Connect(atualizarMira)
	RunService:BindToRenderStep("CoiceArma", Enum.RenderPriority.Camera.Value + 1, camCoice)
	observar(jogador:WaitForChild("Backpack"))
	jogador.CharacterAdded:Connect(function(char)
		guardar()
		observar(char)
		observar(jogador:WaitForChild("Backpack"))
	end)
	if jogador.Character then observar(jogador.Character) end
end

return ControleArmas
