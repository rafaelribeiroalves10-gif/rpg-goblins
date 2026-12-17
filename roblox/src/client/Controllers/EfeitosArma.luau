--!strict
-- Efeitos da escopeta para TODOS os jogadores, em blocos: clarão, fumaça, rastros dos chumbos, poeira/sangue no impacto,
-- e a animação da arma (coice, bomba indo e voltando, cartucho cuspido, inclinação na recarga).
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local EscopetaModelo = require(Shared:WaitForChild("EscopetaModelo") :: ModuleScript) :: any
local PoseEscopeta = require(Shared:WaitForChild("PoseEscopeta") :: ModuleScript) :: any
local evEfeito = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("EfeitoTiro") :: RemoteEvent

local EfeitosArma = {}

local rgb = Color3.fromRGB
type Estado = { tiro: number, inclina: number, cartucho: number, ultMun: number, ejetou: boolean }
local estados: { [Tool]: Estado } = {}

local function efeito(tam: Vector3, cf: CFrame, cor: Color3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Parent = workspace
	return p
end

local function sumir(p: Part, tempo: number, extra: { [string]: any }?)
	local alvo: { [string]: any } = { Transparency = 1 }
	for k, v in (extra or {}) :: { [string]: any } do alvo[k] = v end
	TweenService:Create(p, TweenInfo.new(tempo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), alvo):Play()
	Debris:AddItem(p, tempo + 0.05)
end

local function som(id: string, onde: Instance)
	if id == "" then return end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = 0.8
	s.Parent = onde
	s:Play()
	Debris:AddItem(s, 3)
end

local function estadoDe(t: Tool): Estado
	local e = estados[t]
	if not e then
		e = { tiro = -9, inclina = 0, cartucho = -9, ultMun = t:GetAttribute("Municao") :: number? or 0, ejetou = true }
		estados[t] = e
	end
	return e
end

local function aoTiro(_atirador: Player, tool: Tool?, origem: Vector3, pontos: { Vector3 }, carne: { boolean })
	if typeof(origem) ~= "Vector3" or typeof(pontos) ~= "table" then return end
	-- clarão do cano
	local flash = efeito(Vector3.one * 0.7, CFrame.new(origem) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), rgb(255, 190, 80), true)
	local luz = Instance.new("PointLight")
	luz.Color = rgb(255, 180, 90)
	luz.Brightness = 6
	luz.Range = 16
	luz.Parent = flash
	sumir(flash, 0.07, { Size = Vector3.one * 1.1 })
	-- fumaça em cubos subindo
	for _ = 1, 4 do
		local s = 0.3 + math.random() * 0.3
		local f = efeito(Vector3.one * s, CFrame.new(origem + Vector3.new(math.random() - 0.5, math.random() * 0.3, math.random() - 0.5) * 0.6), rgb(170, 160, 150))
		f.Transparency = 0.35
		sumir(f, 0.9 + math.random() * 0.4, { Size = Vector3.one * s * 2.5, CFrame = f.CFrame + Vector3.new(0, 1.5 + math.random(), 0) })
	end
	-- rastros e impactos
	for i, ponto in pontos do
		if typeof(ponto) ~= "Vector3" then continue end
		local d = (ponto - origem).Magnitude
		if d > 0.5 then
			local r = efeito(Vector3.new(0.06, 0.06, d), CFrame.lookAt(origem, ponto) * CFrame.new(0, 0, -d / 2), rgb(255, 225, 150), true)
			r.Transparency = 0.25
			sumir(r, 0.09)
		end
		local cor = if carne[i] then rgb(150, 24, 20) else rgb(150, 130, 100)
		for _ = 1, 3 do
			local c = efeito(Vector3.one * (0.12 + math.random() * 0.12), CFrame.new(ponto), cor)
			sumir(c, 0.45, { CFrame = CFrame.new(ponto + Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 1.6) })
		end
	end
	if tool and tool:IsA("Tool") then
		local e = estadoDe(tool)
		e.tiro = os.clock()
		e.ejetou = false
		som(Config.SOM_TIRO, flash)
	end
end

-- cartucho vermelho cuspido pela janela quando a bomba vai para trás
local function ejetar(tool: Tool)
	local corpo = tool:FindFirstChild("Corpo")
	if not corpo or not corpo:IsA("BasePart") then return end
	local cf = corpo.CFrame * CFrame.new(0.2, 0.15, -0.1)
	local c = Instance.new("Part")
	c.Size = Vector3.new(0.18, 0.18, 0.45)
	c.CFrame = cf
	c.Color = rgb(176, 40, 32)
	c.CanQuery = false
	c.CanTouch = false
	c.Parent = workspace
	c.AssemblyLinearVelocity = corpo.CFrame.RightVector * 9 + Vector3.new(0, 9, 0)
	c.AssemblyAngularVelocity = Vector3.new(math.random(-15, 15), math.random(-15, 15), 0)
	Debris:AddItem(c, 4)
	som(Config.SOM_BOMBA, corpo)
