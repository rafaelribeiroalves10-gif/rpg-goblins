--!strict
-- Fome, sede e cansaço (decididos NO SERVIDOR).
--   Fome: cai com o tempo (correndo, 1,5x). Abaixo de 25 o fôlego volta pela metade; zerada tira vida.
--         Come-se a comida do inventário (lata de feijão, barra de cereal, maçã, bolacha) com animação de comer.
--   Sede: cai com o tempo (correndo, o dobro). Abaixo de 25 o fôlego volta pela metade; zerada tira vida.
--         Bebe-se com a garrafa d'água do inventário ou no poço perto do nascimento (animação de beber).
--   Fôlego: segurar Shift corre (o cliente só diz que quer correr) gastando fôlego; pular também gasta. Zerou: fica
--           cansado (anda devagar, ofegando) até recuperar FOLEGO_VOLTA.
-- Atributos no personagem: Fome, Sede, Folego (0..100, inteiros), Correndo, Cansado, Bebendo/Comendo (hora do
-- servidor), BebendoDe ("garrafa" ou "caneca") e ComendoQue (id da comida) — os clientes animam e mostram no HUD.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Genetica = require(Shared.Genetica) -- bônus dos genes (sem gene: 1)
local Types = require(Shared.Types)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Rede = require(script.Parent.Rede)
local Personagens = require(script.Parent.Personagens)

local Sobrevivencia = {}

type Estado = { fome: number, sede: number, folego: number, cansado: boolean, gastou: number, hum: Humanoid }
local estados: { [Model]: Estado } = {}
local querCorrer: { [Player]: boolean } = {}

local function aviso(j: Player, texto: string) Rede.para(j, "AvisoInventario", texto) end

-- começa a beber: guarda a arma, anima por BEBER_TEMPO e só então mata a sede. false se já está bebendo.
function Sobrevivencia.beber(j: Player, char: Model, quanto: number, de: string, fome: number?): boolean
	local e = estados[char]
	if not e or e.hum.Health <= 0 or char:GetAttribute("Bebendo") or char:GetAttribute("Comendo") or char:GetAttribute("Curando") then return false end
	e.hum:UnequipTools()
	char:SetAttribute("BebendoDe", de)
	char:SetAttribute("Bebendo", workspace:GetServerTimeNow())
	task.delay(Config.BEBER_TEMPO, function()
		char:SetAttribute("Bebendo", nil)
		if estados[char] == e and e.hum.Health > 0 then
			e.sede = math.min(100, e.sede + quanto)
			char:SetAttribute("Sede", math.ceil(e.sede))
			if fome then -- refrigerante e leite também enganam a fome
				e.fome = math.min(100, e.fome + fome)
				char:SetAttribute("Fome", math.ceil(e.fome))
			end
			aviso(j, if e.sede >= 99 then "SEDE MATADA" else `+{quanto} DE ÁGUA`)
		end
	end)
	return true
end

-- começa a comer: guarda a arma, leva a comida à boca, morde e mastiga por COMER_TEMPO; só então mata a fome
-- (e mexe na sede: maçã dá água, bolacha dá sede). false se já está comendo ou bebendo.
function Sobrevivencia.comer(j: Player, char: Model, fome: number, sede: number, id: string): boolean
	local e = estados[char]
	if not e or e.hum.Health <= 0 or char:GetAttribute("Comendo") or char:GetAttribute("Bebendo") or char:GetAttribute("Curando") then return false end
	e.hum:UnequipTools()
	local tempo: number = (Config.COMER_TEMPOS :: any)[id] or Config.COMER_TEMPO
	char:SetAttribute("ComendoQue", id)
	char:SetAttribute("ComerTempo", tempo) -- cada comida tem a sua animação (os clientes leem)
	char:SetAttribute("Comendo", workspace:GetServerTimeNow())
	task.delay(tempo, function()
		char:SetAttribute("Comendo", nil)
		if estados[char] == e and e.hum.Health > 0 then
			e.fome = math.min(100, e.fome + fome)
			e.sede = math.clamp(e.sede + sede, 0, 100)
			char:SetAttribute("Fome", math.ceil(e.fome))
			char:SetAttribute("Sede", math.ceil(e.sede))
			aviso(j, if e.fome >= 99 then "SATISFEITO" else `+{fome} DE COMIDA` .. (if sede < 0 then " (DEU SEDE)" else ""))
		end
	end)
	return true
