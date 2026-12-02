--!strict
-- Combate do herói, decidido no servidor: o cliente só PEDE para atacar/esquivar;
-- aqui conferimos recarga, vigor, distância e direção antes de causar dano
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Niveis = require(ReplicatedStorage.Shared.Util.Niveis)
local Net = require(ReplicatedStorage.Shared.Net)
local Stats = require(script.Parent.Stats)
local Goblins = require(script.Parent.Goblins)

local Combate = {}

local function raizViva(p: Player): BasePart?
	local c = p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 then return nil end
	return c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function atacar(p: Player)
	local v, raiz = Stats.v(p), raizViva(p)
	if not v or not raiz then return end
	local agora = os.clock()
	if agora - v.atkT < Config.Heroi.recargaAtaque then return end -- recarga: ignora cliques rápidos demais
	if not Stats.gastarVigor(p, Config.Heroi.vigorAtaque) then return end
	v.atkT = agora
	local dano = Niveis.danoHeroi(Stats.nivel(p))
	local critico = math.random() < 0.1
	if critico then dano *= 1.8 end
	local frente = raiz.CFrame.LookVector
	-- acerta todos à frente, dentro do alcance (arco de ~110°)
	for _, g in table.clone(Goblins.lista()) do
		local d = g.raiz.Position - raiz.Position
		local plano = Vector3.new(d.X, 0, d.Z)
		if plano.Magnitude <= Config.Heroi.alcanceAtaque + g.raiz.Size.X / 2 and (plano.Magnitude < 2 or plano.Unit:Dot(frente) > 0.55) then
			Goblins.ferir(g, math.floor(dano), p)
		end
	end
end

local remEsquivar: RemoteEvent
local function esquivar(p: Player)
	local v = Stats.v(p)
	if not v or not raizViva(p) then return end
	local agora = os.clock()
	if agora - v.esqT < Config.Heroi.recargaEsquiva then return end
	if not Stats.gastarVigor(p, Config.Heroi.vigorEsquiva) then return end
	v.esqT = agora
	v.invAte = agora + Config.Heroi.esquivaInvencivel
	remEsquivar:FireClient(p) -- autoriza o cliente a dar o impulso (o corpo do herói é físico do cliente)
end

function Combate.init()
	remEsquivar = Net.evento("Esquivar")
	Net.evento("Atacar").OnServerEvent:Connect(function(p: Player) atacar(p) end)
	remEsquivar.OnServerEvent:Connect(function(p: Player) esquivar(p) end)
end

return Combate