end

-- ===================== pose de duas mãos (aplicada em todo personagem com a escopeta) =====================
local posados: { [Model]: boolean } = {}
local function motor(pai: Instance?, nome: string): Motor6D?
	local m = pai and pai:FindFirstChild(nome)
	return if m and m:IsA("Motor6D") then m else nil
end
local function juntasDe(char: Model): (Motor6D?, Motor6D?, Motor6D?, Motor6D?)
	local torso = char:FindFirstChild("Torso")
	return motor(char:FindFirstChild("HumanoidRootPart"), "RootJoint"), motor(torso, "Neck"), motor(torso, "Right Shoulder"), motor(torso, "Left Shoulder")
end
local function posar(char: Model)
	local raiz, pescoco, ombroD, ombroE = juntasDe(char)
	if not raiz or not pescoco or not ombroD or not ombroE then return end
	raiz.Transform = PoseEscopeta.transform(raiz, PoseEscopeta.TRONCO)
	pescoco.Transform = PoseEscopeta.transform(pescoco, PoseEscopeta.cabeca(1 + Config.CABECA_STUDS / 2))
	ombroD.Transform = PoseEscopeta.transform(ombroD, PoseEscopeta.BRACO_DIREITO)
	ombroE.Transform = PoseEscopeta.transform(ombroE, PoseEscopeta.BRACO_ESQUERDO)
end
-- tronco e pescoço podem não ser animados pelo R6: ao largar a arma, volta tudo ao normal
local function soltar(char: Model)
	local raiz, pescoco, ombroD, ombroE = juntasDe(char)
	for _, j in { raiz, pescoco, ombroD, ombroE } do
		if j then j.Transform = CFrame.identity end
	end
end

local function junta(t: Tool, parte: string, nome: string): Motor6D?
	local p = t:FindFirstChild(parte)
	local j = p and p:FindFirstChild(nome)
	return if j and j:IsA("Motor6D") then j else nil
end

function EfeitosArma.start()
	evEfeito.OnClientEvent:Connect(aoTiro)
	CollectionService:GetInstanceRemovedSignal("Escopeta"):Connect(function(t)
		if t:IsA("Tool") then estados[t] = nil end
	end)
	local curso = EscopetaModelo.CURSO_BOMBA * Config.ESCOPETA_ESCALA
	RunService.PreSimulation:Connect(function(dt: number)
		local agoraPosados: { [Model]: boolean } = {}
		for _, t in CollectionService:GetTagged("Escopeta") do
			if not t:IsA("Tool") or not t:IsDescendantOf(workspace) then continue end
			local char = t.Parent
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if char and char:IsA("Model") and hum and hum.Health > 0 and not hum.Sit then
				posar(char)
				agoraPosados[char] = true
			end
			local jC, jB = junta(t, "Corpo", "JCorpo"), junta(t, "Bomba", "JBomba")
			if not jC or not jB then continue end
			local e = estadoDe(t)
			local agora = os.clock()
			local mun = t:GetAttribute("Municao") :: number? or 0
			if mun > e.ultMun then e.cartucho = agora end -- entrou um cartucho na recarga
			e.ultMun = mun

			-- coice: sobe e vai para trás rápido, volta devagar
			local s = agora - e.tiro
			local r = if s < 0.04 then s / 0.04 elseif s < 0.3 then 1 - (s - 0.04) / 0.26 else 0
			-- bomba: vai para trás de 0.3s a 0.45s e volta até 0.6s
			local b = if s < 0.3 then 0 elseif s < 0.45 then (s - 0.3) / 0.15 elseif s < 0.6 then 1 - (s - 0.45) / 0.15 else 0
			if s >= 0.42 and not e.ejetou then
				e.ejetou = true
				ejetar(t)
			end
			-- recarga: arma deitada de lado, com um tranco a cada cartucho
			local alvoInc = if t:GetAttribute("Recarregando") then 1 else 0
			e.inclina += (alvoInc - e.inclina) * math.min(1, dt * 10)
			local c = agora - e.cartucho
			local tranco = if c < 0.15 then math.sin(c / 0.15 * math.pi) * 0.12 else 0

			jC.Transform = CFrame.new(0, 0.08 * r - tranco * 0.5, 0.35 * r)
				* CFrame.Angles(0.45 * r - 0.35 * e.inclina, 0, 0.9 * e.inclina)
			jB.Transform = CFrame.new(0, 0, curso * b)
		end
		for char in posados do
			if not agoraPosados[char] then soltar(char) end
		end
		posados = agoraPosados
	end)
end

return EfeitosArma
