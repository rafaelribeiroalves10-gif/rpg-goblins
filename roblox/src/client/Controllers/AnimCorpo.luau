--!strict
-- Animações do corpo de TODOS os personagens (fora as das armas), em cima do que o Roblox e o EfeitosArma fazem:
--   bebendo: a mão direita leva a garrafa (ou a caneca do poço) até a boca e a cabeça inclina para trás;
--   comendo: a mão leva a comida à boca, dá mordidas (a comida diminui a cada uma) e a cabeça mastiga;
--   cansado: parado e sem arma, curva o tronco com as mãos nas coxas, ofegando; andando ou armado, só inclina e
--            respira pesado. Sai fumacinha de respiração;
--   correndo: tronco inclinado para a frente.
-- Chamado pelo EfeitosArma no fim de cada quadro (depois das poses de arma), com a lista de quem está posado.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local PosesArma = require(Shared:WaitForChild("PosesArma") :: ModuleScript) :: any

local AnimCorpo = {}

local rgb = Color3.fromRGB
local POSE0 = PosesArma.criar(0, Vector3.new(1.5, -1, 0), Vector3.new(-1.5, -1, 0)) -- de pé, braços caídos
local DESCANSO_D = Vector3.new(1.5, -1, 0)
local BOCA = Vector3.new(0.2, 1.3, -0.75)
local PIVO_D, PIVO_E = Vector3.new(-0.5, 0.5, 0), Vector3.new(0.5, 0.5, 0)

local mexidos: { [Model]: boolean } = {}
local copos: { [Model]: BasePart } = {}
local ultimaFumaca: { [Model]: number } = {}

local function motor(pai: Instance?, nome: string): Motor6D?
	local m = pai and pai:FindFirstChild(nome)
	return if m and m:IsA("Motor6D") then m else nil
end

local function suave(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- garrafa/caneca na mão direita enquanto bebe (só neste cliente)
local function copo(char: Model, de: string): BasePart?
	local c = copos[char]
	if c and c.Parent then return c end
	local braco = char:FindFirstChild("Right Arm")
	if not braco or not braco:IsA("BasePart") then return nil end
	local p = Instance.new("Part")
	p.Name = "Copo"
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	if de == "caneca" then
		p.Size = Vector3.new(0.38, 0.34, 0.38)
		p.Color = rgb(154, 156, 150)
		p.Material = Enum.Material.Metal
	else
		p.Size = Vector3.new(0.3, 0.62, 0.3)
		p.Color = rgb(127, 180, 214)
		p.Material = Enum.Material.Glass
		local tampa = Instance.new("Part")
		tampa.Size = Vector3.new(0.18, 0.1, 0.18)
		tampa.Color = rgb(47, 95, 138)
		tampa.CanCollide, tampa.CanQuery, tampa.CanTouch, tampa.Massless = false, false, false, true
		local wt = Instance.new("Weld")
		wt.Part0, wt.Part1, wt.C0 = p, tampa, CFrame.new(0, 0.36, 0)
		wt.Parent = tampa
		tampa.Parent = p
	end
	local w = Instance.new("Weld")
	w.Part0 = braco
	w.Part1 = p
	w.C0 = CFrame.new(0, -1.05, -0.15) * CFrame.Angles(math.rad(-90), 0, 0) -- na palma, em pé quando o braço está esticado para a frente
	w.Parent = p
	p.Parent = char
	copos[char] = p
	return p
end

local function tirarCopo(char: Model)
	local c = copos[char]
	if c then c:Destroy() end
	copos[char] = nil
end

-- comida na mão direita (formato e cor de cada uma), só neste cliente
local COMIDAS: { [string]: { tam: Vector3, cor: Color3, mat: Enum.Material } } = {
	comida = { tam = Vector3.new(0.34, 0.42, 0.34), cor = rgb(181, 83, 42), mat = Enum.Material.Metal }, -- lata aberta
	barra = { tam = Vector3.new(0.14, 0.55, 0.26), cor = rgb(201, 162, 58), mat = Enum.Material.Plastic },
	maca = { tam = Vector3.new(0.3, 0.3, 0.3), cor = rgb(168, 48, 42), mat = Enum.Material.SmoothPlastic },
	bolacha = { tam = Vector3.new(0.3, 0.08, 0.3), cor = rgb(217, 180, 106), mat = Enum.Material.SmoothPlastic },
}
local comidas: { [Model]: { parte: BasePart, mordidas: number } } = {}

local function comidaNaMao(char: Model, id: string): { parte: BasePart, mordidas: number }?
	local c = comidas[char]
	if c and c.parte.Parent then return c end
	local braco = char:FindFirstChild("Right Arm")
	if not braco or not braco:IsA("BasePart") then return nil end
	local def = COMIDAS[id] or COMIDAS.comida
	local p = Instance.new("Part")
	p.Name = "Comida"
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
	p.Size = def.tam
	p.Color = def.cor
	p.Material = def.mat
	local w = Instance.new("Weld")
	w.Part0 = braco
	w.Part1 = p
	w.C0 = CFrame.new(0, -1.1, -0.1) * CFrame.Angles(math.rad(-90), 0, 0)
	w.Parent = p
	p.Parent = char
	local novo: { parte: BasePart, mordidas: number } = { parte = p :: BasePart, mordidas = 0 }
	comidas[char] = novo
	return novo
end

local function tirarComida(char: Model)
	local c = comidas[char]
	if c then c.parte:Destroy() end
	comidas[char] = nil
end

-- migalhas caindo na mordida
local function migalhas(pos: Vector3, cor: Color3)
	for _ = 1, 3 do
		local f = Instance.new("Part")
		f.Anchored, f.CanCollide, f.CanQuery, f.CanTouch, f.CastShadow = true, false, false, false, false
		f.Size = Vector3.one * 0.06
		f.Color = cor
		f.CFrame = CFrame.new(pos)
		f.Parent = workspace
		TweenService:Create(f, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			CFrame = CFrame.new(pos + Vector3.new((math.random() - 0.5) * 0.5, -1.2, (math.random() - 0.5) * 0.5)), Transparency = 1,
		}):Play()
		Debris:AddItem(f, 0.6)
	end
