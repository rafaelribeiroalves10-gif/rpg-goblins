--!strict
-- O que funciona dentro das casas (e em todo prédio que tem o móvel): cama, sofá, pia, fogão, luz, horta e bomba d'água.
-- Os lugares vêm marcados nos modelos (`uso` da peça, Moveis.usar); quem monta o mapa (Quartel.mobiliar) chama Casas.ligar.
--   cama: DESCANSAR deita e a vida volta DESCANSO_CAMA por segundo, até o máximo (sem sangrar e sem fome ou sede). Levanta
--         ao andar, pular, sacar arma, levar dano ou morrer, no lugar onde estava.
--   sofá: SENTAR (assento de verdade), a vida volta DESCANSO_SOFA por segundo.
--   pia:  bebe da torneira; a caixa d'água da casa tem PIA_GOLES goles e enche de novo aos poucos.
--   fogão: ESQUENTAR come na hora a melhor comida da mochila e ela vale COZIDO_VALE vezes mais fome.
--   horta: COLHER dá fruta ou verdura e nasce de novo depois de HORTA_VOLTA s. Bomba: água à vontade.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Itens = require(ReplicatedStorage.Shared.Itens)
local Moveis = require(ReplicatedStorage.Shared.MoveisModelo)
local Inventario = require(script.Parent.Inventario)
local Sobrevivencia = require(script.Parent.Sobrevivencia)

local Casas = {}

-- a melhor primeiro (as que faz sentido esquentar)
local COZINHA = { "carne", "congelado", "comida", "macarrao", "sardinha", "milho" }
local COLHEITA = { "milho", "maca", "laranja", "banana" }
local rng = Random.new()

local function numero(c: Instance, nome: string): number return c:GetAttribute(nome) :: number? or 0 end
local function corpo(j: Player): (Model?, Humanoid?, BasePart?)
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not hum or hum.Health <= 0 or not raiz or not raiz:IsA("BasePart") then return nil, nil, nil end
	return char, hum, raiz
end
local function ocupado(char: Model): boolean
	for _, a in { "Comendo", "Bebendo", "Curando", "Rolando", "Agarrado", "Descansando" } do if char:GetAttribute(a) ~= nil then return true end end
	return false
end
local function curar(char: Model, hum: Humanoid, quanto: number)
	if numero(char, "Sangrando") > 0 or numero(char, "Fome") < 15 or numero(char, "Sede") < 15 then return end
	if hum.Health < hum.MaxHealth then hum.Health = math.min(hum.MaxHealth, hum.Health + quanto) end
end

local function aviso(p: BasePart, objeto: string, acao: string, segura: number): ProximityPrompt
	local a = Instance.new("ProximityPrompt")
	a.ObjectText, a.ActionText = objeto, acao
	a.KeyboardKeyCode, a.GamepadKeyCode = Enum.KeyCode.E, Enum.KeyCode.ButtonY
	a.HoldDuration, a.MaxActivationDistance = segura, 6.5
	a.RequiresLineOfSight = false
	a.Parent = p
	return a
end

local function cama(p: BasePart)
	local a = aviso(p, "Cama", "Descansar", 0.3)
	a.MaxActivationDistance = 7
	local dono: Player? = nil -- quem está deitado
	local levanta = false
	a.Triggered:Connect(function(j: Player)
		if dono then
			if dono == j then levanta = true else Inventario.aviso(j, "TEM GENTE NESSA CAMA") end
			return
		end
		local char, hum, raiz = corpo(j)
		if not char or not hum or not raiz or hum.Sit or ocupado(char) or raiz.Anchored then return end
		if (raiz.Position - p.Position).Magnitude > 12 then return end
		dono, levanta = j, false
		a.ActionText = "Levantar"
		hum:UnequipTools()
		char:SetAttribute("Deitado", nil)
		local volta = raiz.CFrame
		char:SetAttribute("Descansando", true)
		hum.PlatformStand = true
		raiz.Anchored = true
		-- de costas no colchão, cabeça no travesseiro (-Z da cama)
		char:PivotTo(p.CFrame * CFrame.new(0, 0.6, -0.6) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, math.pi, 0))
		Inventario.aviso(j, if numero(char, "Sangrando") > 0 then "SANGRANDO: DEITADO NÃO MELHORA" elseif numero(char, "Fome") < 15 or numero(char, "Sede") < 15 then "COM FOME OU SEDE NÃO DÁ PARA MELHORAR" else "DESCANSANDO (ANDE PARA LEVANTAR)")
		task.wait(0.6) -- solta a tecla antes de contar como "andou"
		local vida = hum.Health
		while char.Parent and j.Parent and hum.Health > 0 do
			if levanta or hum.Health < vida - 0.5 or hum.MoveDirection.Magnitude > 0.1 or hum.Jump or char:FindFirstChildOfClass("Tool") or char:GetAttribute("Agarrado") then break end
			curar(char, hum, Config.DESCANSO_CAMA * 0.2)
			vida = hum.Health
			task.wait(0.2)
		end
		dono = nil
		a.ActionText = "Descansar"
		if not char.Parent or not raiz.Parent then return end
		if hum.Health > 0 then char:PivotTo(volta) end
		raiz.Anchored = false
		hum.PlatformStand = false
		char:SetAttribute("Descansando", nil)
	end)
end

