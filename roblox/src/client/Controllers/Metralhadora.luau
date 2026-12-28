--!strict
-- Metralhadora de reparo da viatura, no cliente.
--   Todo mundo vê: o anel girando e a arma subindo/descendo (Motor6D Transform, pela mira que o servidor repassa),
--   o cano recuando a cada tiro, a fita andando um cartucho por tiro, a tampa abrindo na troca de fita e, a cada
--   tiro (EfeitoMetralhadora): clarão com luz, fumaça, traçante a cada 3 tiros, impacto (sangue, faísca ou poeira),
--   a cápsula caindo por baixo e o elo saindo pela direita (ficam um tempo no piso e somem).
--   Quem está no anel: mira com o mouse (o anel tem limite de velocidade), segura o clique para atirar, R troca a
--   fita (munição 7,62 do inventário), Espaço desce; HUD com a fita e a reserva; a câmera treme de leve.
-- A pose do atirador (em pé, girando o corpo com a arma, mãos nas manoplas) fica no AnimCorpo.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local MM = require(Shared:WaitForChild("MetralhadoraModelo") :: ModuleScript) :: any
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local evComando = Remotes:WaitForChild("Metralhadora") :: RemoteEvent
local evEfeito = Remotes:WaitForChild("EfeitoMetralhadora") :: RemoteEvent

local Metralhadora = {}

local jogador = Players.LocalPlayer
local rgb = Color3.fromRGB
local placa: Frame -- plaquinha da munição

type Estado = { yaw: number, pitch: number, recuo: number, fita: number, tiros: number }
local estados: { [Model]: Estado } = {}
local minha: Model? = nil -- viatura em cujo anel EU estou
local miraYaw, miraPitch = 0, 0
local ultimoEnvio, enviadoYaw, enviadoPitch = 0, 999, 999
local tremor = 0
local hud: TextLabel
local hud2: TextLabel

local function parte(v: Model, nome: string): BasePart?
	local f = v:FindFirstChild("Metralhadora")
	local p = f and f:FindFirstChild(nome)
	return if p and p:IsA("BasePart") then p else nil
end

local function junta(v: Model, nomeParte: string, nome: string): Motor6D?
	local p = parte(v, nomeParte)
	local j = p and p:FindFirstChild(nome)
	return if j and j:IsA("Motor6D") then j else nil
end

