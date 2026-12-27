--!strict
-- Infecção do zumbi (decidida NO SERVIDOR).
--   Mordida de zumbi que passa do colete (INFECCAO_MINIMO+ de dano) infecta com chance INFECCAO_CHANCE; já
--   infectado, cada mordida nova piora INFECCAO_MORDIDA. A infecção sobe sozinha de 0 a 100 em INFECCAO_DURACAO s:
--     1 incubação (0-30): só a marca da mordida;
--     2 febre (30-60): sede cai 1,5x, a vida não volta sozinha, tontura (câmera balança), tela esverdeada;
--     3 grave (60-90): tosse de tempos em tempos (perde vida), fôlego volta pela metade, veias escuras no corpo,
--       visão turva;
--     4 terminal (90-100): perde vida sem parar, tremendo. Em 100 morre.
--   Quem morre infectado (de qualquer jeito) levanta como zumbi depois de INFECCAO_VIRAR s, com a roupa dele.
--   Remédios: antibiótico (segura a infecção por um tempo e baixa um pouco), soro antiviral (cura) e o kit de
--   primeiros socorros, que limpa a ferida e cura se usado bem no começo (antes de INFECCAO_LIMPAR).
-- Atributos no personagem: Infeccao (0..100, inteiro; nada = sadio), InfeccaoSegura (antibiótico fazendo efeito),
-- Tosse (hora do servidor da última tosse) — os clientes mostram no HUD e animam.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Corpo = require(ReplicatedStorage.Shared.Corpo)
local Config = require(ReplicatedStorage.Shared.Config)
local Genetica = require(ReplicatedStorage.Shared.Genetica) -- bônus dos genes (sem gene: 1)
local Rede = require(script.Parent.Rede)
local Personagens = require(script.Parent.Personagens)

local Infeccao = {}

type Estado = { hum: Humanoid, nivel: number, seguraAte: number, proxTosse: number, estagio: number, veias: boolean }
local estados: { [Model]: Estado } = {}
local rng = Random.new()
local virar: ((Player, CFrame) -> ())? = nil

local NOMES_ESTAGIO = { "INCUBAÇÃO", "FEBRE", "GRAVE", "TERMINAL" }
Infeccao.NOMES_ESTAGIO = NOMES_ESTAGIO

local function aviso(j: Player?, texto: string)
	if j then Rede.para(j, "AvisoInventario", texto) end
end

local function estagioDe(n: number): number
	return if n <= 0 then 0 elseif n < 30 then 1 elseif n < 60 then 2 elseif n < 90 then 3 else 4
end

-- marquinha soldada num membro (some com ele)
local function marca(membro: BasePart, nome: string, tam: Vector3, pos: CFrame, cor: Color3, mat: Enum.Material?)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
	p.CFrame = membro.CFrame * pos
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = membro, p, pos
	w.Parent = p
	p.Parent = membro
end

