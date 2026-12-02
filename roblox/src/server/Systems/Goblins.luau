--!strict
-- Goblins: modelo montado por código, níveis por região, elites (★), IA simples (vagar, perseguir, atacar),
-- recompensa para quem ajudou a derrotar e renascimento
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Niveis = require(ReplicatedStorage.Shared.Util.Niveis)
local Net = require(ReplicatedStorage.Shared.Net)
local Stats = require(script.Parent.Stats)

export type Goblin = {
	modelo: Model, raiz: BasePart, hum: Humanoid, tipo: string, nivel: number, elite: boolean,
	dano: number, casa: Vector3, atkT: number, alvo: Player?, ajudantes: {[Player]: number}, nome: string,
	barra: Frame, spawn: {any},
}

local Goblins = {}
local vivos: {Goblin} = {}
local pasta: Folder
local remNumero: RemoteEvent
local NOMES = {"Grubnik", "Snaga", "Zurk", "Nibbo", "Krog", "Ratz", "Gizmo", "Fuzzle", "Skrit", "Bolg", "Yark", "Gruk", "Pustu", "Vrek", "Skab", "Pulga", "Ranho"}
local TITULOS = {"o Feroz", "Rasga-Orelha", "o Sanguinário", "Dente-Podre", "o Implacável"}
local rnd = Random.new()

