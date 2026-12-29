--!strict
-- Cada jogador ganha uma moto 160 com a cor/estado que escolheu.
-- Física arcade: uma caixa invisível (Raiz) desliza no chão; AlignOrientation mantém em pé/inclina,
-- LinearVelocity (plano XZ) empurra. Quem está sentado vira dono da física e pilota pelo cliente.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local MotoModelo = require(Shared.MotoModelo)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Rede = require(script.Parent.Rede)
local Personagens = require(script.Parent.Personagens)
local Zumbis = require(script.Parent.Zumbis)
local Ciclo = require(script.Parent.Ciclo)
local QuartelModelo = require(Shared.QuartelModelo)
local RuasModelo = require(Shared.RuasModelo)

local Motos = {}

local GIRO = CFrame.Angles(0, math.pi, 0)
local motos: { [Player]: Model } = {}
local soltas: { { modelo: Model, casa: CFrame, cor: string, desgaste: number } } = {} -- do quartel: qualquer um pega
local reconstruirDepois: { [Model]: boolean } = {}

local function invisivel(nome: string, cf: CFrame, pai: Instance): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = Vector3.one * 0.2
	p.CFrame = cf
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Parent = pai
	return p
end

local function junta(nome: string, pai: BasePart, filho: BasePart)
	local m = Instance.new("Motor6D")
	m.Name = nome
	m.Part0 = pai
	m.Part1 = filho
	m.C0 = pai.CFrame:ToObjectSpace(filho.CFrame)
	m.Parent = filho
end

-- onde o piloto põe as mãos e os pés (Controllers/AnimCorpo)
local function apoio(nome: string, pai: BasePart, pos: Vector3)
	local a = Instance.new("Attachment")
	a.Name = nome
	a.Position = pos
	a.Parent = pai
end

local function yawDe(cf: CFrame): number
	local look = cf.LookVector
	return math.atan2(-look.X, -look.Z)
end

local function postura(yaw: number): CFrame
	-- parada: inclinada para o lado do descanso
	return CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, -Config.MOTO_DESCANSO)
end

-- piloto entra no grupo da moto (não bate nos zumbis) e volta ao normal quando desce
local function grupoPiloto(char: Instance?, grupo: string)
	if not char then return end
	for _, p in char:GetDescendants() do
		if p:IsA("BasePart") then p.CollisionGroup = grupo end
	end
end

