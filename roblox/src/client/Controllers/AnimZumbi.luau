--!strict
-- Anima todos os zumbis (R15 em blocos; as poses estão em Shared/PosesZumbi): braços esticados para a frente balançando, pernas arrastando conforme a velocidade,
-- cabeça torta, tronco curvado e o golpe (braços sobem e descem) quando o servidor marca "Ataque".
-- "Escalando" (subindo num carro): braços para cima agarrando, pernas empurrando.
-- "Rastejando" (perdeu perna, Systems/Desmembramento): de bruços puxando o corpo com os braços.
-- Zumbi de ninho "Dormindo": de pé, curvado, braços caídos, cabeça pendurada, balançando devagar. "Acordou": o grito
-- (cabeça para trás, braços para o alto, tronco esticado) por um segundo.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Corpo = require(Shared:WaitForChild("Corpo") :: ModuleScript) :: any
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local PosesZumbi = require(Shared:WaitForChild("PosesZumbi") :: ModuleScript) :: any
local evAtropelo = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("EfeitoAtropelo") :: RemoteEvent

local AnimZumbi = {}

type Estado = { nivel: number, soltos: { Instance }?, n: number, resto: number, fase: number, semente: number, lado: number, tFogo: number }
local estados: { [Instance]: Estado } = {}

-- menos peças de longe: nível 1 = tudo; 2 = sem Visual/Perto; 3 = sem Visual/Perto e Visual/Medio. A pasta sai do mundo só
-- neste cliente (as soldas continuam nas peças: ao voltar, elas se encaixam sozinhas). O servidor não muda nada.
local function nivelDe(antes: number, d: number): number
	local a, b = Config.ZUMBI_LONGE_1, Config.ZUMBI_LONGE_2
	-- folga de 10%: na divisa não fica piscando
	if d > b * (if antes >= 3 then 0.9 else 1) then return 3 end
	return if d > a * (if antes >= 2 then 0.9 else 1) then 2 else 1
end
local function porNivel(m: Instance, e: Estado, nivel: number)
	if e.nivel == nivel then return end
	local visual = m:FindFirstChild("Visual")
	local soltos = e.soltos
	if not soltos then
		local perto, medio = visual and visual:FindFirstChild("Perto"), visual and visual:FindFirstChild("Medio")
		if not perto or not medio then return end
		soltos = { perto, medio }
		e.soltos = soltos
	end
	e.nivel = nivel
	for i, pasta in soltos :: { Instance } do
		local quer: Instance? = if nivel <= i then visual else nil
		if pasta.Parent ~= quer then pcall(function() (pasta :: any).Parent = quer end) end
	end
end

-- longe da câmera anima menos vezes (até PERTO: todo quadro; até MEIO: 1 em 2; além: 1 em 5): são 13 juntas por zumbi
local PERTO, MEIO = 90, 180

-- gira a parte em torno do próprio centro (R no espaço da Part1)
local function noCentro(j: Motor6D, R: CFrame): CFrame
	return j.C1:Inverse() * R * j.C1
end

-- chama em blocos: cubos laranja/amarelo que sobem e somem
local CORES_FOGO = { Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 140, 30), Color3.fromRGB(230, 70, 20) }
local function chama(pos: Vector3)
	local s = 0.25 + math.random() * 0.35
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = CORES_FOGO[math.random(1, #CORES_FOGO)]
	p.Size = Vector3.one * s
	p.CFrame = CFrame.new(pos)
	p.Parent = workspace
	TweenService:Create(p, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = CFrame.new(pos + Vector3.new((math.random() - 0.5) * 0.6, 1.2 + math.random(), (math.random() - 0.5) * 0.6)),
		Size = Vector3.one * s * 0.3,
		Transparency = 0.6,
	}):Play()
	Debris:AddItem(p, 0.6)
end

-- respingo em cubos: sangue e poeira voando na direção da moto
local function respingo(pos: Vector3, impulso: Vector3)
	if typeof(pos) ~= "Vector3" or typeof(impulso) ~= "Vector3" then return end
	local dir = if impulso.Magnitude > 0.1 then impulso.Unit else Vector3.zAxis
	for i = 1, 14 do
		local sangue = i <= 9
		local s = if sangue then 0.15 + math.random() * 0.2 else 0.35 + math.random() * 0.35
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Size = Vector3.one * s
		p.Color = if sangue then Color3.fromRGB(120 + math.random(0, 40), 20, 16) else Color3.fromRGB(150, 130, 100)
		p.Material = Enum.Material.SmoothPlastic
		p.CFrame = CFrame.new(pos + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5))
		p.Parent = workspace
		local lado = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 4
		local fim = pos + dir * (2 + math.random() * 5) + lado + Vector3.new(0, if sangue then math.random() * 2 else 1 + math.random() * 2, 0)
		if sangue then fim = Vector3.new(fim.X, 0.08, fim.Z) end -- o sangue cai no chão
		local tempo = if sangue then 0.35 else 0.8
		TweenService:Create(p, TweenInfo.new(tempo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(fim) * (if sangue then CFrame.Angles(0, math.random() * 3, 0) else CFrame.Angles(math.random() * 3, math.random() * 3, 0)),
			Size = if sangue then Vector3.new(s * 2, 0.05, s * 2) else Vector3.one * s * 2.5,
			Transparency = if sangue then 0 else 1,
		}):Play()
		if sangue then
			task.delay(2.5, function()
				TweenService:Create(p, TweenInfo.new(1.5), { Transparency = 1 }):Play()
			end)
		end
		Debris:AddItem(p, if sangue then 4.2 else 1)
	end