end

-- água da chuva (Roupas, parado na chuva): a sede volta um pouco; true se ainda tinha sede
function Sobrevivencia.beberChuva(char: Model, quanto: number): boolean
	local e = estados[char]
	if not e or e.sede >= 99.5 then return false end
	e.sede = math.min(100, e.sede + quanto)
	return true
end

-- painel de teste da beta: põe fome, sede e fôlego num valor (nil = deixa como está)
-- gasta `quanto` de fôlego se tiver (rolamento); false se está cansado ou sem fôlego suficiente
function Sobrevivencia.gastarFolego(char: Model, quanto: number): boolean
	local e = estados[char]
	if not e or e.cansado or e.folego < quanto then return false end
	e.folego -= quanto
	char:SetAttribute("Folego", math.ceil(e.folego))
	return true
end

function Sobrevivencia.definir(char: Model, fome: number?, sede: number?, folego: number?)
	local e = estados[char]
	if not e then return end
	if fome then e.fome = math.clamp(fome, 0, 100) end
	if sede then e.sede = math.clamp(sede, 0, 100) end
	if folego then
		e.folego = math.clamp(folego, 0, 100)
		e.cansado = false
	end
end

local function passo(dt: number)
	local agora = os.clock()
	for _, j in Players:GetPlayers() do
		local char = j.Character
		local e = char and estados[char]
		if not char or not e or e.hum.Health <= 0 then continue end
		local hum = e.hum
		local movendo = hum.MoveDirection.Magnitude > 0.1 and not hum.Sit
		local bebendo = char:GetAttribute("Bebendo") ~= nil or char:GetAttribute("Comendo") ~= nil or char:GetAttribute("Curando") ~= nil
		local ferido = hum.Health < Config.VIDA_MANCANDO -- mancando: não corre
		-- arma pesada na mão (giratória, bazuca): não corre e anda mais devagar
		local naMao = char:FindFirstChildOfClass("Tool")
		local peso: number? = if naMao then (Config.ARMA_PESADA :: any)[naMao:GetAttribute("Tipo")] else nil
		local mirando = naMao ~= nil and naMao:GetAttribute("Mirando") == true -- luneta da sniper
		local correndo = querCorrer[j] == true and movendo and not e.cansado and e.folego > 0 and not bebendo and not ferido and not peso and not mirando
		if correndo then
			e.folego = math.max(0, e.folego - Config.FOLEGO_GASTO * (char:GetAttribute("RoupaFolego") :: number? or 1) * Genetica.fator(char, "folegoGasto") * dt) -- tênis gasta menos
			e.gastou = agora
		elseif agora - e.gastou > 0.8 then
			local inf = char:GetAttribute("Infeccao") :: number? or 0
			local quente = (char:GetAttribute("Calor") :: number? or 0) >= 2 -- muito calor: o fôlego volta devagar
			local fator = (if e.sede < 25 then 0.5 else 1) * (if e.fome < 25 then 0.5 else 1) * (if inf >= 60 then 0.5 else 1) * (if quente then 0.7 else 1)
			e.folego = math.min(100, e.folego + Config.FOLEGO_RECUPERA * fator * Genetica.fator(char, "folegoVolta") * dt)
		end
		if e.folego <= 0 and not e.cansado then
			e.cansado = true
			aviso(j, "CANSADO: ESPERE RECUPERAR O FÔLEGO")
		elseif e.cansado and e.folego >= Config.FOLEGO_VOLTA then
			e.cansado = false
		end
		-- fome
		local antesF = e.fome
		local frio = char:GetAttribute("Frio") :: number? or 0 -- frio: o corpo gasta mais (fome cai mais rápido)
		e.fome = math.max(0, e.fome - 100 / Config.FOME_DURACAO * (if correndo then 1.5 else 1) * (1 + 0.35 * frio) * Genetica.fator(char, "fome") * dt)
		if antesF >= 25 and e.fome < 25 then aviso(j, "COM FOME: COMA ALGUMA COISA") end
		if antesF > 0 and e.fome <= 0 then aviso(j, "FAMINTO: PERDENDO VIDA") end
		if e.fome <= 0 then hum:TakeDamage(Config.FOME_DANO * dt) end
		-- sede
		local antes = e.sede
		local febre = (char:GetAttribute("Infeccao") :: number? or 0) >= 30 -- infecção com febre: sede 1,5x
		e.sede = math.max(0, e.sede - 100 / Config.SEDE_DURACAO * (if correndo then 2 else 1) * (if febre then 1.5 else 1) * (1 + 0.5 * (char:GetAttribute("Calor") :: number? or 0)) * Genetica.fator(char, "sede") * dt) -- calor: mais sede
		if antes >= 25 and e.sede < 25 then aviso(j, "COM SEDE: BEBA ÁGUA") end
		if antes > 0 and e.sede <= 0 then aviso(j, "DESIDRATADO: PERDENDO VIDA") end
		if e.sede <= 0 then hum:TakeDamage(Config.SEDE_DANO * dt) end
		-- velocidade (na moto não mexe)
		if not hum.Sit then
			-- calçado muda a velocidade; tremendo de frio anda mais devagar
			local extra = (char:GetAttribute("RoupaVel") :: number? or 0) - (if frio >= 2 then 2 else 0)
			local gene = Genetica.fator(char, "velocidade")
			local vel = if char:GetAttribute("Deitado") then Config.DEITADO_VEL elseif bebendo then 8 elseif correndo then (Config.CORRER_VEL + extra) * gene
				elseif e.cansado or ferido then math.min(Config.ANDAR_CANSADO, Config.ANDAR_FERIDO) else (Config.ANDAR_VEL + extra) * gene
			if peso and not char:GetAttribute("Deitado") then vel *= peso end
			if mirando and not char:GetAttribute("Deitado") then vel *= Config.SNIPER_MIRA_VEL end
			if char:GetAttribute("Agarrado") then vel = math.min(vel, Config.AGARRADO_VEL) end -- zumbi segurando
			if hum.WalkSpeed ~= vel then hum.WalkSpeed = vel end
		end
		-- publica (inteiros: menos tráfego)
		local s, f, fo = math.ceil(e.sede), math.ceil(e.folego), math.ceil(e.fome)
		if char:GetAttribute("Fome") ~= fo then char:SetAttribute("Fome", fo) end
		if char:GetAttribute("Sede") ~= s then char:SetAttribute("Sede", s) end
		if char:GetAttribute("Folego") ~= f then char:SetAttribute("Folego", f) end
		if char:GetAttribute("Correndo") ~= correndo then char:SetAttribute("Correndo", correndo) end
		if char:GetAttribute("Cansado") ~= e.cansado then char:SetAttribute("Cansado", e.cansado) end
	end
