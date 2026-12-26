--!strict
-- Gasolina da moto e da viatura. Cada veículo tem os atributos "Combustivel" e "Tanque" (litros), postos por
-- Motos e Viaturas; aqui o tanque desce conforme o veículo anda (e um pouco com o motor ligado parado). Seco, o
-- cliente (Pilotagem) não acelera mais: a moto ainda anda empurrada, a viatura fica onde está.
-- BOMBAS do posto (AvenidaModelo.BOMBAS): B liga a mangueira no veículo mais perto e o tanque enche aos poucos (B de
-- novo para); N enche um galão vazio. Cada bomba tem uma reserva, que volta em parte quando amanhece.
-- GALÃO cheio ("gasolina"): usar perto de um veículo despeja nele e devolve o galão vazio.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local AvenidaModelo = require(ReplicatedStorage.Shared.AvenidaModelo)
local Inventario = require(script.Parent.Inventario)

local Combustivel = {}

local PASSO = 0.25 -- s entre as contas
type Bomba = { pos: Vector3, base: BasePart, bico: BasePart, saida: Attachment, visores: { TextLabel }, prompt: ProximityPrompt, reserva: number, litros: number, veiculo: Model?, quem: Player?, ponta: BasePart?, mangueira: Beam? }
local bombas: { Bomba } = {}

local function litros(m: Model): (number, number)
	return m:GetAttribute("Combustivel") :: number? or 0, m:GetAttribute("Tanque") :: number? or 0
end

local function por(m: Model, l: number)
	local _, tanque = litros(m)
	m:SetAttribute("Combustivel", math.clamp(l, 0, tanque))
end

local function veiculos(): { Model }
	local l: { Model } = {}
	for _, tag in { "Moto", "Viatura" } do
		for _, m in CollectionService:GetTagged(tag) do
			if m:IsA("Model") and m.PrimaryPart and m:IsDescendantOf(workspace) then table.insert(l, m) end
		end
	end
	return l
end

-- ponto da lataria mais perto de `pos` (no sistema da raiz) e a distância no plano até ele
local function encosto(raiz: BasePart, pos: Vector3): (Vector3, number)
	local rel, meio = raiz.CFrame:PointToObjectSpace(pos), raiz.Size / 2
	local p = Vector3.new(math.clamp(rel.X, -meio.X, meio.X), meio.Y, math.clamp(rel.Z, -meio.Z, meio.Z))
	return p, ((rel - p) * Vector3.new(1, 0, 1)).Magnitude
end

-- o veículo mais perto com lugar no tanque; se todos estiverem cheios, segundo valor = true
local function maisPerto(pos: Vector3, alcance: number): (Model?, boolean)
	local melhor: Model?, dist, cheio = nil, alcance, false
	for _, m in veiculos() do
		local raiz = m.PrimaryPart :: BasePart
		if math.abs(raiz.Position.Y - pos.Y) > 12 then continue end
		local _, d = encosto(raiz, pos)
		if d > alcance then continue end
		local tem, tanque = litros(m)
		if tem >= tanque - 0.05 then
			cheio = true
		elseif d < dist then
			melhor, dist = m, d
		end
	end
	return melhor, cheio
end

-- ===================== consumo =====================
local ultima: { [Model]: Vector3 } = {}
local function consumir(dt: number)
	local vivos: { [Model]: Vector3 } = {}
	for _, m in veiculos() do
		local banco = m:FindFirstChild("Banco")
		if not banco or not banco:IsA("VehicleSeat") or not banco.Occupant then continue end
		local pos = (m.PrimaryPart :: BasePart).Position
		vivos[m] = pos
		local tem = litros(m)
		if tem <= 0 then continue end
		local pesada = CollectionService:HasTag(m, "Viatura")
		local antes = ultima[m] or pos
		local max = (if pesada then Config.VIATURA_VEL_MAX else Config.MOTO_VEL_MAX) * dt * 1.5 -- teleporte não gasta o tanque
		local andou = math.min(((pos - antes) * Vector3.new(1, 0, 1)).Magnitude, max)
		por(m, tem - andou * (if pesada then Config.VIATURA_CONSUMO else Config.MOTO_CONSUMO) - dt * (if pesada then Config.VIATURA_CONSUMO_PARADA else Config.MOTO_CONSUMO_PARADA))
	end
	ultima = vivos
end

-- ===================== bombas =====================
local function mostrar(b: Bomba)
	local texto = if b.reserva <= 0 then "SEM\nGASOLINA" else string.format("%05.1f L\nRESTA %d", b.litros, math.ceil(b.reserva))
	for _, t in b.visores do
		if t.Text ~= texto then t.Text = texto end
	end
end

local function soltar(b: Bomba)
	b.veiculo, b.quem = nil, nil
	if b.mangueira then b.mangueira:Destroy() end
	if b.ponta then b.ponta:Destroy() end
	b.mangueira, b.ponta = nil, nil
	b.bico.Transparency = 0
	b.prompt.ActionText = "Abastecer"
	b.base:SetAttribute("Ligada", nil)
	mostrar(b)
end

