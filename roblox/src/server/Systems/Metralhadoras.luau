--!strict
-- Metralhadora 7,62 de reparo (Shared/MetralhadoraModelo): é um ITEM ("metralhadora") que se instala no anel em cima
-- da carroceria de uma viatura 4x4 — usando o item perto dela ou pelo aviso "Instalar metralhadora" (T). Instalada:
--   T "Atirar com a metralhadora": o jogador fica em pé no meio do anel (assento invisível "Atirador");
--   segurar Y "Tirar a metralhadora": volta para o inventário (com a munição que sobrou na fita, em 7,62).
-- Quem atira só manda a mira (para onde gira e quanto levanta) e se o gatilho está apertado; o SERVIDOR atira na
-- cadência, gasta a fita, faz os raios a partir da boca do cano e avisa os clientes (EfeitoMetralhadora) para o
-- clarão, o traçante, as cápsulas e os elos saindo. R troca a fita gastando munição 7,62 do inventário de quem atira.
-- Atributos na viatura: Metralhadora, MetMunicao, MetYaw, MetPitch, MetRecarregando (hora do servidor).
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ViaturaModelo = require(Shared.ViaturaModelo)
local MetralhadoraModelo = require(Shared.MetralhadoraModelo)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Barulho = require(ServerScriptService.Server.Util.Barulho)
local Impacto = require(ServerScriptService.Server.Util.Impacto)
local Rede = require(script.Parent.Rede)
local Abate = require(ServerScriptService.Server.Util.Abate)
local Inventario = require(script.Parent.Inventario)
local Coletes = require(script.Parent.Coletes)

local Metralhadoras = {}

local GIRO = CFrame.Angles(0, math.pi, 0)
local CALIBRE = "m762"
type Estado = { gatilho: boolean, atirador: Player?, acc: number, avisouVazia: boolean }
local estados: { [Model]: Estado } = {}
local rng = Random.new()

local function aviso(j: Player, texto: string) Rede.para(j, "AvisoInventario", texto) end

-- sistema do modelo da viatura (frente = +Z) a partir de onde a Raiz está agora
local function webDe(raiz: BasePart): CFrame
	return raiz.CFrame * CFrame.new(0, -ViaturaModelo.PISO / 2, ViaturaModelo.CENTRO_Z) * GIRO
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

local function junta(nome: string, pai: BasePart, filho: BasePart)
	local m = Instance.new("Motor6D")
	m.Name = nome
	m.Part0 = pai
	m.Part1 = filho
	m.C0 = pai.CFrame:ToObjectSpace(filho.CFrame)
	m.Parent = filho
end

local function instalada(v: Model): boolean
	return v:FindFirstChild("Metralhadora") ~= nil
end

local function assento(v: Model): Seat?
	local f = v:FindFirstChild("Metralhadora")
	local s = f and f:FindFirstChild("Atirador")
	return if s and s:IsA("Seat") then s else nil
end

local function grupo(char: Instance?, nome: string)
	if not char then return end
	for _, p in char:GetDescendants() do
		if p:IsA("BasePart") then p.CollisionGroup = nome end
	end
end

