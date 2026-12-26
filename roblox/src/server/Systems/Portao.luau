--!strict
-- Os portões de grade (o da escola e o do quartel): duas folhas abertas e fechadas por quem estiver perto (segurar E).
-- As folhas são soldadas numa dobradiça ancorada que gira; quem decide é o servidor. Só existem no mapa da escola.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local EscolaModelo = require(ReplicatedStorage.Shared.EscolaModelo)
local QuartelModelo = require(ReplicatedStorage.Shared.QuartelModelo)

local Portao = {}

local FERRO = Color3.fromHex("#3a3d41")
local TEMPO, ABRE = 1.4, math.rad(96)

-- portão fechado com a onda do lado de fora: cada batida soma; quem está dentro ouve e vê a folha tremer
type Alvo = { quadro: CFrame, largura: number, fechado: () -> boolean, bater: () -> (), abrir: () -> () }
local alvos: { Alvo } = {}
function Portao.empurrar(pos: Vector3)
	for _, a in alvos do
		local p = a.quadro:PointToObjectSpace(pos)
		if a.fechado() and math.abs(p.X) < a.largura / 2 + 2 and math.abs(p.Z) < 5 and math.abs(p.Y) < 12 then a.bater() end
	end
end

-- quem sabe mexer na tranca (Systems/Terno) abre de uma vez; devolve true se abriu
function Portao.arrombar(pos: Vector3): boolean
	for _, a in alvos do
		local p = a.quadro:PointToObjectSpace(pos)
		if a.fechado() and math.abs(p.X) < a.largura / 2 + 3 and math.abs(p.Z) < 9 and math.abs(p.Y) < 12 then
			a.abrir()
			return true
		end
	end
	return false
end

type Folha = { eixo: Part, fechado: CFrame, giro: number }

