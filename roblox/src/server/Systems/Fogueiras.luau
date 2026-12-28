--!strict
-- Fogueiras (decididas NO SERVIDOR).
--   O kit de fogueira (craft: 4 lenha + 1 pano) é USADO do inventário: monta a fogueira acesa uns passos à frente,
--   no chão (cada jogador tem no máximo FOGUEIRA_POR_JOGADOR; a mais velha some). Ela queima o combustível (segundos);
--   "Pôr lenha" (E, segurar) gasta 1 lenha do inventário e soma FOGUEIRA_LENHA (também reacende a brasa).
--   Chuva sem teto em cima gasta mais rápido e tempestade forte apaga. Apagada, fica a brasa por FOGUEIRA_BRASA s.
--   Perto do fogo (Fogueiras.calor): o frio cai (Roupas usa) e a roupa seca; pisar no fogo queima (zumbi também).
--   À noite a luz chama os zumbis de perto (Barulho). Ao lado do nascimento fica a do acampamento, que nunca apaga.
-- Atributos na fogueira (Model com a tag "Fogueira"): Fogo (0..1, os clientes desenham as chamas), Combustivel.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local FogueiraModelo = require(ReplicatedStorage.Shared.FogueiraModelo)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Barulho = require(ServerScriptService.Server.Util.Barulho)
local Rede = require(script.Parent.Rede)
local Inventario = require(script.Parent.Inventario)

local Fogueiras = {}

type Fogueira = { modelo: Model, base: BasePart, combustivel: number, eterna: boolean, dono: number, apagouEm: number?, criadaEm: number }
local fogueiras: { Fogueira } = {}
local pasta: Folder

local function aviso(j: Player, texto: string) Rede.para(j, "AvisoInventario", texto) end

local function atualizarFogo(f: Fogueira)
	local fogo = if f.combustivel > 0 then math.clamp(f.combustivel / 60, 0.3, 1) else 0
	fogo = math.floor(fogo * 20 + 0.5) / 20
	if f.modelo:GetAttribute("Fogo") ~= fogo then f.modelo:SetAttribute("Fogo", fogo) end
	f.modelo:SetAttribute("Combustivel", math.floor(f.combustivel))
end

local function criar(pos: Vector3, combustivel: number, dono: number, eterna: boolean): Fogueira
	local m = Instance.new("Model")
	m.Name = if eterna then "FogueiraAcampamento" else "Fogueira"
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Anchored = true
	base.CanCollide = false
	base.Transparency = 1
	base.Size = Vector3.new(3.4, 0.4, 3.4)
	base.CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0))
	base.Parent = m
	m.PrimaryPart = base
	local quadro = CFrame.new(pos) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	for _, cx in FogueiraModelo.montar() do
		local p = Caixas.criar(cx, quadro, Vector3.one * FogueiraModelo.ESCALA, base, m)
		p.Anchored = true
	end
	local f: Fogueira = { modelo = m, base = base, combustivel = combustivel, eterna = eterna, dono = dono, apagouEm = nil, criadaEm = os.clock() }
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pôr lenha"
	prompt.ObjectText = if eterna then "Fogueira do acampamento" else "Fogueira"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Enabled = not eterna
	prompt.Parent = base
	prompt.Triggered:Connect(function(j: Player)
		if f.combustivel >= Config.FOGUEIRA_MAX - Config.FOGUEIRA_LENHA * 0.5 then
			aviso(j, "A FOGUEIRA JÁ ESTÁ CHEIA DE LENHA")
			return
		end
		if Inventario.contar(j, "lenha") <= 0 then
			aviso(j, "SEM LENHA (ACHE PELO MAPA)")
			return
		end
		Inventario.remover(j, "lenha", 1)
		local apagada = f.combustivel <= 0
		f.combustivel = math.min(Config.FOGUEIRA_MAX, f.combustivel + Config.FOGUEIRA_LENHA)
		f.apagouEm = nil
		atualizarFogo(f)
		aviso(j, if apagada then "REACENDEU A FOGUEIRA" else `+LENHA: {math.floor(f.combustivel / 60)} MIN DE FOGO`)
	end)
	m:SetAttribute("Eterna", eterna)
	CollectionService:AddTag(m, "Fogueira")
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- com StreamingEnabled chega inteiro no cliente
	m.Parent = pasta
	table.insert(fogueiras, f)
	atualizarFogo(f)
	return f
end

-- quanto de calor (níveis de frio a menos) as fogueiras acesas dão em `pos`
function Fogueiras.calor(pos: Vector3): number
	local total = 0
	for _, f in fogueiras do
		local fogo = f.modelo:GetAttribute("Fogo") :: number? or 0
		if fogo > 0 then
			local d = (f.base.Position - pos).Magnitude
			if d < Config.FOGUEIRA_RAIO then total += (1 - d / Config.FOGUEIRA_RAIO) * Config.FOGUEIRA_CALOR * (0.4 + 0.6 * fogo) end
		end
	end
	return math.min(total, Config.FOGUEIRA_CALOR * 1.3)
end

