--!strict
-- Toca os sons do catálogo Shared/Sons (só no cliente): sorteia o id (sem repetir o último), varia o tom, põe o som
-- em 3D no lugar certo (preso na peça/attachment que se mexe, ou parado num ponto do mundo) e limita quantos tocam
-- ao mesmo tempo (Config.SOM_MAX no total e "max" por nome: o mais velho daquele nome para). Som longe da câmera
-- (além do alcance) nem é criado. Nome sem id é ignorado sem erro. Pode ser chamado antes do init (cria o que falta).
--   Audio.tocar(nome, onde, opcoes?) -> Sound?   onde: Vector3 | BasePart | Attachment | nil (nil = sem posição)
--   Audio.tiro(tool, origem, silenciado)       tiro de cada arma; longe só chega a cauda (eco)
--   Audio.tocarId(id, ponto, vol)              um "rbxassetid://" avulso (os Config.SOM_* do dono do jogo)
--   Audio.loop(nome, pai) -> Sound?            som em loop (motor, chuva, fogo); quem chama cuida do volume e destrói
--   Audio.ajustar(som, fator, tom?)            volume = volume do catálogo * fator (e o tom, se vier)
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local Sons = require(Shared:WaitForChild("Sons") :: ModuleScript) :: any

local Audio = {}

type Def = { ids: { number }, vol: number, alcance: number, perto: number?, tom: number?, var: number?, cauda: string?, max: number? }
type Vivo = { som: Sound, nome: string, ponto: Attachment? }
local LISTA: { [string]: Def } = Sons.LISTA

local grupo: SoundGroup? = nil
local vivos: { Vivo } = {}
local ultimoId: { [string]: number } = {}

local function grupoJogo(): SoundGroup
	if grupo and grupo.Parent then return grupo end
	local g = Instance.new("SoundGroup")
	g.Name = "Jogo"
	g.Volume = Config.SOM_VOLUME or 1
	g.Parent = SoundService
	grupo = g
	return g
end

local function sortear(nome: string, d: Def): number
	local n = #d.ids
	if n == 1 then return d.ids[1] end
	local id = d.ids[math.random(1, n)]
	if id == ultimoId[nome] then id = d.ids[(table.find(d.ids, id) or 0) % n + 1] end
	ultimoId[nome] = id
	return id
end

local function tirar(v: Vivo)
	local i = table.find(vivos, v)
	if i then table.remove(vivos, i) end
	if v.ponto then v.ponto:Destroy() else v.som:Destroy() end
end

local function posicaoDe(onde: any): Vector3?
	if typeof(onde) == "Vector3" then return onde end
	if typeof(onde) == "Instance" then
		if onde:IsA("BasePart") then return onde.Position end
		if onde:IsA("Attachment") then return onde.WorldPosition end
	end
	return nil
end

-- um Sound pronto (sem tocar), com o rolloff do catálogo
local function criar(nome: string, d: Def, tom: number?): Sound
	local s = Instance.new("Sound")
	s.Name = nome
	s.SoundId = "rbxassetid://" .. sortear(nome, d)
	s.Volume = d.vol
	s.SoundGroup = grupoJogo()
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = d.perto or 6
	s.RollOffMaxDistance = math.max(d.alcance, (d.perto or 6) + 1)
	local var = d.var or 0.05
	s.PlaybackSpeed = (d.tom or 1) * (tom or 1) * (1 + (math.random() * 2 - 1) * var)
	return s
end

export type Opcoes = { vol: number?, tom: number?, prioridade: boolean? }

