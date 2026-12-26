--!strict
-- Liga os sons do mundo ao que já acontece no jogo (só no cliente, só perto da câmera):
--   * armas: tiro de cada arma com a sua cauda (EfeitoTiro; silenciador = tiro abafado), golpe no ar da faca e do
--     machado, pino da granada (EfeitoGolpe), explosão (EfeitoExplosao), metralhadora da viatura (EfeitoMetralhadora),
--     recarga (começo e fim, olhando o atributo "Recarregando" da arma) e cada cartucho que entra na escopeta;
--     clique de ligar/desligar a lanterna (do peito e da arma, atributo "LanternaLigada");
--   * passos pelo material do chão (terra/areia/grama, metal, água/poça com chão molhado) com poeirinha; onde o
--     material não tem id fica o passo padrão do Roblox. Queda forte: baque e anel de poeira;
--   * moto e viatura: partida ao entrar alguém no volante e motor em loop com o tom subindo com a velocidade;
--   * zumbis: gemido de vez em quando (não os que dormem), mordida/golpe ("Ataque") e o grito ao acordar.
-- Comer, beber, curar e craftar soam no AnimCorpo (junto com a animação); chuva/trovão no Chuva; fogo no Fogueiras.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local Corpo = require(Shared:WaitForChild("Corpo") :: ModuleScript) :: any -- R15 (e R6) por peças inteiras
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any
local Particulas = require(script.Parent:WaitForChild("Particulas") :: ModuleScript) :: any

local SonsMundo = {}

local RAIO_PASSOS, RAIO_RECARGA, RAIO_VEICULO, RAIO_ZUMBI = 50, 40, 180, 65

local function camPos(): Vector3
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.Position else Vector3.zero
end

local function corpoDe(tool: Instance?): BasePart?
	local c = tool and tool:FindFirstChild("Corpo")
	return if c and c:IsA("BasePart") then c else nil
end

-- ===================== armas =====================
local function aoTiro(_atirador: any, tool: any, origem: any)
	if typeof(origem) ~= "Vector3" then return end
	local t = if typeof(tool) == "Instance" then tool else nil
	Audio.tiro(t, origem, t ~= nil and t:GetAttribute("Acc_cano") == "silenciador")
end

local function aoGolpe(_atacante: any, tool: any, _combo: any, pontos: any)
	if pontos ~= nil or typeof(tool) ~= "Instance" then return end -- acerto: o Particulas toca o som do impacto
	local tipo = tool:GetAttribute("Tipo")
	local onde = corpoDe(tool)
	if not onde then return end
	if tipo == "granada" then
		Audio.tocar("granada_pino", onde)
	elseif tipo == "faca" or tipo == "machado" then
		task.delay(if tipo == "machado" then 0.3 else 0.12, function() -- o som no meio do golpe, não no começo
			if onde.Parent then Audio.tocar("golpe_ar", onde, { tom = if tipo == "machado" then 0.8 else 1.1 }) end
		end)
	end
end

local function aoExplosao(pos: any, _raio: any)
	if typeof(pos) ~= "Vector3" then return end
	if Config.SOM_EXPLOSAO ~= nil and Config.SOM_EXPLOSAO ~= "" then
		Audio.tocarId(Config.SOM_EXPLOSAO, pos, 1)
	else
		Audio.tocar("explosao", pos, { prioridade = true })
	end
end

local function aoMetralhadora(v: any, _ponto: any)
	if typeof(v) ~= "Instance" or not v:IsA("Model") then return end
	local pasta = v:FindFirstChild("Metralhadora")
	local arma = pasta and pasta:FindFirstChild("Arma")
	local onde: Instance? = if arma and arma:IsA("BasePart") then arma else v.PrimaryPart
	if onde then Audio.tocar("tiro_metralhadora", onde) end
end

-- recarga: começo e fim (pistolas e fuzis); escopeta: um som por cartucho que entra
type EstadoArma = { rec: boolean, mun: number }
local armas: { [Tool]: EstadoArma } = {}
local GRUPO: { [string]: string } = { pistola = "pistola", pistola40 = "pistola", revolver = "pistola", sucata = "pistola", fuzil = "fuzil", ia2 = "fuzil" } -- (a giratória toca os dela por etapa: EfeitosArma)

-- lanterna (a do peito no personagem e a da arma na ferramenta, atributo "LanternaLigada"): clique ao mudar
local luzes: { [Instance]: boolean } = {}
local function olharLanterna(dono: Instance, onde: Instance, vistas: { [Instance]: boolean })
	vistas[dono] = true
	local liga = dono:GetAttribute("LanternaLigada") == true
	local antes = luzes[dono]
	if antes ~= nil and antes ~= liga then Audio.tocar("lanterna", onde, { tom = if liga then 1.05 else 0.95 }) end
	luzes[dono] = liga
