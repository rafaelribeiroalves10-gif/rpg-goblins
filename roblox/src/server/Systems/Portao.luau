--!strict
-- O portão da escola: duas folhas de grade com chapa, abertas e fechadas por quem estiver perto (segurar E). As folhas
-- são soldadas numa dobradiça ancorada que gira; quem decide é o servidor. Só existe no mapa da escola.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local EscolaModelo = require(ReplicatedStorage.Shared.EscolaModelo)

local Portao = {}

local AZUL, FERRO, CHAPA = Color3.fromHex("#2b4f68"), Color3.fromHex("#3a3d41"), Color3.fromHex("#5b6876")
local TEMPO, ABRE = 1.4, math.rad(96)

local aberto = false
local mexendo = false
local folhas: { { eixo: Part, fechado: CFrame, giro: number } } = {}
local avisos: { ProximityPrompt } = {}

local function folha(pasta: Instance, lado: number)
	local w = EscolaModelo.PORTAO / 2 - 0.15
	local eixo = Instance.new("Part")
	eixo.Name = "Dobradica"
	eixo.Anchored = true
	eixo.CanCollide = false
	eixo.Size = Vector3.new(0.6, 10.6, 0.6)
	eixo.Color = FERRO
	eixo.Material = Enum.Material.Metal
	eixo.CFrame = CFrame.new(lado * EscolaModelo.PORTAO / 2, 5.5, EscolaModelo.FRENTE - 0.8)
	eixo.Parent = pasta
	-- x: da dobradiça para o meio; y: do chão
	local function peca(x: number, y: number, sx: number, sy: number, sz: number, cor: Color3, colide: boolean)
		local p = Instance.new("Part")
		p.Size = Vector3.new(sx, sy, sz)
		p.Color = cor
		p.Material = Enum.Material.Metal
		p.CanCollide = colide
		p.Massless = true
		p.CFrame = eixo.CFrame * CFrame.new(-lado * (x + sx / 2), y + sy / 2 - 5.5, 0)
		local solda = Instance.new("WeldConstraint")
		solda.Part0, solda.Part1 = eixo, p
		solda.Parent = p
		p.Parent = pasta
	end
	peca(0.1, 0.3, w, 4.6, 0.3, CHAPA, true) -- chapa de baixo
	peca(0.1, 4.9, w, 5.6, 0.2, AZUL, true) -- a grade colide como uma placa fina (transparente, embaixo das barras)
	local placa = pasta:GetChildren()[#pasta:GetChildren()] :: Part
	placa.Transparency = 1
	placa.CanQuery = false -- dá para atirar e enxergar pela grade
	for _, y in { 0.3, 4.6, 10 } do peca(0.1, y, w, 0.5, 0.5, AZUL, false) end
	peca(0.1, 0.3, 0.5, 10.2, 0.5, AZUL, false); peca(w - 0.4, 0.3, 0.5, 10.2, 0.5, AZUL, false)
	for i = 1, 7 do peca(0.1 + i * w / 8, 5, 0.25, 5.2, 0.25, AZUL, false) end
	for i = 0, 8 do peca(0.2 + i * w / 9, 10.5, 0.2, 0.9, 0.2, FERRO, false) end -- pontas de lança
	table.insert(folhas, { eixo = eixo, fechado = eixo.CFrame, giro = -lado * ABRE }) -- abre para dentro
end

function Portao.aberto(): boolean return aberto end

function Portao.mudar(quer: boolean)
	if mexendo or quer == aberto then return end
	mexendo = true
	aberto = quer
	workspace:SetAttribute("PortaoAberto", aberto)
	for _, f in folhas do
		local alvo = if aberto then f.fechado * CFrame.Angles(0, f.giro, 0) else f.fechado
		TweenService:Create(f.eixo, TweenInfo.new(TEMPO, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = alvo }):Play()
	end
	task.delay(TEMPO, function()
		mexendo = false
		for _, a in avisos do a.ActionText = if aberto then "Fechar o portão" else "Abrir o portão" end
	end)
end

function Portao.start()
	if Config.MAPA_ESTILO ~= "escola" then return end
	local pasta = Instance.new("Model")
	pasta.Name = "Portao"
	pasta.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	folha(pasta, -1)
	folha(pasta, 1)
	-- um aviso de cada lado, parado no pilar (não anda com a folha)
	for _, z in { EscolaModelo.FRENTE - 4, EscolaModelo.FRENTE + 2.5 } do
		local p = Instance.new("Part")
		p.Name = "Aviso"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Transparency = 1
		p.Size = Vector3.one
		p.CFrame = CFrame.new(EscolaModelo.PORTAO / 2 - 1, 4, z)
		p.Parent = pasta
		local a = Instance.new("ProximityPrompt")
		a.ActionText = "Abrir o portão"
		a.ObjectText = "Portão da escola"
		a.KeyboardKeyCode = Enum.KeyCode.E
		a.HoldDuration = 0.6
		a.MaxActivationDistance = 13
		a.RequiresLineOfSight = false
		a.Parent = p
		a.Triggered:Connect(function(j: Player)
			local hum = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then Portao.mudar(not aberto) end
		end)
		table.insert(avisos, a)
	end
	workspace:SetAttribute("PortaoAberto", false)
	pasta.Parent = workspace
end

return Portao