-- monta a metralhadora no anel da viatura (peças soldadas; giro, arma, tampa e fita presos por Motor6D)
local function montar(v: Model)
	local raiz = v.PrimaryPart
	if not raiz or instalada(v) then return end
	local P = MetralhadoraModelo.montar()
	local web = webDe(raiz)
	local pasta = Instance.new("Folder")
	pasta.Name = "Metralhadora"
	local um = Vector3.one
	local cfCentro = web * CFrame.new(MetralhadoraModelo.CENTRO)
	for _, cx in P.base do Caixas.criar(cx, cfCentro, um, raiz, pasta) end
	local giro = invisivel("Giro", cfCentro, pasta)
	junta("JGiro", raiz, giro)
	for _, cx in P.giro do Caixas.criar(cx, cfCentro, um, giro, pasta) end
	local cfArma = cfCentro * CFrame.new(MetralhadoraModelo.PIVO)
	local arma = invisivel("Arma", cfArma, pasta)
	junta("JArma", giro, arma)
	for _, cx in P.arma do Caixas.criar(cx, cfArma, um, arma, pasta) end
	local cfTampa = cfArma * CFrame.new(MetralhadoraModelo.DOBRADICA)
	local tampa = invisivel("Tampa", cfTampa, pasta)
	junta("JTampa", arma, tampa)
	for _, cx in P.tampa do Caixas.criar(cx, cfTampa, um, tampa, pasta) end
	local cinto = invisivel("Cinto", cfArma, pasta)
	junta("JCinto", arma, cinto)
	for _, cx in P.cinto do Caixas.criar(cx, cfArma, um, cinto, pasta) end
	-- assento invisível do atirador, no meio do anel, olhando para a frente da viatura
	local pos = MetralhadoraModelo.ATIRADOR
	local s = Instance.new("Seat")
	s.Name = "Atirador"
	s.Size = Vector3.new(1.2, 0.2, 1.2)
	s.CFrame = web * CFrame.lookAt(pos, pos + Vector3.zAxis)
	s.Transparency = 1
	s.CanCollide = false
	s.CanTouch = false
	s.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = raiz, s
	w.Parent = s
	s.Parent = pasta
	local quem: Instance? = nil
	s:GetPropertyChangedSignal("Occupant"):Connect(function()
		local hum = s.Occupant
		local e = estados[v]
		if hum then
			quem = hum.Parent
			hum:UnequipTools() -- as duas mãos vão nas manoplas
			grupo(quem, "Motos")
			if e then e.atirador = Players:GetPlayerFromCharacter(hum.Parent) end
		else
			grupo(quem, "Default")
			quem = nil
			if e then
				e.gatilho = false
				e.atirador = nil
			end
		end
	end)
	pasta.Parent = v
	v:SetAttribute("Metralhadora", true)
	v:SetAttribute("MetMunicao", 0)
	v:SetAttribute("MetYaw", 0)
	v:SetAttribute("MetPitch", 0)
	estados[v] = { gatilho = false, atirador = nil, acc = 0, avisouVazia = false }
end

local function remover(v: Model)
	local f = v:FindFirstChild("Metralhadora")
	if f then f:Destroy() end
	v:SetAttribute("Metralhadora", nil)
	v:SetAttribute("MetMunicao", nil)
	v:SetAttribute("MetRecarregando", nil)
	estados[v] = nil
end

-- viatura mais perto de `pos` (até `dist` studs) que ainda não tem metralhadora
local function viaturaLivre(pos: Vector3, dist: number): Model?
	local melhor: Model?, d = nil, dist
	for _, v in CollectionService:GetTagged("Viatura") do
		local raiz = v:IsA("Model") and v.PrimaryPart
		if raiz and v:GetAttribute("Tipo") ~= "caminhao" and not instalada(v :: Model) then
			local x = (raiz.Position - pos).Magnitude
			if x < d then melhor, d = v :: Model, x end
		end
	end
	return melhor
end

local function instalarCom(j: Player, v: Model): boolean
	if instalada(v) then return false end
	montar(v)
	aviso(j, "METRALHADORA INSTALADA: T PARA ATIRAR (R TROCA A FITA COM MUNIÇÃO 7,62)")
	return true
end

