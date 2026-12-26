--!strict
-- Gasolina da moto e da viatura. Cada veículo tem os atributos "Combustivel" e "Tanque" (litros), postos por
-- Motos e Viaturas; aqui o tanque desce conforme o veículo anda (e um pouco com o motor ligado parado). Seco, o
-- cliente (Pilotagem) não acelera mais: a moto ainda anda empurrada, a viatura fica onde está.
-- BOMBAS do posto (AvenidaModelo.BOMBAS): B liga a mangueira no veículo mais perto e o tanque enche aos poucos (B de
-- novo para); N enche um galão vazio (com animação: sistema EncherGalao). Cada bomba tem uma reserva, que volta em parte quando amanhece.
-- TIRO na bomba (Util/Impacto): com pouco dano ela pega fogo e explode uns segundos depois; com muito, na hora. Quanto mais
-- gasolina, maior o estouro (Armas.explodir), e uma bomba leva as vizinhas junto. Sobra a bomba queimada pegando fogo, que
-- machuca quem fica dentro; depois de BOMBA_CONSERTO segundos volta uma nova, pela metade.
-- O CAMINHÃO-TANQUE (sistema Tanque) também enche nas bombas, a carga dele inclusive, e usa daqui a mangueira e o fogo.
-- GALÃO cheio ("gasolina"): usar perto de um veículo despeja nele e devolve o galão vazio.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config)
local AvenidaModelo = require(ReplicatedStorage.Shared.AvenidaModelo)
local BombaModelo = require(ReplicatedStorage.Shared.BombaModelo)
local MoveisModelo = require(ReplicatedStorage.Shared.MoveisModelo)
local GalaoModelo = require(ReplicatedStorage.Shared.GalaoModelo)
local FabricaModelo = require(ReplicatedStorage.Shared.FabricaModelo)
local QuartelModelo = require(ReplicatedStorage.Shared.QuartelModelo)
local Barulho = require(ServerScriptService.Server.Util.Barulho)
local Impacto = require(ServerScriptService.Server.Util.Impacto)
local Armas = require(script.Parent.Armas)
local Coletes = require(script.Parent.Coletes)
local EncherGalao = require(script.Parent.EncherGalao)
local Inventario = require(script.Parent.Inventario)
local Quartel = require(script.Parent.Quartel)

local Combustivel = {}

local PASSO = 0.25 -- s entre as contas
type Bomba = {
	n: number, cf: CFrame, pos: Vector3, base: BasePart, saida: Attachment, prompts: { ProximityPrompt }, prompt: ProximityPrompt,
	corpo: Model?, berco: Model?, repouso: { BasePart }, visores: { TextLabel }, -- o que se vê (some quando explode)
	estado: string, vida: number, fogo: Model?, reserva: number, litros: number, -- estado: "boa", "fogo" ou "quebrada"
	galao: Player?, -- quem está enchendo um galão aqui
	veiculo: Model?, quem: Player?, ponta: BasePart?, mangueira: Beam?,
}
local bombas: { Bomba } = {}

local function litros(m: Model): (number, number)
	return m:GetAttribute("Combustivel") :: number? or 0, m:GetAttribute("Tanque") :: number? or 0
end

local function por(m: Model, l: number)
	local _, tanque = litros(m)
	m:SetAttribute("Combustivel", math.clamp(l, 0, tanque))
end

-- quanto ainda cabe (no caminhão-tanque conta a carga)
local function falta(m: Model): number
	local tem, tanque = litros(m)
	return tanque - tem + (m:GetAttribute("TanqueCabe") :: number? or 0) - (m:GetAttribute("TanqueCarga") :: number? or 0)
end

