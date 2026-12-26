--!strict
-- Tampas de bueiro (mapa da escola): chapas de ferro que correm para o lado e abrem o buraco da escada do esgoto
-- (Shared/EsgotoModelo). Segurar E de cima, ou de baixo no alto da escada. Quem decide é o servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local EsgotoModelo = require(ReplicatedStorage.Shared.EsgotoModelo)

local Bueiros = {}

local TEMPO = 0.9
local FERRO, FERRO_ESC = Color3.fromHex("#4a4d52"), Color3.fromHex("#26282b")

local function criar(pasta: Instance, b: EsgotoModelo.Bueiro)
	local m = Instance.new("Model")
	m.Name = "Bueiro"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local quadro = CFrame.new(b.pos) * CFrame.Angles(0, b.giro, 0)
	-- um pouco maior que o buraco: apoia na moldura; aberta, fica deitada no asfalto
	local fechada = quadro * CFrame.new(0, 0.27, 0)
	local corrida = quadro * CFrame.new(b.corre + Vector3.new(0, 0.27, 0))
	local tampa = Instance.new("Part")
	tampa.Name = "Tampa"
	tampa.Anchored = true
	tampa.Size = Vector3.new(b.largura + 0.5, 0.3, b.comprimento + 0.5)
	tampa.Color = FERRO
	tampa.Material = Enum.Material.DiamondPlate
	tampa.CFrame = if b.aberto then corrida else fechada
	tampa.Parent = m
	m.PrimaryPart = tampa
	-- frisos e alças soldados (andam com ela)
	local function friso(x: number, z: number, sx: number, sz: number)
		local p = Instance.new("Part")
		p.Size = Vector3.new(sx, 0.08, sz)
		p.Color = FERRO_ESC
		p.Material = Enum.Material.Metal
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		p.CFrame = tampa.CFrame * CFrame.new(x, 0.18, z)
		local s = Instance.new("WeldConstraint")
		s.Part0, s.Part1 = tampa, p
		s.Parent = p
		p.Parent = m
	end
	for k = -1, 1 do friso(0, k * b.comprimento / 3.4, b.largura - 0.6, 0.3) end
	friso(-b.largura / 2 + 0.2, 0, 0.3, b.comprimento - 0.4); friso(b.largura / 2 - 0.2, 0, 0.3, b.comprimento - 0.4)

	local base = Instance.new("Part") -- o aviso fica parado no buraco
	base.Name = "Aviso"
	base.Anchored = true
	base.CanCollide = false
	base.CanQuery = false
	base.Transparency = 1
	base.Size = Vector3.one * 0.5
	base.CFrame = quadro * CFrame.new(0, -1.5, 0)
	base.Parent = m
	local a = Instance.new("ProximityPrompt")
	a.ObjectText = "Bueiro (" .. b.rua .. ")"
	a.ActionText = if b.aberto then "Fechar" else "Abrir"
	a.KeyboardKeyCode = Enum.KeyCode.E
	a.HoldDuration = 0.8
	a.MaxActivationDistance = 9
	a.RequiresLineOfSight = false
	a.Parent = base

	local aberto, mexendo = b.aberto, false
	a.Triggered:Connect(function(j: Player)
		local hum = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
		if mexendo or not hum or hum.Health <= 0 then return end
		mexendo = true
		aberto = not aberto
		TweenService:Create(tampa, TweenInfo.new(TEMPO, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = if aberto then corrida else fechada }):Play()
		task.delay(TEMPO, function()
			mexendo = false
			a.ActionText = if aberto then "Fechar" else "Abrir"
		end)
	end)
	m.Parent = pasta
end

function Bueiros.start()
	if Config.MAPA_ESTILO ~= "escola" then return end
	local pasta = Instance.new("Folder")
	pasta.Name = "Bueiros"
	pasta.Parent = workspace
	for _, b in EsgotoModelo.bueiros() do criar(pasta, b) end
end

return Bueiros