-- cf: posição no chão (y=0) e direção para onde a moto aponta (-Z = frente)
local function construir(c: { motoCor: string, motoDesgaste: number }, cf: CFrame, dono: Player?, gasolina: number?): Model
	local E = Config.MOTO_ESCALA
	local partes = MotoModelo.montar(c.motoCor, c.motoDesgaste)
	local modelo = Instance.new("Model")
	modelo.Name = "Moto160_" .. (if dono then dono.Name else "Quartel")
	local web = cf * GIRO -- sistema de pixels do modelo

	local raiz = Instance.new("Part")
	raiz.Name = "Raiz"
	raiz.Size = Vector3.new(1.6, 1.4, 7.4)
	raiz.CFrame = cf * CFrame.new(0, 0.7, 0)
	raiz.Transparency = 1
	raiz.CustomPhysicalProperties = PhysicalProperties.new(2, 0, 0, 100, 1) -- sem atrito: quem manda é o LinearVelocity
	raiz.CollisionGroup = "Motos"
	raiz.Parent = modelo
	modelo.PrimaryPart = raiz
	local escape = Instance.new("Attachment") -- de onde sai a fumaça (Controllers/Fumaca)
	escape.Name = "Escapamento"
	escape.Position = raiz.CFrame:PointToObjectSpace((web * CFrame.new(MotoModelo.ESCAPAMENTO * E)).Position)
	escape.Parent = raiz

	local cfGarfo = web * CFrame.new(MotoModelo.PIVO_GARFO * E) * CFrame.Angles(MotoModelo.INCLINACAO_GARFO, 0, 0)
	local cfRodaF = cfGarfo * CFrame.new(0, MotoModelo.EIXO_GARFO * E, 0)
	local cfRodaT = web * CFrame.new(MotoModelo.PIVO_RODA_T * E)
	local garfo = invisivel("Garfo", cfGarfo, modelo)
	local rodaF = invisivel("RodaF", cfRodaF, modelo)
	local rodaT = invisivel("RodaT", cfRodaT, modelo)
	junta("JGarfo", raiz, garfo)
	apoio("MaoD", garfo, MotoModelo.MAO_D * E); apoio("MaoE", garfo, MotoModelo.MAO_E * E)
	apoio("PeD", raiz, raiz.CFrame:PointToObjectSpace((web * CFrame.new(MotoModelo.PE_D * E)).Position)); apoio("PeE", raiz, raiz.CFrame:PointToObjectSpace((web * CFrame.new(MotoModelo.PE_E * E)).Position))
	-- farol: o garfo está no sistema do modelo (frente = +Z local), por isso a face "Back"
	local farol = Instance.new("SpotLight")
	farol.Name = "Farol"
	farol.Face = Enum.NormalId.Back
	farol.Brightness = 5
	farol.Range = 45
	farol.Angle = 55
	farol.Color = Color3.fromRGB(255, 236, 190)
	farol.Shadows = true
	farol.Enabled = Ciclo.estado().escuro > 0.3
	farol.Parent = garfo
	junta("JRodaF", garfo, rodaF)
	junta("JRodaT", raiz, rodaT)

	local esc = Vector3.one * E
	local visual = Instance.new("Folder")
	visual.Name = "Visual"
	visual.Parent = modelo
	for _, cx in partes.quadro do Caixas.criar(cx, web, esc, raiz, visual) end
	for _, cx in partes.garfo do Caixas.criar(cx, cfGarfo, esc, garfo, visual) end
	for _, cx in partes.rodaF do Caixas.criar(cx, cfRodaF, esc, rodaF, visual) end
	for _, cx in partes.rodaT do Caixas.criar(cx, cfRodaT, esc, rodaT, visual) end
	local descanso = Instance.new("Folder")
	descanso.Name = "Descanso"
	descanso.Parent = modelo
	for _, cx in partes.descanso do Caixas.criar(cx, web, esc, raiz, descanso) end

	local banco = Instance.new("VehicleSeat")
	banco.Name = "Banco"
	banco.Size = Vector3.new(1.4, 0.3, 1.8)
	banco.CFrame = CFrame.new((web * CFrame.new(MotoModelo.BANCO * E)).Position) * cf.Rotation
	banco.Transparency = 1
	banco.CanCollide = false
	banco.Massless = true
	banco.MaxSpeed = 0
	banco.Torque = 0
	banco.HeadsUpDisplay = false
	banco.Parent = modelo
	local solda = Instance.new("WeldConstraint")
	solda.Part0 = raiz
	solda.Part1 = banco
	solda.Parent = banco

	local centro = Instance.new("Attachment")
	centro.Name = "Centro"
	centro.Parent = raiz
	local estab = Instance.new("AlignOrientation")
	estab.Name = "Estabilizador"
	estab.Mode = Enum.OrientationAlignmentMode.OneAttachment
	estab.Attachment0 = centro
	estab.MaxTorque = 1e7
	estab.Responsiveness = 40
	estab.CFrame = postura(yawDe(cf))
	estab.Parent = raiz
	local motor = Instance.new("LinearVelocity")
	motor.Name = "Motor"
	motor.Attachment0 = centro
	motor.RelativeTo = Enum.ActuatorRelativeTo.World
	motor.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	motor.PrimaryTangentAxis = Vector3.xAxis
	motor.SecondaryTangentAxis = Vector3.zAxis
	motor.MaxForce = 3e4
	motor.PlaneVelocity = Vector2.zero
	motor.Parent = raiz

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pilotar"
	prompt.ObjectText = "Moto 160"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = raiz
	prompt.Triggered:Connect(function(j: Player)
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and not banco.Occupant and not hum.SeatPart then
			banco:Sit(hum)
		end
	end)

	local function mostrarDescanso(v: boolean)
		for _, p in descanso:GetChildren() do
			if p:IsA("BasePart") then p.Transparency = if v then 0 else 1 end
		end
	end

	local piloto: Instance? = nil
	banco:GetPropertyChangedSignal("Occupant"):Connect(function()
		local hum = banco.Occupant
		if hum then
			piloto = hum.Parent
			grupoPiloto(piloto, "Motos")
			prompt.Enabled = false
			mostrarDescanso(false)
			local j = Players:GetPlayerFromCharacter(hum.Parent)
			if j then pcall(raiz.SetNetworkOwner, raiz, j) end
		else
			grupoPiloto(piloto, "Default")
			piloto = nil
			prompt.Enabled = true
			mostrarDescanso(true)
			-- o cliente mexeu nas constraints só do lado dele: o servidor assume onde a moto parou
			estab.CFrame = postura(yawDe(raiz.CFrame))
			motor.PlaneVelocity = Vector2.zero
			pcall(raiz.SetNetworkOwner, raiz, nil)
			if reconstruirDepois[modelo] then
				reconstruirDepois[modelo] = nil
				local d = Players:GetPlayerByUserId(modelo:GetAttribute("Dono") :: number)
				if d then Motos.reconstruir(d) end
			end
		end
	end)

	modelo:SetAttribute("Tanque", Config.MOTO_TANQUE) -- gasolina: Systems/Combustivel
	modelo:SetAttribute("Combustivel", gasolina or Config.MOTO_COMECA)
	if dono then modelo:SetAttribute("Dono", dono.UserId) end
	CollectionService:AddTag(modelo, "Moto")
	modelo.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- com StreamingEnabled chega inteiro no cliente
	modelo.Parent = workspace:FindFirstChild("Motos") or workspace
	return modelo