end

local function olharRecargas()
	local olho = camPos()
	local vistas: { [Tool]: boolean } = {}
	local vistasLuz: { [Instance]: boolean } = {}
	for _, j in Players:GetPlayers() do
		local char = j.Character
		local torso: BasePart? = if char then Corpo.tronco(char) else nil
		if char and torso and (torso.Position - olho).Magnitude < RAIO_RECARGA then
			olharLanterna(char, torso, vistasLuz)
			local t = char:FindFirstChildOfClass("Tool")
			local c = corpoDe(t)
			if t and c then olharLanterna(t, c, vistasLuz) end
		end
		local tool = char and char:FindFirstChildOfClass("Tool")
		local corpo = corpoDe(tool)
		if not tool or not corpo or (corpo.Position - olho).Magnitude > RAIO_RECARGA then continue end
		vistas[tool] = true
		local rec = tool:GetAttribute("Recarregando") == true
		local mun = tool:GetAttribute("Municao") :: number? or 0
		local e = armas[tool]
		if not e then
			armas[tool] = { rec = rec, mun = mun }
			continue
		end
		local tipo = tool:GetAttribute("Tipo")
		local grupo = if typeof(tipo) == "string" then GRUPO[tipo] else nil
		if tipo == "escopeta" then
			if rec and mun > e.mun then Audio.tocar("cartucho_escopeta", corpo) end
		elseif grupo then
			if rec and not e.rec then
				Audio.tocar("recarga_" .. grupo, corpo)
				task.delay(0.25, function() if corpo.Parent then Audio.tocar("carregador", corpo) end end)
			elseif not rec and e.rec then
				Audio.tocar("recarga_" .. grupo .. "_fim", corpo)
			end
		end
		e.rec, e.mun = rec, mun
	end
	for t in armas do
		if not vistas[t] then armas[t] = nil end
	end
	for d in luzes do
		if not vistasLuz[d] then luzes[d] = nil end
	end
end

-- ===================== passos e quedas =====================
local TERRA: { [Enum.Material]: boolean } = {
	[Enum.Material.Ground] = true, [Enum.Material.Sand] = true, [Enum.Material.Mud] = true, [Enum.Material.Grass] = true,
	[Enum.Material.LeafyGrass] = true, [Enum.Material.Sandstone] = true, [Enum.Material.Pebble] = true, [Enum.Material.Snow] = true,
}
local METAL: { [Enum.Material]: boolean } = {
	[Enum.Material.Metal] = true, [Enum.Material.CorrodedMetal] = true, [Enum.Material.DiamondPlate] = true, [Enum.Material.Foil] = true,
}
local MADEIRA: { [Enum.Material]: boolean } = { [Enum.Material.Wood] = true, [Enum.Material.WoodPlanks] = true }
local AGUA: { [Enum.Material]: boolean } = { [Enum.Material.Water] = true }

local function somDoPasso(mat: Enum.Material): string
	if AGUA[mat] then return "passo_agua" end
	if (workspace:GetAttribute("Umidade") :: number? or 0) > 0.45 and not MADEIRA[mat] and not METAL[mat] then return "passo_agua" end -- chão encharcado
	if TERRA[mat] then return "passo_terra" end
	if METAL[mat] then return "passo_metal" end
	if MADEIRA[mat] then return "passo_madeira" end
	return "passo_concreto"
end

type Pes = { anda: number, lado: number, noAr: boolean, vyMin: number, somPadrao: Sound?, volPadrao: number }
local pes: { [Model]: Pes } = {}

-- o passo padrão do Roblox (Sound "Running" na raiz): mudo quando o nosso toca, de volta quando não
local function padrao(char: Model, p: Pes, raiz: BasePart, mudo: boolean)
	local s = p.somPadrao
	if not s or not s.Parent then
		local r = raiz:FindFirstChild("Running")
		s = if r and r:IsA("Sound") then r else nil
		p.somPadrao = s
		if s then p.volPadrao = s.Volume end
	end
	if s then s.Volume = if mudo then 0 else p.volPadrao end
end