-- põe `l` litros: o tanque do motor primeiro, o que sobrar vai para a carga
local function colocar(m: Model, l: number)
	local tem, tanque = litros(m)
	por(m, tem + l)
	local sobra = l - (tanque - tem)
	local cabe = m:GetAttribute("TanqueCabe") :: number?
	if cabe and sobra > 0 then m:SetAttribute("TanqueCarga", math.min(cabe, (m:GetAttribute("TanqueCarga") :: number? or 0) + sobra)) end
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
local function maisPerto(pos: Vector3, alcance: number, menos: Model?): (Model?, boolean)
	local melhor: Model?, dist, cheio = nil, alcance, false
	for _, m in veiculos() do
		if m == menos then continue end
		local raiz = m.PrimaryPart :: BasePart
		if math.abs(raiz.Position.Y - pos.Y) > 12 then continue end
		local _, d = encosto(raiz, pos)
		if d > alcance then continue end
		if falta(m) <= 0.05 then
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
		local tipo = if CollectionService:HasTag(m, "Moto") then "MOTO" elseif m:GetAttribute("Tipo") == "caminhao" then "CAMINHAO" else "VIATURA"
		local C = Config :: any
		local antes = ultima[m] or pos
		local max = C[tipo .. "_VEL_MAX"] * dt * 1.5 -- teleporte não gasta o tanque
		local andou = math.min(((pos - antes) * Vector3.new(1, 0, 1)).Magnitude, max)
		por(m, tem - andou * C[tipo .. "_CONSUMO"] - dt * C[tipo .. "_CONSUMO_PARADA"])
	end
	ultima = vivos
end

-- ===================== bombas =====================
local function mostrar(b: Bomba)
	local texto = if b.estado == "fogo" then "PERIGO\nFOGO" elseif b.reserva <= 0 then "SEM\nGASOLINA" else string.format("%05.1f L\nRESTA %d", b.litros, math.ceil(b.reserva))
	for _, t in b.visores do
		if t.Text ~= texto then t.Text = texto end
	end
end

-- bico e mangueira no berço da bomba, ou fora (some a peça mesmo: só transparente, a textura ficaria flutuando)
local function noBerco(b: Bomba, sim: boolean)
	for _, p in b.repouso do p.Parent = if sim then b.berco else nil end
end

local function soltar(b: Bomba)
	b.veiculo, b.quem = nil, nil
	if b.mangueira then b.mangueira:Destroy() end
	if b.ponta then b.ponta:Destroy() end
	b.mangueira, b.ponta = nil, nil
	noBerco(b, true)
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

local PRETO = Color3.fromHex("#1c1d1f")

-- peças de uma lista do BombaModelo soldadas em `raiz` (o bico, que anda com o veículo)
local function soldar(lista: MoveisModelo.Lista, cf: CFrame, raiz: BasePart, pai: Instance)
	for _, x in lista do
		local p = parte("Bico", x.s, cf * x.cf, x.c, pai)
		if x.cil then p.Shape = Enum.PartType.Cylinder end
		p.Material = x.mat or Enum.Material.SmoothPlastic
		p.Anchored = false
		p.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = raiz, p
		w.Parent = p
	end
end

-- bico preso na lataria de `raiz`, do lado de `de`, e a mangueira (Beam) da `saida` até ele
local function prender(raiz: BasePart, de: Vector3, saida: Attachment, pai: Instance): (Part, Beam)
	local p = encosto(raiz, de)
	local ponta = parte("Ponta", Vector3.one * 0.2, raiz.CFrame * CFrame.new(p) * CFrame.new(0, 0.45, 0), PRETO, pai)
	ponta.Transparency = 1
	ponta.Anchored = false
	ponta.Massless = true
	local solda = Instance.new("WeldConstraint")
	solda.Part0, solda.Part1 = raiz, ponta
	solda.Parent = ponta
	soldar(BombaModelo.bico(), ponta.CFrame * CFrame.Angles(math.rad(-65), 0, 0), ponta, ponta) -- enfiado de cima para baixo
	local chegada = Instance.new("Attachment")
	chegada.CFrame = CFrame.Angles(0, 0, math.rad(90)) -- curva por cima do bico
	chegada.Parent = ponta
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = saida, chegada
	beam.CurveSize0, beam.CurveSize1 = -3, 3 -- os dois lados caem para o chão
	beam.Width0, beam.Width1 = 0.22, 0.22
	beam.Segments = 14
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(PRETO)
	beam.Transparency = NumberSequence.new(0)
	beam.LightInfluence = 1
	beam.Parent = pai
	return ponta, beam