end

-- poço de pedra com telhadinho, manivela e balde (pixels de 0,1 stud, base no chão, frente = +Z)
function Sobrevivencia.poco(): { Types.Caixa }
	local Lc: { Types.Caixa } = {}
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: string, mat: Enum.Material?)
		table.insert(Lc, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = Color3.fromHex(c), mat = mat or Enum.Material.Cobblestone })
	end
	-- parede redonda em degraus (anel de pedras)
	B(-12, 0, -8, 24, 9, 16, "#7d7a72"); B(-8, 0, -12, 16, 9, 24, "#7d7a72")
	B(-10, 0, -10, 20, 9, 20, "#7d7a72")
	B(-8, 8.9, -8, 16, 0.3, 16, "#1a2a33", Enum.Material.Glass) -- água lá no fundo (escura)
	B(-7, 9, -7, 14, 0.2, 14, "#24404f", Enum.Material.Glass)
	for _, p in { { -12.2, 2, -3 }, { 11.4, 5, 2 }, { -4, 1, 11.4 }, { 3, 6, -12.2 } } do
		B(p[1], p[2], p[3], 0.8, 1.6, 2.5, "#5f5c55") -- pedras escuras
	end
	B(-12.3, 9, -8.3, 24.6, 1, 16.6, "#8d8a82"); B(-8.3, 9, -12.3, 16.6, 1, 24.6, "#8d8a82") -- borda
	-- postes, telhado e manivela
	for _, x in { -11, 9 } do B(x, 10, -1, 2, 16, 2, "#6b4e33", Enum.Material.WoodPlanks) end
	B(-14, 26, -6, 28, 1, 6.5, "#5e432a", Enum.Material.WoodPlanks); B(-14, 26, -0.5, 28, 1, 6.5, "#5e432a", Enum.Material.WoodPlanks)
	B(-14, 27, -1.5, 28, 1.5, 3, "#4a3421", Enum.Material.WoodPlanks) -- cumeeira
	B(-9, 20, -0.5, 18, 1, 1, "#6b4e33", Enum.Material.WoodPlanks) -- eixo
	B(-4, 19.5, -1, 6, 2, 2, "#8a6a44", Enum.Material.WoodPlanks) -- corda enrolada
	B(11, 20, -0.4, 3, 0.8, 0.8, "#3a3d41", Enum.Material.Metal); B(13.6, 17, -0.4, 0.8, 3.8, 0.8, "#3a3d41", Enum.Material.Metal) -- manivela
	B(-1.2, 13, -0.2, 0.4, 6.5, 0.4, "#b59a6a", Enum.Material.Fabric) -- corda
	B(-3, 10.4, -2, 4, 3, 4, "#6f7378", Enum.Material.Metal); B(-3.2, 13.2, -2.2, 4.4, 0.4, 4.4, "#55585c", Enum.Material.Metal) -- balde
	return Lc
