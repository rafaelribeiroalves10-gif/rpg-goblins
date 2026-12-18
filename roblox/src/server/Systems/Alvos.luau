--!strict
-- Bonecos de treino em blocos (espantalho de saco) perto do nascimento.
-- Piscam ao levar tiro, desmontam ao "morrer" e voltam depois de alguns segundos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)

local Alvos = {}

local rgb = Color3.fromRGB
local POSICOES = { Vector3.new(-9, 0, -16), Vector3.new(0, 0, -20), Vector3.new(9, 0, -16) }

local function bloco(pai: Instance, nome: string, tam: Vector3, cf: CFrame, cor: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = pai
	return p
end

local criar: (Vector3) -> ()

criar = function(pos: Vector3)
	local m = Instance.new("Model")
	m.Name = "BonecoDeTreino"
	local cf = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0)) -- de frente para o nascimento
	local madeira, saco = rgb(110, 74, 44), rgb(176, 150, 104)
	bloco(m, "Poste", Vector3.new(0.6, 3, 0.6), cf * CFrame.new(0, 1.5, 0), madeira, Enum.Material.Wood)
	bloco(m, "Base", Vector3.new(2.4, 0.4, 2.4), cf * CFrame.new(0, 0.2, 0), madeira, Enum.Material.Wood)
	bloco(m, "Torso", Vector3.new(2, 2.2, 1), cf * CFrame.new(0, 4, 0), saco, Enum.Material.Fabric)
	bloco(m, "Braco", Vector3.new(4.6, 0.5, 0.5), cf * CFrame.new(0, 4.6, 0), madeira, Enum.Material.Wood)
	local cabeca = bloco(m, "Head", Vector3.new(1.6, 1.6, 1.6), cf * CFrame.new(0, 5.9, 0), saco, Enum.Material.Fabric)
	-- olhos em X costurados e boca, como pixels na frente do saco
	local frente = cabeca.CFrame * CFrame.new(0, 0, -0.81)
	for _, x in { -0.4, 0.4 } do
		bloco(m, "Olho", Vector3.new(0.4, 0.1, 0.02), frente * CFrame.new(x, 0.25, 0) * CFrame.Angles(0, 0, 0.785), rgb(40, 28, 20), Enum.Material.Fabric)
		bloco(m, "Olho", Vector3.new(0.4, 0.1, 0.02), frente * CFrame.new(x, 0.25, 0) * CFrame.Angles(0, 0, -0.785), rgb(40, 28, 20), Enum.Material.Fabric)
	end
	bloco(m, "Boca", Vector3.new(0.8, 0.12, 0.02), frente * CFrame.new(0, -0.35, 0), rgb(40, 28, 20), Enum.Material.Fabric)
	bloco(m, "Alvo", Vector3.new(0.8, 0.8, 0.04), cf * CFrame.new(0, 4.1, -0.52), rgb(170, 40, 30), Enum.Material.SmoothPlastic)

	local hum = Instance.new("Humanoid")
	hum.RequiresNeck = false
	hum.MaxHealth = Config.ALVO_VIDA
	hum.Health = Config.ALVO_VIDA
	hum.DisplayName = "Boneco de treino"
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	hum.Parent = m
	m.PrimaryPart = cabeca
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- com StreamingEnabled chega inteiro no cliente
	m.Parent = workspace:FindFirstChild("Mapa") or workspace

	-- pisca branco ao levar tiro
	local vida = hum.Health
	local cores: { [BasePart]: Color3 } = {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then cores[p] = p.Color end
	end
	hum.HealthChanged:Connect(function(nova)
		if nova < vida then
			for p in cores do p.Color = Color3.new(1, 1, 1) end
			task.delay(0.08, function()
				for p, c in cores do if p.Parent then p.Color = c end end
			end)
		end
		vida = nova
	end)
	hum.Died:Connect(function()
		-- desmonta: cada bloco voa para um lado
		for p in cores do
			p.Anchored = false
			p:ApplyImpulse(Vector3.new(math.random(-20, 20), math.random(15, 35), math.random(-20, 20)) * p.AssemblyMass)
		end
		Debris:AddItem(m, Config.ALVO_VOLTA)
		task.delay(Config.ALVO_VOLTA, criar, pos)
	end)
end

function Alvos.start()
	for _, p in POSICOES do criar(p) end
end

return Alvos