local sofas: { Seat } = {}
local function sofa(p: BasePart)
	local s = Instance.new("Seat")
	s.Name = "Sofa"
	s.Anchored = true
	s.CanCollide, s.CanQuery, s.CanTouch = false, false, false -- não senta sozinho ao encostar
	s.Transparency = 1
	s.Size = Vector3.new(1.6, 0.2, 1.6)
	s.CFrame = p.CFrame * CFrame.new(0, -0.1, 0) * CFrame.Angles(0, math.pi, 0)
	s.Parent = p.Parent
	table.insert(sofas, s)
	local a = aviso(p, "Sofá", "Sentar", 0.15)
	a.MaxActivationDistance = 5
	a.Triggered:Connect(function(j: Player)
		local char, hum, raiz = corpo(j)
		if not char or not hum or not raiz or hum.Sit or ocupado(char) or s.Occupant or (raiz.Position - p.Position).Magnitude > 11 then return end
		hum:UnequipTools()
		char:SetAttribute("Deitado", nil)
		s:Sit(hum)
	end)
	s:GetPropertyChangedSignal("Occupant"):Connect(function() a.Enabled = s.Occupant == nil end)
end

local function pia(p: BasePart)
	local a = aviso(p, "Torneira", "Beber água", 0.2)
	local goles, desde = Config.PIA_GOLES, os.clock()
	a.Triggered:Connect(function(j: Player)
		local char = corpo(j)
		if not char or ocupado(char) then return end
		local agora = os.clock()
		if goles >= Config.PIA_GOLES then desde = agora end
		local novos = math.floor((agora - desde) / Config.PIA_VOLTA)
		if novos > 0 then goles = math.min(Config.PIA_GOLES, goles + novos); desde += novos * Config.PIA_VOLTA end
		if numero(char, "Sede") >= 99 then Inventario.aviso(j, "SEM SEDE"); return end
		if goles < 1 then Inventario.aviso(j, "SECOU: A CAIXA D'ÁGUA ESTÁ ENCHENDO"); return end
		if Sobrevivencia.beber(j, char, Config.PIA_SEDE, "caneca") then goles -= 1 end
	end)
end

local function fogao(p: BasePart)
	aviso(p, "Fogão", "Esquentar comida", 0.4).Triggered:Connect(function(j: Player)
		local char = corpo(j)
		if not char or ocupado(char) then return end
		if numero(char, "Fome") >= 99 then Inventario.aviso(j, "SEM FOME"); return end
		for _, id in COZINHA do
			local d = Itens.POR_ID[id]
			if not d or Inventario.contar(j, id) < 1 then continue end
			if Sobrevivencia.comer(j, char, math.floor((d.fome or 0) * Config.COZIDO_VALE), math.max(0, d.sede or 0), id) then Inventario.remover(j, id, 1) end
			return
		end
		Inventario.aviso(j, "TRAGA LATA, MACARRÃO, MILHO OU CARNE")
	end)
end

local function horta(p: BasePart)
	local a = aviso(p, "Horta", "Colher", 0.6)
	a.Triggered:Connect(function(j: Player)
		if not corpo(j) or not a.Enabled then return end
		local id = COLHEITA[rng:NextInteger(1, #COLHEITA)]
		local entrou = Inventario.adicionar(j, id, rng:NextInteger(1, 2))
		if entrou < 1 then Inventario.aviso(j, "MOCHILA CHEIA"); return end
		Inventario.aviso(j, `COLHEU {entrou} {string.upper(Itens.POR_ID[id].nome)}`)
		a.Enabled = false
		task.delay(Config.HORTA_VOLTA, function() a.Enabled = true end)
	end)
end

local function bomba(p: BasePart)
	aviso(p, "Bomba d'água", "Beber água", 0.4).Triggered:Connect(function(j: Player)
		local char = corpo(j)
		if not char or ocupado(char) then return end
		if numero(char, "Sede") >= 99 then Inventario.aviso(j, "SEM SEDE"); return end
		Sobrevivencia.beber(j, char, 100, "caneca")
	end)
end

local ultima: Part? = nil -- a lâmpada vem sempre logo antes do interruptor dela
local function lampada(p: Part)
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * 0.55
	p.Transparency = 0
	p.Color = Color3.fromRGB(120, 112, 92)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Enabled = Color3.fromRGB(255, 214, 150), 1.4, 20, false
	l.Parent = p
	ultima = p
end
local function luz(p: BasePart)
	local lamp = ultima
	ultima = nil
	if not lamp then return end
	local l = lamp:FindFirstChildOfClass("PointLight")
	local a = aviso(p, "Luz", "Acender", 0)
	a.MaxActivationDistance = 5
	a.Triggered:Connect(function(j: Player)
		if not l or not corpo(j) then return end
		l.Enabled = not l.Enabled
		lamp.Material = if l.Enabled then Enum.Material.Neon else Enum.Material.SmoothPlastic
		lamp.Color = if l.Enabled then Color3.fromRGB(255, 226, 170) else Color3.fromRGB(120, 112, 92)
		a.ActionText = if l.Enabled then "Apagar" else "Acender"
	end)
end

local FAZ: { [string]: (any) -> () } = { cama = cama, sofa = sofa, pia = pia, fogao = fogao, horta = horta, poco = bomba, lampada = lampada, luz = luz }

function Casas.ligar(pai: Instance, b: Moveis.Peca, quadro: CFrame)
	local f = FAZ[b.uso or ""]
	if not f then return end
	local p = Instance.new("Part")
	p.Name = "Fixa" -- não some de longe
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Transparency = 1
	p.Size = b.s
	p.CFrame = quadro * b.cf
	p.Parent = pai
	f(p)
end

function Casas.start()
	while true do -- sentado no sofá a vida volta devagar
		task.wait(0.5)
		for _, s in sofas do
			local hum = s.Occupant
			local char = hum and hum.Parent
			if hum and hum.Health > 0 and char and char:IsA("Model") and Players:GetPlayerFromCharacter(char) then curar(char, hum, Config.DESCANSO_SOFA * 0.5) end
		end
	end
end

return Casas