end

local function noChao(cf: CFrame): CFrame
	return CFrame.new(cf.Position.X, 0, cf.Position.Z) * CFrame.Angles(0, yawDe(cf), 0)
end

-- caiu do mapa ou afundou no rio
local function perdida(p: Vector3): boolean
	return p.Y < -30 or (Config.MAPA_ESTILO == "escola" and p.Y < -5 and RuasModelo.noRio(p, 0))
end

local function ocupada(m: Model): boolean
	local banco = m:FindFirstChild("Banco")
	return banco ~= nil and banco:IsA("VehicleSeat") and banco.Occupant ~= nil
end

-- refaz a moto (nova cor/estado) no mesmo lugar
function Motos.reconstruir(j: Player)
	local m = motos[j]
	if not m or not m.PrimaryPart then return end
	if ocupada(m) then
		reconstruirDepois[m] = true
		return
	end
	local cf = noChao(m.PrimaryPart.CFrame)
	local gasolina = m:GetAttribute("Combustivel") :: number?
	m:Destroy()
	motos[j] = construir(Personagens.obter(j), cf, j, gasolina)
end

local function pertoDe(j: Player): CFrame?
	local char = j.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then return nil end
	if Config.MAPA_ESTILO == "escola" and RuasModelo.noRio(hrp.Position, 2) then -- nadando: a moto espera na beira da cidade
		local a = RuasModelo.giro(RuasModelo.RIO.rua)
		local x = hrp.Position.X * math.cos(a) - hrp.Position.Z * math.sin(a)
		return noChao(CFrame.new(RuasModelo.ponto(RuasModelo.RIO.rua, x, RuasModelo.RIO.de - 7)))
	end
	return noChao(hrp.CFrame * CFrame.new(6, 0, 0))
end

function Motos.trazer(j: Player)
	local cf = pertoDe(j)
	if not cf then return end
	local m = motos[j]
	if not m or not m.Parent or not m.PrimaryPart then
		motos[j] = construir(Personagens.obter(j), cf, j)
		return
	end
	if ocupada(m) then return end
	local raiz = m.PrimaryPart
	m:PivotTo(cf * CFrame.new(0, 0.7, 0))
	raiz.AssemblyLinearVelocity = Vector3.zero
	raiz.AssemblyAngularVelocity = Vector3.zero
	local estab = raiz:FindFirstChild("Estabilizador")
	if estab and estab:IsA("AlignOrientation") then estab.CFrame = postura(yawDe(cf)) end
end