end

local function ligar(b: Bomba, j: Player)
	if b.estado ~= "boa" or b.galao then return end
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
	local ponta, beam = prender(raiz, b.pos, b.saida, b.base)
	b.veiculo, b.quem, b.ponta, b.mangueira, b.litros = m, j, ponta, beam, 0
	noBerco(b, false)
	b.prompt.ActionText = "Parar"
	b.base:SetAttribute("Ligada", true)
	mostrar(b)
end

local function encherGalao(b: Bomba, j: Player)
	if b.estado ~= "boa" then return end
	if Inventario.contar(j, "galao") < 1 then
		Inventario.aviso(j, "SEM GALÃO VAZIO NO INVENTÁRIO")
		return
	end
	if b.reserva < Config.GALAO_LITROS then
		Inventario.aviso(j, "ESTA BOMBA SECOU: TENTE OUTRA")
		return
	end
	local char = j.Character
	if not char or b.galao then return end
	if b.veiculo then
		Inventario.aviso(j, "BOMBA OCUPADA: PARE DE ABASTECER ANTES")
		return
	end
	-- de que lado da ilha ele está; se tiver carro encostado ali, vai pelo outro
	local lado = if (b.cf:Inverse() * char:GetPivot().Position).Z >= 0 then -1 else 1
	local function raizDe(l: number): CFrame return b.cf * CFrame.new(2.75, 3, -1.4 * l) * CFrame.Angles(0, if l > 0 then math.pi else 0, 0) end
	if not EncherGalao.livre(raizDe(lado), char) then
		lado = -lado
		if not EncherGalao.livre(raizDe(lado), char) then
			Inventario.aviso(j, "SEM ESPAÇO: AFASTE O VEÍCULO DO BICO")
			return
		end
	end
	local function abrir(pode: boolean)
		for _, p in b.prompts do p.Enabled = pode end
	end
	b.galao = j
	abrir(false)
	b.litros = 0
	local comecou = EncherGalao.comecar(j, {
		raiz = raizDe(lado), lado = lado,
		galao = b.cf * CFrame.new(2.1, 0, 0) * CFrame.Angles(0, -lado * math.pi / 2, 0), -- gargalo do lado de lá: o braço chega esticado
		berco = b.cf * CFrame.new(1.78, 3.3, -0.3), giro = Vector3.new(90, if lado > 0 then 180 else 0, 0),
		saida = (b.cf * CFrame.new(BombaModelo.SAIDA)).Position,
		vale = function() return b.estado == "boa" and b.reserva >= Config.GALAO_LITROS end,
		bico = function(fora: boolean)
			noBerco(b, not fora)
			b.base:SetAttribute("Ligada", if fora then true else nil)
		end,
		conta = function(l: number)
			b.litros = l
			mostrar(b)
		end,
		fim = function(deu: boolean)
			b.galao = nil
			if deu then b.reserva -= Config.GALAO_LITROS end
			if b.estado == "boa" then abrir(true) end
			mostrar(b)
		end,
	})
	if not comecou then
		b.galao = nil
		abrir(true)
	end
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
	local vazao = Config.BOMBA_VAZAO * (if tem >= tanque - 0.05 then Config.TANQUE_ENCHE else 1) -- já na carga do caminhão-tanque
	local entra = math.min(vazao * dt, falta(m), b.reserva)
	colocar(m, entra)
	local cheio = falta(m) <= 0.01
	b.reserva -= entra
	b.litros += entra
	if cheio or b.reserva <= 0.01 then
		if b.reserva <= 0.01 then b.reserva = 0 end
		Inventario.aviso(j, if cheio then "TANQUE CHEIO" else "A BOMBA SECOU")
		soltar(b)
	else
		mostrar(b)
	end
