--!strict
-- Brilho do loot raro: luz da cor do nível e um feixe fino de luz subindo do item (dá para achar de longe, no escuro
-- das ruínas). Tudo sem colisão e sem asset externo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LootRaro = require(ReplicatedStorage.Shared.LootRaro)

local Brilho = {}

function Brilho.por(base: BasePart, nivel: string)
	local cor = LootRaro.COR[nivel]
	if not cor then return end
	local luz = Instance.new("PointLight")
	luz.Color = cor
	luz.Range = if nivel == "epico" then 10 else 7
	luz.Brightness = 1.6
	luz.Shadows = false
	luz.Parent = base
	local feixe = Instance.new("Part")
	feixe.Name = "Feixe"
	feixe.Anchored = true
	feixe.CanCollide = false
	feixe.CanQuery = false
	feixe.CanTouch = false
	feixe.CastShadow = false
	feixe.Material = Enum.Material.Neon
	feixe.Color = cor
	feixe.Transparency = 0.55
	local alto = if nivel == "epico" then 7 else 4.5
	feixe.Size = Vector3.new(0.12, alto, 0.12)
	feixe.CFrame = CFrame.new(base.Position + Vector3.new(0, alto / 2, 0))
	feixe.Parent = base
	base:SetAttribute("Raridade", nivel)
end

return Brilho