-- mordida: mancha vermelha com os dentes marcados, num braço ou no ombro
local function marcaMordida(char: Model)
	local nomes = { "Left Arm", "Right Arm", "Torso" }
	local nome = nomes[rng:NextInteger(1, #nomes)]
	local y = if nome == "Torso" then 0.6 else rng:NextNumber(-0.4, 0.5)
	local lado = if nome == "Left Arm" then -1 else 1
	local x = if nome == "Torso" then 0.55 * lado else 0.505 * lado
	local cf = if nome == "Torso" then CFrame.new(x, y, -0.51) else CFrame.new(x, y, -0.1) * CFrame.Angles(0, math.pi / 2 * lado, 0)
	local membro, q = Corpo.ancora(char, nome, y)
	if not membro then return end
	cf = q * cf
	marca(membro, "Mordida", Vector3.new(0.45, 0.4, 0.03), cf, Color3.fromHex("#6a1410"))
	for i = 0, 3 do -- dentes: dois arcos de pontinhos
		local dx = -0.15 + i * 0.1
		marca(membro, "Mordida", Vector3.new(0.05, 0.05, 0.04), cf * CFrame.new(dx, 0.12, -0.01), Color3.fromHex("#e9d9c0"))
		marca(membro, "Mordida", Vector3.new(0.05, 0.05, 0.04), cf * CFrame.new(dx, -0.12, -0.01), Color3.fromHex("#e9d9c0"))
	end
end

-- veias escuras subindo pelos braços e pelo pescoço (estágio grave)
local function marcarVeias(char: Model, liga: boolean)
	for _, d in char:GetDescendants() do
		if d.Name == "Veia" then d:Destroy() end
	end
	if not liga then return end
	local cor = Color3.fromHex("#2f3a24")
	for _, nome in { "Left Arm", "Right Arm" } do
		for i = 0, 2 do -- em duas metades: uma no braço, outra no antebraço
			local x, y, alto = (i - 1) * 0.28, 0.3 - i * 0.15, 0.9 + i * 0.2
			local cf = CFrame.new(x, y, -0.505) * CFrame.Angles(0, 0, (i - 1) * 0.25)
			for _, m in { { y + alto / 2, 0 }, { 0, y - alto / 2 } } do
				local b, q = Corpo.ancora(char, nome, (m[1] + m[2]) / 2)
				if b then marca(b, "Veia", Vector3.new(0.06, m[1] - m[2], 0.03), q * cf * CFrame.new(0, (m[1] + m[2]) / 2 - y, 0), cor) end
			end
		end
	end
	local t, q = Corpo.ancora(char, "Torso")
	if t then
		marca(t, "Veia", Vector3.new(0.06, 0.5, 0.03), q * CFrame.new(-0.3, 0.75, -0.505) * CFrame.Angles(0, 0, 0.3), cor)
		marca(t, "Veia", Vector3.new(0.06, 0.5, 0.03), q * CFrame.new(0.32, 0.75, -0.505) * CFrame.Angles(0, 0, -0.25), cor)
	end
end

local function publicar(char: Model, e: Estado)
	local n = if e.nivel > 0 then math.max(1, math.floor(e.nivel)) else nil
	if char:GetAttribute("Infeccao") ~= n then char:SetAttribute("Infeccao", n) end
	local s = if e.nivel > 0 and os.clock() < e.seguraAte then true else nil
	if char:GetAttribute("InfeccaoSegura") ~= s then char:SetAttribute("InfeccaoSegura", s) end
end

local function curar(char: Model, e: Estado)
	e.nivel = 0
	e.seguraAte = 0
	e.estagio = 0
	if e.veias then
		e.veias = false
		marcarVeias(char, false)
	end
	publicar(char, e)
end

-- chamado pelo Vida.ferido quando um zumbi morde (`dano` = o que passou do colete)
function Infeccao.mordida(char: Model, dano: number)
	local e = estados[char]
	if not e or e.hum.Health <= 0 or dano < Config.INFECCAO_MINIMO then return end
	local j = Players:GetPlayerFromCharacter(char)
	if e.nivel > 0 then
		e.nivel = math.min(99, e.nivel + Config.INFECCAO_MORDIDA)
		aviso(j, "OUTRA MORDIDA: A INFECÇÃO PIOROU")
	elseif rng:NextNumber() < Config.INFECCAO_CHANCE * Genetica.fator(char, "infecta") then
		e.nivel = 1
		e.estagio = 1
		marcaMordida(char)
		aviso(j, "FOI INFECTADO PELA MORDIDA! USE UM KIT LOGO OU ACHE ANTIBIÓTICO/SORO")
	end
	publicar(char, e)
end

function Infeccao.nivel(char: Model): number
	local e = estados[char]
	return if e then e.nivel else 0
end

-- o item serve agora? (avisa o motivo se não)
function Infeccao.podeTratar(j: Player, char: Model, id: string): boolean
	local e = estados[char]
	if not e then return false end
	if e.nivel <= 0 then
		aviso(j, "VOCÊ NÃO ESTÁ INFECTADO")
		return false
	end
	if id == "antibiotico" and os.clock() < e.seguraAte then
		aviso(j, "O ANTIBIÓTICO AINDA ESTÁ FAZENDO EFEITO")
		return false
	end
	return true
end

-- fim do uso de antibiótico, soro ou kit (o kit só limpa se a infecção ainda está no começo)
function Infeccao.tratar(j: Player, char: Model, id: string)
	local e = estados[char]
	if not e or e.nivel <= 0 then return end
	if id == "soro" then
		curar(char, e)
		aviso(j, "SORO ANTIVIRAL: INFECÇÃO CURADA")
	elseif id == "antibiotico" then
		e.nivel = math.max(1, e.nivel - Config.ANTIBIOTICO_BAIXA)
		e.seguraAte = os.clock() + Config.ANTIBIOTICO_SEGURA
		aviso(j, "ANTIBIÓTICO: A INFECÇÃO PAROU DE PIORAR POR 3 MIN")
		publicar(char, e)
	elseif id == "kit" then
		if e.nivel < Config.INFECCAO_LIMPAR then
			curar(char, e)
			aviso(j, "LIMPOU A MORDIDA A TEMPO: INFECÇÃO CURADA")
		else
			aviso(j, "TARDE DEMAIS PARA LIMPAR A MORDIDA: SÓ SORO CURA")
		end
	end
end

-- painel de teste da beta: põe a infecção num nível (0 cura)
function Infeccao.definir(char: Model, nivel: number)
	local e = estados[char]
	if not e then return end
	if nivel <= 0 then
		curar(char, e)
		return
	end
	if e.nivel <= 0 then marcaMordida(char) end
	e.nivel = math.min(99.5, nivel)
	e.seguraAte = 0
	e.estagio = estagioDe(e.nivel) - 1 -- avisa o estágio no próximo passo
	publicar(char, e)
end

-- Zumbis diz como levantar o corpo de quem morreu infectado
function Infeccao.definirVirar(f: (Player, CFrame) -> ())
	virar = f
end

local function passo(dt: number)
	local agora = os.clock()
	local agoraServ = workspace:GetServerTimeNow()
	for char, e in estados do
		local hum = e.hum
		if e.nivel <= 0 or hum.Health <= 0 or not char.Parent then continue end
		if agora >= e.seguraAte then e.nivel = math.min(100, e.nivel + 100 / Config.INFECCAO_DURACAO * Genetica.fator(char, "infecAvanca") * dt) end
		local est = estagioDe(e.nivel)
		local j = Players:GetPlayerFromCharacter(char)
		if est > e.estagio then
			if est == 2 then aviso(j, "FEBRE: A INFECÇÃO ESTÁ PIORANDO")
			elseif est == 3 then aviso(j, "INFECÇÃO GRAVE: ACHE UM SORO ANTIVIRAL")
			elseif est == 4 then aviso(j, "VOCÊ ESTÁ VIRANDO ZUMBI...") end
		end
		e.estagio = est
		if est >= 3 and not e.veias then
			e.veias = true
			marcarVeias(char, true)
		elseif est < 3 and e.veias then
			e.veias = false
			marcarVeias(char, false)
		end
		if est >= 3 and agora >= e.proxTosse then
			e.proxTosse = agora + rng:NextNumber(Config.INFECCAO_TOSSE[1], Config.INFECCAO_TOSSE[2])
			char:SetAttribute("Tosse", agoraServ)
			hum:TakeDamage(Config.INFECCAO_TOSSE_DANO)
		end
		if est >= 4 then hum:TakeDamage(Config.INFECCAO_TERMINAL_DANO * dt) end
		if e.nivel >= 100 then hum.Health = 0 end
		publicar(char, e)
	end
end

function Infeccao.init()
	Personagens.aoNascer(function(j: Player, char: Model)
		local hum = char:WaitForChild("Humanoid", 10)
		if not hum or not hum:IsA("Humanoid") then return end
		local e: Estado = { hum = hum, nivel = 0, seguraAte = 0, proxTosse = 0, estagio = 0, veias = false }
		estados[char] = e
		hum.Died:Connect(function()
			estados[char] = nil
			if e.nivel <= 0 then return end
			-- morreu infectado: o corpo some e levanta um zumbi no lugar
			local raiz = char:FindFirstChild("HumanoidRootPart")
			local cf = if raiz and raiz:IsA("BasePart") then raiz.CFrame else nil
			aviso(j, "VOCÊ MORREU INFECTADO... E VAI LEVANTAR COMO ZUMBI")
			task.delay(Config.INFECCAO_VIRAR, function()
				local r = char:FindFirstChild("HumanoidRootPart")
				if r and r:IsA("BasePart") then cf = r.CFrame end
				for _, d in char:GetDescendants() do
					if d:IsA("BasePart") then d.Transparency = 1 elseif d:IsA("Decal") then d.Transparency = 1 end
				end
				if cf and virar then virar(j, cf) end
			end)
		end)
		char.Destroying:Connect(function() estados[char] = nil end)
	end)
	Players.PlayerRemoving:Connect(function(j)
		if j.Character then estados[j.Character] = nil end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then return end
		passo(acc)
		acc = 0
	end)
end

return Infeccao