end

-- fumacinha de respiração saindo da boca
local function respirar(cabeca: BasePart)
	local pos = (cabeca.CFrame * CFrame.new(0, -0.2, -0.95)).Position
	for _ = 1, 2 do
		local f = Instance.new("Part")
		f.Anchored, f.CanCollide, f.CanQuery, f.CanTouch, f.CastShadow = true, false, false, false, false
		f.Size = Vector3.one * (0.08 + math.random() * 0.06)
		f.Color = rgb(235, 235, 230)
		f.Transparency = 0.45
		f.CFrame = CFrame.new(pos + Vector3.new((math.random() - 0.5) * 0.15, 0, 0))
		f.Parent = workspace
		TweenService:Create(f, TweenInfo.new(0.9), {
			Transparency = 1, Size = f.Size * 2.5, CFrame = f.CFrame + cabeca.CFrame.LookVector * 0.6 + Vector3.new(0, 0.35, 0),
		}):Play()
		Debris:AddItem(f, 1)
	end
end

function AnimCorpo.aplicar(posados: { [Model]: boolean })
	local agora = os.clock()
	local agoraServ = workspace:GetServerTimeNow()
	local vistos: { [Model]: boolean } = {}
	for _, j in Players:GetPlayers() do
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 or hum.Sit then continue end
		local raiz, torso = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChild("Torso")
		local jRaiz, jPesc = motor(raiz, "RootJoint"), motor(torso, "Neck")
		local jD, jE = motor(torso, "Right Shoulder"), motor(torso, "Left Shoulder")
		if not jRaiz or not jPesc or not jD or not jE then continue end
		local alturaCabeca = 1 + Config.CABECA_STUDS / 2
		local posado = posados[char] == true
		local movendo = hum.MoveDirection.Magnitude > 0.1
		local bob = math.sin(agora * 7 + #j.Name) -- respiração (cada um num ritmo)

		-- ===== bebendo =====
		local inicio = char:GetAttribute("Bebendo") :: number?
		if inicio then
			local s = agoraServ - inicio
			local T = Config.BEBER_TEMPO
			local k = if s < 0.35 then suave(s / 0.35) elseif s < T - 0.35 then 1 else 1 - suave((s - (T - 0.35)) / 0.35)
			local mao = DESCANSO_D:Lerp(BOCA, k)
			jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, mao))
			local gole = if s > 0.35 and s < T - 0.35 then math.sin((s - 0.35) * 9) * 0.04 else 0 -- goladas
			jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(0.5 * k + gole, 0, 0))
			jRaiz.Transform = CFrame.identity
			copo(char, char:GetAttribute("BebendoDe") :: string? or "garrafa")
			vistos[char] = true
			continue
		end
		tirarCopo(char)

		-- ===== comendo: leva à boca, 3 mordidas (a comida diminui) e mastiga =====
		local inicioC = char:GetAttribute("Comendo") :: number?
		if inicioC then
			local s = agoraServ - inicioC
			local T = Config.COMER_TEMPO
			local k = if s < 0.35 then suave(s / 0.35) elseif s < T - 0.3 then 1 else 1 - suave((s - (T - 0.3)) / 0.3)
			-- cada mordida: a mão encosta na boca e afasta um pouco
			local fase = math.clamp((s - 0.35) / (T - 0.65), 0, 1) * 3
			local mordendo = s > 0.35 and s < T - 0.3
			local perto = if mordendo then 1 - math.abs(math.sin(fase * math.pi)) * 0.35 else 1
			local boca = Vector3.new(0.15, 1.15, -0.62)
			local mao = DESCANSO_D:Lerp(boca + Vector3.new(0.05, -0.2, -0.25) * (1 - perto), k)
			jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, mao))
			local mastiga = if mordendo then math.abs(math.sin(agora * 11)) * 0.07 else 0
			jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(0.08 * k - mastiga, 0, 0))
			jRaiz.Transform = CFrame.identity
			local c = comidaNaMao(char, char:GetAttribute("ComendoQue") :: string? or "comida")
			if c then
				local mordidas = math.clamp(math.floor(fase), 0, 3)
				if mordidas > c.mordidas then -- deu mais uma mordida: a comida diminui e caem migalhas
					c.mordidas = mordidas
					c.parte.Size *= 0.78
					migalhas(c.parte.Position, c.parte.Color)
				end
			end
			vistos[char] = true
			continue
		end
		tirarComida(char)

		-- ===== cansado =====
		if char:GetAttribute("Cansado") then
			local cabeca = char:FindFirstChild("Head")
			if cabeca and cabeca:IsA("BasePart") and agora - (ultimaFumaca[char] or 0) > 0.5 then
				ultimaFumaca[char] = agora
				respirar(cabeca)
			end
			if not posado and not movendo then
				-- mãos nas coxas, tronco curvado subindo e descendo com a respiração
				local tronco = CFrame.new(0, -0.15 + bob * 0.03, -0.1) * CFrame.Angles(-0.45 + bob * 0.05, 0, 0)
				local ombroD = (tronco * CFrame.new(1, 0.5, 0)).Position
				local ombroE = (tronco * CFrame.new(-1, 0.5, 0)).Position
				jRaiz.Transform = PosesArma.transform(jRaiz, tronco)
				jD.Transform = PosesArma.transform(jD, tronco:Inverse() * PosesArma.braco(ombroD, Vector3.new(0.55, -1.9, -0.6), PIVO_D))
				jE.Transform = PosesArma.transform(jE, tronco:Inverse() * PosesArma.braco(ombroE, Vector3.new(-0.55, -1.9, -0.6), PIVO_E))
				jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(0.35 + bob * 0.06, 0, 0))
			else
				-- andando ou armado: só inclina e respira pesado
				local inclina = CFrame.Angles(-0.18 + bob * 0.04, 0, 0)
				jRaiz.Transform = if posado then jRaiz.Transform * inclina else PosesArma.transform(jRaiz, inclina)
			end
			vistos[char] = true
			continue
		end

		-- ===== correndo =====
		if char:GetAttribute("Correndo") and movendo then
			local inclina = CFrame.Angles(-0.16, 0, 0)
			jRaiz.Transform = if posado then jRaiz.Transform * inclina else PosesArma.transform(jRaiz, inclina)
			vistos[char] = true
		end
	end
	-- quem parou de beber/correr/ofegar volta ao normal (o que está posado o EfeitosArma já cuida)
	for char in mexidos do
		if not vistos[char] then
			tirarCopo(char)
			tirarComida(char)
			if not posados[char] then
				local raiz, torso = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChild("Torso")
				for _, jt in { motor(raiz, "RootJoint"), motor(torso, "Neck"), motor(torso, "Right Shoulder"), motor(torso, "Left Shoulder") } do
					if jt then jt.Transform = CFrame.identity end
				end
			end
		end
	end
	mexidos = vistos
end

return AnimCorpo
