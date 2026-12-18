--!strict
-- Cinto de guarnição com suspensório: pega na caixa de suprimentos (segurar G) ou faz na bancada.
-- Fica no corpo (o suspensório some se tiver colete) e dá CINTO_ESPACOS espaços a mais no inventário (bolsos).
-- A pistola que não está na mão fica no coldre (a última usada: Glock, .40 ou revólver) e a faca na bainha;
-- quando o jogador saca, ela some do coldre. Morreu: perde o cinto.
-- Atributos no personagem: Cinto (true) e UltimaPistola (tipo da arma que vai no coldre).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local CintoModelo = require(Shared.CintoModelo)
local Aparencia = require(Shared.Aparencia)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Inventario = require(script.Parent.Inventario)
local Armas = require(script.Parent.Armas)

local Cintos = {}

local GIRO = CFrame.Angles(0, math.pi, 0)
local L = Aparencia.LIMITES.tronco
local PISTOLAS = { pistola = true, pistola40 = true, revolver = true }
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

-- uma arma guardada (blocos do modelo da arma) com o ponto `ancora` em `pos` no espaço do Torso
local function guardar(tronco: BasePart, pasta: Instance, tipo: string, pos: Vector3, ancora: Vector3)
	local d = Armas.DEFS[tipo]
	if not d then return end
	local quadro = tronco.CFrame * CFrame.fromMatrix(pos, CintoModelo.EIXO_X, CintoModelo.EIXO_Y) * CFrame.new(-ancora * d.esc)
	local partes = d.partes()
	for _, lista in partes do
		for _, cx in lista do Caixas.criar(cx, quadro, d.esc, tronco, pasta) end
	end
end

-- refaz o que está no coldre e na bainha conforme a arma que está na mão
local function atualizarGuardadas(char: Model)
	local antigo = char:FindFirstChild("CintoArmas")
	if antigo then antigo:Destroy() end
	if not char:GetAttribute("Cinto") then return end
	local tronco = char:FindFirstChild("Torso")
	if not tronco or not tronco:IsA("BasePart") then return end
	local naMao = char:FindFirstChildOfClass("Tool")
	local tipoNaMao = if naMao then naMao:GetAttribute("Tipo") :: string? else nil
	local pasta = Instance.new("Folder")
	pasta.Name = "CintoArmas"
	local pistola = char:GetAttribute("UltimaPistola") :: string? or "pistola"
	if not (tipoNaMao and PISTOLAS[tipoNaMao]) then
		local d = Armas.DEFS[pistola]
		if d then guardar(tronco, pasta, pistola, CintoModelo.COLDRE, Vector3.new(0, d.cano.Y, 0)) end
	end
	if tipoNaMao ~= "faca" then guardar(tronco, pasta, "faca", CintoModelo.BAINHA, Vector3.zero) end
	pasta.Parent = char
end

function Cintos.vestir(j: Player, char: Model)
	char:SetAttribute("Cinto", true)
	montarVisual(char)
	atualizarGuardadas(char)
	Inventario.atualizarEspacos(j)
	char.ChildAdded:Connect(function(f)
		if f.Name == "Colete" then montarVisual(char) end
		if f:IsA("Tool") then
			local tipo = f:GetAttribute("Tipo") :: string?
			if tipo and PISTOLAS[tipo] then char:SetAttribute("UltimaPistola", tipo) end
			atualizarGuardadas(char)
		end
	end)
	char.ChildRemoved:Connect(function(f)
		if f.Name == "Colete" then montarVisual(char) end
		if f:IsA("Tool") then atualizarGuardadas(char) end
	end)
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