local function parte(m: Model, nome: string, tam: Vector3, cor: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.Massless = true
	p.Parent = m
	return p
end

local function soldar(a: BasePart, b: BasePart, off: CFrame)
	b.CFrame = a.CFrame * off
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

-- monta o corpo: cabeça grande, orelhas pontudas, olhos amarelos, túnica e clava
local function montar(def: any, k: number, pos: Vector3): (Model, BasePart, Humanoid)
	local m = Instance.new("Model")
	local raiz = Instance.new("Part")
	raiz.Name = "HumanoidRootPart"
	raiz.Size = Vector3.new(2, 2, 1) * k
	raiz.Transparency = 1
	raiz.CanCollide = true
	raiz.CFrame = CFrame.new(pos + Vector3.new(0, 3 * k, 0))
	raiz.Parent = m
	m.PrimaryPart = raiz
	local pele, tun = def.cor :: Color3, def.tunica :: Color3
	local corpo = parte(m, "Torso", Vector3.new(2, 1.8, 1.2) * k, tun, Enum.Material.Fabric)
	soldar(raiz, corpo, CFrame.new(0, 0.2 * k, 0))
	local cab = parte(m, "Head", Vector3.new(1.8, 1.5, 1.6) * k, pele)
	soldar(raiz, cab, CFrame.new(0, 1.9 * k, 0))
	for _, s in {-1, 1} do
		local orelha = parte(m, "Orelha", Vector3.new(1.4, 0.35, 0.3) * k, pele)
		soldar(cab, orelha, CFrame.new(s * 1.3 * k, 0.15 * k, 0) * CFrame.Angles(0, 0, s * 0.35))
		local olho = parte(m, "Olho", Vector3.new(0.38, 0.3, 0.1) * k, Color3.fromRGB(255, 225, 74), Enum.Material.Neon)
		soldar(cab, olho, CFrame.new(s * 0.4 * k, 0.15 * k, -0.81 * k))
		local perna = parte(m, "Perna", Vector3.new(0.7, 1.4, 0.7) * k, pele)
		soldar(raiz, perna, CFrame.new(s * 0.5 * k, -1.4 * k, 0))
		local braco = parte(m, "Braco", Vector3.new(0.6, 1.6, 0.6) * k, pele)
		soldar(raiz, braco, CFrame.new(s * 1.35 * k, 0.1 * k, 0))
	end
	local nariz = parte(m, "Nariz", Vector3.new(0.35, 0.35, 0.6) * k, pele)
	soldar(cab, nariz, CFrame.new(0, -0.05 * k, -0.95 * k))
	local clava = parte(m, "Arma", Vector3.new(0.4, 2.4, 0.4) * k, Color3.fromRGB(107, 68, 35), Enum.Material.Wood)
	soldar(raiz, clava, CFrame.new(1.35 * k, 0.6 * k, -0.8 * k) * CFrame.Angles(-0.6, 0, 0))
	local h = Instance.new("Humanoid")
	h.HipHeight = 2.1 * k
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.Parent = m
	return m, raiz, h
end

local function placa(g: Goblin)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(160, 40)
	bb.StudsOffset = Vector3.new(0, 5 * (Config.Goblin[g.tipo].escala :: number), 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 70
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 0.6, 0)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextColor3 = g.elite and Color3.fromRGB(255, 176, 48) or Color3.fromRGB(255, 255, 255)
	t.TextStrokeTransparency = 0.4
	t.Text = ("%s%s · nv %d"):format(g.elite and "★ " or "", g.nome, g.nivel)
	t.Parent = bb
	local fundo = Instance.new("Frame")
	fundo.Position = UDim2.new(0.1, 0, 0.7, 0)
	fundo.Size = UDim2.new(0.8, 0, 0.18, 0)
	fundo.BackgroundColor3 = Color3.fromRGB(30, 10, 14)
	fundo.BorderSizePixel = 0
	fundo.Parent = bb
	local barra = Instance.new("Frame")
	barra.Size = UDim2.new(1, 0, 1, 0)
	barra.BackgroundColor3 = Color3.fromRGB(216, 49, 74)
	barra.BorderSizePixel = 0
	barra.Parent = fundo
	g.barra = barra
	bb.Parent = g.raiz
end

local function criar(sp: {any})
	local tipo, x, z, n0, n1 = sp[1] :: string, sp[2] :: number, sp[3] :: number, sp[4] :: number, sp[5] :: number
	local def = Config.Goblin[tipo]
	local elite = rnd:NextNumber() < Config.eliteChance
	local nivel = rnd:NextInteger(n0, n1) + (elite and 2 or 0)
	local mv, md = Niveis.multInimigo(nivel)
	local k = (def.escala :: number) * (elite and 1.15 or 1)
	local casa = Vector3.new(x, 0, z)
	local m, raiz, h = montar(def, k, casa)
	local nome = NOMES[rnd:NextInteger(1, #NOMES)] .. (elite and " " .. TITULOS[rnd:NextInteger(1, #TITULOS)] or "")
	m.Name = nome
	h.MaxHealth = (def.vida :: number) * mv * (elite and 1.8 or 1)
	h.Health = h.MaxHealth
	h.WalkSpeed = def.vel :: number
	local g: Goblin = {modelo = m, raiz = raiz, hum = h, tipo = tipo, nivel = nivel, elite = elite, dano = (def.dano :: number) * md * (elite and 1.3 or 1),
		casa = casa, atkT = 0, alvo = nil, ajudantes = {}, nome = nome, barra = (nil :: any), spawn = sp}
	placa(g)
	m.Parent = pasta
	raiz:SetNetworkOwner(nil) -- o servidor controla (ninguém teleporta goblin pelo cliente)
	table.insert(vivos, g)
end

local function personagemMaisPerto(pos: Vector3, raio: number): (Player?, BasePart?)
	local melhor, bp, bd = nil, nil, raio
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 then
			local d = (r.Position - pos).Magnitude
			if d < bd then melhor, bp, bd = p, r, d end
		end
	end
	return melhor, bp
end

local function morrer(g: Goblin)
	local idx = table.find(vivos, g)
	if idx then table.remove(vivos, idx) end
	local def = Config.Goblin[g.tipo]
	-- todos que causaram dano ganham XP; o ouro vai para quem causou mais
	local topo, maior = nil, 0
	for p, d in g.ajudantes do
		if p.Parent then
			Stats.darXP(p, Niveis.xpDe(def.xp :: number, g.nivel, Stats.nivel(p)) * (g.elite and 2 or 1), 0)
			if d > maior then topo, maior = p, d end
		end
	end
	if topo then
		local ouro = math.floor(rnd:NextInteger(2, 8) * (1 + 0.25 * (g.nivel - 1)) * (g.elite and 3 or 1))
		Stats.darXP(topo :: Player, 0, ouro)
		remNumero:FireAllClients({pos = g.raiz.Position + Vector3.new(0, 6, 0), texto = ("+%d ouro"):format(ouro), cor = Color3.fromRGB(255, 210, 63)})
	end
	g.modelo:BreakJoints()
	task.delay(3, function() g.modelo:Destroy() end)
	task.delay(Config.renascer, function() criar(g.spawn) end)
end

-- dano vindo do servidor (Combate): devolve true se o golpe valeu
function Goblins.ferir(g: Goblin, dano: number, autor: Player): boolean
	if g.hum.Health <= 0 then return false end
	g.hum.Health -= dano
	g.ajudantes[autor] = (g.ajudantes[autor] or 0) + dano
	g.alvo = autor
	g.barra.Size = UDim2.new(math.max(0, g.hum.Health / g.hum.MaxHealth), 0, 1, 0)
	remNumero:FireAllClients({pos = g.raiz.Position + Vector3.new(0, 4, 0), texto = tostring(math.floor(dano)), cor = Color3.new(1, 1, 1)})
	local de = autor.Character and autor.Character:GetPivot().Position
	if de then
		local dir = Vector3.new(g.raiz.Position.X - de.X, 0, g.raiz.Position.Z - de.Z)
		if dir.Magnitude > 0.01 then g.raiz.AssemblyLinearVelocity += dir.Unit * 20 end
	end
	if g.hum.Health <= 0 then morrer(g) end
	return true
end

function Goblins.lista(): {Goblin}
	return vivos
end

function Goblins.init()
	pasta = Instance.new("Folder")
	pasta.Name = "Inimigos"
	pasta.Parent = Workspace
	remNumero = Net.evento("Numero")
end

function Goblins.start()
	for _, sp in Config.Spawns do criar(sp) end
	-- IA: a cada 0,2 s cada goblin decide o que fazer
	while true do
		task.wait(0.2)
		local agora = os.clock()
		for _, g in table.clone(vivos) do
			if g.hum.Health <= 0 then continue end
			local def = Config.Goblin[g.tipo]
			local p, r = personagemMaisPerto(g.raiz.Position, g.alvo and 60 or 32)
			if p and r and (g.raiz.Position - g.casa).Magnitude < 90 then
				local d = (r.Position - g.raiz.Position).Magnitude
				if d > (def.alcance :: number) then
					g.hum:MoveTo(r.Position)
				else
					g.hum:MoveTo(g.raiz.Position)
					g.raiz.CFrame = CFrame.lookAt(g.raiz.Position, Vector3.new(r.Position.X, g.raiz.Position.Y, r.Position.Z))
					if agora - g.atkT > (def.recarga :: number) then
						g.atkT = agora
						local hum = (p.Character :: Model):FindFirstChildOfClass("Humanoid")
						if hum and not Stats.invencivel(p) then
							-- +10% de dano por nível que o goblin tiver acima do herói
							local extra = 1 + math.max(0, g.nivel - Stats.nivel(p)) * 0.1
							local dano = math.floor(g.dano * extra)
							hum:TakeDamage(dano)
							remNumero:FireAllClients({pos = r.Position + Vector3.new(0, 4, 0), texto = "-" .. dano, cor = Color3.fromRGB(255, 90, 90)})
						end
					end
				end
			else
				g.alvo = nil
				if (g.raiz.Position - g.casa).Magnitude > 6 then
					g.hum:MoveTo(g.casa)
				elseif rnd:NextNumber() < 0.05 then
					g.hum:MoveTo(g.casa + Vector3.new(rnd:NextNumber(-10, 10), 0, rnd:NextNumber(-10, 10)))
				end
			end
		end
	end
end

return Goblins
