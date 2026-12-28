--!strict
-- Tempo (clima do céu), decidido NO SERVIDOR: LIMPO, NUBLADO, CHUVA, TEMPESTADE e NEBLINA, que se alternam sozinhos
-- (cada um dura uns minutos e passa para outro com chances). Os números mudam devagar (transição de ~25 s) e vão
-- para o workspace para todo mundo: Tempo (nome), Nuvem, Chuva, Neblina (0..1), VentoX/VentoZ (studs/s) e Umidade
-- (0..1, o chão molhado: sobe com a chuva e seca devagar depois).
-- Quem usa: Ciclo (céu escuro, neblina), Roupas (temperatura mais baixa, ficar molhado, beber água da chuva),
-- Zumbis (enxergam menos na neblina), Barulho (a chuva abafa os tiros), Pilotagem (pista molhada derrapa) e os
-- clientes (Controllers/Chuva: gotas, respingos, poças e raios).
-- Na TEMPESTADE caem raios perto dos jogadores (Rede "Raio"): quem estiver a menos de 6 studs leva dano e é jogado.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Barulho = require(ServerScriptService.Server.Util.Barulho)
local Rede = require(script.Parent.Rede)

local Tempo = {}

type Estado = { nuvem: number, chuva: number, neblina: number, vento: number, raios: boolean, dur: { number } }
local ESTADOS: { [string]: Estado } = {
	limpo = { nuvem = 0, chuva = 0, neblina = 0, vento = 2, raios = false, dur = { 180, 360 } },
	nublado = { nuvem = 0.65, chuva = 0, neblina = 0.1, vento = 6, raios = false, dur = { 120, 240 } },
	chuva = { nuvem = 0.85, chuva = 0.6, neblina = 0.2, vento = 10, raios = false, dur = { 120, 240 } },
	tempestade = { nuvem = 1, chuva = 1, neblina = 0.3, vento = 22, raios = true, dur = { 90, 180 } },
	neblina = { nuvem = 0.5, chuva = 0, neblina = 0.9, vento = 1, raios = false, dur = { 120, 200 } },
}
-- para onde cada um pode ir (e com que chance)
local PROXIMO: { [string]: { { id: string, p: number } } } = {
	limpo = { { id = "nublado", p = 0.6 }, { id = "neblina", p = 0.2 }, { id = "limpo", p = 0.2 } },
	nublado = { { id = "chuva", p = 0.45 }, { id = "limpo", p = 0.35 }, { id = "tempestade", p = 0.1 }, { id = "neblina", p = 0.1 } },
	chuva = { { id = "tempestade", p = 0.3 }, { id = "nublado", p = 0.5 }, { id = "chuva", p = 0.2 } },
	tempestade = { { id = "chuva", p = 0.7 }, { id = "nublado", p = 0.3 } },
	neblina = { { id = "limpo", p = 0.5 }, { id = "nublado", p = 0.5 } },
}

local rng = Random.new()
local atual = "limpo"
local trocaEm = 0
local valores = { nuvem = 0, chuva = 0, neblina = 0, vento = 2, umidade = 0 }
local direcaoVento = rng:NextNumber(0, math.pi * 2)
local proxRaio = 0

local function publicar(nome: string, v: number)
	local r = math.floor(v * 100 + 0.5) / 100
	if workspace:GetAttribute(nome) ~= r then workspace:SetAttribute(nome, r) end
end

-- muda o tempo na hora (painel de teste) ou deixa sortear o próximo
function Tempo.forcar(id: string)
	if not ESTADOS[id] then return end
	atual = id
	local e = ESTADOS[id]
	trocaEm = os.clock() + rng:NextNumber(e.dur[1], e.dur[2])
	workspace:SetAttribute("Tempo", id)
end

function Tempo.estado(): string return atual end

local function sortearProximo()
	local r, soma = rng:NextNumber(), 0
	for _, op in PROXIMO[atual] do
		soma += op.p
		if r <= soma then
			Tempo.forcar(op.id)
			return
		end
	end
	Tempo.forcar("limpo")
end

-- raio: cai perto de um jogador qualquer; machuca e joga quem estiver muito perto (jogador ou zumbi)
local filtroRaio = RaycastParams.new()
filtroRaio.IgnoreWater = true
filtroRaio.FilterType = Enum.RaycastFilterType.Exclude
local function raio()
	local vivos: { BasePart } = {}
	for _, j in Players:GetPlayers() do
		local r = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") then table.insert(vivos, r) end
	end
	if #vivos == 0 then return end
	local alvo = vivos[rng:NextInteger(1, #vivos)]
	local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(Config.RAIO_DISTANCIA[1], Config.RAIO_DISTANCIA[2])
	local topo = alvo.Position + Vector3.new(math.cos(a) * d, 300, math.sin(a) * d)
	local res = workspace:Raycast(topo, Vector3.new(0, -400, 0), filtroRaio)
	local ponto = if res then res.Position else Vector3.new(topo.X, 0, topo.Z)
	Rede.todos("Raio", ponto)
	Barulho.fazer(ponto, 250) -- o trovão chama os zumbis
	local corpos: { Instance } = {}
	for _, j in Players:GetPlayers() do
		if j.Character then table.insert(corpos, j.Character) end
	end
	local zumbis = workspace:FindFirstChild("Zumbis")
	if zumbis then
		for _, z in zumbis:GetChildren() do table.insert(corpos, z) end
	end
	for _, c in corpos do
		local m = c:FindFirstChildOfClass("Humanoid")
		if m and m.Health > 0 then
			local r = c:FindFirstChild("HumanoidRootPart")
			if r and r:IsA("BasePart") and (r.Position - ponto).Magnitude < 6 then
				m:TakeDamage(Config.RAIO_DANO)
				r:ApplyImpulse(((r.Position - ponto).Unit + Vector3.new(0, 1, 0)) * 60 * r.AssemblyMass)
			end
		end
	end
end

local function passo(dt: number)
	local agora = os.clock()
	if agora >= trocaEm then sortearProximo() end
	local alvo = ESTADOS[atual]
	local k = math.min(1, dt / 25)
	valores.nuvem += (alvo.nuvem - valores.nuvem) * k
	valores.chuva += (alvo.chuva - valores.chuva) * k
	valores.neblina += (alvo.neblina - valores.neblina) * k
	valores.vento += (alvo.vento - valores.vento) * k
	-- chão molhado: enche com a chuva, seca devagar (mais rápido sem nuvem)
	if valores.chuva > 0.1 then
		valores.umidade = math.min(1, valores.umidade + valores.chuva * dt / 40)
	else
		valores.umidade = math.max(0, valores.umidade - dt / 90 * (1 + (1 - valores.nuvem)))
	end
	direcaoVento += rng:NextNumber(-0.02, 0.02) * dt
	publicar("Nuvem", valores.nuvem)
	publicar("Chuva", valores.chuva)
	publicar("Neblina", valores.neblina)
	publicar("Umidade", valores.umidade)
	publicar("VentoX", math.cos(direcaoVento) * valores.vento)
	publicar("VentoZ", math.sin(direcaoVento) * valores.vento)
	if alvo.raios and valores.chuva > 0.7 and agora >= proxRaio then
		proxRaio = agora + rng:NextNumber(Config.RAIO_INTERVALO[1], Config.RAIO_INTERVALO[2])
		raio()
	end
end

function Tempo.init()
	workspace:SetAttribute("Tempo", atual)
	trocaEm = os.clock() + Config.TEMPO_PRIMEIRA_TROCA
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 then return end
		passo(acc)
		acc = 0
	end)
end

return Tempo
