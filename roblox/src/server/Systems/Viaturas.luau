--!strict
-- Viaturas 4x4 do exército (Shared/ViaturaModelo), paradas em Config.VIATURAS_NO_MAPA; qualquer um pega.
-- 6 lugares sentados: motorista (VehicleSeat) + 1 na cabine e 4 nos bancos da carroceria (Seat); e a carroceria
-- comprida tem espaço para ir EM PÉ (piso e laterais colidem, quem está em pé vai junto com ela andando).
-- "Dirigir" (E) senta no volante; "Sentar" (F) no lugar livre mais perto; "Em pé na carroceria" (G) sobe lá atrás.
-- Espaço desce.
-- Mesma física arcade da moto: caixa invisível (Raiz) sem atrito, AlignOrientation mantém em pé e LinearVelocity
-- (plano XZ) empurra; quem dirige vira dono da física e o controle é o mesmo do cliente (Pilotagem), com outros
-- números. Quem está dentro não bate nos zumbis: o atropelo é calculado aqui, com mais força que o da moto.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ViaturaModelo = require(Shared.ViaturaModelo)
local QuartelModelo = require(Shared.QuartelModelo)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Rede = require(script.Parent.Rede)
local Zumbis = require(script.Parent.Zumbis)
local Ciclo = require(script.Parent.Ciclo)

local Viaturas = {}

local GIRO = CFrame.Angles(0, math.pi, 0)
type Viatura = { modelo: Model, raiz: BasePart, volante: VehicleSeat, lugares: { Seat }, casa: CFrame, farois: { SpotLight } }
local viaturas: { Viatura } = {}

local function yawDe(cf: CFrame): number
	local look = cf.LookVector
	return math.atan2(-look.X, -look.Z)
end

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

-- quem está dentro entra no grupo dos veículos (não bate nos zumbis) e volta ao normal quando desce
local function grupo(char: Instance?, nome: string)
	if not char then return end
	for _, p in char:GetDescendants() do
		if p:IsA("BasePart") then p.CollisionGroup = nome end
	end
end

local function ocupantes(v: Viatura): number
	local n = if v.volante.Occupant then 1 else 0
	for _, s in v.lugares do
		if s.Occupant then n += 1 end
	end
	return n
end

