--!strict
-- Peças de uma Lista do MoveisModelo soldadas numa âncora (o que anda junto com um veículo). `quadro` = sistema da lista.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Moveis = require(ReplicatedStorage.Shared.MoveisModelo)

local Pecas = {}

function Pecas.soldar(lista: Moveis.Lista, quadro: CFrame, ancora: BasePart, pai: Instance): { Part }
	local r: { Part } = {}
	for _, b in lista do
		local p = Instance.new("Part")
		p.Name = "Peca"
		if b.cil then p.Shape = Enum.PartType.Cylinder end
		p.Size = Vector3.new(math.max(b.s.X, 0.05), math.max(b.s.Y, 0.05), math.max(b.s.Z, 0.05))
		p.CFrame = quadro * b.cf
		p.Color = b.c
		p.Material = b.mat or Enum.Material.SmoothPlastic
		if b.mat == Enum.Material.Glass then p.Transparency = 0.45 end
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide, p.CanQuery, p.CanTouch = b.solido, b.solido, false
		p.Massless = true
		if b.solido then p.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 100, 1) end -- raspa na parede sem agarrar
		p.CastShadow = b.s.X * b.s.Y * b.s.Z > 1
		p.CollisionGroup = "Motos"
		local solda = Instance.new("Weld")
		solda.Part0, solda.Part1 = ancora, p
		solda.C0 = ancora.CFrame:ToObjectSpace(p.CFrame)
		solda.Parent = p
		p.Parent = pai
		table.insert(r, p)
	end
	return r
end

return Pecas