local function parte(nome: string, tam: Vector3, cf: CFrame, cor: Color3, pai: Instance): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = Enum.Material.Metal
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Parent = pai
	return p
end

local VERMELHO, PRETO = Color3.fromHex("#a83228"), Color3.fromHex("#1c1d1f")

local function ligar(b: Bomba, j: Player)
	if b.reserva <= 0 then
		Inventario.aviso(j, "ESTA BOMBA SECOU: TENTE OUTRA")
		return
	end
	local m, cheio = maisPerto(b.pos, Config.BOMBA_ALCANCE)
	local raiz = m and m.PrimaryPart
	if not m or not raiz then
		Inventario.aviso(j, if cheio then "O TANQUE JÁ ESTÁ CHEIO" else "ENCOSTE A MOTO OU A VIATURA NA BOMBA")
		return
	end
	-- bico preso na lataria e a mangueira (Beam) da bomba até ele
	local p = encosto(raiz, b.pos)
	local ponta = parte("Bico", Vector3.new(0.35, 0.5, 0.9), raiz.CFrame * CFrame.new(p), VERMELHO, b.base)
	ponta.Anchored = false
	ponta.Massless = true
	local solda = Instance.new("WeldConstraint")
	solda.Part0, solda.Part1 = raiz, ponta
	solda.Parent = ponta
	local chegada = Instance.new("Attachment")
	chegada.CFrame = CFrame.Angles(0, 0, math.rad(90)) -- curva por cima do bico
	chegada.Parent = ponta
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = b.saida, chegada
	beam.CurveSize0, beam.CurveSize1 = -3, 3 -- os dois lados caem para o chão
	beam.Width0, beam.Width1 = 0.22, 0.22
	beam.Segments = 14
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(PRETO)
	beam.Transparency = NumberSequence.new(0)
	beam.LightInfluence = 1
	beam.Parent = b.base
	b.veiculo, b.quem, b.ponta, b.mangueira, b.litros = m, j, ponta, beam, 0
	b.bico.Transparency = 1
	b.prompt.ActionText = "Parar"
	b.base:SetAttribute("Ligada", true)
	mostrar(b)
end

local function encherGalao(b: Bomba, j: Player)
	if Inventario.contar(j, "galao") < 1 then
		Inventario.aviso(j, "SEM GALÃO VAZIO NO INVENTÁRIO")
		return
	end
	if b.reserva < Config.GALAO_LITROS then
		Inventario.aviso(j, "ESTA BOMBA SECOU: TENTE OUTRA")
		return
	end
	if not Inventario.remover(j, "galao", 1) then return end
	b.reserva -= Config.GALAO_LITROS
	b.litros = Config.GALAO_LITROS
	mostrar(b)
	Combustivel.entregar(j, "gasolina")
	Inventario.aviso(j, "GALÃO CHEIO: USE PERTO DE UM VEÍCULO")
end

-- põe no inventário; não coube, fica no chão na frente
function Combustivel.entregar(j: Player, id: string)
	if Inventario.adicionar(j, id, 1) >= 1 then return end
	local raiz = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
	if raiz and raiz:IsA("BasePart") then Inventario.largarNoChao(raiz.Position + raiz.CFrame.LookVector * 3, id, 1) end
end

local function abastecer(b: Bomba, dt: number)
	local m, j = b.veiculo, b.quem
	if not m or not j then return end
	local raiz = m.PrimaryPart
	if not m:IsDescendantOf(workspace) or not raiz or not b.ponta or not b.ponta.Parent then
		soltar(b)
		return
	end
	local _, d = encosto(raiz, b.pos)
	local char = j.Character
	local perto = char and (char:GetPivot().Position - b.pos).Magnitude < 40
	if d > Config.BOMBA_ALCANCE + 3 or not perto then
		if j.Parent then Inventario.aviso(j, "A MANGUEIRA SOLTOU") end
		soltar(b)
		return
	end
	local tem, tanque = litros(m)
	local entra = math.min(Config.BOMBA_VAZAO * dt, tanque - tem, b.reserva)
	por(m, tem + entra)
	b.reserva -= entra
	b.litros += entra
	if tem + entra >= tanque - 0.01 or b.reserva <= 0.01 then
		if b.reserva <= 0.01 then b.reserva = 0 end
		Inventario.aviso(j, if tem + entra >= tanque - 0.01 then "TANQUE CHEIO" else "A BOMBA SECOU")
		soltar(b)
	else
		mostrar(b)
	end
end