-- monta a fogueira na frente do jogador (USAR o kit)
local filtro = RaycastParams.new()
filtro.IgnoreWater = true
filtro.FilterType = Enum.RaycastFilterType.Exclude
local function montarKit(j: Player, char: Model): boolean
	local raiz = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not raiz or not raiz:IsA("BasePart") or not hum or hum.SeatPart then
		aviso(j, "DESÇA DO VEÍCULO PARA MONTAR A FOGUEIRA")
		return false
	end
	local frente = raiz.Position + raiz.CFrame.LookVector * 4
	local ignorar: { Instance } = { char }
	for _, nome in { "Motos", "Zumbis", "Itens" } do
		local fo = workspace:FindFirstChild(nome)
		if fo then table.insert(ignorar, fo) end
	end
	filtro.FilterDescendantsInstances = ignorar
	local res = workspace:Raycast(frente + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), filtro)
	if not res or res.Normal.Y < 0.75 then
		aviso(j, "PRECISA DE CHÃO RETO NA SUA FRENTE")
		return false
	end
	for _, f in fogueiras do
		if (f.base.Position - res.Position).Magnitude < 7 then
			aviso(j, "JÁ TEM UMA FOGUEIRA AQUI: PONHA LENHA NELA (E)")
			return false
		end
	end
	-- limite por jogador: a mais velha some
	local minhas: { Fogueira } = {}
	for _, f in fogueiras do
		if f.dono == j.UserId then table.insert(minhas, f) end
	end
	if #minhas >= Config.FOGUEIRA_POR_JOGADOR then
		table.sort(minhas, function(a, b) return a.criadaEm < b.criadaEm end)
		minhas[1].modelo:Destroy()
	end
	criar(res.Position, Config.FOGUEIRA_LENHA * 2, j.UserId, false)
	aviso(j, "FOGUEIRA ACESA: E PÕE MAIS LENHA")
	return true
end

-- teto em cima da fogueira? (a chuva não apaga)
local filtroTeto = RaycastParams.new()
filtroTeto.IgnoreWater = true
filtroTeto.FilterType = Enum.RaycastFilterType.Exclude
local function coberta(f: Fogueira): boolean
	filtroTeto.FilterDescendantsInstances = { f.modelo }
	local res = workspace:Raycast(f.base.Position + Vector3.new(0, 6, 0), Vector3.new(0, 80, 0), filtroTeto)
	return res ~= nil and res.Instance.Anchored
end

local function passo(dt: number, agora: number, chamar: boolean)
	local chuva = workspace:GetAttribute("Chuva") :: number? or 0
	local noite = workspace:GetAttribute("Noite") == true
	local corpos: { Model } = {}
	for _, j in Players:GetPlayers() do
		if j.Character then table.insert(corpos, j.Character) end
	end
	local zumbis = workspace:FindFirstChild("Zumbis")
	if zumbis then
		for _, z in zumbis:GetChildren() do
			if z:IsA("Model") then table.insert(corpos, z) end
		end
	end
	for i = #fogueiras, 1, -1 do
		local f = fogueiras[i]
		if not f.modelo.Parent then
			table.remove(fogueiras, i)
			continue
		end
		if f.combustivel > 0 and not f.eterna then
			local taxa = 1
			if chuva > 0.05 and not coberta(f) then
				taxa += chuva * 1.5
				if chuva > 0.85 then taxa += 4 end -- tempestade forte: apaga logo
			end
			f.combustivel = math.max(0, f.combustivel - taxa * dt)
			if f.combustivel <= 0 then f.apagouEm = agora end
		end
		atualizarFogo(f)
		if f.combustivel <= 0 then
			if f.apagouEm and agora - f.apagouEm > Config.FOGUEIRA_BRASA then
				f.modelo:Destroy()
				table.remove(fogueiras, i)
			end
			continue
		end
		-- pisou no fogo: queima (jogador ou zumbi)
		local centro = f.base.Position
		for _, c in corpos do
			local r = c:FindFirstChild("HumanoidRootPart")
			local h = c:FindFirstChildOfClass("Humanoid")
			if r and r:IsA("BasePart") and h and h.Health > 0 then
				local d = Vector2.new(r.Position.X - centro.X, r.Position.Z - centro.Z).Magnitude
				if d < 2.4 and r.Position.Y - centro.Y < 4 and not h.SeatPart then h:TakeDamage(Config.FOGUEIRA_QUEIMA * dt) end
			end
		end
		-- à noite a luz chama os zumbis de perto
		if noite and chamar and not f.eterna then Barulho.fazer(centro, 60) end
	end
end

function Fogueiras.init()
	pasta = Instance.new("Folder")
	pasta.Name = "Fogueiras"
	pasta.Parent = workspace
	Inventario.definirUso("fogueira", montarKit)
end

function Fogueiras.start()
	criar(Config.FOGUEIRA_ACAMPAMENTO, Config.FOGUEIRA_MAX, 0, true)
	local n = 0
	while true do
		local dt = task.wait(0.5)
		n += 1
		passo(dt, os.clock(), n % 16 == 0) -- chama zumbis a cada ~8 s
	end
end

return Fogueiras
