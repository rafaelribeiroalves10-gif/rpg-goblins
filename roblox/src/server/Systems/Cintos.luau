--!strict
-- Cinto de guarnição com suspensório: pega na caixa de suprimentos (segurar G) ou faz na bancada.
-- Fica no corpo (o suspensório some se tiver colete) e dá CINTO_ESPACOS espaços a mais no inventário (bolsos).
-- Porta-carregadores e cantil (os coldres e as armas guardadas são do sistema Porte). Morreu: perde o cinto.
-- Atributo no personagem: Cinto (true).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local CintoModelo = require(Shared.CintoModelo)
local Aparencia = require(Shared.Aparencia)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Inventario = require(script.Parent.Inventario)

local Cintos = {}

local GIRO = CFrame.Angles(0, math.pi, 0)
local L = Aparencia.LIMITES.tronco
local ultima: { [Player]: number } = {}

local function quadroTronco(tronco: BasePart): (CFrame, Vector3)
	local esc = tronco.Size / (L.max - L.min)
	return tronco.CFrame * GIRO * CFrame.new(-(L.min + L.max) / 2 * esc), esc
end

local function montarVisual(char: Model)
	local tronco = char:FindFirstChild("Torso")
	if not tronco or not tronco:IsA("BasePart") then return end
	local antigo = char:FindFirstChild("Cinto")
	if antigo then antigo:Destroy() end
	local pasta = Instance.new("Folder")
	pasta.Name = "Cinto"
	local quadro, esc = quadroTronco(tronco)
	for _, cx in CintoModelo.montar(char:FindFirstChild("Colete") ~= nil).cinto do Caixas.criar(cx, quadro, esc, tronco, pasta) end
	pasta.Parent = char
end

function Cintos.vestir(j: Player, char: Model)
	char:SetAttribute("Cinto", true)
	montarVisual(char)
	Inventario.atualizarEspacos(j)
	-- colocou ou perdeu o colete depois: o suspensório aparece/some
	char.ChildAdded:Connect(function(f) if f.Name == "Colete" then montarVisual(char) end end)
	char.ChildRemoved:Connect(function(f) if f.Name == "Colete" then montarVisual(char) end end)
end

function Cintos.start()
	-- a caixa de suprimentos é criada pelo sistema Coletes
	local caixa = workspace:WaitForChild("CaixaSuprimentos", 30)
	if not caixa then
		warn("[Cintos] caixa de suprimentos não encontrada")
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "cinto"
	prompt.ActionText = "Pôr cinto com suspensório"
	prompt.ObjectText = "Caixa de suprimentos"
	prompt.KeyboardKeyCode = Enum.KeyCode.G
	prompt.HoldDuration = 1.2
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = caixa
	prompt.Triggered:Connect(function(j: Player)
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then return end
		if char:GetAttribute("Cinto") then
			Inventario.aviso(j, "VOCÊ JÁ ESTÁ DE CINTO")
			return
		end
		local agora = os.clock()
		local espera = Config.CINTO_ESPERA - (agora - (ultima[j] or -math.huge))
		if espera > 0 then
			Inventario.aviso(j, `OUTRO CINTO EM {math.ceil(espera)} S`)
			return
		end
		ultima[j] = agora
		Cintos.vestir(j, char)
		Inventario.aviso(j, `CINTO COM SUSPENSÓRIO: +{Config.CINTO_ESPACOS} ESPAÇOS NOS BOLSOS`)
	end)
end

function Cintos.init()
	Players.PlayerRemoving:Connect(function(j) ultima[j] = nil end)
end

return Cintos