local function angulo(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end

-- ===================== efeitos do tiro =====================
local function bloco(tam: Vector3, cor: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = tam
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Parent = workspace
	return p
end

local filtroChao = RaycastParams.new()
filtroChao.IgnoreWater = true
filtroChao.FilterType = Enum.RaycastFilterType.Exclude

-- peça que sai voando de `de` com velocidade inicial `vel`, girando, cai até o chão/piso e some depois
local function voar(p: BasePart, de: Vector3, vel: Vector3, vida: number)
	filtroChao.FilterDescendantsInstances = { p, jogador.Character :: Instance }
	local t1 = 0.12
	local meio = de + vel * t1
	local res = workspace:Raycast(meio, Vector3.new(0, -12, 0), filtroChao)
	local chao = if res then res.Position + Vector3.new(0, p.Size.Y / 2, 0) else meio - Vector3.new(0, 6, 0)
	local giro = CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
	p.CFrame = CFrame.new(de)
	TweenService:Create(p, TweenInfo.new(t1, Enum.EasingStyle.Linear), { CFrame = CFrame.new(meio) * giro }):Play()
	task.delay(t1, function()
		if not p.Parent then return end
		local queda = math.clamp(math.sqrt(math.max(0.05, meio.Y - chao.Y) / 25), 0.12, 0.6)
		TweenService:Create(p, TweenInfo.new(queda, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			CFrame = CFrame.new(chao + (chao - meio) * Vector3.new(0.15, 0, 0.15)) * CFrame.Angles(0, math.random() * 6, math.pi / 2),
		}):Play()
		task.delay(queda + vida, function()
			if p.Parent then TweenService:Create(p, TweenInfo.new(1), { Transparency = 1 }):Play() end
		end)
	end)
	Debris:AddItem(p, vida + 2)
end

local function efeito(v: Model, ponto: Vector3, carne: any)
	local arma = parte(v, "Arma")
	if not arma then return end
	local e = estados[v]
	if e then
		e.recuo = 0.14
		e.fita = 1
		e.tiros += 1
	end
	local cf = arma.CFrame
	local boca = (cf * CFrame.new(MM.CANO)).Position
	local frente = cf:VectorToWorldSpace(Vector3.zAxis)
	-- clarão em cruz com luz
	local f1 = bloco(Vector3.new(0.5, 0.18, 0.9), rgb(255, 200, 90), Enum.Material.Neon)
	f1.CFrame = CFrame.lookAt(boca + frente * 0.4, boca + frente * 2) * CFrame.Angles(0, 0, math.random() * 3)
	local f2 = bloco(Vector3.new(0.18, 0.5, 0.9), rgb(255, 240, 170), Enum.Material.Neon)
	f2.CFrame = f1.CFrame
	local luz = Instance.new("PointLight")
	luz.Color = rgb(255, 190, 100)
	luz.Brightness = 4
	luz.Range = 14
	luz.Parent = f1
	Debris:AddItem(f1, 0.05)
	Debris:AddItem(f2, 0.05)
	-- fumaça saindo do cano
	for _ = 1, 2 do
		local fu = bloco(Vector3.one * (0.25 + math.random() * 0.2), rgb(150, 145, 140))
		fu.Transparency = 0.4
		fu.CFrame = CFrame.new(boca + frente * 0.3)
		TweenService:Create(fu, TweenInfo.new(0.9), {
			Transparency = 1, Size = fu.Size * 3,
			CFrame = CFrame.new(boca + frente * (0.8 + math.random()) + Vector3.new((math.random() - 0.5) * 0.6, 0.9, (math.random() - 0.5) * 0.6)),
		}):Play()
		Debris:AddItem(fu, 1)
	end
	-- traçante a cada 3 tiros
	if e and e.tiros % 3 == 0 then
		local dist = (ponto - boca).Magnitude
		local tr = bloco(Vector3.new(0.08, 0.08, math.min(dist, 14)), rgb(255, 150, 60), Enum.Material.Neon)
		tr.CFrame = CFrame.lookAt(boca, ponto) * CFrame.new(0, 0, -tr.Size.Z / 2)
		TweenService:Create(tr, TweenInfo.new(math.min(0.25, dist / 400), Enum.EasingStyle.Linear), {
			CFrame = CFrame.lookAt(boca, ponto) * CFrame.new(0, 0, -math.max(tr.Size.Z / 2, dist - tr.Size.Z / 2)),
		}):Play()
		Debris:AddItem(tr, math.min(0.25, dist / 400) + 0.02)
	end
	-- impacto
	local cor = if carne == true then rgb(140, 20, 20) elseif carne == "colete" then rgb(255, 220, 120) else rgb(120, 100, 80)
	for _ = 1, 3 do
		local c = bloco(Vector3.one * 0.12, cor, if carne == "colete" then Enum.Material.Neon else Enum.Material.SmoothPlastic)
		c.CFrame = CFrame.new(ponto)
		TweenService:Create(c, TweenInfo.new(0.35), {
			CFrame = CFrame.new(ponto + Vector3.new((math.random() - 0.5) * 1.4, math.random() * 1.2, (math.random() - 0.5) * 1.4)), Transparency = 1,
		}):Play()
		Debris:AddItem(c, 0.4)
	end
	-- cápsula por baixo e elo pela direita (a direita da arma é -X do modelo)
	local direita = -cf.RightVector
	local capsula = bloco(Vector3.new(0.07, 0.07, 0.28), rgb(201, 162, 58), Enum.Material.Metal)
	voar(capsula, (cf * CFrame.new(MM.JANELA)).Position, direita * 3 + Vector3.new(0, -4, 0) + frente * -1, 3)
	local elo = bloco(Vector3.new(0.1, 0.1, 0.05), rgb(40, 40, 38), Enum.Material.Metal)
	voar(elo, (cf * CFrame.new(MM.ELOS)).Position, direita * 6 + Vector3.new(0, 1.5, 0), 2)
	if v == minha then tremor = math.min(1, tremor + 0.35) end
end

-- ===================== HUD de quem atira =====================
local function criarHud()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MetralhadoraHud"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	placa = TemaUI.quadro(gui, "chapa", 0, 0, 420, 36)
	placa.AnchorPoint = Vector2.new(0.5, 1)
	placa.Visible = false
	hud = TemaUI.tituloPapel(placa, 20, nil, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	hud2 = TemaUI.texto(placa, 13, nil, { Position = UDim2.new(0.5, -290, 1, 4), Size = UDim2.fromOffset(580, 18), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	hud2.Text = "SEGURE O CLIQUE PARA ATIRAR · R TROCA A FITA · ESPAÇO DESCE"
	TemaUI.escalar(placa, function(e: number) placa.Position = UDim2.new(0.5, 0, 1, -70 * e) end)
	-- mira no meio da tela
	gui.Parent = jogador:WaitForChild("PlayerGui")
end

local function reserva(): number
	local n = 0
	for _, atr in { "Bolsos", "Inventario" } do
		local bruto = jogador:GetAttribute(atr)
		if typeof(bruto) ~= "string" then continue end
		local ok, lista = pcall(HttpService.JSONDecode, HttpService, bruto)
		if not ok or typeof(lista) ~= "table" then continue end
		for _, e in lista do
			if typeof(e) == "table" and e.id == "m762" then n += tonumber(e.qtd) or 0 end
		end
	end
	return n
end

local function entrar(v: Model)
	minha = v
	miraYaw = v:GetAttribute("MetYaw") :: number? or 0
	miraPitch = v:GetAttribute("MetPitch") :: number? or 0
	placa.Visible = true
	ContextActionService:BindActionAtPriority("AtirarMetralhadora", function(_, estado)
		if estado == Enum.UserInputState.Begin then
			evComando:FireServer("gatilho", true)
		elseif estado == Enum.UserInputState.End or estado == Enum.UserInputState.Cancel then
			evComando:FireServer("gatilho", false)
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
	ContextActionService:BindActionAtPriority("RecarregarMetralhadora", function(_, estado)
		if estado == Enum.UserInputState.Begin then evComando:FireServer("recarregar") end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.R, Enum.KeyCode.ButtonX)
end

local function sair()
	if minha then evComando:FireServer("gatilho", false) end
	minha = nil
	placa.Visible = false
	ContextActionService:UnbindAction("AtirarMetralhadora")
	ContextActionService:UnbindAction("RecarregarMetralhadora")
end

-- mira: para onde o mouse aponta no mundo, convertido para o sistema da viatura (frente = +Z)
local filtroMira = RaycastParams.new()
filtroMira.IgnoreWater = true
filtroMira.FilterType = Enum.RaycastFilterType.Exclude
local function mirar(v: Model, dt: number)
	local raiz = v.PrimaryPart
	local jGiro = junta(v, "Giro", "JGiro")
	local giro = parte(v, "Giro")
	if not raiz or not jGiro or not giro then return end
	local cam = workspace.CurrentCamera
	local m = UserInputService:GetMouseLocation()
	local raio = cam:ViewportPointToRay(m.X, m.Y)
	filtroMira.FilterDescendantsInstances = { v, jogador.Character :: Instance }
	local res = workspace:Raycast(raio.Origin, raio.Direction * 500, filtroMira)
	local alvo = if res then res.Position else raio.Origin + raio.Direction * 500
	local base = raiz.CFrame * jGiro.C0 -- o anel sem girar
	local arma = base * CFrame.new(MM.PIVO)
	local d = base:VectorToObjectSpace(alvo - arma.Position)
	local yawAlvo = math.atan2(d.X, d.Z)
	local pitchAlvo = math.clamp(math.atan2(d.Y, Vector2.new(d.X, d.Z).Magnitude), MM.PITCH[1], MM.PITCH[2])
	local passo = Config.METRALHADORA_GIRO * dt
	miraYaw = angulo(miraYaw + math.clamp(angulo(yawAlvo - miraYaw), -passo, passo))
	miraPitch += math.clamp(pitchAlvo - miraPitch, -passo, passo)
	local agora = os.clock()
	if agora - ultimoEnvio > 0.066 and (math.abs(miraYaw - enviadoYaw) > 0.005 or math.abs(miraPitch - enviadoPitch) > 0.005) then
		ultimoEnvio = agora
		enviadoYaw, enviadoPitch = miraYaw, miraPitch
		evComando:FireServer("mira", miraYaw, miraPitch)
	end
end

function Metralhadora.start()
	criarHud()
	evEfeito.OnClientEvent:Connect(function(v: any, ponto: any, carne: any)
		if typeof(v) == "Instance" and v:IsA("Model") and typeof(ponto) == "Vector3" then efeito(v, ponto, carne) end
	end)
	-- entrou/saiu do anel
	local function aoPersonagem(char: Model)
		sair()
		local hum = char:WaitForChild("Humanoid") :: Humanoid
		hum.Seated:Connect(function(ativo: boolean, assento: BasePart?)
			if ativo and assento and assento.Name == "Atirador" then
				local v = assento.Parent and assento.Parent.Parent
				if v and v:IsA("Model") then entrar(v) end
			else
				sair()
			end
		end)
	end
	jogador.CharacterAdded:Connect(aoPersonagem)
	if jogador.Character then aoPersonagem(jogador.Character) end

	RunService.PreSimulation:Connect(function(dt: number)
		local agoraServ = workspace:GetServerTimeNow()
		for _, inst in CollectionService:GetTagged("Viatura") do
			if not inst:IsA("Model") or not inst:GetAttribute("Metralhadora") then continue end
			local v = inst :: Model
			local e = estados[v]
			if not e then
				e = { yaw = 0, pitch = 0, recuo = 0, fita = 0, tiros = 0 }
				estados[v] = e
			end
			if v == minha then
				mirar(v, dt)
				e.yaw, e.pitch = miraYaw, miraPitch
			else
				local ay = v:GetAttribute("MetYaw") :: number? or 0
				local ap = v:GetAttribute("MetPitch") :: number? or 0
				e.yaw = angulo(e.yaw + angulo(ay - e.yaw) * math.min(1, dt * 12))
				e.pitch += (ap - e.pitch) * math.min(1, dt * 12)
			end
			e.recuo = math.max(0, e.recuo - dt * 1.6)
			e.fita = math.max(0, e.fita - dt * 14)
			-- troca de fita: a tampa abre, a fita some para dentro da caixa e volta, a tampa fecha
			local abre, fitaDesce = 0, 0
			local rec = v:GetAttribute("MetRecarregando") :: number?
			if rec then
				local s = agoraServ - rec
				local T = Config.METRALHADORA_RECARGA
				abre = if s < 0.4 then s / 0.4 elseif s < T - 0.5 then 1 else math.max(0, (T - s) / 0.5)
				fitaDesce = if s > 0.5 and s < T - 0.8 then 1 else 0
			end
			local jGiro, jArma = junta(v, "Giro", "JGiro"), junta(v, "Arma", "JArma")
			local jTampa, jCinto = junta(v, "Tampa", "JTampa"), junta(v, "Cinto", "JCinto")
			if jGiro then jGiro.Transform = CFrame.Angles(0, e.yaw, 0) end
			if jArma then jArma.Transform = CFrame.Angles(-e.pitch, 0, 0) * CFrame.new(0, 0, -e.recuo) end
			if jTampa then jTampa.Transform = CFrame.Angles(abre * 1.15, 0, 0) end
			-- a fita avança um cartucho por tiro em direção à bandeja (e volta, que o próximo cartucho tomou o lugar)
			if jCinto then jCinto.Transform = CFrame.new(-(1 - e.fita) * MM.PASSO_FITA, -fitaDesce * 0.5, 0) end
		end
		for v in estados do
			if not v.Parent or not v:GetAttribute("Metralhadora") then estados[v] = nil end
		end
		-- HUD e tremor de quem atira
		local v = minha
		if v then
			local mun = v:GetAttribute("MetMunicao") :: number? or 0
			hud.Text = if v:GetAttribute("MetRecarregando") then "TROCANDO A FITA..."
				else `METRALHADORA {mun}/{Config.METRALHADORA_CAPACIDADE}  ·  +{reserva()} 7,62`
			hud.TextColor3 = if mun <= 0 then TemaUI.COR.ferrugem else TemaUI.COR.texto
		end
	end)
	RunService:BindToRenderStep("TremorMetralhadora", Enum.RenderPriority.Camera.Value + 3, function(dt: number)
		if tremor <= 0 then return end
		tremor = math.max(0, tremor - dt * 4)
		local f = tremor * 0.012
		workspace.CurrentCamera.CFrame *= CFrame.Angles((math.random() - 0.5) * f, (math.random() - 0.5) * f, 0)
	end)
end

return Metralhadora
