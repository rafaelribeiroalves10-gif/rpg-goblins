--!strict
-- Mochila: pega na caixa de suprimentos (segurar G). Fica nas costas (por cima do colete, se houver),
-- dá MOCHILA_GRANADAS_EXTRA granadas a mais no bolso e traz MOCHILA_BANDAGENS bandagens:
-- H enfaixa e recupera BANDAGEM_CURA de vida aos poucos; cada bandagem usada deixa uma atadura no braço.
-- Atributos no personagem: Mochila (true), Bandagens e Enfaixando (hora do servidor em que começou).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local MochilaModelo = require(Shared.MochilaModelo)
local Aparencia = require(Shared.Aparencia)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Rede = require(script.Parent.Rede)

local Mochilas = {}

local GIRO = CFrame.Angles(0, math.pi, 0)
local rng = Random.new()
local ultimaPegada: { [Player]: number } = {}

local function quadroTronco(tronco: BasePart): (CFrame, Vector3)
	local L = Aparencia.LIMITES.tronco
	local esc = tronco.Size / (L.max - L.min)
	return tronco.CFrame * GIRO * CFrame.new(-(L.min + L.max) / 2 * esc), esc
end

-- (re)monta os blocos da mochila; com colete ela vai mais para trás
local function montarVisual(char: Model)
	local tronco = char:FindFirstChild("Torso")
	if not tronco or not tronco:IsA("BasePart") then return end
	local antigo = char:FindFirstChild("Mochila")
	if antigo then antigo:Destroy() end
	local pasta = Instance.new("Folder")
	pasta.Name = "Mochila"
	local quadro, esc = quadroTronco(tronco)
	for _, cx in MochilaModelo.montar(char:FindFirstChild("Colete") ~= nil).mochila do
		Caixas.criar(cx, quadro, esc, tronco, pasta)
	end
	pasta.Parent = char
end

-- capacidade de granadas da arma do jogador (no bolso ou na mão)
local function ajustarGranadas(j: Player, char: Model)
	local cap = Config.GRANADA_CAPACIDADE + (if char:GetAttribute("Mochila") then Config.MOCHILA_GRANADAS_EXTRA else 0)
	local lugares: { Instance } = { char }
	local mochilaRoblox = j:FindFirstChildOfClass("Backpack")
	if mochilaRoblox then table.insert(lugares, mochilaRoblox) end
	for _, lugar in lugares do
		for _, t in lugar:GetChildren() do
			if t:IsA("Tool") and t:GetAttribute("Tipo") == "granada" then
				t:SetAttribute("Capacidade", cap)
				if (t:GetAttribute("Municao") :: number? or 0) > cap then t:SetAttribute("Municao", cap) end
			end
		end
	end
end

local function pegar(j: Player, char: Model)
	char:SetAttribute("Mochila", true)
	char:SetAttribute("Bandagens", Config.MOCHILA_BANDAGENS)
	montarVisual(char)
	ajustarGranadas(j, char)
	-- colocou ou perdeu o colete depois: a mochila se ajeita
	char.ChildAdded:Connect(function(f) if f.Name == "Colete" and char:GetAttribute("Mochila") then montarVisual(char) end end)
	char.ChildRemoved:Connect(function(f) if f.Name == "Colete" and char:GetAttribute("Mochila") then montarVisual(char) end end)
end

-- atadura branca com mancha de sangue no braço esquerdo (uma por bandagem usada, subindo o braço)
local function atadura(char: Model)
	local braco = char:FindFirstChild("Left Arm")
	if not braco or not braco:IsA("BasePart") then return end
	local n = (char:GetAttribute("Ataduras") :: number? or 0) + 1
	if n > 3 then return end
	char:SetAttribute("Ataduras", n)
	local y = -0.55 + (n - 1) * 0.45
	local function faixa(tam: Vector3, pos: Vector3, cor: Color3)
		local p = Instance.new("Part")
		p.Name = "Atadura"
		p.Size = tam
		p.Color = cor
		p.Material = Enum.Material.Fabric
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CFrame = braco.CFrame * CFrame.new(pos)
		local w = Instance.new("Weld")
		w.Part0 = braco
		w.Part1 = p
		w.C0 = CFrame.new(pos)
		w.Parent = p
		p.Parent = braco
	end
	faixa(Vector3.new(1.06, 0.36, 1.06), Vector3.new(0, y, 0), Color3.fromHex("#e9e4d6"))
	faixa(Vector3.new(0.25, 0.2, 0.04), Vector3.new(rng:NextNumber(-0.25, 0.25), y, -0.54), Color3.fromHex("#8a2a20"))
end

local function usarBandagem(j: Player)
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum or hum.Health <= 0 then return end
	local n = char:GetAttribute("Bandagens") :: number? or 0
	if n <= 0 or hum.Health >= hum.MaxHealth or char:GetAttribute("Enfaixando") then return end
	char:SetAttribute("Bandagens", n - 1)
	char:SetAttribute("Enfaixando", workspace:GetServerTimeNow())
	task.spawn(function()
		local passos = 10
		for _ = 1, passos do
			task.wait(Config.BANDAGEM_TEMPO / passos)
			if hum.Health <= 0 or not char.Parent then return end
			hum.Health = math.min(hum.MaxHealth, hum.Health + Config.BANDAGEM_CURA / passos)
		end
		char:SetAttribute("Enfaixando", nil)
		atadura(char)
	end)
end

function Mochilas.init()
	Rede.on("UsarBandagem", 0.5, usarBandagem)
	Players.PlayerRemoving:Connect(function(j) ultimaPegada[j] = nil end)
end

function Mochilas.start()
	-- a caixa de suprimentos é criada pelo sistema Coletes
	local caixa = workspace:WaitForChild("CaixaSuprimentos", 30)
	if not caixa then
		warn("[Mochilas] caixa de suprimentos não encontrada")
		return
	end
	-- mochila de mostra encostada do lado da caixa (sem as alças), bolso de fora virado para o nascimento
	if caixa:IsA("BasePart") then
		local tronco = Vector3.new(2, 2, 1)
		local L = Aparencia.LIMITES.tronco
		local esc = tronco / (L.max - L.min)
		local quadro = caixa.CFrame * CFrame.new(3, -0.8 - 0.8 * esc.Y, -0.3) * CFrame.Angles(0, 0.3, 0)
		local visual = caixa:FindFirstChild("Visual") or caixa
		for _, cx in MochilaModelo.montar(false).mochila do
			if cx.o.Z < -2 then Caixas.criar(cx, quadro, esc, caixa, visual).Anchored = true end
		end
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "mochila"
	prompt.ActionText = "Pegar mochila"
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
		if char:GetAttribute("Mochila") and (char:GetAttribute("Bandagens") :: number? or 0) >= Config.MOCHILA_BANDAGENS then return end
		local agora = os.clock()
		local espera = Config.MOCHILA_ESPERA - (agora - (ultimaPegada[j] or -math.huge))
		if espera > 0 then
			char:SetAttribute("MochilaEspera", math.ceil(espera) + rng:NextNumber(0, 0.5))
			return
		end
		ultimaPegada[j] = agora
		if char:GetAttribute("Mochila") then
			char:SetAttribute("Bandagens", Config.MOCHILA_BANDAGENS) -- já tem: só repõe as bandagens
		else
			pegar(j, char)
		end
	end)
end

return Mochilas