-- cf: no chão, olhando para onde a viatura aponta (-Z = frente)
local function construir(cf: CFrame): Viatura
	local mod = ViaturaModelo.montar()
	local modelo = Instance.new("Model")
	modelo.Name = "Viatura4x4"
	local web = cf * GIRO -- sistema do modelo (frente = +Z)

	local raiz = Instance.new("Part")
	raiz.Name = "Raiz"
	-- a caixa vai do chão até o piso da carroceria e cobre o comprimento todo (o meio fica em CENTRO_Z)
	raiz.Size = Vector3.new(ViaturaModelo.LARGURA - 0.4, ViaturaModelo.PISO, ViaturaModelo.COMPRIMENTO - 0.8)
	raiz.CFrame = cf * CFrame.new(0, ViaturaModelo.PISO / 2, -ViaturaModelo.CENTRO_Z)
	raiz.Transparency = 1
	raiz.CustomPhysicalProperties = PhysicalProperties.new(1.5, 0, 0, 100, 1) -- sem atrito: quem manda é o LinearVelocity
	raiz.CollisionGroup = "Motos"
	raiz.Parent = modelo
	modelo.PrimaryPart = raiz
	local escape = Instance.new("Attachment") -- de onde sai a fumaça (Controllers/Fumaca)
	escape.Name = "Escapamento"
	escape.Position = raiz.CFrame:PointToObjectSpace((web * CFrame.new(ViaturaModelo.ESCAPAMENTO)).Position)
	escape.Parent = raiz

	local visual = Instance.new("Folder")
	visual.Name = "Visual"
	visual.Parent = modelo
	for _, cx in mod.corpo do Caixas.criar(cx, web, Vector3.one, raiz, visual) end
	-- paredes que colidem (invisíveis): laterais e tampa da carroceria, cabine e capô
	for _, cx in mod.solidos do
		local p = Instance.new("Part")
		p.Name = "Parede"
		p.Size = cx.s
		p.CFrame = web * CFrame.new(cx.o + cx.s / 2)
		p.Transparency = 1
		p.CanCollide = true
		p.CanTouch = false
		p.Massless = true
		p.CollisionGroup = "Motos"
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = raiz, p
		w.Parent = p
		p.Parent = modelo
	end
	-- rodas: peça invisível no centro de cada uma, presa por Motor6D (o cliente gira e vira as da frente)
	for nome, centro in ViaturaModelo.RODAS do
		local cfRoda = web * CFrame.new(centro)
		local p = invisivel("Roda" .. nome, cfRoda, modelo)
		local m = Instance.new("Motor6D")
		m.Name = "J" .. nome
		m.Part0 = raiz
		m.Part1 = p
		m.C0 = raiz.CFrame:ToObjectSpace(cfRoda)
		m.Parent = p
		for _, cx in mod.rodas[nome] do Caixas.criar(cx, cfRoda, Vector3.one, p, visual) end
	end
	-- faróis (acendem à noite)
	local farois: { SpotLight } = {}
	for _, x in { 1.9, -1.9 } do
		local p = invisivel("Farol", web * CFrame.new(x, 3.5, 7.9), modelo)
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = raiz, p
		w.Parent = p
		local luz = Instance.new("SpotLight")
		luz.Face = Enum.NormalId.Back -- frente do modelo (+Z)
		luz.Brightness = 4
		luz.Range = 50
		luz.Angle = 60
		luz.Color = Color3.fromRGB(255, 236, 190)
		luz.Shadows = x > 0
		luz.Enabled = Ciclo.estado().escuro > 0.3
		luz.Parent = p
		table.insert(farois, luz)
	end

	-- lugares
	local volante: VehicleSeat? = nil
	local lugares: { Seat } = {}
	for i, b in mod.bancos do
		local s: BasePart
		if b.motorista then
			local vs = Instance.new("VehicleSeat")
			vs.MaxSpeed = 0
			vs.Torque = 0
			vs.HeadsUpDisplay = false
			vs.Name = "Banco"
			volante = vs
			s = vs
		else
			local ss = Instance.new("Seat")
			ss.Name = "Lugar" .. i
			table.insert(lugares, ss)
			s = ss
		end
		local pos = b.pos - Vector3.new(0, 0.1, 0)
		s.Size = Vector3.new(1.6, 0.2, 1.6)
		s.CFrame = web * CFrame.lookAt(pos, pos + b.olha)
		s.Transparency = 1
		s.CanCollide = false
		s.CanTouch = false -- não senta sozinho encostando; só pelo aviso
		s.Massless = true
		s.Parent = modelo
		local solda = Instance.new("WeldConstraint")
		solda.Part0 = raiz
		solda.Part1 = s
		solda.Parent = s
	end
	assert(volante, "viatura sem volante")

	-- física
	local centro = Instance.new("Attachment")
	centro.Name = "Centro"
	centro.Parent = raiz
	local estab = Instance.new("AlignOrientation")
	estab.Name = "Estabilizador"
	estab.Mode = Enum.OrientationAlignmentMode.OneAttachment
	estab.Attachment0 = centro
	estab.MaxTorque = 5e7
	estab.Responsiveness = 30
	estab.CFrame = CFrame.Angles(0, yawDe(cf), 0)
	estab.Parent = raiz
	local motor = Instance.new("LinearVelocity")
	motor.Name = "Motor"
	motor.Attachment0 = centro
	motor.RelativeTo = Enum.ActuatorRelativeTo.World
	motor.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	motor.PrimaryTangentAxis = Vector3.xAxis
	motor.SecondaryTangentAxis = Vector3.zAxis
	motor.MaxForce = 2.5e5
	motor.PlaneVelocity = Vector2.zero
	motor.Parent = raiz

	local v: Viatura = { modelo = modelo, raiz = raiz, volante = volante, lugares = lugares, casa = cf, farois = farois }

	-- avisos: dirigir (E) e subir como passageiro (F)
	local function aviso(texto: string, tecla: Enum.KeyCode, pad: Enum.KeyCode): ProximityPrompt
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText = texto
		pr.ObjectText = "Viatura 4x4"
		pr.KeyboardKeyCode = tecla
		pr.GamepadKeyCode = pad
		pr.HoldDuration = 0
		pr.MaxActivationDistance = 11
		pr.RequiresLineOfSight = false
		pr.Parent = raiz
		return pr
	end
	local dirigir = aviso("Dirigir", Enum.KeyCode.E, Enum.KeyCode.ButtonY)
	local subir = aviso("Sentar (6 lugares)", Enum.KeyCode.F, Enum.KeyCode.ButtonX)
	subir.UIOffset = Vector2.new(0, 60)
	local emPe = aviso("Em pé na carroceria", Enum.KeyCode.G, Enum.KeyCode.DPadDown)
	emPe.UIOffset = Vector2.new(0, 120)
	local function livre(j: Player): Humanoid?
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and not hum.SeatPart then return hum end
		return nil
	end
	dirigir.Triggered:Connect(function(j: Player)
		local hum = livre(j)
		if hum and not volante.Occupant then volante:Sit(hum) end
	end)
	subir.Triggered:Connect(function(j: Player)
		local hum = livre(j)
		local hrp = hum and (hum.Parent :: Instance):FindFirstChild("HumanoidRootPart")
		if not hum or not hrp or not hrp:IsA("BasePart") then return end
		local melhor: Seat?, dist = nil, math.huge
		for _, s in lugares do
			local d = (s.Position - hrp.Position).Magnitude
			if not s.Occupant and d < dist then melhor, dist = s, d end
		end
		if melhor then
			melhor:Sit(hum)
		elseif not volante.Occupant then
			volante:Sit(hum)
		else
			Rede.para(j, "AvisoInventario", "BANCOS CHEIOS: SUBA EM PÉ NA CARROCERIA (G)")
		end
	end)
	emPe.Triggered:Connect(function(j: Player)
		local hum = livre(j)
		local char = hum and hum.Parent
		if not hum or not char or not char:IsA("Model") then return end
		-- um lugar livre no piso de trás, de frente para a cabine
		local ponto = ViaturaModelo.EM_PE[math.random(1, #ViaturaModelo.EM_PE)]
		local x, z = ponto.X, ponto.Z
		local webAgora = raiz.CFrame * CFrame.new(0, -ViaturaModelo.PISO / 2, ViaturaModelo.CENTRO_Z) * GIRO
		local pos = (webAgora * CFrame.new(x, ViaturaModelo.PISO + 3.1, z)).Position
		char:PivotTo(CFrame.new(pos) * raiz.CFrame.Rotation)
	end)
	local function atualizarAvisos()
		dirigir.Enabled = volante.Occupant == nil
		subir.Enabled = ocupantes(v) < 6
	end

	-- quem senta: grupo de colisão; o motorista vira dono da física
	local function acompanhar(s: Seat | VehicleSeat)
		local quem: Instance? = nil
		s:GetPropertyChangedSignal("Occupant"):Connect(function()
			local hum = s.Occupant
			if hum then
				quem = hum.Parent
				grupo(quem, "Motos")
			else
				grupo(quem, "Default")
				quem = nil
			end
			atualizarAvisos()
		end)
	end
	for _, s in lugares do acompanhar(s) end
	acompanhar(volante)
	volante:GetPropertyChangedSignal("Occupant"):Connect(function()
		local hum = volante.Occupant
		if hum then
			local j = Players:GetPlayerFromCharacter(hum.Parent)
			if j then pcall(raiz.SetNetworkOwner, raiz, j) end
		else
			-- o cliente mexeu nas constraints só do lado dele: o servidor assume onde a viatura parou
			estab.CFrame = CFrame.Angles(0, yawDe(raiz.CFrame), 0)
			motor.PlaneVelocity = Vector2.zero
			pcall(raiz.SetNetworkOwner, raiz, nil)
		end
	end)

	modelo:SetAttribute("Tanque", Config.VIATURA_TANQUE) -- gasolina: Systems/Combustivel
	modelo:SetAttribute("Combustivel", math.random(Config.VIATURA_COMECA[1], Config.VIATURA_COMECA[2]))
	CollectionService:AddTag(modelo, "Viatura")
	modelo.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- com StreamingEnabled chega inteiro no cliente
	modelo.Parent = workspace:FindFirstChild("Motos") or workspace
	pcall(raiz.SetNetworkOwner, raiz, nil)
	return v
end

-- atropelo: zumbis dentro da caixa da viatura em movimento levam dano pela velocidade (mais forte que a moto)
local function atropelos()
	for _, v in viaturas do
		local hum = v.volante.Occupant
		if not hum then continue end
		local vel3 = v.raiz.AssemblyLinearVelocity
		local horiz = Vector3.new(vel3.X, 0, vel3.Z)
		local vel = horiz.Magnitude
		if vel < Config.ATROPELO_VEL_MIN then continue end
		local dir = horiz.Unit
		local motorista = Players:GetPlayerFromCharacter(hum.Parent)
		local meiaL, meiaC = ViaturaModelo.LARGURA / 2, ViaturaModelo.COMPRIMENTO / 2
		for _, z in CollectionService:GetTagged("Zumbi") do
			if not z:IsA("Model") then continue end
			local alvo = z:FindFirstChild("HumanoidRootPart")
			if not alvo or not alvo:IsA("BasePart") then continue end
			local m = alvo.Size.X / 2
			local rel = v.raiz.CFrame:PointToObjectSpace(alvo.Position)
			if math.abs(rel.X) < meiaL + m and math.abs(rel.Y) < 5 and math.abs(rel.Z) < meiaC + m then
				local morreu, tipo = Zumbis.atropelar(z, dir, vel * Config.VIATURA_ATROPELO)
				if morreu ~= nil then
					if motorista then Rede.para(motorista, "Atropelou", morreu, tipo, vel) end
					Rede.todos("EfeitoAtropelo", alvo.Position, dir * vel)
				end
			end
		end
	end
end

function Viaturas.init()
	RunService.Heartbeat:Connect(atropelos)
end

function Viaturas.start()
	local lugares = table.clone(Config.VIATURAS_NO_MAPA)
	if Config.MAPA_ESTILO == "escola" then -- as do quartel (pátio e garagem)
		local pos, giro = QuartelModelo.quadro()
		local quadro = CFrame.new(pos) * CFrame.Angles(0, giro, 0)
		for _, v in QuartelModelo.VIATURAS do table.insert(lugares, { pos = quadro * v.pos, giro = giro + math.rad(v.giro) }) end
	end
	for _, lugar in lugares do
		local cf = CFrame.new(lugar.pos) * CFrame.Angles(0, lugar.giro, 0)
		table.insert(viaturas, construir(cf))
	end
	while true do
		task.wait(2)
		local acesa = Ciclo.estado().escuro > 0.3
		for i, v in viaturas do
			for _, f in v.farois do f.Enabled = acesa end
			-- caiu do mapa (ou sumiu) e está vazia: volta para onde nasceu
			if (not v.modelo.Parent or v.raiz.Position.Y < -30) and ocupantes(v) == 0 then
				v.modelo:Destroy()
				viaturas[i] = construir(v.casa)
			end
		end
	end
end

return Viaturas
