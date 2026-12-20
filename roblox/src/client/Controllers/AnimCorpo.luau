--!strict
-- Animações do corpo de TODOS os personagens (fora as das armas), em cima do que o Roblox e o EfeitosArma fazem:
--   bebendo: a mão direita leva a garrafa (ou a caneca do poço) até a boca e a cabeça inclina para trás;
--   comendo: a mão leva a comida à boca, dá mordidas (a comida diminui a cada uma) e a cabeça mastiga;
--   cansado: parado e sem arma, curva o tronco com as mãos nas coxas, ofegando; andando ou armado, só inclina e
--            respira pesado. Sai fumacinha de respiração;
--   correndo: tronco inclinado para a frente;
--   vasculhando um carro: debruçado para dentro pela porta, as duas mãos remexendo;
--   se tratando: bandagem (braço esquerdo na frente e a mão direita dá voltas com o rolo, que vai acabando),
--                analgésico (frasco à boca e a cabeça joga para trás para engolir), kit (segura a bolsa aberta na
--                mão esquerda e a direita vai e volta tirando as coisas e aplicando no braço);
--   sangrando: gotas de sangue caem do corpo e mancham o chão (mais rápido quando é forte);
--   pouca vida: anda mancando (o corpo cai para um lado a cada passo);
--   infecção: antibiótico (cápsula à boca), soro (injeta no braço esquerdo), tosse (curva o corpo com a mão na
--             boca e solta gotinhas) e, no estágio terminal, tremedeira;
--   frio: fumacinha de respiração; frio forte: o corpo treme e, parado sem arma, abraça o próprio corpo;
--   calor forte: gotas de suor pingando da cabeça;
--   na metralhadora da viatura: em pé no meio do anel (pernas retas por cima do "sentado"), o corpo gira junto com a
--   arma, as mãos nas manoplas e a cabeça acompanhando a altura da mira.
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
local MetralhadoraModelo = require(Shared:WaitForChild("MetralhadoraModelo") :: ModuleScript) :: any

local mexidos: { [Model]: boolean } = {}
local copos: { [Model]: BasePart } = {}
local ultimaFumaca: { [Model]: number } = {}
local ultimaGota: { [Model]: number } = {}
local tosseVista: { [Model]: number } = {}
local ultimoSuor: { [Model]: number } = {}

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

-- item de cura na mão (só neste cliente): rolo de bandagem / frasco de analgésico na direita, kit aberto na esquerda
local curas: { [Model]: { id: string, parte: BasePart } } = {}

