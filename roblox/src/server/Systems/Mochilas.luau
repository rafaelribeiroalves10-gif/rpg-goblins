--!strict
-- Mochila: fica jogada pelo mapa (uma perto do nascimento). Segurar E pega: ela vai para as costas (por cima do
-- colete, se houver) e só aumenta o inventário em MOCHILA_ESPACOS espaços — não vem nada dentro.
-- Onde alguém pegou, aparece outra depois de MOCHILA_VOLTA segundos. Morreu: perde a mochila.
-- Atributo no personagem: Mochila (true).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local PredioModelo = require(Shared.PredioModelo)
local MochilaModelo = require(Shared.MochilaModelo)
local Aparencia = require(Shared.Aparencia)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Inventario = require(script.Parent.Inventario)

local Mochilas = {}

local GIRO = CFrame.Angles(0, math.pi, 0)
local rng = Random.new()
local L = Aparencia.LIMITES.tronco
local ESC_TRONCO = Vector3.new(2, 2, 1) / (L.max - L.min) -- pixels do tronco em studs
local pasta: Folder

-- (re)monta os blocos da mochila nas costas; com colete ela vai mais para trás
local function montarVisual(char: Model)
	local tronco = char:FindFirstChild("Torso")
	if not tronco or not tronco:IsA("BasePart") then return end
	local antigo = char:FindFirstChild("Mochila")
	if antigo then antigo:Destroy() end
	local visual = Instance.new("Folder")
	visual.Name = "Mochila"
	local esc = tronco.Size / (L.max - L.min)
	local quadro = tronco.CFrame * GIRO * CFrame.new(-(L.min + L.max) / 2 * esc)
	for _, cx in MochilaModelo.montar(char:FindFirstChild("Colete") ~= nil).mochila do
		Caixas.criar(cx, quadro, esc, tronco, visual)
	end
	visual.Parent = char
end

function Mochilas.vestir(j: Player, char: Model)
	char:SetAttribute("Mochila", true)
	montarVisual(char)
	Inventario.atualizarEspacos(j)
	-- colocou ou perdeu o colete depois: a mochila se ajeita
	char.ChildAdded:Connect(function(f) if f.Name == "Colete" then montarVisual(char) end end)
	char.ChildRemoved:Connect(function(f) if f.Name == "Colete" then montarVisual(char) end end)
end

-- mochila jogada no chão, deitada de costas com o bolso para cima (sem as alças)
local criarNoChao: (pos: Vector3) -> ()
criarNoChao = function(pos: Vector3)
	local base = Instance.new("Part")
	base.Name = "MochilaNoChao"
	base.Anchored = true
	base.CanCollide = false
	base.CanTouch = false
	base.Transparency = 1
	base.Size = Vector3.new(2.2, 1.2, 1.6)
	base.CFrame = CFrame.new(pos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	-- gira 90° em x: o lado que encosta nas costas (z = -2 do tronco) fica no chão, o bolso para cima
	local quadro = base.CFrame * CFrame.new(0, -0.6 - 2 * ESC_TRONCO.Z, 0) * CFrame.Angles(math.pi / 2, 0, 0)
		* CFrame.new(0, -6 * ESC_TRONCO.Y, 0)
	for _, cx in MochilaModelo.montar(false).mochila do
		if cx.o.Z + cx.s.Z <= -2 then Caixas.criar(cx, quadro, ESC_TRONCO, base, base).Anchored = true end -- sem as alças
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pegar mochila"
	prompt.ObjectText = `+{Config.MOCHILA_ESPACOS} espaços no inventário`
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	prompt.Triggered:Connect(function(j: Player)
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 or not base.Parent then return end
		if char:GetAttribute("Mochila") then
			Inventario.aviso(j, "VOCÊ JÁ TEM UMA MOCHILA")
			return
		end
		base:Destroy()
		Mochilas.vestir(j, char)
		Inventario.aviso(j, `MOCHILA: +{Config.MOCHILA_ESPACOS} ESPAÇOS NO INVENTÁRIO`)
		task.delay(Config.MOCHILA_VOLTA, criarNoChao, pos)
	end)
	base.Parent = pasta
end

function Mochilas.init()
	pasta = Instance.new("Folder")
	pasta.Name = "Mochilas"
	pasta.Parent = workspace
end

function Mochilas.start()
	criarNoChao(Vector3.new(-12, 0, 8)) -- uma perto do nascimento
	for _ = 2, Config.MOCHILAS_NO_MAPA do
		local p = Vector3.zero
		for _ = 1, 10 do -- fora dos prédios
			local ang = rng:NextNumber(0, math.pi * 2)
			local dist = rng:NextNumber(60, Config.LOOT_RAIO)
			p = Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist)
			if not PredioModelo.dentro(p, 3) then break end
		end
		criarNoChao(p)
	end
end

return Mochilas