local function passos(dt: number)
	if Config.SOM_PASSOS == false then return end
	local olho = camPos()
	local vistos: { [Model]: boolean } = {}
	for _, j in Players:GetPlayers() do
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local raiz = char and char:FindFirstChild("HumanoidRootPart")
		if not char or not hum or not raiz or not raiz:IsA("BasePart") or hum.Health <= 0 then continue end
		if (raiz.Position - olho).Magnitude > RAIO_PASSOS then continue end
		vistos[char] = true
		local p = pes[char]
		if not p then
			p = { anda = 0, lado = 1, noAr = false, vyMin = 0, somPadrao = nil, volPadrao = 0.5 }
			pes[char] = p
		end
		local mat = hum.FloorMaterial
		local vel = raiz.AssemblyLinearVelocity
		local pe = raiz.Position - Vector3.new(0, 3, 0)
		-- queda: guarda a velocidade de descida mais forte e, ao tocar o chão, baque e poeira
		if mat == Enum.Material.Air then
			p.noAr = true
			p.vyMin = math.min(p.vyMin, vel.Y)
			continue
		end
		if p.noAr then
			p.noAr = false
			local vy = -p.vyMin
			p.vyMin = 0
			if vy > 18 and not hum.Sit then
				local forca = math.clamp((vy - 18) / 40, 0, 1)
				if not AGUA[mat] then Particulas.poeira(pe, 4 + math.floor(6 * forca), 0.5 + 0.5 * forca) end
				if vy > 30 then Audio.tocar("aterrissar", pe, { vol = 0.6 + 0.6 * forca }) end
			end
		end
		if hum.Sit or char:GetAttribute("Deitado") or char:GetAttribute("Rolando") and workspace:GetServerTimeNow() - (char:GetAttribute("Rolando") :: number) < 0.9 then
			continue
		end
		local horiz = Vector3.new(vel.X, 0, vel.Z).Magnitude
		local nome = somDoPasso(mat)
		local temSom = Audio.tem(nome)
		padrao(char, p, raiz, temSom)
		if horiz < 1.5 then
			p.anda = 0
			continue
		end
		local correndo = char:GetAttribute("Correndo") == true
		p.anda += horiz * dt
		local passada = if correndo then 4.6 else 3.4
		if p.anda < passada then continue end
		p.anda -= passada
		p.lado = -p.lado
		local ondePe = pe + raiz.CFrame.RightVector * 0.5 * p.lado
		if temSom then Audio.tocar(nome, ondePe, { vol = if correndo then 1.35 else 1 }) end
		if nome == "passo_agua" then
			if math.random() < 0.6 then Particulas.gotas(ondePe + Vector3.new(0, 0.2, 0), 2) end
		elseif TERRA[mat] and (correndo or math.random() < 0.3) then
			Particulas.poeira(ondePe, if correndo then 3 else 1, if correndo then 0.35 else 0.15)
		end
	end
	for char, p in pes do
		if not vistos[char] then
			local s = p.somPadrao
			if s and s.Parent then s.Volume = p.volPadrao end
			pes[char] = nil
		end
	end
end

-- ===================== veículos =====================
type Motor = { som: Sound?, ligado: boolean, bancos: { VehicleSeat }, busca: number, vel: number }
local motores: { [Model]: Motor } = {}

local function bancosDe(m: Model): { VehicleSeat }
	local l: { VehicleSeat } = {}
	for _, d in m:GetDescendants() do
		if d:IsA("VehicleSeat") then table.insert(l, d) end
	end
	return l
end

local function desligar(e: Motor)
	if e.som then e.som:Destroy() end
	e.som = nil
end

local function veiculos(agora: number)
	local olho = camPos()
	for _, tag in { "Moto", "Viatura" } do
		local moto = tag == "Moto"
		for _, m in CollectionService:GetTagged(tag) do
			if not m:IsA("Model") then continue end
			local raiz = m.PrimaryPart
			if not raiz then continue end
			local e = motores[m]
			if not e then
				e = { som = nil, ligado = false, bancos = bancosDe(m), busca = agora + 2, vel = 0 }
				motores[m] = e
			end
			if agora > e.busca then -- com StreamingEnabled os bancos podem chegar depois
				e.busca = agora + 2
				e.bancos = bancosDe(m)
			end
			local ligado = false
			for _, b in e.bancos do
				if b.Occupant then ligado = true end
			end
			if m:GetAttribute("Combustivel") == 0 then ligado = false end -- tanque seco
			local perto = (raiz.Position - olho).Magnitude < RAIO_VEICULO
			if ligado and not e.ligado and perto then Audio.tocar("partida", raiz, { tom = if moto then 1.3 else 1 }) end
			e.ligado = ligado
			if not ligado or not perto then
				desligar(e)
				continue
			end
			if not e.som or not e.som.Parent then
				e.som = Audio.loop(if moto then "motor_moto" else "motor_viatura", raiz)
			end
			local s = e.som
			if s then
				local vel = raiz.AssemblyLinearVelocity.Magnitude
				e.vel += (vel - e.vel) * 0.15
				local k = math.clamp(e.vel / (if moto then 70 else 55), 0, 1)
				Audio.ajustar(s, 0.55 + 0.6 * k, (0.8 + 0.75 * k) * (if m:GetAttribute("Tipo") == "caminhao" then 0.78 else 1)) -- caminhão: motor mais grosso
			end
		end
	end
end