end

local function modelo(nome: string, lista: MoveisModelo.Lista, cf: CFrame, pai: Instance): Model
	local m = Instance.new("Model")
	m.Name = nome
	Quartel.mobiliar(m, lista, cf)
	m.Parent = pai
	return m
end

-- mostrador em cima de uma peça (+Z = para fora)
function Combustivel.tela(v: BasePart): TextLabel
	local tela = Instance.new("SurfaceGui")
	tela.Face = Enum.NormalId.Back -- +Z da peça = para fora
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
	return t
end

-- põe a bomba nova no lugar (no começo e depois do conserto)
local function vestir(b: Bomba)
	if b.corpo then b.corpo:Destroy() end
	local corpo = modelo("Bomba", BombaModelo.corpo(b.n), b.cf, b.base.Parent :: Instance)
	b.corpo, b.repouso, b.visores = corpo, {}, {}
	local solto = modelo("Mangueira", BombaModelo.mangueira(), b.cf, corpo)
	b.berco = solto
	for _, p in solto:GetChildren() do
		if p:IsA("BasePart") then table.insert(b.repouso, p) end
	end
	for _, lado in { 0, 180 } do
		local v = parte("Visor", BombaModelo.VISOR_TAM, b.cf * CFrame.Angles(0, math.rad(lado), 0) * CFrame.new(BombaModelo.VISOR), PRETO, corpo)
		table.insert(b.visores, Combustivel.tela(v))
	end
	b.estado, b.vida = "boa", Config.BOMBA_VIDA
	for _, p in b.prompts do p.Enabled = true end
	mostrar(b)
end

-- ===================== tiro, fogo e explosão =====================
local function apagar(b: Bomba)
	if b.fogo then b.fogo:Destroy() end
	b.fogo = nil
end

-- incêndio: os clientes desenham (Controllers/Fogueiras, mesma chama da fogueira, maior); quem fica a menos de
-- `alcance` se queima. Apagar = destruir o modelo.
local focos: { [Model]: { base: BasePart, alcance: number } } = {}
function Combustivel.incendio(cf: CFrame, tamanho: number, alcance: number, pai: Instance): Model
	local m = Instance.new("Model")
	m.Name = "FogoBomba"
	local base = parte("Base", Vector3.new(3, 0.4, 3), cf, PRETO, m)
	base.Transparency = 1
	m.PrimaryPart = base
	m:SetAttribute("Tamanho", tamanho)
	m:SetAttribute("Fogo", 1)
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m.Parent = pai
	CollectionService:AddTag(m, "Fogueira")
	focos[m] = { base = base, alcance = alcance }
	return m
end

local function acender(b: Bomba, tamanho: number)
	apagar(b)
	b.fogo = Combustivel.incendio(CFrame.new(b.cf.Position + Vector3.new(0, 0.6, 0)), tamanho, if b.estado == "fogo" then 2.5 else 4.5, b.base.Parent :: Instance)
end

local rng = Random.new()
-- chapas voando do estouro
function Combustivel.chapas(pos: Vector3, n: number, pai: Instance)
	for _ = 1, n do
		local p = parte("Chapa", Vector3.new(rng:NextNumber(0.6, 1.6), 0.12, rng:NextNumber(0.5, 1.2)), CFrame.new(pos + Vector3.new(rng:NextNumber(-1, 1), 2.5, rng:NextNumber(-1, 1))), if rng:NextNumber() < 0.5 then PRETO else Color3.fromHex("#6b2a22"), pai)
		p.Anchored = false
		p.CanCollide = true
		p.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-30, 30), rng:NextNumber(35, 60), rng:NextNumber(-30, 30))
		p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(-12, 12), rng:NextNumber(-12, 12))
		Debris:AddItem(p, 12)
	end
end

