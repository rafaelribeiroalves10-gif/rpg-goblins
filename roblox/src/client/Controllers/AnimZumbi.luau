--!strict
-- Anima todos os zumbis em blocos: braços esticados para a frente balançando, pernas arrastando conforme a velocidade,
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
local evAtropelo = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("EfeitoAtropelo") :: RemoteEvent

local AnimZumbi = {}

type Estado = { fase: number, semente: number, lado: number, tFogo: number }
local estados: { [Instance]: Estado } = {}

local function motor(pai: Instance?, nome: string): Motor6D?
	local m = pai and pai:FindFirstChild(nome)
	return if m and m:IsA("Motor6D") then m else nil
end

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
		estados[m] = nil
	end)
	RunService.PreSimulation:Connect(function(dt: number)
		local agoraServidor = workspace:GetServerTimeNow()
		local t = os.clock()
		for _, m in CollectionService:GetTagged("Zumbi") do
			if not m:IsA("Model") then continue end
			local hum = m:FindFirstChildOfClass("Humanoid")
			local raiz = m:FindFirstChild("HumanoidRootPart")
			local torso = m:FindFirstChild("Torso")
			if not hum or hum.Health <= 0 or not raiz or not raiz:IsA("BasePart") or not torso then continue end
			local e = estados[m]
			if not e then
				e = { fase = math.random() * 6, semente = math.random() * 10, lado = if math.random() < 0.5 then -1 else 1, tFogo = 0 }
				estados[m] = e
			end
			local escala = raiz.Size.Y / 2
			local v = Vector3.new(raiz.AssemblyLinearVelocity.X, 0, raiz.AssemblyLinearVelocity.Z).Magnitude / escala
			e.fase += dt * v * 0.55
			local passo = math.min(1, v / 6)
			local perna = math.sin(e.fase) * 0.55 * passo
			local s = t + e.semente
			if m:GetAttribute("Queimando") then
				e.tFogo += dt
				while e.tFogo > 0.05 do
					e.tFogo -= 0.05
					chama((torso :: BasePart).Position + Vector3.new((math.random() - 0.5) * 2, (math.random() - 0.3) * 3.5, (math.random() - 0.5) * 1.2) * escala)
				end
			end

			-- golpe: 0 -> 1 -> 0 em 0,45 s
			local dA = agoraServidor - ((m:GetAttribute("Ataque") :: number?) or -99)
			local golpe = if dA >= 0 and dA < 0.45 then math.sin(dA / 0.45 * math.pi) else 0

			local braco = 1.45 + math.sin(s * 2.1) * 0.07 + golpe * 0.75
			local oD, oE = motor(torso, "Right Shoulder"), motor(torso, "Left Shoulder")
			local qD, qE = motor(torso, "Right Hip"), motor(torso, "Left Hip")
			local pescoco, cintura = motor(torso, "Neck"), motor(raiz, "RootJoint")
			-- sem perna (Systems/Desmembramento): deitado de bruços, rastejando com os braços (um puxa, o outro estica);
			-- a perna que sobrou arrasta. O corpo desce de verdade (a Transform move a peça: o tiro acerta onde se vê)
			if m:GetAttribute("Rastejando") then
				local puxa = math.sin(e.fase * 1.6)
				if cintura then
					cintura.Transform = cintura.C0:Inverse() * (CFrame.new(0, -2.3 * escala, -0.4 * escala) * CFrame.Angles(-1.38, 0, puxa * 0.08)) * cintura.C1
				end
				if oD then oD.Transform = CFrame.Angles(0, 0, 2.75 + puxa * 0.45 + golpe * 0.3) end
				if oE then oE.Transform = CFrame.Angles(0, 0, -2.75 + puxa * 0.45 - golpe * 0.3) end
				if qD then qD.Transform = CFrame.Angles(0, 0, 0.15 + puxa * 0.1 * passo) end
				if qE then qE.Transform = CFrame.Angles(0, 0, -0.15 + puxa * 0.1 * passo) end
				if pescoco then pescoco.Transform = noCentro(pescoco, CFrame.Angles(1.0 + golpe * 0.2, math.sin(s * 0.7) * 0.15, 0)) end
				continue
			end
			if m:GetAttribute("Dormindo") then
				local resp = math.sin(s * 0.9) * 0.05
				if oD then oD.Transform = CFrame.Angles(0, 0, 0.12 + resp) end
				if oE then oE.Transform = CFrame.Angles(0, 0, -0.12 - resp) end
				if qD then qD.Transform = CFrame.identity end
				if qE then qE.Transform = CFrame.identity end
				if pescoco then pescoco.Transform = noCentro(pescoco, CFrame.Angles(-0.75 + resp, 0, 0.3 * e.lado)) end
				if cintura then cintura.Transform = noCentro(cintura, CFrame.Angles(-0.38 + resp * 0.5, 0, math.sin(s * 0.5) * 0.06)) end
				continue
			end
			local dE = agoraServidor - ((m:GetAttribute("Escalando") :: number?) or -99)
			if dE >= 0 and dE < 4 then -- escalando: braços para cima agarrando, um de cada vez, pernas empurrando
				local puxa = math.sin(dE * 9)
				if oD then oD.Transform = CFrame.Angles(0, 0, 2.5 + puxa * 0.35) end
				if oE then oE.Transform = CFrame.Angles(0, 0, -2.5 + puxa * 0.35) end
				if qD then qD.Transform = CFrame.Angles(0, 0, -0.6 - puxa * 0.5) end
				if qE then qE.Transform = CFrame.Angles(0, 0, 0.6 - puxa * 0.5) end
				if pescoco then pescoco.Transform = noCentro(pescoco, CFrame.Angles(0.35, 0, 0)) end
				if cintura then cintura.Transform = noCentro(cintura, CFrame.Angles(-0.35, 0, 0)) end
				continue
			end
			local dG = agoraServidor - ((m:GetAttribute("Acordou") :: number?) or -99)
			if dG >= 0 and dG < 1 then -- o grito de quem acordou
				local g = math.sin(dG * math.pi)
				if oD then oD.Transform = CFrame.Angles(0, 0, 1.45 + g * 1.4) end
				if oE then oE.Transform = CFrame.Angles(0, 0, -1.3 - g * 1.4) end
				if pescoco then pescoco.Transform = noCentro(pescoco, CFrame.Angles(0.55 * g, 0, 0)) end
				if cintura then cintura.Transform = noCentro(cintura, CFrame.Angles(0.15 * g, 0, 0)) end
				if qD then qD.Transform = CFrame.Angles(0, 0, -perna) end
				if qE then qE.Transform = CFrame.Angles(0, 0, -perna) end
				continue
			end
			if oD then oD.Transform = CFrame.Angles(0, 0, braco + math.sin(e.fase) * 0.12 * passo) end
			if oE then oE.Transform = CFrame.Angles(0, 0, -(braco - 0.15) + math.sin(e.fase) * 0.12 * passo) end
			if qD then qD.Transform = CFrame.Angles(0, 0, -perna) end
			if qE then qE.Transform = CFrame.Angles(0, 0, -perna) end
			if pescoco then
				pescoco.Transform = noCentro(pescoco, CFrame.Angles(-0.18 + math.sin(s * 1.3) * 0.06 - golpe * 0.2, math.sin(s * 0.7) * 0.15, 0.22 * e.lado))
			end
			if cintura then
				cintura.Transform = noCentro(cintura, CFrame.Angles(-0.12 - golpe * 0.15, 0, math.sin(e.fase) * 0.06 * passo))
			end
		end
	end)
end

return AnimZumbi