-- bomba do posto ligada: motorzinho em loop (Systems/Combustivel)
local bombasLigadas: { [BasePart]: Sound } = {}
local function bombasDoPosto()
	for _, b in CollectionService:GetTagged("BombaPosto") do
		if not b:IsA("BasePart") then continue end
		local som = bombasLigadas[b]
		if b:GetAttribute("Ligada") and not som then
			local novo = Audio.loop("bomba_posto", b)
			if novo then bombasLigadas[b] = novo end
		elseif som and not b:GetAttribute("Ligada") then
			som:Destroy()
			bombasLigadas[b] = nil
		end
	end
	for b, som in bombasLigadas do
		if not b.Parent then
			som:Destroy()
			bombasLigadas[b] = nil
		end
	end
end

-- ===================== zumbis =====================
type Zumbi = { prox: number, conexoes: { RBXScriptConnection } }
local zumbis: { [Model]: Zumbi } = {}

local function cabecaDe(m: Model): BasePart?
	local c = m:FindFirstChild("Head")
	if c and c:IsA("BasePart") then return c end
	return m.PrimaryPart
end

local function pertoZumbi(m: Model): BasePart?
	local c = cabecaDe(m)
	return if c and (c.Position - camPos()).Magnitude < RAIO_ZUMBI then c else nil
end

local function adicionarZumbi(m: Instance)
	if not m:IsA("Model") or zumbis[m] then return end
	local z: Zumbi = { prox = os.clock() + math.random() * 6, conexoes = {} }
	zumbis[m] = z
	table.insert(z.conexoes, m:GetAttributeChangedSignal("Ataque"):Connect(function()
		local c = pertoZumbi(m)
		if c and m:GetAttribute("Ataque") then Audio.tocar("zumbi_mordida", c) end
	end))
	table.insert(z.conexoes, m:GetAttributeChangedSignal("Acordou"):Connect(function()
		local c = pertoZumbi(m)
		if c and m:GetAttribute("Acordou") then Audio.tocar("zumbi_grito", c) end
	end))
	table.insert(z.conexoes, m:GetAttributeChangedSignal("AcaoT"):Connect(function() -- golpes especiais e tropeços (Systems/Zumbis)
		local c, a = pertoZumbi(m), m:GetAttribute("Acao")
		if not c then return end
		if a == "bote" or a == "pancada" or a == "agarra" then
			Audio.tocar("zumbi_grito", c)
		elseif typeof(a) == "string" and string.sub(a, 1, 2) == "t_" then -- o homem de terno não geme: só o som dos golpes
			local g = string.sub(a, 3)
			if g ~= "ordem" and g ~= "apanha" and g ~= "mira" and g ~= "tiro" and g ~= "recarrega" and g ~= "kit" and g ~= "portao" then Audio.tocar("golpe_ar", c) end
		elseif a == "cambaleia" or a == "caido" then
			Audio.tocar("zumbi_gemido", c)
		end
	end))
end

local function removerZumbi(m: Instance)
	local z = zumbis[m :: Model]
	if not z then return end
	for _, c in z.conexoes do c:Disconnect() end
	zumbis[m :: Model] = nil
end

local function gemidos(agora: number)
	local intervalo = Config.SOM_ZUMBI_INTERVALO or { 5, 12 }
	for m, z in zumbis do
		if agora < z.prox then continue end
		z.prox = agora + intervalo[1] + math.random() * (intervalo[2] - intervalo[1])
		if m:GetAttribute("Dormindo") or m:GetAttribute("Terno") then continue end
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health <= 0 then continue end
		local c = pertoZumbi(m)
		if c then Audio.tocar("zumbi_gemido", c) end
	end
end

function SonsMundo.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	;(remotes:WaitForChild("EfeitoTiro") :: RemoteEvent).OnClientEvent:Connect(aoTiro)
	;(remotes:WaitForChild("EfeitoGolpe") :: RemoteEvent).OnClientEvent:Connect(aoGolpe)
	;(remotes:WaitForChild("EfeitoExplosao") :: RemoteEvent).OnClientEvent:Connect(aoExplosao)
	;(remotes:WaitForChild("EfeitoMetralhadora") :: RemoteEvent).OnClientEvent:Connect(aoMetralhadora)
	for _, tag in { "Moto", "Viatura" } do
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(m)
			local e = motores[m :: Model]
			if e then desligar(e) end
			motores[m :: Model] = nil
		end)
	end
	CollectionService:GetInstanceAddedSignal("Zumbi"):Connect(adicionarZumbi)
	CollectionService:GetInstanceRemovedSignal("Zumbi"):Connect(removerZumbi)
	for _, m in CollectionService:GetTagged("Zumbi") do adicionarZumbi(m) end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		passos(dt)
		acc += dt
		if acc < 0.1 then return end
		acc = 0
		local agora = os.clock()
		olharRecargas()
		veiculos(agora)
		bombasDoPosto()
		gemidos(agora)
	end)
end

return SonsMundo