local function explodirBomba(b: Bomba)
	if b.estado == "quebrada" then return end
	b.estado = "quebrada" -- antes do estouro: ele avisa todas as bombas, esta também
	local cheia = math.clamp(b.reserva / Config.BOMBA_RESERVA, 0, 1)
	b.reserva = 0
	soltar(b)
	for _, p in b.prompts do p.Enabled = false end
	if b.corpo then b.corpo:Destroy() end
	b.repouso, b.visores = {}, {}
	b.corpo = modelo("BombaQueimada", BombaModelo.queimada(b.n), b.cf, b.base.Parent :: Instance)
	acender(b, 2.6)
	local fogo = b.fogo
	Combustivel.chapas(b.pos, 5, b.base.Parent :: Instance)
	local R, D = Config.BOMBA_RAIO, Config.BOMBA_DANO
	Barulho.fazer(b.pos, Config.BOMBA_BARULHO)
	Armas.explodir(b.pos + Vector3.new(0, 1.5, 0), R[1] + (R[2] - R[1]) * cheia, D[1] + (D[2] - D[1]) * cheia, Config.BOMBA_EMPURRAO)
	task.delay(Config.BOMBA_QUEIMA, function()
		if b.fogo == fogo then apagar(b) end
	end)
	task.delay(Config.BOMBA_CONSERTO, function()
		apagar(b)
		b.reserva = Config.BOMBA_RESERVA / 2
		vestir(b)
	end)
end

local function ferir(b: Bomba, dano: number)
	if b.estado == "quebrada" or dano <= 0 then return end
	b.vida -= dano
	if b.vida <= 0 then
		explodirBomba(b)
	elseif b.estado == "boa" and Config.BOMBA_VIDA - b.vida >= Config.BOMBA_FOGO then
		b.estado = "fogo"
		soltar(b)
		for _, p in b.prompts do p.Enabled = false end
		acender(b, 1.3)
		for _, j in Players:GetPlayers() do
			local char = j.Character
			if char and (char:GetPivot().Position - b.pos).Magnitude < 60 then Inventario.aviso(j, "A BOMBA PEGOU FOGO: VAI EXPLODIR!") end
		end
		task.delay(Config.BOMBA_PAVIO, explodirBomba, b) -- se já explodiu, não faz nada
	end
end

-- quem está dentro do fogo se queima (jogador e zumbi)
local proxQueima = 0
local function queimar(agora: number)
	if agora < proxQueima then return end
	proxQueima = agora + 0.5
	local corpos: { Model }? = nil
	for fogo, f in focos do
		if not fogo.Parent then
			focos[fogo] = nil
			continue
		end
		local pos, alcance = f.base.CFrame.Position, f.alcance
		if not corpos then
			local lista: { Model } = {}
			for _, j in Players:GetPlayers() do
				if j.Character then table.insert(lista, j.Character) end
			end
			for _, z in CollectionService:GetTagged("Zumbi") do
				if z:IsA("Model") then table.insert(lista, z) end
			end
			corpos = lista
		end
		for _, m in corpos :: { Model } do
			local rel = m:GetPivot().Position - pos
			local h = m:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 and math.abs(rel.Y) < 7 and (rel * Vector3.new(1, 0, 1)).Magnitude < alcance then
				Coletes.dano(h, Config.BOMBA_QUEIMA_DANO * 0.5, "outro")
			end
		end
	end
end