end

function AnimZumbi.start()
	evAtropelo.OnClientEvent:Connect(respingo)
	CollectionService:GetInstanceRemovedSignal("Zumbi"):Connect(function(m)
		local e = estados[m]
		if e then porNivel(m, e, 1) end -- devolve as peças: some tudo junto com ele
		estados[m] = nil
	end)
	RunService.PreSimulation:Connect(function(dt: number)
		local agoraServidor = workspace:GetServerTimeNow()
		local t = os.clock()
		local camera = workspace.CurrentCamera
		local olho = camera.CFrame.Position
		-- com mira ou luneta o zumbi parece mais perto: conta a distância que se vê
		local zoom = math.min(1, math.tan(math.rad(camera.FieldOfView) / 2) / math.tan(math.rad(35)))
		for _, m in CollectionService:GetTagged("Zumbi") do
			if not m:IsA("Model") then continue end
			local hum = m:FindFirstChildOfClass("Humanoid")
			local raiz = m:FindFirstChild("HumanoidRootPart")
			local torso: BasePart? = Corpo.tronco(m)
			if hum and hum.Health <= 0 and estados[m] then porNivel(m, estados[m], 1) end -- morreu: cai inteiro
			if not hum or hum.Health <= 0 or not raiz or not raiz:IsA("BasePart") or not torso then continue end
			local e = estados[m]
			local novo = e == nil
			if not e then
				e = { nivel = 1, soltos = nil, n = math.random(0, 4), resto = 0, fase = math.random() * 6, semente = math.random() * 10, lado = if math.random() < 0.5 then -1 else 1, tFogo = 0 }
				estados[m] = e
			end
			local longe = (raiz.Position - olho).Magnitude * zoom
			local cada = if longe < PERTO then 1 elseif longe < MEIO then 2 else 5
			e.n += 1
			e.resto += dt
			if not novo and e.n % cada ~= 0 then continue end
			porNivel(m, e, nivelDe(e.nivel, longe))
			local passou = e.resto
			e.resto = 0
			local escala = raiz.Size.Y / 2
			local v = Vector3.new(raiz.AssemblyLinearVelocity.X, 0, raiz.AssemblyLinearVelocity.Z).Magnitude / escala
			e.fase += passou * v * 0.55
			local passo = math.min(1, v / 6)
			local s = t + e.semente
			if m:GetAttribute("Queimando") then
				e.tFogo += passou
				while e.tFogo > 0.05 do
					e.tFogo -= 0.05
					chama(torso.Position + Vector3.new((math.random() - 0.5) * 2, (math.random() - 0.3) * 3.5, (math.random() - 0.5) * 1.2) * escala)
				end
			end

			-- golpe: 0 -> 1 -> 0 em 0,45 s
			local dA = agoraServidor - ((m:GetAttribute("Ataque") :: number?) or -99)
			local golpe = if dA >= 0 and dA < 0.45 then math.sin(dA / 0.45 * math.pi) else 0

			local d = { s = s, fase = e.fase, passo = passo, lado = e.lado, golpe = golpe, g = 0, escala = escala }
			local dE = agoraServidor - ((m:GetAttribute("Escalando") :: number?) or -99)
			local dG = agoraServidor - ((m:GetAttribute("Acordou") :: number?) or -99)
			local pose
			if m:GetAttribute("Rastejando") then -- sem perna (Systems/Desmembramento)
				pose = PosesZumbi.rastejando(d)
			elseif m:GetAttribute("Dormindo") then
				pose = PosesZumbi.dormindo(d)
			elseif dE >= 0 and dE < 4 then
				d.g = dE
				pose = PosesZumbi.escalando(d)
			elseif dG >= 0 and dG < 1 then -- o grito de quem acordou
				d.g = math.sin(dG * math.pi)
				pose = PosesZumbi.acordando(d)
			else
				pose = PosesZumbi.andando(d)
			end
			local u = if novo then 1 else 1 - math.exp(-passou * 20) -- troca de pose sem estalo
			for nome, cf in pose do
				local j = Corpo.real(m, nome)
				if not j then continue end
				if nome == "Neck" then cf = noCentro(j, cf) end
				j.Transform = j.Transform:Lerp(cf, u)
			end
		end
	end)
end

return AnimZumbi