-- atropelo: zumbis na frente (ou atrás, de ré) da moto em movimento levam dano pela velocidade
local function atropelos()
	local todas: { Model } = {}
	for _, m in motos do table.insert(todas, m) end
	for _, s in soltas do table.insert(todas, s.modelo) end
	for _, m in todas do
		local raiz = m.PrimaryPart
		local banco = m:FindFirstChild("Banco")
		if not raiz or not banco or not banco:IsA("VehicleSeat") or not banco.Occupant then continue end
		local v = raiz.AssemblyLinearVelocity
		local horiz = Vector3.new(v.X, 0, v.Z)
		local vel = horiz.Magnitude
		if vel < Config.ATROPELO_VEL_MIN then continue end
		local dir = horiz.Unit
		local motorista = Players:GetPlayerFromCharacter(banco.Occupant.Parent)
		for _, z in CollectionService:GetTagged("Zumbi") do
			if not z:IsA("Model") then continue end
			local alvo = z:FindFirstChild("HumanoidRootPart")
			if not alvo or not alvo:IsA("BasePart") then continue end
			local meiaLargura = alvo.Size.X / 2
			local rel = raiz.CFrame:PointToObjectSpace(alvo.Position)
			if math.abs(rel.X) < 0.8 + meiaLargura and math.abs(rel.Y) < 4 and math.abs(rel.Z) < 3.7 + meiaLargura then
				local morreu, tipo = Zumbis.atropelar(z, dir, vel)
				if morreu ~= nil then
					if motorista then Rede.para(motorista, "Atropelou", morreu, tipo, vel) end
					Rede.todos("EfeitoAtropelo", alvo.Position, dir * vel)
				end
			end
		end
	end
end

function Motos.init()
	pcall(PhysicsService.RegisterCollisionGroup, PhysicsService, "Motos")
	pcall(PhysicsService.RegisterCollisionGroup, PhysicsService, "Zumbis")
	PhysicsService:CollisionGroupSetCollidable("Motos", "Zumbis", false)
	RunService.Heartbeat:Connect(atropelos)
	Personagens.aoNascer(function(j: Player, char: Model)
		local m = motos[j]
		if m and m.Parent then return end
		char:WaitForChild("HumanoidRootPart")
		local cf = pertoDe(j)
		if cf then motos[j] = construir(Personagens.obter(j), cf, j) end
	end)
	Personagens.aoMudar(function(j: Player)
		Motos.reconstruir(j)
	end)
	Rede.on("TrazerMoto", Config.INTERVALO_TRAZER_MOTO, function(j: Player)
		Motos.trazer(j)
	end)
	Players.PlayerRemoving:Connect(function(j)
		local m = motos[j]
		if m then
			reconstruirDepois[m] = nil
			m:Destroy()
		end
		motos[j] = nil
	end)
end

function Motos.start()
	if Config.MAPA_ESTILO == "escola" then
		local pos, giro = QuartelModelo.quadro()
		local quadro = CFrame.new(pos) * CFrame.Angles(0, giro, 0)
		for _, l in QuartelModelo.MOTOS do
			local casa = CFrame.new(quadro * l.pos) * CFrame.Angles(0, giro + math.rad(l.giro), 0)
			table.insert(soltas, { modelo = construir({ motoCor = l.cor, motoDesgaste = l.desgaste }, casa, nil), casa = casa, cor = l.cor, desgaste = l.desgaste })
		end
	end
	-- moto que caiu do mapa volta para perto do dono
	while true do
		task.wait(2)
		local acesa = Ciclo.estado().escuro > 0.3
		local function farol(m: Model)
			local g = m:FindFirstChild("Garfo")
			local f = g and g:FindFirstChild("Farol")
			if f and f:IsA("SpotLight") then f.Enabled = acesa end
		end
		for _, m in motos do farol(m) end
		for _, s in soltas do
			farol(s.modelo)
			local raiz = s.modelo.PrimaryPart
			if (not s.modelo.Parent or not raiz or perdida(raiz.Position)) and not ocupada(s.modelo) then
				s.modelo:Destroy()
				s.modelo = construir({ motoCor = s.cor, motoDesgaste = s.desgaste }, s.casa, nil)
			end
		end
		for j, m in motos do
			local raiz = m.PrimaryPart
			if raiz and perdida(raiz.Position) and not ocupada(m) then
				Motos.trazer(j)
			end
		end
	end
end

return Motos
