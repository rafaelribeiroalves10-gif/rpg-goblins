--!strict
-- Estado de cada herói no servidor: nível, XP, ouro, vida máxima, vigor, recargas e invencibilidade da esquiva
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Niveis = require(ReplicatedStorage.Shared.Util.Niveis)
local Net = require(ReplicatedStorage.Shared.Net)
local PlayerData = require(script.Parent.PlayerData)

type Vivo = {vigor: number, gastoT: number, atkT: number, esqT: number, invAte: number}

local Stats = {}
local vivo: {[Player]: Vivo} = {}
local remEstado: RemoteEvent
local remAviso: RemoteEvent

local function humanoid(p: Player): Humanoid?
	local c = p.Character
	return c and c:FindFirstChildOfClass("Humanoid") or nil
end

function Stats.v(p: Player): Vivo?
	return vivo[p]
end

function Stats.enviar(p: Player)
	local d, v = PlayerData.get(p), vivo[p]
	if not d or not v then return end
	remEstado:FireClient(p, {nivel = d.nivel, xp = d.xp, xpProx = Config.xpPara(d.nivel), ouro = d.ouro, vigor = math.floor(v.vigor), vigorMax = Config.Heroi.vigorMax})
end

local function aplicarVida(p: Player, cura: boolean)
	local d, h = PlayerData.get(p), humanoid(p)
	if not d or not h then return end
	h.MaxHealth = Niveis.vidaHeroi(d.nivel)
	if cura then h.Health = h.MaxHealth end
end

function Stats.gastarVigor(p: Player, q: number): boolean
	local v = vivo[p]
	if not v or v.vigor < q then return false end
	v.vigor -= q
	v.gastoT = os.clock()
	Stats.enviar(p)
	return true
end

function Stats.invencivel(p: Player): boolean
	local v = vivo[p]
	return v ~= nil and os.clock() < v.invAte
end

function Stats.darXP(p: Player, xp: number, ouro: number)
	local d = PlayerData.get(p)
	if not d then return end
	d.xp += xp
	d.ouro += ouro
	d.kills += 1
	local subiu = false
	while d.xp >= Config.xpPara(d.nivel) do
		d.xp -= Config.xpPara(d.nivel)
		d.nivel += 1
		subiu = true
	end
	if subiu then
		aplicarVida(p, true)
		remAviso:FireClient(p, ("Nível %d!"):format(d.nivel), "Vida máxima e dano aumentaram")
	end
	Stats.enviar(p)
end

function Stats.nivel(p: Player): number
	local d = PlayerData.get(p)
	return d and d.nivel or 1
end

function Stats.init()
	remEstado = Net.evento("Estado")
	remAviso = Net.evento("Aviso")
end

function Stats.start()
	local function entrou(p: Player)
		vivo[p] = {vigor = Config.Heroi.vigorMax, gastoT = 0, atkT = 0, esqT = 0, invAte = 0}
		p.CharacterAdded:Connect(function()
			task.wait(0.2)
			aplicarVida(p, true)
			Stats.enviar(p)
		end)
	end
	Players.PlayerAdded:Connect(entrou)
	for _, p in Players:GetPlayers() do entrou(p) end
	Players.PlayerRemoving:Connect(function(p) vivo[p] = nil end)
	PlayerData.aoCarregar(function(p)
		aplicarVida(p, true)
		Stats.enviar(p)
	end)
	-- recuperação de vigor
	while true do
		local dt = task.wait(0.25)
		for p, v in vivo do
			if v.vigor < Config.Heroi.vigorMax and os.clock() - v.gastoT > 0.8 then
				v.vigor = math.min(Config.Heroi.vigorMax, v.vigor + Config.Heroi.vigorRegen * dt)
				Stats.enviar(p)
			end
		end
	end
end

return Stats