local function montarBomba(quadro: CFrame, l: Vector3, pasta: Instance)
	local cf = quadro * CFrame.new(l)
	local base = parte("Bomba", Vector3.new(0.4, 0.4, 0.4), cf * CFrame.new(0, 3.4, 0), PRETO, pasta)
	base.Transparency = 1
	-- bico no berço do lado da frente da ilha
	local berco = cf * CFrame.new(0, 3.1, -1.6)
	local bico = parte("BicoNoBerco", Vector3.new(0.35, 0.9, 0.35), berco, VERMELHO, pasta)
	local saida = Instance.new("Attachment")
	saida.CFrame = base.CFrame:ToObjectSpace(cf * CFrame.new(0, 5, -1.45) * CFrame.Angles(0, 0, math.rad(90)))
	saida.Parent = base
	local visores: { TextLabel } = {}
	for _, lado in { -1, 1 } do
		local centro = cf * CFrame.new(lado * 0.88, 4.2, 0)
		local v = parte("Visor", Vector3.new(1.9, 1.3, 0.05), CFrame.lookAt(centro.Position, (centro * CFrame.new(lado, 0, 0)).Position), PRETO, pasta)
		local tela = Instance.new("SurfaceGui")
		tela.Face = Enum.NormalId.Front
		tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		tela.PixelsPerStud = 60
		tela.LightInfluence = 0
		tela.MaxDistance = 60
		tela.Parent = v
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.Arcade
		t.TextScaled = true
		t.TextColor3 = Color3.fromHex("#a8d66a")
		t.Parent = tela
		table.insert(visores, t)
	end
	local function aviso(texto: string, tecla: Enum.KeyCode, pad: Enum.KeyCode, segura: number, y: number): ProximityPrompt
		local p = Instance.new("ProximityPrompt")
		p.ActionText = texto
		p.ObjectText = "Bomba de gasolina"
		p.KeyboardKeyCode = tecla
		p.GamepadKeyCode = pad
		p.HoldDuration = segura
		p.MaxActivationDistance = 11
		p.RequiresLineOfSight = false
		p.UIOffset = Vector2.new(0, y)
		p.Parent = base
		return p
	end
	local prompt = aviso("Abastecer", Enum.KeyCode.B, Enum.KeyCode.DPadRight, 0, -60)
	local galao = aviso("Encher galão", Enum.KeyCode.N, Enum.KeyCode.DPadLeft, 1.5, -120)
	local b: Bomba = { pos = base.Position, base = base, bico = bico, saida = saida, visores = visores, prompt = prompt, reserva = Config.BOMBA_RESERVA, litros = 0 }
	table.insert(bombas, b)
	mostrar(b)
	prompt.Triggered:Connect(function(j: Player)
		if b.veiculo then soltar(b) else ligar(b, j) end
	end)
	galao.Triggered:Connect(function(j: Player) encherGalao(b, j) end)
	CollectionService:AddTag(base, "BombaPosto")
end

-- despeja um galão no veículo mais perto (item "gasolina"); true = gastou
local function despejar(j: Player, char: Model): boolean
	local m, cheio = maisPerto(char:GetPivot().Position, 8)
	if not m then
		Inventario.aviso(j, if cheio then "O TANQUE JÁ ESTÁ CHEIO" else "CHEGUE PERTO DA MOTO OU DA VIATURA")
		return false
	end
	local tem, tanque = litros(m)
	por(m, tem + Config.GALAO_LITROS)
	Inventario.aviso(j, `+{math.floor(math.min(Config.GALAO_LITROS, tanque - tem) + 0.5)} L NO TANQUE`)
	task.defer(Combustivel.entregar, j, "galao") -- depois que o cheio sair do inventário
	return true
end

-- painel de teste: enche ou esvazia o veículo mais perto
function Combustivel.teste(pos: Vector3, cheio: boolean): boolean
	local melhor: Model?, dist = nil, 40
	for _, m in veiculos() do
		local d = ((m.PrimaryPart :: BasePart).Position - pos).Magnitude
		if d < dist then melhor, dist = m, d end
	end
	if melhor then por(melhor, if cheio then math.huge else 0) end
	return melhor ~= nil
end

function Combustivel.init()
	Inventario.definirUso("gasolina", despejar)
	Inventario.definirUso("galao", function(j: Player): boolean
		Inventario.aviso(j, "GALÃO VAZIO: ENCHA NA BOMBA DO POSTO (N)")
		return false
	end)
end

function Combustivel.start()
	if Config.MAPA_ESTILO == "escola" then
		local pasta = Instance.new("Folder")
		pasta.Name = "BombasPosto"
		pasta.Parent = workspace
		local pos, giro = AvenidaModelo.quadro("posto")
		local quadro = CFrame.new(pos) * CFrame.Angles(0, giro, 0)
		for _, l in AvenidaModelo.BOMBAS do montarBomba(quadro, l, pasta) end
		-- dois galões vazios sempre voltam no posto
		for _, p in { Vector3.new(-5.4, 0.2, 20), Vector3.new(12, 0.55, 64) } do
			Inventario.pilhaFixa(quadro * p, function() return "galao", 1 end, 300)
		end
		workspace:GetAttributeChangedSignal("Noite"):Connect(function()
			if workspace:GetAttribute("Noite") then return end
			for _, b in bombas do
				b.reserva = math.min(Config.BOMBA_RESERVA, b.reserva + Config.BOMBA_VOLTA_DIA)
				mostrar(b)
			end
		end)
	end
	Players.PlayerRemoving:Connect(function(j: Player)
		for _, b in bombas do
			if b.quem == j then soltar(b) end
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < PASSO then return end
		local passou = acc
		acc = 0
		consumir(passou)
		for _, b in bombas do abastecer(b, passou) end
	end)
end

return Combustivel