local function peca(tam: Vector3, cor: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
	p.Size = tam
	p.Color = cor
	p.Material = mat
	return p
end

local function grudar(base: BasePart, p: BasePart, c0: CFrame)
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = base, p, c0
	w.Parent = p
	p.Parent = base
end

local function curaNaMao(char: Model, id: string): BasePart?
	local c = curas[char]
	if c and c.id == id and c.parte.Parent then return c.parte end
	if c then c.parte:Destroy() end
	curas[char] = nil
	local braco = char:FindFirstChild(if id == "kit" then "Left Arm" else "Right Arm")
	if not braco or not braco:IsA("BasePart") then return nil end
	local p: Part
	if id == "kit" then
		-- bolsa verde aberta, deitada na palma (em pé com o braço esticado para a frente), com a cruz branca
		p = peca(Vector3.new(1.1, 0.45, 0.8), rgb(46, 107, 69), Enum.Material.Fabric)
		grudar(braco, p, CFrame.new(0, -1.15, -0.28) * CFrame.Angles(math.rad(-90), 0, 0))
		grudar(p, peca(Vector3.new(0.12, 0.04, 0.5), rgb(242, 237, 224), Enum.Material.SmoothPlastic), CFrame.new(0, 0.24, 0))
		grudar(p, peca(Vector3.new(0.5, 0.04, 0.12), rgb(242, 237, 224), Enum.Material.SmoothPlastic), CFrame.new(0, 0.24, 0))
		grudar(p, peca(Vector3.new(1.1, 0.5, 0.06), rgb(36, 87, 58), Enum.Material.Fabric), CFrame.new(0, 0.42, 0.4) * CFrame.Angles(math.rad(-25), 0, 0)) -- tampa aberta
		grudar(p, peca(Vector3.new(0.3, 0.12, 0.3), rgb(233, 228, 214), Enum.Material.Fabric), CFrame.new(-0.25, 0.25, -0.15)) -- rolo de gaze
	elseif id == "antibiotico" then
		p = peca(Vector3.new(0.3, 0.04, 0.22), rgb(201, 205, 210), Enum.Material.Foil) -- cartela
		grudar(braco, p, CFrame.new(0, -1.06, -0.12))
		grudar(p, peca(Vector3.new(0.1, 0.05, 0.06), rgb(176, 42, 32), Enum.Material.SmoothPlastic), CFrame.new(-0.07, 0.04, 0))
	elseif id == "soro" then
		-- seringa apontando para a frente da mão (agulha para a frente)
		p = peca(Vector3.new(0.12, 0.12, 0.5), rgb(216, 230, 232), Enum.Material.Glass)
		p.Transparency = 0.55 -- tubo transparente: dá para ver o soro saindo
		grudar(braco, p, CFrame.new(0, -1.05, -0.2))
		grudar(p, peca(Vector3.new(0.09, 0.09, 0.36), rgb(94, 194, 106), Enum.Material.Neon), CFrame.new(0, 0, -0.02))
		grudar(p, peca(Vector3.new(0.12, 0.12, 0.14), rgb(232, 138, 42), Enum.Material.Plastic), CFrame.new(0, 0, 0.3))
		grudar(p, peca(Vector3.new(0.03, 0.03, 0.2), rgb(154, 160, 166), Enum.Material.Metal), CFrame.new(0, 0, -0.35))
	elseif id == "remedio" then
		p = peca(Vector3.new(0.2, 0.32, 0.2), rgb(217, 120, 42), Enum.Material.Glass)
		grudar(braco, p, CFrame.new(0, -1.05, -0.12) * CFrame.Angles(math.rad(-90), 0, 0))
		grudar(p, peca(Vector3.new(0.22, 0.08, 0.22), rgb(233, 228, 214), Enum.Material.Plastic), CFrame.new(0, 0.2, 0))
	else
		p = peca(Vector3.new(0.3, 0.3, 0.36), rgb(233, 228, 214), Enum.Material.Fabric) -- rolo de bandagem
		grudar(braco, p, CFrame.new(0, -1.08, -0.1))
	end
	p.Name = "Cura"
	curas[char] = { id = id, parte = p }
	return p
end

local function tirarCura(char: Model)
	local c = curas[char]
	if c then c.parte:Destroy() end
	curas[char] = nil
end

-- gota de sangue caindo de algum lugar do corpo e deixando uma mancha no chão (some devagar)
local filtroGota = RaycastParams.new()
filtroGota.FilterType = Enum.RaycastFilterType.Exclude
local function gota(char: Model)
	local nomes = { "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
	local parte = char:FindFirstChild(nomes[math.random(1, #nomes)])
	if not parte or not parte:IsA("BasePart") then return end
	local origem = (parte.CFrame * CFrame.new((math.random() - 0.5) * 0.8, (math.random() - 0.5) * 1.4, (math.random() - 0.5) * 0.8)).Position
	filtroGota.FilterDescendantsInstances = { char }
	local res = workspace:Raycast(origem, Vector3.new(0, -8, 0), filtroGota)
	local chao = if res then res.Position else origem - Vector3.new(0, 3, 0)
	local g = peca(Vector3.new(0.09, 0.16, 0.09), rgb(120, 10, 10), Enum.Material.SmoothPlastic)
	g.Anchored = true
	g.CFrame = CFrame.new(origem)
	g.Parent = workspace
	local queda = math.sqrt(math.max(0.05, (origem.Y - chao.Y)) / 20)
	TweenService:Create(g, TweenInfo.new(queda, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(chao + Vector3.new(0, 0.08, 0)) }):Play()
	Debris:AddItem(g, queda + 0.05)
	task.delay(queda, function()
		local t = 0.25 + math.random() * 0.35
		local m = peca(Vector3.new(t, 0.03, t * (0.7 + math.random() * 0.6)), rgb(95, 8, 8), Enum.Material.SmoothPlastic)
		m.Anchored = true
		m.Name = "Sangue"
		m.CFrame = CFrame.new(chao + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, math.random() * math.pi, 0)
		m.Parent = workspace
		TweenService:Create(m, TweenInfo.new(12, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
		Debris:AddItem(m, 12)
	end)
end

function AnimCorpo.aplicar(posados: { [Model]: boolean })
	local agora = os.clock()
	local agoraServ = workspace:GetServerTimeNow()
	local vistos: { [Model]: boolean } = {}
	for _, j in Players:GetPlayers() do
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then continue end
		-- sangrando: gotas (forte, mais rápido), até em cima da moto
		local sangra = char:GetAttribute("Sangrando") :: number?
		if sangra and agora - (ultimaGota[char] or 0) > (if sangra >= 2 then 0.22 else 0.65) * (0.7 + math.random() * 0.6) then
			ultimaGota[char] = agora
			gota(char)
		end
		-- ===== na metralhadora da viatura (sentado num assento invisível, mas em pé no anel) =====
		local seat = hum.SeatPart
		if seat and seat.Name == "Atirador" then
			local raizA, torsoA = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChild("Torso")
			local pasta = seat.Parent
			local arma = pasta and pasta:FindFirstChild("Arma")
			local giro = pasta and pasta:FindFirstChild("Giro")
			local jG = giro and giro:FindFirstChild("JGiro")
			local jR, jN = motor(raizA, "RootJoint"), motor(torsoA, "Neck")
			local jBD, jBE = motor(torsoA, "Right Shoulder"), motor(torsoA, "Left Shoulder")
			local jPD, jPE = motor(torsoA, "Right Hip"), motor(torsoA, "Left Hip")
			if raizA and raizA:IsA("BasePart") and arma and arma:IsA("BasePart") and jG and jG:IsA("Motor6D") and jR and jN and jBD and jBE then
				local _, yaw, _ = jG.Transform:ToEulerAnglesYXZ()
				local tronco = CFrame.Angles(0, yaw, 0)
				jR.Transform = PosesArma.transform(jR, tronco)
				if jPD then jPD.Transform = CFrame.identity end -- pernas retas: em pé
				if jPE then jPE.Transform = CFrame.identity end
				local maoD = raizA.CFrame:PointToObjectSpace((arma.CFrame * CFrame.new(MetralhadoraModelo.MAO_D)).Position)
				local maoE = raizA.CFrame:PointToObjectSpace((arma.CFrame * CFrame.new(MetralhadoraModelo.MAO_E)).Position)
				local bD = PosesArma.braco((tronco * CFrame.new(1, 0.5, 0)).Position, maoD, PIVO_D)
				local bE = PosesArma.braco((tronco * CFrame.new(-1, 0.5, 0)).Position, maoE, PIVO_E)
				jBD.Transform = PosesArma.transform(jBD, tronco:Inverse() * bD)
				jBE.Transform = PosesArma.transform(jBE, tronco:Inverse() * bE)
				local px = select(1, (arma.CFrame - arma.Position):ToEulerAnglesYXZ())
				jN.Transform = PosesArma.transform(jN, CFrame.new(0, 1 + Config.CABECA_STUDS / 2, 0) * CFrame.Angles(-px * 0.5, 0, 0))
				vistos[char] = true
			end
			continue
		end
		if hum.Sit then continue end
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

		-- ===== se tratando =====
		local inicioT = char:GetAttribute("Curando") :: number?
		local com = char:GetAttribute("CurandoCom") :: string?
		if inicioT and com then
			local s = agoraServ - inicioT
			local T = char:GetAttribute("CuraTempo") :: number? or 3
			local k = if s < 0.3 then suave(s / 0.3) elseif s < T - 0.3 then 1 else 1 - suave((s - (T - 0.3)) / 0.3)
			local item = curaNaMao(char, com)
			if com == "remedio" or com == "antibiotico" then
				-- frasco à boca; no fim, a cabeça joga para trás para engolir
				local mao = DESCANSO_D:Lerp(Vector3.new(0.15, 1.2, -0.7), k)
				jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, mao))
				local engole = suave((s - T * 0.45) / (T * 0.3)) * k
				jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(0.45 * engole, 0, 0))
			else
				local descansoE = Vector3.new(-1.5, -1, 0)
				if com == "soro" then
					-- braço esquerdo na frente; a mão direita leva a seringa até ele e aperta o êmbolo
					local maoE = descansoE:Lerp(Vector3.new(-0.2, -0.2, -1.15), k)
					local aperta = suave((s - T * 0.4) / (T * 0.25))
					local maoD = DESCANSO_D:Lerp(Vector3.new(0.35, 0.1 - aperta * 0.12, -1.05), k)
					jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, maoE))
					jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, maoD))
					if item then -- o soro vai entrando: o líquido some
						local liq = item:FindFirstChildWhichIsA("Part")
						if liq then liq.Transparency = math.clamp(aperta, 0, 0.9) end
					end
				elseif com == "kit" then
					-- bolsa aberta na esquerda; a direita vai até ela e volta aplicando no braço esquerdo
					local maoE = descansoE:Lerp(Vector3.new(-0.45, -0.35, -1.35), k)
					local vai = (math.sin(s * 4.5) + 1) / 2
					local maoD = DESCANSO_D:Lerp(Vector3.new(-0.3, -0.05, -1.25):Lerp(Vector3.new(-0.95, 0.15, -0.45), vai), k)
					jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, maoE))
					jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, maoD))
				else
					-- bandagem: antebraço esquerdo na frente, a mão direita dá voltas com o rolo
					local maoE = descansoE:Lerp(Vector3.new(-0.15, -0.15, -1.15), k)
					local a = s * 9
					local volta = Vector3.new(-0.05, -0.05 + math.sin(a) * 0.3, -1.05 + math.cos(a) * 0.3)
					jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, maoE))
					jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, DESCANSO_D:Lerp(volta, k)))
					if item then -- o rolo vai acabando
						local resto = 1 - math.clamp(s / T, 0, 1) * 0.6
						item.Size = Vector3.new(0.3, 0.3, 0.36) * resto
					end
				end
				jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(-0.4 * k, 0.15 * k, 0))
			end
			jRaiz.Transform = CFrame.identity
			vistos[char] = true
			continue
		end
		tirarCura(char)

		-- ===== vasculhando um carro: debruçado para dentro pela porta, as duas mãos remexendo =====
		local inicioV = char:GetAttribute("Vasculhando") :: number?
		local sv = if inicioV then agoraServ - inicioV else 99
		if sv < 6 and not posado then
			local k = suave(math.min(sv / 0.45, 1))
			local mexe = math.sin(sv * 8)
			local mexe2 = math.sin(sv * 8 + 1.7)
			jRaiz.Transform = PosesArma.transform(jRaiz, CFrame.Angles(-0.6 * k, 0, 0))
			jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(-0.3 * k, 0.25 * mexe * k, 0))
			local maoD = DESCANSO_D:Lerp(Vector3.new(0.5 + mexe * 0.18, -0.55 + mexe2 * 0.12, -1.4), k)
			local maoE = Vector3.new(-1.5, -1, 0):Lerp(Vector3.new(-0.5 - mexe2 * 0.18, -0.5 + mexe * 0.12, -1.35), k)
			jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, maoD))
			jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, maoE))
			vistos[char] = true
			continue
		end

		-- ===== infecção: tosse e tremedeira =====
		local tosse = char:GetAttribute("Tosse") :: number?
		local st = if tosse then agoraServ - tosse else 99
		if st < 1.3 then
			local forte = 1 - suave(st / 1.3)
			local solavanco = math.abs(math.sin(st * 16)) * forte
			local curva = CFrame.Angles(-0.12 - 0.22 * solavanco, 0, 0)
			jRaiz.Transform = if posado then jRaiz.Transform * curva else PosesArma.transform(jRaiz, curva)
			jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(-0.25 * solavanco, 0, 0))
			if not posado then -- mão esquerda na boca
				local k = suave(math.min(st, 1.3 - st) / 0.25)
				jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, Vector3.new(-1.5, -1, 0):Lerp(Vector3.new(-0.15, 1.15, -0.7), k)))
			end
			local cabeca = char:FindFirstChild("Head")
			if tosse and tosseVista[char] ~= tosse and cabeca and cabeca:IsA("BasePart") then
				tosseVista[char] = tosse
				for _ = 1, 6 do -- gotinhas escuras saindo da boca
					local f = peca(Vector3.one * (0.05 + math.random() * 0.05), rgb(70, 90, 50), Enum.Material.SmoothPlastic)
					f.Anchored = true
					local boca = (cabeca.CFrame * CFrame.new(0, -0.3, -0.85)).Position
					f.CFrame = CFrame.new(boca)
					f.Parent = workspace
					local alvo = boca + cabeca.CFrame.LookVector * (0.8 + math.random() * 0.8) + Vector3.new((math.random() - 0.5) * 0.6, -1.2 - math.random(), (math.random() - 0.5) * 0.6)
					TweenService:Create(f, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(alvo), Transparency = 1 }):Play()
					Debris:AddItem(f, 0.6)
				end
			end
			vistos[char] = true
		end
		if (char:GetAttribute("Infeccao") :: number? or 0) >= 90 then -- terminal: tremendo
			local tr = CFrame.Angles((math.random() - 0.5) * 0.05, (math.random() - 0.5) * 0.04, (math.random() - 0.5) * 0.05)
			jRaiz.Transform = if posado or vistos[char] then jRaiz.Transform * tr else PosesArma.transform(jRaiz, tr)
			vistos[char] = true
		end

		-- ===== frio e calor =====
		local frioN = char:GetAttribute("Frio") :: number? or 0
		local calorN = char:GetAttribute("Calor") :: number? or 0
		local cabecaC = char:FindFirstChild("Head")
		if frioN > 0 and cabecaC and cabecaC:IsA("BasePart") and agora - (ultimaFumaca[char] or 0) > 1.3 then
			ultimaFumaca[char] = agora
			respirar(cabecaC)
		end
		if frioN >= 2 then
			local tr = CFrame.Angles((math.random() - 0.5) * 0.03, 0, (math.random() - 0.5) * 0.05)
			jRaiz.Transform = if posado or vistos[char] then jRaiz.Transform * tr else PosesArma.transform(jRaiz, tr)
			if not posado and not movendo then -- abraçando o corpo para esquentar
				local esfrega = math.sin(agora * 14) * 0.08
				jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, Vector3.new(-0.55, 0.05 + esfrega, -0.65)))
				jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, Vector3.new(0.55, 0.15 - esfrega, -0.6)))
			end
			vistos[char] = true
		end
		-- perto da fogueira, parado e de mãos livres: mãos estendidas pro fogo, esfregando de vez em quando
		if char:GetAttribute("Aquecendo") and not posado and not movendo then
			local esfrega = math.max(0, math.sin(agora * 0.9)) * math.sin(agora * 16) * 0.12
			jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, Vector3.new(0.35 + esfrega, -0.15, -1.55)))
			jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, Vector3.new(-0.35 + esfrega, -0.1, -1.55)))
			vistos[char] = true
		end
		-- molhado fora da chuva: pingando dos braços e da roupa
		local mo = char:GetAttribute("Molhado") :: number? or 0
		if mo > 30 and (workspace:GetAttribute("Chuva") :: number? or 0) < 0.1 and agora - (ultimoSuor[char] or 0) > 1.2 - mo / 100 then
			ultimoSuor[char] = agora
			local braco = char:FindFirstChild(if math.random() < 0.5 then "Left Arm" else "Right Arm")
			if braco and braco:IsA("BasePart") then
				local g = Instance.new("Part")
				g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch, g.CastShadow = true, false, false, false, false
				g.Size = Vector3.new(0.06, 0.1, 0.06)
				g.Color = rgb(170, 195, 215)
				g.Transparency = 0.3
				local de = (braco.CFrame * CFrame.new(0, -1, 0)).Position
				g.CFrame = CFrame.new(de)
				g.Parent = workspace
				TweenService:Create(g, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(de - Vector3.new(0, 2.5, 0)), Transparency = 1 }):Play()
				Debris:AddItem(g, 0.55)
			end
		end
		if calorN >= 2 and cabecaC and cabecaC:IsA("BasePart") and agora - (ultimoSuor[char] or 0) > 0.6 then
			ultimoSuor[char] = agora
			local g = Instance.new("Part")
			g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch, g.CastShadow = true, false, false, false, false
			g.Size = Vector3.new(0.07, 0.12, 0.07)
			g.Color = rgb(190, 225, 240)
			g.Material = Enum.Material.Glass
			g.Transparency = 0.2
			local de = (cabecaC.CFrame * CFrame.new((math.random() - 0.5) * 1.4, 0.3, (math.random() - 0.5) * 1.4)).Position
			g.CFrame = CFrame.new(de)
			g.Parent = workspace
			TweenService:Create(g, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(de - Vector3.new(0, 2.5, 0)), Transparency = 1 }):Play()
			Debris:AddItem(g, 0.75)
		end

		-- ===== pouca vida: mancando =====
		if hum.Health < Config.VIDA_MANCANDO and movendo then
			local passo = math.sin(agora * 5.5)
			local manca = CFrame.new(0, -math.max(0, passo) * 0.18, 0) * CFrame.Angles(-0.12, 0, passo * 0.09)
			jRaiz.Transform = if posado then jRaiz.Transform * manca else PosesArma.transform(jRaiz, manca)
			vistos[char] = true
		end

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
			tirarCura(char)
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