end

local function criarPoco()
	local base = Instance.new("Part")
	base.Name = "Poco"
	base.Anchored = true
	base.Size = Vector3.new(2.4, 1, 2.4)
	base.Transparency = 1
	base.CFrame = CFrame.lookAt(Config.POCO_POS + Vector3.new(0, 0.5, 0), Vector3.new(0, 0.5, 0))
	local quadro = base.CFrame * CFrame.new(0, -0.5, 0) * CFrame.Angles(0, math.pi, 0)
	local visual = Instance.new("Folder")
	visual.Name = "Visual"
	visual.Parent = base
	for _, cx in Sobrevivencia.poco() do Caixas.criar(cx, quadro, Vector3.one * 0.1, base, visual).Anchored = true end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Beber água"
	prompt.ObjectText = "Poço"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	prompt.Triggered:Connect(function(j: Player)
		local char = j.Character
		if not char then return end
		if (char:GetAttribute("Sede") :: number? or 100) >= 99 then
			aviso(j, "SEM SEDE")
			return
		end
		Sobrevivencia.beber(j, char, 100, "caneca")
	end)
	base.Parent = workspace
end

function Sobrevivencia.init()
	-- Shift é correr: tira a opção de "trava do mouse" no Shift, que roubaria a tecla
	game:GetService("StarterPlayer").EnableMouseLockOption = false
	Rede.on("Correr", 0.05, function(j: Player, quer: any)
		querCorrer[j] = quer == true
	end, true)
	Personagens.aoNascer(function(_j: Player, char: Model)
		local hum = char:WaitForChild("Humanoid", 10)
		if not hum or not hum:IsA("Humanoid") then return end
		local e: Estado = { fome = 100, sede = 100, folego = 100, cansado = false, gastou = -9, hum = hum }
		estados[char] = e
		char:SetAttribute("Sede", 100)
		char:SetAttribute("Fome", 100)
		char:SetAttribute("Folego", 100)
		hum.StateChanged:Connect(function(_, novo)
			if novo == Enum.HumanoidStateType.Jumping then
				e.folego = math.max(0, e.folego - Config.FOLEGO_PULO * Genetica.fator(char, "folegoGasto"))
				e.gastou = os.clock()
			end
		end)
		char.Destroying:Connect(function() estados[char] = nil end)
	end)
	Players.PlayerRemoving:Connect(function(j)
		querCorrer[j] = nil
		if j.Character then estados[j.Character] = nil end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then return end
		passo(acc)
		acc = 0
	end)
end

function Sobrevivencia.start()
	criarPoco()
end

return Sobrevivencia