local function montarBomba(n: number, quadro: CFrame, l: Vector3, pasta: Instance)
	local cf = quadro * CFrame.new(l) * CFrame.Angles(0, math.pi / 2, 0)
	local base = parte("Centro", Vector3.new(0.4, 0.4, 0.4), cf * CFrame.new(0, 3.4, 0), PRETO, pasta)
	base.Transparency = 1
	local saida = Instance.new("Attachment")
	saida.CFrame = base.CFrame:ToObjectSpace(cf * CFrame.new(BombaModelo.SAIDA) * CFrame.Angles(0, 0, math.rad(90)))
	saida.Parent = base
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
	local galao = aviso("Encher galão", Enum.KeyCode.N, Enum.KeyCode.DPadLeft, 0.3, -120)
	local b: Bomba = {
		n = n, cf = cf, pos = base.Position, base = base, saida = saida, prompts = { prompt, galao }, prompt = prompt, corpo = nil, repouso = {}, visores = {},
		estado = "boa", vida = Config.BOMBA_VIDA, reserva = Config.BOMBA_RESERVA, litros = 0,
	}
	table.insert(bombas, b)
	vestir(b)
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
	local entra = math.min(Config.GALAO_LITROS, falta(m))
	colocar(m, entra)
	Inventario.aviso(j, `+{math.floor(entra + 0.5)} L NO TANQUE`)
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
	if melhor then
		por(melhor, if cheio then math.huge else 0)
		local cabe = melhor:GetAttribute("TanqueCabe")
		if cabe then melhor:SetAttribute("TanqueCarga", if cheio then cabe else 0) end
	end
	return melhor ~= nil
end

-- o sistema Tanque usa
Combustivel.litros, Combustivel.por, Combustivel.encosto, Combustivel.maisPerto, Combustivel.prender = litros, por, encosto, maisPerto, prender

function Combustivel.init()
	Inventario.definirUso("gasolina", despejar)
	Inventario.definirUso("galao", function(j: Player): boolean
		Inventario.aviso(j, "GALÃO VAZIO: ENCHA NA BOMBA DO POSTO (N)")
		return false
	end)
end

local function montarPosto()
	local pasta = Instance.new("Folder")
	pasta.Name = "BombasPosto"
	pasta.Parent = workspace:WaitForChild("Predios", 60) or workspace -- junto dos prédios: ganha as mesmas texturas
	local pos, giro = AvenidaModelo.quadro("posto")
	local quadro = CFrame.new(pos) * CFrame.Angles(0, giro, 0)
	for n, l in AvenidaModelo.BOMBAS do montarBomba(n, quadro, l, pasta) end
	-- galões: no posto sempre vazios; na fábrica, no ferro-velho e no quartel, às vezes cheio. Pegou, volta outro
	for _, p in AvenidaModelo.GALOES do
		Inventario.pilhaFixa(quadro * p, function() return "galao", 1 end, Config.GALAO_VOLTA)
	end
	local function espalhar(lista: { Vector3 }, onde: Vector3, vira: number)
		local q = CFrame.new(onde) * CFrame.Angles(0, vira, 0)
		for _, p in lista do
			Inventario.pilhaFixa(q * p, function() return if rng:NextNumber() < Config.GALAO_CHEIO then "gasolina" else "galao", 1 end, Config.GALAO_VOLTA * 2)
		end
	end
	espalhar(GalaoModelo.FABRICA, FabricaModelo.quadro("fabrica"))
	espalhar(GalaoModelo.FERRO_VELHO, FabricaModelo.quadro("ferrovelho"))
	espalhar(GalaoModelo.QUARTEL, QuartelModelo.quadro())
	workspace:GetAttributeChangedSignal("Noite"):Connect(function()
		if workspace:GetAttribute("Noite") then return end
		for _, b in bombas do
			if b.estado == "quebrada" then continue end
			b.reserva = math.min(Config.BOMBA_RESERVA, b.reserva + Config.BOMBA_VOLTA_DIA)
			mostrar(b)
		end
	end)
	Impacto.aoTiro(function(p: BasePart, dano: number)
		for _, b in bombas do
			if b.corpo and p:IsDescendantOf(b.corpo) then ferir(b, dano) end
		end
	end)
	Impacto.aoExplodir(function(pos: Vector3, raio: number, dano: number)
		for _, b in bombas do
			local f = 1 - (b.pos - pos).Magnitude / raio
			if f > 0 and b.estado ~= "quebrada" then task.delay(rng:NextNumber(0.25, 0.9), ferir, b, dano * f) end -- em sequência, não todas juntas
		end
	end)
end

function Combustivel.start()
	if Config.MAPA_ESTILO == "escola" then task.spawn(montarPosto) end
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
		queimar(os.clock())
	end)
end

return Combustivel