-- quadro: meio do vão, no chão, com +Z apontando para FORA; `atributo` fica no workspace dizendo se está aberto
local function criar(nome: string, quadro: CFrame, largura: number, cor: Color3, chapa: Color3, atributo: string, texto: string)
	local pasta = Instance.new("Model")
	pasta.Name = nome
	pasta.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	pasta:SetAttribute("Som", "metal")
	CollectionService:AddTag(pasta, "Abrivel") -- o som das batidas (Controllers/PortasSom)
	local folhas: { Folha } = {}
	local avisos: { ProximityPrompt } = {}
	local aberto, mexendo = false, false

	for _, lado in { -1, 1 } do
		local w = largura / 2 - 0.15
		local eixo = Instance.new("Part")
		eixo.Name = "Dobradica"
		eixo.Anchored = true
		eixo.CanCollide = false
		eixo.Size = Vector3.new(0.6, 10.6, 0.6)
		eixo.Color = FERRO
		eixo.Material = Enum.Material.Metal
		eixo.CFrame = quadro * CFrame.new(lado * largura / 2, 5.5, 0)
		eixo.Parent = pasta
		-- x: da dobradiça para o meio; y: do chão
		local function peca(x: number, y: number, sx: number, sy: number, sz: number, c: Color3, colide: boolean): Part
			local p = Instance.new("Part")
			p.Size = Vector3.new(sx, sy, sz)
			p.Color = c
			p.Material = Enum.Material.Metal
			p.CanCollide = colide
			p.Massless = true
			p.CFrame = eixo.CFrame * CFrame.new(-lado * (x + sx / 2), y + sy / 2 - 5.5, 0)
			local solda = Instance.new("WeldConstraint")
			solda.Part0, solda.Part1 = eixo, p
			solda.Parent = p
			p.Parent = pasta
			return p
		end
		peca(0.1, 0.3, w, 4.6, 0.3, chapa, true) -- chapa de baixo
		local placa = peca(0.1, 4.9, w, 5.6, 0.2, cor, true) -- a grade colide como uma placa fina (transparente, embaixo das barras)
		placa.Transparency = 1
		placa.CanQuery = false -- dá para atirar e enxergar pela grade
		for _, y in { 0.3, 4.6, 10 } do peca(0.1, y, w, 0.5, 0.5, cor, false) end
		peca(0.1, 0.3, 0.5, 10.2, 0.5, cor, false); peca(w - 0.4, 0.3, 0.5, 10.2, 0.5, cor, false)
		for i = 1, 7 do peca(0.1 + i * w / 8, 5, 0.25, 5.2, 0.25, cor, false) end
		for i = 0, 8 do peca(0.2 + i * w / 9, 10.5, 0.2, 0.9, 0.2, FERRO, false) end -- pontas de lança
		table.insert(folhas, { eixo = eixo, fechado = eixo.CFrame, giro = -lado * ABRE }) -- abre para dentro
	end

	local function mudar(quer: boolean)
		if mexendo or quer == aberto then return end
		mexendo = true
		aberto = quer
		workspace:SetAttribute(atributo, aberto)
		pasta:SetAttribute("Aberto", aberto)
		pasta:SetAttribute("Mexeu", os.clock())
		for _, f in folhas do
			local alvo = if aberto then f.fechado * CFrame.Angles(0, f.giro, 0) else f.fechado
			TweenService:Create(f.eixo, TweenInfo.new(TEMPO, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = alvo }):Play()
		end
		task.delay(TEMPO, function()
			mexendo = false
			for _, a in avisos do a.ActionText = if aberto then "Fechar o portão" else "Abrir o portão" end
		end)
	end
	local batidas, ultima = 0, 0
	table.insert(alvos, {
		quadro = quadro, largura = largura,
		fechado = function() return not aberto and not mexendo end,
		abrir = function() mudar(true) end,
		bater = function()
			local agora = os.clock()
			if agora - ultima < 0.25 then return end -- mais zumbis batem mais rápido, até um limite
			if agora - ultima > 12 then batidas = 0 end
			ultima = agora
			batidas += 1
			pasta:SetAttribute("Batida", agora)
			if batidas >= Config.PORTAO_BATIDAS then
				batidas = 0
				mudar(true) -- arrombado: dá para fechar de novo
				return
			end
			for _, f in folhas do
				TweenService:Create(f.eixo, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true), { CFrame = f.fechado * CFrame.Angles(0, f.giro * 0.02, 0) }):Play()
			end
		end,
	})
	-- um aviso de cada lado, parado no pilar (não anda com a folha)
	for _, z in { -3.2, 3.3 } do
		local p = Instance.new("Part")
		p.Name = "Aviso"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Transparency = 1
		p.Size = Vector3.one
		p.CFrame = quadro * CFrame.new(largura / 2 - 1, 4, z)
		p.Parent = pasta
		local a = Instance.new("ProximityPrompt")
		a.ActionText = "Abrir o portão"
		a.ObjectText = texto
		a.KeyboardKeyCode = Enum.KeyCode.E
		a.HoldDuration = 0.6
		a.MaxActivationDistance = 13
		a.RequiresLineOfSight = false
		a.Parent = p
		a.Triggered:Connect(function(j: Player)
			local hum = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then mudar(not aberto) end
		end)
		table.insert(avisos, a)
	end
	workspace:SetAttribute(atributo, false)
	pasta.Parent = workspace
end

function Portao.start()
	if Config.MAPA_ESTILO ~= "escola" then return end
	criar("Portao", CFrame.new(0, 0, EscolaModelo.FRENTE - 0.8), EscolaModelo.PORTAO, Color3.fromHex("#2b4f68"), Color3.fromHex("#5b6876"), "PortaoAberto", "Portão da escola")
	-- no quartel o lado de fora é -Z
	local pos, giro = QuartelModelo.quadro()
	criar("PortaoQuartel", CFrame.new(pos) * CFrame.Angles(0, giro + math.pi, 0), QuartelModelo.PORTAO, Color3.fromHex("#3f4528"), Color3.fromHex("#5c6339"), "PortaoQuartelAberto", "Portão do quartel")
end

return Portao
