--!strict
-- Vida e cura (decididas NO SERVIDOR).
--   Sem a regeneração padrão do Roblox: a vida só volta sozinha devagar e até Config.VIDA_REGEN_ATE, e só se
--   estiver alimentado e hidratado, sem sangrar e sem levar dano há VIDA_REGEN_ESPERA s.
--   Sangramento: dano que passa do colete pode abrir uma ferida (1 = leve, 2 = forte). Leve fecha sozinha depois de
--   SANGRAMENTO_FECHA s; forte só com bandagem (vira leve) ou kit (estanca).
--   Cura: bandagem (+25, estanca leve), analgésico (+30 devagar em 30 s) e kit de primeiros socorros (+70, estanca
--   tudo). Durante o uso guarda a arma e anda devagar; a vida sobe aos poucos.
--   Antibiótico e soro (contra a infecção da mordida) usam o mesmo caminho; o efeito é do Infeccao.
--   Vida baixa (< VIDA_MANCANDO): manca e não corre (a velocidade quem aplica é o Sobrevivencia).
-- Atributos no personagem: Sangrando (1/2 ou nada), Remedio (true enquanto faz efeito), Curando (hora do servidor),
-- CurandoCom (id do item), CuraTempo (s), Ataduras (quantas faixas no braço) — os clientes animam e mostram no HUD.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Corpo = require(ReplicatedStorage.Shared.Corpo)
local Config = require(ReplicatedStorage.Shared.Config)
local Genetica = require(ReplicatedStorage.Shared.Genetica) -- bônus dos genes (sem gene: 1)
local Rede = require(script.Parent.Rede)
local Personagens = require(script.Parent.Personagens)
local Infeccao = require(script.Parent.Infeccao)

local Vida = {}

type Estado = {
	hum: Humanoid,
	ultimoDano: number,
	sangra: number, -- 0, 1 (leve) ou 2 (forte)
	sangraDesde: number,
	remedioAte: number,
	remedioPorSeg: number,
	curando: boolean,
}
local estados: { [Model]: Estado } = {}
local rng = Random.new()

local function aviso(j: Player, texto: string) Rede.para(j, "AvisoInventario", texto) end

local function publicar(char: Model, e: Estado)
	local s = if e.sangra > 0 then e.sangra else nil
	if char:GetAttribute("Sangrando") ~= s then char:SetAttribute("Sangrando", s) end
	local r = if os.clock() < e.remedioAte then true else nil
	if char:GetAttribute("Remedio") ~= r then char:SetAttribute("Remedio", r) end
end

-- chamado pelo Coletes.dano depois de aplicar o dano (`dano` = o que passou do colete/capacete)
function Vida.ferido(hum: Humanoid, dano: number, tipo: string)
	local char = hum.Parent
	if not char or not char:IsA("Model") then return end
	local e = estados[char]
	if not e or dano <= 0 then return end
	e.ultimoDano = os.clock()
	if tipo == "mordida" then Infeccao.mordida(char, dano) end -- pode infectar
	if hum.Health <= 0 or dano < Config.SANGRAMENTO_MINIMO then return end
	local chance = ((Config.SANGRAMENTO_CHANCE :: { [string]: number })[tipo] or 0) * Genetica.fator(char, "sangra")
	if rng:NextNumber() > chance then return end
	local nivel = if dano >= Config.SANGRAMENTO_FORTE then 2 else 1
	if nivel > e.sangra then
		local j = Players:GetPlayerFromCharacter(char)
		if j then aviso(j, if nivel == 2 then "SANGRANDO MUITO: USE UM KIT OU BANDAGEM (H)" else "SANGRANDO: USE UMA BANDAGEM (H)") end
	end
	e.sangra = math.max(e.sangra, nivel)
	e.sangraDesde = os.clock() -- ferida nova: recomeça a contar para fechar
	publicar(char, e)
end

-- atadura branca com mancha de sangue no braço esquerdo (uma por tratamento, até 3, subindo o braço)
local function atadura(char: Model)
	local n = (char:GetAttribute("Ataduras") :: number? or 0) + 1
	if n > 3 then return end
	local braco, q = Corpo.ancora(char, "Left Arm", -0.55 + (n - 1) * 0.45)
	if not braco then return end
	char:SetAttribute("Ataduras", n)
	local y = -0.55 + (n - 1) * 0.45
	local function faixa(tam: Vector3, pos: Vector3, cor: Color3)
		local p = Instance.new("Part")
		p.Name = "Atadura"
		p.Size = tam
		p.Color = cor
		p.Material = Enum.Material.Fabric
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CFrame = braco.CFrame * q * CFrame.new(pos)
		local w = Instance.new("Weld")
		w.Part0 = braco
		w.Part1 = p
		w.C0 = q * CFrame.new(pos)
		w.Parent = p
		p.Parent = braco
	end
	faixa(Vector3.new(1.06, 0.36, 1.06), Vector3.new(0, y, 0), Color3.fromHex("#e9e4d6"))
	faixa(Vector3.new(0.25, 0.2, 0.04), Vector3.new(rng:NextNumber(-0.25, 0.25), y, -0.54), Color3.fromHex("#8a2a20"))
