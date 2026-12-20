--!strict
-- Lanterna (item): USAR liga/desliga uma lanterna presa no peito (LanternaModelo), apontando para a frente, com
-- SpotLight e a lente acesa (Neon) quando ligada. Não gasta o item. Some se o item sair do inventário (largou,
-- trocou) ou se o personagem morrer; volta desligada ao renascer se ainda tiver o item.
-- Os clientes dão a textura cartoon dela (TexturasMundo, pasta "LanternaPeito").
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LanternaModelo = require(ReplicatedStorage.Shared.LanternaModelo)
local Caixas = require(script.Parent.Parent.Util.Caixas)
local Inventario = require(script.Parent.Inventario)

local LanternaPeito = {}

local E = LanternaModelo.ESCALA
local LENTE_ACESA, LENTE_APAGADA = Color3.fromHex("#fff6d8"), Color3.fromHex("#c8d4dc")
type Montada = { pasta: Folder, luz: SpotLight, lente: { BasePart } }
local montadas: { [Model]: Montada } = {}

local function tirar(char: Model)
	local m = montadas[char]
	if m then
		m.pasta:Destroy()
		montadas[char] = nil
	end
	char:SetAttribute("LanternaLigada", nil)
end

local function montar(char: Model): Montada?
	local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
	if not torso or not torso:IsA("BasePart") then return nil end
	local pasta = Instance.new("Folder")
	pasta.Name = "LanternaPeito"
	-- na alça do peito, lado esquerdo, a traseira encostada no peito e a frente (+Z do modelo) para a frente (-Z do torso)
	local atras = LanternaModelo.CENTRO.Z * E + 0.02 -- do centro até a traseira (encosta no peito, a 0,5 do meio do torso)
	local base = torso.CFrame * CFrame.new(-0.55, 0.45, -0.5 - atras) * CFrame.Angles(0, math.pi, 0)
	local quadro = base * CFrame.new(-LanternaModelo.CENTRO * E)
	local lente: { BasePart } = {}
	for nome, lista in LanternaModelo.montar() do
		for _, cx in lista do
			local p = Caixas.criar(cx, quadro, Vector3.one * E, torso, pasta)
			if nome == "lente" then table.insert(lente, p) end
		end
	end
	local at = Instance.new("Attachment")
	at.Name = "LuzLanterna"
	local posLuz = (quadro * CFrame.new(LanternaModelo.LUZ * E)).Position
	at.WorldCFrame = CFrame.lookAt(posLuz, posLuz + torso.CFrame.LookVector)
	at.Parent = torso
	local luz = Instance.new("SpotLight")
	luz.Face = Enum.NormalId.Front
	luz.Range = 45
	luz.Angle = 50
	luz.Brightness = 3
	luz.Shadows = true
	luz.Color = Color3.fromRGB(255, 240, 205)
	luz.Enabled = false
	luz.Parent = at
	pasta.Destroying:Connect(function() at:Destroy() end)
	pasta.Parent = char
	local m: Montada = { pasta = pasta, luz = luz, lente = lente }
	montadas[char] = m
	return m
end

local function ligar(m: Montada, liga: boolean, char: Model)
	m.luz.Enabled = liga
	for _, p in m.lente do
		p.Material = if liga then Enum.Material.Neon else Enum.Material.Glass
		p.Color = if liga then LENTE_ACESA else LENTE_APAGADA
	end
	char:SetAttribute("LanternaLigada", if liga then true else nil)
end

function LanternaPeito.init()
	Inventario.definirUso("lanterna", function(_j: Player, char: Model): boolean
		local m = montadas[char] or montar(char)
		if m then ligar(m, not m.luz.Enabled, char) end
		return false -- não gasta
	end)
end

function LanternaPeito.start()
	-- confere de tempos em tempos: sem o item, morto ou personagem trocado, tira
	task.spawn(function()
		while true do
			task.wait(1)
			for char in montadas do
				local j = Players:GetPlayerFromCharacter(char)
				local hum = char:FindFirstChildOfClass("Humanoid")
				if not char.Parent or not j or not hum or hum.Health <= 0 or Inventario.contar(j, "lanterna") <= 0 then
					tirar(char)
				end
			end
		end
	end)
end

return LanternaPeito