function Audio.tocar(nome: string, onde: any, opcoes: Opcoes?): Sound?
	if Config.SONS_LIGADOS == false then return nil end
	local d = LISTA[nome]
	if not d or #d.ids == 0 then return nil end
	local pos = posicaoDe(onde)
	local cam = workspace.CurrentCamera
	if pos and cam and d.alcance > 0 and (cam.CFrame.Position - pos).Magnitude > d.alcance then return nil end
	-- limite por nome: o mais velho daquele nome para; limite geral: ignora (menos os com prioridade)
	local doNome, maisVelho = 0, nil :: Vivo?
	for _, v in vivos do
		if v.nome == nome then
			doNome += 1
			if not maisVelho then maisVelho = v end
		end
	end
	if maisVelho and doNome >= (d.max or 4) then tirar(maisVelho) end
	if #vivos >= (Config.SOM_MAX or 28) then
		if not (opcoes and opcoes.prioridade) then return nil end
		tirar(vivos[1])
	end
	local s = criar(nome, d, opcoes and opcoes.tom)
	if opcoes and opcoes.vol then s.Volume *= opcoes.vol end
	local v: Vivo = { som = s, nome = nome, ponto = nil }
	if typeof(onde) == "Vector3" then
		local a = Instance.new("Attachment") -- ponto parado no mundo
		a.Name = "Som_" .. nome
		a.Position = onde -- o Terrain fica na origem
		a.Parent = workspace.Terrain
		s.Parent = a
		v.ponto = a
	elseif typeof(onde) == "Instance" and (onde:IsA("BasePart") or onde:IsA("Attachment")) then
		s.Parent = onde -- acompanha quem se mexe
	else
		s.Parent = SoundService -- sem posição (2D)
	end
	table.insert(vivos, v)
	s.Ended:Once(function() tirar(v) end)
	task.delay(12, function() -- segurança: nada fica pendurado
		if table.find(vivos, v) then tirar(v) end
	end)
	s:Play()
	if d.cauda then Audio.tocar(d.cauda, onde, opcoes) end
	return s
end

-- tiro: escolhe pelo tipo da arma; longe do alcance do estampido só chega a cauda (o eco distante)
function Audio.tiro(tool: Instance?, origem: Vector3, silenciado: boolean)
	if typeof(origem) ~= "Vector3" then return end
	if not silenciado and Config.SOM_TIRO ~= nil and Config.SOM_TIRO ~= "" then -- som próprio do dono do jogo
		Audio.tocarId(Config.SOM_TIRO, origem, 0.8)
		return
	end
	local tipo = if tool then tool:GetAttribute("Tipo") else nil
	local nome = if silenciado then "tiro_silenciado" elseif typeof(tipo) == "string" and LISTA["tiro_" .. tipo] then "tiro_" .. tipo else "tiro_pistola"
	local d = LISTA[nome]
	local cam = workspace.CurrentCamera
	local dist = if cam then (cam.CFrame.Position - origem).Magnitude else 0
	if d and dist > d.alcance and d.cauda then
		Audio.tocar(d.cauda, origem) -- só o eco
	else
		Audio.tocar(nome, origem, { prioridade = dist < 20 })
	end
end

-- um id avulso ("rbxassetid://..."; os Config.SOM_* antigos), parado num ponto do mundo
function Audio.tocarId(id: string, onde: Vector3, vol: number)
	if id == "" then return end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol
	s.SoundGroup = grupoJogo()
	s.RollOffMaxDistance = 400
	local a = Instance.new("Attachment")
	a.Position = onde
	a.Parent = workspace.Terrain
	s.Parent = a
	s:Play()
	task.delay(8, function() a:Destroy() end)
end

function Audio.loop(nome: string, pai: Instance): Sound?
	if Config.SONS_LIGADOS == false then return nil end
	local d = LISTA[nome]
	if not d or #d.ids == 0 then return nil end
	local s = criar(nome, d, nil)
	s.PlaybackSpeed = d.tom or 1
	s.Looped = true
	s:SetAttribute("VolBase", d.vol)
	s:SetAttribute("TomBase", d.tom or 1)
	s.Volume = 0
	s.Parent = pai
	s:Play()
	return s
end

function Audio.ajustar(s: Sound, fator: number, tom: number?)
	s.Volume = (s:GetAttribute("VolBase") :: number? or 1) * math.max(0, fator)
	if tom then s.PlaybackSpeed = (s:GetAttribute("TomBase") :: number? or 1) * tom end
end

-- tem id? (para quem quer decidir antes, ex.: passos que trocam o som padrão)
function Audio.tem(nome: string): boolean
	local d = LISTA[nome]
	return d ~= nil and #d.ids > 0 and Config.SONS_LIGADOS ~= false
end

function Audio.start()
	grupoJogo()
	-- pré-carrega os tiros e as caudas (o primeiro tiro não sai mudo)
	task.spawn(function()
		local lista: { Instance } = {}
		for nome, d in LISTA do
			if (string.sub(nome, 1, 5) == "tiro_" or string.sub(nome, 1, 6) == "cauda_") and #d.ids > 0 then
				for _, id in d.ids do
					local s = Instance.new("Sound")
					s.SoundId = "rbxassetid://" .. id
					table.insert(lista, s)
				end
			end
		end
		pcall(function() ContentProvider:PreloadAsync(lista) end)
		for _, s in lista do s:Destroy() end
	end)
end

return Audio