end

type Cura = { cura: number, tempo: number, nome: string }
local CURAS: { [string]: Cura } = {
	bandagem = { cura = Config.BANDAGEM_CURA, tempo = Config.BANDAGEM_TEMPO, nome = "BANDAGEM" },
	remedio = { cura = Config.REMEDIO_CURA, tempo = Config.REMEDIO_TEMPO, nome = "ANALGÉSICO" },
	kit = { cura = Config.KIT_CURA, tempo = Config.KIT_TEMPO, nome = "KIT" },
	antibiotico = { cura = 0, tempo = Config.ANTIBIOTICO_TEMPO, nome = "ANTIBIÓTICO" }, -- contra a infecção
	soro = { cura = 0, tempo = Config.SORO_TEMPO, nome = "SORO" },
}
local CONTRA_INFECCAO: { [string]: boolean } = { antibiotico = true, soro = true }

function Vida.ehCura(id: string): boolean return CURAS[id] ~= nil end

-- qual item o atalho H usa: sangrando muito, o kit; sangrando, a bandagem; sem sangrar e pouca vida, o que tiver
function Vida.melhorCura(char: Model, tem: (string) -> boolean): string?
	local e = estados[char]
	if not e then return nil end
	local inf = Infeccao.nivel(char)
	if inf > 0 and inf < Config.INFECCAO_LIMPAR and tem("kit") then return "kit" end -- mordida nova: dá para limpar
	local ordem: { string } = if e.sangra >= 2 then { "kit", "bandagem", "remedio" }
		elseif e.sangra == 1 then { "bandagem", "kit", "remedio" }
		elseif e.hum.MaxHealth - e.hum.Health >= 45 then { "kit", "bandagem", "remedio" }
		else { "bandagem", "remedio", "kit" }
	for _, id in ordem do
		if tem(id) then return id end
	end
	return nil
end

-- começa a usar um item de cura. true = começou (o inventário gasta o item).
function Vida.tratar(j: Player, char: Model, id: string): boolean
	local e = estados[char]
	local c = CURAS[id]
	if not e or not c or e.hum.Health <= 0 then return false end
	if e.curando or char:GetAttribute("Bebendo") or char:GetAttribute("Comendo") then return false end
	local hum = e.hum
	local cheia = hum.Health >= hum.MaxHealth - 0.5
	if CONTRA_INFECCAO[id] then
		if not Infeccao.podeTratar(j, char, id) then return false end
	elseif id == "remedio" then
		if os.clock() < e.remedioAte then
			aviso(j, "O ANALGÉSICO AINDA ESTÁ FAZENDO EFEITO")
			return false
		end
		if cheia then
			aviso(j, "VIDA CHEIA")
			return false
		end
	elseif cheia and e.sangra == 0 and not (id == "kit" and Infeccao.nivel(char) > 0) then -- o kit também limpa mordida
		aviso(j, "VIDA CHEIA")
		return false
	end
	local cura = c.cura * Genetica.fator(char, "cura")
	hum:UnequipTools()
	e.curando = true
	char:SetAttribute("CurandoCom", id)
	char:SetAttribute("CuraTempo", c.tempo)
	char:SetAttribute("Curando", workspace:GetServerTimeNow())
	task.spawn(function()
		task.wait(Config.CURA_PEGA) -- tirando o item do colete (os clientes animam)
		if estados[char] ~= e or hum.Health <= 0 then return end
		local passos = if id == "remedio" or CONTRA_INFECCAO[id] then 1 else math.max(1, math.floor(c.tempo * 4))
		for _ = 1, passos do
			task.wait(c.tempo / passos)
			if estados[char] ~= e or hum.Health <= 0 then return end
			if cura > 0 and id ~= "remedio" then hum.Health = math.min(hum.MaxHealth, hum.Health + cura / passos) end
		end
		e.curando = false
		char:SetAttribute("Curando", nil)
		if CONTRA_INFECCAO[id] then
			Infeccao.tratar(j, char, id)
		elseif id == "remedio" then
			e.remedioAte = os.clock() + Config.REMEDIO_DURACAO
			e.remedioPorSeg = cura / Config.REMEDIO_DURACAO
			aviso(j, "ANALGÉSICO: A VIDA VAI SUBINDO DEVAGAR")
		else
			local antes = e.sangra
			e.sangra = if id == "kit" then 0 else math.max(0, e.sangra - 1)
			e.sangraDesde = os.clock()
			atadura(char)
			aviso(j, if antes > 0 and e.sangra == 0 then "SANGRAMENTO ESTANCADO"
				elseif e.sangra > 0 then "AINDA SANGRANDO: USE OUTRA BANDAGEM OU UM KIT"
				else `+{math.floor(cura + 0.5)} DE VIDA`)
			if id == "kit" then Infeccao.tratar(j, char, "kit") end -- limpa a mordida (se ainda dá tempo)
		end
		publicar(char, e)
	end)
	return true