-- avisos na viatura: instalar/atirar (T) e tirar (segurar Y)
local function prepararViatura(v: Instance)
	if not v:IsA("Model") or v:GetAttribute("Tipo") == "caminhao" then return end -- caminhão não tem anel
	local raiz = v:WaitForChild("Raiz", 10)
	if not raiz or not raiz:IsA("BasePart") then return end
	local function novo(tecla: Enum.KeyCode, pad: Enum.KeyCode, offset: number): ProximityPrompt
		local pr = Instance.new("ProximityPrompt")
		pr.ObjectText = "Metralhadora"
		pr.KeyboardKeyCode = tecla
		pr.GamepadKeyCode = pad
		pr.MaxActivationDistance = 11
		pr.RequiresLineOfSight = false
		pr.UIOffset = Vector2.new(0, offset)
		pr.Parent = raiz
		return pr
	end
	local usar = novo(Enum.KeyCode.T, Enum.KeyCode.DPadUp, 180)
	usar.HoldDuration = 0
	local tirar = novo(Enum.KeyCode.Y, Enum.KeyCode.DPadLeft, 240)
	tirar.HoldDuration = 1.5
	tirar.ActionText = "Tirar a metralhadora"
	local function atualizar()
		local s = assento(v)
		if not instalada(v) then
			usar.ActionText = "Instalar metralhadora"
			usar.Enabled = true
			tirar.Enabled = false
		else
			usar.ActionText = "Atirar com a metralhadora"
			usar.Enabled = s ~= nil and s.Occupant == nil
			tirar.Enabled = s ~= nil and s.Occupant == nil
		end
	end
	atualizar()
	v:GetAttributeChangedSignal("Metralhadora"):Connect(function()
		atualizar()
		local s = assento(v)
		if s then s:GetPropertyChangedSignal("Occupant"):Connect(atualizar) end
	end)
	usar.Triggered:Connect(function(j: Player)
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 or hum.SeatPart then return end
		if not instalada(v) then
			if Inventario.contar(j, "metralhadora") <= 0 then
				aviso(j, "VOCÊ NÃO TEM UMA METRALHADORA")
				return
			end
			if instalarCom(j, v) then Inventario.remover(j, "metralhadora", 1) end
			return
		end
		local s = assento(v)
		if s and not s.Occupant then s:Sit(hum) end
	end)
	tirar.Triggered:Connect(function(j: Player)
		local s = assento(v)
		if not instalada(v) or (s and s.Occupant) then return end
		local mun = v:GetAttribute("MetMunicao") :: number? or 0
		local raizV = v.PrimaryPart
		remover(v)
		if Inventario.adicionar(j, "metralhadora", 1) <= 0 and raizV then
			Inventario.largarNoChao(raizV.Position + raizV.CFrame.RightVector * 5, "metralhadora", 1)
			aviso(j, "INVENTÁRIO CHEIO: A METRALHADORA FICOU NO CHÃO")
		end
		if mun > 0 then Inventario.adicionar(j, CALIBRE, mun) end -- o que sobrou na fita volta como munição
	end)
end

-- quem está sentado no anel desta viatura (e qual)
local function daMetralhadora(j: Player): (Model?, Estado?)
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not hum or hum.Health <= 0 or not seat or seat.Name ~= "Atirador" then return nil, nil end
	local v = seat.Parent and seat.Parent.Parent
	if not v or not v:IsA("Model") then return nil, nil end
	return v, estados[v]
end

local function recarregar(j: Player, v: Model)
	local cap = Config.METRALHADORA_CAPACIDADE
	local mun = v:GetAttribute("MetMunicao") :: number? or 0
	if mun >= cap or v:GetAttribute("MetRecarregando") then return end
	if Inventario.contar(j, CALIBRE) <= 0 then
		aviso(j, "SEM MUNIÇÃO 7,62 PARA A FITA")
		return
	end
	local inicio = workspace:GetServerTimeNow()
	v:SetAttribute("MetRecarregando", inicio)
	task.delay(Config.METRALHADORA_RECARGA, function()
		if v:GetAttribute("MetRecarregando") ~= inicio or not instalada(v) then return end
		v:SetAttribute("MetRecarregando", nil)
		if daMetralhadora(j) ~= v then return end -- desceu antes de acabar
		local agora = v:GetAttribute("MetMunicao") :: number? or 0
		local n = math.min(cap - agora, Inventario.contar(j, CALIBRE))
		if n > 0 then
			Inventario.remover(j, CALIBRE, n)
			v:SetAttribute("MetMunicao", agora + n)
		end
		local e = estados[v]
		if e then e.avisouVazia = false end
	end)
end

