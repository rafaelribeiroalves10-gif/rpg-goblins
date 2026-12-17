--!strict
-- Transforma uma "caixa" em pixels numa Part visual (sem colisão, sem massa) soldada numa âncora.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)

local Caixas = {}

-- quadro: CFrame do sistema de pixels (já girado/posicionado); esc: studs por pixel em cada eixo
function Caixas.criar(cx: Types.Caixa, quadro: CFrame, esc: Vector3, ancora: BasePart, pai: Instance): Part
	local tam = cx.s * esc
	local p = Instance.new("Part")
	p.Name = "Bloco"
	p.Size = Vector3.new(math.max(tam.X, 0.01), math.max(tam.Y, 0.01), math.max(tam.Z, 0.01))
	p.CFrame = quadro * CFrame.new((cx.o + cx.s / 2) * esc)
	p.Color = cx.c
	p.Material = cx.mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	local solda = Instance.new("Weld")
	solda.Part0 = ancora
	solda.Part1 = p
	solda.C0 = ancora.CFrame:ToObjectSpace(p.CFrame)
	solda.Parent = p
	p.Parent = pai
	return p
end

return Caixas