end

-- painel de teste da beta: vida cheia, sem sangrar e sem analgésico
function Vida.curarTudo(char: Model)
	local e = estados[char]
	if not e then return end
	e.sangra = 0
	e.remedioAte = 0
	e.hum.Health = e.hum.MaxHealth
	publicar(char, e)
end

-- painel de teste da beta: abre uma ferida (1 leve, 2 forte)
function Vida.sangrar(char: Model, nivel: number)
	local e = estados[char]
	if not e then return end
	e.sangra = math.clamp(nivel, 0, 2)
	e.sangraDesde = os.clock()
	publicar(char, e)
end

local function passo(dt: number)
	local agora = os.clock()
	for char, e in estados do
		local hum = e.hum
		if hum.Health <= 0 or not char.Parent then continue end
		-- sangramento
		if e.sangra > 0 then
			hum:TakeDamage(Config.SANGRAMENTO_DANO[e.sangra] * dt)
			if e.sangra == 1 and agora - e.sangraDesde > Config.SANGRAMENTO_FECHA then
				e.sangra = 0
				local j = Players:GetPlayerFromCharacter(char)
				if j then aviso(j, "O SANGRAMENTO PAROU SOZINHO") end
			end
		end
		-- analgésico fazendo efeito
		if agora < e.remedioAte then hum.Health = math.min(hum.MaxHealth, hum.Health + e.remedioPorSeg * dt) end
		-- vida voltando sozinha (devagar e só até VIDA_REGEN_ATE)
		local fome = char:GetAttribute("Fome") :: number? or 100
		local sede = char:GetAttribute("Sede") :: number? or 100
		local febre = (char:GetAttribute("Infeccao") :: number? or 0) >= 30 -- com febre a vida não volta sozinha
			or (char:GetAttribute("Calor") :: number? or 0) >= 2 or (char:GetAttribute("Frio") :: number? or 0) >= 2 -- nem com calor/frio forte
		if e.sangra == 0 and not febre and agora - e.ultimoDano > Config.VIDA_REGEN_ESPERA and fome > Config.VIDA_REGEN_FOME
			and sede > Config.VIDA_REGEN_FOME and hum.Health < Config.VIDA_REGEN_ATE then
			hum.Health = math.min(Config.VIDA_REGEN_ATE, hum.Health + Config.VIDA_REGEN * Genetica.fator(char, "regen") * dt)
		end
		publicar(char, e)
	end
end

function Vida.init()
	-- tira a regeneração padrão do Roblox: um script "Health" vazio em StarterCharacterScripts substitui o padrão
	local scs = StarterPlayer:FindFirstChildOfClass("StarterCharacterScripts")
	if scs and not scs:FindFirstChild("Health") then
		local vazio = Instance.new("Script")
		vazio.Name = "Health"
		vazio.Parent = scs
	end
	Personagens.aoNascer(function(_j: Player, char: Model)
		local hum = char:WaitForChild("Humanoid", 10)
		if not hum or not hum:IsA("Humanoid") then return end
		local e: Estado = { hum = hum, ultimoDano = -99, sangra = 0, sangraDesde = 0, remedioAte = 0, remedioPorSeg = 0, curando = false }
		estados[char] = e
		local vida = hum.Health
		-- dano que não passou pelo Coletes (fome, sede, sangramento) também segura a regeneração
		hum.HealthChanged:Connect(function(nova)
			if nova < vida - 0.01 and e.sangra == 0 then e.ultimoDano = os.clock() end
			vida = nova
		end)
		hum.Died:Connect(function() estados[char] = nil end)
		char.Destroying:Connect(function() estados[char] = nil end)
	end)
	Players.PlayerRemoving:Connect(function(j)
		if j.Character then estados[j.Character] = nil end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then return end
		passo(acc)
		acc = 0
	end)
end

return Vida