local function atirar(v: Model, e: Estado, atirador: Player)
	local raiz = v.PrimaryPart
	if not raiz then return end
	local mun = v:GetAttribute("MetMunicao") :: number? or 0
	local yaw = v:GetAttribute("MetYaw") :: number? or 0
	local pitch = v:GetAttribute("MetPitch") :: number? or 0
	local cf = webDe(raiz) * CFrame.new(MetralhadoraModelo.CENTRO) * CFrame.Angles(0, yaw, 0)
		* CFrame.new(MetralhadoraModelo.PIVO) * CFrame.Angles(-pitch, 0, 0)
	local origem = (cf * CFrame.new(MetralhadoraModelo.CANO)).Position
	local frente = cf:VectorToWorldSpace(Vector3.zAxis)
	-- não acerta a própria viatura nem quem está nela
	local ignorar: { Instance } = { v }
	local motos = workspace:FindFirstChild("Motos")
	if motos then table.insert(ignorar, motos) end
	for _, d in v:GetDescendants() do
		if (d:IsA("Seat") or d:IsA("VehicleSeat")) and d.Occupant and d.Occupant.Parent then table.insert(ignorar, d.Occupant.Parent) end
	end
	local params = RaycastParams.new()
	params.IgnoreWater = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignorar
	local S, A = Config.METRALHADORA_ESPALHAMENTO, Config.METRALHADORA_ALCANCE
	local dd = (CFrame.lookAt(origem, origem + frente) * CFrame.Angles(rng:NextNumber(-S, S), rng:NextNumber(-S, S), 0)).LookVector
	local res = Impacto.raio(origem, dd * A, params)
	local ponto = if res then res.Position else origem + dd * A
	local carne: boolean | string = false
	if res then
		local parte = res.Instance :: BasePart
		local m = parte:FindFirstAncestorOfClass("Model")
		local outro = m and m:FindFirstChildOfClass("Humanoid")
		if outro and outro.Health > 0 then
			local dano = Config.METRALHADORA_DANO * (1 - 0.5 * math.clamp(res.Distance / A, 0, 1))
			local segurado = Coletes.dano(outro, dano, "bala", parte, origem)
			Abate.ver(atirador, outro, "metralhadora")
			carne = if segurado >= dano * 0.5 then "colete" else true
		elseif not Impacto.conta(parte) then
			parte:ApplyImpulse(dd * 10 * parte.AssemblyMass)
		else
			Impacto.tiro(parte, Config.METRALHADORA_DANO)
		end
	end
	Barulho.fazer(origem, Config.METRALHADORA_BARULHO)
	v:SetAttribute("MetMunicao", mun - 1)
	Rede.todos("EfeitoMetralhadora", v, ponto, carne)
	if mun - 1 <= 0 and not e.avisouVazia then
		e.avisouVazia = true
		aviso(atirador, "FITA VAZIA: R TROCA (MUNIÇÃO 7,62)")
	end
end

local function comando(j: Player, acao: any, a: any, b: any)
	local v, e = daMetralhadora(j)
	if not v or not e then return end
	if acao == "mira" and typeof(a) == "number" and typeof(b) == "number" and a == a and b == b then
		v:SetAttribute("MetYaw", (a + math.pi) % (2 * math.pi) - math.pi)
		v:SetAttribute("MetPitch", math.clamp(b, MetralhadoraModelo.PITCH[1], MetralhadoraModelo.PITCH[2]))
	elseif acao == "gatilho" then
		e.gatilho = a == true
		e.atirador = j
		if not e.gatilho then e.acc = 0 end
	elseif acao == "recarregar" then
		recarregar(j, v)
	end
end

function Metralhadoras.init()
	Rede.on("Metralhadora", 0.03, comando)
	-- usar o item perto de uma viatura instala
	Inventario.definirUso("metralhadora", function(j: Player, char: Model): boolean
		local raiz = char:FindFirstChild("HumanoidRootPart")
		if not raiz or not raiz:IsA("BasePart") then return false end
		local v = viaturaLivre(raiz.Position, 16)
		if not v then
			aviso(j, "CHEGUE PERTO DE UMA VIATURA 4X4 SEM METRALHADORA")
			return false
		end
		return instalarCom(j, v)
	end)
	CollectionService:GetInstanceAddedSignal("Viatura"):Connect(prepararViatura)
	for _, v in CollectionService:GetTagged("Viatura") do task.spawn(prepararViatura, v) end
	-- tiros na cadência enquanto o gatilho está apertado
	RunService.Heartbeat:Connect(function(dt: number)
		for v, e in estados do
			if not v.Parent then
				estados[v] = nil
				continue
			end
			local s = assento(v)
			local atirador = e.atirador
			if not e.gatilho or not atirador or not s or not s.Occupant or v:GetAttribute("MetRecarregando") then continue end
			e.acc += dt
			local tiros = 0
			while e.acc >= Config.METRALHADORA_CADENCIA and tiros < 3 do
				e.acc -= Config.METRALHADORA_CADENCIA
				tiros += 1
				if (v:GetAttribute("MetMunicao") :: number? or 0) <= 0 then
					if not e.avisouVazia then
						e.avisouVazia = true
						aviso(atirador, "FITA VAZIA: R TROCA (MUNIÇÃO 7,62)")
					end
					e.acc = 0
					break
				end
				atirar(v, e, atirador)
			end
		end
	end)
end

function Metralhadoras.start()
	-- uma metralhadora no chão perto da viatura da rua dos prédios (volta um tempo depois de pegarem)
	Inventario.pilhaFixa(Config.METRALHADORA_POS, function() return "metralhadora", 1 end, Config.METRALHADORA_VOLTA)
end

return Metralhadoras
